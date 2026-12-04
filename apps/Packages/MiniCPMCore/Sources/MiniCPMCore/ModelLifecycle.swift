import Foundation
import Observation

/// Manages local model catalog, downloads, loading/switching lifecycle, crash-loop recovery, and engine drain sequencing.
@MainActor
@Observable
public final class ModelLifecycle {
    @ObservationIgnored private let localEngine: any Engine
    @ObservationIgnored private let modelStore: any ModelStore
    @ObservationIgnored private let persistence: any Persistence

    public private(set) var catalog: [ModelOption] = []
    public private(set) var installed: Set<String> = []
    public private(set) var download: DownloadState?

    /// The app's one current model. It belongs to the app, not to a conversation.
    public var currentOptionID: String?
    /// What the on-device engine currently holds ready for inference. nil before load, during switch/unload, or after release.
    public private(set) var loadedOptionID: String?
    public private(set) var loadingOptionID: String?
    /// Previous model kept separately during a switch so `loadedOptionID` never aliases a ready model with a switching one.
    public private(set) var swapFromOptionID: String?
    public private(set) var loadPhase: ModelLoadPhase = .idle
    public private(set) var swapFailure: SwapFailure?
    public private(set) var crashedLoadOptionID: String?

    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var loadGeneration: UInt64 = 0
    @ObservationIgnored private var pendingAfterLoad: [@MainActor () -> Void] = []
    @ObservationIgnored private var downloadHandle: (any DownloadHandle)?

    @ObservationIgnored var isRemote: @MainActor () -> Bool = { false }
    @ObservationIgnored var hasActiveLocalReply: @MainActor () -> Bool = { false }
    @ObservationIgnored var isOffline: @MainActor () -> Bool = { false }
    @ObservationIgnored var wifiOnly: @MainActor () -> Bool = { true }
    @ObservationIgnored var drainLocalEngine: @MainActor () async -> Void = {}
    @ObservationIgnored var onLoadSucceeded: @MainActor () -> Void = {}
    @ObservationIgnored var onDownloadStarted: @MainActor (String) -> Void = { _ in }
    @ObservationIgnored var onDownloadFinished: @MainActor (String) -> Void = { _ in }
    @ObservationIgnored var onDownloadCancelledInOnboarding: @MainActor () -> Void = {}
    @ObservationIgnored var onPersist: @MainActor () -> Void = {}
    @ObservationIgnored var onShowNotice: @MainActor (Notice, ToastAction?) -> Void = { _, _ in }
    @ObservationIgnored var onTurnOffOfflineForDownload: @MainActor (String) -> Void = { _ in }

    public init(localEngine: any Engine, modelStore: any ModelStore, persistence: any Persistence, initialOptionID: String?) {
        self.localEngine = localEngine
        self.modelStore = modelStore
        self.persistence = persistence
        self.currentOptionID = initialOptionID
    }

    public func option(_ id: String?) -> ModelOption? { catalog.first { $0.id == id } }

    /// One row per model: the spec on disk, or the one to suggest. Only one spec of a model stays on disk.
    public var modelChoices: [ModelOption] {
        var seen = Set<String>()
        return catalog
            .sorted { lhs, rhs in installed.contains(lhs.id) && !installed.contains(rhs.id) }
            .filter { seen.insert($0.modelID).inserted }
    }

    public func refreshCatalog(profile: DeviceProfile) async {
        catalog = await modelStore.catalog(device: profile)
        installed = Set(await modelStore.installed())
        if currentOptionID == nil || option(currentOptionID) == nil {
            currentOptionID = (catalog.first { installed.contains($0.id) } ?? catalog.first { $0.isRecommended } ?? catalog.first)?.id
        }
    }

    public func consumeLaunchCrashMarker() -> Bool {
        guard let marker = persistence.loadMarker else { return false }
        crashedLoadOptionID = marker
        persistence.setLoadMarker(nil)
        return true
    }

    /// Prepares the current model, then runs `then`. Sent messages wait here instead of being refused.
    public func loadModel(then: (@MainActor () -> Void)? = nil) {
        guard let id = currentOptionID, !isRemote(), installed.contains(id) else {
            then?()
            return
        }
        if loadedOptionID == id && loadingOptionID == nil {
            then?()
            return
        }
        if let then { pendingAfterLoad.append(then) }
        if loadingOptionID == id || hasActiveLocalReply() { return }
        let previousLoaded = loadedOptionID ?? swapFromOptionID
        let fallback = (previousLoaded == id) ? nil : previousLoaded
        startLoad(id, fallback: fallback, isSwitch: fallback != nil)
    }

    private func startLoad(_ id: String, fallback: String?, isSwitch: Bool) {
        loadGeneration &+= 1
        let generation = loadGeneration
        let previous = loadTask
        previous?.cancel()

        loadedOptionID = nil
        swapFromOptionID = isSwitch ? fallback : nil
        loadingOptionID = id
        loadPhase = .draining
        crashedLoadOptionID = nil
        persistence.setLoadMarker(id)

        let engine = localEngine
        let drain = drainLocalEngine
        loadTask = Task { [weak self] in
            _ = await previous?.value
            guard let self else { return }
            if Task.isCancelled || self.loadGeneration != generation {
                if self.loadingOptionID == nil {
                    await drain()
                    await engine.unload()
                }
                return
            }

            await drain()
            if Task.isCancelled || self.loadGeneration != generation {
                if self.loadingOptionID == nil {
                    await engine.unload()
                }
                return
            }

            self.loadPhase = .unloading
            await engine.unload()
            if Task.isCancelled || self.loadGeneration != generation {
                return
            }

            self.loadPhase = .loading
            do {
                try await engine.load(optionID: id)
                if Task.isCancelled || self.loadGeneration != generation {
                    await engine.unload()
                    return
                }
                self.loadSucceeded(id, generation: generation)
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, self.loadGeneration == generation else { return }
                self.loadFailed(id, fallback: fallback, generation: generation)
            }
        }
    }

    private func loadSucceeded(_ id: String, generation: UInt64) {
        guard loadGeneration == generation else { return }
        if swapFailure?.restoredTo == nil { swapFailure = nil }
        loadedOptionID = id
        loadingOptionID = nil
        swapFromOptionID = nil
        loadPhase = .idle
        persistence.setLoadMarker(nil)
        onLoadSucceeded()
        let waiting = pendingAfterLoad
        pendingAfterLoad = []
        waiting.forEach { $0() }
    }

    private func loadFailed(_ id: String, fallback: String?, generation: UInt64) {
        guard loadGeneration == generation else { return }
        loadedOptionID = nil
        if let fallback {
            swapFailure = SwapFailure(optionID: id, restoredTo: fallback)
            currentOptionID = fallback
            startLoad(fallback, fallback: nil, isSwitch: false)
            return
        }
        // With nothing to fall back on, whatever was waiting keeps waiting for a retry.
        swapFailure = SwapFailure(optionID: swapFailure?.optionID ?? id, restoredTo: nil)
        loadingOptionID = nil
        swapFromOptionID = nil
        loadPhase = .idle
        persistence.setLoadMarker(nil)
    }

    public func retryLoad() {
        swapFailure = nil
        crashedLoadOptionID = nil
        loadModel()
    }

    public func dismissSwapFailure() { swapFailure = nil }

    public func clearPendingAfterLoad() {
        pendingAfterLoad = []
    }

    /// Stops any active local model load (for example when switching to remote).
    public func cancelInFlightLoad() {
        guard loadingOptionID != nil else { return }
        loadGeneration &+= 1
        loadTask?.cancel()
        loadingOptionID = nil
        swapFromOptionID = nil
        loadPhase = .idle
        persistence.setLoadMarker(nil)
    }

    /// Unloads the currently loaded local model from memory while keeping its files and selection intact.
    public func releaseLoadedModel() {
        guard !isRemote(), loadedOptionID != nil, loadingOptionID == nil, !hasActiveLocalReply() else { return }
        loadGeneration &+= 1
        let generation = loadGeneration
        let previous = loadTask
        previous?.cancel()

        loadedOptionID = nil
        swapFromOptionID = nil
        loadPhase = .unloading
        persistence.setLoadMarker(nil)

        let engine = localEngine
        let drain = drainLocalEngine
        loadTask = Task { [weak self] in
            _ = await previous?.value
            guard let self else { return }
            await drain()
            guard !Task.isCancelled, self.loadGeneration == generation else { return }
            await engine.unload()
            guard !Task.isCancelled, self.loadGeneration == generation else { return }
            self.loadPhase = .idle
            self.onShowNotice(.modelReleased, nil)
        }
    }

    /// Switches every conversation to this model. Caller handles active-reply confirmation before invoking.
    public func selectModel(_ id: String) {
        guard currentOptionID != id else { return }
        swapFailure = nil
        currentOptionID = id
        onPersist()
        loadModel()
    }

    /// Goes back to the previous model, which was already released or in transition.
    public func cancelLoad() {
        guard let back = swapFromOptionID, loadingOptionID != nil else { return }
        currentOptionID = back
        startLoad(back, fallback: nil, isSwitch: false)
        onPersist()
        if let name = option(back)?.name { onShowNotice(.loadCancelled(backTo: name), nil) }
    }

    public func removeModel(_ id: String) {
        guard id != currentOptionID, let model = option(id) else { return }
        installed.remove(id)
        let store = modelStore
        Task { await store.remove(optionID: id) }
        onShowNotice(.modelRemoved(name: model.name), nil)
    }

    public func startDownload(_ id: String) {
        guard download == nil else { return }
        if isOffline() {
            onShowNotice(.offlineBlocksDownload, ToastAction(kind: .turnOffOffline) { [weak self] in
                self?.onTurnOffOfflineForDownload(id)
            })
            return
        }
        download = DownloadState(optionID: id, fraction: 0, status: .running)
        onDownloadStarted(option(id)?.name ?? id)
        let store = modelStore
        let allowsCellular = !wifiOnly()
        Task { [weak self] in
            let handle = await store.download(optionID: id, allowsCellular: allowsCellular)
            self?.downloadHandle = handle
            for await update in handle.updates {
                self?.download?.fraction = update.fraction
                self?.download?.status = update.status
                if update.status == .finished { self?.finishDownload(id) }
            }
        }
    }

    public func pauseDownload() {
        guard let handle = downloadHandle else { return }
        Task { await handle.pause() }
    }

    public func resumeDownload(allowsCellular: Bool = false) {
        guard let handle = downloadHandle else { return }
        let cellular = allowsCellular || !wifiOnly()
        download?.status = .running
        Task { await handle.resume(allowsCellular: cellular) }
    }

    public func cancelDownload() {
        guard let handle = downloadHandle else { return }
        Task { await handle.cancel() }
        download = nil
        downloadHandle = nil
        onDownloadCancelledInOnboarding()
    }

    private func finishDownload(_ id: String) {
        // One spec per model: the new file replaces the old one.
        let replaced = installed.first { option($0)?.modelID == option(id)?.modelID && $0 != id }
        installed.insert(id)
        if let replaced {
            installed.remove(replaced)
            let store = modelStore
            Task { await store.remove(optionID: replaced) }
            if currentOptionID == replaced { currentOptionID = id }
            if loadedOptionID == replaced { loadedOptionID = nil }
            if swapFromOptionID == replaced { swapFromOptionID = nil }
        }
        download = nil
        downloadHandle = nil
        onDownloadFinished(id)
        loadModel()
    }
}
