#if DEBUG
import Foundation
import MiniCPMCore

/// Preconfigured in-memory fixture states for SwiftUI `#Preview` blocks and `-gallery` visual inspection.
public enum PreviewFixtureKind: String, CaseIterable, Identifiable, Sendable {
    case rich, downloading, oom, tightMemory, thermalHot, tempChat, remote
    public var id: String { rawValue }

    public var label: LocalizedStringResource {
        switch self {
        case .rich: L("完整对话")
        case .downloading: L("下载中")
        case .oom: L("内存不足回退")
        case .tightMemory: L("内存吃紧")
        case .thermalHot: L("设备过热")
        case .tempChat: L("临时对话")
        case .remote: L("远程服务")
        }
    }
}

public enum PreviewFixtures {
    public static let sampleReplyMarkdown = """
    ## 关键指标

    **空腹血糖**略高于参考范围，其余大多正常。这份解读只帮助理解，不能替代医生。

    | 项目 | 结果 | 参考范围 |
    |---|---|---|
    | 空腹血糖 | **6.4** | 3.9–6.1 |
    | 总胆固醇 | 5.3 | < 5.2 |
    | 尿酸 | 342 | 208–428 |

    需要把几次体检的数字放在一起看，可以用下面这段脚本：

    ```python
    import csv

    LIMITS = {"glucose": (3.9, 6.1), "cholesterol": (0, 5.2)}

    def flag(name, value):
        low, high = LIMITS[name]
        return "ok" if low <= value <= high else "check"
    ```
    """

    public static let sampleAssistantMessage: AssistantMessage = {
        var msg = AssistantMessage(modelName: "MiniCPM-V 4.6")
        msg.text = sampleReplyMarkdown
        msg.stats = ReplyStats(
            tokensPerSecond: 46.2,
            seconds: 2.1,
            firstTokenSeconds: 0.34,
            imageEncodeSeconds: 0.28,
            peakMemoryGB: 4.8,
            outputTokens: 168,
            preset: .balanced
        )
        return msg
    }()

    @MainActor
    public static func makeModel(_ kind: PreviewFixtureKind, themeID: String = ThemeCatalog.defaultID, appearance: AppAppearance = .system) -> AppModel {
        let primary = "minicpm-v-4.6:q4"
        let secondary = "minicpm-v-4.5:q4"
        var snapshot = Snapshot()
        snapshot.onboarded = true
        snapshot.optionID = primary
        snapshot.prefs.themeID = themeID
        snapshot.prefs.appearance = appearance

        var chat = Conversation(scene: .life, isTemporary: kind == .tempChat)
        chat.title = kind == .tempChat ? "临时体检分析" : "体检报告"
        chat.autoTitle = false
        chat.place = kind == .remote ? "gpu.example.com" : "local"
        chat.items = [
            .user(UserMessage(text: "帮我看看这份体检报告的关键指标，并给一段解析脚本")),
            .assistant(sampleAssistantMessage),
        ]

        var earlier = Conversation(scene: .work)
        earlier.title = "会议纪要整理"
        earlier.autoTitle = false
        earlier.updatedAt = Date().addingTimeInterval(-86400 * 2)
        earlier.items = [.user(UserMessage(text: "整理一下周会纪要"))]

        snapshot.conversations = kind == .tempChat ? [chat] : [chat, earlier]
        snapshot.currentID = chat.id
        snapshot.memories = ["汇报结论优先放前面", "代码示例优先使用 Python"]

        var stub = StubOptions.instant
        var installed = [primary, secondary]
        var services: AppServices = .unconnected

        switch kind {
        case .rich:
            break
        case .downloading:
            installed = [secondary]
            snapshot.optionID = primary
            stub.loadDelay = .milliseconds(50)
        case .oom:
            stub.failNextLoad = true
        case .tightMemory:
            snapshot.params.nCtx = 16384
            snapshot.preset = .custom
        case .thermalHot:
            services = .demo(conditions: [.thermal(.hot)])
        case .tempChat:
            snapshot.prefs.temporaryByDefault = true
        case .remote:
            snapshot.place = .remote
            snapshot.remoteURL = "wss://gpu.example.com/omni"
        }

        return AppModel(
            localEngine: StubEngine(options: stub),
            remoteEngine: StubEngine(options: stub),
            modelStore: StubModelStore(installed: installed, tick: .milliseconds(80)),
            persistence: InMemoryPersistence(snapshot: snapshot),
            services: services
        )
    }

    @MainActor
    public static func prepareFixture(_ model: AppModel, kind: PreviewFixtureKind) async {
        await model.start()
        if kind == .downloading {
            model.startDownload("minicpm-v-4.6:q4")
        }
    }
}
#endif
