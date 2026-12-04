import Foundation
import MiniCPMCore
import SwiftUI

/// Renders the user's outgoing message bubble, attachments, copy context menu, and failure retry state.
public struct UserMessageBubble: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmMetrics) private var metrics
    @Environment(\.minicpmActions) private var actions

    private let message: UserMessage

    public init(message: UserMessage) {
        self.message = message
    }

    public var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            ForEach(message.attachments) { attachment in
                AttachmentThumbnail(attachment: attachment)
            }
            if !message.text.isEmpty {
                bubbleText
                    .foregroundStyle(theme.ink)
                    .textSelection(.enabled)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(bubbleBackground, in: .rect(cornerRadius: metrics.bubbleCornerRadius))
                    .contextMenu {
                        Button(L("复制"), systemImage: "doc.on.doc") {
                            actions.copyText(message.text)
                            actions.triggerFeedback(.copied)
                        }
                    }
            }
            if message.failed {
                HStack(spacing: 8) {
                    Label(L("没有发出去"), systemImage: "exclamationmark.triangle")
                        .foregroundStyle(theme.cinnabar)
                    Button(L("重试")) { model.retrySend(message.id) }
                        .minicpmInlineTarget()
                }
                .font(.footnote)
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.leading, 48)
    }

    @ViewBuilder
    private var bubbleText: some View {
        #if os(macOS)
        Text(message.text).font(.system(size: 14 * model.prefs.textSize.pointScale))
        #else
        Text(message.text)
        #endif
    }

    private var bubbleBackground: AnyShapeStyle {
        #if os(macOS)
        // `plain` keeps system surfaces, so its bubble uses a system fill; the token color can match the Mac window background.
        theme.usesThemePaper ? AnyShapeStyle(theme.userBubble) : AnyShapeStyle(.fill.tertiary)
        #else
        AnyShapeStyle(theme.userBubble)
        #endif
    }
}

/// Renders an assistant reply, cut-off continuation prompt, action buttons, and run measurement line.
/// Shells supply the sheet or popover container via `onInspectRunDetails`.
public struct AssistantMessageView: View {
    @Environment(AppModel.self) private var model
    @Environment(SpeechReader.self) private var reader
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmMetrics) private var metrics
    @Environment(\.minicpmActions) private var actions
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var copied = false
    @State private var copyResetTask: Task<Void, Never>?

    private let message: AssistantMessage
    private let isLastAssistant: Bool
    private let onInspectRunDetails: @MainActor (AssistantMessage) -> Void

    public init(
        message: AssistantMessage,
        isLastAssistant: Bool = true,
        onInspectRunDetails: @escaping @MainActor (AssistantMessage) -> Void
    ) {
        self.message = message
        self.isLastAssistant = isLastAssistant
        self.onInspectRunDetails = onInspectRunDetails
    }

    private var isStreaming: Bool { model.reply?.itemID == message.id }
    private var showsActionIcons: Bool { !metrics.compactToolBarOnlyLast || isLastAssistant }
    private var textScale: Double {
        #if os(macOS)
        model.prefs.textSize.pointScale
        #else
        1
        #endif
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if message.text.isEmpty {
                if isStreaming {
                    ProgressView().accessibilityLabel(Text(L("正在回应")))
                } else if message.stopped {
                    Text(L("已停止。")).foregroundStyle(.secondary)
                }
            } else {
                MarkdownView(
                    text: message.stopped ? message.text + " …" : message.text,
                    replyFont: model.prefs.replyFont,
                    scale: textScale,
                    onCopyCode: { code in actions.copyText(code) }
                )
            }
            if let cut = message.cut {
                HStack(spacing: 8) {
                    Text(cut == .length ? L("回答太长，到这里停了") : L("模型中断了，回答到这里"))
                        .foregroundStyle(.secondary)
                    Button(L("接着写")) { model.continueReply(message.id) }
                        .minicpmInlineTarget()
                }
                .font(.footnote)
            }
            if !isStreaming && !message.text.isEmpty {
                tools
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contextMenu {
            if !isStreaming { menuActions }
        }
        .onDisappear {
            copyResetTask?.cancel()
            copyResetTask = nil
        }
    }

    private var tools: some View {
        let hit = metrics.iconHitSize
        return AdaptiveStack(alignment: .center, spacing: 0) {
            if showsActionIcons {
                HStack(spacing: 0) {
                    Button {
                        copyMessage()
                    } label: {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .foregroundStyle(copied ? AnyShapeStyle(theme.jade) : AnyShapeStyle(.secondary))
                            .frame(width: hit, height: hit)
                            .contentShape(.rect)
                            .minicpmHoverHighlight(cornerRadius: 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(copied ? L("已复制") : L("复制")))

                    Button {
                        model.regenerate(message.id)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundStyle(.secondary)
                            .frame(width: hit, height: hit)
                            .contentShape(.rect)
                            .minicpmHoverHighlight(cornerRadius: 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(L("重新生成")))

                    Button {
                        reader.read(message.text)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                            .foregroundStyle(.secondary)
                            .frame(width: hit, height: hit)
                            .contentShape(.rect)
                            .minicpmHoverHighlight(cornerRadius: 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(L("朗读")))
                }
                // Keep icon glyphs inside their hit target at accessibility Dynamic Type sizes.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            MeasurementLine(message: message) { onInspectRunDetails(message) }
                .padding(.leading, typeSize.isAccessibilitySize && showsActionIcons ? 10 : 0)
                .padding(.bottom, typeSize.isAccessibilitySize && showsActionIcons ? 6 : 0)
        }
        .padding(.leading, showsActionIcons ? -(hit * 0.25) : 0)
        .padding(.vertical, showsActionIcons ? -(hit * 0.12) : 0)
    }

    @ViewBuilder
    private var menuActions: some View {
        Button(L("复制"), systemImage: "doc.on.doc") { copyMessage() }
        Button(L("重新生成"), systemImage: "arrow.clockwise") { model.regenerate(message.id) }
        Button(L("朗读"), systemImage: "speaker.wave.2") { reader.read(message.text) }
    }

    private func copyMessage() {
        actions.copyText(message.text)
        actions.triggerFeedback(.copied)
        copied = true
        copyResetTask?.cancel()
        copyResetTask = Task {
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            copied = false
        }
    }
}
