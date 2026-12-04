import MiniCPMCore
import MiniCPMUI
import SwiftUI

/// Thin iOS onboarding shell composing `OnboardingKit` steps with mobile bottom bars.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            switch model.onboarding {
            case .model where model.device?.canRun == false: NoLocalRunView()
            case .model: ModelPickView()
            case .download: DownloadStepView()
            default: WelcomeView()
            }
        }
    }
}

private struct WelcomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            OnboardingWelcomeContent()
                .padding(24)
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
        }
        .safeAreaBar(edge: .bottom) {
            PrimaryAction(LocalizedStringResource("onboarding.continue", defaultValue: "继续", comment: "Continue from welcome to model selection. Not resuming a paused download.")) {
                model.finishWelcome()
            }
        }
    }
}

private struct ModelPickView: View {
    @Environment(AppModel.self) private var model
    @State private var picked: String?

    private var choice: ModelOption? { model.option(picked ?? model.currentOptionID) }
    private var missingSpace: Double? {
        guard let choice, let free = model.device?.freeStorageGB, choice.sizeGB + 0.5 > free else { return nil }
        return choice.sizeGB + 0.5 - free
    }

    var body: some View {
        List {
            OnboardingModelSection(pickedID: $picked)
        }
        .navigationTitle("选一个模型")
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: 8) {
                PrimaryAction("下载 \(Copy.size(choice?.sizeGB ?? 0))") {
                    if let choice { model.chooseOnboardingModel(choice.id) }
                }
                .disabled(missingSpace != nil || choice == nil)
                Button("我有自己的服务器") { model.useOwnServer() }.font(.footnote)
            }
        }
    }
}

private struct NoLocalRunView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        OnboardingNoLocalRunContent()
            .safeAreaBar(edge: .bottom) {
                PrimaryAction("连接远程服务") { model.useOwnServer() }
            }
    }
}

private struct DownloadStepView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            OnboardingDownloadContent()
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: 560, alignment: .leading)
        .safeAreaBar(edge: .bottom) {
            PrimaryAction("先进去看看") { model.leaveOnboarding() }
        }
    }
}

private struct PrimaryAction: View {
    let title: LocalizedStringResource
    let action: @MainActor () -> Void

    init(_ title: LocalizedStringResource, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button {
            action()
        } label: {
            Text(title).frame(maxWidth: .infinity)
        }
        .prominentGlassButton()
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }
}
