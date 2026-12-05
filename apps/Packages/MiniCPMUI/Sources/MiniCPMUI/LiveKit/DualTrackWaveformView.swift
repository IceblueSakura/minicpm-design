import CoreGraphics
import SwiftUI

/// Dual-track live/replay waveform following docs/05-design-system.md & tokens/base.json:
/// upper track = you (`youWave`), lower track = model (`jadeWave`), shared L->R timeline,
/// 3pt bar width, 5pt step, square ends, full-column `overlap` wash on simultaneous speech,
/// top-edge ticks on captured vision frames, and 45% opacity when paused.
public struct DualTrackWaveformView: View {
    public enum Style: Sendable {
        case compact
        case regular
        case replay(progress: Double)
    }

    @Environment(\.minicpmTheme) private var theme
    private let samples: [LiveWaveSample]
    private let style: Style
    private let isPaused: Bool

    public init(samples: [LiveWaveSample], style: Style = .regular, isPaused: Bool = false) {
        self.samples = samples
        self.style = style
        self.isPaused = isPaused
    }

    private var defaultHeight: CGFloat {
        switch style {
        case .compact: 28
        case .regular: 54
        case .replay: 36
        }
    }

    public var body: some View {
        let youColor = theme.youWave
        let modelColor = theme.jadeWave
        let overlapColor = theme.overlap
        let axisColor = theme.line
        let tickColor = theme.cinnabar

        Canvas { context, size in
            let midY = size.height / 2
            let gap: CGFloat = style.isCompact ? 1.5 : 2.5
            let maxAmp = max(3, midY - gap - (style.isCompact ? 2 : 5))
            let barWidth: CGFloat = style.isCompact ? 2.5 : 3
            let step: CGFloat = style.isCompact ? 4.5 : 5
            let count = max(1, Int(floor(size.width / step)))
            let visible = Array(samples.suffix(count))
            let xOffset = max(0, size.width - CGFloat(visible.count) * step)

            // Center timeline axis
            var axis = Path()
            axis.move(to: CGPoint(x: 0, y: midY))
            axis.addLine(to: CGPoint(x: size.width, y: midY))
            context.stroke(axis, with: .color(axisColor), lineWidth: 0.75)

            let playedIndex: Int? = if case .replay(let progress) = style {
                Int((Double(visible.count) * min(1, max(0, progress))).rounded(.down))
            } else {
                nil
            }

            for (index, sample) in visible.enumerated() {
                let x = xOffset + CGFloat(index) * step + step / 2
                let isPlayed = playedIndex.map { index <= $0 } ?? true
                let columnOpacity: Double = isPlayed ? 1.0 : 0.34

                if sample.overlap {
                    let rect = CGRect(x: x - step / 2, y: 1, width: step, height: size.height - 2)
                    context.fill(Path(rect), with: .color(overlapColor.opacity(columnOpacity)))
                }

                if sample.frameTick && !style.isCompact {
                    var tick = Path()
                    tick.move(to: CGPoint(x: x, y: 1))
                    tick.addLine(to: CGPoint(x: x, y: 4.5))
                    context.stroke(tick, with: .color(tickColor.opacity(0.75 * columnOpacity)), lineWidth: 1.5)
                }

                let upperHeight = max(2, CGFloat(min(1, max(0, sample.you))) * maxAmp)
                var upper = Path()
                upper.move(to: CGPoint(x: x, y: midY - gap))
                upper.addLine(to: CGPoint(x: x, y: midY - gap - upperHeight))
                context.stroke(
                    upper,
                    with: .color(youColor.opacity(columnOpacity)),
                    style: StrokeStyle(lineWidth: barWidth, lineCap: .butt)
                )

                let lowerHeight = max(2, CGFloat(min(1, max(0, sample.model))) * maxAmp)
                var lower = Path()
                lower.move(to: CGPoint(x: x, y: midY + gap))
                lower.addLine(to: CGPoint(x: x, y: midY + gap + lowerHeight))
                context.stroke(
                    lower,
                    with: .color(modelColor.opacity(columnOpacity)),
                    style: StrokeStyle(lineWidth: barWidth, lineCap: .butt)
                )
            }

            if case .replay(let progress) = style {
                let cursorX = min(size.width - 1, max(1, size.width * min(1, max(0, progress))))
                var playhead = Path()
                playhead.move(to: CGPoint(x: cursorX, y: 0))
                playhead.addLine(to: CGPoint(x: cursorX, y: size.height))
                context.stroke(playhead, with: .color(modelColor), lineWidth: 1.5)
            }
        }
        .frame(height: defaultHeight)
        .opacity(isPaused ? 0.45 : 1.0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(isPaused ? L("双轨波形（已暂停）") : L("双轨实时波形")))
    }
}

private extension DualTrackWaveformView.Style {
    var isCompact: Bool {
        if case .compact = self { return true }
        return false
    }
}

/// Turn status indicator light + strict L1 cinnabar capture dot.
public struct LiveTurnBadge: View {
    @Environment(\.minicpmTheme) private var theme
    private let turnState: LiveTurnState
    private let statusWord: String
    private let isCapturing: Bool
    private let elapsedText: String?

    public init(turnState: LiveTurnState, statusWord: String, isCapturing: Bool, elapsedText: String? = nil) {
        self.turnState = turnState
        self.statusWord = statusWord
        self.isCapturing = isCapturing
        self.elapsedText = elapsedText
    }

    private var turnLightColor: Color {
        switch turnState {
        case .preparing, .paused, .restarting: theme.amber
        case .userSpeaking, .overlap: theme.ink
        case .listening, .responding, .forceListen: theme.jade
        }
    }

    private var showsOuterRing: Bool {
        turnState == .responding || turnState == .overlap
    }

    public var body: some View {
        HStack(spacing: 6) {
            // L1 invariant: cinnabar dot renders ONLY when hardware/screen capture is genuinely active.
            if isCapturing {
                Circle()
                    .fill(theme.cinnabar)
                    .frame(width: 7, height: 7)
                    .accessibilityLabel(Text(L("正在采集")))
            }

            ZStack {
                if showsOuterRing {
                    Circle()
                        .stroke(turnLightColor.opacity(0.35), lineWidth: 2)
                        .frame(width: 12, height: 12)
                }
                Circle()
                    .fill(turnLightColor)
                    .frame(width: 7, height: 7)
            }
            .frame(width: 12, height: 12)

            Text(statusWord)
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            if let elapsedText {
                Text(elapsedText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}
