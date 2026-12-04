import Foundation
import Synchronization
import Testing
@testable import MiniCPMCore

private let v46 = "minicpm-v-4.6:q4"
private let v45 = "minicpm-v-4.5:q4"

private actor DrainSpyEngine: Engine {
    private nonisolated let activeGenerate = Mutex<(id: UUID, task: Task<Void, Never>)?>(nil)
    private var loadContinuations: [(id: String, continuation: CheckedContinuation<Void, any Error>)] = []
    private var genContinuation: CheckedContinuation<Void, Never>?
    private var prepContinuation: CheckedContinuation<Void, any Error>?

    var holdLoad = false
    var holdGenerateDrain = false
    var holdPrepare = false

    private(set) var loadedInEngine: String?
    private(set) var loadCalls: [String] = []
    private(set) var unloadCount = 0
    private(set) var generateCalls: [GenerateRequest] = []

    private var activeGenerates = 0
    private var activePrepares = 0
    private(set) var unloadWhileGenerating = false
    private(set) var loadWhileGenerating = false
    private(set) var unloadWhilePreparing = false
    private(set) var generateOverlapped = false
    private(set) var loadOverlappedUnload = false

    func setHoldLoad(_ hold: Bool) { holdLoad = hold }
    func setHoldGenerateDrain(_ hold: Bool) { holdGenerateDrain = hold }
    func setHoldPrepare(_ hold: Bool) { holdPrepare = hold }

    func probe() -> DeviceProfile {
        DeviceProfile(canRun: true, isResponding: true, memoryGB: 8, freeStorageGB: 38)
    }

    func load(optionID: String) async throws {
        loadCalls.append(optionID)
        if activeGenerates > 0 { loadWhileGenerating = true }
        if loadedInEngine != nil { loadOverlappedUnload = true }
        if holdLoad {
            try await withCheckedThrowingContinuation { continuation in
                loadContinuations.append((optionID, continuation))
            }
        }
        loadedInEngine = optionID
    }

    func finishNextLoad(throwing error: (any Error)? = nil) {
        guard !loadContinuations.isEmpty else { return }
        let next = loadContinuations.removeFirst()
        if let error {
            next.continuation.resume(throwing: error)
        } else {
            next.continuation.resume()
        }
    }

    var pendingLoadCount: Int { loadContinuations.count }

    func unload() async {
        unloadCount += 1
        if activeGenerates > 0 { unloadWhileGenerating = true }
        if activePrepares > 0 { unloadWhilePreparing = true }
        loadedInEngine = nil
    }

    func prepareImage(_ file: URL) async throws -> PreparedImage {
        activePrepares += 1
        defer { activePrepares -= 1 }
        if holdPrepare {
            try await withCheckedThrowingContinuation { continuation in
                prepContinuation = continuation
            }
        }
        return PreparedImage()
    }

    func finishPrepare() {
        prepContinuation?.resume()
        prepContinuation = nil
    }

    var isPreparing: Bool { activePrepares > 0 }
    var isGenerating: Bool { activeGenerates > 0 }

    private func beginGenerate(_ request: GenerateRequest) -> Bool {
        generateCalls.append(request)
        if activeGenerates > 0 { generateOverlapped = true }
        activeGenerates += 1
        return holdGenerateDrain
    }

    private func holdGenerateUntilReleased() async {
        await withCheckedContinuation { continuation in
            genContinuation = continuation
        }
    }

    private func endGenerate() {
        activeGenerates -= 1
    }

    func releaseGenerateDrain() {
        genContinuation?.resume()
        genContinuation = nil
    }

    func drain() async {
        if let task = activeGenerate.withLock({ $0?.task }) {
            await task.value
        }
    }

    nonisolated func generate(_ request: GenerateRequest) -> AsyncThrowingStream<GenerationEvent, any Error> {
        AsyncThrowingStream { continuation in
            let id = UUID()
            let task = Task {
                defer {
                    self.activeGenerate.withLock { current in
                        if current?.id == id { current = nil }
                    }
                }
                let shouldHold = await self.beginGenerate(request)
                if shouldHold {
                    await self.holdGenerateUntilReleased()
                }
                await self.endGenerate()
                if Task.isCancelled {
                    continuation.finish(throwing: CancellationError())
                } else {
                    continuation.yield(.text(delta: "ok"))
                    continuation.yield(.done(tokensPerSecond: 10, seconds: 0.1))
                    continuation.finish()
                }
            }
            activeGenerate.withLock { $0 = (id, task) }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

private actor SerialBackupSpy: BackupService {
    private var backup = BackupState(isOn: true, hasCloudCopy: true)
    private(set) var calls: [String] = []
    private var activeCount = 0
    private(set) var maxConcurrent = 0
    private var disableGate: CheckedContinuation<Void, Never>?
    private var uploadGate: CheckedContinuation<Void, Never>?
    var holdDisable = false
    var holdUpload = false

    func setHoldDisable(_ hold: Bool) { holdDisable = hold }
    func setHoldUpload(_ hold: Bool) { holdUpload = hold }

    func state() -> BackupState { backup }

    private func enter(_ name: String) {
        calls.append(name)
        activeCount += 1
        maxConcurrent = max(maxConcurrent, activeCount)
    }

    private func leave() {
        activeCount -= 1
    }

    func enable() {
        enter("enable")
        backup.isOn = true
        leave()
    }

    func disable() async {
        enter("disable")
        if holdDisable {
            await withCheckedContinuation { continuation in
                disableGate = continuation
            }
        }
        backup.isOn = false
        leave()
    }

    func releaseDisable() {
        disableGate?.resume()
        disableGate = nil
    }

    private func runUpload(continuation: AsyncThrowingStream<Double, any Error>.Continuation) async {
        enter("upload")
        if holdUpload {
            await withCheckedContinuation { gate in
                uploadGate = gate
            }
        }
        leave()
        if Task.isCancelled {
            continuation.finish(throwing: CancellationError())
        } else {
            backup.hasCloudCopy = true
            continuation.yield(1)
            continuation.finish()
        }
    }

    func releaseUpload() {
        uploadGate?.resume()
        uploadGate = nil
    }

    nonisolated func backUp(_ contents: BackupContents) -> AsyncThrowingStream<Double, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task { await self.runUpload(continuation: continuation) }
            continuation.onTermination = { _ in
                task.cancel()
                Task { await self.releaseUpload() }
            }
        }
    }

    func restore() async throws -> BackupContents {
        enter("restore")
        try? await Task.sleep(for: .milliseconds(25))
        leave()
        return BackupContents()
    }

    func deleteCloudCopy() {
        enter("delete")
        backup.hasCloudCopy = false
        leave()
    }
}

private struct OmniCatalogStore: ModelStore {
    let options: [ModelOption]
    let installedIDs: [String]

    func catalog(device: DeviceProfile) -> [ModelOption] { options }
    func installed() -> [String] { installedIDs }
    func download(optionID: String, allowsCellular: Bool) -> any DownloadHandle {
        StubDownload(tick: .zero) {}
    }
    func remove(optionID: String) {}
}

@MainActor
@Suite struct StateMachineVerification {
    @Test func switchClearsLoadedImmediatelyAndPreservesSwapFromForMidLoadSwitchBack() async {
        let engine = DrainSpyEngine()
        let persistence = InMemoryPersistence(snapshot: {
            var s = Snapshot()
            s.onboarded = true
            s.optionID = v46
            return s
        }())
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46, v45], tick: .zero),
            persistence: persistence
        )
        await app.start()
        await settled { app.loadedOptionID == v46 && app.loadingOptionID == nil }

        await engine.setHoldLoad(true)
        app.setModel(v45)
        #expect(app.loadedOptionID == nil)
        #expect(app.swapFromOptionID == v46)
        #expect(app.loadingOptionID == v45)
        #expect(app.headStatus == .switching)
        if case .switching(let target)? = app.banner {
            #expect(target.id == v45)
        } else {
            #expect(Bool(false))
        }

        await settled { await engine.pendingLoadCount == 1 }
        // Switching back to the original model mid-load must NOT skip reload.
        app.setModel(v46)
        #expect(app.currentOptionID == v46)
        #expect(app.loadingOptionID == v46)
        #expect(app.swapFromOptionID == nil)

        // Release the stale v45 load: it must unload itself and never mark v45 loaded.
        await engine.finishNextLoad()
        await settled { await engine.pendingLoadCount == 1 }
        #expect(app.loadedOptionID == nil)

        // Release the v46 reload.
        await engine.finishNextLoad()
        await settled { app.loadingOptionID == nil && app.loadedOptionID == v46 }
        #expect(await engine.loadedInEngine == v46)
    }

    @Test func cancelLoadDuringSwitchTransitionsToPreparingAndRestoresPreviousModel() async {
        let engine = DrainSpyEngine()
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46, v45], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                return s
            }())
        )
        await app.start()
        await settled { app.loadedOptionID == v46 && app.loadingOptionID == nil }

        await engine.setHoldLoad(true)
        app.setModel(v45)
        await settled { await engine.pendingLoadCount == 1 }

        app.cancelLoad()
        #expect(app.currentOptionID == v46)
        #expect(app.swapFromOptionID == nil)
        #expect(app.headStatus == .preparing)

        await engine.finishNextLoad()
        await settled { await engine.pendingLoadCount == 1 }
        await engine.finishNextLoad()
        await settled { app.loadingOptionID == nil && app.loadedOptionID == v46 }
        #expect(await engine.loadedInEngine == v46)
    }

    @Test func stopAndSwitchDrainsNativeGenerateBeforeUnloadAndLoad() async {
        let engine = DrainSpyEngine()
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46, v45], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                return s
            }())
        )
        await app.start()
        await settled { app.loadedOptionID == v46 }

        await engine.setHoldGenerateDrain(true)
        app.draftText = "长回答"
        app.send()
        await settled { await engine.isGenerating }

        app.setModel(v45)
        #expect(app.toast?.notice == .replyNotFinished)
        app.runToastAction()
        #expect(app.reply == nil)
        #expect(app.loadPhase == .draining)

        // While generate is still draining, unload/load must not execute.
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await engine.unloadCount == 1) // only initial cold-start unload
        #expect(await engine.loadCalls == [v46])

        await engine.releaseGenerateDrain()
        await settled { app.loadingOptionID == nil && app.loadedOptionID == v45 }
        #expect(await engine.unloadWhileGenerating == false)
        #expect(await engine.loadWhileGenerating == false)
    }

    @Test func rapidStopAndSendDrainsPreviousNativeGenerateBeforeStartingNext() async {
        let engine = DrainSpyEngine()
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                return s
            }())
        )
        await app.start()
        await settled { app.loadedOptionID == v46 }

        await engine.setHoldGenerateDrain(true)
        app.draftText = "第一问"
        app.send()
        await settled { await engine.isGenerating }

        app.stopReply()
        await engine.setHoldGenerateDrain(false)
        app.draftText = "第二问"
        app.send()

        try? await Task.sleep(for: .milliseconds(25))
        #expect(await engine.generateCalls.count == 1)

        await engine.releaseGenerateDrain()
        await settled {
            let count = await engine.generateCalls.count
            return app.reply == nil && count == 2
        }
        #expect(await engine.generateOverlapped == false)
    }

    @Test func setModelWaitsForInFlightPrepareImageDrainBeforeUnload() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let name = "\(UUID().uuidString)-photo.jpg"
        try Data("img".utf8).write(to: directory.appendingPathComponent(name))
        let image = MiniCPMCore.Attachment(kind: .image, name: "photo.jpg", byteCount: 3, storedFileName: name)

        let engine = DrainSpyEngine()
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46, v45], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                return s
            }()),
            attachmentsDirectory: directory
        )
        await app.start()
        await settled { app.loadedOptionID == v46 }

        await engine.setHoldPrepare(true)
        app.addAttachment(image, to: app.currentID)
        await settled { await engine.isPreparing }

        app.setModel(v45)
        try? await Task.sleep(for: .milliseconds(30))
        #expect(await engine.unloadCount == 1)

        await engine.finishPrepare()
        await settled { app.loadingOptionID == nil && app.loadedOptionID == v45 }
        #expect(await engine.unloadWhilePreparing == false)
    }

    @Test func switchingToRemoteWhileLocalLoadingCancelsQueueAndHidesLocalLoadStatus() async {
        let localEngine = DrainSpyEngine()
        let remoteEngine = DrainSpyEngine()
        let app = AppModel(
            localEngine: localEngine,
            remoteEngine: remoteEngine,
            modelStore: StubModelStore(installed: [v46], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                s.remoteURL = "wss://gpu.example.com"
                return s
            }())
        )
        await localEngine.setHoldLoad(true)
        let startTask = Task { await app.start() }
        await settled { await localEngine.pendingLoadCount == 1 }
        await startTask.value

        app.draftText = "本地排队中"
        app.send()
        #expect(app.isQueued)

        app.setPlace(.remote)
        #expect(!app.isQueued)
        #expect(app.loadingOptionID == nil)
        #expect(app.swapFromOptionID == nil)
        #expect(app.headStatus == .place(model: "V 4.6", remote: true))
        guard case .user(let failedUser) = app.current.items.last else { return #expect(Bool(false)) }
        #expect(failedUser.failed)

        // Release cancelled local load: must never dispatch queued reply to remote engine.
        await localEngine.finishNextLoad()
        try? await Task.sleep(for: .milliseconds(25))
        #expect(await remoteEngine.generateCalls.isEmpty)
        #expect(app.reply == nil)

        // Undo back to local: reloads local model cleanly.
        app.runToastAction()
        #expect(app.place == .local)
        await settled { await localEngine.pendingLoadCount == 1 }
        await localEngine.finishNextLoad()
        await settled { app.loadingOptionID == nil && app.loadedOptionID == v46 }
    }

    @Test func leavingTemporaryChatWithQueuedReplyNeverStartsOrphanReplyAfterLoad() async {
        let engine = DrainSpyEngine()
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                return s
            }())
        )
        await engine.setHoldLoad(true)
        await app.start()
        await settled { await engine.pendingLoadCount == 1 }

        app.toggleTemporary()
        let tempID = app.currentID
        app.draftText = "临时排队"
        app.send()
        #expect(app.isQueued)

        app.newConversation()
        #expect(!app.isQueued)
        #expect(!app.conversations.contains { $0.id == tempID })

        await engine.finishNextLoad()
        await settled { app.loadingOptionID == nil && app.loadedOptionID == v46 }
        #expect(await engine.generateCalls.isEmpty)
        #expect(app.reply == nil)
    }

    @Test func backupOperationsAreStrictlySerializedAtServiceBoundary() async {
        let spy = SerialBackupSpy()
        let (app, _, _) = await makeApp(services: AppServices(backup: spy))

        await spy.setHoldUpload(true)
        let upload = Task { await app.backUpNow() }
        await settled { await spy.calls.contains("upload") }

        let restore = Task { await app.restoreBackup() }
        try? await Task.sleep(for: .milliseconds(20))
        #expect(await !spy.calls.contains("restore"))

        await app.disableBackup()
        await upload.value
        await restore.value

        #expect(await spy.maxConcurrent == 1)
    }

    @Test func turningOfflineDuringDeleteCloudCopyBlocksDeletionAndKeepsBackupOff() async {
        let spy = SerialBackupSpy()
        let (app, _, _) = await makeApp(services: AppServices(backup: spy))

        await spy.setHoldDisable(true)
        let deleteTask = Task { await app.deleteCloudCopy() }
        await settled { await spy.calls == ["disable"] }

        app.prefs.offlineMode = true
        await spy.releaseDisable()
        await deleteTask.value

        #expect(await spy.calls == ["disable"])
        #expect(!app.backupOn)
        #expect(app.backup.hasCloudCopy)
        #expect(app.toast?.notice == .backupPaused)
    }

    @Test func turningOfflineImmediatelyAfterEnableBlocksServiceEnableCall() async {
        let spy = SerialBackupSpy()
        let (app, _, _) = await makeApp(services: AppServices(backup: spy))

        app.prefs.offlineMode = true
        await app.enableBackup()

        #expect(await spy.calls.isEmpty)
        #expect(app.toast?.notice == .backupPaused)
    }

    @Test func remoteNotSetBlocksSendingAndPreservesDraft() async {
        let (app, _, _) = await makeApp { $0.place = .remote; $0.remoteURL = "" }
        #expect(app.backendState == .remoteNotSet)
        #expect(app.cannotSend)
        app.draftText = "未填地址保留草稿"
        app.send()
        #expect(app.draftText == "未填地址保留草稿")
        #expect(app.current.isBlank)
    }

    @Test func canIntersectsModelCapabilitiesWithCurrentStageSupport() async {
        let omniOption = ModelOption(
            id: "minicpm-o-4.5:q4",
            modelID: "minicpm-o-4.5",
            name: "MiniCPM-o 4.5",
            shortName: "o 4.5",
            kind: .omni,
            capabilities: [.image, .video, .audio, .speech, .live],
            specLabel: "轻量",
            specTag: "Q4",
            sizeGB: 5.0,
            memoryGB: 7.0,
            isRecommended: true,
            loadSeconds: 8
        )
        let store = OmniCatalogStore(options: [omniOption], installedIDs: [omniOption.id])
        var snapshot = Snapshot()
        snapshot.onboarded = true
        snapshot.optionID = omniOption.id
        let app = AppModel(
            localEngine: StubEngine(options: .instant),
            remoteEngine: StubEngine(options: .instant),
            modelStore: store,
            persistence: InMemoryPersistence(snapshot: snapshot)
        )
        await app.start()
        await settled { app.loadingOptionID == nil }

        #expect(app.can(.image))
        #expect(app.can(.video))
        #expect(!app.can(.audio))
        #expect(!app.can(.speech))
        #expect(!app.can(.live))
    }

    @Test func releaseLoadedModelDrainsAndUnloadsWhenIdleThenReloadsOnNextSend() async {
        let engine = DrainSpyEngine()
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                return s
            }())
        )
        await app.start()
        await settled { app.loadedOptionID == v46 && app.loadingOptionID == nil }

        app.releaseLoadedModel()
        #expect(app.loadedOptionID == nil)
        await settled { await engine.loadedInEngine == nil && app.loadPhase == .idle }
        #expect(app.toast?.notice == .modelReleased)
        #expect(app.currentOptionID == v46)

        app.draftText = "重新载入后发送"
        app.send()
        await settled { app.loadedOptionID == v46 && app.reply == nil && app.current.items.count == 2 }
        #expect(await engine.loadedInEngine == v46)
    }

    @Test func releaseLoadedModelIsRefusedDuringActiveLocalReply() async {
        let engine = DrainSpyEngine()
        let app = AppModel(
            localEngine: engine,
            remoteEngine: DrainSpyEngine(),
            modelStore: StubModelStore(installed: [v46], tick: .zero),
            persistence: InMemoryPersistence(snapshot: {
                var s = Snapshot()
                s.onboarded = true
                s.optionID = v46
                return s
            }())
        )
        await app.start()
        await settled { app.loadedOptionID == v46 && app.loadingOptionID == nil }

        await engine.setHoldGenerateDrain(true)
        app.draftText = "生成中不要卸载"
        app.send()
        await settled { await engine.isGenerating }

        let unloadsBefore = await engine.unloadCount
        app.releaseLoadedModel()
        try? await Task.sleep(for: .milliseconds(25))
        #expect(app.loadedOptionID == v46)
        #expect(await engine.unloadCount == unloadsBefore)

        await engine.releaseGenerateDrain()
        await settled { app.reply == nil }
    }
}
