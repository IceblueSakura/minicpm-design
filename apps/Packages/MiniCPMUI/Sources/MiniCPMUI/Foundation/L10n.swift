import Foundation

/// Words shared by both apps are looked up in this package's String Catalog, not in the app's.
/// SwiftUI's `Text("…")` reads `Bundle.main`, so views in this package pass `L("…")` instead.
func L(_ key: String.LocalizationValue, comment: StaticString? = nil) -> LocalizedStringResource {
    LocalizedStringResource(key, bundle: .atURL(Bundle.module.bundleURL), comment: comment)
}
