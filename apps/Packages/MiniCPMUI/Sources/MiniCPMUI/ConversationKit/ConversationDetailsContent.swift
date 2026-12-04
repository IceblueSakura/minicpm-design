import MiniCPMCore
import SwiftUI

/// Shell-free conversation details list content (processing location, materials, artifacts, scene, and model).
/// Note: intentionally omits `NavigationStack` and `.navigationTitle` so a macOS inspector does not alter the window titlebar.
public struct ConversationDetailsContent: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme

    public init() {}

    public var body: some View {
        List {
            // Where content is processed always comes first.
            Section {
                Label {
                    Text(
                        model.isRemote
                            ? (model.remoteURL.isEmpty ? String(localized: "还没设置远程服务", bundle: .module) : model.remoteHost)
                            : String(localized: "这台设备", bundle: .module)
                    )
                } icon: {
                    Image(systemName: "checkmark.shield")
                        .foregroundStyle(model.isRemote ? AnyShapeStyle(.secondary) : AnyShapeStyle(theme.jade))
                }
            } header: {
                Text(L("处理位置"))
            } footer: {
                Text(footer)
            }

            Section(L("材料")) {
                if model.current.sources.isEmpty {
                    Text(L("发送的文件会收在这里。")).foregroundStyle(.secondary)
                } else {
                    ForEach(model.current.sources, id: \.self) { Label($0, systemImage: "paperclip") }
                }
            }

            Section(L("产物")) {
                Text(L("对话生成的文档会收在这里。")).foregroundStyle(.secondary)
            }

            Section {
                Picker(L("应用场景"), selection: Binding { model.current.scene } set: { model.setScene($0) }) {
                    ForEach(model.activeScenes) { Text(MiniCPMCopy.sceneName($0)).tag($0) }
                }
            } footer: {
                Text(MiniCPMCopy.sceneHint(model.current.scene))
            }

            if let option = model.currentOption {
                Section {
                    LabeledContent(
                        option.name,
                        value: option.kind == .omni ? String(localized: "全能", bundle: .module) : String(localized: "看图", bundle: .module)
                    )
                } header: {
                    Text(L("模型"))
                } footer: {
                    Text(model.isRemote ? MiniCPMCopy.capabilities(option) : "\(MiniCPMCopy.spec(option)) · \(MiniCPMCopy.capabilities(option))")
                }
            }
        }
    }

    private var footer: String {
        if model.sendingOut { return String(localized: "内容会发送到这台服务器处理。", bundle: .module) }
        if model.isRemote { return String(localized: "现在不会发送。", bundle: .module) }
        return model.backupOn
            ? String(localized: "图片和文件在本机处理，记录备份到你的 iCloud。", bundle: .module)
            : String(localized: "图片和文件都留在本机。", bundle: .module)
    }
}
