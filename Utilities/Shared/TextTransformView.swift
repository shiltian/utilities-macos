import SwiftUI

/// The options bar, input pane, and output pane of a text transform tool
struct TextTransformView<Tool: TextTransformTool>: View {
    @Bindable var model: TextTransformModel<Tool>

    var body: some View {
        VStack(spacing: 0) {
            if Tool.OptionsView.self != EmptyView.self {
                OptionsBar {
                    Tool.optionsView($model.options)
                }

                Divider()
            }

            HSplitView {
                ToolPane(Tool.inputTitle(for: model.options)) {
                    PasteButton(payloadType: String.self) { strings in
                        model.paste(strings)
                    }
                    .labelStyle(.titleOnly)
                    Button("Sample") {
                        model.loadSample()
                    }
                    Button("Clear") {
                        model.clear()
                    }
                } content: {
                    CodeEditor(text: $model.input, placeholder: String(localized: Tool.inputPlaceholder(for: model.options)))
                }
                .frame(minWidth: 300)

                ToolPane(Tool.outputTitle(for: model.options)) {
                    Button("Copy") {
                        model.copyOutput()
                    }
                    .disabled(model.output.isEmpty)
                    Button("Use as Input") {
                        model.useOutputAsInput()
                    }
                    .disabled(model.output.isEmpty)
                } content: {
                    VStack(spacing: 0) {
                        CodeEditor(
                            text: .constant(model.output),
                            placeholder: "The result appears here as you type",
                            isEditable: false,
                            wrapsLines: Tool.wrapsOutputLines(for: model.options)
                        )

                        if let message = model.errorMessage {
                            ErrorBar(message: message)
                        }
                    }
                }
                .frame(minWidth: 300)
            }
        }
    }
}
