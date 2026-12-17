import SwiftUI

struct ContentView: View {
    @SceneStorage("selectedTool") private var selectedToolID = MarkdownPreviewTool.descriptor.id
    @State private var models = ToolModelStore()

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selectedToolID)
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 300)
        } detail: {
            ToolDetailView(toolID: selectedToolID, models: models)
        }
        .navigationSplitViewStyle(.balanced)
        .focusedSceneValue(\.selectedToolID, $selectedToolID)
    }
}

#Preview {
    ContentView()
}
