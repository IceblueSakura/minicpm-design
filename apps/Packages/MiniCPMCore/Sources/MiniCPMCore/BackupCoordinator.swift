import Foundation
import Observation

/// Serializes cloud backup operations (upload / disable / restore / delete cloud copy) under offlineMode guards.
@MainActor
@Observable
public final class BackupCoordinator {
    @ObservationIgnored private let service: any BackupService

    public internal(set) var backup = BackupState()
    public var isOn: Bool { backup.isOn }
    public private(set) var operation: BackupOperationKind = .idle

    @ObservationIgnored private var uploadTask: Task<Void, Never>?
    @ObservationIgnored private var offlineResumeTask: Task<Void, Never>?

    @ObservationIgnored var isOffline: @MainActor () -> Bool = { false }
    @ObservationIgnored var makeContents: @MainActor () -> BackupContents = { BackupContents() }
    @ObservationIgnored var onRestoreMerge: @MainActor (BackupContents) -> Int = { _ in 0 }
    @ObservationIgnored var onUploadCompleted: @MainActor () -> Void = {}
    @ObservationIgnored var onShowNotice: @MainActor (Notice, ToastAction?) -> Void = { _, _ in }

    public init(service: any BackupService) {
        self.service = service
    }

    public func loadInitialState() async {
        backup = await service.state()
    }

    public func handleOfflineModeChange(isOffline offline: Bool) {
        if offline {
            offlineResumeTask?.cancel()
            offlineResumeTask = nil
            uploadTask?.cancel()
        } else if isOn {
            offlineResumeTask?.cancel()
            let previous = uploadTask
            offlineResumeTask = Task { [weak self] in
                await previous?.value
                guard let self, !Task.isCancelled, !self.isOffline(), self.isOn else { return }
                await self.backUpNow()
            }
        }
    }

    /// Uploading cannot be undone, so the confirm sits in front of this. The rest of the backup path is `backUpNow`.
    public func enableBackup() async {
        guard !isOffline() else { return onShowNotice(.backupPaused, nil) }
        await uploadBackup(enabling: true)
    }

    public func disableBackup() async {
        offlineResumeTask?.cancel()
        offlineResumeTask = nil
        let uploading = uploadTask
        uploading?.cancel()
        await uploading?.value
        guard operation == .idle else { return }
        operation = .disabling
        defer { operation = .idle }
        await service.disable()
        backup = await service.state()
        onShowNotice(.backupOff, ToastAction(kind: .undo) { [weak self] in
            guard let self else { return }
            Task { await self.enableBackup() }
        })
    }

    /// Failures show only in settings, through the state, and never interrupt.
    public func backUpNow() async {
        guard !isOffline() else { return onShowNotice(.backupPaused, nil) }
        guard isOn else { return }
        await uploadBackup(enabling: false)
    }

    private func uploadBackup(enabling: Bool) async {
        guard operation == .idle else { return }
        operation = .uploading
        let task = Task { [weak self] in
            guard let self else { return }
            defer {
                uploadTask = nil
                operation = .idle
            }
            do {
                try Task.checkCancellation()
                guard !isOffline() else { return onShowNotice(.backupPaused, nil) }
                if enabling {
                    try await service.enable()
                }
                try Task.checkCancellation()
                backup = await service.state()
                guard !isOffline() else { return onShowNotice(.backupPaused, nil) }
                if isOn { await performBackup() }
            } catch is CancellationError {
                backup = await service.state()
            } catch ServiceError.notConnected {
                onShowNotice(.notConnectedYet, nil)
            } catch {
                backup = await service.state()
            }
        }
        uploadTask = task
        await task.value
    }

    private func performBackup() async {
        guard !isOffline() else { return onShowNotice(.backupPaused, nil) }
        let contents = makeContents()
        do {
            for try await fraction in service.backUp(contents) {
                try Task.checkCancellation()
                guard !isOffline(), isOn else {
                    backup = await service.state()
                    return onShowNotice(.backupPaused, nil)
                }
                backup.status = .running(fraction: fraction)
            }
            try Task.checkCancellation()
            backup = await service.state()
            onUploadCompleted()
            onShowNotice(.backedUp, nil)
        } catch is CancellationError {
            backup = await service.state()
        } catch ServiceError.notConnected {
            onShowNotice(.notConnectedYet, nil)
        } catch {
            backup = await service.state()
        }
    }

    /// Takes back only what this device does not have, and never overwrites.
    public func restoreBackup() async {
        guard !isOffline() else { return onShowNotice(.backupPaused, nil) }
        guard operation == .idle else { return }
        operation = .restoring
        defer { operation = .idle }
        do {
            let found = try await service.restore()
            let addedCount = onRestoreMerge(found)
            onShowNotice(.restored(count: addedCount), nil)
        } catch ServiceError.notConnected {
            onShowNotice(.notConnectedYet, nil)
        } catch {
            backup = await service.state()
        }
    }

    public func deleteCloudCopy() async {
        guard !isOffline() else { return onShowNotice(.backupPaused, nil) }
        guard operation == .idle else { return }
        operation = .deleting
        defer { operation = .idle }
        do {
            await service.disable()
            guard !isOffline() else {
                backup = await service.state()
                onShowNotice(.backupPaused, nil)
                return
            }
            try await service.deleteCloudCopy()
            backup = await service.state()
            onShowNotice(.cloudCopyDeleted, nil)
        } catch ServiceError.notConnected {
            backup = await service.state()
            onShowNotice(.notConnectedYet, nil)
        } catch {
            backup = await service.state()
        }
    }
}
