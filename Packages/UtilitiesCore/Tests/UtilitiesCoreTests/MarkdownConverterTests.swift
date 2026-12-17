import Testing
import UtilitiesCore

struct MarkdownConverterTests {

    @Test func usesOnlyFirstWordOfFenceInfoString() {
        let html = MarkdownConverter.toHTML("```swift title=\"x\"\nlet a = 1\n```")
        #expect(html == "<pre><code class=\"language-swift\">let a = 1\n</code></pre>\n")
    }

    @Test func escapesFenceLanguage() {
        let html = MarkdownConverter.toHTML("```a\"<b>\ncode\n```")
        #expect(html.contains("class=\"language-a&quot;&lt;b&gt;\""))
    }

    @Test func autolinksBareURLs() {
        let html = MarkdownConverter.toHTML("Visit https://apple.com now")
        #expect(html == "<p>Visit <a href=\"https://apple.com\">https://apple.com</a> now</p>\n")
    }

    @Test func rendersFootnotes() {
        let html = MarkdownConverter.toHTML("Text[^1]\n\n[^1]: Note")
        #expect(html.contains("<section class=\"footnotes\""))
        #expect(html.contains("<a href=\"#fn-1\""))
    }

    @Test func filtersDangerousTags() {
        let html = MarkdownConverter.toHTML("<script>alert(1)</script>\n\n<details>open</details>")
        #expect(html.contains("&lt;script>"))
        #expect(html.contains("<details>open</details>"))
    }

    @Test func escapesText() {
        #expect(MarkdownConverter.toHTML("a < b & c") == "<p>a &lt; b &amp; c</p>\n")
    }

    @Test func alignsTableColumnsWithStyleAttributes() {
        let html = MarkdownConverter.toHTML("| a | b |\n|:-:|--:|\n| 1 | 2 |")
        #expect(html.contains("<th style=\"text-align: center\">a</th>"))
        #expect(html.contains("<td style=\"text-align: right\">2</td>"))
    }

    @Test func rendersTaskListCheckboxes() {
        let html = MarkdownConverter.toHTML("- [x] done\n- [ ] todo")
        #expect(html.contains("<li><input type=\"checkbox\" checked=\"\" disabled=\"\" /> done</li>"))
        #expect(html.contains("<li><input type=\"checkbox\" disabled=\"\" /> todo</li>"))
    }
}
