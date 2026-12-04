import MiniCPMCore
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// The colors of one theme, read from the Asset Catalog this package carries. Signal colors are the same in every
/// theme. Model-role views (the brand mark, waves, the privacy shield) read from here and never from `.tint`,
/// so a red system accent cannot be mistaken for recording.
public struct MiniCPMThemePalette: Sendable {
    public let theme: Theme
    public let chrome, surface, raised, sunken: Color
    public let line, line2, control: Color
    public let ink, ink2, ink3, youWave: Color
    public let jade, jadeWave, jadeSoft, onJade: Color
    public let userBubble: Color
    public let cinnabar, cinnabarSoft, onCinnabar, amber, amberSoft, overlap: Color

    /// `plain` keeps the system backgrounds; every other theme lays its paper under the conversation.
    public var usesThemePaper: Bool { theme.surfaces == .theme }

    public init(theme: Theme) {
        func color(_ role: ThemeRole) -> Color { Color(theme.assetName(role), bundle: .module) }
        func signal(_ name: String) -> Color { Color(name, bundle: .module) }
        self.theme = theme
        chrome = color(.chrome); surface = color(.surface); raised = color(.raised); sunken = color(.sunken)
        line = color(.line); line2 = color(.line2); control = color(.control)
        ink = color(.ink); ink2 = color(.ink2); ink3 = color(.ink3); youWave = color(.youWave)
        jade = color(.jade); jadeWave = color(.jadeWave); jadeSoft = color(.jadeSoft); onJade = color(.onJade)
        userBubble = color(.userBubble)
        cinnabar = signal("Cinnabar"); cinnabarSoft = signal("CinnabarSoft"); onCinnabar = signal("OnCinnabar")
        amber = signal("Amber"); amberSoft = signal("AmberSoft"); overlap = signal("Overlap")
    }
}

extension EnvironmentValues {
    @Entry public var minicpmTheme = MiniCPMThemePalette(theme: ThemeCatalog.resolve(nil))
    /// False when the system accent drives controls (macOS with a chosen accent color).
    @Entry public var minicpmUsesThemeTint = true
}

private struct ThemeModifier: ViewModifier {
    let themeID: String
    let appearance: AppAppearance
    let accentPreference: AccentPreference
    #if os(macOS)
    /// On macOS the user may choose an accent color in System Settings. With "Multicolor" there is no
    /// `AppleAccentColor` value, and an app's own accent applies. Seen on macOS 27.3; changing it live needs a device check **[待实测]**.
    @State private var isMulticolor = UserDefaults.standard.object(forKey: "AppleAccentColor") == nil
    #endif

    private var usesThemeTint: Bool {
        #if os(macOS)
        accentPreference == .theme || isMulticolor
        #else
        true
        #endif
    }

    private var scheme: ColorScheme? {
        switch appearance {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    func body(content: Content) -> some View {
        let palette = MiniCPMThemePalette(theme: ThemeCatalog.resolve(themeID))
        content
            .environment(\.minicpmTheme, palette)
            .environment(\.minicpmUsesThemeTint, usesThemeTint)
            .preferredColorScheme(scheme)
            .tint(usesThemeTint ? palette.jade : nil)
            #if os(macOS)
            .onReceive(NotificationCenter.default.publisher(for: NSColor.systemColorsDidChangeNotification)) { _ in
                isMulticolor = UserDefaults.standard.object(forKey: "AppleAccentColor") == nil
            }
            #endif
    }
}

private struct PaperBackground: ViewModifier {
    @Environment(\.minicpmTheme) private var theme

    func body(content: Content) -> some View {
        content.background {
            if theme.usesThemePaper { theme.surface.ignoresSafeArea() }
        }
    }
}

private struct ProminentLabel: ViewModifier {
    let glass: Bool
    @Environment(\.minicpmTheme) private var theme
    @Environment(\.minicpmUsesThemeTint) private var usesThemeTint

    func body(content: Content) -> some View {
        // With a system accent chosen on macOS the label keeps the system's own contrasting color.
        if glass {
            if usesThemeTint {
                content.buttonStyle(.glassProminent).foregroundStyle(theme.onJade)
            } else {
                content.buttonStyle(.glassProminent)
            }
        } else {
            if usesThemeTint {
                content.buttonStyle(.borderedProminent).foregroundStyle(theme.onJade)
            } else {
                content.buttonStyle(.borderedProminent)
            }
        }
    }
}

extension View {
    /// Applies a theme, light or dark, and the accent rule. Put it once at the root of each window.
    public func minicpmTheme(themeID: String, appearance: AppAppearance, accentPreference: AccentPreference) -> some View {
        modifier(ThemeModifier(themeID: themeID, appearance: appearance, accentPreference: accentPreference))
    }

    /// Paper under the conversation only. Navigation, sidebars, sheets and settings stay on system backgrounds.
    public func minicpmPaperBackground() -> some View { modifier(PaperBackground()) }

    /// System prominent buttons draw white labels, which fail contrast on the light model color of dark mode.
    public func minicpmProminentButton() -> some View { modifier(ProminentLabel(glass: false)) }

    public func minicpmProminentGlassButton() -> some View { modifier(ProminentLabel(glass: true)) }

    /// Text actions inside a line keep their small type but get a target a finger can hit.
    public func minicpmInlineTarget() -> some View { padding(.vertical, 8).contentShape(.rect) }
}
