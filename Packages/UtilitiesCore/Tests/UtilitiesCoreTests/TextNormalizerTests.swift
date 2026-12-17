import Testing
import UtilitiesCore

struct TextNormalizerTests {

    @Test(arguments: [
        ("\u{2018}single\u{2019}", "'single'"),
        ("\u{201C}double\u{201D}", "\"double\""),
        ("\u{201E}low\u{201C}", "\"low\""),
        ("\u{00AB}guillemets\u{00BB}", "\"guillemets\""),
        ("5\u{2032}11\u{2033}", "5'11\""),
        ("em\u{2014}dash", "em--dash"),
        ("en\u{2013}dash", "en-dash"),
        ("\u{2212}42", "-42"),
        ("wait\u{2026}", "wait..."),
        ("10\u{00A0}km", "10 km"),
        ("9:41\u{202F}AM", "9:41 AM"),
        ("thin\u{2009}space", "thin space"),
        ("zero\u{200B}width", "zerowidth"),
        ("soft\u{00AD}hyphen", "softhyphen"),
        ("\u{FEFF}bom", "bom"),
    ])
    func replacesTypographicCharacters(input: String, expected: String) {
        #expect(TextNormalizer.normalize(input) == expected)
    }

    @Test func keepsEmojiSequencesAndIdeographicSpace() {
        let text = "👨‍👩‍👧 family\u{3000}全角"
        #expect(TextNormalizer.normalize(text) == text)
    }
}
