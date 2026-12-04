import MiniCPMCore
import SwiftUI

/// Horizontal strip of pending draft attachments with per-item remove controls.
public struct DraftAttachmentStrip: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmMetrics) private var metrics

    public init() {}

    public var body: some View {
        if !model.draft.attachments.isEmpty {
            ScrollView(.horizontal) {
                HStack {
                    ForEach(model.draft.attachments) { item in
                        HStack(spacing: 6) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(item.attachment.name).font(.footnote).lineLimit(1)
                                if item.isProcessing {
                                    Text(L("正在处理")).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            Button {
                                model.removeAttachment(item.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption)
                                    .frame(width: 20, height: 20)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(L("移除 \(item.attachment.name)")))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.fill.tertiary, in: .rect(cornerRadius: metrics.cardCornerRadius))
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }
}

/// Active deep-thinking chip shown above the composer when toggled on.
public struct ThinkingPill: View {
    @Environment(AppModel.self) private var model

    public init() {}

    public var body: some View {
        if model.thinking {
            Button(L("深度思考"), systemImage: "xmark") { model.thinking = false }
                .font(.footnote)
                .buttonStyle(.bordered)
                .accessibilityLabel(Text(L("关闭深度思考")))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Scene starter suggestion cards for a blank conversation. Camera cards are hidden when `onTakePhoto` is nil.
public struct StarterCardsRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmMetrics) private var metrics

    private let onTakePhoto: (@MainActor () -> Void)?
    private let usePrompt: @MainActor (String) -> Void
    private let cardWidth: CGFloat

    public init(
        cardWidth: CGFloat = 160,
        onTakePhoto: (@MainActor () -> Void)? = nil,
        usePrompt: @escaping @MainActor (String) -> Void
    ) {
        self.cardWidth = cardWidth
        self.onTakePhoto = onTakePhoto
        self.usePrompt = usePrompt
    }

    private var visibleStarters: [MiniCPMCopy.Starter] {
        MiniCPMCopy.starters(model.current.scene).filter { starter in
            switch starter.action {
            case .prompt: true
            case .takePhoto: onTakePhoto != nil
            }
        }
    }

    public var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(visibleStarters) { starter in
                    Button {
                        switch starter.action {
                        case .prompt(let text): usePrompt(text)
                        case .takePhoto: onTakePhoto?()
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Image(systemName: starter.systemImage).foregroundStyle(theme.jade)
                            Text(starter.title).font(.subheadline.weight(.medium))
                            Text(starter.subtitle).font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(width: cardWidth, alignment: .leading)
                        .padding(10)
                        .background(.fill.quaternary, in: .rect(cornerRadius: metrics.sheetCardCornerRadius))
                        .minicpmHoverHighlight(cornerRadius: metrics.sheetCardCornerRadius)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}
