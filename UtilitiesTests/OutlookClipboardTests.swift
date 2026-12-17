import Testing
@testable import Utilities

@MainActor
struct OutlookClipboardTests {

    @Test func plainTextKeepsLiteralEntities() {
        let content = MarkdownPreviewState.outlookClipboardContent(for: "Literal entity: `&lt;`")
        #expect(content.plainText == "Literal entity: &lt;")
    }

    @Test func plainTextDropsMarkup() {
        let content = MarkdownPreviewState.outlookClipboardContent(for: "**bold** and *italic*")
        #expect(content.plainText == "bold and italic")
    }

    @Test func includesStyledHTMLAndRTF() {
        let content = MarkdownPreviewState.outlookClipboardContent(for: "Hello")
        #expect(content.html.contains("<p style="))
        #expect(content.rtf != nil)
    }
}
