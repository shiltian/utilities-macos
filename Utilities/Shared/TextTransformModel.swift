import AppKit
import Observation

/// The input, options, and live output of a text transform tool in one window
@MainActor
@Observable
final class TextTransformModel<Tool: TextTransformTool> {
    var input = "" {
        didSet { convert(after: debounce) }
    }

    var options = Tool.defaultOptions {
        didSet { convert(after: .zero) }
    }

    private(set) var output = ""

    /// Why the input couldn't be converted; `output` is empty while this is set
    private(set) var errorMessage: String?

    /// The conversion that will update `output`, if one is in flight
    @ObservationIgnored private(set) var pendingConversion: Task<Void, Never>?

    private let debounce: Duration

    init(debounce: Duration = LiveConversion.debounce) {
        self.debounce = debounce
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
