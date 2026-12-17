import SwiftUI

/// Renders Markdown as a preview, HTML, or rich text for Outlook
enum MarkdownPreviewTool: Tool {
    static let descriptor = ToolDescriptor(
        id: "markdown-preview",
        title: "Markdown Preview",
        systemImage: "doc.richtext",
        keywords: ["md", "html", "gfm", "outlook", "rich text"]
    )

    static func makeModel() -> MarkdownPreviewModel {
        MarkdownPreviewModel(savedState: .shared)
    }

    static func makeView(model: MarkdownPreviewModel) -> MarkdownPreviewView {
        MarkdownPreviewView(model: model)
    }

    /// Sample markdown text for demonstration
    static let sample = """
    # Heading 1

    Paragraphs are separated by a blank line.

    2nd paragraph. *Italic*, **bold**, `monospace`. Itemized lists look like:

    * this one
    * that one
    * the other one

    Note that --- not considering the asterisk --- the actual text content starts at 3-columns in.

    > Block quotes are
    > written like so.
    >
    > They can span multiple paragraphs,
    > if you like.

    With `smartyPants` set to true in the markdown module configuration, you can format your content smartly:

    - Use 3 dashes `---` for an em-dash. (e.g. Note --- Its a cool day)
    - Use 2 dashes `--` for an en-dash or ranges (e.g. "It's all in chapters 12--14").
    - Three dots `...` will be converted to an ellipsis. (e.g. He goes on and on ...)
    - Straight quotes ( `"` and `'` ) will be converted to "curly double" and 'curly single'
    - Backticks-style quotes (`like this`) will be shown as curly entities as well

    ## Heading 2

    Here is a numbered list:

    1. first item
    2. second item
    3. third item

    ### Heading 3

    Here's a code sample:

    ```swift
    func greet(name: String) -> String {
        return "Hello, \\(name)!"
    }
    ```

    And inline code: `let x = 42`

    #### Links and Images

    [Link to Apple](https://apple.com)

    ---

    That's all folks!
    """
}
