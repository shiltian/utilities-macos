import SwiftUI
import WebKit

/// Shows an HTML document over the pane's background.
///
/// The document can't run its scripts or fetch resources such as remote images.
struct HTMLPreview: View {
    /// The document to show, or nil to keep showing the current one, as while the next renders
    let html: String?

    @State private var page = HTMLPreviewPage()

    var body: some View {
        WebView(page.webPage)
            .webViewContentBackground(.hidden)
            .task(id: html) {
                if let html {
                    await page.show(html)
                }
            }
    }
}

/// The web page behind `HTMLPreview`
@MainActor
final class HTMLPreviewPage {
    /// Created on first use, because SwiftUI creates and discards an `HTMLPreviewPage` each time it
    /// re-creates `HTMLPreview`.
    private(set) lazy var webPage: WebPage = {
        var configuration = WebPage.Configuration()
        configuration.loadsSubresources = false
        configuration.defaultNavigationPreferences.allowsContentJavaScript = false
        return WebPage(configuration: configuration)
    }()

    /// Shows a document
    func show(_ html: String) async {
        // Cancelling the task that waits for a navigation's events leaves the navigation stuck
        // loading, so wait for them in a task of its own.
        await Task {
            do {
                for try await _ in webPage.load(html: html) {}
            } catch {
                // A newer document interrupted this one.
            }
        }.value
    }
}
