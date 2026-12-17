/// Every tool in the app, in sidebar order
enum ToolRegistry {
    static let tools: [any Tool.Type] = [
        MarkdownPreviewTool.self,
        TextWrapTool.self,
        NormalizeTextTool.self,
        LLVMEncodingTool.self,
    ]

    static func tool(withID id: String) -> (any Tool.Type)? {
        tools.first { $0.descriptor.id == id }
    }

    /// The tools to list, given the experimental features setting
    static func descriptors(includingExperimental: Bool) -> [ToolDescriptor] {
        tools.map { $0.descriptor }.filter { includingExperimental || !$0.isExperimental }
    }
}
