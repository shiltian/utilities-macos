import SwiftUI
import WebKit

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
        let html = model.renderedHTML ?? ""
        switch model.outputMode {
        case .preview, .outlookPreview:
            HTMLPreview(html: html)
        case .html, .htmlCSS:
            CodeEditor(text: .constant(html), isEditable: false)
        }
    }
}

// MARK: - HTML Preview

/// Shows an HTML document over the pane's background
struct HTMLPreview: NSViewRepresentable {
    let html: String

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.setValue(false, forKey: "drawsBackground")
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        guard html != context.coordinator.loadedHTML else { return }
        context.coordinator.loadedHTML = html
        webView.loadHTMLString(html, baseURL: nil)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var loadedHTML: String?
    }
}

#Preview {
    let model = MarkdownPreviewModel()
    model.loadSample()
    return MarkdownPreviewView(model: model)
        .frame(width: 1000, height: 600)
}
