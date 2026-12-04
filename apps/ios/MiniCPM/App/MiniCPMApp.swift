import MiniCPMCore
import MiniCPMUI
import SwiftUI

@main
struct MiniCPMApp: App {
    // Real engines replace the stubs inside `AppModel.stubbed`. See apps/ios/README.md.
    @State private var model = AppModel.stubbed(arguments: ProcessInfo.processInfo.arguments)
    #if DEBUG
    private let galleryOptions = GalleryLaunchOptions(arguments: ProcessInfo.processInfo.arguments)
    #endif

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if galleryOptions.isEnabled {
                ComponentGalleryView(
                    initialSection: galleryOptions.section,
                    initialThemeID: galleryOptions.themeID,
                    initialAppearance: galleryOptions.appearance
                )
            } else {
                RootView()
                    .environment(model)
            }
            #else
            RootView()
                .environment(model)
            #endif
        }
    }
}
