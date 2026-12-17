import SwiftUI
import Testing
@testable import Utilities

struct ToolsCommandsTests {
    @Test func numbersTheFirstNineTools() {
        #expect(ToolsCommands.shortcut(forToolAt: 0) == KeyboardShortcut("1", modifiers: .command))
        #expect(ToolsCommands.shortcut(forToolAt: 8) == KeyboardShortcut("9", modifiers: .command))
        #expect(ToolsCommands.shortcut(forToolAt: 9) == nil)
    }
}
