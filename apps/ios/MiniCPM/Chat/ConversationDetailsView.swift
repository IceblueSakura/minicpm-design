import MiniCPMCore
import MiniCPMUI
import SwiftUI

struct ConversationDetailsView: View {
    var body: some View {
        NavigationStack {
            ConversationDetailsContent()
                .navigationTitle("对话详情")
                .navigationBarTitleDisplayMode(.inline)
        }
        // On a phone the inspector is a sheet above the root, so it needs its own cover, like the other sheets.
        .privacyCovered(inSheet: true)
    }
}
