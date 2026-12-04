import CoreText
import Foundation
import MiniCPMCore
import SwiftUI

/// Inspects installed font families so settings and renderers report and pick fonts truthfully.
public enum FontRegistry {
    public static func registerFontsInBundle() {
        // Ready for bundled open-source font files once shipped in MiniCPMUI resources.
    }

    public static func isInstalled(_ font: ReplyFont) -> Bool {
        switch font {
        case .system: true
        case .sarasa: hasFamily(matching: "Sarasa Gothic SC")
        case .notoSerif: hasFamily(matching: "Noto Serif SC")
        }
    }

    public static func replyFont(_ pref: ReplyFont, size: CGFloat, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        switch pref {
        case .system:
            #if os(macOS)
            return .system(size: size)
            #else
            return .system(textStyle)
            #endif
        case .sarasa:
            if hasFamily(matching: "Sarasa Gothic SC") {
                return .custom("Sarasa Gothic SC", size: size, relativeTo: textStyle)
            }
            #if os(macOS)
            return .system(size: size)
            #else
            return .system(textStyle)
            #endif
        case .notoSerif:
            if hasFamily(matching: "Noto Serif SC") {
                return .custom("Noto Serif SC", size: size, relativeTo: textStyle)
            }
            #if os(macOS)
            return .system(size: size)
            #else
            return .system(textStyle)
            #endif
        }
    }

    public static func codeFont(size: CGFloat? = nil) -> Font {
        if hasFamily(matching: "JetBrains Mono") {
            return size.map { .custom("JetBrains Mono", size: $0) } ?? .custom("JetBrains Mono", size: 13, relativeTo: .callout)
        }
        return size.map { .system(size: $0, design: .monospaced) } ?? .callout.monospaced()
    }

    private static func hasFamily(matching name: String) -> Bool {
        guard let families = CTFontManagerCopyAvailableFontFamilyNames() as? [String] else { return false }
        return families.contains { $0.caseInsensitiveCompare(name) == .orderedSame }
    }
}
