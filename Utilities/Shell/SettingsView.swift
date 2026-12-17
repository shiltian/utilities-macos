import SwiftUI

struct SettingsView: View {
    @State private var settings = AppSettings.shared

    var body: some View {
        TabView {
            GeneralSettingsTab(settings: settings)
                .tabItem {
                    Label("General", systemImage: "gear")
                }
            ToolsSettingsTab(settings: settings)
                .tabItem {
                    Label("Tools", systemImage: "wrench.and.screwdriver")
                }
        }
        .frame(width: 450)
    }
}

// MARK: - General Settings Tab

/// Settings that apply to every tool
struct GeneralSettingsTab: View {
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            Toggle(isOn: $settings.remembersInput) {
                Text("Remember input after quitting")
                Text("Each tool keeps its input and options. Turning this off deletes the saved input.")
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(height: 100)
        .onChange(of: settings.remembersInput) { _, remembersInput in
            if !remembersInput {
                SavedToolState.shared.removeAll()
            }
        }
    }
}

// MARK: - Tools Settings Tab

/// Shows, hides, and reorders the tools in the sidebar and Tools menu
struct ToolsSettingsTab: View {
    @Bindable var settings: AppSettings

    private var tools: [ToolDescriptor] {
        settings.toolLayout.arranged(ToolRegistry.descriptors)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            List {
                ForEach(tools) { tool in
                    Toggle(isOn: isShown(tool)) {
                        Label {
                            Text(tool.title)
                        } icon: {
                            Image(systemName: tool.systemImage)
                                .frame(width: 20)
                        }
                    }
                    // Keep at least one tool in the sidebar.
                    .disabled(settings.visibleTools.map(\.id) == [tool.id])
                }
                .onMove { source, destination in
                    settings.toolLayout.move(fromOffsets: source, toOffset: destination, in: ToolRegistry.descriptors)
                }
            }
            .listStyle(.bordered)
            .frame(height: 180)

            HStack(alignment: .firstTextBaseline) {
                Text("Drag tools to change their order. The first nine open with ⌘1 to ⌘9.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Restore Defaults") {
                    settings.toolLayout = ToolLayout()
                }
                .disabled(settings.toolLayout == ToolLayout())
            }
        }
        .padding(20)
    }

    private func isShown(_ tool: ToolDescriptor) -> Binding<Bool> {
        Binding {
            settings.toolLayout.isVisible(tool)
        } set: { isShown in
            settings.toolLayout.visibility[tool.id] = isShown
        }
    }
}

#Preview {
    SettingsView()
}
