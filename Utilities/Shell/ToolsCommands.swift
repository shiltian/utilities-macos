import SwiftUI

extension FocusedValues {
    /// The tool that the focused window shows
    @Entry var selectedToolID: Binding<String>?
}

/// The Tools menu, which switches the focused window to a tool
struct ToolsCommands: Commands {
    let settings: AppSettings

    @FocusedBinding(\.selectedToolID) private var selectedToolID

    var body: some Commands {
        CommandMenu("Tools") {
            ForEach(Array(settings.visibleTools.enumerated()), id: \.element.id) { index, tool in
                Toggle(isOn: isSelected(tool, at: index)) {
                    Label {
                        Text(tool.title)
                    } icon: {
                        Image(systemName: tool.systemImage)
                    }
                }
                .keyboardShortcut(Self.shortcut(forToolAt: index))
                .disabled(selectedToolID == nil)
            }
        }
    }

    /// ⌘1 to ⌘9 for the first nine tools in the sidebar's order
    nonisolated static func shortcut(forToolAt index: Int) -> KeyboardShortcut? {
        guard index < 9 else { return nil }
        return KeyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: .command)
    }

    private func isSelected(_ tool: ToolDescriptor, at index: Int) -> Binding<Bool> {
        Binding {
            selectedToolID == tool.id
        } set: { _ in
            // SwiftUI updates the menu's items only when the menu opens, so after the tools are
            // rearranged, a shortcut can reach an item made for the old order. ⌘N always means
            // the tool that's Nth now, and choosing the selected tool keeps it selected.
            let tools = settings.visibleTools
            if tools.indices.contains(index) {
                selectedToolID = tools[index].id
            }
        }
    }
}
