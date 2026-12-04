import MiniCPMCore
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Renders a stored attachment in the thread: inline thumbnail for local images, compact chip otherwise.
public struct AttachmentThumbnail: View {
    @Environment(\.minicpmMetrics) private var metrics
    private let attachment: Attachment

    public init(attachment: Attachment) {
        self.attachment = attachment
    }

    public var body: some View {
        // `path()` percent-encodes, and the folder is "Application Support": the encoded path names no file.
        if attachment.kind == .image, let url = attachment.fileURL, let image = loadImage(at: url) {
            image
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 220, maxHeight: 220)
                .clipShape(.rect(cornerRadius: metrics.sheetCardCornerRadius))
                .accessibilityLabel(attachment.name)
        } else {
            Label(attachment.name, systemImage: attachment.kind == .video ? "film" : "doc")
                .font(.footnote)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.fill.tertiary, in: .rect(cornerRadius: metrics.cardCornerRadius))
        }
    }

    private func loadImage(at url: URL) -> Image? {
        #if os(macOS)
        guard let nsImage = NSImage(contentsOfFile: url.path(percentEncoded: false)) else { return nil }
        return Image(nsImage: nsImage)
        #else
        guard let uiImage = UIImage(contentsOfFile: url.path(percentEncoded: false)) else { return nil }
        return Image(uiImage: uiImage)
        #endif
    }
}
