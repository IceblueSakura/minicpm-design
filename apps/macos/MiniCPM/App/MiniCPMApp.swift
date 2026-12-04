import AppKit
import MiniCPMCore
import MiniCPMUI
import SwiftUI

@main
struct MiniCPMApp: App {
    @NSApplicationDelegateAdaptor(MiniCPMAppDelegate.self) private var delegate
    // Real engines replace the stubs inside `AppModel.stubbed`. See apps/macos/README.md.
    @State private var model = AppModel.stubbed(arguments: ProcessInfo.processInfo.arguments)
    @State private var reader = SpeechReader()
    @State private var router = MacAppRouter()
    // The menu bar item's visibility lives in its own state and is synced with the preference by `onChange`.
    // A binding that reads and writes `model.prefs` inside this body re-enters the scene graph when a second window opens.
    @State private var showsMenuBarItem = true
    #if DEBUG
    private let galleryOptions = GalleryLaunchOptions(arguments: ProcessInfo.processInfo.arguments)
    #endif

    var body: some Scene {
        Window("MiniCPM", id: "main") {
            #if DEBUG
            if galleryOptions.isEnabled {
                ComponentGalleryView(
                    initialSection: galleryOptions.section,
                    initialThemeID: galleryOptions.themeID,
                    initialAppearance: galleryOptions.appearance
                )
                .frame(minWidth: 900, minHeight: 620)
            } else {
                mainWindowContent
            }
            #else
            mainWindowContent
            #endif
        }
        .defaultSize(width: 1280, height: 800)
        .commands { MiniCPMCommands(model: model, router: router) }

        #if DEBUG
        Window("组件陈列台", id: "gallery") {
            ComponentGalleryView()
                .frame(minWidth: 900, minHeight: 620)
        }
        .defaultSize(width: 1080, height: 740)
        #endif

        // ⌘, opens this window. Pages are reached through `MacAppRouter.settingsPage`.
        Settings {
            MacSettingsView()
                .environment(model)
                .environment(router)
                .environment(\.minicpmActions, .live)
                .minicpmTheme(themeID: model.prefs.themeID, appearance: model.prefs.appearance, accentPreference: model.prefs.accentPreference)
        }

        MenuBarExtra("MiniCPM", systemImage: "waveform", isInserted: $showsMenuBarItem) {
            MacMenuBarView()
                .environment(model)
                .environment(router)
                .environment(\.minicpmActions, .live)
                .minicpmTheme(themeID: model.prefs.themeID, appearance: model.prefs.appearance, accentPreference: model.prefs.accentPreference)
        }
        .menuBarExtraStyle(.window)
    }

    private var mainWindowContent: some View {
        MacRootView()
            .environment(model)
            .environment(reader)
            .environment(router)
            .environment(\.minicpmActions, .live)
            .minicpmTheme(themeID: model.prefs.themeID, appearance: model.prefs.appearance, accentPreference: model.prefs.accentPreference)
            .onChange(of: model.prefs.keepInMenuBar, initial: true) { _, keeps in showsMenuBarItem = keeps }
            .onChange(of: showsMenuBarItem) { _, shown in model.prefs.keepInMenuBar = shown }
    }
}

/// Menu commands: ⌘N new, ⇧⌘N temporary, ⌘K search, ⌘B sidebar, ⌘I details,
/// ⇧⌘M models, ⌘⌥T deep thinking, ⌘R regenerate, ⇧⌘C copy last reply, ⌘⌫ delete, Esc stop.
struct MiniCPMCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    let model: AppModel
    let router: MacAppRouter

    private var lastAssistantMessage: AssistantMessage? {
        for item in model.current.items.reversed() {
            if case .assistant(let message) = item, !message.text.isEmpty {
                return message
            }
        }
        return nil
    }

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("新对话") { model.newConversation() }
                .keyboardShortcut("n")
            Button("新临时对话") {
                model.newConversation()
                if model.current.isFresh && !model.current.isTemporary { model.toggleTemporary() }
            }
            .keyboardShortcut("n", modifiers: [.command, .shift])
        }
        CommandGroup(after: .textEditing) {
            Button("搜索对话") { router.searchRequest &+= 1 }
                .keyboardShortcut("k")
        }
        CommandGroup(before: .sidebar) {
            Button("显示或隐藏侧栏") { router.toggleSidebarRequest &+= 1 }
                .keyboardShortcut("b")
            Button("显示或隐藏对话详情") { router.toggleInspectorRequest &+= 1 }
                .keyboardShortcut("i")
        }
        CommandMenu("对话") {
            Button("切换模型") { router.showsModelPopover.toggle() }
                .keyboardShortcut("m", modifiers: [.command, .shift])
            Button("深度思考") { model.thinking.toggle() }
                .keyboardShortcut("t", modifiers: [.command, .option])
            Divider()
            Button("复制上次回答") {
                if let last = lastAssistantMessage { MacPasteboard.copy(last.text) }
            }
            .keyboardShortcut("c", modifiers: [.command, .shift])
            .disabled(lastAssistantMessage == nil)

            Button("重新生成上次回答") {
                if let last = lastAssistantMessage { model.regenerate(last.id) }
            }
            .keyboardShortcut("r")
            .disabled(lastAssistantMessage == nil || model.reply != nil)

            Button("停止生成") { model.stopReply() }
                .keyboardShortcut(.escape, modifiers: [])
                .disabled(model.reply == nil)

            Divider()

            Button("删除当前对话", role: .destructive) { model.delete(model.currentID) }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(model.current.isBlank)
        }
        #if DEBUG
        CommandGroup(after: .windowList) {
            Button("组件陈列台") { openWindow(id: "gallery") }
        }
        #endif
    }
}
