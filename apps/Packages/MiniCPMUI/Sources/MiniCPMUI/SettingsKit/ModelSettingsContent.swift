import MiniCPMCore
import SwiftUI

/// Shell-free Model management, execution location, preset, and thermal settings content.
public struct ModelSettingsContent: View {
    @Environment(AppModel.self) private var model
    @State private var token = ""
    private let showsWiFiOnly: Bool

    public init(showsWiFiOnly: Bool) {
        self.showsWiFiOnly = showsWiFiOnly
    }

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                ModelChoiceList(style: .manager)
                ModelLoadStatusRow()
            } header: {
                Text(L("可用模型"))
            } footer: {
                Text(model.isRemote ? L("所有对话共用当前模型。") : L("这台设备一次只运行一个模型，所有对话共用。换模型要等它重新载入。"))
            }

            if !model.isRemote, let estimate = model.currentMemoryEstimate {
                Section(L("内存估算")) { MemoryFitBanner(estimate: estimate) }
            }

            Section(L("看图")) {
                SettingToggle(title: L("高清细节"), detail: L("看清小字和细节，响应会变慢。"), isOn: $model.prefs.highDetail)
            }

            Section {
                Picker(L("运行方式"), selection: Binding { model.preset } set: { model.setPreset($0) }) {
                    Text(L("省电")).tag(Preset.saver)
                    Text(L("均衡")).tag(Preset.balanced)
                    Text(L("细致")).tag(Preset.detail)
                    if model.preset == .custom {
                        Text(L("自定义")).tag(Preset.custom)
                    }
                }
            } footer: {
                Text(presetDetail)
            }

            Section(L("电量与发热")) {
                Picker(L("空闲后释放内存"), selection: $model.prefs.idleRelease) {
                    Text(L("5 分钟后")).tag(IdleRelease.m5)
                    Text(L("15 分钟后")).tag(IdleRelease.m15)
                    Text(L("1 小时后")).tag(IdleRelease.h1)
                    Text(L("不释放")).tag(IdleRelease.never)
                }
                SettingToggle(title: L("发热时降低负载"), detail: L("响应会变慢，设备会更凉快。"), isOn: $model.prefs.thermal)
                if showsWiFiOnly {
                    SettingToggle(title: L("只在 Wi-Fi 下下载"), isOn: $model.prefs.wifiOnly)
                }
            }

            Section(L("运行位置")) {
                Picker(L("运行位置"), selection: Binding { model.place } set: { model.setPlace($0) }) {
                    Text(L("这台设备")).tag(Place.local)
                    Text(L("远程服务")).tag(Place.remote)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                if model.isRemote {
                    remoteAddressField
                    SecureField(
                        L("访问令牌"),
                        text: $token,
                        prompt: Text(model.hasRemoteToken ? L("已保存") : L("未设置"))
                    )
                    .onSubmit { model.setRemoteToken(token) }
                    Button(L("测试连接")) { Task { await model.reconnect() } }
                    Text(MiniCPMCopy.privacyLine(model.privacy)).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private var remoteAddressField: some View {
        @Bindable var model = model
        let field = TextField(L("服务地址"), text: $model.remoteURL, prompt: Text(verbatim: "wss://example.com/omni"))
            .autocorrectionDisabled()
        #if os(iOS)
        field
            .textInputAutocapitalization(.never)
            .keyboardType(.URL)
        #else
        field
        #endif
    }

    private var presetDetail: LocalizedStringResource {
        switch model.preset {
        case .saver: L("回答更短，更省电")
        case .balanced: L("默认，适合大多数情况")
        case .detail: L("回答更完整，响应更慢")
        case .custom: L("当前使用自定义参数，可以在高级里查看。")
        }
    }
}
