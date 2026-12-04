import AppKit
import MiniCPMCore
import SwiftUI

/// Desktop multiline text editor wrapping AppKit `NSTextView` with CJK IME guard,
/// configurable Return / ⌘Return submission, and direct ⌘V file/image paste.
struct MacComposerTextView: NSViewRepresentable {
    @Binding var text: String
    @Binding var isFocused: Bool
    let sendKey: SendKey
    let textScale: Double
    let textColor: Color
    let onSubmit: @MainActor () -> Void
    let onPasteURLs: @MainActor ([URL]) -> Void
    let onPasteImageData: @MainActor (Data) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true

        // Use TextKit 1 explicitly so `layoutManager.usedRect(for:)` is synchronous and deterministic in `sizeThatFits`.
        let textView = ComposerNSTextView(usingTextLayoutManager: false)
        textView.delegate = context.coordinator
        textView.drawsBackground = false
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.minSize = .zero
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.autoresizingMask = [.width]
        textView.textContainerInset = NSSize(width: 0, height: 1)
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(width: 300, height: CGFloat.greatestFiniteMagnitude)

        scrollView.documentView = textView
        applyAppearance(to: textView)
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let textView = scrollView.documentView as? ComposerNSTextView else { return }

        textView.sendKey = sendKey
        textView.onSubmitAction = { [weak coordinator = context.coordinator] in
            coordinator?.parent.onSubmit()
        }
        textView.onPasteURLsAction = { [weak coordinator = context.coordinator] urls in
            coordinator?.parent.onPasteURLs(urls)
        }
        textView.onPasteImageDataAction = { [weak coordinator = context.coordinator] data in
            coordinator?.parent.onPasteImageData(data)
        }

        applyAppearance(to: textView)

        if !textView.hasMarkedText() && textView.string != text {
            context.coordinator.isUpdatingFromSwiftUI = true
            textView.string = text
            context.coordinator.isUpdatingFromSwiftUI = false
        }

        if isFocused && !context.coordinator.lastFocusRequest {
            DispatchQueue.main.async {
                if let window = textView.window, window.firstResponder !== textView {
                    window.makeFirstResponder(textView)
                }
            }
        }
        context.coordinator.lastFocusRequest = isFocused
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView scrollView: NSScrollView, context: Context) -> CGSize? {
        guard let textView = scrollView.documentView as? ComposerNSTextView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer
        else { return nil }

        let targetWidth = proposal.width ?? scrollView.bounds.width
        guard targetWidth > 0 else { return nil }

        if abs(textContainer.containerSize.width - targetWidth) > 0.5 {
            textContainer.containerSize = NSSize(width: targetWidth, height: .greatestFiniteMagnitude)
        }
        layoutManager.ensureLayout(for: textContainer)

        let font = editorFont
        let lineHeight = ceil(layoutManager.defaultLineHeight(for: font))
        let used = layoutManager.usedRect(for: textContainer).height + textView.textContainerInset.height * 2
        let minHeight = max(lineHeight, 18)
        let maxHeight = lineHeight * 8 + textView.textContainerInset.height * 2
        let clamped = min(max(ceil(used), minHeight), maxHeight)
        return CGSize(width: targetWidth, height: clamped)
    }

    private var editorFont: NSFont {
        NSFont.systemFont(ofSize: 14 * textScale)
    }

    private func applyAppearance(to textView: ComposerNSTextView) {
        let font = editorFont
        if textView.font != font { textView.font = font }
        let color = NSColor(textColor)
        if textView.textColor != color {
            textView.textColor = color
            textView.insertionPointColor = color
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MacComposerTextView
        var isUpdatingFromSwiftUI = false
        var lastFocusRequest = false

        init(_ parent: MacComposerTextView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard !isUpdatingFromSwiftUI, let textView = notification.object as? NSTextView else { return }
            let next = textView.string
            if parent.text != next {
                parent.text = next
            }
        }

        func textDidBeginEditing(_ notification: Notification) {
            if !parent.isFocused { parent.isFocused = true }
        }

        func textDidEndEditing(_ notification: Notification) {
            if parent.isFocused { parent.isFocused = false }
        }
    }
}

private final class ComposerNSTextView: NSTextView {
    var sendKey: SendKey = .return
    var onSubmitAction: (@MainActor () -> Void)?
    var onPasteURLsAction: (@MainActor ([URL]) -> Void)?
    var onPasteImageDataAction: (@MainActor (Data) -> Void)?

    override func keyDown(with event: NSEvent) {
        // Never intercept keys while CJK/dead-key IME composition is active.
        if hasMarkedText() {
            super.keyDown(with: event)
            return
        }

        if event.keyCode == 36 || event.keyCode == 76 {
            let flags = event.modifierFlags.intersection([.shift, .command, .option, .control])
            if flags.contains(.shift) || flags.contains(.option) {
                super.keyDown(with: event)
                return
            }
            switch sendKey {
            case .return:
                if flags.isEmpty || flags == .command {
                    onSubmitAction?()
                    return
                }
            case .commandReturn:
                if flags == .command {
                    onSubmitAction?()
                    return
                }
                if flags.isEmpty {
                    insertNewline(nil)
                    return
                }
            }
        }

        super.keyDown(with: event)
    }

    override func paste(_ sender: Any?) {
        let pasteboard = NSPasteboard.general
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           !urls.isEmpty
        {
            onPasteURLsAction?(urls)
            return
        }

        // Only treat clipboard images as attachments when there isn't plain text taking priority.
        if pasteboard.string(forType: .string) == nil {
            if let png = pasteboard.data(forType: .png) {
                onPasteImageDataAction?(png)
                return
            }
            if let image = NSImage(pasteboard: pasteboard),
               let tiff = image.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:])
            {
                onPasteImageDataAction?(png)
                return
            }
        }

        super.paste(sender)
    }
}
