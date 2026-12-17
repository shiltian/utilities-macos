import AppKit
import Observation
import os
import UtilitiesCore

/// What the Markdown Preview tool shows in its output pane
enum MarkdownOutputMode: String, CaseIterable, Codable {
    case preview = "Preview"
    case outlookPreview = "Outlook Preview"
    case html = "HTML"
    case htmlCSS = "HTML + CSS"

    /// Renders Markdown the way this mode shows it; safe to call off the main actor
    func render(_ markdown: String) -> String {
        switch self {
        case .preview: MarkdownConverter.toPreviewHTML(markdown)
        case .outlookPreview: MarkdownConverter.toOutlookPreviewHTML(markdown)
        case .html: MarkdownConverter.toHTML(markdown)
        case .htmlCSS: MarkdownConverter.toHTMLWithCSS(markdown)
        }
    }
}

/// The input and rendered output of the Markdown Preview tool in one window
@MainActor
@Observable
final class MarkdownPreviewModel {
    /// The pasteboard flavors written by Copy for Outlook
    struct OutlookClipboardContent {
        let html: String
        let rtf: Data?
        let plainText: String
    }

    private struct Rendering {
        let mode: MarkdownOutputMode
        let html: String
    }

    var input = "" {
        didSet {
            render(after: debounce)
            save()
        }
    }

    var outputMode = MarkdownOutputMode.preview {
        didSet {
            render(after: .zero)
            save()
        }
    }

    /// The input rendered for `outputMode`, or nil until a newly selected mode finishes rendering
    var renderedHTML: String? {
        rendering?.mode == outputMode ? rendering?.html : nil
    }

    private var rendering: Rendering?

    /// The rendering that will update `renderedHTML`, if one is in flight
    @ObservationIgnored private(set) var pendingRender: Task<Void, Never>?

    private let debounce: Duration
    @ObservationIgnored private let savedState: SavedToolState?

    /// Creates a model that starts with the input and output mode in `savedState`, and saves
    /// them there as they change
    init(debounce: Duration = LiveConversion.debounce, savedState: SavedToolState? = nil) {
        self.debounce = debounce
        self.savedState = savedState
        if let saved = savedState?.load(SavedInput.self, for: MarkdownPreviewTool.descriptor.id) {
            input = saved.input
            outputMode = saved.outputMode ?? .preview
        }
        render(after: .zero)
    }

    // MARK: - Actions

    func paste(_ strings: [String]) {
        input = strings.joined(separator: "\n")
        render(after: .zero)
    }

    func loadSample() {
        input = MarkdownPreviewTool.sample
        render(after: .zero)
    }

    func clear() {
        input = ""
        render(after: .zero)
    }

    /// Copy the HTML of the current mode to the clipboard
    func copyHTML() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(outputMode.render(input), forType: .string)
    }

    /// Copy Outlook-formatted HTML as rich text to clipboard
    func copyForOutlook() {
        let content = Self.outlookClipboardContent(for: input)

        let item = NSPasteboardItem()
        item.setString(content.html, forType: .html)
        if let rtf = content.rtf {
            item.setData(rtf, forType: .rtf)
        }
        item.setString(content.plainText, forType: .string)

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([item])
    }

    /// Open the preview in the default browser
    func openInBrowser() {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("markdown-preview-\(UUID().uuidString).html")

        do {
            try MarkdownOutputMode.preview.render(input).write(to: fileURL, atomically: true, encoding: .utf8)
            NSWorkspace.shared.open(fileURL)
        } catch {
            logger.error("Couldn't write the preview for the browser: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Builds the HTML, RTF, and plain-text flavors of the Outlook-styled markdown
    static func outlookClipboardContent(for markdown: String) -> OutlookClipboardContent {
        let html = """
        <!DOCTYPE html>
        <html>
        <head><meta charset="UTF-8"></head>
        <body>\(MarkdownConverter.toOutlookHTML(markdown))</body>
        </html>
        """

        let attributed = try? NSAttributedString(
            data: Data(html.utf8),
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue
            ],
            documentAttributes: nil
        )
        let rtf = attributed.flatMap {
            try? $0.data(
                from: NSRange(location: 0, length: $0.length),
                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
            )
        }
        let plainText = (attributed?.string ?? markdown).trimmingCharacters(in: .newlines)

        return OutlookClipboardContent(html: html, rtf: rtf, plainText: plainText)
    }

    // MARK: - Saving

    /// What `SavedToolState` keeps for the tool
    private struct SavedInput: Codable {
        var input: String
        /// Nil when the saved mode no longer decodes, as after an update renames it, so the input
        /// still comes back
        var outputMode: MarkdownOutputMode?

        init(input: String, outputMode: MarkdownOutputMode) {
            self.input = input
            self.outputMode = outputMode
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            input = try container.decode(String.self, forKey: .input)
            outputMode = try? container.decode(MarkdownOutputMode.self, forKey: .outputMode)
        }
    }

    private func save() {
        savedState?.save(SavedInput(input: input, outputMode: outputMode), for: MarkdownPreviewTool.descriptor.id)
    }

    // MARK: - Rendering

    private func render(after delay: Duration) {
        pendingRender?.cancel()
        let input = input
        let mode = outputMode
        pendingRender = Task {
            guard let result = await LiveConversion.run(after: delay, { mode.render(input) }),
                  !Task.isCancelled,
                  case .success(let html) = result else { return }
            rendering = Rendering(mode: mode, html: html)
        }
    }
}

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Utilities", category: "MarkdownPreview")
