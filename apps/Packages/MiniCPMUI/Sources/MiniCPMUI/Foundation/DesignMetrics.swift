import CoreGraphics
import SwiftUI

/// Platform-tuned layout and interaction metrics consumed by shared `MiniCPMUI` components.
public struct MiniCPMMetrics: Sendable {
    public var readingMaxWidth: CGFloat
    public var bubbleCornerRadius: CGFloat
    public var cardCornerRadius: CGFloat
    public var sheetCardCornerRadius: CGFloat
    public var iconHitSize: CGFloat
    public var composerHorizontalPadding: CGFloat
    public var compactToolBarOnlyLast: Bool
    public var supportsHover: Bool

    public init(
        readingMaxWidth: CGFloat = 760,
        bubbleCornerRadius: CGFloat = 18,
        cardCornerRadius: CGFloat = 10,
        sheetCardCornerRadius: CGFloat = 14,
        iconHitSize: CGFloat,
        composerHorizontalPadding: CGFloat,
        compactToolBarOnlyLast: Bool = false,
        supportsHover: Bool
    ) {
        self.readingMaxWidth = readingMaxWidth
        self.bubbleCornerRadius = bubbleCornerRadius
        self.cardCornerRadius = cardCornerRadius
        self.sheetCardCornerRadius = sheetCardCornerRadius
        self.iconHitSize = iconHitSize
        self.composerHorizontalPadding = composerHorizontalPadding
        self.compactToolBarOnlyLast = compactToolBarOnlyLast
        self.supportsHover = supportsHover
    }

    public static var platformDefault: MiniCPMMetrics {
        #if os(macOS)
        MiniCPMMetrics(
            iconHitSize: 30,
            composerHorizontalPadding: 16,
            compactToolBarOnlyLast: false,
            supportsHover: true
        )
        #else
        MiniCPMMetrics(
            iconHitSize: 44,
            composerHorizontalPadding: 12,
            compactToolBarOnlyLast: false,
            supportsHover: false
        )
        #endif
    }

    public func with(compactToolBarOnlyLast: Bool) -> MiniCPMMetrics {
        var copy = self
        copy.compactToolBarOnlyLast = compactToolBarOnlyLast
        return copy
    }
}

extension EnvironmentValues {
    @Entry public var minicpmMetrics = MiniCPMMetrics.platformDefault
}
