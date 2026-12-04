import Foundation
import Observation

// State and rules of the client. Words live in the app layer: everything here that reaches
// the screen is a typed value, so the rules can be tested and the copy can be translated.
// The product rules are docs/02-structure.md, docs/03-state-spec.md and docs/04-privacy.md.

@MainActor
@Observable
public final class AppModel {
    public static let stageOneCapabilities: Set<Capability> = [.image, .video]

    @ObservationIgnored internal let localEngine: any Engine
    @ObservationIgnored internal let remoteEngine: any Engine
    @ObservationIgnored internal let modelStore: any ModelStore
    @ObservationIgnored internal let persistence: any Persistence
    @ObservationIgnored internal let services: AppServices
    @ObservationIgnored internal let attachmentsDirectory: URL
    @ObservationIgnored private let recoveredSnapshot: Bool
    @ObservationIgnored public let supportedCapabilities: Set<Capability>

    @ObservationIgnored public let resources: ResourceMonitor
    @ObservationIgnored public let models: ModelLifecycle
    @ObservationIgnored public let backupController: BackupCoordinator

    public internal(set) var onboarding: OnboardingStep?
    public internal(set) var conversations: [Conversation]
    public internal(set) var currentID: UUID
    public internal(set) var drafts: [UUID: Draft] = [:]

    public internal(set) var place: Place
    public var remoteURL: String { didSet { persist() } }
    public var hasRemoteToken = false

    public internal(set) var reply: ReplyState?
    /// A sent message waiting for the model. One at a time: a second send during the wait stays in the box.
    public internal(set) var isQueued = false
    public internal(set) var toast: Toast?
    public var permissionDenied: PermissionKind?
    public var thinking = false
    public var settingsRoute: SettingsPage?

    public var prefs: Prefs {
        didSet {
            if prefs.offlineMode != oldValue.offlineMode {
                backupController.handleOfflineModeChange(isOffline: prefs.offlineMode)
            }
            persist()
        }
    }
    public var persona: String { didSet { persist() } }
    public internal(set) var memories: [String]
    public var hiddenScenes: Set<SceneID> { didSet { persist() } }
    public internal(set) var preset: Preset
    public internal(set) var params: GenerationParams
    public internal(set) var networkLog: [NetworkRecord]

    /// The picked file could not be read. Shown in settings; conversations stay as they were.
    public internal(set) var importFailed = false
    public var exportFile: ExportedFile?
    public var isPickingImport = false
    public internal(set) var isLocked = false

    @ObservationIgnored internal var onboarded: Bool
    @ObservationIgnored private var started = false
    @ObservationIgnored internal var activeReplyTask: Task<Void, Never>?
    @ObservationIgnored internal var activeReplyPlace: Place?
    @ObservationIgnored internal var replyGeneration: UInt64 = 0
    @ObservationIgnored internal var prepareTasks: [UUID: Task<PreparedImage, any Error>] = [:]
    @ObservationIgnored internal var drainingPrepareTasks: [UUID: Task<PreparedImage, any Error>] = [:]
    @ObservationIgnored internal var draftSaveTask: Task<Void, Never>?
    @ObservationIgnored internal var deletionTasks: [UUID: Task<Void, Never>] = [:]
    @ObservationIgnored internal var undoAttachments: [UUID: [Attachment]] = [:]
    @ObservationIgnored internal var queuedConversationID: UUID?
    @ObservationIgnored internal var queuedUserID: UUID?
    @ObservationIgnored internal var leftAt: Date?

    public init(
        localEngine: any Engine,
        remoteEngine: any Engine,
        modelStore: any ModelStore,
        persistence: any Persistence,
        services: AppServices = .unconnected,
        attachmentsDirectory: URL = AppPaths.attachments,
        supportedCapabilities: Set<Capability> = AppModel.stageOneCapabilities
    ) {
        self.localEngine = localEngine
        self.remoteEngine = remoteEngine
        self.modelStore = modelStore
        self.persistence = persistence
        self.services = services
        self.attachmentsDirectory = attachmentsDirectory
        self.supportedCapabilities = supportedCapabilities

        let recovered = persistence.load()
        recoveredSnapshot = recovered != nil
        let saved = recovered ?? Snapshot()
        onboarded = saved.onboarded
        prefs = saved.prefs
        persona = saved.persona
        memories = saved.memories
        hiddenScenes = saved.hiddenScenes
        preset = saved.preset
        params = saved.params
        place = saved.place
        remoteURL = saved.remoteURL
        networkLog = saved.networkLog

        resources = ResourceMonitor()
        models = ModelLifecycle(
            localEngine: localEngine,
            modelStore: modelStore,
            persistence: persistence,
            initialOptionID: saved.optionID
        )
        backupController = BackupCoordinator(service: services.backup)

        let kept = saved.conversations.filter { !$0.isTemporary }
        let keptIDs = Set(kept.map(\.id))
        var restoredDrafts = (saved.drafts ?? [:]).filter { keptIDs.contains($0.key) && saved.prefs.keepHistory }
        for id in Array(restoredDrafts.keys) {
            for index in restoredDrafts[id]!.attachments.indices {
                restoredDrafts[id]!.attachments[index].isProcessing = false
            }
        }
        let blank = Conversation(scene: saved.prefs.defaultScene, isTemporary: saved.prefs.temporaryByDefault)
        if saved.prefs.openTo == .last, let last = saved.currentID, keptIDs.contains(last) {
            conversations = kept
            currentID = last
        } else {
            conversations = [blank] + kept
            currentID = blank.id
        }
        drafts = restoredDrafts

        wireCoordinators()
    }

    private func wireCoordinators() {
        models.isRemote = { [weak self] in self?.isRemote ?? false }
        models.hasActiveLocalReply = { [weak self] in
            guard let self else { return false }
            return self.reply != nil && self.activeReplyPlace == .local
        }
        models.isOffline = { [weak self] in self?.prefs.offlineMode ?? false }
        models.wifiOnly = { [weak self] in self?.prefs.wifiOnly ?? true }
        models.drainLocalEngine = { [weak self] in
            await self?.drainLocalEngine()
        }
        models.onLoadSucceeded = { [weak self] in
            guard let self else { return }
            self.prepareDraft(in: self.currentID)
        }
        models.onDownloadStarted = { [weak self] detail in
            self?.networkLog.insert(NetworkRecord(kind: .modelDownload, detail: detail), at: 0)
        }
        models.onDownloadFinished = { [weak self] id in
            guard let self else { return }
            if self.onboarding != nil { self.leaveOnboarding() }
            self.persist()
            if let name = self.option(id)?.name { self.show(.modelReady(name: name)) }
        }
        models.onDownloadCancelledInOnboarding = { [weak self] in
            guard let self else { return }
            if self.onboarding == .download { self.onboarding = .model }
        }
        models.onPersist = { [weak self] in self?.persist() }
        models.onShowNotice = { [weak self] notice, action in self?.show(notice, action: action) }
        models.onTurnOffOfflineForDownload = { [weak self] id in
            self?.prefs.offlineMode = false
            self?.startDownload(id)
        }

        backupController.isOffline = { [weak self] in self?.prefs.offlineMode ?? false }
        backupController.makeContents = { [weak self] in
            guard let self else { return BackupContents() }
            return BackupContents(
                conversations: self.conversations.filter { !$0.isTemporary && !$0.isBlank },
                memories: self.memories
            )
        }
        backupController.onRestoreMerge = { [weak self] found in
            guard let self else { return 0 }
            let added = self.merge(found.conversations)
            for memory in found.memories where !self.memories.contains(memory) { self.memories.append(memory) }
            self.persist()
            return added.count
        }
        backupController.onUploadCompleted = { [weak self] in
            guard let self else { return }
            self.networkLog.insert(NetworkRecord(kind: .backup, detail: ""), at: 0)
            self.persist()
        }
        backupController.onShowNotice = { [weak self] notice, action in self?.show(notice, action: action) }
    }

    /// The stubbed app. Swap the engines and store here when the real ones exist.
    public static func stubbed(arguments: [String] = []) -> AppModel {
        let options = StubOptions(arguments: arguments)
        let services: AppServices = options.demoServices
            ? .demo(backup: options.backupStatus, conditions: options.conditions, lockPasses: options.lockPasses)
            : .unconnected
        if options.isWalkthrough {
            return walkthrough(options: options, services: services)
        }
        return AppModel(
            localEngine: StubEngine(options: options),
            remoteEngine: StubEngine(options: options),
            modelStore: StubModelStore(file: AppPaths.root.appendingPathComponent("stub-installed.json")),
            persistence: JSONFilePersistence(),
            services: services
        )
    }

    /// For theme and settings screenshots: everything lives in memory, so nothing a person saved is read or changed.
    private static func walkthrough(options: StubOptions, services: AppServices) -> AppModel {
        let first = "minicpm-v-4.6:q4", second = "minicpm-v-4.5:q4"
        var snapshot = Snapshot()
        snapshot.onboarded = true
        snapshot.optionID = first
        if let themeID = options.themeID { snapshot.prefs.themeID = themeID }
        if let appearance = options.appearance { snapshot.prefs.appearance = appearance }
        if let accent = options.accentPreference { snapshot.prefs.accentPreference = accent }
        if options.richSampleChat {
            snapshot.prefs.openTo = .last
            var chat = Conversation(scene: .life)
            chat.title = "体检报告"
            chat.autoTitle = false
            chat.place = "local"
            chat.items = [
                .user(UserMessage(text: "帮我看看这份体检报告的关键指标，并给一段解析脚本")),
                .assistant({
                    var reply = AssistantMessage(modelName: "MiniCPM-V 4.6")
                    reply.text = sampleReply
                    reply.stats = ReplyStats(tokensPerSecond: 46.2, seconds: 2.1, firstTokenSeconds: 0.34, outputTokens: 168, preset: .balanced)
                    return reply
                }()),
            ]
            snapshot.conversations = [chat]
            snapshot.currentID = chat.id
        }
        var instant = options
        instant.loadDelay = .milliseconds(150)
        let model = AppModel(
            localEngine: StubEngine(options: instant),
            remoteEngine: StubEngine(options: instant),
            modelStore: StubModelStore(installed: [first, second], tick: .zero),
            persistence: InMemoryPersistence(snapshot: snapshot),
            services: services
        )
        model.settingsRoute = options.initialSettings
        return model
    }

    private static let sampleReply = """
    ## 关键指标

    **空腹血糖**略高于参考范围，其余大多正常。这份解读只帮助理解，不能替代医生。

    | 项目 | 结果 | 参考范围 |
    |---|---|---|
    | 空腹血糖 | **6.4** | 3.9–6.1 |
    | 总胆固醇 | 5.3 | < 5.2 |
    | 尿酸 | 342 | 208–428 |

    需要把几次体检的数字放在一起看，可以用下面这段脚本：

    ```python
    import csv

    LIMITS = {"glucose": (3.9, 6.1), "cholesterol": (0, 5.2)}

    def flag(name, value):
        low, high = LIMITS[name]
        return "ok" if low <= value <= high else "check"
    ```
    """


    /// Reads the device and starts preparing the model right away: the wait passes while the user types.
    public func start() async {
        guard !started else { return }
        started = true
        if recoveredSnapshot { removeOrphanedAttachments() }
        // Before anything renders, so content never flashes ahead of the lock.
        isLocked = prefs.appLock && services.lock.isAvailable
        resources.watchConditions(services.conditions)
        await backupController.loadInitialState()
        let profile = await resources.probe(using: localEngine)
        await models.refreshCatalog(profile: profile)
        guard onboarded else {
            onboarding = .welcome
            return
        }
        // A model too big for the device would crash every launch, so a load that died is not retried by itself.
        if models.consumeLaunchCrashMarker() { return }
        loadModel()
    }

    // MARK: Forwarded subdomain state

    public var device: DeviceProfile? { resources.device }
    public var isResponding: Bool { resources.isResponding }
    public var isScreenCaptured: Bool { resources.isScreenCaptured }
    public var thermal: ThermalLevel { resources.thermal }

    public var catalog: [ModelOption] { models.catalog }
    public var installed: Set<String> { models.installed }
    public var download: DownloadState? { models.download }
    public var currentOptionID: String? { models.currentOptionID }
    public var loadedOptionID: String? { models.loadedOptionID }
    public var loadingOptionID: String? { models.loadingOptionID }
    public var swapFromOptionID: String? { models.swapFromOptionID }
    public var loadPhase: ModelLoadPhase { models.loadPhase }
    public var swapFailure: SwapFailure? { models.swapFailure }
    public var crashedLoadOptionID: String? { models.crashedLoadOptionID }
    public var modelChoices: [ModelOption] { models.modelChoices }
    public func option(_ id: String?) -> ModelOption? { models.option(id) }

    public internal(set) var backup: BackupState {
        get { backupController.backup }
        set { backupController.backup = newValue }
    }
    public var backupOn: Bool { backupController.isOn }
    public var backupOperation: BackupOperationKind { backupController.operation }

    // MARK: Derived state

    public var current: Conversation { conversations.first { $0.id == currentID } ?? conversations[0] }
    public var isRemote: Bool { place == .remote }
    public var currentOption: ModelOption? { option(currentOptionID) }
    public var remoteHost: String { URL(string: remoteURL)?.host ?? remoteURL }
    public var sendingOut: Bool { isRemote && !remoteURL.isEmpty && !prefs.offlineMode }
    public var isReplyingHere: Bool { reply?.conversationID == currentID }
    public var canRemember: Bool { prefs.memory && !current.isTemporary }
    public var activeScenes: [SceneID] {
        SceneID.allCases.filter { !hiddenScenes.contains($0) || $0 == current.scene }
    }

    public func can(_ capability: Capability) -> Bool {
        supportedCapabilities.contains(capability) && (currentOption?.capabilities.contains(capability) ?? false)
    }

    public var backendState: BackendState {
        if isRemote && remoteURL.isEmpty { return .remoteNotSet }
        if isRemote && prefs.offlineMode { return .offlineMode }
        if !isRemote && device?.canRun == false { return .noGPU }
        if !isResponding { return .notResponding }
        if !isRemote && !installed.contains(currentOptionID ?? "") { return .noModel }
        return .ready
    }

    public var backendReady: Bool { backendState == .ready }

    /// Blocks the send button. In the other failed states the message stays in the thread with a retry.
    public var cannotSend: Bool {
        switch backendState {
        case .remoteNotSet, .noModel, .noGPU, .offlineMode: true
        default: false
        }
    }

    public var privacy: PrivacyStatement {
        if isRemote {
            if remoteURL.isEmpty { return .remoteNotSet }
            return prefs.offlineMode ? .offlineBlocksRemote : .sendingTo(host: remoteHost)
        }
        return backupOn ? .onDeviceBackedUp : .onDevice
    }

    public var banner: Banner? {
        if let permissionDenied { return .permissionDenied(permissionDenied) }
        switch backendState {
        case .remoteNotSet: return .remoteNotSet
        case .offlineMode: return .offlineMode
        case .noGPU: return .noGPU
        case .notResponding: return .notResponding(remote: isRemote)
        case .noModel:
            guard let model = currentOption else { return nil }
            if let download, download.optionID == model.id { return .downloading(download, model) }
            return .modelMissing(model)
        case .ready: break
        }
        if !isRemote {
            if let swapFailure, let failed = option(swapFailure.optionID) {
                return .swapFailed(failed, restoredTo: option(swapFailure.restoredTo))
            }
            if let crashed = option(crashedLoadOptionID) { return .crashedLoading(crashed) }
            if let loading = option(loadingOptionID) {
                return swapFromOptionID == nil ? .preparing(loading) : .switching(loading)
            }
        }
        return nil
    }

    public var headStatus: HeadStatus {
        if !isRemote, loadingOptionID != nil {
            return swapFromOptionID == nil ? .preparing : .switching
        }
        if current.isTemporary { return .temporary }
        return .place(model: current.isFresh ? nil : currentOption?.shortName, remote: isRemote)
    }

    // MARK: Persistence

    internal func persist() {
        draftSaveTask?.cancel()
        draftSaveTask = nil
        persistence.save(makeSnapshot())
    }

    private func makeSnapshot() -> Snapshot {
        var snapshot = Snapshot()
        snapshot.onboarded = onboarded
        // Blank conversations are free to recreate. Temporary ones must never reach the disk.
        snapshot.conversations = prefs.keepHistory ? conversations.filter { !$0.isTemporary && (!$0.isBlank || drafts[$0.id]?.hasContent == true) } : []
        let keptIDs = Set(snapshot.conversations.map(\.id))
        snapshot.drafts = drafts.filter { keptIDs.contains($0.key) && $0.value.hasContent }
        snapshot.currentID = currentID
        snapshot.prefs = prefs
        snapshot.memories = memories
        snapshot.persona = persona
        snapshot.preset = preset
        snapshot.params = params
        snapshot.place = place
        snapshot.remoteURL = remoteURL
        snapshot.optionID = currentOptionID
        snapshot.hiddenScenes = hiddenScenes
        snapshot.networkLog = networkLog
        return snapshot
    }
}
