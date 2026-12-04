import AppKit
import MiniCPMCore
import MiniCPMUI
import SwiftUI
import UniformTypeIdentifiers

struct MacRootView: View {
    @Environment(AppModel.self) private var model
    @Environment(MacAppRouter.self) private var router
    @Environment(SpeechReader.self) private var reader
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        @Bindable var model = model
        ZStack {
            // Locked, the content is not built at all, so assistive technology cannot reach the conversation underneath.
            if model.isLocked {
                MacLockView()
            } else if model.device == nil {
                Color.clear
            } else if model.onboarding != nil {
                MacOnboardingView()
            } else {
                MacMainView()
            }
        }
        .frame(minWidth: 460, minHeight: 480)
        .overlay {
            if model.isScreenCaptured && model.prefs.coverWhileRecording {
                ZStack {
                    Rectangle().fill(.background)
                    BrandMark().frame(width: 56, height: 56)
                }
                .ignoresSafeArea()
                .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .bottom) {
            if model.onboarding != nil { ToastBanner() }
        }
        .environment(reader)
        // An export is a file in the app's folder; the user chooses where it goes.
        .fileMover(isPresented: Binding { model.exportFile != nil && !router.isSettingsOpen } set: { if !$0 { model.exportFile = nil } }, file: model.exportFile?.url) { _ in
            model.exportFile = nil
        }
        .fileImporter(isPresented: Binding { model.isPickingImport && !router.isSettingsOpen } set: { model.isPickingImport = $0 }, allowedContentTypes: [.json]) { result in
            if let url = try? result.get() { Task { await model.importFile(url) } }
        }
        .task { await model.start() }
        .onAppear {
            (NSApp.delegate as? MiniCPMAppDelegate)?.registerDropHandler { urls in
                let conversationID = model.currentID
                for url in urls {
                    do { model.addAttachment(try AttachmentStorage.store(pickedFile: url), to: conversationID) }
                    catch { model.show(.actionFailed) }
                }
                openWindow(id: "main")
                NSApp.activate()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                model.didEnterBackground()
                reader.stop()
            } else if phase == .active {
                model.didBecomeActive()
            }
        }
        // Settings is its own window on the Mac: shared flows ask for a page, and this opens it there.
        .onChange(of: model.settingsRoute, initial: true) { _, page in
            guard let page else { return }
            router.settingsPage = page == .index ? .general : page
            model.settingsRoute = nil
            Task { @MainActor in openSettings() }
        }
        .onChange(of: model.prefs.keepInMenuBar, initial: true) { _, keeps in
            MiniCPMAppDelegate.keepsRunningInMenuBar = keeps
        }
    }
}

private struct MacLockView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ZStack {
            Rectangle().fill(.background)
            VStack(spacing: 24) {
                BrandMark().frame(width: 56, height: 56)
                Button("解锁") { Task { await model.unlock() } }
                    .prominentGlassButton()
                    .controlSize(.large)
            }
        }
        .ignoresSafeArea()
        .task { await model.unlock() }
    }
}

/// System split view with persistent sidebar visibility, current conversation thread, and inspector column.
struct MacMainView: View {
    @Environment(AppModel.self) private var model
    @Environment(MacAppRouter.self) private var router
    @SceneStorage("mac.sidebarVisible") private var sidebarVisible = true
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            MacSidebarView()
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 360)
        } detail: {
            MacChatView()
                .id(model.currentID)
        }
        .onAppear {
            columnVisibility = sidebarVisible ? .all : .detailOnly
        }
        .onChange(of: columnVisibility) { _, visibility in
            sidebarVisible = visibility != .detailOnly
        }
        .onChange(of: router.toggleSidebarRequest) { _, _ in
            columnVisibility = (columnVisibility == .detailOnly) ? .all : .detailOnly
        }
    }
}
