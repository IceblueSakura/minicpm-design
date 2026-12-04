#if DEBUG
import MiniCPMCore
import SwiftUI

public enum GallerySection: String, CaseIterable, Identifiable, Sendable {
    case theme, conversation, markdown, banners, resource, models, metrics, onboarding
    public var id: String { rawValue }

    public var title: LocalizedStringResource {
        switch self {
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
    @State private var reader = SpeechReader()
    @State private var pickedOnboardingID: String? = "minicpm-v-4.6:q4"
    @State private var inspectedMessage: AssistantMessage?
    #if os(iOS)
    @State private var compactColumn = NavigationSplitViewColumn.detail
    #endif

    public init(
        initialSection: GallerySection = .theme,
        initialThemeID: String = ThemeCatalog.defaultID,
        initialAppearance: AppAppearance = .system
    ) {
        _section = State(initialValue: initialSection)
        _themeID = State(initialValue: ThemeCatalog.resolve(initialThemeID).id)
        _appearance = State(initialValue: initialAppearance)
        _model = State(initialValue: PreviewFixtures.makeModel(.rich, themeID: initialThemeID, appearance: initialAppearance))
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
            .frame(maxWidth: 780, alignment: .leading)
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
}

#Preview("组件陈列台") {
    ComponentGalleryView()
}
#endif
