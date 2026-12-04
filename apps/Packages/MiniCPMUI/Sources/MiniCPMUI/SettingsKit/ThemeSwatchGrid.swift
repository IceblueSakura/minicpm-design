import MiniCPMCore
import SwiftUI

/// The theme picker: one card per theme showing its paper, a user bubble, and the model color in the current
/// appearance. The checkmark uses the card's own model color, never `.tint`.
public struct ThemeSwatchGrid: View {
    @Binding private var selection: String

    public init(selection: Binding<String>) {
        _selection = selection
    }

    public var body: some View {
        // An unknown stored ID shows the default theme as selected without being overwritten.
        let current = ThemeCatalog.resolve(selection).id
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 12)], spacing: 12) {
            ForEach(ThemeCatalog.all) { theme in
                Card(theme: theme, isSelected: theme.id == current) { selection = theme.id }
            }
        }
    }

    private struct Card: View {
        let theme: Theme
        let isSelected: Bool
        let action: () -> Void

        var body: some View {
            let palette = MiniCPMThemePalette(theme: theme)
            Button(action: action) {
                VStack(alignment: .leading, spacing: 8) {
                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 10).fill(palette.surface)
                        VStack(alignment: .leading, spacing: 5) {
                            Capsule().fill(palette.jade).frame(width: 34, height: 5)
                            Capsule().fill(palette.ink2).frame(width: 52, height: 4)
                            HStack {
                                Spacer(minLength: 0)
                                RoundedRectangle(cornerRadius: 6).fill(palette.userBubble).frame(width: 40, height: 14)
                            }
                        }
                        .padding(10)
                    }
                    .frame(height: 62)
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(isSelected ? palette.jade : palette.line, lineWidth: isSelected ? 2 : 1))
                    HStack(spacing: 6) {
                        Text(theme.name).font(.subheadline).foregroundStyle(Color.primary)
                        Spacer(minLength: 0)
                        if isSelected {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(palette.jade)
                        }
                    }
                }
                .padding(4)
                .minicpmHoverHighlight(cornerRadius: 12)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}
