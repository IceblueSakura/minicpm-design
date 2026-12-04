import Foundation
import MiniCPMCore

// Words for the pieces this package owns: appearance settings, memory verdicts, measurements.
extension MiniCPMCopy {
    public static func thermalLabel(_ level: ThermalLevel) -> String {
        switch level {
        case .nominal: String(localized: "正常", bundle: .module)
        case .warm: String(localized: "偏热", bundle: .module)
        case .hot: String(localized: "很热", bundle: .module)
        }
    }

    public static func appearanceName(_ appearance: AppAppearance) -> String {
        switch appearance {
        case .system: String(localized: "跟随系统", bundle: .module)
        case .light: String(localized: "浅色", bundle: .module)
        case .dark: String(localized: "深色", bundle: .module)
        }
    }

    public static func accentPreferenceName(_ preference: AccentPreference) -> String {
        switch preference {
        case .system: String(localized: "跟随系统", bundle: .module)
        case .theme: String(localized: "跟随主题", bundle: .module)
        }
    }

    public static func replyFontName(_ font: ReplyFont) -> String {
        switch font {
        case .system: String(localized: "系统", bundle: .module)
        case .sarasa: String(localized: "更纱黑体", bundle: .module)
        case .notoSerif: String(localized: "思源宋体", bundle: .module)
        }
    }

    public static func textSizeName(_ size: TextSizeScale) -> String {
        switch size {
        case .small: String(localized: "小", bundle: .module)
        case .medium: String(localized: "标准", bundle: .module)
        case .large: String(localized: "大", bundle: .module)
        case .extraLarge: String(localized: "特大", bundle: .module)
        }
    }

    public static func sendKeyName(_ key: SendKey) -> LocalizedStringResource {
        switch key {
        case .return: L("回车发送")
        case .commandReturn: L("⌘ + 回车发送")
        }
    }

    public static func presetName(_ preset: Preset) -> String {
        switch preset {
        case .saver: String(localized: "省电", bundle: .module)
        case .balanced: String(localized: "均衡", bundle: .module)
        case .detail: String(localized: "细致", bundle: .module)
        case .custom: String(localized: "自定义", bundle: .module)
        }
    }

    /// Plain name first. With technical info off the spec tag (Q4, F16) stays out of sight.
    public static func spec(_ option: ModelOption, showTechInfo: Bool) -> String {
        showTechInfo ? spec(option) : spec(option).split(separator: " ").first.map(String.init) ?? spec(option)
    }

    /// The confirm line under a model about to be switched to.
    public static func swapMessage(_ option: ModelOption, isRemote: Bool) -> String {
        isRemote
            ? String(localized: "所有对话都会改用 \(option.name)。", bundle: .module)
            : String(localized: "所有对话都会改用 \(option.name)，要等约 \(duration(option.loadSeconds))。", bundle: .module, comment: "Model switch confirmation; placeholders are the model name and system-formatted duration.")
    }

    /// The four verdicts of docs/02-structure.md#运行参数与测量. The consequence comes before any failure.
    public static func memoryFit(_ estimate: MemoryEstimate) -> (title: String, detail: String) {
        let used = size(estimate.estimatedGB)
        let device = estimate.deviceMemoryGB.map(size)
        switch estimate.level {
        case .fits:
            if let device { return (String(localized: "放得下", bundle: .module), String(localized: "约占用 \(used)，这台设备有 \(device)", bundle: .module)) }
            return (String(localized: "放得下", bundle: .module), String(localized: "约占用 \(used)", bundle: .module))
        case .tight:
            return (String(localized: "吃紧", bundle: .module), String(localized: "约占用 \(used)，接近这台设备的 \(device ?? used)，其他应用可能被系统关掉", bundle: .module))
        case .contextTooLong:
            let advice = estimate.suggestedMaxCtx.map { String(localized: "改到 \($0) 或更短就能放下", bundle: .module) } ?? String(localized: "缩短对话记忆就能放下", bundle: .module)
            return (String(localized: "记忆太长", bundle: .module), String(localized: "约需 \(used)，超过这台设备的 \(device ?? used)。\(advice)", bundle: .module))
        case .modelTooLarge:
            return (String(localized: "模型太大", bundle: .module), String(localized: "这个模型本身就放不下，缩短记忆也没用。换轻量规格或更小的模型", bundle: .module))
        }
    }

    /// `V 4.6 · 46 tok/s · 2.1 s`. A figure the engine did not report is left out, never written as 0.
    public static func measurementLine(modelName: String?, stats: ReplyStats, showTechInfo: Bool) -> String? {
        var parts: [String] = []
        if let host = stats.remoteHost { parts.append(String(localized: "经 \(host) 处理", bundle: .module)) }
        if showTechInfo {
            if stats.remoteHost == nil, let modelName { parts.append(modelName) }
            if stats.tokensPerSecond > 0 { parts.append("\(Int(stats.tokensPerSecond.rounded())) tok/s") }
            parts.append(seconds(stats.seconds))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    public static func seconds(_ value: Double) -> String {
        Duration.seconds(value).formatted(.units(allowed: [.seconds], width: .abbreviated, fractionalPart: .show(length: 1)))
    }
}
