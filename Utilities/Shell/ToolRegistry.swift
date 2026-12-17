/// Every tool in the app, in the sidebar's default order
enum ToolRegistry {
    static let tools: [any Tool.Type] = [
        MarkdownPreviewTool.self,
        TextWrapTool.self,
        NormalizeTextTool.self,
        LLVMEncodingTool.self,
    ]

    static var descriptors: [ToolDescriptor] {
        tools.map { $0.descriptor }
    }

    static func tool(withID id: String) -> (any Tool.Type)? {
        tools.first { $0.descriptor.id == id }
    }
}
