import AppKit
import Testing
@testable import Utilities

@MainActor
struct TextViewReplacementTests {

    /// Supplies the undo manager that the window provides in the app.
    private final class UndoProvider: NSObject, NSTextViewDelegate {
        let undoManager: UndoManager

        init(undoManager: UndoManager) {
            self.undoManager = undoManager
        }

        func undoManager(for view: NSTextView) -> UndoManager? {
            undoManager
        }
    }

    private let undoManager = UndoManager()
    private let undoProvider: UndoProvider
    private let textView = NSTextView()

    init() {
        // Without a running event loop, undo groups have to be opened and closed explicitly.
        undoManager.groupsByEvent = false
        undoProvider = UndoProvider(undoManager: undoManager)

        textView.allowsUndo = true
        textView.font = .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        textView.delegate = undoProvider
    }

    /// Runs one user action as its own undo group, as one pass of the event loop does in the app.
    private func perform(_ action: () -> Void) {
        undoManager.beginUndoGrouping()
        action()
        undoManager.endUndoGrouping()
    }

    private func type(_ text: String) {
        perform { textView.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0)) }
    }

    @Test func undoRestoresTextReplacedByShorterText() {
        type("hello world")
        perform { textView.replaceAllText(with: "hi") }

        undoManager.undo()
        #expect(textView.string == "hello world")
    }

    @Test func undoRestoresTextReplacedByLongerText() {
        type("hello")
        perform { textView.replaceAllText(with: MarkdownPreviewState.sampleMarkdown) }

        undoManager.undo()
        #expect(textView.string == "hello")
        undoManager.undo()
        #expect(textView.string == "")
    }

    @Test func redoReappliesReplacement() {
        type("hello world")
        perform { textView.replaceAllText(with: "hi") }

        undoManager.undo()
        undoManager.redo()
        #expect(textView.string == "hi")
    }

    @Test func keepsFont() {
        type("hello")
        perform { textView.replaceAllText(with: "replaced") }

        let font = textView.textStorage?.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
        #expect(font == .monospacedSystemFont(ofSize: NSFont.systemFontSize, weight: .regular))
    }

    @Test func replacesReadOnlyTextWithoutUndo() {
        textView.isEditable = false
        textView.replaceAllText(with: "output")

        #expect(textView.string == "output")
        #expect(!undoManager.canUndo)
    }

    @Test func clampsSelectionToNewText() {
        type("hello world")
        textView.setSelectedRange(NSRange(location: 6, length: 5))
        perform { textView.replaceAllText(with: "hi") }

        #expect(textView.selectedRange() == NSRange(location: 2, length: 0))
    }
}
