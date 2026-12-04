import AVFoundation
import Observation

/// Reading aloud runs on the system voice, so it works without any model.
@MainActor
@Observable
public final class SpeechReader {
    private let synthesizer = AVSpeechSynthesizer()

    public init() {}

    public func read(_ text: String) {
        stop()
        synthesizer.speak(AVSpeechUtterance(string: text))
    }

    public func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
