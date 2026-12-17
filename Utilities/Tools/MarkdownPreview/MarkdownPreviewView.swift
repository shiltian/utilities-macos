import SwiftUI

struct MarkdownPreviewView: View {
    @Bindable var model: MarkdownPreviewModel

    var body: some View {
        HSplitView {
            ToolPane("Input") {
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
                CodeEditor(text: $model.input, placeholder: "Enter or paste Markdown")
            }
            .frame(minWidth: 300)

            ToolPane("Output") {
                outputAction

                Picker("Output", selection: $model.outputMode) {
                    ForEach(MarkdownOutputMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .fixedSize()
            } content: {
                output
            }
            .frame(minWidth: 300)
        }
    }

    @ViewBuilder
    private var outputAction: some View {
        switch model.outputMode {
        case .preview:
            Button("Open in Browser") {
                model.openInBrowser()
            }
        case .outlookPreview:
            Button("Copy for Outlook") {
                model.copyForOutlook()
            }
        case .html, .htmlCSS:
            Button("Copy") {
                model.copyHTML()
            }
        }
    }

    @ViewBuilder
    private var output: some View {
        switch model.outputMode {
        case .preview, .outlookPreview:
            HTMLPreview(html: model.renderedHTML)
        case .html, .htmlCSS:
            CodeEditor(text: .constant(model.renderedHTML ?? ""), isEditable: false)
        }
    }
}

#Preview {
    let model = MarkdownPreviewModel()
    model.loadSample()
    return MarkdownPreviewView(model: model)
        .frame(width: 1000, height: 600)
}
