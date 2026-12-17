import SwiftUI
import UtilitiesCore

/// Wraps long lines at a line width, or joins hard-wrapped lines back into paragraphs
enum TextWrapTool: TextTransformTool {
    struct Options: Hashable, Sendable, Codable {
        enum Mode: Hashable, Sendable, Codable {
            case wrap, unwrap
        }

        var mode = Mode.wrap
        var lineWidth = TextWrapConverter.defaultLineWidth
    }

    static let descriptor = ToolDescriptor(
        id: "text-wrap",
        title: "Text Wrap / Unwrap",
        systemImage: "text.alignleft",
        keywords: ["reflow", "line width", "column", "hard wrap", "paragraph", "join lines"]
    )

    static let defaultOptions = Options()

    static func inputPlaceholder(for options: Options) -> LocalizedStringResource {
        switch options.mode {
        case .wrap: "Enter or paste text to wrap"
        case .unwrap: "Enter or paste hard-wrapped text to join into paragraphs"
        }
    }

    static func sample(for options: Options) -> String {
        switch options.mode {
        case .wrap: wrapSample
        case .unwrap: unwrapSample
        }
    }

    static func transform(_ input: String, options: Options) -> String {
        switch options.mode {
        case .wrap: TextWrapConverter.wrap(input, lineWidth: options.lineWidth)
        case .unwrap: TextWrapConverter.unwrap(input)
        }
    }

    static func wrapsOutputLines(for options: Options) -> Bool {
        options.mode == .unwrap
    }

    @ViewBuilder
    static func optionsView(_ options: Binding<Options>) -> some View {
        Picker("Mode", selection: options.mode) {
            Text("Wrap").tag(Options.Mode.wrap)
            Text("Unwrap").tag(Options.Mode.unwrap)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()

        if options.wrappedValue.mode == .wrap {
            LabeledContent("Line width") {
                HStack(spacing: 4) {
                    TextField("Line width", value: options.lineWidth, format: .number)
                        .labelsHidden()
                        .multilineTextAlignment(.trailing)
                        .frame(width: 44)
                    Stepper("Line width", value: options.lineWidth, in: 1...999)
                        .labelsHidden()
                }
            }
            .fixedSize()
        }
    }

    private static let wrapSample = """
    Wrap breaks long lines at the line width without splitting words, which is handy for commit messages, code comments, and plain-text email.

        An indented line keeps its indentation on every line that wrapping creates, so nested text stays nested.

    Lines that already fit, like this one, are left alone.
    """

    private static let unwrapSample = """
    Unwrap joins the hard-wrapped lines of each paragraph,
    which helps with text copied from an email, a man page,
    or a commit message wrapped at 72 columns.

    ## Headings, lists, and code keep their own lines

    - Each list item starts a new line, and its wrapped
      lines are joined.
    - Another item.

    > Quoted lines are joined under a single
    > quote marker.

    ```swift
    let code = "stays exactly as written"
    ```
    """
}

#Preview {
    TextWrapTool.makeView(model: TextWrapTool.makeModel())
        .frame(width: 1000, height: 600)
}
