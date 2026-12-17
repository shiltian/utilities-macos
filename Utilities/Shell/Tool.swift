import SwiftUI

/// What the sidebar, search, and window title show for a tool
struct ToolDescriptor: Identifiable, Sendable {
    /// Identifies the tool in saved window state, so it must not change once released
    let id: String
    let title: LocalizedStringResource
    let systemImage: String
    /// Search terms besides the title
    var keywords: [String] = []
    /// Whether the tool starts out hidden, for tools few people need. Settings can show it.
    var isHiddenByDefault = false

    /// Whether the title or a keyword contains `query`, ignoring case
    func matches(_ query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        return query.isEmpty
            || String(localized: title).localizedCaseInsensitiveContains(query)
            || keywords.contains { $0.localizedCaseInsensitiveContains(query) }
    }
}

/// A tool in the sidebar. Each window creates a tool's model the first time it shows the tool
/// and keeps it, so input survives switching to other tools.
///
/// Tools that turn input text into output text should conform to `TextTransformTool` instead,
/// which supplies the model and view.
protocol Tool: SendableMetatype {
    associatedtype Model: AnyObject
    associatedtype Content: View

    static var descriptor: ToolDescriptor { get }

    @MainActor static func makeModel() -> Model
    @MainActor @ViewBuilder static func makeView(model: Model) -> Content
}
