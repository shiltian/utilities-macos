import SwiftUI

struct SidebarView: View {
    @Binding var selection: String
    @State private var searchText = ""

    private var settings: AppSettings { AppSettings.shared }

    var body: some View {
        List(selection: listSelection) {
            ForEach(visibleTools) { tool in
                Label {
                    Text(tool.title)
                } icon: {
                    Image(systemName: tool.systemImage)
                }
                .tag(tool.id)
            }
        }
        .listStyle(.sidebar)
        .searchable(text: $searchText, placement: .sidebar, prompt: "Search")
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                Divider()
                Button {
                    sendFeedback()
                } label: {
                    Label("Send Feedback", systemImage: "envelope")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderless)
                .controlSize(.small)

                Text("Utilities \(appVersion) (\(buildNumber))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
    }

    private var visibleTools: [ToolDescriptor] {
        ToolRegistry.descriptors(includingExperimental: settings.enableExperimentalFeatures)
            .filter { $0.matches(searchText) }
    }

    /// Ignores deselection, such as a click below the last row, so a tool always stays selected
    private var listSelection: Binding<String?> {
        Binding {
            selection
        } set: { id in
            if let id {
                selection = id
            }
        }
    }

    private func sendFeedback() {
        if let url = URL(string: "mailto:utilities-feedback@tianshilei.me?subject=Utilities%20Feedback") {
            NSWorkspace.shared.open(url)
        }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    }
}

#Preview {
    SidebarView(selection: .constant(MarkdownPreviewTool.descriptor.id))
        .frame(width: 220)
}
