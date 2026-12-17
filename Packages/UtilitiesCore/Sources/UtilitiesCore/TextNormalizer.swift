import Foundation

/// Replaces typographic (smart) characters with their plain ASCII equivalents
public enum TextNormalizer {

    private static let replacements: [Unicode.Scalar: String] = [
        // Quotes and apostrophes
        "\u{2018}": "'",   // left single quote
        "\u{2019}": "'",   // right single quote
        "\u{201A}": "'",   // single low-9 quote
        "\u{201B}": "'",   // single high-reversed-9 quote
        "\u{2039}": "'",   // single left-pointing angle quote
        "\u{203A}": "'",   // single right-pointing angle quote
        "\u{02BC}": "'",   // modifier letter apostrophe
        "\u{2032}": "'",   // prime
        "\u{2035}": "'",   // reversed prime
        "\u{201C}": "\"",  // left double quote
        "\u{201D}": "\"",  // right double quote
        "\u{201E}": "\"",  // double low-9 quote
        "\u{201F}": "\"",  // double high-reversed-9 quote
        "\u{00AB}": "\"",  // left-pointing double angle quote
        "\u{00BB}": "\"",  // right-pointing double angle quote
        "\u{2033}": "\"",  // double prime
        "\u{2036}": "\"",  // reversed double prime

        // Dashes
        "\u{2014}": "--",  // em dash
        "\u{2015}": "--",  // horizontal bar
        "\u{2010}": "-",   // hyphen
        "\u{2011}": "-",   // non-breaking hyphen
        "\u{2012}": "-",   // figure dash
        "\u{2013}": "-",   // en dash
        "\u{2212}": "-",   // minus sign

        "\u{2026}": "...", // horizontal ellipsis

        // Spaces
        "\u{00A0}": " ",   // no-break space
        "\u{2002}": " ",   // en space
        "\u{2003}": " ",   // em space
        "\u{2004}": " ",   // three-per-em space
        "\u{2005}": " ",   // four-per-em space
        "\u{2006}": " ",   // six-per-em space
        "\u{2007}": " ",   // figure space
        "\u{2008}": " ",   // punctuation space
        "\u{2009}": " ",   // thin space
        "\u{200A}": " ",   // hair space
        "\u{202F}": " ",   // narrow no-break space
        "\u{205F}": " ",   // medium mathematical space

        // Invisible characters, removed. Zero-width joiners are kept because emoji sequences use them.
        "\u{00AD}": "",    // soft hyphen
        "\u{200B}": "",    // zero-width space
        "\u{2060}": "",    // word joiner
        "\u{FEFF}": "",    // zero-width no-break space (byte order mark)
    ]

    public static func normalize(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            if let replacement = replacements[scalar] {
                result.append(contentsOf: replacement.unicodeScalars)
            } else {
                result.append(scalar)
            }
        }
        return String(result)
    }
}
