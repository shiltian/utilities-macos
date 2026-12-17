import AppKit
import SwiftUI
import WebKit

/// Shows an HTML document over the pane's background.
///
/// The document can't run its scripts or fetch resources such as remote images, so showing
/// untrusted HTML doesn't reach the network. Links open in the default browser or mail app. A
/// document that differs from the shown one only in its body content replaces just that content,
/// so the scroll position stays put while the document is edited.
struct HTMLPreview: View {
    /// The document to show, or nil to keep showing the current one, as while the next renders
    let html: String?

    @State private var page = HTMLPreviewPage()

    var body: some View {
        WebView(page.webPage)
            .webViewContentBackground(.hidden)
            .webViewBackForwardNavigationGestures(.disabled)
            .webViewLinkPreviews(.disabled)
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
        return WebPage(configuration: configuration, navigationDecider: NavigationDecider())
    }()

    /// Shows a document, replacing only the body content when nothing else differs
    func show(_ html: String) async {
        if !webPage.isLoading,
           let replaced = try? await webPage.callJavaScript(
               Self.replaceBodyContent,
               arguments: ["html": html],
               contentWorld: .defaultClient
           ),
           replaced as? Bool == true {
            return
        }
        // A newer document replaced this one while the page compared them.
        guard !Task.isCancelled else { return }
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

    private static let replaceBodyContent = """
        const next = new DOMParser().parseFromString(html, "text/html");
        const shell = (page) => page.head.outerHTML + page.body.cloneNode(false).outerHTML;
        if (shell(document) !== shell(next)) {
            return false;
        }
        document.body.innerHTML = next.body.innerHTML;
        return true;
        """

    // MARK: - Navigation

    /// What the preview does with a navigation
    enum Navigation: Equatable {
        /// Load it: the shown document itself, or a link to a place within it
        case allow
        /// Open it in the default browser or mail app instead
        case openExternally(URL)
        /// Ignore it, as for redirects, form submissions, and links to files or scripts
        case cancel
    }

    /// Decides what to do with a navigation, such as a click on a link
    nonisolated static func navigation(to url: URL?, type: WKNavigationType) -> Navigation {
        guard let url else { return .cancel }
        switch (type, url.scheme?.lowercased()) {
        case (.other, "about") where url.absoluteString == "about:blank":
            return .allow
        case (.linkActivated, "about") where url.absoluteString.hasPrefix("about:blank#"):
            return .allow
        case (.linkActivated, "http"), (.linkActivated, "https"), (.linkActivated, "mailto"):
            return .openExternally(url)
        default:
            return .cancel
        }
    }

    private struct NavigationDecider: WebPage.NavigationDeciding {
        func decidePolicy(
            for action: WebPage.NavigationAction,
            preferences: inout WebPage.NavigationPreferences
        ) async -> WKNavigationActionPolicy {
            switch HTMLPreviewPage.navigation(to: action.request.url, type: action.navigationType) {
            case .allow:
                return .allow
            case .openExternally(let url):
                NSWorkspace.shared.open(url)
                return .cancel
            case .cancel:
                return .cancel
            }
        }
    }
}
