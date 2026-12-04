import Foundation
import SwiftUI

struct CodeBlock: View {
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmActions) private var actions
    @Environment(\.minicpmMetrics) private var metrics
    @State private var copied = false
    @State private var resetTask: Task<Void, Never>?

    let content: String
    let scale: Double
    let onCopy: ((String) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if onCopy != nil {
                HStack {
                    Spacer()
                    Button {
                        copyCode()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            if copied {
                                Text(L("已复制")).font(.caption2)
                            }
                        }
                        .foregroundStyle(copied ? theme.jade : theme.ink3)
                        .padding(.horizontal, 8)
                        .frame(minWidth: 32, minHeight: 28)
                        .contentShape(.rect)
                        .minicpmHoverHighlight(cornerRadius: 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(copied ? L("已复制") : L("复制代码")))
                    // The glyph stops growing with Dynamic Type so it stays inside its target.
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
            }
            ScrollView(.horizontal) {
                // Programming ligatures stay off: a code sample should read the way it is typed.
                #if os(macOS)
                Text(content)
                    .font(FontRegistry.codeFont(size: 13 * scale))
                    .foregroundStyle(theme.ink)
                    .padding([.horizontal, .bottom], 10)
                    .padding(.top, onCopy == nil ? 10 : 0)
                #else
                Text(content)
                    .font(FontRegistry.codeFont())
                    .foregroundStyle(theme.ink)
                    .padding([.horizontal, .bottom], 10)
                    .padding(.top, onCopy == nil ? 10 : 0)
                #endif
            }
        }
        .background(theme.sunken, in: .rect(cornerRadius: metrics.cardCornerRadius))
        .onDisappear {
            resetTask?.cancel()
            resetTask = nil
        }
    }

    private func copyCode() {
        onCopy?(content)
        actions.triggerFeedback(.copied)
        copied = true
        resetTask?.cancel()
        resetTask = Task {
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            copied = false
        }
    }
}
