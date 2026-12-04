import MiniCPMCore
import SwiftUI

/// Shell-free Welcome step body: BrandMark, headline, and three privacy/local promises with theme.jade icons.
public struct OnboardingWelcomeContent: View {
    @Environment(\.minicpmTheme) private var theme

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            BrandMark().frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 6) {
                Text(L("在你自己的设备上运行")).font(.largeTitle.bold())
                Text(L("MiniCPM 能看图、读文档，全部在这台设备上完成。")).foregroundStyle(.secondary)
            }
            promise("checkmark.shield", L("内容不离开这台设备"), L("图片和文件都在本机处理。只有你同意时，搜索词或备份才会离开。"))
            promise("wifi.slash", L("断网也能用"), L("模型下载好之后就不需要网络了。"))
            promise("doc.text", L("都由你决定"), L("记住了什么、联网做了什么，都能看到和删除。"))
        }
    }

    private func promise(_ image: String, _ title: LocalizedStringResource, _ detail: LocalizedStringResource) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: image).foregroundStyle(theme.jade).frame(width: 28)
        }
    }
}

/// Shell-free model selection list rows & disk/RAM summary for onboarding.
public struct OnboardingModelSection: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    @Binding private var pickedID: String?

    public init(pickedID: Binding<String?>) {
        self._pickedID = pickedID
    }

    public var chosenOption: ModelOption? { model.option(pickedID ?? model.currentOptionID) }

    public var missingSpaceGB: Double? {
        guard let choice = chosenOption, let free = model.device?.freeStorageGB, choice.sizeGB + 0.5 > free else { return nil }
        return choice.sizeGB + 0.5 - free
    }

    private var deviceLine: String {
        guard let device = model.device else { return "" }
        let memory = device.memoryGB.map { String(localized: "内存 \(MiniCPMCopy.size($0))", bundle: .module, comment: "Device memory; placeholder includes the system-formatted size and unit.") }
        let storage = device.freeStorageGB.map { String(localized: "可用空间 \(MiniCPMCopy.size($0))", bundle: .module, comment: "Available storage; placeholder includes the system-formatted size and unit.") }
        return ([String(localized: "这台设备", bundle: .module)] + [memory, storage].compactMap(\.self)).joined(separator: " · ")
    }

    public var body: some View {
        let choice = chosenOption
        Section {
            ForEach(model.catalog) { option in
                Button {
                    pickedID = option.id
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(option.name).foregroundStyle(Color.primary)
                                if option.isRecommended {
                                    Text(L("推荐")).font(.caption2.weight(.semibold)).foregroundStyle(theme.jade)
                                }
                            }
                            Text(MiniCPMCopy.kindSubtitle(option.kind)).font(.caption).foregroundStyle(Color.secondary)
                            Text("\(MiniCPMCopy.spec(option)) · \(MiniCPMCopy.size(option.sizeGB))").font(.caption).foregroundStyle(Color.secondary)
                        }
                        Spacer()
                        if option == choice {
                            Image(systemName: "checkmark").foregroundStyle(theme.jade).accessibilityLabel(Text(L("已选择")))
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text(deviceLine)
        } footer: {
            if let missing = missingSpaceGB {
                Text(L("还差 \(MiniCPMCopy.size(missing)) 空间。清理后回到这里继续，或者换一个小一些的模型。"))
            } else {
                Text(L("这是这台设备能用的模型。下载后不再需要网络。"))
            }
        }
    }
}

/// Shell-free download progress content for onboarding.
public struct OnboardingDownloadContent: View {
    @Environment(AppModel.self) private var model

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let state = model.download, let option = model.option(state.optionID) {
                Text(state.status == .verifying ? L("马上就好") : L("正在下载 \(option.name)")).font(.title.bold())
                Text(L("\(MiniCPMCopy.spec(option)) · \(MiniCPMCopy.size(option.sizeGB))。下载在后台继续，可以先离开这个页面。"))
                    .foregroundStyle(.secondary)
                ProgressView(value: state.fraction)
                Text(MiniCPMCopy.downloadText(state)).font(.footnote).foregroundStyle(.secondary)
                HStack { DownloadControls(state: state) }.buttonStyle(.bordered)
            }
        }
    }
}

/// Shell-free no-local-execution message for unsupported devices.
public struct OnboardingNoLocalRunContent: View {
    public init() {}

    public var body: some View {
        ContentUnavailableView(
            String(localized: "这台设备跑不了本机模型", bundle: .module),
            systemImage: "cpu",
            description: Text(L("可以连接你自己的服务器，内容会发送到那台服务器。"))
        )
    }
}
