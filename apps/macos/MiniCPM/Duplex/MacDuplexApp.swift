#if OMNI_DUPLEX
import MiniCPMCore
import MiniCPMUI
import SwiftUI

@main
struct MiniCPMApp: App {
    @State private var duplex = MacDuplexModel()
    private let theme = Prefs()

    var body: some Scene {
        Window("MiniCPM", id: "main") {
            MacDuplexPreparationView(duplex: duplex)
                .minicpmTheme(themeID: theme.themeID, appearance: theme.appearance, accentPreference: theme.accentPreference)
                .frame(minWidth: 460, minHeight: 360)
        }
        .defaultSize(width: 800, height: 560)
        #if DEBUG
        .commands {
            CommandMenu("开发") {
                Button("验证常驻会话") { duplex.verifyResidentSessions() }
                    .disabled(!duplex.isReady)
            }
        }
        #endif
    }
}

private struct MacDuplexPreparationView: View {
    let duplex: MacDuplexModel

    var body: some View {
        ContentUnavailableView {
            VStack(spacing: 16) {
                BrandMark().frame(width: 48, height: 48)
                Text(verbatim: "MiniCPM-o 4.5").font(.title2.bold())
            }
        } description: {
            switch duplex.phase {
            case .empty, .selecting: Text("选择本机模型目录。只读取模型文件，不会复制或修改。")
            case .starting, .loading: Text("正在准备本机模型…")
            case .ready: Text("模型已载入。此构建只验证本机模型，未启用麦克风。")
            case .checking: Text("正在验证连续两次创建会话，不采集声音。")
            case .unloading: Text("正在释放模型内存…")
            case .failed(let message), .stopping(let message): Text(message)
            }
            if let elapsed = duplex.secondReadyMS {
                Text("常驻验证：两次会话均已结束；第二次就绪 \(elapsed.formatted(.number.precision(.fractionLength(1)))) ms。")
            }
        } actions: {
            if duplex.canChoose {
                Button("选择模型目录…") { Task { await duplex.chooseDirectory() } }
                    .buttonStyle(.borderedProminent)
            } else if duplex.isReady {
                Button("释放模型内存") { duplex.releaseModel() }
            } else {
                ProgressView().controlSize(.small)
            }
        }
        .minicpmPaperBackground()
    }
}
#endif
