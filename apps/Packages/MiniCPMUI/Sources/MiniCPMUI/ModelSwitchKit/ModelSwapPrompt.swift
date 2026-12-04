import MiniCPMCore
import SwiftUI

/// A mistap on a model costs a wait, so switching asks in place. The words are the whole confirmation.
public struct ModelSwapPrompt: View {
    @Environment(AppModel.self) private var model
    private let option: ModelOption
    private let onClose: () -> Void

    public init(option: ModelOption, onClose: @escaping () -> Void) {
        self.option = option
        self.onClose = onClose
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(MiniCPMCopy.swapMessage(option, isRemote: model.isRemote)).font(.footnote)
            HStack {
                Button(L("换用")) {
                    model.setModel(option.id)
                    onClose()
                }
                .minicpmProminentButton()
                Button(L("先不换")) { onClose() }.buttonStyle(.bordered)
            }
        }
    }
}
