import MiniCPMCore
import MiniCPMUI
import SwiftUI

/// Tapping the title: what the desktop header and composer show at once lives here on a phone.
struct TitleSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmActions) private var actions
    @State private var showsResources = false
    /// Runs after this sheet closes, because another sheet cannot open from under it.
    let after: @MainActor (@escaping @MainActor () -> Void) -> Void
    let rename: @MainActor () -> Void
    let showDetails: @MainActor () -> Void

    init(
        after: @escaping @MainActor (@escaping @MainActor () -> Void) -> Void,
        rename: @escaping @MainActor () -> Void,
        showDetails: @escaping @MainActor () -> Void
    ) {
        self.after = after
        self.rename = rename
        self.showDetails = showDetails
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    // A mistap must do nothing, so the confirm opens in place, under the row.
                    ModelChoiceList(style: .switcher) { _ in close { model.settingsRoute = .models } }
                    ModelLoadStatusRow()
                    ResourcePill { showsResources = true }
                        .listRowInsets(EdgeInsets())
                } header: {
                    Text(model.isRemote ? "模型 · 所有对话共用" : "模型 · 一次只运行一个，所有对话共用")
                }

                Section("运行位置") {
                    placeRow(.local, title: "这台设备", detail: model.backupOn ? "在本机处理" : "内容不离开本机")
                    placeRow(.remote, title: "远程服务", detail: model.remoteURL.isEmpty ? "还没设置，去填写地址" : "内容会发送到 \(model.remoteHost)")
                }

                Section("场景") {
                    Picker("应用场景", selection: Binding { model.current.scene } set: { model.setScene($0) }) {
                        ForEach(model.activeScenes) { Text(Copy.sceneName($0)).tag($0) }
                    }
                }

                Section {
                    let named = !model.current.isBlank
                    if named && !model.current.isTemporary {
                        Button("重命名", systemImage: "pencil") { close(then: rename) }
                    }
                    Button("对话详情", systemImage: "info.circle") { close(then: showDetails) }
                    if named {
                        Button("导出这段对话", systemImage: "square.and.arrow.up") { close { model.export(model.currentID) } }
                        Button("删除对话", systemImage: "trash", role: .destructive) {
                            model.delete(model.currentID)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("当前对话")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
            .overlay(alignment: .bottom) { ToastBanner(announces: false) }
            .privacyCovered(inSheet: true)
            .navigationDestination(isPresented: $showsResources) {
                ResourceDetailView(onOpenModelSettings: { close { model.settingsRoute = .models } })
                    .navigationTitle("资源状态")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    private func placeRow(_ place: Place, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        Button {
            if model.place != place { actions.triggerFeedback(.switched) }
            if place == .remote && model.remoteURL.isEmpty {
                close { model.setPlace(.remote) }
            } else {
                model.setPlace(place)
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(Color.primary)
                    Text(detail).font(.caption).foregroundStyle(Color.secondary)
                }
                Spacer()
                if model.place == place {
                    Image(systemName: "checkmark").foregroundStyle(theme.jade).accessibilityLabel("使用中")
                }
            }
        }
    }

    private func close(then action: @escaping @MainActor () -> Void) {
        after(action)
        dismiss()
    }
}
