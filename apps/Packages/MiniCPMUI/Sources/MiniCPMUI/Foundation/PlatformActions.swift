import Foundation
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

public enum SystemSettingsTarget: Sendable {
    case privacy, language, appleAccount, app
}

public enum FeedbackEvent: Sendable {
    case sent, copied, switched, warning
}

/// Platform capabilities injected into shared `MiniCPMUI` views without tying components to AppKit or UIKit shells.
public struct PlatformActions: Sendable {
    public var copyText: @MainActor @Sendable (String) -> Void
    public var openSystemSettings: @MainActor @Sendable (SystemSettingsTarget) -> Void
    public var triggerFeedback: @MainActor @Sendable (FeedbackEvent) -> Void

    public init(
        copyText: @escaping @MainActor @Sendable (String) -> Void,
        openSystemSettings: @escaping @MainActor @Sendable (SystemSettingsTarget) -> Void,
        triggerFeedback: @escaping @MainActor @Sendable (FeedbackEvent) -> Void = { _ in }
    ) {
        self.copyText = copyText
        self.openSystemSettings = openSystemSettings
        self.triggerFeedback = triggerFeedback
    }

    public static var live: PlatformActions {
        PlatformActions(
            copyText: { text in
                #if os(macOS)
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
                #else
                UIPasteboard.general.string = text
                #endif
            },
            openSystemSettings: { target in
                #if os(macOS)
                let urlString: String = switch target {
                case .privacy, .app: "x-apple.systempreferences:com.apple.preference.security"
                case .language: "x-apple.systempreferences:com.apple.Localization-Settings.extension"
                case .appleAccount: "x-apple.systempreferences:com.apple.systempreferences.AppleIDSettings"
                }
                if let url = URL(string: urlString) {
                    NSWorkspace.shared.open(url)
                }
                #else
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                #endif
            }
        )
    }
}

extension EnvironmentValues {
    @Entry public var minicpmActions = PlatformActions.live
}
