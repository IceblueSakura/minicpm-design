import MiniCPMCore
import SwiftUI

/// What is wrong or in progress, what was kept, and the next step. Only the user moves content to the other place.
public struct StatusBannerView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmMetrics) private var metrics
    @Environment(\.minicpmActions) private var actions

    public init() {}

    public var body: some View {
        if let banner = model.banner {
            let text = MiniCPMCopy.banner(banner)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: text.isProblem ? "exclamationmark.triangle.fill" : "clock")
                        .foregroundStyle(text.isProblem ? AnyShapeStyle(theme.cinnabar) : AnyShapeStyle(.secondary))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        // Grows instead of truncating: what went wrong and what was kept are never cut.
                        Text(text.title).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                        Text(text.detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                if case .downloading(let state, _) = banner {
                    ProgressView(value: state.fraction)
                }
                // Side by side while they fit; stacked for long translations and large text, never cut.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { bannerActions(banner) }
                    VStack(alignment: .leading, spacing: 8) { bannerActions(banner) }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: metrics.sheetCardCornerRadius + 2))
        }
    }

    /// The way out is filled, the rest are bordered. Nothing that sends content off the device is the filled one.
    @ViewBuilder
    private func bannerActions(_ banner: Banner) -> some View {
        switch banner {
        case .permissionDenied:
            primary(L("去系统设置")) { actions.openSystemSettings(.privacy) }
            secondary(L("用文字")) { model.permissionDenied = nil }
        case .remoteNotSet:
            primary(L("去设置")) { model.settingsRoute = .models }
            secondary(L("改用这台设备")) { model.setPlace(.local) }
        case .offlineMode:
            primary(L("改用这台设备")) { model.setPlace(.local) }
            secondary(L("关闭离线模式")) { model.prefs.offlineMode = false }
        case .noGPU:
            secondary(L("改用远程服务")) { model.setPlace(.remote) }
        case .notResponding(let remote):
            primary(L("重试")) { Task { await model.reconnect() } }
            if remote {
                secondary(L("改用这台设备")) { model.setPlace(.local) }
            } else if !model.remoteURL.isEmpty {
                secondary(L("改用远程服务")) { model.setPlace(.remote) }
            } else {
                secondary(L("检查设置")) { model.settingsRoute = .models }
            }
        case .downloading(let state, _):
            DownloadControls(state: state).buttonStyle(.bordered)
        case .modelMissing(let option):
            primary(L("下载")) { model.startDownload(option.id) }
            secondary(L("换模型")) { model.settingsRoute = .models }
        case .swapFailed(let option, let restored):
            if restored != nil {
                primary(L("重试")) { model.setModel(option.id) }
                secondary(L("知道了")) { model.dismissSwapFailure() }
            } else {
                primary(L("重试")) { model.retryLoad() }
            }
        case .crashedLoading:
            primary(L("再试一次")) { model.retryLoad() }
            secondary(L("换模型")) { model.settingsRoute = .models }
        case .switching:
            secondary(L("取消")) { model.cancelLoad() }
        case .preparing:
            EmptyView()
        }
    }

    private func primary(_ title: LocalizedStringResource, action: @escaping @MainActor () -> Void) -> some View {
        Button(title, action: action).minicpmProminentButton()
    }

    private func secondary(_ title: LocalizedStringResource, action: @escaping @MainActor () -> Void) -> some View {
        Button(title, action: action).buttonStyle(.bordered)
    }
}
