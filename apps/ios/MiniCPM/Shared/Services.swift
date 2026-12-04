import MiniCPMCore
import MiniCPMUI
import SwiftUI
import UIKit

/// Dictation is offered only when the system can recognize on this device, so "本机转成文字" stays true.
/// The real one wraps `SFSpeechRecognizer` with `requiresOnDeviceRecognition`.
protocol DictationService: Sendable {
    var isAvailable: Bool { get }
    /// Yields the whole text so far, so a correction can replace earlier words. Cancelling the consumer stops it.
    func transcribe() -> AsyncThrowingStream<String, any Error>
}

struct UnavailableDictation: DictationService {
    var isAvailable: Bool { false }
    func transcribe() -> AsyncThrowingStream<String, any Error> { AsyncThrowingStream { $0.finish() } }
}

extension EnvironmentValues {
    @Entry var dictation: any DictationService = UnavailableDictation()
}

/// Copy goes through UIKit because SwiftUI has no pasteboard writer.
@MainActor
enum Pasteboard {
    static func copy(_ text: String) {
        PlatformActions.live.copyText(text)
    }
}

@MainActor
enum SystemSettings {
    static var url: URL { URL(string: UIApplication.openSettingsURLString)! }
}

/// SwiftUI's `ShareLink` needs the file before the tap; the file exists only after the export runs.
struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
