import MiniCPMCore
import SwiftUI

/// What one run measured. A value the engine did not report is not a row: nothing here is ever 0 by default.
/// A remote run names the service address and shows no local memory.
public struct RunDetailsView: View {
    @Environment(AppModel.self) private var model
    private let message: AssistantMessage
    private let extraDiagnostics: [(label: LocalizedStringResource, value: String)]

    public init(
        message: AssistantMessage,
        extraDiagnostics: [(label: LocalizedStringResource, value: String)] = []
    ) {
        self.message = message
        self.extraDiagnostics = extraDiagnostics
    }

    public var body: some View {
        let stats = message.stats
        let option = model.catalog.first { $0.name == message.modelName }
        let tech = model.prefs.showTechInfo
        Form {
            Section {
                LabeledContent(L("模型"), value: message.modelName ?? String(localized: "未知", bundle: .module))
                if let option { LabeledContent(L("规格"), value: MiniCPMCopy.spec(option, showTechInfo: tech)) }
                LabeledContent(L("运行位置"), value: stats?.remoteHost.map { String(localized: "经 \($0) 处理", bundle: .module) } ?? String(localized: "这台设备", bundle: .module))
                if let preset = stats?.preset { LabeledContent(L("运行方式"), value: MiniCPMCopy.presetName(preset)) }
            }
            if let stats {
                Section(L("测量")) {
                    if let first = stats.firstTokenSeconds { metric(L("首字用时"), MiniCPMCopy.seconds(first)) }
                    if let image = stats.imageEncodeSeconds { metric(L("读图用时"), MiniCPMCopy.seconds(image)) }
                    if stats.tokensPerSecond > 0 { metric(L("生成速度"), "\(Int(stats.tokensPerSecond.rounded())) tok/s") }
                    metric(L("用时"), MiniCPMCopy.seconds(stats.seconds))
                    if let count = stats.outputTokens { metric(L("生成长度"), String(localized: "\(count) 个词", bundle: .module)) }
                    if stats.remoteHost == nil, let peak = stats.peakMemoryGB { metric(L("内存峰值"), MiniCPMCopy.size(peak)) }
                }
            }
            if !extraDiagnostics.isEmpty {
                Section(L("扩展诊断")) {
                    ForEach(Array(extraDiagnostics.enumerated()), id: \.offset) { _, row in
                        LabeledContent(row.label) {
                            Text(row.value).monospacedDigit()
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func metric(_ title: LocalizedStringResource, _ value: String) -> some View {
        LabeledContent(title) { Text(value).monospacedDigit() }
    }
}
