import AVFoundation
import Foundation
import MiniCPMCore
import MiniCPMUI
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Everything below the thread: the banner, the starters on a blank chat, and the input.
struct ComposerArea: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dictation) private var dictation
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.minicpmActions) private var actions
    @FocusState private var focused: Bool
    @State private var showsPhotos = false
    @State private var showsFiles = false
    @State private var showsCamera = false
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var attachmentConversationID: UUID?
    @State private var listening: Task<Void, Never>?

    private var hasContent: Bool { model.draft.hasContent }
    /// Empty on a phone, the main button is the fastest way to show it something. Wide windows drag files in instead.
    private var mainIsCamera: Bool { sizeClass == .compact && !hasContent && !model.isReplyingHere }

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 8) {
            // Large banners belong to the scrollable chat, not a bar that can grow over the navigation.
            if !typeSize.isAccessibilitySize { StatusBannerView() }
            // At accessibility sizes the cards cut their own words and push the banner over the title. They are shortcuts, so they go.
            if model.current.isBlank && !hasContent && !typeSize.isAccessibilitySize {
                StarterCardsRow(cardWidth: 148, onTakePhoto: takePhoto) { text in
                    model.draftText = text
                    focused = true
                }
            }
            ThinkingPill()
            DraftAttachmentStrip()
            GlassEffectContainer(spacing: 8) {
                HStack(alignment: .bottom, spacing: 8) {
                    addMenu
                    HStack(alignment: .bottom, spacing: 6) {
                        TextField("问问 MiniCPM", text: $model.draftText, axis: .vertical)
                            .lineLimit(1...6)
                            .focused($focused)
                            .accessibilityLabel("消息")
                        if dictation.isAvailable && (!hasContent || listening != nil) {
                            Button("说话输入", systemImage: "mic", action: toggleDictation)
                                .labelStyle(.iconOnly)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22))
                    .overlay {
                        // The dashed edge says this one will not be kept.
                        if model.current.isTemporary {
                            RoundedRectangle(cornerRadius: 22).strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        }
                    }
                    mainButton
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
        .frame(maxWidth: 760)
        .photosPicker(isPresented: $showsPhotos, selection: $photoItems, maxSelectionCount: 5, matching: .images)
        .onChange(of: photoItems) { _, items in
            let conversationID = attachmentConversationID ?? model.currentID
            Task { await addPhotos(items, to: conversationID) }
        }
        .fileImporter(isPresented: $showsFiles, allowedContentTypes: [.image, .movie, .pdf, .plainText, .item], allowsMultipleSelection: true) { result in
            let conversationID = attachmentConversationID ?? model.currentID
            do {
                for url in try result.get() {
                    do { model.addAttachment(try AttachmentStorage.store(pickedFile: url), to: conversationID) }
                    catch { model.show(.actionFailed) }
                }
            } catch {
                if (error as NSError).code != NSUserCancelledError { model.show(.actionFailed) }
            }
        }
        .fullScreenCover(isPresented: $showsCamera) {
            CameraPicker { data in
                do {
                    let attachment = try AttachmentStorage.store(data: data, name: String(localized: "照片.jpg", comment: "Default name for a new camera photo. Keep the .jpg extension."), kind: .image)
                    model.addAttachment(attachment, to: attachmentConversationID ?? model.currentID)
                } catch { model.show(.actionFailed) }
            }
            .ignoresSafeArea()
        }
        .onDisappear {
            listening?.cancel()
            listening = nil
        }
    }

    private var addMenu: some View {
        Menu {
            Button("相机", systemImage: "camera", action: takePhoto)
            Button("相册", systemImage: "photo") {
                attachmentConversationID = model.currentID
                showsPhotos = true
            }
            Button("文件", systemImage: "doc") {
                attachmentConversationID = model.currentID
                showsFiles = true
            }
            Divider()
            Toggle(isOn: Bindable(model).thinking) {
                Label("深度思考", systemImage: "lightbulb")
            }
        } label: {
            Image(systemName: "plus").frame(width: 28, height: 28)
        }
        .accessibilityLabel("添加内容")
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
    }

    @ViewBuilder
    private var mainButton: some View {
        if mainIsCamera {
            Button(action: takePhoto) {
                Image(systemName: "camera").frame(width: 28, height: 28)
            }
            .accessibilityLabel("拍照提问")
            .prominentGlassButton()
            .buttonBorderShape(.circle)
        } else {
            Button {
                if !model.isReplyingHere { actions.triggerFeedback(.sent) }
                model.send()
            } label: {
                Image(systemName: model.isReplyingHere ? "stop.fill" : "arrow.up").frame(width: 28, height: 28)
            }
            .accessibilityLabel(model.isReplyingHere ? "停止生成" : "发送")
            .prominentGlassButton()
            .buttonBorderShape(.circle)
            .disabled(!model.isReplyingHere && (!hasContent || model.cannotSend || model.isQueued))
        }
    }

    private func toggleDictation() {
        if let listening {
            listening.cancel()
            self.listening = nil
            return
        }
        let start = model.draftText
        let conversationID = model.currentID
        listening = Task {
            do {
                for try await text in dictation.transcribe() {
                    try Task.checkCancellation()
                    model.setDraftText(start + text, in: conversationID)
                }
            } catch is CancellationError {
                // Leaving this conversation must not write recognition into the next one.
                return
            } catch {
                guard !Task.isCancelled else { return }
                model.permissionDenied = .microphone
            }
            if !Task.isCancelled { listening = nil }
        }
    }

    private func takePhoto() {
        attachmentConversationID = model.currentID
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted:
            model.permissionDenied = .camera
        default:
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                showsCamera = true
            } else {
                showsPhotos = true
            }
        }
    }

    private func addPhotos(_ items: [PhotosPickerItem], to conversationID: UUID) async {
        for item in items {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else { throw ServiceError.unreadableFile }
                let attachment = try AttachmentStorage.store(data: data, name: String(localized: "图片.jpg", comment: "Default name for a newly imported photo. Keep the .jpg extension."), kind: .image)
                model.addAttachment(attachment, to: conversationID)
            } catch { model.show(.actionFailed) }
        }
        photoItems = []
    }
}
