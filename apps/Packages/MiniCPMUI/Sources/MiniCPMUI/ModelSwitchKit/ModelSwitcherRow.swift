import MiniCPMCore
import SwiftUI

struct ModelSwitcherRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme

    let option: ModelOption
    let detail: String
    let isMissing: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.name).foregroundStyle(Color.primary)
                    Text(detail).font(.caption).foregroundStyle(Color.secondary)
                }
                Spacer()
                if option.id == model.currentOptionID {
                    Image(systemName: "checkmark")
                        .foregroundStyle(theme.jade)
                        .accessibilityLabel(Text(L("使用中")))
                }
            }
            .contentShape(.rect)
            .minicpmHoverHighlight(cornerRadius: 8)
        }
        .buttonStyle(.plain)
    }
}
