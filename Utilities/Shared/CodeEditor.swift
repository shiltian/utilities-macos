import SwiftUI
import AppKit

/// A monospaced plain-text editor with a placeholder, the find bar (⌘F), and undo
struct CodeEditor: NSViewRepresentable {
    @Binding var text: String
    var placeholder: String = ""
    var isEditable = true
    /// Whether long lines wrap at the editor's width instead of scrolling sideways
    var wrapsLines = true

    func makeNSView(context: Context) -> NSScrollView {
        let textView = CodeTextView()
        textView.autoresizingMask = [.width]
        textView.isVerticallyResizable = true
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)

        let scrollView = NSScrollView()
        scrollView.documentView = textView
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        // Configure text view
        textView.delegate = context.coordinator
        textView.font = .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        textView.isRichText = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isEditable = isEditable
        textView.isSelectable = true

        // Find bar (appears at the top of the editor)
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true

        // Appearance
        textView.backgroundColor = .textBackgroundColor
        textView.textColor = .textColor
        textView.insertionPointColor = .textColor
        textView.textContainerInset = NSSize(width: 4, height: 8)

        textView.placeholderString = placeholder
        textView.string = text
        textView.wrapsLines = wrapsLines

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? CodeTextView else { return }

        context.coordinator.text = $text
        if textView.string != text {
            context.coordinator.isUpdatingFromModel = true
            textView.replaceAllText(with: text)
            context.coordinator.isUpdatingFromModel = false
        }

        if textView.placeholderString != placeholder {
            textView.placeholderString = placeholder
        }

        if textView.isEditable != isEditable {
            textView.isEditable = isEditable
        }

        if textView.wrapsLines != wrapsLines {
            textView.wrapsLines = wrapsLines
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>
        var isUpdatingFromModel = false

        init(text: Binding<String>) {
            self.text = text
        }

        func textDidChange(_ notification: Notification) {
            guard !isUpdatingFromModel, let textView = notification.object as? NSTextView else { return }
            text.wrappedValue = textView.string
        }
    }
}

/// The text view behind `CodeEditor`: shows the placeholder, wraps lines or scrolls sideways,
/// and fills the find bar with the selection.
///
/// Don't override `draw(_:)` or read `layoutManager`: either one switches the text view to
/// TextKit 1, which lays out the entire document rather than the visible part, so typing in
/// large text lags.
final class CodeTextView: NSTextView {
    var placeholderString: String {
        get { placeholderView.string }
        set {
            placeholderView.string = newValue
            setAccessibilityPlaceholderValue(newValue)
        }
    }

    private lazy var placeholderView: PlaceholderView = {
        let view = PlaceholderView(frame: bounds)
        view.autoresizingMask = [.width, .height]
        addSubview(view, positioned: .below, relativeTo: nil)
        return view
    }()

    /// Whether long lines wrap at the visible width, rather than widening the text view so the
    /// scroll view scrolls sideways. Set it after putting the text view in a scroll view.
    var wrapsLines: Bool {
        get { !isHorizontallyResizable }
        set {
            enclosingScrollView?.hasHorizontalScroller = !newValue
            isHorizontallyResizable = !newValue
            textContainer?.widthTracksTextView = newValue
            textContainer?.size = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
            // A text view that widened to fit long lines stays that wide until it's resized.
            if newValue, let visibleWidth = enclosingScrollView?.contentSize.width {
                setFrameSize(NSSize(width: visibleWidth, height: frame.height))
            }
        }
    }

    override var string: String {
        didSet { updatePlaceholderVisibility() }
    }

    /// Typing and undo don't go through `string`.
    override func didChangeText() {
        super.didChangeText()
        updatePlaceholderVisibility()
    }

    private func updatePlaceholderVisibility() {
        placeholderView.isHidden = !string.isEmpty
    }

    override func performFindPanelAction(_ sender: Any?) {
        populateFindPasteboardWithSelection()
        super.performFindPanelAction(sender)
    }

    /// Copies the selection to the find pasteboard so it appears in the find bar
    private func populateFindPasteboardWithSelection() {
        let selection = selectedRange()
        guard selection.length > 0, let textStorage, NSMaxRange(selection) <= textStorage.length else { return }

        let findPasteboard = NSPasteboard(name: .find)
        findPasteboard.clearContents()
        findPasteboard.setString(textStorage.attributedSubstring(from: selection).string, forType: .string)
    }
}

/// Draws the placeholder where the text view's first line starts. Clicks pass through to the
/// text view.
private final class PlaceholderView: NSView {
    var string = "" {
        didSet { needsDisplay = true }
    }

    override var isFlipped: Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let textView = superview as? NSTextView else { return }
        let inset = textView.textContainerInset
        let padding = textView.textContainer?.lineFragmentPadding ?? 0
        let attributes: [NSAttributedString.Key: Any] = [
            .font: textView.font ?? .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular),
            .foregroundColor: NSColor.placeholderTextColor,
        ]
        string.draw(at: NSPoint(x: inset.width + padding, y: inset.height), withAttributes: attributes)
    }
}

#Preview {
    @Previewable @State var text = "Hello, World!\n\nThis is a test.\nTry ⌘F to find text."
    CodeEditor(text: $text, placeholder: "Type something")
        .frame(width: 400, height: 300)
}
