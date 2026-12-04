import MiniCPMCore
import SwiftUI

/// Shared system language button section that routes to OS per-app language preferences.
public struct GeneralLanguageSection: View {
    @Environment(\.minicpmActions) private var actions

    public init() {}

    public var body: some View {
        Section {
            Button(L("界面语言")) { actions.openSystemSettings(.language) }
        } footer: {
            Text(L("在系统设置里改。"))
        }
    }
}

/// Shared startup target and default scene pickers.
public struct GeneralOpenToSection: View {
    @Environment(AppModel.self) private var model

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Section(L("打开时")) {
            Picker(L("打开时进入"), selection: $model.prefs.openTo) {
                Text(L("新对话")).tag(OpenTo.new)
                Text(L("上次的对话")).tag(OpenTo.last)
            }
            Picker(L("新对话的场景"), selection: $model.prefs.defaultScene) {
                ForEach(SceneID.allCases) { Text(MiniCPMCopy.sceneName($0)).tag($0) }
            }
        }
    }
}

/// Shared text size scaling picker (primarily exposed on macOS where Dynamic Type does not scale chat text).
public struct GeneralTextSizeSection: View {
    @Environment(AppModel.self) private var model

    public init() {}

    public var body: some View {
        @Bindable var model = model
        Section(L("文字")) {
            Picker(L("文字大小"), selection: $model.prefs.textSize) {
                ForEach(TextSizeScale.allCases) { Text(MiniCPMCopy.textSizeName($0)).tag($0) }
            }
        }
    }
}

/// Shared reminders navigation link section inside General settings.
public struct GeneralRemindersSection: View {
    public init() {}

    public var body: some View {
        Section(L("通知")) {
            NavigationLink(L("定时通知"), value: SettingsPage.reminders)
        }
    }
}
