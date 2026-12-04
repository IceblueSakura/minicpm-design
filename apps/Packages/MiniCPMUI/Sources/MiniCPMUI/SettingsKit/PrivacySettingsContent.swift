import Foundation
import MiniCPMCore
import SwiftUI

/// Shell-free Privacy & Data settings content. App shells provide `.sheet`/`.fileMover`/`.fileImporter`
/// handlers and platform-specific `permissionsSection`.
public struct PrivacySettingsContent<Permissions: View>: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var confirmsClear = false

    private let showsHidePreview: Bool
    private let lockDetail: LocalizedStringResource
    @ViewBuilder private let permissionsSection: Permissions

    public init(
        showsHidePreview: Bool,
        lockDetail: LocalizedStringResource,
        @ViewBuilder permissionsSection: () -> Permissions
    ) {
        self.showsHidePreview = showsHidePreview
        self.lockDetail = lockDetail
        self.permissionsSection = permissionsSection()
    }

    public var body: some View {
        @Bindable var model = model
        let summary = MiniCPMCopy.privacySummary(model.privacy)
        Form {
            Section {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(summary.title).font(.headline)
                        Text(summary.detail).font(.subheadline).foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "checkmark.shield").foregroundStyle(theme.jade)
                }
            }

            Section(L("联网")) {
                SettingToggle(title: L("离线模式"), detail: L("关闭所有联网功能，包括更新、联网搜索、远程服务和备份。"), isOn: $model.prefs.offlineMode)
                #if os(iOS)
                if typeSize.isAccessibilitySize {
                    searchPicker.pickerStyle(.navigationLink)
                } else {
                    ActionRow(title: L("联网搜索"), detail: L("需要时让它上网查资料，搜索词会离开这台设备。")) {
                        searchPicker.labelsHidden()
                    }
                }
                #else
                searchPicker
                #endif
                SettingToggle(title: L("自动检查更新"), detail: L("只发送版本号。"), isOn: $model.prefs.updates)
                SettingToggle(title: L("匿名使用统计"), detail: L("不包含对话和文件。"), isOn: $model.prefs.analytics)
                Picker(L("崩溃报告"), selection: $model.prefs.crashReports) {
                    Text(L("每次询问")).tag(CrashReports.ask)
                    Text(L("不发送")).tag(CrashReports.never)
                    Text(L("自动发送")).tag(CrashReports.auto)
                }
                NavigationLink(L("联网记录"), value: SettingsPage.network)
            }

            Section(L("对话记录")) {
                SettingToggle(title: L("保存对话记录"), detail: L("关闭后，对话只在打开期间存在。"), isOn: $model.prefs.keepHistory)
                SettingToggle(title: L("新对话默认为临时对话"), detail: L("临时对话结束后不留记录。"), isOn: $model.prefs.temporaryByDefault)
                Picker(L("自动清理"), selection: $model.prefs.retention) {
                    Text(L("不清理")).tag(Retention.never)
                    Text(L("90 天后")).tag(Retention.d90)
                    Text(L("30 天后")).tag(Retention.d30)
                    Text(L("7 天后")).tag(Retention.d7)
                }
            }

            Section(L("记忆")) {
                SettingToggle(title: L("记住我的偏好"), detail: L("从对话里记下习惯和常用信息。"), isOn: $model.prefs.memory)
                NavigationLink(value: SettingsPage.memories) {
                    LabeledContent(L("已记住的内容"), value: String(localized: "\(model.memories.count) 条", bundle: .module))
                }
            }

            Section(L("设备权限")) {
                permissionsSection
            }

            Section(L("访问")) {
                SettingToggle(title: L("打开时验证"), detail: lockDetail, isOn: $model.prefs.appLock)
                Picker(L("自动锁定"), selection: $model.prefs.autoLock) {
                    Text(L("立即")).tag(AutoLock.immediately)
                    Text(L("1 分钟后")).tag(AutoLock.m1)
                    Text(L("5 分钟后")).tag(AutoLock.m5)
                    Text(L("不锁定")).tag(AutoLock.never)
                }
                if showsHidePreview {
                    SettingToggle(title: L("切到后台时隐藏内容"), detail: L("在最近使用的应用里显示空白。"), isOn: $model.prefs.hidePreview)
                }
                SettingToggle(title: L("录屏时遮盖内容"), isOn: $model.prefs.coverWhileRecording)
            }

            BackupSection()

            Section(L("数据")) {
                SettingToggle(title: L("加密保存"), detail: L("用设备密钥加密对话和材料。"), isOn: $model.prefs.encrypt)
                Button(L("清除全部对话"), role: .destructive) { confirmsClear = true }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(L("清除全部对话？"), isPresented: $confirmsClear, titleVisibility: .visible) {
            Button(L("清除"), role: .destructive) { model.clearAll() }
        } message: {
            Text(L("对话和材料都会从这台设备上删除。"))
        }
    }

    private var searchPicker: some View {
        @Bindable var model = model
        return Picker(selection: $model.prefs.webSearch) {
            Text(L("关闭")).tag(WebSearch.off)
            Text(L("每次询问")).tag(WebSearch.ask)
            Text(L("自动")).tag(WebSearch.auto)
        } label: {
            Text(L("联网搜索"))
            Text(L("需要时让它上网查资料，搜索词会离开这台设备。"))
        }
    }
}

/// Uploading and deleting cannot be undone, so they confirm in place. Turning off can, so it uses the toast.
public struct BackupSection: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmActions) private var actions
    @State private var asking: Ask?

    private enum Ask { case enable, delete }

    public init() {}

    private var isRunning: Bool { if case .running = model.backup.status { true } else { false } }

    private var status: String {
        let last = { (date: Date?) in date.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? String(localized: "还没有", bundle: .module) }
        if !model.backup.isOn { return String(localized: "对话和已记住的内容上传到你的 iCloud。不包括模型文件和临时对话。", bundle: .module) }
        if model.prefs.offlineMode { return String(localized: "离线模式开着，备份已暂停。", bundle: .module) }
        switch model.backup.status {
        case .noCloud: return ""
        case .signedOut: return String(localized: "这台设备没有登录 iCloud，登录后会接着备份。", bundle: .module)
        case .idle(let date): return String(localized: "上次备份：\(last(date))", bundle: .module)
        case .running: return String(localized: "正在备份，可以继续用。", bundle: .module)
        case .full(let missing, let date): return String(localized: "iCloud 空间不够，还差 \(MiniCPMCopy.size(missing))。上次备份：\(last(date))。", bundle: .module)
        }
    }

    public var body: some View {
        Section(L("备份与迁移")) {
            if model.backup.status != .noCloud {
                Toggle(isOn: Binding { model.backup.isOn || asking == .enable } set: { on in
                    if on {
                        asking = .enable
                    } else if asking == .enable {
                        asking = nil
                    } else {
                        Task { await model.disableBackup() }
                    }
                }) {
                    Text(L("备份到 iCloud"))
                    Text(status)
                }
                if asking == .enable {
                    confirm(L("开启后，对话记录会离开这台设备，存到你的 iCloud。之后会自动备份。"), L("开启备份")) {
                        await model.enableBackup()
                    }
                }
                if case .running(let fraction) = model.backup.status {
                    ProgressView(value: fraction) { Text(L("已备份 \(MiniCPMCopy.percent(fraction))")).font(.footnote) }
                }
                if model.backup.isOn && !model.prefs.offlineMode {
                    switch model.backup.status {
                    case .idle:
                        Button(L("立即备份")) { Task { await model.backUpNow() } }
                    case .full:
                        #if os(iOS)
                        Button(L("管理 iCloud 空间")) { actions.openSystemSettings(.appleAccount) }
                        #else
                        Button(L("去系统设置")) { actions.openSystemSettings(.appleAccount) }
                        #endif
                    case .signedOut:
                        Button(L("去系统设置")) { actions.openSystemSettings(.appleAccount) }
                    default:
                        EmptyView()
                    }
                }
                if model.backup.hasCloudCopy && !isRunning {
                    ActionRow(title: L("从备份恢复"), detail: L("把这台设备上没有的对话取回来。")) {
                        Button(L("恢复")) { Task { await model.restoreBackup() } }
                    }
                    ActionRow(title: L("删除 iCloud 里的备份"), detail: L("这台设备上的对话不受影响。")) {
                        Button(L("删除"), role: .destructive) { asking = .delete }
                    }
                    if asking == .delete {
                        confirm(L("删除后不能恢复。"), L("删除备份"), role: .destructive) {
                            await model.deleteCloudCopy()
                        }
                    }
                }
            }
            ActionRow(title: L("导出对话"), detail: L("把 \(model.exportableCount) 个对话存成一个文件，换设备时可以导入。文件里有对话全文，由你保管。")) {
                Button(L("导出")) { model.export() }.disabled(model.exportableCount == 0)
            }
            ActionRow(title: L("导入对话"), detail: L("从导出的文件恢复。不覆盖现有对话，重复的会跳过。")) {
                Button(L("导入")) { model.beginImport() }
            }
            if model.importFailed {
                VStack(alignment: .leading, spacing: 8) {
                    Label(L("读不了这个文件"), systemImage: "exclamationmark.triangle.fill").font(.subheadline.weight(.semibold))
                    Text(L("它不是 MiniCPM 导出的，或者来自更新的版本。现有对话没有变化。")).font(.footnote).foregroundStyle(.secondary)
                    Button(L("知道了")) { model.dismissImportFailure() }.font(.footnote).buttonStyle(.bordered)
                }
            }
        }
    }

    private func confirm(_ message: LocalizedStringResource, _ title: LocalizedStringResource, role: ButtonRole? = nil, action: @escaping @MainActor () async -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message).font(.footnote)
            HStack {
                Button(title, role: role) {
                    asking = nil
                    Task { await action() }
                }
                .minicpmProminentButton()
                Button(L("先不")) { asking = nil }.buttonStyle(.bordered)
            }
        }
    }
}
