import AppKit
import MiniCPMCore
import MiniCPMUI
import SwiftUI

/// Window-style menu bar popover showing active model telemetry, memory breakdown, and quick lifecycle actions.
struct MacMenuBarView: View {
    @Environment(AppModel.self) private var model
    @Environment(MacCompanionPanelController.self) private var companion
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    private var canReleaseMemory: Bool {
        !model.isRemote && model.loadedOptionID != nil && model.loadingOptionID == nil && model.reply == nil
    }

    private var breakdownInfo: (option: ModelOption, estimate: MemoryEstimate, device: Double)? {
        guard !model.isRemote,
              let option = model.currentOption,
              let estimate = model.currentMemoryEstimate,
              let device = estimate.deviceMemoryGB,
              device > 0
        else { return nil }
        return (option, estimate, device)
    }

    var body: some View {
        let breakdown = breakdownInfo
        VStack(alignment: .leading, spacing: 10) {
            ResourcePill(showsMemoryBar: breakdown == nil) {
                openWindow(id: "main")
                NSApp.activate()
            }

            if let breakdown {
                MemoryBreakdownBar(
                    option: breakdown.option,
                    estimate: breakdown.estimate,
                    deviceMemoryGB: breakdown.device,
                    compact: true
                )
                .padding(.horizontal, 16)
            }

            Divider()

            VStack(alignment: .leading, spacing: 2) {
                menuButton(companion.isVisible ? "隐藏桌面伴侣" : "显示桌面伴侣", systemImage: "macwindow.on.rectangle") {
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
                menuButton("打开 MiniCPM", systemImage: "macwindow") {
                    openWindow(id: "main")
                    NSApp.activate()
                }
                menuButton("新对话", systemImage: "square.and.pencil") {
                    model.newConversation()
                    openWindow(id: "main")
                    NSApp.activate()
                }
                menuButton("新临时对话", systemImage: "eye.slash") {
                    model.newConversation()
                    if model.current.isFresh && !model.current.isTemporary { model.toggleTemporary() }
                    openWindow(id: "main")
                    NSApp.activate()
                }
                menuButton("释放模型内存", systemImage: "memorychip") {
                    model.releaseLoadedModel()
                }
                .disabled(!canReleaseMemory)
            }
            .padding(.horizontal, 8)

            Divider()

            VStack(alignment: .leading, spacing: 2) {
                menuButton("设置…", systemImage: "gearshape") {
                    openSettings()
                    NSApp.activate()
                }
                menuButton("退出 MiniCPM", systemImage: "power") {
                    NSApp.terminate(nil)
                }
            }
            .padding(.horizontal, 8)
        }
        .padding(.vertical, 10)
        .frame(width: 288)
    }

    private func menuButton(_ title: LocalizedStringKey, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .contentShape(.rect)
                .minicpmHoverHighlight(cornerRadius: 6)
        }
        .buttonStyle(.plain)
    }
}
