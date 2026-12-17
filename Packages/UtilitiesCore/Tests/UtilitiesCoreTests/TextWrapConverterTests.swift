import Testing
import UtilitiesCore

struct TextWrapConverterTests {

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
