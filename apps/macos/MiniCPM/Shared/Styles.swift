import MiniCPMUI
import SwiftUI

extension View {
    /// System prominent buttons draw white labels, which fail contrast on the light model color of dark mode.
    func prominentButton() -> some View { minicpmProminentButton() }

    func prominentGlassButton() -> some View { minicpmProminentGlassButton() }

    /// Text actions inside a line keep their small type but get a target a pointer can hit.
    func inlineTarget() -> some View { minicpmInlineTarget() }
}
