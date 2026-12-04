import Foundation
import MiniCPMCore
import SwiftUI

/// `Text` renders only inline markdown, so blocks are split here and each block's inline part goes through
/// `AttributedString(markdown:)`. Tables are a grid in a horizontal scroller; colors come from the theme and
/// `FontRegistry` resolves the configured reply and code fonts.
public struct MarkdownView: View {
    @Environment(\.minicpmTheme) private var theme
    private let text: String
    private let replyFont: ReplyFont
    private let scale: Double
    private let onCopyCode: ((String) -> Void)?

    /// `scale` multiplies the body size on macOS, where there is no Dynamic Type. It is 1 on iOS.
    public init(text: String, replyFont: ReplyFont = .system, scale: Double = 1, onCopyCode: ((String) -> Void)? = nil) {
        self.text = text
        self.replyFont = replyFont
        self.scale = scale
        self.onCopyCode = onCopyCode
    }

    private var bodyFont: Font {
        #if os(macOS)
        FontRegistry.replyFont(replyFont, size: 14 * scale)
        #else
        FontRegistry.replyFont(replyFont, size: 16 * scale, relativeTo: .body)
        #endif
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(MarkdownBlock.parse(text).enumerated()), id: \.offset) { _, block in
                view(for: block)
            }
        }
        .font(bodyFont)
        .foregroundStyle(theme.ink)
        .textSelection(.enabled)
    }

    @ViewBuilder
    private func view(for block: MarkdownBlock) -> some View {
        switch block {
        case .heading(let level, let content):
            Text(inline(content)).font(level == 1 ? .title3.weight(.semibold) : .headline)
        case .paragraph(let content):
            Text(inline(content))
        case .item(let marker, let content):
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(marker).foregroundStyle(theme.ink2)
                Text(inline(content))
            }
        case .quote(let content):
            Text(inline(content))
                .foregroundStyle(theme.ink2)
                .padding(.leading, 10)
                .overlay(alignment: .leading) { Rectangle().fill(theme.line2).frame(width: 2) }
        case .table(let rows):
            TableBlock(rows: rows, inline: inline)
        case .code(let content):
            CodeBlock(content: content, scale: scale, onCopy: onCopyCode)
        }
    }

    private func inline(_ content: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: content, options: options)) ?? AttributedString(content)
    }
}
