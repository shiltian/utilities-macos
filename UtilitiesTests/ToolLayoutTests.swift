import Foundation
import Testing
@testable import Utilities

struct ToolLayoutTests {
    private let tools = [
        ToolDescriptor(id: "a", title: "A", systemImage: "a.circle"),
        ToolDescriptor(id: "b", title: "B", systemImage: "b.circle"),
        ToolDescriptor(id: "c", title: "C", systemImage: "c.circle", isHiddenByDefault: true),
    ]

    @Test func startsInRegistryOrderWithRarelyNeededToolsHidden() {
        let layout = ToolLayout()
        #expect(layout.arranged(tools).map(\.id) == ["a", "b", "c"])
        #expect(layout.visibleTools(tools).map(\.id) == ["a", "b"])
    }

    @Test func listsToolsInTheirArrangedOrderAndNewToolsLast() {
        // "c" stands in for a tool added after the tools were arranged, and "gone" for a removed one.
        let layout = ToolLayout(order: ["b", "gone", "a", "b"])
        #expect(layout.arranged(tools).map(\.id) == ["b", "a", "c"])
    }

    @Test func showsAndHidesTools() {
        var layout = ToolLayout()
        layout.visibility["a"] = false
        layout.visibility["c"] = true
        #expect(layout.visibleTools(tools).map(\.id) == ["b", "c"])
    }

    @Test func movesToolsWhereTheyAreDropped() {
        var layout = ToolLayout(order: ["b"])
        layout.move(fromOffsets: [2], toOffset: 0, in: tools)
        #expect(layout.arranged(tools).map(\.id) == ["c", "b", "a"])
    }
}
