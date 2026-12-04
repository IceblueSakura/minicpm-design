import MiniCPMCore
import SwiftUI

struct ModelManagerRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var removing = false

    let option: ModelOption
    let detail: String
    let isMissing: Bool
    let onRequestSwap: () -> Void

    var body: some View {
        AdaptiveStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(option.name)
                Text(detail).font(.caption).foregroundStyle(.secondary)
                if let state = model.download, state.optionID == option.id {
                    ProgressView(value: state.fraction)
                    Text(MiniCPMCopy.downloadText(state)).font(.caption).foregroundStyle(.secondary)
                    HStack { DownloadControls(state: state) }.buttonStyle(.bordered).font(.caption)
                }
            }
            if !typeSize.isAccessibilitySize { Spacer() }
            control
        }
    }

    @ViewBuilder
    private var control: some View {
        if model.download?.optionID == option.id {
            EmptyView()
        } else if isMissing {
            Button(L("下载")) { model.startDownload(option.id) }
                .buttonStyle(.bordered)
                .disabled(model.download != nil)
        } else if option.id == model.currentOptionID {
            Text(model.loadingOptionID == option.id ? L("载入中") : L("使用中"))
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            AdaptiveStack(alignment: .center, spacing: 8) {
                Button(L("换用"), action: onRequestSwap)
                    .buttonStyle(.bordered)
                    .disabled(model.loadingOptionID != nil)
                if !model.isRemote {
                    Button(L("移除")) { removing = true }
                        .buttonStyle(.bordered)
                        .confirmationDialog(L("移除这个模型？"), isPresented: $removing, titleVisibility: .visible) {
                            Button(L("移除"), role: .destructive) { model.removeModel(option.id) }
                        } message: {
                            Text(L("释放 \(MiniCPMCopy.size(option.sizeGB))，再用要重新下载。"))
                        }
                }
            }
        }
    }
}
