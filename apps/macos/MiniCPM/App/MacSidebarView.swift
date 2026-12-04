import MiniCPMCore
import MiniCPMUI
import SwiftUI

struct MacSidebarView: View {
    @Environment(AppModel.self) private var model
    @Environment(MacAppRouter.self) private var router
    @State private var query = ""
    @State private var renaming: Conversation?
    @State private var newTitle = ""
    @State private var showsResources = false
    @FocusState private var searchFocused: Bool

    private var selection: Binding<UUID?> {
        Binding { model.currentID } set: { id in
            if let id { model.select(id) }
        }
    }

    var body: some View {
        let sections = ConversationGrouper.sections(from: model.conversations, query: query)
        List(selection: selection) {
            ForEach(sections) { section in
                Section(section.title) {
                    ForEach(section.conversations) { row($0) }
                }
            }
        }
        .overlay {
            if sections.isEmpty {
                ConversationListEmptyView(query: query)
            }
        }
        .navigationTitle("MiniCPM")
        .searchable(text: $query, placement: .sidebar, prompt: "搜索对话")
        .searchFocused($searchFocused)
        .onChange(of: router.searchRequest) { searchFocused = true }
        .toolbar {
            ToolbarItem {
                Button("新对话", systemImage: "square.and.pencil") { model.newConversation() }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ResourcePill { showsResources = true }
                .popover(isPresented: $showsResources, arrowEdge: .top) {
                    ResourceDetailView(onOpenModelSettings: {
                        showsResources = false
                        model.settingsRoute = .models
                    })
                    .frame(width: 360, height: 440)
                }
        }
        .alert("重命名", item: $renaming) { conversation in
            TextField("名称", text: $newTitle)
            Button("保存") { model.rename(conversation.id, to: newTitle) }
            Button("取消", role: .cancel) {}
        }
    }

    private func row(_ conversation: Conversation) -> some View {
        ConversationRowView(conversation: conversation)
            .tag(conversation.id)
            // Deleting offers undo, so it does not ask first.
            .contextMenu {
                Button("重命名", systemImage: "pencil") {
                    newTitle = conversation.title
                    renaming = conversation
                }
                Button("导出", systemImage: "square.and.arrow.up") { model.export(conversation.id) }
                Button("删除", systemImage: "trash", role: .destructive) { model.delete(conversation.id) }
            }
    }
}
