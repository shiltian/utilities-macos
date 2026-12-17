import Foundation

/// Utility for converting between LLVM MC encoding and SP3 encoding
public enum LLVMEncodingConverter {

    public enum ParseError: Error, Equatable {
        case invalidByte(line: Int, token: String)
        case invalidWord(line: Int, token: String)
        case wordOutOfRange(line: Int, token: String)
        case byteCountNotMultipleOfFour(line: Int, count: Int)
        case missingClosingBracket(line: Int)
        case emptyEncoding(line: Int)
    }

    /// Converts LLVM MC encoding to SP3 encoding, line by line.
    ///
    /// Bytes can be separated by commas or whitespace. When a line contains a bracketed list, as
    /// in `llvm-mc -show-encoding` output, only the last list is converted. Blank lines and lines
    /// starting with `//`, `#`, or `;` are copied unchanged.
    /// - Parameter input: LLVM MC encoding string, e.g., "0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00"
    /// - Returns: SP3 encoding string, e.g., "0x65fffeff 0x0000fe0b"
    /// - Throws: `ParseError` describing the first line that can't be converted.
    public static func llvmMcToSp3(_ input: String) throws -> String {
        try convertLines(input) { content, line in
            let bytes = try parseBytes(in: content, line: line)
            return stride(from: 0, to: bytes.count, by: 4)
                .map { start in
                    let word = bytes[start..<start + 4].reversed().reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
                    return hex(word, digits: 8)
                }
                .joined(separator: " ")
        }
    }

    /// Converts SP3 encoding to LLVM MC encoding, line by line.
    ///
    /// Words can be separated by whitespace or commas. Blank lines and lines starting with `//`,
    /// `#`, or `;` are copied unchanged.
    /// - Parameter input: SP3 encoding string, e.g., "0x65fffeff 0x0000fe0b"
    /// - Returns: LLVM MC encoding string, e.g., "0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00"
    /// - Throws: `ParseError` describing the first line that can't be converted.
    public static func sp3ToLlvmMc(_ input: String) throws -> String {
        try convertLines(input) { content, line in
            try parseWords(in: content, line: line)
                .flatMap { word in (0..<4).map { hex(word >> ($0 * 8) & 0xFF, digits: 2) } }
                .joined(separator: ",")
        }
    }

    // MARK: - Private Helpers

    private static func convertLines(_ input: String, convert: (String, Int) throws -> String) throws -> String {
        try input
            .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .enumerated()
            .map { index, line in
                let content = line.trimmingCharacters(in: .whitespaces)
                if content.isEmpty || ["//", "#", ";"].contains(where: { content.hasPrefix($0) }) {
                    return String(line)
                }
                return try convert(content, index + 1)
            }
            .joined(separator: "\n")
    }

    private static func parseBytes(in content: String, line: Int) throws -> [UInt8] {
        var list = content[...]
        if let open = content.lastIndex(of: "[") {
            guard let close = content[open...].firstIndex(of: "]") else {
                throw ParseError.missingClosingBracket(line: line)
            }
            list = content[content.index(after: open)..<close]
        }

        let tokens = tokens(in: list)
        guard !tokens.isEmpty else {
            throw ParseError.emptyEncoding(line: line)
        }
        let bytes = try tokens.map { token in
            guard let digits = hexDigits(of: token, bareLength: 2), let byte = UInt8(digits, radix: 16) else {
                throw ParseError.invalidByte(line: line, token: String(token))
            }
            return byte
        }
        guard bytes.count.isMultiple(of: 4) else {
            throw ParseError.byteCountNotMultipleOfFour(line: line, count: bytes.count)
        }
        return bytes
    }

    private static func parseWords(in content: String, line: Int) throws -> [UInt32] {
        let tokens = tokens(in: content[...])
        guard !tokens.isEmpty else {
            throw ParseError.emptyEncoding(line: line)
        }
        return try tokens.map { token in
            guard let digits = hexDigits(of: token, bareLength: 8) else {
                throw ParseError.invalidWord(line: line, token: String(token))
            }
            guard let word = UInt32(digits, radix: 16) else {
                throw ParseError.wordOutOfRange(line: line, token: String(token))
            }
            return word
        }
    }

    private static func tokens(in list: Substring) -> [Substring] {
        list.split { $0 == "," || $0.isWhitespace }
    }

    /// The hex digits of a token: any number of them after `0x`, or exactly `bareLength` without it.
    ///
    /// The length rule keeps words such as `add` from being read as hex.
    private static func hexDigits(of token: Substring, bareLength: Int) -> Substring? {
        let digits: Substring
        if token.hasPrefix("0x") || token.hasPrefix("0X") {
            digits = token.dropFirst(2)
        } else if token.count == bareLength {
            digits = token
        } else {
            return nil
        }
        guard !digits.isEmpty, digits.allSatisfy({ $0.isASCII && $0.isHexDigit }) else {
            return nil
        }
        return digits
    }

    private static func hex(_ value: UInt32, digits: Int) -> String {
        let hex = String(value, radix: 16)
        return "0x" + String(repeating: "0", count: max(digits - hex.count, 0)) + hex
    }
}

extension LLVMEncodingConverter.ParseError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidByte(let line, let token):
            "Line \(line): “\(token)” isn't a valid byte."
        case .invalidWord(let line, let token):
            "Line \(line): “\(token)” isn't a 32-bit hex word."
        case .wordOutOfRange(let line, let token):
            "Line \(line): “\(token)” doesn't fit in 32 bits."
        case .byteCountNotMultipleOfFour(let line, let count):
            "Line \(line): expected a multiple of 4 bytes, found \(count)."
        case .missingClosingBracket(let line):
            "Line \(line): missing “]”."
        case .emptyEncoding(let line):
            "Line \(line): nothing to convert."
        }
    }
}
