#if OMNI_DUPLEX
import AppKit
import Observation
import OmniSessionHost

@MainActor @Observable
final class MacDuplexModel {
    struct Selection {
        let bookmark: ResidentHelperHost.ModelDirectoryBookmark
        let filename: String
    }

    enum Phase {
        case empty, selecting, starting(Selection), loading, ready, checking, unloading
        case stopping(LocalizedStringResource), failed(LocalizedStringResource)
    }

    private(set) var phase: Phase = .empty
    private(set) var secondReadyMS: Double?
    private var verification: Verification?
    @ObservationIgnored private lazy var host = ResidentHelperHost { [weak self] in self?.receive($0) }

    private struct Verification {
        var began = ContinuousClock.now
        var generation: UInt64?
        var firstGeneration: UInt64?
        var elapsed: Duration?
    }

    var canChoose: Bool {
        switch phase {
        case .empty, .failed: true
        default: false
        }
    }

    var isReady: Bool { if case .ready = phase { true } else { false } }

    func chooseDirectory() async {
        guard canChoose else { return }
        let panel = NSOpenPanel()
        panel.title = String(localized: "导入 MiniCPM-o 模型")
        panel.prompt = String(localized: "导入")
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        phase = .selecting
        let response = await withCheckedContinuation { continuation in
            panel.begin { continuation.resume(returning: $0) }
        }
        guard response == .OK, let directory = panel.url else { phase = .empty; return }

        do {
            // Powerbox already started this read grant. End it before any
            // Helper launch or request; only the bookmark crosses the pipe.
            let choice = try Self.select(directory)
            secondReadyMS = nil
            if host.processID != nil { try load(choice) }
            else {
                let executable = Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/omni-duplex-helper")
                guard FileManager.default.isExecutableFile(atPath: executable.path) else {
                    phase = .failed("应用没有包含本机推理组件，请重新构建。")
                    return
                }
                try host.launch(executable: executable, log: .nullDevice, operationTimeout: 60)
                phase = .starting(choice)
            }
        } catch SelectionError.noSingleModel {
            phase = .failed("请选择只含一份 MiniCPM-o 4.5 主模型 GGUF 的目录。")
        } catch {
            phase = .failed("无法导入模型。请确认目录可读取后再试。")
        }
    }

    private enum SelectionError: Error { case noSingleModel }

    private static func select(_ directory: URL) throws -> Selection {
        defer { directory.stopAccessingSecurityScopedResource() }
        let files = try FileManager.default.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])
        let models = try files.filter { url in
            guard url.pathExtension == "gguf", url.lastPathComponent.hasPrefix("MiniCPM-o-4_5-") else { return false }
            return try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true
        }
        guard models.count == 1, let model = models.first else { throw SelectionError.noSingleModel }
        return Selection(bookmark: try .init(selectedDirectory: directory), filename: model.lastPathComponent)
    }

    private func load(_ choice: Selection) throws {
        guard let voice = Bundle.main.url(forResource: "default_ref_audio", withExtension: "wav") else {
            phase = .failed("应用没有包含默认音色，请重新构建。")
            return
        }
        try host.loadBundle(modelDirectory: choice.bookmark, modelFilename: choice.filename, referenceAudio: voice)
        phase = .loading
    }

    func releaseModel() {
        guard isReady else { return }
        do { try host.send("unload_bundle"); phase = .unloading }
        catch { stopWithFailure("无法释放模型。请重新导入。") }
    }

    #if DEBUG
    func verifyResidentSessions() {
        guard isReady else { return }
        secondReadyMS = nil
        verification = Verification()
        phase = .checking
        openCheckSession()
    }
    #endif

    private func openCheckSession() {
        verification?.began = .now
        verification?.generation = nil
        verification?.elapsed = nil
        do { try host.send("create_session", fields: ["session_id": UUID().uuidString]) }
        catch { stopWithFailure("无法验证常驻模型。请重新导入。") }
    }

    private func stopWithFailure(_ message: LocalizedStringResource) {
        verification = nil
        secondReadyMS = nil
        if host.processID != nil {
            phase = .stopping(message)
            host.terminate()
        } else { phase = .failed(message) }
    }

    private func receive(_ event: ResidentHelperHost.Event) {
        switch event {
        case .control(let fields): receiveControl(fields)
        case .reaped:
            verification = nil
            secondReadyMS = nil
            switch phase {
            case .empty, .selecting: break
            case .stopping(let message): phase = .failed(message)
            default: phase = .failed("本机推理进程已退出。请重新导入模型。")
            }
        case .unresponsive:
            phase = .stopping("本机推理进程没有响应。请等待它退出后重试。")
        case .audio: break // The model-only slice never sends PCM.
        }
    }

    private func receiveControl(_ fields: [String: Any]) {
        switch fields["event"] as? String {
        case "hello":
            if case .starting(let choice) = phase {
                do { try load(choice) }
                catch { stopWithFailure("无法启动模型加载。请重新导入。") }
            }
        case "bundle_ready": phase = .ready
        case "bundle_unloaded": secondReadyMS = nil; phase = .empty
        case "rejected":
            if case .loading = phase {
                let prefix = "required file not found: "
                if let reason = fields["reason"] as? String, reason.hasPrefix(prefix) {
                    let name = URL(fileURLWithPath: String(reason.dropFirst(prefix.count))).lastPathComponent
                    phase = .failed("模型目录缺少文件：\(name)")
                } else {
                    phase = .failed("模型加载失败。请检查模型文件是否完整，或重新授权目录。")
                }
            } else { stopWithFailure("本机推理进程未完成操作。请重新导入。") }
        case "faulted": stopWithFailure("本机推理失败。请重新导入模型。")
        case "session_ready":
            guard let started = verification?.began, let generation = fields["generation"] as? UInt64 else { return }
            verification?.generation = generation
            verification?.elapsed = started.duration(to: .now)
            do { try host.send("finish") }
            catch { stopWithFailure("验证会话无法结束。请重新导入。") }
        case "closed":
            guard let check = verification, let generation = check.generation, let elapsed = check.elapsed else { return }
            if let first = check.firstGeneration {
                guard generation > first else { stopWithFailure("验证未创建独立会话。请重新导入。"); return }
                let value = elapsed.components
                secondReadyMS = Double(value.seconds) * 1_000 + Double(value.attoseconds) / 1e15
                verification = nil
                phase = .ready
            } else {
                verification?.firstGeneration = generation
                openCheckSession()
            }
        default: break
        }
    }
}
#endif
