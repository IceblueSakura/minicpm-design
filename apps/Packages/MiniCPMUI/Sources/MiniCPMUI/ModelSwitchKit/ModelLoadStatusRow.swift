import MiniCPMCore
import SwiftUI

/// The model's load story in one row: preparing, switching (with a way back), a switch that failed,
/// or a load that died last time. Nothing shows when the model is simply ready.
public struct ModelLoadStatusRow: View {
    @Environment(AppModel.self) private var model

    public init() {}

    private var loadBanner: Banner? {
        guard !model.isRemote, let banner = model.banner else { return nil }
        switch banner {
        case .swapFailed, .crashedLoading, .preparing, .switching: return banner
        default: return nil
        }
    }

    public var body: some View {
        if let banner = loadBanner {
            let text = MiniCPMCopy.banner(banner)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if text.isProblem {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red).accessibilityHidden(true)
                    } else {
                        ProgressView().controlSize(.small).accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(text.title).font(.subheadline.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                        Text(text.detail).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { actions(banner) }
                    VStack(alignment: .leading, spacing: 8) { actions(banner) }
                }
            }
        }
    }

    @ViewBuilder
    private func actions(_ banner: Banner) -> some View {
        switch banner {
        case .swapFailed(let option, let restored):
            if restored != nil {
                Button(L("重试")) { model.setModel(option.id) }.minicpmProminentButton()
                Button(L("知道了")) { model.dismissSwapFailure() }.buttonStyle(.bordered)
            } else {
                Button(L("重试")) { model.retryLoad() }.minicpmProminentButton()
            }
        case .crashedLoading:
            Button(L("再试一次")) { model.retryLoad() }.minicpmProminentButton()
        case .switching:
            Button(L("取消")) { model.cancelLoad() }.buttonStyle(.bordered)
        default:
            EmptyView()
        }
    }
}
