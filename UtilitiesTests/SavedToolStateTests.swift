import Foundation
import Testing
@testable import Utilities

@MainActor
final class SavedToolStateTests {
    private let directory = FileManager.default.temporaryDirectory
        .appending(path: "SavedToolStateTests-\(UUID().uuidString)", directoryHint: .isDirectory)

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }

    private struct State: Codable, Equatable {
        var text: String
    }

    private func loadFromDisk(_ toolID: String) -> State? {
        SavedToolState(directory: directory).load(State.self, for: toolID)
    }

    @Test func loadsWhatWasSaved() {
        let savedState = SavedToolState(directory: directory)
        savedState.save(State(text: "hello"), for: "tool")
        savedState.writePendingChanges()

        #expect(loadFromDisk("tool") == State(text: "hello"))
        #expect(loadFromDisk("other") == nil)
    }

    @Test func writesOnItsOwnAfterTheDelay() async {
        let savedState = SavedToolState(directory: directory, delay: .zero)
        savedState.save(State(text: "hello"), for: "tool")
        await savedState.pendingWrite?.value

        #expect(loadFromDisk("tool") == State(text: "hello"))
    }

    @Test func loadsChangesThatAreStillWaiting() {
        let savedState = SavedToolState(directory: directory, delay: .seconds(60))
        savedState.save(State(text: "first"), for: "tool")
        savedState.save(State(text: "second"), for: "tool")

        #expect(savedState.load(State.self, for: "tool") == State(text: "second"))
        #expect(loadFromDisk("tool") == nil)
    }

    @Test func savesTheOtherToolsWhenOneCantBeSaved() {
        struct Unsavable: Encodable {
            func encode(to encoder: any Encoder) throws {
                throw EncodingError.invalidValue(self, .init(codingPath: [], debugDescription: "Can't be saved"))
            }
        }
        let savedState = SavedToolState(directory: directory)
        for index in 1...5 {
            savedState.save(Unsavable(), for: "unsavable-\(index)")
        }
        savedState.save(State(text: "hello"), for: "tool")
        savedState.writePendingChanges()

        #expect(loadFromDisk("tool") == State(text: "hello"))
    }

    @Test func savesNothingWhenTurnedOff() {
        let savedState = SavedToolState(directory: directory, isEnabled: { false })
        savedState.save(State(text: "hello"), for: "tool")
        savedState.writePendingChanges()

        #expect(loadFromDisk("tool") == nil)
    }

    @Test func removesEverything() {
        let savedState = SavedToolState(directory: directory, delay: .seconds(60))
        savedState.save(State(text: "written"), for: "one")
        savedState.writePendingChanges()
        savedState.save(State(text: "waiting"), for: "two")

        savedState.removeAll()
        savedState.writePendingChanges()

        #expect(loadFromDisk("one") == nil)
        #expect(loadFromDisk("two") == nil)
        #expect(!FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)))
    }
}
