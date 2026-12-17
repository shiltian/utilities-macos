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
}
