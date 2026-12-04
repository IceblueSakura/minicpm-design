import MiniCPMCore
import SwiftUI

/// The quiet line under an answer: `V 4.6 · 46 tok/s · 2.1 s`, or "经 host 处理" for a remote answer. With technical
/// info off a local answer shows nothing, but a remote one still names where it went. A tap asks the shell for details.
public struct MeasurementLine: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    private let message: AssistantMessage
    private let onInspect: () -> Void

    public init(message: AssistantMessage, onInspect: @escaping () -> Void) {
        self.message = message
        self.onInspect = onInspect
    }

    private var line: String? {
        guard let stats = message.stats else { return nil }
        let short = model.catalog.first { $0.name == message.modelName }?.shortName ?? message.modelName
        return MiniCPMCopy.measurementLine(modelName: short, stats: stats, showTechInfo: model.prefs.showTechInfo)
    }

    public var body: some View {
        if let line {
            Button(action: onInspect) {
                Text(line)
                    .font(.caption.monospaced())
                    .foregroundStyle(theme.ink3)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(L("运行详情")))
            .accessibilityValue(Text(line))
        }
    }
}
