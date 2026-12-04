import MiniCPMCore
import MiniCPMUI
import SwiftUI
import UniformTypeIdentifiers

/// The Settings window (⌘,): fixed non-collapsible left sidebar of seven groups + detail `NavigationStack`.
/// Shared flows ask for a page through `MacAppRouter.settingsPage`, and this window follows it.
struct MacSettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(MacAppRouter.self) private var router
    @State private var group = SettingsPage.general
    @State private var path: [SettingsPage] = []

    private static let groups: [(page: SettingsPage, title: LocalizedStringKey, image: String)] = [
        (.general, "通用", "gearshape"),
        (.appearance, "外观", "paintpalette"),
        (.reply, "回答与人设", "text.bubble"),
        (.models, "模型", "cpu"),
        (.privacy, "隐私与数据", "checkmark.shield"),
        (.scenes, "应用场景", "square.grid.2x2"),
        (.advanced, "高级", "ellipsis.circle"),
    ]

    /// Which group a page lives in, and whether it opens as a pushed page inside it.
    private static func place(of page: SettingsPage) -> (group: SettingsPage, pushed: SettingsPage?) {
        switch page {
        case .index: (.general, nil)
        case .reminders: (.general, .reminders)
        case .memories: (.privacy, .memories)
        case .network: (.privacy, .network)
        case .developer: (.advanced, .developer)
        default: (page, nil)
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            List(Self.groups, id: \.page, selection: Binding<SettingsPage?>(get: { group }, set: { if let page = $0 { select(page) } })) { item in
                Label(item.title, systemImage: item.image).tag(item.page)
            }
            .listStyle(.sidebar)
            .frame(width: 190)

            Divider()

            NavigationStack(path: $path) {
                page(group)
                    .navigationDestination(for: SettingsPage.self) { sub in
                        pushed(sub)
                    }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 700, idealWidth: 740, maxWidth: 860, minHeight: 500, idealHeight: 540)
        .overlay(alignment: .bottom) { ToastBanner() }
        .onChange(of: router.settingsPage, initial: true) { _, requested in
            let target = Self.place(of: requested)
            group = target.group
            path = target.pushed.map { [$0] } ?? []
        }
        .onAppear { router.isSettingsOpen = true }
        .onDisappear { router.isSettingsOpen = false }
        // An export is a file in the app's folder; the user chooses where it goes.
        .fileMover(isPresented: Binding { model.exportFile != nil && router.isSettingsOpen } set: { if !$0 { model.exportFile = nil } }, file: model.exportFile?.url) { _ in
            model.exportFile = nil
        }
        .fileImporter(isPresented: Binding { model.isPickingImport && router.isSettingsOpen } set: { model.isPickingImport = $0 }, allowedContentTypes: [.json]) { result in
            if let url = try? result.get() { Task { await model.importFile(url) } }
        }
    }

    private func select(_ page: SettingsPage) {
        group = page
        path = []
        router.settingsPage = page
    }

    @ViewBuilder
    private func page(_ page: SettingsPage) -> some View {
        switch page {
        case .appearance:
            AppearanceSettingsContent(showsAccentControl: true)
                .navigationTitle("外观")
        case .reply:
            ReplySettingsContent()
                .navigationTitle("回答与人设")
        case .models:
            ModelSettingsContent(showsWiFiOnly: false)
                .navigationTitle("模型")
        case .privacy:
            MacPrivacySettings()
                .navigationTitle("隐私与数据")
        case .scenes:
            SceneSettingsContent()
                .navigationTitle("应用场景")
        case .advanced:
            AdvancedSettingsContent()
                .navigationTitle("高级")
        default:
            MacGeneralSettings()
                .navigationTitle("通用")
        }
    }

    @ViewBuilder
    private func pushed(_ page: SettingsPage) -> some View {
        switch page {
        case .reminders: RemindersContent().navigationTitle("定时通知")
        case .memories: MemoriesContent().navigationTitle("已记住的内容")
        case .network: NetworkLogContent().navigationTitle("联网记录")
        case .developer: DeveloperContent().navigationTitle("资源服务")
        default: EmptyView()
        }
    }
}

private struct MacGeneralSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            GeneralLanguageSection()
            GeneralOpenToSection()
            GeneralTextSizeSection()
            Section("键盘") {
                Picker("发送方式", selection: $model.prefs.sendKey) {
                    ForEach(SendKey.allCases) { Text(Copy.sendKeyName($0)).tag($0) }
                }
            }
            Section("菜单栏与启动") {
                SettingToggle(
                    title: LocalizedStringResource("在菜单栏保留图标"),
                    detail: LocalizedStringResource("关闭主窗口后留在菜单栏，点击即可回到对话。"),
                    isOn: $model.prefs.keepInMenuBar
                )
                SettingToggle(
                    title: LocalizedStringResource("开机自动启动"),
                    detail: LocalizedStringResource("登录 macOS 时在菜单栏启动（正式版接入系统登录项）。"),
                    isOn: $model.prefs.launchAtLogin
                )
            }
            GeneralRemindersSection()
        }
        .formStyle(.grouped)
    }
}

private struct MacPrivacySettings: View {
    @Environment(\.minicpmActions) private var actions

    var body: some View {
        PrivacySettingsContent(
            showsHidePreview: false,
            lockDetail: LocalizedStringResource("用触控 ID 或登录密码打开。")
        ) {
            ActionRow(
                title: LocalizedStringResource("摄像头、麦克风与通知"),
                detail: LocalizedStringResource("在系统设置的“隐私与安全性”里查看和修改。")
            ) {
                Button("打开系统设置") { actions.openSystemSettings(.privacy) }
            }
        }
    }
}
