import AppKit
import SwiftUI
import Testing
@testable import Utilities

@MainActor
struct CodeEditorTests {
    private let longLine = String(repeating: "a long line ", count: 60)
    private let hostingView: NSHostingView<CodeEditor>
    private let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
        styleMask: [.borderless],
        backing: .buffered,
        defer: false
    )

    init() {
        hostingView = NSHostingView(rootView: CodeEditor(text: .constant("")))
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
    }

    private func show(_ editor: CodeEditor) throws -> CodeTextView {
        hostingView.rootView = editor
        hostingView.layoutSubtreeIfNeeded()
        hostingView.displayIfNeeded()
        return try #require(textView(in: hostingView))
    }

    private func textView(in view: NSView) -> CodeTextView? {
        view as? CodeTextView ?? view.subviews.lazy.compactMap { textView(in: $0) }.first
    }

    /// A text view silently switches to TextKit 1 when a subclass overrides `draw(_:)` or code
    /// reads `layoutManager`, and TextKit 1 lays out all the text instead of the visible part.
    @Test func usesTextKit2() throws {
        let textView = try show(CodeEditor(text: .constant(longLine)))
        #expect(textView.textLayoutManager != nil)
    }

    @Test func scrollsSidewaysWithoutWrapping() throws {
        let textView = try show(CodeEditor(text: .constant(longLine), wrapsLines: false))
        let scrollView = try #require(textView.enclosingScrollView)

        #expect(scrollView.hasHorizontalScroller)
        #expect(textView.frame.width > scrollView.contentSize.width)
    }

    @Test func scrollsSidewaysOnceWrappingTurnsOff() throws {
        _ = try show(CodeEditor(text: .constant(longLine), wrapsLines: true))
        let textView = try show(CodeEditor(text: .constant(longLine), wrapsLines: false))
        let scrollView = try #require(textView.enclosingScrollView)

        #expect(textView.frame.width > scrollView.contentSize.width)
    }

    /// Tools change the mode first and the output after converting, so wrapping turns on while
    /// short lines leave the text view exactly as wide as the visible area.
    @Test func wrapsAtTheVisibleWidthOnceWrappingTurnsOn() throws {
        _ = try show(CodeEditor(text: .constant("short"), wrapsLines: false))
        _ = try show(CodeEditor(text: .constant("short"), wrapsLines: true))
        let textView = try show(CodeEditor(text: .constant(longLine), wrapsLines: true))
        let scrollView = try #require(textView.enclosingScrollView)

        #expect(!scrollView.hasHorizontalScroller)
        #expect(textView.frame.width == scrollView.contentSize.width)
        #expect(textView.textContainer?.size.width == scrollView.contentSize.width - 2 * textView.textContainerInset.width)
    }

    @Test func narrowsToTheVisibleWidthOnceWrappingTurnsOn() throws {
        _ = try show(CodeEditor(text: .constant(longLine), wrapsLines: false))
        let textView = try show(CodeEditor(text: .constant(longLine), wrapsLines: true))
        let scrollView = try #require(textView.enclosingScrollView)

        #expect(textView.frame.width == scrollView.contentSize.width)
        #expect(textView.textContainer?.size.width == scrollView.contentSize.width - 2 * textView.textContainerInset.width)
    }

    /// The placeholder draws inside the text view, which sizes itself to its text when lines
    /// don't wrap.
    @Test func coversTheVisibleWidthWhenEmptyWithoutWrapping() throws {
        let textView = try show(CodeEditor(text: .constant(""), placeholder: "Placeholder", wrapsLines: false))
        let scrollView = try #require(textView.enclosingScrollView)

        #expect(textView.frame.width == scrollView.contentSize.width)
    }
}
