import Testing
import UtilitiesCore

struct LLVMEncodingConverterTests {

    // MARK: - Conversion

    @Test func convertsLlvmMcToSp3() throws {
        #expect(try LLVMEncodingConverter.llvmMcToSp3("0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00") == "0x65fffeff 0x0000fe0b")
    }

    @Test func convertsSp3ToLlvmMc() throws {
        #expect(try LLVMEncodingConverter.sp3ToLlvmMc("0x65fffeff 0x0000fe0b") == "0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00")
    }

    @Test func readsBracketedByteLists() throws {
        #expect(try LLVMEncodingConverter.llvmMcToSp3("[0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00]") == "0x65fffeff 0x0000fe0b")
    }

    @Test func readsEncodingFromShowEncodingOutput() throws {
        let output = """
            v_add_f32_e32 v5, v1, v2 ; encoding: [0x01,0x05,0x0a,0x06]
            s_mov_b64 s[0:1], s[2:3] ; encoding: [0x02,0x01,0x80,0xbe]
            """
        #expect(try LLVMEncodingConverter.llvmMcToSp3(output) == "0x060a0501\n0xbe800102")
    }

    @Test func acceptsWhitespaceSeparators() throws {
        #expect(try LLVMEncodingConverter.llvmMcToSp3("0x01\t0x05 0x0a, 0x06") == "0x060a0501")
        #expect(try LLVMEncodingConverter.sp3ToLlvmMc("0x060a0501\t0x65fffeff") == "0x01,0x05,0x0a,0x06,0xff,0xfe,0xff,0x65")
    }

    @Test func splitsWindowsLineEndings() throws {
        #expect(try LLVMEncodingConverter.llvmMcToSp3("0x01,0x05,0x0a,0x06\r\n0xff,0xfe,0xff,0x65") == "0x060a0501\n0x65fffeff")
        #expect(try LLVMEncodingConverter.sp3ToLlvmMc("0x060a0501\r\n0x65fffeff") == "0x01,0x05,0x0a,0x06\n0xff,0xfe,0xff,0x65")
    }

    @Test func copiesBlankAndCommentLines() throws {
        let input = "// GFX10\n\n# note\n; asm\n0x01,0x05,0x0a,0x06"
        #expect(try LLVMEncodingConverter.llvmMcToSp3(input) == "// GFX10\n\n# note\n; asm\n0x060a0501")
    }

    @Test func acceptsBareAndUppercaseHex() throws {
        #expect(try LLVMEncodingConverter.llvmMcToSp3("ff fe ff 65") == "0x65fffeff")
        #expect(try LLVMEncodingConverter.llvmMcToSp3("0XFF,0XFE,0XFF,0X65") == "0x65fffeff")
        #expect(try LLVMEncodingConverter.sp3ToLlvmMc("060A0501 0x65FFFEFF") == "0x01,0x05,0x0a,0x06,0xff,0xfe,0xff,0x65")
    }

    @Test func roundTrips() throws {
        let bytes = "0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00"
        #expect(try LLVMEncodingConverter.sp3ToLlvmMc(LLVMEncodingConverter.llvmMcToSp3(bytes)) == bytes)
    }

    // MARK: - Errors

    @Test func rejectsInvalidByteInsteadOfDroppingIt() {
        #expect(throws: LLVMEncodingConverter.ParseError.invalidByte(line: 1, token: "0xZZ")) {
            try LLVMEncodingConverter.llvmMcToSp3("0x01,0xZZ,0x02,0x03,0x04")
        }
    }

    @Test(arguments: ["0x100", "0x+f", "0x", "A", "abc"])
    func rejectsInvalidBytes(token: String) {
        #expect(throws: LLVMEncodingConverter.ParseError.invalidByte(line: 1, token: token)) {
            try LLVMEncodingConverter.llvmMcToSp3("0x01,0x02,0x03,\(token)")
        }
    }

    @Test func rejectsPartialWords() {
        #expect(throws: LLVMEncodingConverter.ParseError.byteCountNotMultipleOfFour(line: 2, count: 2)) {
            try LLVMEncodingConverter.llvmMcToSp3("0x01,0x05,0x0a,0x06\n0x01,0x02")
        }
    }

    @Test func rejectsWordsThatAreNotHex() {
        #expect(throws: LLVMEncodingConverter.ParseError.invalidWord(line: 1, token: "add")) {
            try LLVMEncodingConverter.sp3ToLlvmMc("add 0x12345678")
        }
    }

    @Test func rejectsWordsWiderThan32Bits() {
        #expect(throws: LLVMEncodingConverter.ParseError.wordOutOfRange(line: 1, token: "0x123456789")) {
            try LLVMEncodingConverter.sp3ToLlvmMc("0x123456789 0x00000001")
        }
    }

    @Test func rejectsUnclosedBracket() {
        #expect(throws: LLVMEncodingConverter.ParseError.missingClosingBracket(line: 1)) {
            try LLVMEncodingConverter.llvmMcToSp3("[0x01,0x05,0x0a,0x06")
        }
    }

    @Test func rejectsEmptyList() {
        #expect(throws: LLVMEncodingConverter.ParseError.emptyEncoding(line: 1)) {
            try LLVMEncodingConverter.llvmMcToSp3("[]")
        }
    }

    @Test func describesErrorsWithLineAndToken() {
        let error = LLVMEncodingConverter.ParseError.invalidByte(line: 3, token: "0xZZ")
        #expect(error.localizedDescription == "Line 3: “0xZZ” isn't a valid byte.")
    }
}
