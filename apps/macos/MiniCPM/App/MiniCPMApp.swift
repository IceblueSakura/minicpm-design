#if !OMNI_DUPLEX
import AppKit
import MiniCPMCore
import MiniCPMUI
import SwiftUI

@main
struct MiniCPMApp: App {
    @NSApplicationDelegateAdaptor(MiniCPMAppDelegate.self) private var delegate
    // Real engines replace the stubs inside `AppModel.stubbed`. See apps/macos/README.md.
    @State private var model = AppModel.stubbed(arguments: ProcessInfo.processInfo.arguments)
    @State private var companion = MacCompanionPanelController()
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
                GalleryRootWrapper(
                    options: galleryOptions,
                    model: model,
                    companion: companion
                )
                .frame(minWidth: 1080, minHeight: 720)
            } else {
                mainWindowContent
            }
            #else
            mainWindowContent
            #endif
        }
        .defaultSize(width: 1280, height: 800)
        .commands { MiniCPMCommands(model: model, router: router, companion: companion) }

        #if DEBUG
        Window("组件陈列台", id: "gallery") {
            GalleryRootWrapper(
                options: GalleryLaunchOptions(arguments: ["-gallery", "companion"]),
                model: model,
                companion: companion
            )
            .frame(minWidth: 1080, minHeight: 720)
        }
        .defaultSize(width: 1200, height: 780)
        #endif

        // ⌘, opens this window. Pages are reached through `MacAppRouter.settingsPage`.
        Settings {
            MacSettingsView()
                .environment(model)
                .environment(router)
                .environment(companion)
                .environment(\.minicpmActions, .live)
                .minicpmTheme(themeID: model.prefs.themeID, appearance: model.prefs.appearance, accentPreference: model.prefs.accentPreference)
        }

        MenuBarExtra("MiniCPM", systemImage: "waveform", isInserted: $showsMenuBarItem) {
            MacMenuBarView()
                .environment(model)
                .environment(router)
                .environment(companion)
                .environment(\.minicpmActions, .live)
                .minicpmTheme(themeID: model.prefs.themeID, appearance: model.prefs.appearance, accentPreference: model.prefs.accentPreference)
        }
        .menuBarExtraStyle(.window)
    }

    private var mainWindowContent: some View {
        MacRootView()
            .environment(model)
            .environment(companion)
            .environment(reader)
            .environment(router)
            .environment(\.minicpmActions, .live)
            .minicpmTheme(themeID: model.prefs.themeID, appearance: model.prefs.appearance, accentPreference: model.prefs.accentPreference)
            .onChange(of: model.prefs.keepInMenuBar, initial: true) { _, keeps in showsMenuBarItem = keeps }
            .onChange(of: showsMenuBarItem) { _, shown in model.prefs.keepInMenuBar = shown }
            .onChange(of: model.prefs.themeID, initial: true) { _, id in
                companion.updateTheme(themeID: id, appearance: model.prefs.appearance, accentPreference: model.prefs.accentPreference)
            }
            .onChange(of: model.prefs.appearance, initial: true) { _, app in
                companion.updateTheme(themeID: model.prefs.themeID, appearance: app, accentPreference: model.prefs.accentPreference)
            }
            .onChange(of: model.prefs.accentPreference, initial: true) { _, acc in
                companion.updateTheme(themeID: model.prefs.themeID, appearance: model.prefs.appearance, accentPreference: acc)
            }
            .task {
                companion.applyLaunchArguments(ProcessInfo.processInfo.arguments) {
                    NSApp.activate()
                }
            }
    }
}

#if DEBUG
private struct GalleryRootWrapper: View {
    @Environment(\.openWindow) private var openWindow
    let options: GalleryLaunchOptions
    let model: AppModel
    let companion: MacCompanionPanelController

    var body: some View {
        ComponentGalleryView(
            initialSection: options.section,
            initialThemeID: options.themeID,
            initialAppearance: options.appearance,
            live: companion.live,
            onToggleFloatingHUD: {
                companion.configure(
                    themeID: options.themeID,
                    appearance: options.appearance,
                    accentPreference: model.prefs.accentPreference
                ) {
                    openWindow(id: "main")
                    NSApp.activate()
                }
                companion.toggle()
            },
            onThemeChange: { themeID, appearance in
                companion.updateTheme(themeID: themeID, appearance: appearance, accentPreference: model.prefs.accentPreference)
            }
        )
        .task {
            companion.configure(
                themeID: options.themeID,
                appearance: options.appearance,
                accentPreference: model.prefs.accentPreference
            ) {
                openWindow(id: "main")
                NSApp.activate()
            }
            companion.applyLaunchArguments(ProcessInfo.processInfo.arguments) {
                openWindow(id: "main")
                NSApp.activate()
            }
        }
    }
}
#endif

/// Menu commands: ⌘N new, ⇧⌘N temporary, ⌘K search, ⌘B sidebar, ⌘I details,
/// ⇧⌘M models, ⌘⌥T deep thinking, ⌘R regenerate, ⇧⌘C copy last reply, ⌘⌫ delete, Esc stop.
struct MiniCPMCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    let model: AppModel
    let router: MacAppRouter
    let companion: MacCompanionPanelController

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
            Button(companion.isVisible ? "隐藏桌面伴侣" : "显示桌面伴侣") {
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
            .keyboardShortcut("l", modifiers: [.command, .shift])
            Divider()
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
#endif
