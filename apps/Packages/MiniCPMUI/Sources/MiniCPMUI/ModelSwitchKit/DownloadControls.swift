import MiniCPMCore
import SwiftUI

/// The actions of each download state, shared by the banner, onboarding, and model settings.
public struct DownloadControls: View {
    @Environment(AppModel.self) private var model
    private let state: DownloadState

    public init(state: DownloadState) {
        self.state = state
    }

    public var body: some View {
        switch state.status {
        case .running:
            Button(L("暂停")) { model.pauseDownload() }
        case .paused:
            Button(L("继续")) { model.resumeDownload() }
            Button(L("取消下载")) { model.cancelDownload() }
        case .waitingForWiFi:
            Button(L("用移动网络继续")) { model.resumeDownload(allowsCellular: true) }
            Button(L("取消下载")) { model.cancelDownload() }
        case .failed:
            Button(L("重试")) { model.resumeDownload() }
            Button(L("取消下载")) { model.cancelDownload() }
        case .badFile:
            Button(L("重新下载")) { model.resumeDownload() }
            Button(L("取消下载")) { model.cancelDownload() }
        case .verifying, .finished:
            EmptyView()
        }
    }
}
