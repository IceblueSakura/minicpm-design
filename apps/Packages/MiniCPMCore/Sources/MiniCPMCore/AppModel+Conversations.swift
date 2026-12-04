import Foundation

// Onboarding, conversations, drafts, attachments, queued replies, streaming generation, and app lifecycle.

extension AppModel {

    // MARK: Onboarding

    public func finishWelcome() { onboarding = .model }

    public func chooseOnboardingModel(_ id: String) {
        models.currentOptionID = id
        onboarding = .download
        startDownload(id)
    }

    /// The download goes on; the banner above the composer takes over.
    public func leaveOnboarding() {
        onboarding = nil
        onboarded = true
        persist()
    }

    public func useOwnServer() {
        leaveOnboarding()
        place = .remote
        settingsRoute = .models
        persist()
    }

    // MARK: Conversations

    public func select(_ id: UUID) {
        guard conversations.contains(where: { $0.id == id }) else { return }
        leaveTemporary(next: id)
        currentID = id
        edit(id) { $0.hasUnread = false }
        prepareDraft(in: id)
        persist()
    }

    public func newConversation() {
        if let blank = conversations.first(where: { $0.isFresh && drafts[$0.id]?.hasContent != true }) {
            select(blank.id)
            return
        }
        let fresh = Conversation(scene: prefs.defaultScene, isTemporary: prefs.temporaryByDefault)
        conversations.insert(fresh, at: 0)
        select(fresh.id)
    }

    public func toggleTemporary() {
        guard current.isFresh else { return }
        edit(currentID) { $0.isTemporary.toggle() }
        persist()
    }

    public func setScene(_ scene: SceneID) {
        edit(currentID) { $0.scene = scene }
        persist()
    }

    public func rename(_ id: UUID, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        edit(id) {
            $0.title = trimmed
            $0.autoTitle = false
        }
        persist()
    }

    public func delete(_ id: UUID) {
        guard let index = conversations.firstIndex(where: { $0.id == id }) else { return }
        if reply?.conversationID == id { stopReply() }
        cancelQueuedReply(in: id)
        let removed = conversations.remove(at: index)
        let removedDraft = drafts.removeValue(forKey: id)
        let files = attachments(in: removed) + (removedDraft?.attachments.map(\.attachment) ?? [])
        cancelPreparing(files)
        undoAttachments[id] = files
        deletionTasks[id] = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(7)) } catch { return }
            self?.undoAttachments[id] = nil
            self?.deletionTasks[id] = nil
            self?.discardAttachments(files)
        }
        if conversations.isEmpty { conversations = [Conversation(scene: prefs.defaultScene)] }
        if currentID == id { currentID = conversations[min(index, conversations.count - 1)].id }
        persist()
        show(.deleted(title: removed.title), action: ToastAction(kind: .undo) { [weak self] in
            guard let self else { return }
            guard let pending = deletionTasks.removeValue(forKey: id) else { return }
            pending.cancel()
            undoAttachments[id] = nil
            self.conversations.insert(removed, at: min(index, self.conversations.count))
            drafts[id] = removedDraft
            self.persist()
        })
    }

    public func clearAll() {
        stopReply()
        isQueued = false
        queuedConversationID = nil
        queuedUserID = nil
        models.clearPendingAfterLoad()
        cancelAllPrepareTasksForDrain()
        deletionTasks.values.forEach { $0.cancel() }
        deletionTasks = [:]
        undoAttachments = [:]
        let fresh = Conversation(scene: prefs.defaultScene, isTemporary: prefs.temporaryByDefault)
        conversations = [fresh]
        currentID = fresh.id
        drafts = [:]
        removeOrphanedAttachments()
        persist()
    }

    /// Temporary conversations leave nothing behind, so there is no undo here.
    private func leaveTemporary(next: UUID) {
        let leaving = current
        guard leaving.isTemporary, leaving.id != next else { return }
        if reply?.conversationID == leaving.id { stopReply() }
        cancelQueuedReply(in: leaving.id)
        let files = attachments(in: leaving) + (drafts[leaving.id]?.attachments.map(\.attachment) ?? [])
        cancelPreparing(files)
        conversations.removeAll { $0.id == leaving.id }
        drafts[leaving.id] = nil
        discardAttachments(files)
        show(.temporaryCleared)
    }

    // MARK: Composer

    public var draft: Draft { drafts[currentID] ?? Draft() }

    public var draftText: String {
        get { draft.text }
        set { setDraftText(newValue, in: currentID) }
    }

    public func setDraftText(_ text: String, in conversationID: UUID) {
        guard conversations.contains(where: { $0.id == conversationID }) else { return }
        drafts[conversationID, default: Draft()].text = text
        draftSaveTask?.cancel()
        draftSaveTask = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            self?.persist()
        }
    }

    /// Images start processing the moment they arrive, so the wait passes while the user types.
    public func addAttachment(_ attachment: Attachment, to conversationID: UUID) {
        guard conversations.contains(where: { $0.id == conversationID }) else {
            discardAttachments([attachment])
            return
        }
        let localReady = isRemote || (loadedOptionID != nil && loadingOptionID == nil)
        let needsWork = localReady && attachment.kind == .image && attachment.fileURL(in: attachmentsDirectory) != nil
        drafts[conversationID, default: Draft()].attachments.append(DraftAttachment(attachment: attachment, isProcessing: needsWork))
        prepare(attachment, in: conversationID)
        persist()
    }

    internal func prepareDraft(in conversationID: UUID) {
        for item in drafts[conversationID]?.attachments ?? [] { prepare(item.attachment, in: conversationID) }
    }

    private func prepare(_ attachment: Attachment, in conversationID: UUID) {
        guard isRemote || (loadedOptionID != nil && loadingOptionID == nil) else { return }
        guard attachment.kind == .image, let file = attachment.fileURL(in: attachmentsDirectory), prepareTasks[attachment.id] == nil else { return }
        if let index = drafts[conversationID]?.attachments.firstIndex(where: { $0.id == attachment.id }) {
            drafts[conversationID]?.attachments[index].isProcessing = true
        }
        let engine = isRemote ? remoteEngine : localEngine
        prepareTasks[attachment.id] = Task { [weak self] in
            defer { self?.finishPreparing(attachment.id, in: conversationID) }
            return try await engine.prepareImage(file)
        }
    }

    public func removeAttachment(_ id: UUID) {
        let removed = draft.attachments.first { $0.id == id }?.attachment
        drafts[currentID]?.attachments.removeAll { $0.id == id }
        cancelPrepareTask(for: id)
        if let removed { discardAttachments([removed]) }
        persist()
    }

    private func finishPreparing(_ id: UUID, in conversationID: UUID) {
        drainingPrepareTasks[id] = nil
        guard let index = drafts[conversationID]?.attachments.firstIndex(where: { $0.id == id }) else { return }
        drafts[conversationID]?.attachments[index].isProcessing = false
    }

    public func send() {
        if isReplyingHere {
            stopReply()
            return
        }
        guard !cannotSend, !isQueued, draft.hasContent else { return }
        guard reply == nil else {
            show(.replyInOtherConversation)
            return
        }
        let text = draft.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let attachments = draft.attachments.map(\.attachment)
        let failed = !backendReady
        let id = currentID
        edit(id) { conversation in
            if conversation.isFresh {
                conversation.title = String((text.isEmpty ? attachments.first?.name ?? "" : text).prefix(24))
                conversation.autoTitle = false
            }
            conversation.sources += attachments.map(\.name)
            conversation.updatedAt = Date()
        }
        if !failed { markPlace(id) }
        let message = UserMessage(text: text, attachments: attachments, failed: failed)
        edit(id) { $0.items.append(.user(message)) }
        drafts[id] = nil
        persist()
        if !failed { queueReply(in: id, replyingTo: message.id) }
    }

    private func queueReply(in id: UUID, replyingTo userID: UUID? = nil, updating itemID: UUID? = nil, continuing: Bool = false) {
        isQueued = true
        queuedConversationID = id
        queuedUserID = userID
        loadModel { [weak self] in
            guard let self, queuedConversationID == id else { return }
            isQueued = false
            queuedConversationID = nil
            queuedUserID = nil
            guard conversations.contains(where: { $0.id == id }) else { return }
            startReply(in: id, replyingTo: userID, updating: itemID, continuing: continuing)
        }
    }

    public func retrySend(_ itemID: UUID) {
        guard !cannotSend, backendReady, reply == nil, !isQueued else { return }
        let id = currentID
        guard case .user(let sent)? = current.items.first(where: { $0.id == itemID }), sent.failed else { return }
        edit(id) { conversation in
            guard let index = conversation.items.firstIndex(where: { $0.id == itemID }), case .user(var message) = conversation.items[index] else { return }
            message.failed = false
            conversation.items[index] = .user(message)
        }
        markPlace(id, before: itemID)
        queueReply(in: id, replyingTo: itemID)
    }

    /// Leaves a mark before the first message after the place changed. An empty conversation needs none.
    private func markPlace(_ id: UUID, before itemID: UUID? = nil) {
        let destination = isRemote ? remoteHost : "local"
        edit(id) { conversation in
            if !conversation.items.isEmpty, (conversation.place ?? "local") != destination {
                let mark = ThreadItem.place(PlaceMark(host: self.isRemote ? destination : nil))
                let index = itemID.flatMap { id in conversation.items.firstIndex { $0.id == id } } ?? conversation.items.endIndex
                conversation.items.insert(mark, at: index)
            }
            conversation.place = destination
        }
    }

    // MARK: Replies

    private func makeRequest(for conversation: Conversation, images: [PreparedImage], continuing: Bool) -> GenerateRequest {
        var system = persona
        if !prefs.callName.isEmpty { system += "\n\n称呼用户：\(prefs.callName)" }
        let canRemember = prefs.memory && !conversation.isTemporary
        if canRemember, !memories.isEmpty {
            system += "\n\n关于用户：\n" + memories.joined(separator: "\n")
        }
        var messages: [GenerateRequest.Message] = conversation.items.compactMap { item in
            switch item {
            case .user(let m) where !m.failed: GenerateRequest.Message(role: .user, text: m.text)
            case .assistant(let m) where !m.text.isEmpty: GenerateRequest.Message(role: .assistant, text: m.text)
            default: nil
            }
        }
        if continuing {
            messages.append(GenerateRequest.Message(role: .user, text: "接着写"))
        } else if let last = messages.indices.last {
            messages[last].images = images
        }
        return GenerateRequest(
            modelID: currentOption?.modelID ?? "",
            system: system,
            messages: messages,
            params: params,
            thinking: thinking,
            highDetail: prefs.highDetail,
            canRemember: canRemember
        )
    }

    private func startReply(in conversationID: UUID, replyingTo userID: UUID? = nil, updating itemID: UUID? = nil, continuing: Bool = false) {
        guard reply == nil, let conversation = conversations.first(where: { $0.id == conversationID }) else { return }
        if let userID {
            guard conversation.items.contains(where: { $0.id == userID }) else { return }
        }
        if let itemID {
            guard conversation.items.contains(where: { $0.id == itemID }) else { return }
        }
        guard backendReady else {
            if let userID {
                edit(conversationID) { conversation in
                    guard let index = conversation.items.firstIndex(where: { $0.id == userID }), case .user(var sent) = conversation.items[index] else { return }
                    sent.failed = true
                    conversation.items[index] = .user(sent)
                }
                persist()
            }
            return
        }
        let targetID: UUID
        if let itemID {
            targetID = itemID
            editAssistant(conversationID, itemID) {
                if !continuing {
                    $0.text = ""
                    $0.stats = nil
                    $0.stopped = false
                    $0.modelName = currentOption?.name
                }
                $0.cut = nil
            }
        } else {
            let message = AssistantMessage(modelName: currentOption?.name)
            targetID = message.id
            edit(conversationID) { conversation in
                if let userID, let index = conversation.items.firstIndex(where: { $0.id == userID }) {
                    conversation.items.insert(.assistant(message), at: index + 1)
                } else {
                    conversation.items.append(.assistant(message))
                }
            }
        }
        reply = ReplyState(conversationID: conversationID, itemID: targetID)
        let engine = isRemote ? remoteEngine : localEngine
        let previousReply = activeReplyTask
        replyGeneration &+= 1
        let generation = replyGeneration
        activeReplyPlace = place
        activeReplyTask = Task { [weak self] in
            await previousReply?.value
            await engine.drain()
            guard let self else { return }
            defer {
                if self.replyGeneration == generation {
                    self.activeReplyTask = nil
                    self.activeReplyPlace = nil
                }
            }
            guard !Task.isCancelled, self.reply?.itemID == targetID else { return }
            await self.runReply(engine, conversationID, targetID, continuing: continuing)
        }
    }

    private func runReply(_ engine: any Engine, _ conversationID: UUID, _ itemID: UUID, continuing: Bool) async {
        guard var conversation = conversations.first(where: { $0.id == conversationID }),
              let index = conversation.items.firstIndex(where: { $0.id == itemID }) else { return }
        // A retry uses the selected message's history, never a newer failed message.
        conversation.items = Array(conversation.items.prefix(through: index))
        var memory: String?
        do {
            try Task.checkCancellation()
            var images: [PreparedImage] = []
            if !continuing, case .user(let message)? = conversation.items.last(where: { if case .user = $0 { true } else { false } }) {
                for attachment in message.attachments where attachment.kind == .image {
                    guard let file = attachment.fileURL(in: attachmentsDirectory) else { throw ServiceError.unreadableFile }
                    if let pending = prepareTasks[attachment.id] {
                        do {
                            let image = try await pending.value
                            prepareTasks[attachment.id] = nil
                            images.append(image)
                        } catch {
                            prepareTasks[attachment.id] = nil
                            throw error
                        }
                    } else {
                        images.append(try await engine.prepareImage(file))
                    }
                    try Task.checkCancellation()
                }
            }
            try Task.checkCancellation()
            let request = makeRequest(for: conversation, images: images, continuing: continuing)
            for try await event in engine.generate(request) {
                try Task.checkCancellation()
                guard reply?.itemID == itemID else { return }
                switch event {
                case .text(let delta): editAssistant(conversationID, itemID) { $0.text += delta }
                case .memory(let text): memory = text
                case .askSearch(let query): appendCard(.search(SearchAsk(query: query)), to: conversationID, enabled: prefs.webSearch != .off)
                case .action(let kind, let when, let text): appendCard(.action(ActionCard(kind: kind, when: when, text: text)), to: conversationID, enabled: true)
                case .cut(let reason): editAssistant(conversationID, itemID) { $0.cut = reason }
                case .done(let speed, let seconds):
                    let stats = ReplyStats(tokensPerSecond: speed, seconds: seconds, preset: preset, remoteHost: isRemote ? remoteHost : nil)
                    editAssistant(conversationID, itemID) { $0.stats = stats }
                }
            }
        } catch is CancellationError {
            memory = nil
        } catch {
            memory = nil
            if !Task.isCancelled, reply?.itemID == itemID { failReply(conversationID, itemID, error: error) }
        }
        guard !Task.isCancelled, reply?.itemID == itemID else { return }
        reply = nil
        if let memory, prefs.memory, conversations.first(where: { $0.id == conversationID })?.isTemporary == false {
            remember(memory)
            edit(conversationID) { $0.items.append(.memory(MemoryLine(text: memory))) }
        }
        if conversationID != currentID { edit(conversationID) { $0.hasUnread = true } }
        persist()
    }

    private func appendCard(_ item: ThreadItem, to conversationID: UUID, enabled: Bool) {
        if enabled { edit(conversationID) { $0.items.append(item) } }
    }

    /// Keeps what was written. The place stays as it is; moving content elsewhere is the user's decision.
    private func failReply(_ conversationID: UUID, _ itemID: UUID, error: any Error) {
        if let error = error as? EngineError, error == .unavailable || error == .network { resources.isResponding = false }
        edit(conversationID) { conversation in
            guard let index = conversation.items.firstIndex(where: { $0.id == itemID }), case .assistant(var message) = conversation.items[index] else { return }
            if message.text.isEmpty {
                conversation.items.remove(at: index)
                if let user = conversation.items[..<index].lastIndex(where: { if case .user = $0 { true } else { false } }), case .user(var sent) = conversation.items[user] {
                    sent.failed = true
                    conversation.items[user] = .user(sent)
                }
            } else {
                message.cut = .interrupted
                conversation.items[index] = .assistant(message)
            }
        }
    }

    public func stopReply() {
        guard let reply else { return }
        activeReplyTask?.cancel()
        if let conversation = conversations.first(where: { $0.id == reply.conversationID }) {
            cancelPreparing(attachments(in: conversation))
        }
        editAssistant(reply.conversationID, reply.itemID) { $0.stopped = true }
        self.reply = nil
        persist()
    }

    public func regenerate(_ itemID: UUID) {
        guard reply == nil, !isQueued, backendReady else { return }
        guard case .assistant(_)? = current.items.first(where: { $0.id == itemID }) else { return }
        queueReply(in: currentID, updating: itemID)
    }

    public func continueReply(_ itemID: UUID) {
        guard reply == nil, !isQueued, backendReady else { return }
        let id = currentID
        queueReply(in: id, updating: itemID, continuing: true)
    }

    /// Waits for any cancelled local generate/prepare tasks to finish unwinding before unload/load runs.
    internal func drainLocalEngine() async {
        cancelAllPrepareTasksForDrain()
        let prepareToDrain = Array(drainingPrepareTasks.values)
        if activeReplyPlace == .local, let pendingReply = activeReplyTask {
            await pendingReply.value
        }
        await localEngine.drain()
        for task in prepareToDrain {
            _ = try? await task.value
        }
    }

    // MARK: App lifecycle and privacy lock

    /// Models do not run in the background, so leaving the app ends the reply and keeps what was written.
    public func didEnterBackground() {
        stopReply()
        cancelAllPrepareTasksForDrain()
        if let id = queuedConversationID {
            cancelQueuedReply(in: id)
        }
        persist()
        leftAt = Date()
    }

    /// Locks when the app was away longer than the chosen time. Sheets close first, since they would sit above the lock.
    public func didBecomeActive(now: Date = Date()) {
        defer { leftAt = nil }
        guard prefs.appLock, services.lock.isAvailable, let leftAt, let limit = prefs.autoLock.seconds else { return }
        if now.timeIntervalSince(leftAt) >= limit {
            settingsRoute = nil
            isLocked = true
        }
    }

    public func unlock() async {
        if await services.lock.authenticate() { isLocked = false }
    }

    // MARK: Conversation helpers

    internal func edit(_ id: UUID, _ change: (inout Conversation) -> Void) {
        guard let index = conversations.firstIndex(where: { $0.id == id }) else { return }
        change(&conversations[index])
    }

    private func editAssistant(_ conversationID: UUID, _ itemID: UUID, _ change: (inout AssistantMessage) -> Void) {
        edit(conversationID) { conversation in
            guard let index = conversation.items.firstIndex(where: { $0.id == itemID }), case .assistant(var message) = conversation.items[index] else { return }
            change(&message)
            conversation.items[index] = .assistant(message)
        }
    }

    internal func cancelQueuedReply(in conversationID: UUID) {
        guard queuedConversationID == conversationID else { return }
        if let userID = queuedUserID {
            edit(conversationID) { conversation in
                guard let index = conversation.items.firstIndex(where: { $0.id == userID }), case .user(var sent) = conversation.items[index] else { return }
                sent.failed = true
                conversation.items[index] = .user(sent)
            }
        }
        queuedConversationID = nil
        queuedUserID = nil
        isQueued = false
        models.clearPendingAfterLoad()
    }

    private func attachments(in conversation: Conversation) -> [Attachment] {
        conversation.items.flatMap { item -> [Attachment] in
            if case .user(let message) = item { return message.attachments }
            return []
        }
    }

    private var referencedAttachmentNames: Set<String> {
        let sent = conversations.flatMap { attachments(in: $0) }
        let unsent = drafts.values.flatMap { $0.attachments.map(\.attachment) }
        return Set((sent + unsent + undoAttachments.values.flatMap { $0 }).compactMap(\.storedFileName))
    }

    private func cancelPrepareTask(for attachmentID: UUID) {
        guard let task = prepareTasks.removeValue(forKey: attachmentID) else { return }
        task.cancel()
        drainingPrepareTasks[attachmentID] = task
    }

    private func cancelPreparing(_ attachments: [Attachment]) {
        for attachment in attachments { cancelPrepareTask(for: attachment.id) }
    }

    internal func cancelAllPrepareTasksForDrain() {
        for id in Array(prepareTasks.keys) {
            cancelPrepareTask(for: id)
        }
    }

    private func discardAttachments(_ attachments: [Attachment]) {
        let kept = referencedAttachmentNames
        for attachment in attachments {
            guard let name = attachment.storedFileName, !kept.contains(name),
                  let file = attachment.fileURL(in: attachmentsDirectory),
                  FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else { continue }
            do { try FileManager.default.removeItem(at: file) } catch { show(.actionFailed) }
        }
    }

    /// Also recovers files orphaned by a process exit during a temporary chat or an import.
    internal func removeOrphanedAttachments() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: attachmentsDirectory, includingPropertiesForKeys: nil) else { return }
        let kept = referencedAttachmentNames
        for file in files where !kept.contains(file.lastPathComponent) {
            do { try FileManager.default.removeItem(at: file) } catch { show(.actionFailed) }
        }
    }
}
