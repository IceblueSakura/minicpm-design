import AppKit
import MiniCPMCore
import MiniCPMUI
import Observation
import SwiftUI

enum MacPasteboard {
    @MainActor
    static func copy(_ text: String) {
        PlatformActions.live.copyText(text)
    }
}

/// Cross-scene UI triggers shared among the main window, Settings window, commands, and MenuBarExtra.
@MainActor
@Observable
final class MacAppRouter {
    /// While the Settings window is open it owns file export and import, so the main window does not also present them.
    var isSettingsOpen = false
    var settingsPage = SettingsPage.general
    /// Bumped by menu commands so the active main window focuses search, toggles columns, or opens popovers.
    var searchRequest = 0
    var toggleSidebarRequest = 0
    var toggleInspectorRequest = 0
    var showsModelPopover = false
}

/// Handles app lifecycle when the last window closes in menu-bar mode and routes Dock file drops into the main chat.
final class MiniCPMAppDelegate: NSObject, NSApplicationDelegate {
    static var keepsRunningInMenuBar = true

    @MainActor private var bufferedDropURLs: [URL] = []
    @MainActor private var dropHandler: (@MainActor ([URL]) -> Void)?

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !Self.keepsRunningInMenuBar
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            if let handler = self.dropHandler {
                handler(urls)
            } else {
                self.bufferedDropURLs.append(contentsOf: urls)
            }
        }
    }

    @MainActor
    func registerDropHandler(_ handler: @escaping @MainActor ([URL]) -> Void) {
        dropHandler = handler
        if !bufferedDropURLs.isEmpty {
            let urls = bufferedDropURLs
            bufferedDropURLs = []
            handler(urls)
        }
    }
}
