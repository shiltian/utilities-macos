import SwiftUI

struct ToolDetailView: View {
    let toolID: String
    let models: ToolModelStore

    private var settings: AppSettings { AppSettings.shared }

    var body: some View {
        if let tool = ToolRegistry.tool(withID: toolID),
           settings.enableExperimentalFeatures || !tool.descriptor.isExperimental {
            content(for: tool)
        } else {
            ContentUnavailableView(
                "No Tool Selected",
                systemImage: "wrench.and.screwdriver",
                description: Text("Choose a tool in the sidebar.")
            )
        }
    }

    private func content<T: Tool>(for tool: T.Type) -> AnyView {
        AnyView(
            T.makeView(model: models.model(for: tool))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle(Text(T.descriptor.title))
                .id(T.descriptor.id)
        )
    }
}

#Preview {
    ToolDetailView(toolID: TextWrapTool.descriptor.id, models: ToolModelStore())
        .frame(width: 1000, height: 600)
}
