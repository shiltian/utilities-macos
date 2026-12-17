/// Runs the conversions behind live output: off the main actor, after a short pause in typing
enum LiveConversion {
    /// How long typing has to pause before the output updates
    static let debounce = Duration.milliseconds(120)

    /// Runs `work` off the main actor after `delay`, or returns nil if the calling task is
    /// cancelled first.
    @concurrent
    static func run<Output: Sendable>(
        after delay: Duration,
        _ work: @Sendable () throws -> Output
    ) async -> Result<Output, any Error>? {
        if delay > .zero {
            do {
                try await Task.sleep(for: delay)
            } catch {
                return nil
            }
        }
        let result = Result(catching: work)
        return Task.isCancelled ? nil : result
    }
}
