import Foundation
import Observation

/// Application settings stored in UserDefaults
@MainActor
@Observable
final class AppSettings {
    static let shared = AppSettings(defaults: .standard)

    private enum Keys {
        static let remembersInput = "remembersInput"
        static let toolLayout = "toolLayout"
        /// Replaced by `toolLayout`; true showed the tools that are hidden by default
        static let enableExperimentalFeatures = "enableExperimentalFeatures"
    }

    @ObservationIgnored private let defaults: UserDefaults

    // MARK: - Input

    /// Whether tools keep their input and options after the app quits
    var remembersInput: Bool {
        didSet { defaults.set(remembersInput, forKey: Keys.remembersInput) }
    }

    // MARK: - Tools

    /// Which tools the sidebar and Tools menu list, and in what order
    var toolLayout: ToolLayout {
        didSet { saveToolLayout() }
    }

    /// The tools to list, in the order they were arranged
    var visibleTools: [ToolDescriptor] {
        toolLayout.visibleTools(ToolRegistry.descriptors)
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        remembersInput = defaults.object(forKey: Keys.remembersInput) as? Bool ?? true
        toolLayout = defaults.data(forKey: Keys.toolLayout)
            .flatMap { try? JSONDecoder().decode(ToolLayout.self, from: $0) } ?? ToolLayout()

        if defaults.object(forKey: Keys.enableExperimentalFeatures) != nil {
            if defaults.bool(forKey: Keys.enableExperimentalFeatures) {
                for tool in ToolRegistry.descriptors where tool.isHiddenByDefault {
                    toolLayout.visibility[tool.id] = true
                }
                saveToolLayout()
            }
            defaults.removeObject(forKey: Keys.enableExperimentalFeatures)
        }
    }

    private func saveToolLayout() {
        defaults.set(try? JSONEncoder().encode(toolLayout), forKey: Keys.toolLayout)
    }
}
