import MiniCPMCore
import SwiftUI

/// Model rows for both uses. `.switcher` is the quick change from the title or toolbar: tap another model and
/// it asks in place. `.manager` is the settings list, which also downloads and removes. The shell around it
/// (sheet, popover, form) belongs to the platform.
public struct ModelChoiceList: View {
    public enum Style: Sendable { case switcher, manager }

    @Environment(AppModel.self) private var model
    @State private var asking: ModelOption?
    private let style: Style
    private let onOpenMissing: ((ModelOption) -> Void)?

    /// `onOpenMissing` runs when a switcher row for a model that is not downloaded is tapped; the shell decides where that goes.
    public init(style: Style, onOpenMissing: ((ModelOption) -> Void)? = nil) {
        self.style = style
        self.onOpenMissing = onOpenMissing
    }

    private var options: [ModelOption] { style == .switcher ? model.modelChoices : model.catalog }

    public var body: some View {
        ForEach(options) { option in
            row(option)
            if asking == option {
                ModelSwapPrompt(option: option) { asking = nil }
            }
        }
    }

    private func isMissing(_ option: ModelOption) -> Bool { !model.isRemote && !model.installed.contains(option.id) }

    private func detail(_ option: ModelOption) -> String {
        if style == .switcher, isMissing(option) { return String(localized: "未下载，去设置里下载", bundle: .module) }
        let spec = MiniCPMCopy.spec(option, showTechInfo: model.prefs.showTechInfo)
        if model.isRemote { return MiniCPMCopy.capabilities(option) }
        return style == .manager
            ? "\(MiniCPMCopy.capabilities(option)) · \(spec) · \(MiniCPMCopy.size(option.sizeGB))"
            : "\(spec) · \(MiniCPMCopy.capabilities(option))"
    }

    @ViewBuilder
    private func row(_ option: ModelOption) -> some View {
        let missing = isMissing(option)
        switch style {
        case .switcher:
            ModelSwitcherRow(option: option, detail: detail(option), isMissing: missing) {
                if missing {
                    onOpenMissing?(option)
                } else if option.id != model.currentOptionID {
                    // A reply in flight cannot be asked about in place; the toast offers "停止并换".
                    if model.reply != nil { model.setModel(option.id) } else { asking = option }
                }
            }
        case .manager:
            ModelManagerRow(option: option, detail: detail(option), isMissing: missing) {
                if model.reply != nil { model.setModel(option.id) } else { asking = option }
            }
        }
    }
}
