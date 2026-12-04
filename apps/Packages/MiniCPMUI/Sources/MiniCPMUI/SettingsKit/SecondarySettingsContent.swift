import MiniCPMCore
import SwiftUI

/// Shell-free Reminders settings destination content.
public struct RemindersContent: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView(
            String(localized: "还没有定时通知", bundle: .module),
            systemImage: "clock",
            description: Text(L("在对话里说“每天早上提醒我……”就能添加。到点由系统发一条通知，模型不在后台运行。"))
        )
    }
}

/// Shell-free Memories list content with truthful local/remote/iCloud intro.
public struct MemoriesContent: View {
    @Environment(AppModel.self) private var model

    public init() {}

    /// "只" holds only while nothing goes out: not with a remote service, not with backup on.
    private var intro: String {
        if model.sendingOut {
            return model.backupOn
                ? String(localized: "这些内容保存在这台设备上，也会备份到你的 iCloud，用来让回答更贴合你。用远程服务时，用得上的内容会随请求发送到 \(model.remoteHost)。", bundle: .module)
                : String(localized: "这些内容保存在这台设备上，用来让回答更贴合你。用远程服务时，用得上的内容会随请求发送到 \(model.remoteHost)。", bundle: .module)
        }
        if model.backupOn {
            return String(localized: "这些内容保存在这台设备上，也会备份到你的 iCloud，用来让回答更贴合你。", bundle: .module)
        }
        return String(localized: "这些内容只保存在这台设备上，用来让回答更贴合你。", bundle: .module)
    }

    public var body: some View {
        List {
            Section {
                ForEach(model.memories, id: \.self) { memory in
                    HStack {
                        Text(memory)
                        #if os(macOS)
                        Spacer()
                        Button(L("删除"), systemImage: "trash", role: .destructive) { model.forget(memory) }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                        #endif
                    }
                    .swipeActions {
                        Button(L("删除"), systemImage: "trash", role: .destructive) { model.forget(memory) }
                    }
                }
            } footer: {
                Text(intro)
            }
        }
        .overlay {
            if model.memories.isEmpty {
                ContentUnavailableView(String(localized: "还没有记住任何内容", bundle: .module), systemImage: "lightbulb")
            }
        }
    }
}

/// Shell-free Network Log list content. The top claim stays truthful to remote, backup, and search records.
public struct NetworkLogContent: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme

    public init() {}

    private var searches: Int { model.networkLog.filter { $0.kind == .search }.count }
    private var backedUp: Bool { model.backupOn || model.networkLog.contains { $0.kind == .backup } }

    private var claim: String {
        if model.sendingOut { return String(localized: "内容正发送到 \(model.remoteHost)", bundle: .module) }
        if model.backupOn { return String(localized: "对话记录备份到你的 iCloud", bundle: .module) }
        if backedUp { return String(localized: "对话记录备份到过你的 iCloud", bundle: .module) }
        if searches > 0 { return String(localized: "只有 \(searches) 句搜索词离开过这台设备", bundle: .module) }
        return String(localized: "没有内容离开这台设备", bundle: .module)
    }

    private var detail: LocalizedStringResource {
        if model.sendingOut || backedUp { return L("下面写明了发送什么、发到哪里。") }
        if searches > 0 { return L("除了这些搜索词，下面的请求不包含你的对话或文件。") }
        return L("下面的请求不包含你的对话或文件。")
    }

    public var body: some View {
        List {
            Section {
                Label {
                    Text(claim)
                } icon: {
                    Image(systemName: "checkmark.shield").foregroundStyle(theme.jade)
                }
            } footer: {
                Text(detail)
            }
            Section(L("最近 7 天")) {
                if model.sendingOut {
                    LabeledContent(L("远程服务"), value: String(localized: "图片和文字发送到 \(model.remoteHost)", bundle: .module))
                }
                ForEach(model.networkLog) { record in
                    LabeledContent {
                        Text(record.date.formatted(date: .abbreviated, time: .shortened))
                    } label: {
                        switch record.kind {
                        case .modelDownload:
                            Text(L("模型下载"))
                            Text(L("只请求模型文件"))
                        case .search:
                            Text(L("联网搜索"))
                            Text(L("只发送“\(record.detail)”"))
                        case .backup:
                            Text(L("iCloud 备份"))
                            Text(L("对话记录上传到你的 iCloud"))
                        }
                    }
                }
                if model.networkLog.isEmpty && !model.sendingOut {
                    Text(L("最近 7 天没有请求。")).foregroundStyle(.secondary)
                }
            }
        }
    }
}

/// Shell-free Resource adapter status table (the one page using developer terminology).
public struct DeveloperContent: View {
    public init() {}

    public var body: some View {
        let unconfigured = String(localized: "未配置", bundle: .module)
        Form {
            Section {
                LabeledContent("Multimedia Adapter", value: unconfigured)
                LabeledContent("Online Service", value: unconfigured)
                LabeledContent("Computer Use", value: unconfigured)
                LabeledContent("Scheduler", value: unconfigured)
                LabeledContent("Gateway", value: unconfigured)
            } footer: {
                Text(L("Resource 层对接媒体、工具与外部通道。"))
            }
        }
        .formStyle(.grouped)
    }
}
