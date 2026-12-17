import SwiftUI
import UtilitiesCore

/// Replaces typographic punctuation and special spaces with ASCII, and removes invisible characters
enum NormalizeTextTool: TextTransformTool {
    static let descriptor = ToolDescriptor(
        id: "normalize-text",
        title: "Normalize Text",
        systemImage: "textformat.abc",
        keywords: ["ascii", "smart quotes", "dashes", "ellipsis", "unicode", "invisible characters"]
    )

    static func inputPlaceholder(for options: NoOptions) -> LocalizedStringResource {
        "Enter or paste text with smart quotes, dashes, or invisible characters"
    }

    static func sample(for options: NoOptions) -> String {
        """
        “Smart quotes” and ‘single quotes’ — plus en dashes (pages 1–2), ellipses…, and the minus sign in −1 — all become ASCII.
        No-break\u{00A0}spaces become spaces, and zero-width\u{200B}spaces and soft\u{00AD}hyphens are removed.
        """
    }

    static func transform(_ input: String, options: NoOptions) -> String {
        TextNormalizer.normalize(input)
    }
}

#Preview {
    NormalizeTextTool.makeView(model: NormalizeTextTool.makeModel())
        .frame(width: 1000, height: 600)
}
