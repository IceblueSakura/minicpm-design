import MiniCPMCore
import SwiftUI

/// Native Liquid Glass Desktop Companion HUD content view (docs/05-design-system.md#桌面伴侣浮条hud视觉规则).
/// Stays strictly on the functional layer (untinted glass, zero performance numbers, non-anthropomorphic, strict L1 cinnabar border).
public struct CompanionHUDContentView: View {
    @Environment(\.minicpmTheme) private var theme
    @Bindable private var live: LiveShowcaseModel
    private let onOpenMainWindow: () -> Void
    private let onCloseHUD: (() -> Void)?

    public init(
        live: LiveShowcaseModel,
        onOpenMainWindow: @escaping () -> Void,
        onCloseHUD: (() -> Void)? = nil
    ) {
        self.live = live
        self.onOpenMainWindow = onOpenMainWindow
        self.onCloseHUD = onCloseHUD
    }

    public var body: some View {
        Group {
            if live.isCompanionExpanded {
                expandedPanel
            } else {
                collapsedCapsule
            }
        }
        .animation(.snappy(duration: 0.22), value: live.isCompanionExpanded)
        .animation(.easeInOut(duration: 0.16), value: live.isActivelyCapturing)
    }

    private var collapsedCapsule: some View {
        HStack(spacing: 10) {
            LiveTurnBadge(
                turnState: live.turnState,
                statusWord: live.effectiveStatusWord,
                isCapturing: live.isActivelyCapturing,
                elapsedText: live.isSessionActive ? live.formattedElapsed : nil
            )

            DualTrackWaveformView(
                samples: live.samples,
                style: .compact,
                isPaused: !live.isSessionActive || live.turnState == .paused
            )
            .frame(width: 84)

            HStack(spacing: 5) {
                channelIcon(systemName: live.micOn ? "mic.fill" : "mic.slash", active: live.isActivelyCapturing && live.micOn)
                if live.visionChannel == .screen1fps {
                    channelIcon(systemName: "rectangle.inset.filled.and.person.filled", active: live.isActivelyCapturing)
                } else if live.visionChannel == .camera1fps {
                    channelIcon(systemName: "video.fill", active: live.isActivelyCapturing)
                }
            }

            Button {
                live.isCompanionExpanded = true
            } label: {
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .help("展开伴侣控制")

            Button(action: onOpenMainWindow) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.caption.weight(.semibold))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .help("展开主对话窗")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: .capsule)
        .overlay {
            Capsule()
                .strokeBorder(
                    live.isActivelyCapturing
                        ? theme.cinnabar.opacity(0.75)
                        : (live.isSessionActive && live.turnState == .paused ? theme.amber.opacity(0.8) : Color.primary.opacity(0.12)),
                    lineWidth: live.isActivelyCapturing || (live.isSessionActive && live.turnState == .paused) ? 1.25 : 0.75
                )
                .allowsHitTesting(false)
        }
        .fixedSize(horizontal: true, vertical: true)
    }

    private var expandedPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header row: L1 truth + channels + collapse/expand main window
            HStack(spacing: 8) {
                LiveTurnBadge(
                    turnState: live.turnState,
                    statusWord: live.effectiveStatusWord,
                    isCapturing: live.isActivelyCapturing,
                    elapsedText: live.isSessionActive ? live.formattedElapsed : nil
                )
                Spacer(minLength: 8)
                Button(action: onOpenMainWindow) {
                    Label("主窗", systemImage: "macwindow")
                        .font(.caption.weight(.medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    live.isCompanionExpanded = false
                } label: {
                    Image(systemName: "chevron.up")
                        .font(.caption.weight(.semibold))
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .help("收起为胶囊")

                if let onCloseHUD {
                    Button(action: onCloseHUD) {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.semibold))
                            .frame(width: 22, height: 22)
                    }
                    .buttonStyle(.plain)
                    .help("隐藏桌面伴侣")
                }
            }

            // Capture boundary + privacy truth pill (no performance numbers in HUD)
            HStack(spacing: 6) {
                Image(systemName: live.isActivelyCapturing ? "checkmark.shield.fill" : "shield")
                    .font(.caption2)
                    .foregroundStyle(live.isActivelyCapturing ? theme.jade : Color.secondary)
                Text(live.capturePrivacyLabel)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if live.visionChannel != .off {
                    Text(live.visionChannel == .screen1fps ? "看屏 1fps" : live.visionChannel == .camera1fps ? "镜头 1fps" : "仅预览")
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            (live.visionChannel.isSendingFrames && live.isActivelyCapturing ? theme.cinnabarSoft : Color.primary.opacity(0.08)),
                            in: .capsule
                        )
                        .foregroundStyle(live.visionChannel.isSendingFrames && live.isActivelyCapturing ? theme.cinnabar : Color.secondary)
                }
            }

            // Dual-track live waveform
            DualTrackWaveformView(
                samples: live.samples,
                style: .regular,
                isPaused: !live.isSessionActive || live.turnState == .paused
            )

            // Pause / L3 banner inside HUD
            if let reason = live.pauseReason, live.turnState == .paused {
                HStack(spacing: 8) {
                    Image(systemName: "pause.circle.fill")
                        .foregroundStyle(theme.amber)
                    Text(reason)
                        .font(.caption)
                        .foregroundStyle(theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Button(live.isHeadphoneUnplugPause ? "外放继续" : "继续") {
                        live.resumeFromPause()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.onJade)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(theme.jade, in: .capsule)
                    .buttonStyle(.plain)
                }
                .padding(8)
                .background(theme.amberSoft, in: .rect(cornerRadius: 10))
            }

            // Optional collapsible latest subtitle line
            if live.showsSubtitleInHUD {
                HStack(alignment: .top, spacing: 6) {
                    Text("MiniCPM")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(theme.jade)
                        .padding(.top, 1)
                    Text(live.latestSubtitle)
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(.primary.opacity(0.05), in: .rect(cornerRadius: 10))
            }

            // Four independent live controls + vision toggles (End always last)
            HStack(spacing: 6) {
                if live.isSessionActive {
                    hudControlButton(
                        title: "停下",
                        systemName: "hand.raised.fill",
                        highlighted: false,
                        disabled: live.turnState != .responding && live.turnState != .overlap
                    ) { live.interruptResponse() }

                    hudControlButton(
                        title: "先听我说",
                        systemName: "ear.fill",
                        highlighted: live.forceListen
                    ) { live.toggleForceListen() }

                    hudControlButton(
                        title: live.micOn ? "静音" : "已静音",
                        systemName: live.micOn ? "mic.fill" : "mic.slash.fill",
                        highlighted: false,
                        muted: !live.micOn
                    ) { live.toggleMic() }

                    hudIconButton(
                        systemName: "rectangle.inset.filled.and.person.filled",
                        help: "看屏幕开关",
                        active: live.visionChannel == .screen1fps
                    ) { live.toggleScreenSharing() }

                    hudIconButton(
                        systemName: "video.fill",
                        help: "摄像头开关",
                        active: live.visionChannel == .camera1fps
                    ) { live.toggleCamera() }

                    Spacer(minLength: 4)

                    Button {
                        live.endSession()
                    } label: {
                        Label("结束", systemImage: "xmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.onCinnabar)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(theme.cinnabar, in: .capsule)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        live.startNewSession()
                    } label: {
                        Label("开始实时会话", systemImage: "waveform")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(theme.onJade)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .background(theme.jade, in: .capsule)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Lightweight quick entry: region screenshot + single-line text supplement (Q1 settled)
            HStack(spacing: 6) {
                Button {
                    live.attachQuickScreenshot()
                } label: {
                    Image(systemName: "viewfinder.rectangular")
                        .font(.callout)
                        .frame(width: 28, height: 28)
                        .background(.primary.opacity(0.06), in: .circle)
                }
                .buttonStyle(.plain)
                .help("框选截屏一拍即问")

                TextField("补充一句，或让它看屏幕…", text: $live.quickInputText)
                    .textFieldStyle(.plain)
                    .font(.callout)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.primary.opacity(0.06), in: .capsule)
                    .onSubmit { live.submitQuickText() }

                Button {
                    live.submitQuickText()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title3)
                        .foregroundStyle(live.quickInputText.trimmingCharacters(in: .whitespaces).isEmpty ? theme.ink3 : theme.jade)
                }
                .buttonStyle(.plain)
                .disabled(live.quickInputText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(14)
        .frame(width: 392)
        .background(.ultraThinMaterial, in: .rect(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(
                    live.isActivelyCapturing
                        ? theme.cinnabar.opacity(0.65)
                        : (live.isSessionActive && live.turnState == .paused ? theme.amber.opacity(0.75) : Color.primary.opacity(0.12)),
                    lineWidth: live.isActivelyCapturing || (live.isSessionActive && live.turnState == .paused) ? 1.25 : 0.75
                )
                .allowsHitTesting(false)
        }
    }

    private func channelIcon(systemName: String, active: Bool) -> some View {
        Image(systemName: systemName)
            .font(.caption2)
            .foregroundStyle(active ? theme.cinnabar : theme.ink3)
    }

    private func hudControlButton(
        title: String,
        systemName: String,
        highlighted: Bool,
        muted: Bool = false,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemName)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(
                    highlighted ? theme.jadeSoft : .primary.opacity(muted ? 0.04 : 0.08),
                    in: .capsule
                )
                .foregroundStyle(highlighted ? theme.jade : (muted ? theme.ink3 : theme.ink))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.45 : 1)
    }

    private func hudIconButton(systemName: String, help: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.caption.weight(.medium))
                .frame(width: 28, height: 26)
                .background(active ? theme.jadeSoft : .primary.opacity(0.08), in: .capsule)
                .foregroundStyle(active ? theme.jade : theme.ink2)
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

/// Interactive Main Conversation Window full-duplex + unified bottom bar + 4-layer duplex metrics showcase.
public struct LiveMainWorkspaceShowcase: View {
    @Environment(\.minicpmTheme) private var theme
    @Bindable private var live: LiveShowcaseModel
    @State private var showsInspectorMetrics = true
    @State private var showsParamSheet = false
    private let onToggleFloatingHUD: (() -> Void)?

    public init(live: LiveShowcaseModel, onToggleFloatingHUD: (() -> Void)? = nil) {
        self.live = live
        self.onToggleFloatingHUD = onToggleFloatingHUD
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            scenarioToolbar

            // Split preview: Main Paper Conversation Area + Optional Right Inspector (⌘I)
            HStack(alignment: .top, spacing: 16) {
                mainPaperConversation
                    .frame(maxWidth: .infinity)

                if showsInspectorMetrics {
                    DuplexMetricsInspectorCard(live: live)
                        .frame(width: 292)
                }
            }
        }
    }

    private var scenarioToolbar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text("实时状态演练")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.ink2)

                ForEach([LiveTurnState.responding, .userSpeaking, .forceListen, .overlap, .paused, .preparing], id: \.self) { state in
                    Button(state.statusWord) {
                        live.applyScenario(state)
                    }
                    .buttonStyle(.bordered)
                    .tint(live.isSessionActive && live.turnState == state ? theme.jade : nil)
                    .controlSize(.small)
                }

                Button(live.isSessionActive ? "结束看双轨回放" : "恢复通话") {
                    if live.isSessionActive { live.endSession() } else { live.startNewSession() }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.onJade)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(theme.jade, in: .capsule)
                .buttonStyle(.plain)

                Spacer()

                Toggle("检查器 (⌘I)", isOn: $showsInspectorMetrics)
                    .toggleStyle(.switch)
                    .controlSize(.small)

                if let onToggleFloatingHUD {
                    Button("弹真实桌面伴侣", systemImage: "macwindow.on.rectangle", action: onToggleFloatingHUD)
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }

            HStack(spacing: 14) {
                Toggle("显示技术信息", isOn: $live.showsTechInfo).controlSize(.small)
                Toggle("临时对话 (I5 零落盘)", isOn: $live.isTemporary).controlSize(.small)
                Toggle("伴侣展开态", isOn: $live.isCompanionExpanded).controlSize(.small)
                Button("模拟拔耳机暂停 (L3)") { live.simulateHeadphoneDisconnectPause() }
                    .buttonStyle(.link)
                    .controlSize(.small)
            }
            .font(.caption)
        }
        .padding(12)
        .background(.fill.quaternary, in: .rect(cornerRadius: 12))
    }

    private var mainPaperConversation: some View {
        VStack(spacing: 0) {
            // Top bar inside simulated Main Window
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(live.isTemporary ? "临时对话" : "MiniCPM-o 4.5")
                            .font(.headline)
                            .foregroundStyle(theme.ink)
                        if live.isSessionActive {
                            Text(live.capturePrivacyLabel)
                                .font(.caption)
                                .foregroundStyle(theme.ink3)
                        }
                    }
                }
                Spacer()
                if live.visionChannel != .off && live.isSessionActive {
                    Label(live.visionChannel.badgeText, systemImage: live.visionChannel == .screen1fps ? "rectangle.inset.filled.and.person.filled" : "video")
                        .font(.caption)
                        .foregroundStyle(live.visionChannel.isSendingFrames && live.isActivelyCapturing ? theme.cinnabar : theme.ink2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            (live.visionChannel.isSendingFrames && live.isActivelyCapturing ? theme.cinnabarSoft : theme.raised),
                            in: .capsule
                        )
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(.regularMaterial)

            Divider()

            // Paper surface: live transcript + L5 pause gaps + ended dual-track call replay card
            VStack(alignment: .leading, spacing: 14) {
                if !live.isSessionActive {
                    dualTrackReplayCard
                }

                ForEach(live.transcript) { entry in
                    transcriptRow(entry)
                }

                // Layer 1 quiet measurement line (only in main window, hides when tech info is off)
                if live.showsTechInfo {
                    Button {
                        showsInspectorMetrics = true
                    } label: {
                        Text("首音 \(live.metrics.firstAudioSeconds.formatted(.number.precision(.fractionLength(1)))) s · 实时 \(live.metrics.rtf.formatted(.number.precision(.fractionLength(2))))x · 内存 \(live.metrics.totalMemoryGB.formatted(.number.precision(.fractionLength(1)))) GB")
                            .font(.caption.monospaced())
                            .foregroundStyle(theme.ink3)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.usesThemePaper ? theme.surface : Color.clear)

            // Unified bottom bar (smooth switch between Live Control Bar and Desktop Composer)
            unifiedBottomBar
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(theme.usesThemePaper ? theme.surface : Color.clear)
        }
        .clipShape(.rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(theme.line, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func transcriptRow(_ entry: LiveTranscriptEntry) -> some View {
        switch entry.kind {
        case .model(let text, let interrupted):
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("MiniCPM")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.jade)
                    Text(entry.timestamp)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(theme.ink3)
                    if interrupted {
                        Text("被你打断")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(theme.amberSoft, in: .capsule)
                            .foregroundStyle(theme.amber)
                    }
                }
                Text(text)
                    .font(.body)
                    .foregroundStyle(theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }

        case .gap(let reason, let duration):
            HStack(spacing: 8) {
                Rectangle().fill(theme.line).frame(height: 1)
                Text("\(reason) · \(duration)")
                    .font(.caption)
                    .foregroundStyle(theme.ink3)
                    .fixedSize()
                Rectangle().fill(theme.line).frame(height: 1)
            }
            .padding(.vertical, 2)

        case .userNote(let label, let text, let hasSnapshot):
            HStack {
                Spacer(minLength: 48)
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 5) {
                        if hasSnapshot {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.caption2)
                                .foregroundStyle(theme.jade)
                        }
                        Text(label)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(theme.ink3)
                    }
                    Text(text)
                        .font(.callout)
                        .foregroundStyle(theme.ink)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(theme.userBubble, in: .rect(cornerRadius: 14))
            }
        }
    }

    private var dualTrackReplayCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(live.isTemporary ? "临时通话未留存录音（I5 零落盘）" : "双轨通话记录 · 03:18", systemImage: live.isTemporary ? "eye.slash" : "waveform")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.ink)
                Spacer()
                if !live.isTemporary {
                    Text("上轨 你 · 下轨 MiniCPM")
                        .font(.caption2)
                        .foregroundStyle(theme.ink3)
                }
            }

            if !live.isTemporary {
                HStack(spacing: 10) {
                    Button {
                        live.isReplaying.toggle()
                    } label: {
                        Image(systemName: live.isReplaying ? "pause.fill" : "play.fill")
                            .font(.callout)
                            .foregroundStyle(theme.onJade)
                            .frame(width: 30, height: 30)
                            .background(theme.jade, in: .circle)
                    }
                    .buttonStyle(.plain)

                    DualTrackWaveformView(
                        samples: live.replaySamples,
                        style: .replay(progress: live.replayProgress)
                    )
                    .contentShape(.rect)
                    .gesture(
                        DragGesture(minimumDistance: 0).onChanged { value in
                            live.replayProgress = min(1, max(0, value.location.x / 320))
                        }
                    )

                    Text("01:11 / 03:18")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(theme.ink2)
                }
            }
        }
        .padding(14)
        .background(theme.raised, in: .rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(theme.line, lineWidth: 1)
        )
    }

    @ViewBuilder
    private var unifiedBottomBar: some View {
        if live.isSessionActive {
            VStack(spacing: 8) {
                if let reason = live.pauseReason, live.turnState == .paused {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(theme.amber)
                        Text(reason).font(.caption).foregroundStyle(theme.ink2)
                        Spacer()
                        Button(live.isHeadphoneUnplugPause ? "外放继续" : "继续") {
                            live.resumeFromPause()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(theme.jade)
                        .controlSize(.small)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(theme.amberSoft, in: .rect(cornerRadius: 12))
                }

                VStack(spacing: 8) {
                    HStack(spacing: 10) {
                        LiveTurnBadge(
                            turnState: live.turnState,
                            statusWord: live.effectiveStatusWord,
                            isCapturing: live.isActivelyCapturing,
                            elapsedText: live.formattedElapsed
                        )
                        DualTrackWaveformView(
                            samples: live.samples,
                            style: .regular,
                            isPaused: live.turnState == .paused
                        )
                    }
                    HStack(spacing: 8) {
                        Button("停下回应", systemImage: "hand.raised") { live.interruptResponse() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(live.turnState != .responding && live.turnState != .overlap)

                        Button("先听我说", systemImage: "ear") { live.toggleForceListen() }
                            .buttonStyle(.bordered)
                            .tint(live.forceListen ? theme.jade : nil)
                            .controlSize(.small)

                        Button(live.micOn ? "静音麦" : "麦克风已关", systemImage: live.micOn ? "mic" : "mic.slash") {
                            live.toggleMic()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button(live.visionChannel == .screen1fps ? "停止看屏" : "看屏幕", systemImage: "rectangle.inset.filled.and.person.filled") {
                            live.toggleScreenSharing()
                        }
                        .buttonStyle(.bordered)
                        .tint(live.visionChannel == .screen1fps ? theme.jade : nil)
                        .controlSize(.small)

                        Spacer()

                        Button("结束会话") { live.endSession() }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(theme.onCinnabar)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 5)
                            .background(theme.cinnabar, in: .capsule)
                            .buttonStyle(.plain)
                    }
                }
                .padding(12)
                .glassEffect(.regular, in: .rect(cornerRadius: 18))
                .overlay {
                    if live.isActivelyCapturing {
                        RoundedRectangle(cornerRadius: 18)
                            .strokeBorder(theme.cinnabar.opacity(0.6), lineWidth: 1.5)
                            .allowsHitTesting(false)
                    }
                }
            }
        } else {
            // Restored unified composer bar (text/doc + one-click start live call)
            HStack(spacing: 8) {
                Button {} label: {
                    Image(systemName: "plus").frame(width: 24, height: 24)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)

                TextField("继续打字提问，或拖入图片和文档…", text: $live.quickInputText)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .overlay {
                        if live.isTemporary {
                            Capsule().strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        }
                    }
                    .onSubmit { live.submitQuickText() }

                Button {
                    live.startNewSession()
                } label: {
                    Label("实时", systemImage: "waveform")
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(theme.onJade)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(theme.jade, in: .capsule)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Layer 2–4 duplex measurement & parameter disclosure card inside the macOS Inspector (⌘I).
public struct DuplexMetricsInspectorCard: View {
    @Environment(\.minicpmTheme) private var theme
    @Bindable private var live: LiveShowcaseModel

    public init(live: LiveShowcaseModel) {
        self.live = live
    }

    private var maxStageMs: Double {
        max(1, live.metrics.stages.map(\.ms).max() ?? 1)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("运行详情与参数")
                    .font(.headline)
                    .foregroundStyle(theme.ink)
                Spacer()
                Text("本机处理")
                    .font(.caption)
                    .foregroundStyle(theme.jade)
            }

            if live.showsTechInfo {
                // Layer 2: 5-stage timings + KV watermark + App/Helper split footprint
                VStack(alignment: .leading, spacing: 8) {
                    Text("各阶段耗时（最近单元）")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.ink2)

                    ForEach(live.metrics.stages) { stage in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(stage.label)
                                    .font(.caption)
                                    .foregroundStyle(theme.ink)
                                Text(stage.technicalKey)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(theme.ink3)
                                Spacer()
                                Text("\(Int(stage.ms)) ms")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(theme.ink2)
                            }
                            GeometryReader { proxy in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(theme.line)
                                    Capsule()
                                        .fill(theme.jade)
                                        .frame(width: max(6, proxy.size.width * (stage.ms / maxStageMs)))
                                }
                            }
                            .frame(height: 5)
                        }
                    }
                }

                Divider()

                // Context sliding window & split App/Helper memory
                VStack(alignment: .leading, spacing: 6) {
                    kvBar
                    HStack {
                        Text("主应用 / 推理进程")
                            .font(.caption)
                            .foregroundStyle(theme.ink2)
                        Spacer()
                        Text("\(live.metrics.appFootprintMB) MB / \(live.metrics.helperFootprintGB.formatted(.number.precision(.fractionLength(2)))) GB")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(theme.ink)
                    }
                    HStack {
                        Text("热保护与积压")
                            .font(.caption)
                            .foregroundStyle(theme.ink2)
                        Spacer()
                        Text("\(live.metrics.thermalState) · 积压 \(live.metrics.pendingUnits)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(theme.ink)
                    }
                }
            } else {
                Text("已关闭“显示技术信息”，仅保留基础运行方式控制。")
                    .font(.caption)
                    .foregroundStyle(theme.ink3)
            }

            Divider()

            // Layer 3: 3 Presets
            VStack(alignment: .leading, spacing: 6) {
                Text("运行方式")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.ink2)
                Picker("运行方式", selection: $live.selectedPreset) {
                    Text("省电").tag(0)
                    Text("均衡").tag(1)
                    Text("细致").tag(2)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            // Layer 4: 3 effect-boundary parameter groups
            VStack(alignment: .leading, spacing: 8) {
                paramRow(title: "开口倾向", key: "listen_prob_scale", badge: "实时生效", value: "\(live.listenProbScale.formatted(.number.precision(.fractionLength(1))))x") {
                    Slider(value: $live.listenProbScale, in: 0.5...2.0, step: 0.1)
                }
                paramRow(title: "开局先听", key: "startup_listen", badge: "下次会话", value: "\(Int(live.startupListenUnits)) 秒") {
                    Slider(value: $live.startupListenUnits, in: 1...6, step: 1)
                }
                paramRow(title: "记忆长度", key: "n_ctx", badge: "需重载模型", value: "\(Int(live.contextLengthK))K") {
                    Slider(value: $live.contextLengthK, in: 2...8, step: 2)
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(theme.line, lineWidth: 1)
        )
    }

    private var kvBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("上下文水位")
                    .font(.caption)
                    .foregroundStyle(theme.ink2)
                Spacer()
                Text("\(live.metrics.kvUsed) / \(live.metrics.kvCapacity) · 已滑窗 \(live.metrics.droppedTurns) 轮")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(theme.ink)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.line)
                    Capsule()
                        .fill(theme.jadeWave)
                        .frame(width: proxy.size.width * (Double(live.metrics.kvUsed) / Double(max(1, live.metrics.kvCapacity))))
                }
            }
            .frame(height: 5)
        }
    }

    private func paramRow<Control: View>(
        title: String,
        key: String,
        badge: String,
        value: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(title).font(.caption).foregroundStyle(theme.ink)
                if live.showsTechInfo {
                    Text(key).font(.caption2.monospaced()).foregroundStyle(theme.ink3)
                }
                Spacer()
                Text(badge)
                    .font(.caption2)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(theme.raised, in: .capsule)
                    .foregroundStyle(theme.ink3)
                Text(value).font(.caption.monospacedDigit()).foregroundStyle(theme.ink2)
            }
            control()
                .controlSize(.mini)
        }
    }
}
