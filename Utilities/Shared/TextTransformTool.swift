import SwiftUI

/// A tool that turns the text in its input pane into the text in its output pane as you type.
///
/// A conforming type describes only the conversion. `TextTransformView` supplies the panes,
/// the Paste, Sample, Clear, Copy, and Use as Input buttons, the options bar, and the error
/// display, and `TextTransformModel` runs the conversion off the main actor.
protocol TextTransformTool: Tool {
    /// The tool's settings, which are saved with its input
    associatedtype Options: Hashable & Sendable & Codable = NoOptions
    associatedtype OptionsView: View = EmptyView

    static var defaultOptions: Options { get }

    static func inputTitle(for options: Options) -> LocalizedStringResource
    static func outputTitle(for options: Options) -> LocalizedStringResource
    static func inputPlaceholder(for options: Options) -> LocalizedStringResource

    /// Text that shows what the tool does, loaded by the Sample button
    static func sample(for options: Options) -> String

    /// Converts the input. Runs off the main actor; a thrown error's description is shown in
    /// place of the output.
    static func transform(_ input: String, options: Options) throws -> String

    /// The options to switch to when Use as Input moves the output into the input. By default,
    /// the options stay the same.
    static func optionsForOutputAsInput(_ options: Options) -> Options

    /// Whether the output pane wraps long lines at its width, which it does by default. Return
    /// false when the output's line breaks are the point, so the pane scrolls sideways instead.
    static func wrapsOutputLines(for options: Options) -> Bool

    /// Controls for the options, shown in a bar above the panes
    @MainActor @ViewBuilder static func optionsView(_ options: Binding<Options>) -> OptionsView
}

/// The options of a tool that has none
struct NoOptions: Hashable, Sendable, Codable {}

extension TextTransformTool {
    @MainActor static func makeModel() -> TextTransformModel<Self> {
        TextTransformModel(savedState: .shared)
    }

    @MainActor static func makeView(model: TextTransformModel<Self>) -> TextTransformView<Self> {
        TextTransformView(model: model)
    }

    static func inputTitle(for options: Options) -> LocalizedStringResource {
        "Input"
    }

    static func outputTitle(for options: Options) -> LocalizedStringResource {
        "Output"
    }

    static func inputPlaceholder(for options: Options) -> LocalizedStringResource {
        "Enter or paste text"
    }

    static func optionsForOutputAsInput(_ options: Options) -> Options {
        options
    }

    static func wrapsOutputLines(for options: Options) -> Bool {
        true
    }
}

extension TextTransformTool where Options == NoOptions {
    static var defaultOptions: NoOptions {
        NoOptions()
    }
}

extension TextTransformTool where OptionsView == EmptyView {
    @MainActor static func optionsView(_ options: Binding<Options>) -> EmptyView {
        EmptyView()
    }
}
