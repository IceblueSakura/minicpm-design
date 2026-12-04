import MiniCPMCore
import SwiftUI

/// Shell-free Appearance settings content: color scheme, theme swatches, optional macOS accent override, and reply font.
public struct AppearanceSettingsContent: View {
    @Environment(AppModel.self) private var model
    private let showsAccentControl: Bool

    public init(showsAccentControl: Bool) {
        self.showsAccentControl = showsAccentControl
    }

    private var fontFooter: LocalizedStringResource {
        let sarasa = FontRegistry.isInstalled(.sarasa)
        let noto = FontRegistry.isInstalled(.notoSerif)
        if sarasa && noto {
            return L("用于长文和代码块阅读。")
        }
        return L("更纱黑体和思源宋体还没有随包，选了会先用系统字体。")
    }

    public var body: some View {
        @Bindable var model = model
        Form {
            Section(L("外观")) {
                Picker(L("外观"), selection: $model.prefs.appearance) {
                    ForEach(AppAppearance.allCases) { Text(MiniCPMCopy.appearanceName($0)).tag($0) }
                }
            }
            Section {
                ThemeSwatchGrid(selection: $model.prefs.themeID)
                    .padding(.vertical, 4)
            } header: {
                Text(L("主题"))
            } footer: {
                #if os(macOS)
                Text(L("主题只改对话的纸面和模型色。侧栏、列表和设置用系统外观。"))
                #else
                Text(L("主题只改对话的纸面和模型色。导航、列表和设置用系统外观。"))
                #endif
            }
            if showsAccentControl {
                Section {
                    Picker(L("强调色"), selection: $model.prefs.accentPreference) {
                        ForEach(AccentPreference.allCases) { Text(MiniCPMCopy.accentPreferenceName($0)).tag($0) }
                    }
                } footer: {
                    Text(L("系统设置里选“多色”时，控件用当前主题的模型色。选了其他强调色，控件跟随系统；模型和隐私相关的标记仍保持主题色。"))
                }
            }
            Section {
                Picker(L("回答字体"), selection: $model.prefs.replyFont) {
                    ForEach(ReplyFont.allCases) { Text(MiniCPMCopy.replyFontName($0)).tag($0) }
                }
            } footer: {
                Text(fontFooter)
            }
        }
        .formStyle(.grouped)
    }
}
