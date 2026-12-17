import AppKit
import Observation

/// The input, options, and live output of a text transform tool in one window
@MainActor
@Observable
final class TextTransformModel<Tool: TextTransformTool> {
    var input = "" {
        didSet {
            convert(after: debounce)
            save()
        }
    }

    var options = Tool.defaultOptions {
        didSet {
            convert(after: .zero)
            save()
        }
    }

    private(set) var output = ""

    /// Why the input couldn't be converted; `output` is empty while this is set
    private(set) var errorMessage: String?

    /// The conversion that will update `output`, if one is in flight
    @ObservationIgnored private(set) var pendingConversion: Task<Void, Never>?

    private let debounce: Duration
    @ObservationIgnored private let savedState: SavedToolState?

    /// Creates a model that starts with the input and options in `savedState`, and saves them
    /// there as they change
    init(debounce: Duration = LiveConversion.debounce, savedState: SavedToolState? = nil) {
        self.debounce = debounce
        self.savedState = savedState
        if let saved = savedState?.load(SavedInput.self, for: Tool.descriptor.id) {
            input = saved.input
            options = saved.options ?? Tool.defaultOptions
            convert(after: .zero)
        }
    }

    // MARK: - Actions

    func paste(_ strings: [String]) {
        input = strings.joined(separator: "\n")
        convert(after: .zero)
    }

    func loadSample() {
        input = Tool.sample(for: options)
        convert(after: .zero)
    }

    func clear() {
        input = ""
        convert(after: .zero)
    }

    func copyOutput() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(output, forType: .string)
    }

    func useOutputAsInput() {
        let output = output
        options = Tool.optionsForOutputAsInput(options)
        input = output
        convert(after: .zero)
    }

    // MARK: - Saving

    /// What `SavedToolState` keeps for the tool
    private struct SavedInput: Codable {
        var input: String
        /// Nil when the saved options no longer decode, as after an update changes them, so
        /// the input still comes back
        var options: Tool.Options?

        init(input: String, options: Tool.Options) {
            self.input = input
            self.options = options
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            input = try container.decode(String.self, forKey: .input)
            options = try? container.decode(Tool.Options.self, forKey: .options)
        }
    }

    private func save() {
        savedState?.save(SavedInput(input: input, options: options), for: Tool.descriptor.id)
    }

    // MARK: - Conversion

    private func convert(after delay: Duration) {
        pendingConversion?.cancel()
        let input = input
        let options = options
        pendingConversion = Task {
            guard let result = await LiveConversion.run(after: delay, { try Tool.transform(input, options: options) }),
                  !Task.isCancelled else { return }
            switch result {
            case .success(let text):
                output = text
                errorMessage = nil
            case .failure(let error):
                output = ""
                errorMessage = error.localizedDescription
            }
        }
    }
}
