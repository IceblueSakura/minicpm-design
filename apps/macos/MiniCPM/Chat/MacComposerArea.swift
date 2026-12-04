import MiniCPMCore
import MiniCPMUI
import SwiftUI
import UniformTypeIdentifiers

/// Everything below the thread: the banner, the starters on a blank chat, and the desktop input.
/// Return/⌘Return sends according to settings, ⌘V pastes images/files, and files also drop onto the window or Dock icon.
struct MacComposerArea: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    @State private var focused = true
    @State private var showsFiles = false

    private var hasContent: Bool { model.draft.hasContent }

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 8) {
            StatusBannerView()
            if model.current.isBlank && !hasContent {
                StarterCardsRow(cardWidth: 168) { text in
                    model.draftText = text
                    focused = true
                }
            }
            ThinkingPill()
            DraftAttachmentStrip()
            GlassEffectContainer(spacing: 8) {
                HStack(alignment: .bottom, spacing: 8) {
                    addMenu
                    ZStack(alignment: .topLeading) {
                        if model.draftText.isEmpty {
                            Text("问问 MiniCPM")
                                .font(.system(size: 14 * model.prefs.textSize.pointScale))
                                .foregroundStyle(.tertiary)
                                .allowsHitTesting(false)
                        }
                        MacComposerTextView(
                            text: $model.draftText,
                            isFocused: $focused,
                            sendKey: model.prefs.sendKey,
                            textScale: model.prefs.textSize.pointScale,
                            textColor: theme.ink,
                            onSubmit: { model.send() },
                            onPasteURLs: { attachURLs($0) },
                            onPasteImageData: { attachPastedImage($0) }
                        )
                    }
                    .accessibilityLabel("消息")
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
                    .overlay {
                        // The dashed edge says this one will not be kept.
                        if model.current.isTemporary {
                            RoundedRectangle(cornerRadius: 20).strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        }
                    }
                    mainButton
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .frame(maxWidth: 760)
        .fileImporter(isPresented: $showsFiles, allowedContentTypes: [.image, .movie, .pdf, .plainText, .item], allowsMultipleSelection: true) { result in
            do {
                attachURLs(try result.get())
            } catch {
                if (error as NSError).code != NSUserCancelledError { model.show(.actionFailed) }
            }
        }
        .onAppear { focused = true }
    }

    private func attachURLs(_ urls: [URL]) {
        let conversationID = model.currentID
        for url in urls {
            do { model.addAttachment(try AttachmentStorage.store(pickedFile: url), to: conversationID) }
            catch { model.show(.actionFailed) }
        }
    }

    private func attachPastedImage(_ data: Data) {
        let conversationID = model.currentID
        do {
            let name = String(localized: "粘贴图片.png", comment: "Default filename for an image pasted into the macOS composer. Keep the .png extension.")
            model.addAttachment(try AttachmentStorage.store(data: data, name: name, kind: .image), to: conversationID)
        } catch {
            model.show(.actionFailed)
        }
    }

    private var addMenu: some View {
        Menu {
            Button("添加文件或图片…", systemImage: "doc") { showsFiles = true }
            Divider()
            Toggle(isOn: Bindable(model).thinking) {
                Label("深度思考", systemImage: "lightbulb")
            }
        } label: {
            Image(systemName: "plus").frame(width: 24, height: 24)
        }
        .menuIndicator(.hidden)
        .accessibilityLabel("添加内容")
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
    }

    private var mainButton: some View {
        Button { model.send() } label: {
            Image(systemName: model.isReplyingHere ? "stop.fill" : "arrow.up").frame(width: 24, height: 24)
        }
        .accessibilityLabel(model.isReplyingHere ? "停止生成" : "发送")
        .prominentGlassButton()
        .buttonBorderShape(.circle)
        .disabled(!model.isReplyingHere && (!hasContent || model.cannotSend || model.isQueued))
    }
}
