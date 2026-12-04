import MiniCPMCore
import MiniCPMUI
import SwiftUI

struct MacThreadView: View {
    @Environment(AppModel.self) private var model
    @State private var position = ScrollPosition(edge: .bottom)
    @State private var isNearEnd = true
    @State private var inspectingMessage: AssistantMessage?

    private var lastAssistantID: UUID? {
        for item in model.current.items.reversed() {
            if case .assistant(let message) = item { return message.id }
        }
        return nil
    }

    var body: some View {
        let lastID = lastAssistantID
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                ForEach(model.current.items) { item in
                    row(for: item, lastAssistantID: lastID)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .scrollPosition($position)
        // A short thread reads from the top; once it fills the screen it opens on and follows the newest.
        .defaultScrollAnchor(.top, for: .alignment)
        .defaultScrollAnchor(.bottom, for: .initialOffset)
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        // The input is glass with gaps around it; a soft edge leaves text readable through them.
        .scrollEdgeEffectStyle(.hard, for: .bottom)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentSize.height - geometry.visibleRect.maxY < 80
        } action: { _, near in
            isNearEnd = near
        }
        .overlay(alignment: .bottom) {
            if !isNearEnd {
                Button("回到最新", systemImage: "arrow.down") {
                    withAnimation { position.scrollTo(edge: .bottom) }
                }
                .buttonStyle(.glass)
                .padding(.bottom, 8)
            }
        }
        .popover(item: $inspectingMessage, arrowEdge: .top) { message in
            RunDetailsView(message: message)
                .frame(width: 340, height: 380)
        }
        .accessibilityLabel("对话记录")
    }

    @ViewBuilder
    private func row(for item: ThreadItem, lastAssistantID: UUID?) -> some View {
        switch item {
        case .user(let message):
            UserMessageBubble(message: message)
        case .assistant(let message):
            AssistantMessageView(
                message: message,
                isLastAssistant: message.id == lastAssistantID
            ) { inspectingMessage = $0 }
        case .place(let mark):
            PlaceMarkRow(mark: mark)
        case .memory(let line):
            MemoryLineRow(line: line)
        case .search(let card):
            SearchAskCard(card: card)
        case .action(let card):
            ActionAskCard(card: card)
        }
    }
}
