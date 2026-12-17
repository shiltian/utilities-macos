import SwiftUI

/// The height of pane headers and the options bar, which keeps the two panes' editors aligned
private let barHeight: CGFloat = 40

/// One side of a tool: a title and buttons above the pane's content
struct ToolPane<Actions: View, Content: View>: View {
    private let title: LocalizedStringResource
    private let actions: Actions
    private let content: Content

    init(
        _ title: LocalizedStringResource,
        @ViewBuilder actions: () -> Actions,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.actions = actions()
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 8)

                actions
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .padding(.horizontal)
            .frame(height: barHeight)
            .background(.bar)

            Divider()

            content
        }
        .background(Color(nsColor: .textBackgroundColor))
    }
}

/// A strip above a tool's panes that holds the tool's options
struct OptionsBar<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 16) {
            content
            Spacer(minLength: 0)
        }
        .controlSize(.small)
        .padding(.horizontal)
        .frame(height: barHeight)
        .background(.bar)
    }
}

/// Explains why the output couldn't be produced
struct ErrorBar: View {
    let message: String

    var body: some View {
        VStack(spacing: 0) {
            Divider()

            Label(message, systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
                .font(.callout)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
        }
    }
}
