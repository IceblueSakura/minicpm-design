import Foundation
import Observation

/// Turn phase of a live full-duplex session (docs/09-live-session.md).
public enum LiveTurnState: String, CaseIterable, Identifiable, Sendable {
    case preparing
    case listening
    case userSpeaking
    case responding
    case forceListen
    case overlap
    case paused
    case restarting

    public var id: String { rawValue }

    public var statusWord: String {
        switch self {
        case .preparing: "正在准备"
        case .listening: "聆听中"
        case .userSpeaking: "正在听你说"
        case .responding: "正在回应"
        case .forceListen: "先听你说"
        case .overlap: "听到你了，先停下"
        case .paused: "已暂停"
        case .restarting: "正在重启"
        }
    }

    public var allowsCapture: Bool {
        switch self {
        case .listening, .userSpeaking, .responding, .forceListen, .overlap: true
        case .preparing, .paused, .restarting: false
        }
    }
}

public enum LiveVisionChannel: String, CaseIterable, Identifiable, Sendable {
    case off
    case previewOnly
    case screen1fps
    case camera1fps

    public var id: String { rawValue }

    public var isSendingFrames: Bool {
        switch self {
        case .screen1fps, .camera1fps: true
        case .off, .previewOnly: false
        }
    }

    public var badgeText: String {
        switch self {
        case .off: "模型看不到画面"
        case .previewOnly: "仅本地预览 · 未送入画面"
        case .screen1fps: "本机处理 · 看屏幕 1 帧/秒"
        case .camera1fps: "本机处理 · 摄像头 1 帧/秒"
        }
    }
}

public struct LiveWaveSample: Sendable, Equatable {
    public let you: Double
    public let model: Double
    public let overlap: Bool
    public let frameTick: Bool

    public init(you: Double, model: Double, overlap: Bool = false, frameTick: Bool = false) {
        self.you = you
        self.model = model
        self.overlap = overlap
        self.frameTick = frameTick
    }
}

public struct LiveTranscriptEntry: Identifiable, Sendable, Equatable {
    public enum Kind: Sendable, Equatable {
        case model(text: String, interrupted: Bool)
        case gap(reason: String, duration: String)
        case userNote(label: String, text: String, hasSnapshot: Bool)
    }

    public let id: UUID
    public let timestamp: String
    public let kind: Kind

    public init(id: UUID = UUID(), timestamp: String, kind: Kind) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
    }
}

public struct DuplexStageTiming: Identifiable, Sendable, Equatable {
    public let id: String
    public let label: String
    public let technicalKey: String
    public let ms: Double

    public init(id: String, label: String, technicalKey: String, ms: Double) {
        self.id = id
        self.label = label
        self.technicalKey = technicalKey
        self.ms = ms
    }
}

public struct DuplexMetricsSample: Sendable, Equatable {
    public let firstAudioSeconds: Double
    public let rtf: Double
    public let totalMemoryGB: Double
    public let appFootprintMB: Int
    public let helperFootprintGB: Double
    public let kvUsed: Int
    public let kvCapacity: Int
    public let droppedTurns: Int
    public let pendingUnits: Int
    public let thermalState: String
    public let stages: [DuplexStageTiming]

    public static let realisticM5 = DuplexMetricsSample(
        firstAudioSeconds: 1.8,
        rtf: 0.91,
        totalMemoryGB: 3.82,
        appFootprintMB: 184,
        helperFootprintGB: 3.64,
        kvUsed: 2640,
        kvCapacity: 4096,
        droppedTurns: 2,
        pendingUnits: 0,
        thermalState: "正常",
        stages: [
            DuplexStageTiming(id: "apm", label: "音频编码", technicalKey: "APM", ms: 42),
            DuplexStageTiming(id: "prefill", label: "上下文预填充", technicalKey: "LLM prefill", ms: 96),
            DuplexStageTiming(id: "decode", label: "文本决策", technicalKey: "LLM decode", ms: 168),
            DuplexStageTiming(id: "tts", label: "语音合成", technicalKey: "TTS", ms: 134),
            DuplexStageTiming(id: "t2w", label: "声码器", technicalKey: "Token2Wav", ms: 264),
        ]
    )
}

/// Interactive visual showcase state shared by the Gallery live mockups and the real macOS NSPanel HUD.
@MainActor
@Observable
public final class LiveShowcaseModel {
    public var isSessionActive = true
    public var isTemporary = false
    public var isCompanionExpanded = true
    public var turnState: LiveTurnState = .responding
    public var micOn = true
    public var visionChannel: LiveVisionChannel = .screen1fps
    public var forceListen = false
    public var pauseReason: String?
    public var isHeadphoneUnplugPause = false
    public var elapsedSeconds = 102
    public var quickInputText = ""
    public var showsSubtitleInHUD = true
    public var showsTechInfo = true
    public var selectedPreset = 1 // 0: 省电, 1: 均衡, 2: 细致
    public var listenProbScale = 1.0
    public var startupListenUnits = 3.0
    public var contextLengthK = 4.0

    // Ended-session dual-track replay state
    public var isReplaying = false
    public var replayProgress = 0.36
    public let replayDurationSeconds = 198

    public var metrics = DuplexMetricsSample.realisticM5
    public var transcript: [LiveTranscriptEntry]
    public var samples: [LiveWaveSample]
    public let replaySamples: [LiveWaveSample]

    private var tickCount = 0

    /// Invariant L1: cinnabar capture indicators are strictly driven by real active capture state.
    public var isActivelyCapturing: Bool {
        isSessionActive && turnState.allowsCapture && (micOn || visionChannel.isSendingFrames)
    }

    public var effectiveStatusWord: String {
        if !isSessionActive { return "通话已结束" }
        if turnState == .listening && !micOn && !visionChannel.isSendingFrames {
            return "麦克风已关"
        }
        return turnState.statusWord
    }

    public var latestSubtitle: String {
        for entry in transcript.reversed() {
            if case .model(let text, _) = entry.kind { return text }
        }
        return "随时可以开口，或让我看当前屏幕。"
    }

    public var formattedElapsed: String {
        let minutes = elapsedSeconds / 60
        let seconds = elapsedSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    public var capturePrivacyLabel: String {
        if !isSessionActive { return "已结束 · 没有在听" }
        if !isActivelyCapturing {
            return turnState == .preparing ? "正在准备 · 还没有在听" : "已暂停 · 没有在听"
        }
        switch (micOn, visionChannel) {
        case (true, .screen1fps): return "本机处理 · 听声音 · 看屏幕"
        case (true, .camera1fps): return "本机处理 · 听声音 · 看镜头"
        case (true, _): return "本机处理 · 正在听"
        case (false, .screen1fps): return "本机处理 · 仅看屏幕"
        case (false, .camera1fps): return "本机处理 · 仅看镜头"
        case (false, _): return "麦克风已关 · 没有在听"
        }
    }

    public init() {
        transcript = [
            LiveTranscriptEntry(
                timestamp: "00:14",
                kind: .model(
                    text: "我看到你打开的终端报错了，是 SwiftPM 包没有显式导入 Observation 导致的，我可以直接帮你指出具体文件。",
                    interrupted: false
                )
            ),
            LiveTranscriptEntry(
                timestamp: "00:46",
                kind: .gap(reason: "耳机断开", duration: "暂停了 28 秒")
            ),
            LiveTranscriptEntry(
                timestamp: "01:18",
                kind: .userNote(label: "框选截屏提问", text: "顺便看一下右边这张对比度表格有没有漏项", hasSnapshot: true)
            ),
            LiveTranscriptEntry(
                timestamp: "01:36",
                kind: .model(
                    text: "表格里浅色和深色都齐了，不过高对比度这一列还少了一组朱砂提示底色的校对……",
                    interrupted: true
                )
            ),
            LiveTranscriptEntry(
                timestamp: "01:42",
                kind: .model(
                    text: "好，我先听你说完，你可以直接告诉我准备保留哪几套主题。",
                    interrupted: false
                )
            ),
        ]

        samples = Self.seededWave(count: 160, mode: .responding)
        replaySamples = Self.seededWave(count: 160, mode: .overlap)
    }

    public func advanceWaveTick() {
        guard isSessionActive, turnState != .paused, turnState != .preparing, turnState != .restarting else { return }
        tickCount += 1
        let phase = Double(tickCount) * 0.42
        let youLevel: Double
        let modelLevel: Double
        switch turnState {
        case .listening:
            youLevel = micOn ? (0.10 + 0.08 * abs(sin(phase * 0.7))) : 0.02
            modelLevel = 0.04
        case .userSpeaking:
            youLevel = micOn ? (0.35 + 0.55 * abs(sin(phase) * cos(phase * 0.47))) : 0.02
            modelLevel = 0.05
        case .responding:
            youLevel = micOn ? (0.08 + 0.10 * abs(sin(phase * 0.5))) : 0.02
            modelLevel = 0.32 + 0.58 * abs(sin(phase * 1.15) * cos(phase * 0.37))
        case .forceListen:
            youLevel = micOn ? (0.38 + 0.50 * abs(sin(phase * 0.9))) : 0.02
            modelLevel = 0.03
        case .overlap:
            youLevel = micOn ? (0.50 + 0.45 * abs(sin(phase * 1.1))) : 0.02
            modelLevel = 0.45 + 0.42 * abs(cos(phase * 0.95))
        case .preparing, .paused, .restarting:
            youLevel = 0.02
            modelLevel = 0.02
        }
        let isOverlap = youLevel > 0.46 && modelLevel > 0.42
        let tick = visionChannel.isSendingFrames && (tickCount % 12 == 0)
        samples.append(LiveWaveSample(you: youLevel, model: modelLevel, overlap: isOverlap, frameTick: tick))
        if samples.count > 160 { samples.removeFirst(samples.count - 160) }
        if tickCount % 12 == 0 { elapsedSeconds += 1 }
    }

    public func interruptResponse() {
        guard isSessionActive else { return }
        if turnState == .responding || turnState == .overlap {
            turnState = .listening
            transcript.append(
                LiveTranscriptEntry(
                    timestamp: formattedElapsed,
                    kind: .model(text: "好的，已停下这次回应。", interrupted: true)
                )
            )
        }
    }

    public func toggleForceListen() {
        guard isSessionActive else { return }
        forceListen.toggle()
        if forceListen {
            turnState = .forceListen
        } else if turnState == .forceListen {
            turnState = .listening
        }
    }

    public func toggleMic() {
        micOn.toggle()
        if !micOn && (turnState == .userSpeaking || turnState == .overlap) {
            turnState = .listening
        }
    }

    public func toggleScreenSharing() {
        visionChannel = (visionChannel == .screen1fps) ? .off : .screen1fps
    }

    public func toggleCamera() {
        visionChannel = (visionChannel == .camera1fps) ? .off : .camera1fps
    }

    public func simulateHeadphoneDisconnectPause() {
        guard isSessionActive else { return }
        forceListen = false
        turnState = .paused
        isHeadphoneUnplugPause = true
        pauseReason = "耳机断开了，已暂停。回答不会突然外放，确认后再继续。"
    }

    public func resumeFromPause() {
        guard isSessionActive, turnState == .paused else { return }
        let reason = isHeadphoneUnplugPause ? "耳机断开" : "已暂停"
        isHeadphoneUnplugPause = false
        pauseReason = nil
        turnState = .listening
        transcript.append(
            LiveTranscriptEntry(timestamp: formattedElapsed, kind: .gap(reason: reason, duration: "暂停了 12 秒"))
        )
    }

    public func endSession() {
        isSessionActive = false
        forceListen = false
        pauseReason = nil
        isHeadphoneUnplugPause = false
        turnState = .listening
    }

    public func startNewSession() {
        isSessionActive = true
        micOn = true
        forceListen = false
        pauseReason = nil
        isHeadphoneUnplugPause = false
        turnState = .responding
        samples = Self.seededWave(count: 160, mode: .responding)
    }

    public func submitQuickText() {
        let trimmed = quickInputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        quickInputText = ""
        transcript.append(
            LiveTranscriptEntry(
                timestamp: formattedElapsed,
                kind: .userNote(label: "伴侣快捷补充", text: trimmed, hasSnapshot: false)
            )
        )
    }

    public func attachQuickScreenshot() {
        transcript.append(
            LiveTranscriptEntry(
                timestamp: formattedElapsed,
                kind: .userNote(label: "框选截屏提问", text: "已附送当前窗口选区（1280 × 720）", hasSnapshot: true)
            )
        )
    }

    public func applyScenario(_ preset: LiveTurnState) {
        isSessionActive = true
        pauseReason = nil
        isHeadphoneUnplugPause = false
        forceListen = (preset == .forceListen)
        turnState = preset
        if preset == .paused {
            isHeadphoneUnplugPause = true
            pauseReason = "耳机断开了，已暂停。回答不会突然外放，确认后再继续。"
        }
        samples = Self.seededWave(count: 160, mode: preset)
    }

    private static func seededWave(count: Int, mode: LiveTurnState) -> [LiveWaveSample] {
        (0..<count).map { i in
            let t = Double(i) * 0.36
            let you: Double
            let model: Double
            switch mode {
            case .preparing, .restarting:
                you = 0.04; model = 0.04
            case .listening:
                you = 0.12 + 0.08 * abs(sin(t)); model = 0.05
            case .userSpeaking, .forceListen:
                you = 0.25 + 0.65 * abs(sin(t) * cos(t * 0.45)); model = 0.05
            case .responding:
                you = i < count / 3 ? (0.28 + 0.50 * abs(sin(t))) : 0.09
                model = i >= count / 3 ? (0.30 + 0.62 * abs(sin(t * 1.1) * cos(t * 0.35))) : 0.06
            case .overlap:
                you = 0.28 + 0.62 * abs(sin(t * 0.9))
                model = (i > count / 2 - 4 && i < count / 2 + 10) ? (0.48 + 0.44 * abs(cos(t))) : (0.16 + 0.38 * abs(sin(t * 0.6)))
            case .paused:
                you = 0.22 + 0.44 * abs(sin(t)); model = 0.24 + 0.46 * abs(cos(t * 0.8))
            }
            let overlap = (mode == .overlap) && you > 0.45 && model > 0.42
            let frameTick = (i % 12 == 6) && (mode == .responding || mode == .overlap || mode == .userSpeaking)
            return LiveWaveSample(you: you, model: model, overlap: overlap, frameTick: frameTick)
        }
    }
}
