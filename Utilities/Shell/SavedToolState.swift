import Foundation
import os

/// Keeps each tool's input and options on disk, so they're back after Utilities quits and opens
/// again.
///
/// Changes are written a moment after they're made, so typing doesn't write on every keystroke,
/// and `writePendingChanges()` writes the rest when the app quits.
@MainActor
final class SavedToolState {
    static let shared = SavedToolState(
        directory: .applicationSupportDirectory
            .appending(path: Bundle.main.bundleIdentifier ?? "Utilities", directoryHint: .isDirectory)
            .appending(path: "Saved Input", directoryHint: .isDirectory),
        isEnabled: { AppSettings.shared.remembersInput }
    )

    /// The write that will save the pending changes, if one is waiting
    private(set) var pendingWrite: Task<Void, Never>?

    private var pendingChanges: [String: any Encodable] = [:]
    private let directory: URL
    private let delay: Duration
    private let isEnabled: @MainActor () -> Bool

    init(directory: URL, delay: Duration = .seconds(1), isEnabled: @escaping @MainActor () -> Bool = { true }) {
        self.directory = directory
        self.delay = delay
        self.isEnabled = isEnabled
    }

    /// The state saved for a tool, or nil if there's none or it can't be read
    func load<State: Decodable>(_ type: State.Type, for toolID: String) -> State? {
        guard isEnabled() else { return nil }
        if let state = pendingChanges[toolID] as? State {
            return state
        }
        guard let data = try? Data(contentsOf: fileURL(for: toolID)) else { return nil }
        do {
            return try JSONDecoder().decode(State.self, from: data)
        } catch {
            logger.error("Couldn't read the saved state of \(toolID, privacy: .public): \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    /// Saves a tool's state after a short delay
    func save(_ state: some Encodable, for toolID: String) {
        guard isEnabled() else { return }
        pendingChanges[toolID] = state
        guard pendingWrite == nil else { return }
        pendingWrite = Task {
            do {
                try await Task.sleep(for: delay)
            } catch {
                return
            }
            writePendingChanges()
        }
    }

    /// Writes the changes that are waiting for their delay to pass
    func writePendingChanges() {
        pendingWrite?.cancel()
        pendingWrite = nil
        let changes = pendingChanges
        pendingChanges = [:]
        guard !changes.isEmpty else { return }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            logger.error("Couldn't create the folder for saved tool state: \(error.localizedDescription, privacy: .public)")
            return
        }
        for (toolID, state) in changes {
            do {
                try JSONEncoder().encode(state).write(to: fileURL(for: toolID), options: .atomic)
            } catch {
                logger.error("Couldn't save the state of \(toolID, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// Deletes everything saved, including changes that haven't been written yet
    func removeAll() {
        pendingWrite?.cancel()
        pendingWrite = nil
        pendingChanges = [:]
        guard FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) else { return }
        do {
            try FileManager.default.removeItem(at: directory)
        } catch {
            logger.error("Couldn't delete the saved tool state: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func fileURL(for toolID: String) -> URL {
        directory.appending(path: "\(toolID).json", directoryHint: .notDirectory)
    }
}

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Utilities", category: "SavedToolState")
