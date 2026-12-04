import MiniCPMCore
import SwiftUI

/// Shell-free Advanced parameter tuning, context length, technical info toggle, and developer route.
public struct AdvancedSettingsContent: View {
    @Environment(AppModel.self) private var model

    public init() {}

    private func param(_ key: WritableKeyPath<GenerationParams, Double>) -> Binding<Double> {
        Binding { model.params[keyPath: key] } set: { value in
            var next = model.params
            next[keyPath: key] = value
            model.setParams(next)
        }
    }

    private func param(_ key: WritableKeyPath<GenerationParams, Int>) -> Binding<Double> {
        Binding { Double(model.params[keyPath: key]) } set: { value in
            var next = model.params
            next[keyPath: key] = Int(value)
            model.setParams(next)
        }
    }

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                ParamSlider(showsKey: model.prefs.showTechInfo, title: L("回答长度上限"), key: "max_tokens", detail: L("回答最长能写多少。"), value: param(\.maxTokens), range: 256...4096, step: 256)
                ParamSlider(showsKey: model.prefs.showTechInfo, title: L("随机程度"), key: "temperature", detail: L("越高越有变化，越低越稳定。"), value: param(\.temperature), range: 0...1.5, step: 0.05)
                ParamSlider(showsKey: model.prefs.showTechInfo, title: L("选词范围"), key: "top_p", detail: L("越小用词越保守。"), value: param(\.topP), range: 0.1...1, step: 0.05)
                ParamSlider(showsKey: model.prefs.showTechInfo, title: L("候选词数量"), key: "top_k", detail: L("每一步考虑多少个候选词。"), value: param(\.topK), range: 1...100, step: 1)
                ParamSlider(showsKey: model.prefs.showTechInfo, title: L("避免重复"), key: "repeat_penalty", detail: L("越高越不容易重复同样的话。"), value: param(\.repeatPenalty), range: 1...1.5, step: 0.01)
            } header: {
                Text(L("回答"))
            } footer: {
                let changed = model.params.changedCount(comparedTo: model.preset.params ?? .recommended)
                if model.preset == .custom, changed > 0 {
                    Text(L("自定义 · 已调整 \(changed) 项。大多数情况下不用改。"))
                } else {
                    Text(L("大多数情况下不用改。改动后，运行方式会显示为“自定义”。"))
                }
            }

            Section(L("设备")) {
                Picker(L("对话记忆长度"), selection: Binding { model.params.nCtx } set: { value in
                    var next = model.params
                    next.nCtx = value
                    model.setParams(next)
                }) {
                    ForEach([2048, 4096, 8192, 16384], id: \.self) { Text(verbatim: "\($0)").tag($0) }
                }
                if !model.isRemote, let estimate = model.currentMemoryEstimate {
                    MemoryFitBanner(estimate: estimate) { suggested in
                        var next = model.params
                        next.nCtx = suggested
                        model.setParams(next)
                    }
                }
                ParamSlider(showsKey: model.prefs.showTechInfo, title: L("显卡加速层数"), key: "n_gpu_layers", detail: L("0 表示只用 CPU。层数越多越快，占用内存也越多。"), value: param(\.nGPULayers), range: 0...99, step: 1)
            }

            Section(L("显示")) {
                SettingToggle(title: L("显示技术信息"), detail: L("在回答和对话详情里显示速度和模型。"), isOn: $model.prefs.showTechInfo)
                Button(L("恢复默认")) { model.resetParams() }
            }

            Section(L("开发者")) {
                NavigationLink(L("资源服务"), value: SettingsPage.developer)
            }
        }
        .formStyle(.grouped)
    }
}
