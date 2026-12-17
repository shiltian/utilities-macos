import Foundation
import Testing
@testable import Utilities

@MainActor
struct MarkdownPreviewModelTests {

    @Test func rendersTheSelectedMode() async {
        let model = MarkdownPreviewModel(debounce: .zero)
        model.input = "# Hello"
        await model.pendingRender?.value
        #expect(model.renderedHTML?.contains("<h1>Hello</h1>") == true)

        model.outputMode = .html
        #expect(model.renderedHTML == nil, "The preview document shouldn't show as the HTML output")
        await model.pendingRender?.value
        #expect(model.renderedHTML == "<h1>Hello</h1>\n")
    }

    @Test func restoresInputAndOutputMode() async {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let savedState = SavedToolState(directory: directory)
        let model = MarkdownPreviewModel(debounce: .zero, savedState: savedState)
        model.input = "# Hello"
        model.outputMode = .html
        savedState.writePendingChanges()

        let restored = MarkdownPreviewModel(debounce: .zero, savedState: SavedToolState(directory: directory))
        #expect(restored.input == "# Hello")
        #expect(restored.outputMode == .html)
        await restored.pendingRender?.value
        #expect(restored.renderedHTML == "<h1>Hello</h1>\n")
    }
}
