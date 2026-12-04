import Foundation

// Cards, backup/archive forwarding, memory, model lifecycle forwarding, place switching, parameters, and toasts.

extension AppModel {

    // MARK: Cards

    /// Only a request that really went out reaches the network log.
    public func answerSearch(_ itemID: UUID, accept: Bool) {
        guard accept else { return setSearch(itemID, .declined) }
        guard !prefs.offlineMode, let card = searchCard(itemID) else { return }
        Task {
            do {
                _ = try await services.search.search(query: card.query)
                networkLog.insert(NetworkRecord(kind: .search, detail: card.query), at: 0)
                setSearch(itemID, .accepted)
            } catch ServiceError.notConnected {
                show(.notConnectedYet)
            } catch {
                show(.searchFailed)
            }
        }
    }

    public func answerAction(_ itemID: UUID, accept: Bool) {
        guard accept else { return setAction(itemID, .declined) }
        guard let card = actionCard(itemID) else { return }
        let id = currentID
        Task {
            do {
                switch card.kind {
                case .notify: try await services.actions.scheduleNotification(when: card.when, text: card.text, conversationID: id)
                case .memo: try await services.actions.writeMemo(card.text)
                }
                setAction(itemID, .accepted)
            } catch ServiceError.notConnected {
                show(.notConnectedYet)
            } catch {
                show(.actionFailed)
            }
        }
    }

    private func searchCard(_ itemID: UUID) -> SearchAsk? {
        for case .search(let card) in current.items where card.id == itemID { return card }
        return nil
    }

    private func actionCard(_ itemID: UUID) -> ActionCard? {
        for case .action(let card) in current.items where card.id == itemID { return card }
        return nil
    }

    private func setSearch(_ itemID: UUID, _ state: CardState) {
        edit(currentID) { conversation in
            guard let index = conversation.items.firstIndex(where: { $0.id == itemID }), case .search(var card) = conversation.items[index] else { return }
            card.state = state
            conversation.items[index] = .search(card)
        }
        persist()
    }

    private func setAction(_ itemID: UUID, _ state: CardState) {
        edit(currentID) { conversation in
            guard let index = conversation.items.firstIndex(where: { $0.id == itemID }), case .action(var card) = conversation.items[index] else { return }
            card.state = state
            conversation.items[index] = .action(card)
        }
        persist()
    }

    // MARK: Backup and files

    public func enableBackup() async { await backupController.enableBackup() }
    public func disableBackup() async { await backupController.disableBackup() }
    public func backUpNow() async { await backupController.backUpNow() }
    public func restoreBackup() async { await backupController.restoreBackup() }
    public func deleteCloudCopy() async { await backupController.deleteCloudCopy() }

    public var exportableCount: Int { conversations.filter { !$0.isTemporary && !$0.isBlank }.count }

    /// `nil` exports every conversation that is kept. Temporary ones are never written out.
    public func export(_ id: UUID? = nil) {
        let chosen = conversations.filter { !$0.isTemporary && !$0.isBlank && (id == nil || $0.id == id) }
        Task {
            do {
                exportFile = ExportedFile(url: try await services.archive.export(chosen))
            } catch ServiceError.notConnected {
                show(.notConnectedYet)
            } catch {
                show(.actionFailed)
            }
        }
    }

    public func beginImport() {
        guard services.archive.isConnected else { return show(.notConnectedYet) }
        importFailed = false
        isPickingImport = true
    }

    /// Duplicates are skipped and existing conversations stay as they are, so a bad file changes nothing.
    public func importFile(_ url: URL) async {
        do {
            let found = try await services.archive.read(url)
            let added = merge(found)
            show(.imported(added: added.count, skipped: found.count - added.count), action: added.isEmpty ? nil : ToastAction(kind: .undo) { [weak self] in
                guard let self else { return }
                let ids = Set(added.map(\.id))
                conversations.removeAll { ids.contains($0.id) }
                persist()
            })
        } catch ServiceError.notConnected {
            show(.notConnectedYet)
        } catch {
            importFailed = true
        }
    }

    public func dismissImportFailure() { importFailed = false }

    internal func merge(_ found: [Conversation]) -> [Conversation] {
        var known = Set(conversations.map(\.id))
        let added = found.filter { !$0.isTemporary && known.insert($0.id).inserted }
        conversations.append(contentsOf: added)
        persist()
        return added
    }

    // MARK: Memory

    public func remember(_ text: String) {
        if !memories.contains(text) { memories.append(text) }
        persist()
    }

    /// The line in the thread reads `memories`, so a deletion anywhere takes the words with it.
    public func forget(_ text: String) {
        memories.removeAll { $0 == text }
        persist()
    }

    // MARK: Models

    public func loadModel(then: (@MainActor () -> Void)? = nil) { models.loadModel(then: then) }
    public func retryLoad() { models.retryLoad() }
    public func dismissSwapFailure() { models.dismissSwapFailure() }

    /// Switches every conversation to this model. The UI confirms first, in place, because a mistap costs a wait.
    public func setModel(_ id: String) {
        guard currentOptionID != id else { return }
        if reply != nil {
            show(.replyNotFinished, action: ToastAction(kind: .stopAndSwitch) { [weak self] in
                self?.stopReply()
                self?.setModel(id)
            })
            return
        }
        cancelAllPrepareTasksForDrain()
        models.selectModel(id)
    }

    public func cancelLoad() { models.cancelLoad() }
    public func releaseLoadedModel() {
        guard !isRemote, loadedOptionID != nil, loadingOptionID == nil else { return }
        guard reply == nil || activeReplyPlace != .local else { return }
        cancelAllPrepareTasksForDrain()
        models.releaseLoadedModel()
    }
    public func removeModel(_ id: String) { models.removeModel(id) }
    public func startDownload(_ id: String) { models.startDownload(id) }
    public func pauseDownload() { models.pauseDownload() }
    public func resumeDownload(allowsCellular: Bool = false) { models.resumeDownload(allowsCellular: allowsCellular) }
    public func cancelDownload() { models.cancelDownload() }

    // MARK: Place

    /// Place is global and changes only here. Nothing has left yet, so the switch offers undo instead of asking first.
    public func setPlace(_ next: Place) {
        guard place != next else { return }
        if next == .remote, remoteURL.isEmpty {
            applyPlace(.remote)
            // Already inside settings, the address field is right there. Changing the route would reopen the sheet.
            if settingsRoute == nil { settingsRoute = .models }
            persist()
            return
        }
        let before = place
        applyPlace(next)
        guard backendReady else { return }
        let undo = ToastAction(kind: .undo) { [weak self] in
            self?.applyPlace(before)
            if before == .local { self?.loadModel() }
        }
        if isRemote {
            show(.willSend(host: remoteHost, withContext: !current.isBlank), action: undo)
        } else {
            loadModel()
            show(.switchedToDevice, action: undo)
        }
    }

    private func applyPlace(_ next: Place) {
        if let id = queuedConversationID { cancelQueuedReply(in: id) }
        if next == .remote { models.cancelInFlightLoad() }
        if reply == nil { cancelAllPrepareTasksForDrain() }
        place = next
        resources.isResponding = true
        persist()
    }

    public func reconnect() async {
        let remote = isRemote
        let responding = await resources.reconnect(using: remote ? remoteEngine : localEngine)
        show(responding ? .connected(remote: remote) : .notResponding(remote: remote))
    }

    public func setRemoteToken(_ token: String) {
        // The value belongs in the Keychain once the remote engine exists. It is never kept in state.
        hasRemoteToken = !token.isEmpty
    }

    // MARK: Parameters

    public func setPreset(_ next: Preset) {
        guard let values = next.params else { return }
        preset = next
        params = values
        persist()
    }

    public func setParams(_ next: GenerationParams) {
        params = next
        preset = Preset.allCases.first { $0.params == next } ?? .custom
        persist()
    }

    public func resetParams() {
        setPreset(.balanced)
        show(.paramsReset)
    }

    // MARK: Toast

    public func show(_ notice: Notice, action: ToastAction? = nil) { toast = Toast(notice: notice, action: action) }
    public func dismissToast() { toast = nil }

    public func runToastAction() {
        let action = toast?.action
        toast = nil
        action?.run()
    }
}
