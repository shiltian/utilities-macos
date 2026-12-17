import Testing
import UtilitiesCore

struct TextWrapConverterTests {

    // MARK: - Unwrap

    @Test func unwrapSplitsWindowsLineEndings() {
        #expect(TextWrapConverter.unwrap("line one\r\nline two") == "line one line two")
    }

    @Test func unwrapTrimsWhitespaceAroundJoins() {
        #expect(TextWrapConverter.unwrap("hello \nworld") == "hello world")
        #expect(TextWrapConverter.unwrap("A paragraph that\n    continues here.") == "A paragraph that continues here.")
    }

    @Test func unwrapKeepsFirstLineIndentation() {
        #expect(TextWrapConverter.unwrap("  Indented first\nline") == "  Indented first line")
    }

    @Test func unwrapKeepsListItemsSeparate() {
        let text = "- item one\n- item two\n  continued\n* three\n+ four"
        #expect(TextWrapConverter.unwrap(text) == "- item one\n- item two continued\n* three\n+ four")
    }

    @Test func unwrapKeepsOrderedListItemsSeparate() {
        let text = "1. one\n2) two\nwrapped\n2024. is a year, not a list item"
        #expect(TextWrapConverter.unwrap(text) == "1. one\n2) two wrapped 2024. is a year, not a list item")
    }

    @Test func unwrapPreservesFencedCode() {
        let text = "Intro\n```swift\nlet a = 1\nlet b = 2\n```\nafter\ntext"
        #expect(TextWrapConverter.unwrap(text) == "Intro\n```swift\nlet a = 1\nlet b = 2\n```\nafter text")
    }

    @Test func unwrapClosesFenceOnlyWithMatchingMarker() {
        let text = "~~~\na\n```\nb\n~~~\nc\nd"
        #expect(TextWrapConverter.unwrap(text) == "~~~\na\n```\nb\n~~~\nc d")
    }

    @Test func unwrapKeepsHeadingsOnTheirOwnLines() {
        let text = "# Title\nbody\ntext\n## Sub\n#hashtag\nmore"
        #expect(TextWrapConverter.unwrap(text) == "# Title\nbody text\n## Sub\n#hashtag more")
    }

    @Test func unwrapKeepsSetextUnderlinesAndThematicBreaks() {
        let text = "Title\n=====\nbody\n---\nend\n* * *"
        #expect(TextWrapConverter.unwrap(text) == text)
    }

    @Test func unwrapKeepsTableRows() {
        let text = "| a | b |\n|---|---|\n| 1 | 2 |"
        #expect(TextWrapConverter.unwrap(text) == text)
    }

    @Test func unwrapJoinsBlockQuoteLines() {
        #expect(TextWrapConverter.unwrap("> quoted\n> text\n>\n> more\nplain") == "> quoted text\n>\n> more\nplain")
    }

    @Test func unwrapSeparatesParagraphsAtBlankLines() {
        #expect(TextWrapConverter.unwrap("a\nb\n\nc\nd") == "a b\n\nc d")
    }

    // MARK: - Wrap

    @Test func wrapSplitsWindowsLineEndings() {
        #expect(TextWrapConverter.wrap("aaa bbb\r\nccc ddd", lineWidth: 3) == "aaa\nbbb\nccc\nddd")
    }

    @Test func wrapBreaksAtTabsAndMeasuresTabStops() {
        let text = "aaa\tbbb\tccc\tddd\teee\tfff"
        #expect(TextWrapConverter.wrap(text, lineWidth: 10) == "aaa\nbbb\nccc\nddd\neee\nfff")
        #expect(TextWrapConverter.wrap(text, lineWidth: 12) == "aaa\tbbb\nccc\tddd\neee\tfff")
    }

    @Test func wrapPreservesSpacingBetweenWords() {
        #expect(TextWrapConverter.wrap("aaa  bbb  ccc  ddd  eee", lineWidth: 8) == "aaa  bbb\nccc  ddd\neee")
    }

    @Test func wrapCountsWideCharactersAsTwoColumns() {
        #expect(TextWrapConverter.wrap("你好世界 你好世界 你好世界 你好世界", lineWidth: 10) == "你好世界\n你好世界\n你好世界\n你好世界")
        #expect(TextWrapConverter.wrap("👍👍 👍👍 👍👍", lineWidth: 9) == "👍👍 👍👍\n👍👍")
    }

    @Test func wrapRepeatsIndentationOnContinuationLines() {
        #expect(TextWrapConverter.wrap("    aaa bbb ccc", lineWidth: 10) == "    aaa\n    bbb\n    ccc")
    }

    @Test func wrapLeavesShortLinesUnchanged() {
        #expect(TextWrapConverter.wrap("short  line\t", lineWidth: 80) == "short  line\t")
    }

    @Test func wrapKeepsLongWordsWhole() {
        #expect(TextWrapConverter.wrap("a verylongword b", lineWidth: 5) == "a\nverylongword\nb")
    }
}
