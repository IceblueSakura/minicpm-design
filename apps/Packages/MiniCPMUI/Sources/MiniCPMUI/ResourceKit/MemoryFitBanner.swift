import MiniCPMCore
import SwiftUI

/// The memory verdict as a card. It says what will happen before anything fails, and offers the one fix
/// when the context is what is too long. Estimates above the device's memory can still be saved.
public struct MemoryFitBanner: View {
    @Environment(\.minicpmTheme) private var theme
    private let estimate: MemoryEstimate
    private let onApplySuggestedContext: ((Int) -> Void)?

    public init(estimate: MemoryEstimate, onApplySuggestedContext: ((Int) -> Void)? = nil) {
        self.estimate = estimate
        self.onApplySuggestedContext = onApplySuggestedContext
    }

    private var symbol: (name: String, color: Color) {
        switch estimate.level {
        case .fits: ("checkmark.circle", theme.jade)
        case .tight: ("exclamationmark.triangle", theme.amber)
        case .contextTooLong, .modelTooLarge: ("exclamationmark.octagon", theme.cinnabar)
        }
    }

    public var body: some View {
        let text = MiniCPMCopy.memoryFit(estimate)
        VStack(alignment: .leading, spacing: 8) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(text.title).font(.subheadline.weight(.semibold))
                    Text(text.detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: symbol.name).foregroundStyle(symbol.color)
            }
            if estimate.level == .contextTooLong, let suggested = estimate.suggestedMaxCtx, let onApplySuggestedContext {
                Button(L("改到 \(suggested)")) { onApplySuggestedContext(suggested) }
                    .buttonStyle(.bordered)
                    .font(.footnote)
            }
        }
        .monospacedDigit()
        .accessibilityElement(children: .contain)
    }
}
