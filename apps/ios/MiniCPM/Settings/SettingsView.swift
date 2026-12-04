import AVFoundation
import MiniCPMCore
import MiniCPMUI
import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

/// Thin iOS settings shell composing shared `SettingsKit` pages inside a sheet NavigationStack.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var path: [SettingsPage]

    init(start: SettingsPage) {
        path = start == .index ? [] : [start]
    }

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $path) {
            Form {
                Section {
                    link(.general, "通用", "gearshape")
                    link(.appearance, "外观", "paintpalette")
                    link(.reply, "回答与人设", "text.bubble")
                    link(.models, "模型", "cpu")
                    link(.privacy, "隐私与数据", "checkmark.shield")
                    link(.scenes, "应用场景", "square.grid.2x2")
                }
                Section {
                    link(.advanced, "高级", "ellipsis.circle")
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .navigationDestination(for: SettingsPage.self) { page in
                destination(page)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .overlay(alignment: .bottom) { ToastBanner(announces: false) }
        .sheet(item: $model.exportFile) { ShareSheet(url: $0.url) }
        .fileImporter(isPresented: $model.isPickingImport, allowedContentTypes: [.json]) { result in
            if let url = try? result.get() { Task { await model.importFile(url) } }
        }
        .privacyCovered(inSheet: true)
    }

    private func link(_ page: SettingsPage, _ title: LocalizedStringKey, _ image: String) -> some View {
        NavigationLink(value: page) { Label(title, systemImage: image) }
    }

    @ViewBuilder
    private func destination(_ page: SettingsPage) -> some View {
        switch page {
        case .index, .general:
            iOSGeneralSettings().navigationTitle("通用")
        case .appearance:
            AppearanceSettingsContent(showsAccentControl: false).navigationTitle("外观")
        case .reply:
            ReplySettingsContent().navigationTitle("回答与人设")
        case .models:
            ModelSettingsContent(showsWiFiOnly: true).navigationTitle("模型")
        case .privacy:
            iOSPrivacySettings().navigationTitle("隐私与数据")
        case .scenes:
            SceneSettingsContent().navigationTitle("应用场景")
        case .advanced:
            AdvancedSettingsContent().navigationTitle("高级")
        case .reminders:
            RemindersContent().navigationTitle("定时通知")
        case .memories:
            MemoriesContent().navigationTitle("已记住的内容")
        case .network:
            NetworkLogContent().navigationTitle("联网记录")
        case .developer:
            DeveloperContent().navigationTitle("资源服务")
        }
    }
}

private struct iOSGeneralSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            GeneralLanguageSection()
            GeneralOpenToSection()
            GeneralRemindersSection()
            Section("反馈") {
                SettingToggle(
                    title: LocalizedStringResource("触感反馈"),
                    detail: LocalizedStringResource("操作时轻微震动。"),
                    isOn: $model.prefs.haptics
                )
            }
        }
    }
}

private struct iOSPrivacySettings: View {
    @Environment(\.minicpmActions) private var actions
    @State private var camera = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var microphone = AVCaptureDevice.authorizationStatus(for: .audio)
    @State private var notifications = UNAuthorizationStatus.notDetermined

    var body: some View {
        PrivacySettingsContent(
            showsHidePreview: true,
            lockDetail: LocalizedStringResource("用面容、指纹或系统密码打开。")
        ) {
            permission("摄像头", "拍照提问", label(camera))
            permission("麦克风", "说话输入", label(microphone))
            permission("通知", "定时通知", label(notifications))
        }
        .task {
            notifications = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        }
    }

    private func permission(_ title: LocalizedStringKey, _ detail: LocalizedStringKey, _ status: LocalizedStringKey) -> some View {
        LabeledContent {
            HStack {
                Text(status)
                Button("管理") { actions.openSystemSettings(.privacy) }.buttonStyle(.borderless)
            }
        } label: {
            Text(title)
            Text(detail)
        }
    }

    private func label(_ status: AVAuthorizationStatus) -> LocalizedStringKey {
        switch status {
        case .authorized: "已允许"
        case .denied, .restricted: "已拒绝"
        default: "未决定"
        }
    }

    private func label(_ status: UNAuthorizationStatus) -> LocalizedStringKey {
        switch status {
        case .authorized, .provisional, .ephemeral: "已允许"
        case .denied: "已拒绝"
        default: "未决定"
        }
    }
}

#Preview {
    SettingsView(start: .index).environment(PreviewData.model())
}
