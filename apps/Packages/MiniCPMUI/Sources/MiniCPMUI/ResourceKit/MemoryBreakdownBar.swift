import MiniCPMCore
import SwiftUI

/// Weights, context cache, and remaining RAM shown as one stacked bar and numeric legend.
public struct MemoryBreakdownBar: View {
    @Environment(\.minicpmTheme) private var theme

    private let option: ModelOption
    private let estimate: MemoryEstimate
    private let deviceMemoryGB: Double
    private let compact: Bool

    public init(option: ModelOption, estimate: MemoryEstimate, deviceMemoryGB: Double, compact: Bool = false) {
        self.option = option
        self.estimate = estimate
        self.deviceMemoryGB = deviceMemoryGB
        self.compact = compact
    }

    public var body: some View {
        let weights = min(option.sizeGB, estimate.estimatedGB)
        let context = max(estimate.estimatedGB - weights, 0)
        let free = max(deviceMemoryGB - estimate.estimatedGB, 0)
        let total = max(weights + context + free, 0.001)

        VStack(alignment: .leading, spacing: compact ? 6 : 8) {
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    theme.jade.frame(width: proxy.size.width * weights / total)
                    theme.jadeSoft.frame(width: proxy.size.width * context / total)
                    theme.line2.frame(width: proxy.size.width * free / total)
                }
                .clipShape(.rect(cornerRadius: 4))
            }
            .frame(height: compact ? 6 : 8)
            .accessibilityHidden(true)

            legend(L("模型权重"), MiniCPMCopy.size(weights), theme.jade)
            legend(L("对话记忆"), MiniCPMCopy.size(context), theme.jadeSoft)
            legend(L("其余可用"), MiniCPMCopy.size(free), theme.line2)
        }
    }

    private func legend(_ title: LocalizedStringResource, _ value: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 10, height: 10).accessibilityHidden(true)
            Text(title).font(compact ? .caption : .footnote)
            Spacer()
            Text(value).font((compact ? Font.caption : Font.footnote).monospacedDigit()).foregroundStyle(.secondary)
        }
    }
}
