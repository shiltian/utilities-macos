import SwiftUI

/// Which tools the sidebar and Tools menu list, and in what order
struct ToolLayout: Codable, Equatable {
    /// Tool IDs in the order they were arranged. Tools missing from it, such as ones added in an
    /// update, follow in registry order.
    var order: [String] = []
    /// Tools that were shown or hidden; the others follow `ToolDescriptor.isHiddenByDefault`
    var visibility: [String: Bool] = [:]

    /// All the tools, in this layout's order
    func arranged(_ tools: [ToolDescriptor]) -> [ToolDescriptor] {
        var remaining = tools
        var arranged: [ToolDescriptor] = []
        for id in order {
            if let index = remaining.firstIndex(where: { $0.id == id }) {
                arranged.append(remaining.remove(at: index))
            }
        }
        return arranged + remaining
    }

    func isVisible(_ tool: ToolDescriptor) -> Bool {
        visibility[tool.id] ?? !tool.isHiddenByDefault
    }

    /// The tools to list, in this layout's order
    func visibleTools(_ tools: [ToolDescriptor]) -> [ToolDescriptor] {
        arranged(tools).filter(isVisible)
    }

    /// Moves tools within their arrangement, as `onMove` reports a drag
    mutating func move(fromOffsets source: IndexSet, toOffset destination: Int, in tools: [ToolDescriptor]) {
        var ids = arranged(tools).map(\.id)
        ids.move(fromOffsets: source, toOffset: destination)
        order = ids
    }
}
