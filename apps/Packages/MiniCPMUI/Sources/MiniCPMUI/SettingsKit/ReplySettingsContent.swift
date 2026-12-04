import MiniCPMCore
import SwiftUI

/// Shell-free Reply & Persona settings content.
public struct ReplySettingsContent: View {
    @Environment(AppModel.self) private var model

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Picker(L("回答语言"), selection: $model.prefs.replyLanguage) {
                    Text(L("跟随界面语言")).tag(ReplyLanguage.ui)
                    Text(L("跟随我说的语言")).tag(ReplyLanguage.speech)
                    Text(verbatim: "简体中文").tag(ReplyLanguage.zhHans)
                    Text(verbatim: "繁體中文（台灣）").tag(ReplyLanguage.zhHantTW)
                    Text(verbatim: "繁體中文（香港）").tag(ReplyLanguage.zhHantHK)
                    Text(verbatim: "English").tag(ReplyLanguage.en)
                }
                Picker(L("回答长度"), selection: $model.prefs.replyLength) {
                    Text(L("简短")).tag(ReplyLength.short)
                    Text(L("适中")).tag(ReplyLength.normal)
                    Text(L("详细")).tag(ReplyLength.long)
                }
                TextField(L("怎么称呼你"), text: $model.prefs.callName, prompt: Text(L("可不填")))
            } header: {
                Text(L("回答"))
            } footer: {
                Text(L("下一条消息生效。"))
            }
            Section(L("人设")) {
                TextEditor(text: $model.persona)
                    .frame(minHeight: 120)
                    .accessibilityLabel(Text(L("系统提示词")))
            }
        }
        .formStyle(.grouped)
    }
}
