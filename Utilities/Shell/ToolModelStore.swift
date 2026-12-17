/// The models of the tools a window has shown, so each tool keeps its input while you use others
@MainActor
final class ToolModelStore {
    private var models: [String: AnyObject] = [:]

    func model<T: Tool>(for tool: T.Type) -> T.Model {
        let id = T.descriptor.id
        if let model = models[id] as? T.Model {
            return model
        }
        let model = T.makeModel()
        models[id] = model
        return model
    }
}
