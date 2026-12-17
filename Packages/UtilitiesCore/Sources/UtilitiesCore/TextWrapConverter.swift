import Foundation

/// Utility for wrapping and unwrapping text at a given line width
public enum TextWrapConverter {

    public static let defaultLineWidth = 80

    /// Columns between tab stops when measuring width, as in `fmt` and `fold`.
    static let tabWidth = 8

    /// Wraps text so that no line exceeds the given width, breaking at runs of spaces or tabs.
    ///
    /// Width is measured in display columns: East Asian wide characters and emoji count as two,
    /// and tabs advance to the next tab stop. Lines already within the limit are left untouched.
    /// A wrapped line's leading indentation is repeated on each of its continuation lines, and
    /// the spacing between words that stay on the same line is preserved.
    public static func wrap(_ text: String, lineWidth: Int) -> String {
        let width = max(lineWidth, 1)
        return text
            .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .map { wrapLine($0, width: width) }
            .joined(separator: "\n")
    }

    /// Unwraps text by joining consecutive non-blank lines within each paragraph.
    ///
    /// Paragraphs are delimited by one or more blank lines. Within a paragraph,
    /// hard line breaks are replaced by a single space.
    public static func unwrap(_ text: String) -> String {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var result: [String] = []
        var paragraph: [String] = []

        func flushParagraph() {
            if !paragraph.isEmpty {
                result.append(paragraph.joined(separator: " "))
                paragraph.removeAll()
            }
        }

        for line in lines {
            if line.allSatisfy(\.isWhitespace) {
                flushParagraph()
                result.append(line)
            } else {
                paragraph.append(line)
            }
        }
        flushParagraph()

        return result.joined(separator: "\n")
    }

    // MARK: - Wrapping

    private static func wrapLine(_ line: Substring, width: Int) -> String {
        guard column(after: line, from: 0) > width else { return String(line) }

        let indentation = line.prefix(while: isHorizontalWhitespace)
        let indentationWidth = column(after: indentation, from: 0)

        var lines: [String] = []
        var current = String(indentation)
        var currentColumn = indentationWidth
        var lineHasWord = false
        var separator: Substring = ""
        var rest = line[indentation.endIndex...]

        while !rest.isEmpty {
            let word = rest.prefix { !isHorizontalWhitespace($0) }
            rest = rest[word.endIndex...]

            let wordEnd = column(after: word, from: column(after: separator, from: currentColumn))
            if !lineHasWord {
                // The first word always goes on the line, even if it alone exceeds the width.
                current += word
                currentColumn = column(after: word, from: currentColumn)
                lineHasWord = true
            } else if wordEnd <= width {
                current += separator
                current += word
                currentColumn = wordEnd
            } else {
                lines.append(current)
                current = String(indentation) + word
                currentColumn = column(after: word, from: indentationWidth)
            }

            separator = rest.prefix(while: isHorizontalWhitespace)
            rest = rest[separator.endIndex...]
        }
        lines.append(current)

        return lines.joined(separator: "\n")
    }

    private static func isHorizontalWhitespace(_ character: Character) -> Bool {
        character == " " || character == "\t"
    }

    private static func column(after text: Substring, from start: Int) -> Int {
        text.reduce(start) { column, character in
            character == "\t" ? (column / tabWidth + 1) * tabWidth : column + displayWidth(of: character)
        }
    }

    /// Approximates the terminal width of a character the way `wcwidth` does.
    private static func displayWidth(of character: Character) -> Int {
        guard let scalar = character.unicodeScalars.first else { return 0 }
        switch scalar.properties.generalCategory {
        case .nonspacingMark, .enclosingMark, .format, .control:
            return 0
        default:
            break
        }
        if scalar.properties.isEmojiPresentation || character.unicodeScalars.contains("\u{FE0F}") {
            return 2
        }
        switch scalar.value {
        case 0x1100...0x115F, 0x2E80...0x303E, 0x3041...0x33FF, 0x3400...0x4DBF, 0x4E00...0x9FFF,
             0xA000...0xA4CF, 0xAC00...0xD7A3, 0xF900...0xFAFF, 0xFE30...0xFE4F, 0xFF00...0xFF60,
             0xFFE0...0xFFE6, 0x20000...0x3FFFD:
            return 2
        default:
            return 1
        }
    }
}
