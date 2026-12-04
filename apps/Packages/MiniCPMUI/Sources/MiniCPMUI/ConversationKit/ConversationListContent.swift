import Foundation
import MiniCPMCore
import SwiftUI

/// Groups saved non-temporary conversations into relative calendar buckets filtered by a search query.
public enum ConversationGrouper {
    public struct SectionGroup: Identifiable, Sendable {
        public let id: String
        public let title: LocalizedStringResource
        public let conversations: [Conversation]
    }

    public static func sections(from conversations: [Conversation], query: String) -> [SectionGroup] {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        let rows = conversations
            .filter { !$0.isTemporary && !$0.isFresh }
            .filter { needle.isEmpty || "\($0.title) \(MiniCPMCopy.sceneName($0.scene))".lowercased().contains(needle) }
            .sorted { $0.updatedAt > $1.updatedAt }

        let calendar = Calendar.current
        let weekCutoff = calendar.date(byAdding: .day, value: -7, to: calendar.startOfDay(for: Date())) ?? .distantPast

        var today: [Conversation] = []
        var yesterday: [Conversation] = []
        var lastWeek: [Conversation] = []
        var earlier: [Conversation] = []

        for row in rows {
            if calendar.isDateInToday(row.updatedAt) {
                today.append(row)
            } else if calendar.isDateInYesterday(row.updatedAt) {
                yesterday.append(row)
            } else if row.updatedAt >= weekCutoff {
                lastWeek.append(row)
            } else {
                earlier.append(row)
            }
        }

        var result: [SectionGroup] = []
        if !today.isEmpty { result.append(SectionGroup(id: "today", title: L("今天"), conversations: today)) }
        if !yesterday.isEmpty { result.append(SectionGroup(id: "yesterday", title: L("昨天"), conversations: yesterday)) }
        if !lastWeek.isEmpty { result.append(SectionGroup(id: "week", title: L("最近 7 天"), conversations: lastWeek)) }
        if !earlier.isEmpty { result.append(SectionGroup(id: "earlier", title: L("更早"), conversations: earlier)) }
        return result
    }
}

/// Shared row content for conversation lists/sidebars across macOS and iOS.
public struct ConversationRowView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.minicpmTheme) private var theme
    private let conversation: Conversation

    public init(conversation: Conversation) {
        self.conversation = conversation
    }

    public var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(conversation.title).lineLimit(1)
                Text("\(MiniCPMCopy.sceneName(conversation.scene)) · \(conversation.updatedAt.formatted(.relative(presentation: .named)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if model.reply?.conversationID == conversation.id {
                #if os(macOS)
                ProgressView().controlSize(.small).accessibilityLabel(Text(L("正在生成")))
                #else
                ProgressView().accessibilityLabel(Text(L("正在生成")))
                #endif
            } else if conversation.hasUnread {
                Image(systemName: "circle.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(theme.jade)
                    .accessibilityLabel(Text(L("有新回复")))
            }
        }
    }
}

/// Empty-state overlay when either no saved conversations exist or search matches nothing.
public struct ConversationListEmptyView: View {
    private let query: String

    public init(query: String) {
        self.query = query
    }

    public var body: some View {
        if query.trimmingCharacters(in: .whitespaces).isEmpty {
            ContentUnavailableView(
                String(localized: "还没有对话", bundle: .module),
                systemImage: "bubble.left.and.bubble.right",
                description: Text(L("开始一段新对话后，它会留在这里。"))
            )
        } else {
            ContentUnavailableView(
                String(localized: "没有找到“\(query)”", bundle: .module),
                systemImage: "magnifyingglass",
                description: Text(L("试试场景名，比如生活助手。"))
            )
        }
    }
}
