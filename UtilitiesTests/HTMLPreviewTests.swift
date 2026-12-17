import AppKit
import SwiftUI
import Testing
import WebKit
@testable import Utilities

@MainActor
@Suite(.serialized, .timeLimit(.minutes(1)))
struct HTMLPreviewTests {
    private let page = HTMLPreviewPage()
    private let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
    )

    init() {
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: WebView(page.webPage))
    }

    private func evaluate(_ script: String, in webPage: WebPage? = nil) async throws -> Any? {
        try await (webPage ?? page.webPage).callJavaScript(script, contentWorld: .defaultClient)
    }

    // MARK: - Showing Documents

    @Test func finishesLoadingWhenShowingIsCancelled() async throws {
        await page.show(MarkdownOutputMode.preview.render("First"))
        while page.webPage.isLoading {
            try await Task.sleep(for: .milliseconds(1))
        }

        let showing = Task { await page.show(MarkdownOutputMode.outlookPreview.render("Second")) }
        withObservationTracking {
            _ = page.webPage.isLoading
        } onChange: {
            showing.cancel()
        }
        await showing.value

        #expect(try await evaluate("return document.body.textContent.trim()") as? String == "Second")
    }

    @Test func doesNotRunScripts() async throws {
        await page.show("""
            <html><head><title>Untouched</title></head><body>
            <script>document.title = "Script ran"</script>
            <img src="missing.png" onerror="document.title = 'Handler ran'">
            </body></html>
            """)
        #expect(page.webPage.title == "Untouched")
    }

    /// A blob URL stands in for a remote image, which loads the same way without needing a server.
    @Test func doesNotLoadSubresources() async throws {
        let loadImage = """
            const pixel = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==";
            const bytes = Uint8Array.from(atob(pixel), (character) => character.charCodeAt(0));
            const image = new Image();
            image.src = URL.createObjectURL(new Blob([bytes], { type: "image/png" }));
            return await new Promise((resolve) => {
                image.onload = () => resolve(true);
                image.onerror = () => resolve(false);
            });
            """
        let document = "<html><head></head><body>Text</body></html>"
        let defaultPage = WebPage()
        for try await _ in defaultPage.load(html: document) {}
        #expect(try await evaluate(loadImage, in: defaultPage) as? Bool == true)

        await page.show(document)
        #expect(try await evaluate(loadImage) as? Bool == false)
    }
}
