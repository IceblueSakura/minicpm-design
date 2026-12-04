import MiniCPMCore
import MiniCPMUI
import SwiftUI

/// Centered desktop onboarding card composing shared `OnboardingKit` steps with desktop-sized buttons.
struct MacOnboardingView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            switch model.onboarding {
            case .model where model.device?.canRun == false:
                MacNoLocalRunView()
            case .model:
                MacModelPickView()
            case .download:
                MacDownloadStepView()
            default:
                MacWelcomeView()
            }
        }
    }
}

private struct MacWelcomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                OnboardingWelcomeContent()
                HStack {
                    Spacer()
                    Button(LocalizedStringResource("onboarding.continue", defaultValue: "继续", comment: "Continue from welcome to model selection. Not resuming a paused download.")) {
                        model.finishWelcome()
                    }
                    .prominentGlassButton()
                    .controlSize(.large)
                }
            }
            .padding(32)
            .frame(maxWidth: 500, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct MacModelPickView: View {
    @Environment(AppModel.self) private var model
    @State private var picked: String?

    private var choice: ModelOption? { model.option(picked ?? model.currentOptionID) }
    private var missingSpace: Double? {
        guard let choice, let free = model.device?.freeStorageGB, choice.sizeGB + 0.5 > free else { return nil }
        return choice.sizeGB + 0.5 - free
    }

    var body: some View {
        VStack(spacing: 16) {
            Form {
                OnboardingModelSection(pickedID: $picked)
            }
            .formStyle(.grouped)
            .frame(maxWidth: 500)

            HStack {
                Button("我有自己的服务器") { model.useOwnServer() }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                Spacer()
                Button("下载 \(Copy.size(choice?.sizeGB ?? 0))") {
                    if let choice { model.chooseOnboardingModel(choice.id) }
                }
                .prominentGlassButton()
                .controlSize(.large)
                .disabled(missingSpace != nil || choice == nil)
            }
            .frame(maxWidth: 500)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity)
        .navigationTitle("选一个模型")
    }
}

private struct MacNoLocalRunView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(spacing: 24) {
            OnboardingNoLocalRunContent()
            Button("连接远程服务") { model.useOwnServer() }
                .prominentGlassButton()
                .controlSize(.large)
        }
        .padding(32)
        .frame(maxWidth: 500)
    }
}

private struct MacDownloadStepView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            OnboardingDownloadContent()
            HStack {
                Spacer()
                Button("先进去看看") { model.leaveOnboarding() }
                    .prominentGlassButton()
                    .controlSize(.large)
            }
        }
        .padding(32)
        .frame(maxWidth: 500, alignment: .leading)
    }
}
