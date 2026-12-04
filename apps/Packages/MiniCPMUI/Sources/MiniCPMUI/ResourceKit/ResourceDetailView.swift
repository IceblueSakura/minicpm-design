import MiniCPMCore
import SwiftUI

/// Where the model stands: which one, where it runs, what the device has, and how much memory the choice is
/// expected to take. Figures the device cannot report are left out, never written as 0. A remote setup
/// names its host and shows no local memory.
public struct ResourceDetailView: View {
    @Environment(AppModel.self) private var model
    private let onOpenModelSettings: (() -> Void)?

    public init(onOpenModelSettings: (() -> Void)? = nil) {
        self.onOpenModelSettings = onOpenModelSettings
    }

    public var body: some View {
        let resources = model.resources
        Form {
            Section(L("模型")) {
                LabeledContent(L("当前模型"), value: model.currentOption?.name ?? String(localized: "还没选模型", bundle: .module))
                if let option = model.currentOption {
                    LabeledContent(L("规格"), value: MiniCPMCopy.spec(option, showTechInfo: model.prefs.showTechInfo))
                }
                LabeledContent(L("运行位置"), value: model.isRemote ? (model.remoteURL.isEmpty ? String(localized: "还没设置远程服务", bundle: .module) : model.remoteHost) : String(localized: "这台设备", bundle: .module))
                LabeledContent(L("状态"), value: MiniCPMCopy.engineStatus(model))
            }

            if !model.isRemote {
                Section(L("这台设备")) {
                    if let memory = resources.device?.memoryGB { LabeledContent(L("内存"), value: MiniCPMCopy.size(memory)) }
                    if let storage = resources.device?.freeStorageGB { LabeledContent(L("可用空间"), value: MiniCPMCopy.size(storage)) }
                    LabeledContent(L("发热"), value: MiniCPMCopy.thermalLabel(resources.thermal))
                }
                if let option = model.currentOption, let estimate = model.currentMemoryEstimate {
                    Section {
                        if let device = estimate.deviceMemoryGB, device > 0 {
                            MemoryBreakdownBar(option: option, estimate: estimate, deviceMemoryGB: device)
                        }
                        MemoryFitBanner(estimate: estimate)
                    } header: {
                        Text(L("内存估算"))
                    }
                }
            }

            if let onOpenModelSettings {
                Section {
                    Button(L("打开模型设置"), action: onOpenModelSettings)
                }
            }
        }
        .formStyle(.grouped)
    }
}
