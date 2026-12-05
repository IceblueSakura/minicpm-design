import MiniCPMCore
import MiniCPMUI
import SwiftUI
import UniformTypeIdentifiers

struct MacChatView: View {
    @Environment(AppModel.self) private var model
    @Environment(MacAppRouter.self) private var router
    @Environment(MacCompanionPanelController.self) private var companion
    @Environment(\.openWindow) private var openWindow
    @SceneStorage("mac.showsInspector") private var showsInspector = false
    @State private var renaming: Conversation?
    @State private var newTitle = ""
    @State private var composerHeight: CGFloat = 0
    @State private var isDropTarget = false

    private var title: String {
        let conversation = model.current
        guard conversation.isFresh else { return conversation.title }
        return conversation.isTemporary ? String(localized: "临时对话") : model.currentOption?.name ?? "MiniCPM"
    }

    var body: some View {
        @Bindable var router = router
        Group {
            if model.current.isBlank {
                MacEmptyConversationView()
            } else {
                MacThreadView()
            }
        }
        // Paper only under the conversation. The toolbar, sidebar, inspector and popovers stay on system backgrounds.
        .minicpmPaperBackground()
        .safeAreaBar(edge: .bottom) {
            MacComposerArea().onGeometryChange(for: CGFloat.self, of: \.size.height) { composerHeight = $0 }
        }
        // Outside the bar, because a view hanging out of it shows but takes no clicks.
        .overlay(alignment: .bottom) { ToastBanner(bottomInset: composerHeight + 8) }
        .overlay {
            if isDropTarget {
                RoundedRectangle(cornerRadius: 12).strokeBorder(.tint, style: StrokeStyle(lineWidth: 2, dash: [6, 4])).padding(8).allowsHitTesting(false)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTarget) { providers in
            let conversationID = model.currentID
            for provider in providers {
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    guard let url else { return }
                    Task { @MainActor in
                        do { model.addAttachment(try AttachmentStorage.store(pickedFile: url), to: conversationID) }
                        catch { model.show(.actionFailed) }
                    }
                }
            }
            return true
        }
        .toolbar { toolbar }
        .inspector(isPresented: $showsInspector) {
            MacConversationDetailsView()
                .inspectorColumnWidth(min: 260, ideal: 296, max: 380)
        }
        .onChange(of: router.toggleInspectorRequest) { _, _ in
            showsInspector.toggle()
        }
        .alert("重命名", item: $renaming) { conversation in
            TextField("名称", text: $newTitle)
            Button("保存") { model.rename(conversation.id, to: newTitle) }
            Button("取消", role: .cancel) {}
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        @Bindable var router = router
        ToolbarItem(placement: .principal) {
            Button {
                router.showsModelPopover.toggle()
            } label: {
                VStack(spacing: 0) {
                    HStack(spacing: 4) {
                        Text(title).font(.headline).lineLimit(1)
                        Image(systemName: "chevron.down").font(.caption2.weight(.semibold))
                    }
                    Text(Copy.headStatus(model.headStatus)).font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 2)
                .fixedSize()
            }
            .buttonStyle(.plain)
            .accessibilityHint("打开模型和处理位置")
            .popover(isPresented: $router.showsModelPopover, arrowEdge: .bottom) {
                MacModelPopover()
            }
        }
        ToolbarItemGroup {
            if model.current.isFresh {
                Button("临时对话", systemImage: "eye.slash") { model.toggleTemporary() }
                    .symbolVariant(model.current.isTemporary ? .fill : .none)
                    .accessibilityValue(model.current.isTemporary ? "已开启" : "已关闭")
            } else {
                Menu {
                    Button("重命名", systemImage: "pencil") {
                        newTitle = model.current.title
                        renaming = model.current
                    }
                    .disabled(model.current.isTemporary)
                    Button("导出这段对话", systemImage: "square.and.arrow.up") { model.export(model.currentID) }
                    Button("删除对话", systemImage: "trash", role: .destructive) { model.delete(model.currentID) }
                } label: {
                    Label("对话", systemImage: "ellipsis.circle")
                }
            }
            Button(companion.isVisible ? "隐藏桌面伴侣" : "桌面伴侣", systemImage: "macwindow.on.rectangle") {
                companion.configure(
                    themeID: model.prefs.themeID,
                    appearance: model.prefs.appearance,
                    accentPreference: model.prefs.accentPreference
                ) {
                    openWindow(id: "main")
                    NSApp.activate()
                }
                companion.toggle()
            }
            .help("显示或隐藏非抢焦桌面伴侣浮条 (⇧⌘L)")
            Button("对话详情", systemImage: "sidebar.right") { showsInspector.toggle() }
        }
    }
}

/// Models and where they run, anchored to the title: what the iPhone puts in a sheet is a popover here.
struct MacModelPopover: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Form {
            Section {
                ModelChoiceList(style: .switcher) { _ in model.settingsRoute = .models }
                ModelLoadStatusRow()
            } header: {
                Text(model.isRemote ? "模型 · 所有对话共用" : "模型 · 一次只运行一个，所有对话共用")
            }
            Section("运行位置") {
                Picker("运行位置", selection: Binding { model.place } set: { model.setPlace($0) }) {
                    Text("这台设备").tag(Place.local)
                    Text("远程服务").tag(Place.remote)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Text(Copy.privacyLine(model.privacy)).font(.footnote).foregroundStyle(.secondary)
            }
            Section("场景") {
                Picker("应用场景", selection: Binding { model.current.scene } set: { model.setScene($0) }) {
                    ForEach(model.activeScenes) { Text(Copy.sceneName($0)).tag($0) }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 380)
        .frame(minHeight: 320, maxHeight: 560)
    }
}

/// The first screen: you can start right away, and it says where content goes.
struct MacEmptyConversationView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme

    var body: some View {
        let temporary = model.current.isTemporary
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    if proxy.size.height > 320 {
                        BrandMark().frame(width: 48, height: 48)
                    }
                    Text(temporary ? "这段对话不会留下" : "想一起做点什么？")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(theme.ink)
                    Text(temporary ? "离开后不保存记录，也不写入记忆。" : "打字，或者把图片和文档拖进来给它看。")
                        .foregroundStyle(theme.ink2)
                    Label {
                        Text(Copy.privacyLine(model.privacy))
                    } icon: {
                        Image(systemName: "checkmark.shield").foregroundStyle(theme.jade)
                    }
                    .font(.footnote)
                    .foregroundStyle(theme.ink2)
                    Picker("应用场景", selection: Binding { model.current.scene } set: { model.setScene($0) }) {
                        ForEach(model.activeScenes) { Text(Copy.sceneName($0)).tag($0) }
                    }
                    .labelsHidden()
                    .fixedSize()
                }
                .multilineTextAlignment(.center)
                .padding(24)
                .frame(maxWidth: .infinity)
                .frame(minHeight: proxy.size.height)
            }
        }
    }
}
