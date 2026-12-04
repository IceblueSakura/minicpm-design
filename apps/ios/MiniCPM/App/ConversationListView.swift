import MiniCPMCore
import MiniCPMUI
import SwiftUI

struct ConversationListView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Binding var column: NavigationSplitViewColumn
    @State private var query = ""
    @State private var renaming: Conversation?
    @State private var newTitle = ""
    @State private var showsResources = false

    init(column: Binding<NavigationSplitViewColumn>) {
        _column = column
    }

    private var selection: Binding<UUID?> {
        Binding {
            // On a phone a selection means "showing that one": any change would push the chat over the list, even a delete.
            sizeClass == .compact && column == .sidebar ? nil : model.currentID
        } set: { id in
            guard let id else { return }
            model.select(id)
            column = .detail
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
        .searchable(text: $query, prompt: "搜索对话")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("设置", systemImage: "gearshape") { model.settingsRoute = .index }
            }
            ToolbarItem(placement: .topBarPinnedTrailing) {
                Button("新对话", systemImage: "square.and.pencil") {
                    model.newConversation()
                    column = .detail
                }
            }
        }
        .safeAreaBar(edge: .bottom) { ResourcePill { showsResources = true } }
        .sheet(isPresented: $showsResources) {
            NavigationStack {
                ResourceDetailView(onOpenModelSettings: {
                    showsResources = false
                    model.settingsRoute = .models
                })
                .navigationTitle("资源状态")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(role: .close) { showsResources = false } } }
            }
            .privacyCovered(inSheet: true)
            .presentationDetents([.medium, .large])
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
            .swipeActions {
                Button("删除", systemImage: "trash", role: .destructive) { model.delete(conversation.id) }
            }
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
