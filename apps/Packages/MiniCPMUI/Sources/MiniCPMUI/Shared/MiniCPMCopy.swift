import Foundation
import MiniCPMCore

/// Turns the typed values of `MiniCPMCore` into words. `String(localized:)` keeps them in the String Catalog.
public enum MiniCPMCopy {
    public static func sceneName(_ scene: SceneID) -> String {
        switch scene {
        case .life: String(localized: "生活助手", bundle: .module)
        case .work: String(localized: "工作助手", bundle: .module)
        case .game: String(localized: "游戏助手", bundle: .module)
        case .community: String(localized: "社区助手", bundle: .module)
        }
    }

    public static func sceneHint(_ scene: SceneID) -> String {
        switch scene {
        case .life: String(localized: "生活交流、物品观察", bundle: .module)
        case .work: String(localized: "材料分析、工作整理", bundle: .module)
        case .game: String(localized: "围绕游戏画面提供辅助", bundle: .module)
        case .community: String(localized: "社区消息整理、定时通知", bundle: .module)
        }
    }

    public struct Starter: Identifiable, Sendable {
        public enum Action: Sendable {
            case prompt(String)
            case takePhoto
        }

        public var title: String
        public var subtitle: String
        public var systemImage: String
        public var action: Action
        public var id: String { title }
    }

    private static let photoStarter = Starter(title: String(localized: "拍一张问问", bundle: .module), subtitle: String(localized: "拍下面前的东西", bundle: .module), systemImage: "camera", action: .takePhoto)
    private static let imageStarter = Starter(title: String(localized: "看一张图", bundle: .module), subtitle: String(localized: "上传图片，问它细节", bundle: .module), systemImage: "photo", action: .prompt(String(localized: "帮我看看这张图", bundle: .module)))

    /// Stage one has no live entries, so the scene's own prompts come first and the camera fills in.
    public static func starters(_ scene: SceneID) -> [Starter] {
        func prompt(_ title: String, _ subtitle: String, _ image: String, _ text: String) -> Starter {
            Starter(title: title, subtitle: subtitle, systemImage: image, action: .prompt(text))
        }
        switch scene {
        case .life:
            return [prompt(String(localized: "读一张单据", bundle: .module), String(localized: "拍照或上传图片", bundle: .module), "doc.text", String(localized: "帮我看看这张单据上有什么要注意的", bundle: .module)), photoStarter, imageStarter]
        case .work:
            return [
                prompt(String(localized: "分析一份材料", bundle: .module), String(localized: "上传 PDF、PPT 或图片", bundle: .module), "doc.text", String(localized: "帮我梳理这份材料的主要内容", bundle: .module)),
                prompt(String(localized: "安排今天的工作", bundle: .module), String(localized: "按截止时间和依赖排序", bundle: .module), "clock", String(localized: "帮我安排今天的工作", bundle: .module)),
                photoStarter,
            ]
        case .game:
            return [prompt(String(localized: "分析一张截图", bundle: .module), String(localized: "看阵容、地图或配装", bundle: .module), "doc.text", String(localized: "帮我分析这张游戏截图", bundle: .module)), photoStarter, imageStarter]
        case .community:
            return [
                prompt(String(localized: "设置定时通知", bundle: .module), String(localized: "到点提醒你来整理消息", bundle: .module), "clock", String(localized: "每天早上提醒我整理社区消息", bundle: .module)),
                prompt(String(localized: "整理一批消息", bundle: .module), String(localized: "粘贴或上传聊天记录", bundle: .module), "doc.text", String(localized: "帮我整理这批社区消息", bundle: .module)),
                photoStarter,
            ]
        }
    }

    public static func privacyLine(_ statement: PrivacyStatement) -> String {
        switch statement {
        case .onDevice: String(localized: "只在这台设备上处理，内容不会离开", bundle: .module)
        case .onDeviceBackedUp: String(localized: "只在这台设备上处理，记录备份到你的 iCloud", bundle: .module)
        case .remoteNotSet: String(localized: "还没设置远程服务，内容不会发送", bundle: .module)
        case .offlineBlocksRemote: String(localized: "离线模式开着，内容不会发送", bundle: .module)
        case .sendingTo(let host): String(localized: "内容会发送到 \(host) 处理", bundle: .module)
        }
    }

    public static func privacySummary(_ statement: PrivacyStatement) -> (title: String, detail: String) {
        switch statement {
        case .onDevice:
            (String(localized: "你的内容留在这台设备上", bundle: .module), String(localized: "图片、文件和对话都在本机处理，断网也能用。", bundle: .module))
        case .onDeviceBackedUp:
            (String(localized: "对话记录备份到你的 iCloud", bundle: .module), String(localized: "图片和文件在本机处理，断网也能用。备份时对话记录会离开这台设备。", bundle: .module))
        case .remoteNotSet:
            (String(localized: "内容现在不会发送", bundle: .module), String(localized: "运行位置选了远程服务，填好地址后才会发送到那里。", bundle: .module))
        case .offlineBlocksRemote:
            (String(localized: "内容现在不会发送", bundle: .module), String(localized: "离线模式开着，关闭后才会发送到远程服务。", bundle: .module))
        case .sendingTo(let host):
            (String(localized: "内容正发送到 \(host)", bundle: .module), String(localized: "处理时图片和文字会离开本机，对话记录仍保存在这里。", bundle: .module))
        }
    }

    public static func headStatus(_ status: HeadStatus) -> String {
        switch status {
        case .switching: return String(localized: "正在换模型", bundle: .module)
        case .preparing: return String(localized: "正在准备", bundle: .module)
        case .temporary: return String(localized: "不保存记录", bundle: .module)
        case .place(let model?, let remote): return remote ? String(localized: "\(model) · 远程", bundle: .module) : String(localized: "\(model) · 本机", bundle: .module)
        case .place(nil, let remote): return remote ? String(localized: "远程处理", bundle: .module) : String(localized: "本机处理", bundle: .module)
        }
    }

    @MainActor
    public static func engineStatus(_ model: AppModel) -> String {
        switch model.backendState {
        case .remoteNotSet: return String(localized: "远程服务未配置", bundle: .module)
        case .offlineMode: return String(localized: "离线模式已开", bundle: .module)
        case .noGPU: return String(localized: "这台设备不能本机运行", bundle: .module)
        case .notResponding: return model.isRemote ? String(localized: "连不上远程服务", bundle: .module) : String(localized: "模型未启动", bundle: .module)
        case .noModel:
            if let download = model.download { return String(localized: "下载中 \(percent(download.fraction))", bundle: .module) }
            return String(localized: "模型未下载", bundle: .module)
        case .ready: break
        }
        if !model.isRemote, model.loadingOptionID != nil { return model.swapFromOptionID == nil ? String(localized: "正在准备模型", bundle: .module) : String(localized: "正在换模型", bundle: .module) }
        let activity = model.reply == nil ? String(localized: "空闲", bundle: .module) : String(localized: "生成中", bundle: .module)
        return model.isRemote ? String(localized: "远程 · \(activity)", bundle: .module) : String(localized: "本机运行 · \(activity)", bundle: .module)
    }

    public struct BannerText: Sendable {
        public var title: String
        public var detail: String
        public var isProblem = true
    }

    public static func banner(_ banner: Banner) -> BannerText {
        let kept = String(localized: "你写的内容会留在这里。", bundle: .module)
        switch banner {
        case .permissionDenied(let kind):
            let title = kind == .camera ? String(localized: "没有摄像头权限", bundle: .module) : String(localized: "没有麦克风权限", bundle: .module)
            return BannerText(title: title, detail: String(localized: "在系统设置里允许后重试，或者先用文字继续。", bundle: .module))
        case .remoteNotSet:
            return BannerText(title: String(localized: "还没配置远程服务", bundle: .module), detail: String(localized: "填好服务地址后才能发送。\(kept)", bundle: .module))
        case .offlineMode:
            return BannerText(title: String(localized: "离线模式开着，连不了远程服务", bundle: .module), detail: kept)
        case .noGPU:
            return BannerText(title: String(localized: "这台设备跑不了本机模型", bundle: .module), detail: String(localized: "可以改用远程服务。\(kept)", bundle: .module))
        case .notResponding(let remote):
            return BannerText(title: remote ? String(localized: "连不上远程服务", bundle: .module) : String(localized: "连不上本机模型", bundle: .module), detail: String(localized: "它没有响应。\(kept)", bundle: .module))
        case .downloading(let state, let option):
            return BannerText(title: option.name, detail: downloadText(state), isProblem: false)
        case .modelMissing(let option):
            return BannerText(title: String(localized: "这台设备上还没有 \(option.name)", bundle: .module), detail: String(localized: "下载后才能用，你写的内容会留在这里。", bundle: .module), isProblem: false)
        case .swapFailed(let option, let restored?):
            return BannerText(title: String(localized: "载不下 \(option.name)", bundle: .module), detail: String(localized: "内存不够，已换回 \(restored.name)。关掉其他应用后可以重试。", bundle: .module))
        case .swapFailed(let option, nil):
            return BannerText(title: String(localized: "载不下 \(option.name)", bundle: .module), detail: String(localized: "内存不够。关掉其他应用后可以重试。\(kept)", bundle: .module))
        case .crashedLoading(let option):
            return BannerText(title: String(localized: "上次载入 \(option.name) 时应用退出了", bundle: .module), detail: String(localized: "可能是内存不够，这次没有自动载入。\(kept)", bundle: .module))
        case .preparing(let option):
            return BannerText(title: String(localized: "正在准备 \(option.name)", bundle: .module), detail: String(localized: "约 \(duration(option.loadSeconds))。可以先写，发送后会自动接上。", bundle: .module, comment: "Model load estimate; placeholder is a system-formatted duration, including its unit."), isProblem: false)
        case .switching(let option):
            return BannerText(title: String(localized: "正在换到 \(option.name)", bundle: .module), detail: String(localized: "约 \(duration(option.loadSeconds))。可以先写，发送后会自动接上。", bundle: .module, comment: "Model load estimate; placeholder is a system-formatted duration, including its unit."), isProblem: false)
        }
    }

    public static func downloadText(_ state: DownloadState) -> String {
        let done = percent(state.fraction)
        switch state.status {
        case .running: return done
        case .paused: return String(localized: "已暂停 · \(done)", bundle: .module)
        case .waitingForWiFi: return String(localized: "等待 Wi-Fi · \(done)", bundle: .module)
        case .failed: return String(localized: "下载中断 · \(done)，已下载的部分还在", bundle: .module)
        case .verifying, .finished: return String(localized: "正在检查文件…", bundle: .module)
        case .badFile: return String(localized: "文件不完整，要重新下载", bundle: .module)
        }
    }

    public static func notice(_ notice: Notice) -> String {
        switch notice {
        case .deleted(let title): String(localized: "已删除“\(title)”", bundle: .module)
        case .temporaryCleared: String(localized: "临时对话已清除", bundle: .module)
        case .modelReady(let name): String(localized: "\(name) 准备好了", bundle: .module)
        case .modelRemoved(let name): String(localized: "已移除 \(name)", bundle: .module)
        case .modelReleased: String(localized: "已释放模型内存", bundle: .module)
        case .loadCancelled(let name): String(localized: "已取消，继续用 \(name)", bundle: .module)
        case .replyNotFinished: String(localized: "这条回答还没结束", bundle: .module)
        case .replyInOtherConversation: String(localized: "另一个对话正在回答，结束后才能发送", bundle: .module)
        case .switchedToDevice: String(localized: "已切换到这台设备，下一条消息生效", bundle: .module)
        case .willSend(let host, false): String(localized: "内容会发送到 \(host) 处理", bundle: .module)
        case .willSend(let host, true): String(localized: "这个对话的上文也会发送到 \(host)", bundle: .module)
        case .offlineBlocksDownload: String(localized: "离线模式开着，下载不了模型", bundle: .module)
        case .connected(let remote): remote ? String(localized: "已连接远程服务", bundle: .module) : String(localized: "已连接本机模型", bundle: .module)
        case .notResponding(let remote): remote ? String(localized: "连不上远程服务", bundle: .module) : String(localized: "连不上本机模型", bundle: .module)
        case .paramsReset: String(localized: "已恢复默认", bundle: .module)
        case .notConnectedYet: String(localized: "这项还没接入", bundle: .module)
        case .searchFailed: String(localized: "没有查到，检查网络后再试", bundle: .module)
        case .actionFailed: String(localized: "没有成功，可以再试一次", bundle: .module)
        case .backedUp: String(localized: "已备份到 iCloud", bundle: .module)
        case .backupOff: String(localized: "备份已关闭，iCloud 里的副本还在", bundle: .module)
        case .backupPaused: String(localized: "离线模式开着，备份已暂停", bundle: .module)
        case .cloudCopyDeleted: String(localized: "iCloud 里的备份已删除", bundle: .module)
        case .imported(let added, 0): String(localized: "导入了 \(added) 个对话", bundle: .module)
        case .imported(let added, let skipped): String(localized: "导入了 \(added) 个对话，跳过 \(skipped) 个重复", bundle: .module)
        case .restored(let count): String(localized: "取回了 \(count) 个对话", bundle: .module)
        }
    }

    public static func toastAction(_ kind: ToastAction.Kind) -> String {
        switch kind {
        case .undo: String(localized: "撤销", bundle: .module)
        case .stopAndSwitch: String(localized: "停止并换", bundle: .module)
        case .turnOffOffline: String(localized: "关闭离线模式", bundle: .module)
        }
    }

    public static func kindSubtitle(_ kind: ModelKind) -> String {
        switch kind {
        case .omni: String(localized: "能听、能说、能看，可以实时对话", bundle: .module)
        case .vision: String(localized: "看图、读文档，用文字回答", bundle: .module)
        }
    }

    public static func capabilities(_ option: ModelOption) -> String {
        option.capabilities.map { capability in
            switch capability {
            case .image: String(localized: "看图", bundle: .module)
            case .video: String(localized: "看视频", bundle: .module)
            case .audio: String(localized: "听语音", bundle: .module)
            case .speech: String(localized: "说话", bundle: .module)
            case .live: String(localized: "实时对话", bundle: .module)
            }
        }.joined(separator: " · ")
    }

    public static func spec(_ option: ModelOption) -> String {
        // Built-in stub labels are known UI copy. Labels from a future model store remain its data.
        let label: String
        switch option.specLabel {
        case "轻量": label = String(localized: "轻量", bundle: .module, comment: "Model size label, shown beside Q4. Not the model kind.")
        case "完整": label = String(localized: "完整", bundle: .module, comment: "Model size label, shown beside F16. Not the model kind.")
        default: label = option.specLabel
        }
        return "\(label) \(option.specTag)"
    }

    /// Model sizes are decimal GB, not GiB.
    public static func size(_ gb: Double) -> String {
        Int64((gb * 1_000_000_000).rounded()).formatted(.byteCount(style: .file, allowedUnits: .gb, spellsOutZero: false))
    }

    public static func duration(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.seconds], width: .wide))
    }

    public static func percent(_ fraction: Double) -> String { fraction.formatted(.percent.precision(.fractionLength(0))) }
}
