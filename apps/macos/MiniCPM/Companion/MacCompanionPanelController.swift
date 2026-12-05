import AppKit
import MiniCPMCore
import MiniCPMUI
import Observation
import SwiftUI

/// Real non-activating Liquid Glass floating NSPanel hosting the macOS Desktop Companion HUD.
/// Follows settled rules:
/// - Non-activating by default so controls never steal focus from editor/browser windows (accepts key focus on demand for quick text input).
/// - Freely draggable across screen edges (`isMovableByWindowBackground = true`).
/// - Full-Screen Space policy: `.moveToActiveSpace` when idle/paused; upgrades to `.canJoinAllSpaces` + `.fullScreenAuxiliary` when actively capturing (L1) or explicitly summoned.
@MainActor
@Observable
final class MacCompanionPanelController {
    let live: LiveShowcaseModel
    private(set) var isVisible = false
    private(set) var explicitlySummoned = false

    @ObservationIgnored private var panel: CompanionFloatingPanel?
    @ObservationIgnored private var hostingView: NSHostingView<AnyView>?
    @ObservationIgnored private var waveTask: Task<Void, Never>?
    @ObservationIgnored private var onOpenMainWindow: (@MainActor () -> Void)?

    private var themeID: String = ThemeCatalog.defaultID
    private var appearance: AppAppearance = .system
    private var accentPreference: AccentPreference = .system

    init(live: LiveShowcaseModel = LiveShowcaseModel()) {
        self.live = live
    }

    func configure(
        themeID: String,
        appearance: AppAppearance,
        accentPreference: AccentPreference,
        onOpenMainWindow: @escaping @MainActor () -> Void
    ) {
        self.themeID = themeID
        self.appearance = appearance
        self.accentPreference = accentPreference
        self.onOpenMainWindow = onOpenMainWindow
        refreshPanelContent()
    }

    func updateTheme(themeID: String, appearance: AppAppearance, accentPreference: AccentPreference) {
        guard self.themeID != themeID || self.appearance != appearance || self.accentPreference != accentPreference else { return }
        self.themeID = themeID
        self.appearance = appearance
        self.accentPreference = accentPreference
        refreshPanelContent()
    }

    func toggle(expanded: Bool? = nil) {
        if isVisible {
            hide()
        } else {
            show(expanded: expanded, summonedByUser: true)
        }
    }

    func show(expanded: Bool? = nil, summonedByUser: Bool = true) {
        if let expanded { live.isCompanionExpanded = expanded }
        explicitlySummoned = summonedByUser
        let panel = ensurePanel()
        updateSpaceBehavior(for: panel)
        refreshPanelContent()
        panel.orderFrontRegardless()
        isVisible = true
        ensureWaveTicker()
    }

    func hide() {
        explicitlySummoned = false
        panel?.orderOut(nil)
        isVisible = false
        stopWaveTickerIfUnused()
    }

    func startWaveTickerForGallery() {
        ensureWaveTicker()
    }

    func applyLaunchArguments(_ arguments: [String], onOpenMainWindow: @escaping @MainActor () -> Void) {
        self.onOpenMainWindow = onOpenMainWindow
        if let idx = arguments.firstIndex(of: "-live-state"), arguments.indices.contains(idx + 1) {
            switch arguments[idx + 1] {
            case "paused": live.applyScenario(.paused)
            case "overlap": live.applyScenario(.overlap)
            case "listening": live.applyScenario(.listening)
            case "speaking": live.applyScenario(.userSpeaking)
            case "force": live.applyScenario(.forceListen)
            case "preparing": live.applyScenario(.preparing)
            case "ended": live.endSession()
            default: break
            }
        }
        if let idx = arguments.firstIndex(of: "-companion"), arguments.indices.contains(idx + 1) {
            switch arguments[idx + 1] {
            case "collapsed": show(expanded: false, summonedByUser: true)
            case "expanded": show(expanded: true, summonedByUser: true)
            default: break
            }
        }
    }

    private func ensurePanel() -> CompanionFloatingPanel {
        if let panel { return panel }
        let created = CompanionFloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 240),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        created.isFloatingPanel = true
        created.level = .floating
        created.isOpaque = false
        created.backgroundColor = .clear
        created.hasShadow = true
        created.isMovableByWindowBackground = true
        created.hidesOnDeactivate = false
        created.title = "MiniCPM 桌面伴侣"
        created.titleVisibility = .hidden
        created.titlebarAppearsTransparent = true
        created.animationBehavior = .utilityWindow
        created.appearance = resolvedNSAppearance

        let host = NSHostingView(rootView: makeRootView())
        host.sizingOptions = [.intrinsicContentSize]
        created.contentView = host
        hostingView = host
        panel = created

        positionInitialFrame(created)
        return created
    }

    private func positionInitialFrame(_ panel: NSPanel) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        panel.layoutIfNeeded()
        let fitting = panel.contentView?.fittingSize ?? NSSize(width: 420, height: 260)
        let origin = NSPoint(
            x: visible.maxX - fitting.width - 28,
            y: visible.maxY - fitting.height - 22
        )
        panel.setFrame(NSRect(origin: origin, size: fitting), display: true)
    }

    private func refreshPanelContent() {
        guard let panel, let hostingView else { return }
        let previousFrame = panel.frame
        panel.appearance = resolvedNSAppearance
        hostingView.rootView = makeRootView()
        updateSpaceBehavior(for: panel)
        // Re-anchor top-right edge smoothly when collapsing/expanding
        Task { @MainActor [weak self, weak panel] in
            guard let self, let panel else { return }
            panel.layoutIfNeeded()
            let fitting = self.hostingView?.fittingSize ?? previousFrame.size
            guard fitting.width > 10, fitting.height > 10 else { return }
            let newOrigin = NSPoint(
                x: previousFrame.maxX - fitting.width,
                y: previousFrame.maxY - fitting.height
            )
            panel.setFrame(NSRect(origin: newOrigin, size: fitting), display: true, animate: false)
        }
    }

    private var resolvedNSAppearance: NSAppearance? {
        switch appearance {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }

    private func updateSpaceBehavior(for panel: NSPanel) {
        if live.isActivelyCapturing || explicitlySummoned {
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        } else {
            panel.collectionBehavior = [.moveToActiveSpace]
        }
    }

    private func makeRootView() -> AnyView {
        let controller = self
        let openMain = onOpenMainWindow ?? {}
        let view = CompanionHUDContentView(
            live: live,
            onOpenMainWindow: openMain,
            onCloseHUD: { [weak controller] in controller?.hide() }
        )
        .padding(14) // Margin for Liquid Glass outer glow/shadow without clipping
        .minicpmTheme(themeID: themeID, appearance: appearance, accentPreference: accentPreference)
        .onChange(of: live.isCompanionExpanded) { _, _ in
            controller.refreshPanelContent()
        }
        .onChange(of: live.isActivelyCapturing) { _, _ in
            if let panel = controller.panel {
                controller.updateSpaceBehavior(for: panel)
            }
        }
        return AnyView(view)
    }

    private func ensureWaveTicker() {
        guard waveTask == nil else { return }
        waveTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(83)) // ~12 Hz per tokens/base.json waveform.sample-rate
                guard let self, !Task.isCancelled else { break }
                self.live.advanceWaveTick()
            }
        }
    }

    private func stopWaveTickerIfUnused() {
        guard !isVisible else { return }
        waveTask?.cancel()
        waveTask = nil
    }
}

private final class CompanionFloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
