#if DEBUG
import MiniCPMCore
import SwiftUI

public enum GallerySection: String, CaseIterable, Identifiable, Sendable {
    case companion, live, theme, conversation, markdown, banners, resource, models, metrics, onboarding
    public var id: String { rawValue }

    public var title: LocalizedStringResource {
        switch self {
        case .companion: L("桌面伴侣浮条 (HUD)")
        case .live: L("全双工主窗与测量")
        case .theme: L("主题与色板")
        case .conversation: L("对话与气泡")
        case .markdown: L("Markdown 与代码")
        case .banners: L("状态横幅")
        case .resource: L("资源与内存")
        case .models: L("模型切换与管理")
        case .metrics: L("测量与运行详情")
        case .onboarding: L("首次引导")
        }
    }
}

public struct GalleryLaunchOptions: Sendable {
    public var isEnabled = false
    public var section: GallerySection = .theme
    public var themeID: String = ThemeCatalog.defaultID
    public var appearance: AppAppearance = .system

    public init(arguments: [String]) {
        if let index = arguments.firstIndex(of: "-gallery") {
            isEnabled = true
            if arguments.indices.contains(index + 1) {
                let raw = arguments[index + 1]
                if raw == "all" {
                    section = .theme
                } else if !raw.hasPrefix("-"), let parsed = GallerySection(rawValue: raw) {
                    section = parsed
                }
            }
        }
        func value(after flag: String) -> String? {
            guard let idx = arguments.firstIndex(of: flag), arguments.indices.contains(idx + 1) else { return nil }
            return arguments[idx + 1]
        }
        if let t = value(after: "-theme") { themeID = ThemeCatalog.resolve(t).id }
        if let a = value(after: "-appearance").flatMap(AppAppearance.init(rawValue:)) { appearance = a }
    }
}

/// Interactive component workbench allowing zero-click visual review across themes, appearances, and fixtures.
public struct ComponentGalleryView: View {
    @State private var section: GallerySection
    @State private var themeID: String
    @State private var appearance: AppAppearance
    @State private var fixtureKind: PreviewFixtureKind = .rich
    @State private var model: AppModel
    @State private var live: LiveShowcaseModel
    @State private var reader = SpeechReader()
    @State private var pickedOnboardingID: String? = "minicpm-v-4.6:q4"
    @State private var inspectedMessage: AssistantMessage?
    private let onToggleFloatingHUD: (() -> Void)?
    private let onThemeChange: ((String, AppAppearance) -> Void)?
    #if os(iOS)
    @State private var compactColumn = NavigationSplitViewColumn.detail
    #endif

    public init(
        initialSection: GallerySection = .theme,
        initialThemeID: String = ThemeCatalog.defaultID,
        initialAppearance: AppAppearance = .system,
        live: LiveShowcaseModel? = nil,
        onToggleFloatingHUD: (() -> Void)? = nil,
        onThemeChange: ((String, AppAppearance) -> Void)? = nil
    ) {
        _section = State(initialValue: initialSection)
        _themeID = State(initialValue: ThemeCatalog.resolve(initialThemeID).id)
        _appearance = State(initialValue: initialAppearance)
        _model = State(initialValue: PreviewFixtures.makeModel(.rich, themeID: initialThemeID, appearance: initialAppearance))
        _live = State(initialValue: live ?? LiveShowcaseModel())
        self.onToggleFloatingHUD = onToggleFloatingHUD
        self.onThemeChange = onThemeChange
    }

    public var body: some View {
        splitContainer
            .environment(model)
        .environment(reader)
        .environment(\.minicpmActions, .live)
        .minicpmTheme(themeID: themeID, appearance: appearance, accentPreference: .theme)
        .task(id: fixtureKind) {
            let fresh = PreviewFixtures.makeModel(fixtureKind, themeID: themeID, appearance: appearance)
            model = fresh
            await PreviewFixtures.prepareFixture(fresh, kind: fixtureKind)
        }
        .task(id: section) {
            guard section == .live || section == .companion else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(83))
                live.advanceWaveTick()
            }
        }
        .onChange(of: themeID) { _, next in onThemeChange?(next, appearance) }
        .onChange(of: appearance) { _, next in onThemeChange?(themeID, next) }
        .sheet(item: $inspectedMessage) { message in
            RunDetailsView(
                message: message,
                extraDiagnostics: [
                    (L("采样精度"), "Q4_K_M"),
                    (L("上下文用量"), "1,240 / 4,096"),
                ]
            )
            .padding()
            #if os(macOS)
            .frame(width: 360, height: 420)
            #endif
        }
    }

    @ViewBuilder
    private var splitContainer: some View {
        #if os(iOS)
        NavigationSplitView(preferredCompactColumn: $compactColumn) {
            sidebarList
        } detail: {
            detailScroll
        }
        #else
        NavigationSplitView {
            sidebarList
        } detail: {
            detailScroll
        }
        #endif
    }

    private var sidebarList: some View {
        List(selection: Binding<GallerySection?>(get: { section }, set: { next in
            if let next {
                section = next
                #if os(iOS)
                compactColumn = .detail
                #endif
            }
        })) {
            ForEach(GallerySection.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .navigationTitle(Text(L("组件陈列台")))
    }

    private var detailScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                controlsBar
                detailContent
            }
            .padding(20)
            .frame(maxWidth: section == .live || section == .companion ? 1040 : 780, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .minicpmPaperBackground()
    }

    private var controlsBar: some View {
        AdaptiveStack(alignment: .center, spacing: 12) {
            Picker(L("主题"), selection: $themeID) {
                ForEach(ThemeCatalog.all) { t in Text(t.name).tag(t.id) }
            }
            Picker(L("外观"), selection: $appearance) {
                ForEach(AppAppearance.allCases) { Text(MiniCPMCopy.appearanceName($0)).tag($0) }
            }
            Picker(L("示例状态"), selection: $fixtureKind) {
                ForEach(PreviewFixtureKind.allCases) { Text($0.label).tag($0) }
            }
        }
        .padding(12)
        .background(.fill.quaternary, in: .rect(cornerRadius: 12))
    }

    @ViewBuilder
    private var detailContent: some View {
        switch section {
        case .companion:
            companionShowcase
        case .live:
            LiveMainWorkspaceShowcase(live: live, onToggleFloatingHUD: onToggleFloatingHUD)
        case .theme:
            ThemeSwatchGrid(selection: $themeID)
        case .conversation:
            VStack(alignment: .leading, spacing: 16) {
                UserMessageBubble(message: UserMessage(text: "帮我看看这张表和脚本有什么问题？"))
                AssistantMessageView(message: PreviewFixtures.sampleAssistantMessage, isLastAssistant: true) {
                    inspectedMessage = $0
                }
                PlaceMarkRow(mark: PlaceMark(host: "gpu.example.com"))
                MemoryLineRow(line: MemoryLine(text: "汇报结论优先放前面"))
                StarterCardsRow(cardWidth: 160) { _ in }
            }
        case .markdown:
            MarkdownView(text: PreviewFixtures.sampleReplyMarkdown, scale: 1.0) { _ in }
        case .banners:
            VStack(alignment: .leading, spacing: 16) {
                StatusBannerView()
                SearchAskCard(card: SearchAsk(query: "MiniCPM-V 4.6 发布说明"))
                ActionAskCard(card: ActionCard(kind: .notify, when: "每天 08:30", text: "整理社区消息"))
            }
        case .resource:
            VStack(alignment: .leading, spacing: 16) {
                ResourcePill {}
                    .background(.fill.quaternary, in: .rect(cornerRadius: 12))
                if let option = model.currentOption, let estimate = model.currentMemoryEstimate {
                    MemoryFitBanner(estimate: estimate)
                    if let device = estimate.deviceMemoryGB, device > 0 {
                        MemoryBreakdownBar(option: option, estimate: estimate, deviceMemoryGB: device)
                    }
                }
            }
        case .models:
            Form {
                Section(L("快速切换")) {
                    ModelChoiceList(style: .switcher)
                }
                Section(L("模型管理")) {
                    ModelChoiceList(style: .manager)
                }
                Section(L("载入状态")) {
                    ModelLoadStatusRow()
                }
            }
            .formStyle(.grouped)
            .frame(minHeight: 420)
        case .metrics:
            VStack(alignment: .leading, spacing: 16) {
                MeasurementLine(message: PreviewFixtures.sampleAssistantMessage) {
                    inspectedMessage = PreviewFixtures.sampleAssistantMessage
                }
                RunDetailsView(
                    message: PreviewFixtures.sampleAssistantMessage,
                    extraDiagnostics: [
                        (L("采样精度"), "Q4_K_M"),
                        (L("上下文用量"), "1,240 / 4,096"),
                    ]
                )
                .frame(minHeight: 380)
            }
        case .onboarding:
            VStack(alignment: .leading, spacing: 24) {
                OnboardingWelcomeContent()
                Form {
                    OnboardingModelSection(pickedID: $pickedOnboardingID)
                }
                .formStyle(.grouped)
                .frame(minHeight: 260)
            }
        }
    }

    private var companionShowcase: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Text("非抢焦 Liquid Glass 桌面伴侣浮条：无拟人、无性能数字、严守 L1 朱砂采集边界。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                if let onToggleFloatingHUD {
                    let palette = MiniCPMThemePalette(theme: ThemeCatalog.resolve(themeID))
                    Button(action: onToggleFloatingHUD) {
                        Label("在真实桌面弹出 / 隐藏浮条 (⇧⌘L)", systemImage: "macwindow.on.rectangle")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(palette.onJade)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(palette.jade, in: .capsule)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 10) {
                ForEach([LiveTurnState.responding, .userSpeaking, .forceListen, .overlap, .paused, .preparing], id: \.self) { state in
                    Button(state.statusWord) { live.applyScenario(state) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
                Toggle("展开小面板", isOn: $live.isCompanionExpanded)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                Toggle("静音麦 (灭 L1)", isOn: Binding(get: { !live.micOn }, set: { live.micOn = !$0 }))
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            // Simulated realistic macOS desktop backdrop (code editor / wallpaper contrast check)
            ZStack {
                LinearGradient(
                    colors: appearance == .dark
                        ? [Color(red: 0.09, green: 0.12, blue: 0.15), Color(red: 0.14, green: 0.18, blue: 0.21), Color(red: 0.10, green: 0.11, blue: 0.14)]
                        : [Color(red: 0.85, green: 0.90, blue: 0.92), Color(red: 0.92, green: 0.91, blue: 0.88), Color(red: 0.82, green: 0.86, blue: 0.90)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("func handleDuplexEvent(_ event: ControlEvent) {")
                    Text("    guard session.epoch == event.epoch else { return }")
                    Text("    audioHost.enqueue(event.pcm24k, commitPoint: .accepted)")
                    Text("    captureLight.assertL1(hardwareMic: audioHost.isRecording)")
                    Text("}")
                }
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.primary.opacity(0.14))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(24)

                VStack(spacing: 22) {
                    VStack(spacing: 6) {
                        Text("交互态（可切换收起胶囊 / 展开小面板）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        CompanionHUDContentView(live: live, onOpenMainWindow: {})
                    }

                    Divider().padding(.horizontal, 40)

                    HStack(alignment: .top, spacing: 20) {
                        VStack(spacing: 6) {
                            Text("收起胶囊态（采集中 · L1 朱砂）")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            CompanionHUDContentView(live: Self.capsuleSample(paused: false), onOpenMainWindow: {})
                        }
                        VStack(spacing: 6) {
                            Text("收起胶囊态（已暂停 · L1 灭灯 / 琥珀）")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            CompanionHUDContentView(live: Self.capsuleSample(paused: true), onOpenMainWindow: {})
                        }
                    }
                }
                .padding(28)
            }
            .frame(minHeight: 460)
            .clipShape(.rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.quaternary, lineWidth: 1))
        }
    }

    private static func capsuleSample(paused: Bool) -> LiveShowcaseModel {
        let sample = LiveShowcaseModel()
        sample.isCompanionExpanded = false
        if paused {
            sample.applyScenario(.paused)
        } else {
            sample.applyScenario(.responding)
        }
        return sample
    }
}

#Preview("组件陈列台") {
    ComponentGalleryView()
}
#endif
