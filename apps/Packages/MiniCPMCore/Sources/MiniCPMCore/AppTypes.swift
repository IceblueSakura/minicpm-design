import Foundation

// Typed UI projections and state models shared across MiniCPMCore and client UI layers.

public enum BackendState: Sendable {
    case remoteNotSet, offlineMode, noGPU, notResponding, noModel, ready
}

/// The answer to "where does my content go", wherever the UI states it.
public enum PrivacyStatement: Hashable, Sendable {
    case onDevice, onDeviceBackedUp, remoteNotSet, offlineBlocksRemote
    case sendingTo(host: String)
}

public enum OnboardingStep: Sendable {
    case welcome, model, download
}

public enum SettingsPage: String, Hashable, Identifiable, Sendable {
    case index, general, appearance, reply, models, privacy, scenes, advanced, reminders, memories, network, developer
    public var id: String { rawValue }
}

public struct DownloadState: Hashable, Sendable {
    public var optionID: String
    public var fraction: Double
    public var status: DownloadStatus
}

public struct DraftAttachment: Identifiable, Codable, Hashable, Sendable {
    public var attachment: Attachment
    public var isProcessing: Bool
    public var id: UUID { attachment.id }
}

public struct Draft: Codable, Hashable, Sendable {
    public var text = ""
    public var attachments: [DraftAttachment] = []
    public var hasContent: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attachments.isEmpty
    }
}

public struct SwapFailure: Hashable, Sendable {
    public var optionID: String
    /// What the app went back to. nil means nothing is in memory and the wait stays until a retry.
    public var restoredTo: String?
}

public enum ModelLoadPhase: Hashable, Sendable {
    case idle, draining, unloading, loading
}

public enum BackupOperationKind: Hashable, Sendable {
    case idle, uploading, disabling, restoring, deleting
}

public enum PermissionKind: Sendable {
    case microphone, camera
}

/// In priority order, see `AppModel.banner`.
public enum Banner: Hashable, Sendable {
    case permissionDenied(PermissionKind)
    case remoteNotSet, offlineMode, noGPU
    case notResponding(remote: Bool)
    case downloading(DownloadState, ModelOption)
    case modelMissing(ModelOption)
    case swapFailed(ModelOption, restoredTo: ModelOption?)
    case crashedLoading(ModelOption)
    case preparing(ModelOption)
    case switching(ModelOption)
}

public enum HeadStatus: Hashable, Sendable {
    case switching, preparing, temporary
    case place(model: String?, remote: Bool)
}

public enum Notice: Hashable, Sendable {
    case deleted(title: String)
    case temporaryCleared
    case modelReady(name: String)
    case modelRemoved(name: String)
    case modelReleased
    case loadCancelled(backTo: String)
    case replyNotFinished
    case replyInOtherConversation
    case switchedToDevice
    case willSend(host: String, withContext: Bool)
    case offlineBlocksDownload
    case connected(remote: Bool)
    case notResponding(remote: Bool)
    case paramsReset
    case notConnectedYet
    case searchFailed
    case actionFailed
    case backedUp
    case backupOff
    case backupPaused
    case cloudCopyDeleted
    case imported(added: Int, skipped: Int)
    case restored(count: Int)
}

public struct ToastAction {
    public enum Kind: Sendable { case undo, stopAndSwitch, turnOffOffline }

    public var kind: Kind
    public var run: @MainActor () -> Void
}

public struct Toast: Identifiable {
    public var id = UUID()
    public var notice: Notice
    public var action: ToastAction?
}

public struct ExportedFile: Identifiable, Hashable, Sendable {
    public var id: URL { url }
    public var url: URL

    public init(url: URL) { self.url = url }
}

public struct ReplyState: Hashable, Sendable {
    public var conversationID: UUID
    public var itemID: UUID
}
