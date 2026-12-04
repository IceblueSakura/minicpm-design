import Foundation
import MiniCPMCore
import SwiftUI

/// Marks the transition point in a thread where messages switch between local and a named remote host.
public struct PlaceMarkRow: View {
    private let mark: PlaceMark

    public init(mark: PlaceMark) {
        self.mark = mark
    }

    public var body: some View {
        Group {
            if let host = mark.host {
                Text(L("从这里开始发送到 \(host) 处理，上文也包括在内"))
            } else {
                Text(L("从这里开始只在这台设备上处理"))
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
        .multilineTextAlignment(.center)
    }
}

/// Reads `memories`, so a deletion in settings reaches this line and takes the words with it.
public struct MemoryLineRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    private let line: MemoryLine

    public init(line: MemoryLine) {
        self.line = line
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "lightbulb").foregroundStyle(theme.jade).accessibilityHidden(true)
            if model.memories.contains(line.text) {
                Text(L("已记住：\(line.text)")).foregroundStyle(.secondary)
                Button(L("撤销")) { model.forget(line.text) }.minicpmInlineTarget()
                Button(L("管理")) { model.settingsRoute = .memories }.minicpmInlineTarget()
            } else {
                Text(L("已忘掉这条")).foregroundStyle(.secondary)
                if model.prefs.memory {
                    Button(L("重新记住")) { model.remember(line.text) }.minicpmInlineTarget()
                }
            }
        }
        .font(.footnote)
    }
}

/// The one place content may leave the device on a local setup, so nothing happens before user confirmation.
public struct SearchAskCard: View {
    @Environment(AppModel.self) private var model
    private let card: SearchAsk

    public init(card: SearchAsk) {
        self.card = card
    }

    public var body: some View {
        switch card.state {
        case .accepted:
            Label(L("联网查了“\(card.query)”"), systemImage: "globe").font(.footnote).foregroundStyle(.secondary)
        case .declined:
            Label(L("没有联网"), systemImage: "wifi.slash").font(.footnote).foregroundStyle(.secondary)
        case .pending:
            AskCard(
                systemImage: "globe",
                title: L("要联网查一下吗？"),
                detail: model.prefs.offlineMode ? L("离线模式开着，现在不能联网。") : L("只发送下面这句话，对话内容和文件都不发。"),
                quote: card.query
            ) {
                if model.prefs.offlineMode {
                    Button(L("关闭离线模式")) { model.prefs.offlineMode = false }.minicpmProminentButton()
                } else {
                    Button(L("查一下")) { model.answerSearch(card.id, accept: true) }.minicpmProminentButton()
                }
                Button(L("不用")) { model.answerSearch(card.id, accept: false) }.buttonStyle(.bordered)
            }
        }
    }
}

/// Confirmation card for local scheduled notifications and system memos.
public struct ActionAskCard: View {
    @Environment(AppModel.self) private var model
    private let card: ActionCard

    public init(card: ActionCard) {
        self.card = card
    }

    private var isNotification: Bool { card.kind == .notify }
    private var line: String { [card.when, card.text].compactMap(\.self).joined(separator: " · ") }

    public var body: some View {
        switch card.state {
        case .accepted:
            Label(
                isNotification ? L("已添加定时通知：\(line)") : L("已写到备忘录：\(line)"),
                systemImage: isNotification ? "clock" : "doc.text"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        case .declined:
            Label(
                isNotification ? L("没有添加定时通知") : L("没有写到备忘录"),
                systemImage: isNotification ? "clock" : "doc.text"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        case .pending:
            AskCard(
                systemImage: isNotification ? "clock" : "doc.text",
                title: isNotification ? L("加一个定时通知？") : L("写到备忘录？"),
                detail: isNotification ? L("到点发一条通知，点开后回到这里。它不在后台运行。") : L("写到系统备忘录里，之后可以在那里修改。"),
                quote: line
            ) {
                Button(isNotification ? L("添加") : L("写入")) { model.answerAction(card.id, accept: true) }.minicpmProminentButton()
                Button(L("不用")) { model.answerAction(card.id, accept: false) }.buttonStyle(.bordered)
            }
        }
    }
}

private struct AskCard<Actions: View>: View {
    @Environment(\.minicpmMetrics) private var metrics
    let systemImage: String
    let title: LocalizedStringResource
    let detail: LocalizedStringResource
    let quote: String
    @ViewBuilder let actions: Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage).font(.subheadline.weight(.semibold))
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
            Text(quote)
                .font(.subheadline)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.fill.tertiary, in: .rect(cornerRadius: 8))
            HStack { actions }
        }
        .padding(12)
        .background(.fill.quaternary, in: .rect(cornerRadius: metrics.sheetCardCornerRadius))
    }
}
