import Foundation
import SwiftUI

struct TableBlock: View {
    let rows: [[String]]
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmMetrics) private var metrics
    let inline: (String) -> AttributedString
    @ScaledMetric(relativeTo: .subheadline) private var cellWidth = 220

    var body: some View {
        ScrollView(.horizontal) {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                ForEach(rows.indices, id: \.self) { row in
                    GridRow {
                        ForEach(rows[row].indices, id: \.self) { column in
                            cell(row, column)
                        }
                    }
                    if row == 0 && rows.count > 1 { theme.line2.frame(height: 1) }
                }
            }
            .padding(12)
        }
        .background(theme.sunken, in: .rect(cornerRadius: metrics.cardCornerRadius))
    }

    /// Wraps past `cellWidth`. Body cells read with their column name, since a screen reader meets them one by one.
    private func cell(_ row: Int, _ column: Int) -> some View {
        let value = inline(rows[row][column])
        let header = String(inline(rows[0][column]).characters)
        let cellText = String(value.characters)
        return Text(value)
            .font(row == 0 ? .subheadline.weight(.semibold) : .subheadline)
            .frame(maxWidth: cellWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(row == 0 || header.isEmpty ? Text(value) : Text(String(localized: "\(header)：\(cellText)", bundle: .module, comment: "Table cell spoken by VoiceOver; placeholders are the column heading and cell content. Do not translate their values.")))
            .accessibilityAddTraits(row == 0 ? .isHeader : [])
    }
}
