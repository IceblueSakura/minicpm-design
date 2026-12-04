import MiniCPMCore
import SwiftUI

/// "Is the model ready", at a glance: the model, a status line with an icon and words, and a slim memory
/// bar when technical info is on. The shell decides what a tap opens.
public struct ResourcePill: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    private let showsMemoryBar: Bool
    private let onTap: () -> Void

    public init(showsMemoryBar: Bool = true, onTap: @escaping () -> Void) {
        self.showsMemoryBar = showsMemoryBar
        self.onTap = onTap
    }

    private var loadLevel: ResourceLoadLevel {
        if model.backendState != .ready && model.loadingOptionID == nil { return .issue }
        if !model.isRemote && model.loadingOptionID != nil { return .busy }
        if !model.isRemote && model.resources.thermal == .hot { return .hot }
        if !model.isRemote && model.resources.thermal == .warm { return .warm }
        if model.reply != nil { return .active }
        return .idle
    }

    private var symbol: (name: String, color: Color) {
        switch loadLevel {
        case .idle: ("checkmark.circle", theme.jade)
        case .active: ("waveform", theme.jade)
        case .busy: ("hourglass", theme.amber)
        case .warm: ("thermometer.medium", theme.amber)
        case .hot: ("thermometer.high", theme.amber)
        case .issue: ("exclamationmark.triangle.fill", theme.cinnabar)
        }
    }

    public var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.currentOption?.name ?? String(localized: "还没选模型", bundle: .module))
                    .font(.subheadline.weight(.medium))
                HStack(spacing: 6) {
                    Image(systemName: symbol.name).foregroundStyle(symbol.color).accessibilityHidden(true)
                    Text(MiniCPMCopy.engineStatus(model)).font(.caption).foregroundStyle(.secondary)
                }
                if showsMemoryBar,
                   model.prefs.showTechInfo,
                   !model.isRemote,
                   let estimate = model.currentMemoryEstimate,
                   let device = estimate.deviceMemoryGB,
                   device > 0
                {
                    ProgressView(value: min(estimate.estimatedGB / device, 1))
                        .tint(estimate.level == .fits ? theme.jade : theme.amber)
                        .accessibilityLabel(Text(L("内存估算")))
                        .accessibilityValue(Text("\(MiniCPMCopy.size(estimate.estimatedGB)) / \(MiniCPMCopy.size(device))"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .contentShape(.rect)
            .minicpmHoverHighlight(cornerRadius: 8)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(L("查看资源和模型状态")))
    }
}
