import Foundation
import Testing
@testable import Utilities

@MainActor
struct TextTransformModelTests {

    @Test func convertsInputAsYouType() async {
        let model = TextTransformModel<NormalizeTextTool>(debounce: .zero)
        model.input = "“quoted” — text…"
        await model.pendingConversion?.value
        #expect(model.output == "\"quoted\" -- text...")
        #expect(model.errorMessage == nil)
    }

    @Test func reconvertsWhenOptionsChange() async {
        let model = TextTransformModel<TextWrapTool>(debounce: .zero)
        model.options.lineWidth = 10
        model.input = "one two three four"
        await model.pendingConversion?.value
        #expect(model.output == "one two\nthree four")

        model.options.mode = .unwrap
        await model.pendingConversion?.value
        #expect(model.output == "one two three four")
    }

    @Test func showsErrorInsteadOfOutput() async {
        let model = TextTransformModel<LLVMEncodingTool>(debounce: .zero)
        model.input = "0x01,0x05,0x0a,0x06"
        await model.pendingConversion?.value
        #expect(model.output == "0x060a0501")

        model.input = "0x01,0xZZ,0x02,0x03"
        await model.pendingConversion?.value
        #expect(model.output.isEmpty)
        #expect(model.errorMessage == "Line 1: “0xZZ” isn't a valid byte.")

        model.input = "0x01,0x05,0x0a,0x06"
        await model.pendingConversion?.value
        #expect(model.output == "0x060a0501")
        #expect(model.errorMessage == nil)
    }

    @Test func useAsInputReversesTheConversion() async {
        let model = TextTransformModel<LLVMEncodingTool>(debounce: .zero)
        model.input = "0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00"
        await model.pendingConversion?.value

        model.useOutputAsInput()
        #expect(model.options == .sp3ToLlvmMc)
        #expect(model.input == "0x65fffeff 0x0000fe0b")
        await model.pendingConversion?.value
        #expect(model.output == "0xff,0xfe,0xff,0x65,0x0b,0xfe,0x00,0x00")
    }

    @Test func restoresInputAndOptions() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let savedState = SavedToolState(directory: directory)
        let model = TextTransformModel<TextWrapTool>(debounce: .zero, savedState: savedState)
        model.options.mode = .unwrap
        model.input = "one\ntwo"
        savedState.writePendingChanges()

        let restored = TextTransformModel<TextWrapTool>(debounce: .zero, savedState: SavedToolState(directory: directory))
        #expect(restored.input == "one\ntwo")
        #expect(restored.options.mode == .unwrap)
        await restored.pendingConversion?.value
        #expect(restored.output == "one two")
    }

    @Test func restoresInputWhenTheSavedOptionsNoLongerDecode() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(#"{"input": "kept", "options": {"removedOption": 1}}"#.utf8)
            .write(to: directory.appending(path: "\(TextWrapTool.descriptor.id).json"))

        let restored = TextTransformModel<TextWrapTool>(debounce: .zero, savedState: SavedToolState(directory: directory))
        #expect(restored.input == "kept")
        #expect(restored.options == TextWrapTool.defaultOptions)
    }

    @Test func buttonsDontWaitForTypingToPause() async {
        // Far apart, so tests that keep the main actor busy can't make the conversion look late.
        let model = TextTransformModel<NormalizeTextTool>(debounce: .seconds(30))
        model.input = "typed"
        let typing = model.pendingConversion

        model.loadSample()
        #expect(typing?.isCancelled == true)

        let start = ContinuousClock.now
        await model.pendingConversion?.value
        #expect(ContinuousClock.now - start < .seconds(10))
        #expect(model.output.hasPrefix("\"Smart quotes\""))
    }
}
