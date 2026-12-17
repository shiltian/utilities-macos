# Utilities

[![CI](https://github.com/shiltian/utilities-macos/actions/workflows/ci.yml/badge.svg)](https://github.com/shiltian/utilities-macos/actions/workflows/ci.yml)

A native macOS app for small developer tools, built with SwiftUI.

## Tools

- **Markdown Preview**: renders GitHub Flavored Markdown as a live preview, raw HTML, or HTML with CSS, and copies rich text that pastes cleanly into Outlook. The preview doesn't run scripts or load remote images; Open in Browser shows the page in full.
- **Text Wrap / Unwrap**: wraps text to a column width, or joins hard-wrapped paragraphs back into single lines while keeping lists, headings, tables, quotes, and code blocks intact.
- **Normalize Text**: replaces smart quotes, dashes, ellipses, and special spaces with ASCII, and removes invisible characters.
- **LLVM MC and SP3 Converter**: converts AMDGPU instruction encodings between LLVM MC byte lists and SP3 dwords. It's hidden at first; show it in Settings.

Switch tools in the sidebar or from the Tools menu, where ⌘1 to ⌘9 open the first nine. Settings shows, hides, and reorders tools. Each tool keeps its input and options after Utilities quits, unless you turn that off in Settings.

## Requirements

- macOS 26 or later
- Xcode 26 or later to build from source

## Installation

### Direct Download

Download the latest release from the [Releases](https://github.com/shiltian/utilities-macos/releases) page.

### Build from Source

```bash
open Utilities.xcodeproj
```

Then build and run (⌘R). Xcode fetches the Swift package dependencies the first time.

Builds are signed to run locally, so you don't need an Apple Developer account. To sign with your own team instead, create `Configs/Signing.local.xcconfig`, which Git ignores:

```
DEVELOPMENT_TEAM = <your team ID>
CODE_SIGN_IDENTITY = Apple Development
```

## Development

The conversion logic lives in a local Swift package, `Packages/UtilitiesCore`, which has no UI code and builds and tests on its own. The app target holds the SwiftUI and AppKit code.

```
Packages/UtilitiesCore/   Converters (Markdown, text wrap, normalize, LLVM encodings) and their tests
Utilities/Shell/          App window, sidebar, tool registry, settings, and About
Utilities/Shared/         The code editor, panes, and input/output layout that tools share
Utilities/Tools/<Name>/   One folder per tool
UtilitiesTests/           Tests that need AppKit or the app, hosted in the app
```

The project uses folders that Xcode keeps in sync with the file system, so new files are picked up without editing the project.

### Adding a Tool

A tool that turns input text into output text takes one file. Add a type that conforms to `TextTransformTool` in `Utilities/Tools/<Name>/`, then list it in `ToolRegistry.tools`. The shared layout supplies the input and output panes, the Paste, Sample, Clear, Copy, and Use as Input buttons, and conversion as you type, off the main thread:

```swift
import Foundation

enum Base64EncodeTool: TextTransformTool {
    static let descriptor = ToolDescriptor(
        id: "base64-encode",
        title: "Base64 Encode",
        systemImage: "number",
        keywords: ["base64", "encode"]
    )

    static func sample(for options: NoOptions) -> String {
        "Hello, world!"
    }

    static func transform(_ input: String, options: NoOptions) throws -> String {
        Data(input.utf8).base64EncodedString()
    }
}
```

A thrown error's description appears in place of the output. A tool with settings declares a `Codable` `Options` type, which is saved with the input, and an `optionsView`, like `TextWrapTool` and `LLVMEncodingTool`. A tool that needs its own layout conforms to `Tool` and supplies a model and view, like `MarkdownPreviewTool`.

Don't change a tool's `id` once it's released, because windows, settings, and saved input refer to tools by ID. A tool that few people need can set `isHiddenByDefault` in its descriptor. Conversion logic that doesn't need AppKit belongs in `UtilitiesCore`, with tests.

⌘U runs both test bundles. From the command line, `xcodebuild` runs everything and `swift test` runs only the core package, which is faster:

```bash
xcodebuild test -project Utilities.xcodeproj -scheme Utilities
swift test --package-path Packages/UtilitiesCore
```

CI runs the same tests and a Release build for every push to `main` and every pull request; see `.github/workflows/ci.yml`.

Dependency versions are pinned in `Utilities.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`, and CI builds only those versions. To update them, choose File > Packages > Update to Latest Package Versions in Xcode, then commit the changed file.

## Releasing

`scripts/release.sh` builds the app for Apple silicon and Intel, signs it with your Developer ID, has Apple notarize it, and zips it for the Releases page. Before the first release:

1. Set `DEVELOPMENT_TEAM` in `Configs/Signing.local.xcconfig`, as in [Build from Source](#build-from-source).
2. Install a Developer ID Application certificate for that team, in Xcode > Settings > Accounts > Manage Certificates.
3. Save your notarization credentials in the keychain, with an app-specific password from [account.apple.com](https://account.apple.com):

   ```bash
   xcrun notarytool store-credentials Utilities --apple-id <Apple ID> --team-id <team ID>
   ```

For each release, raise the Version and Build in the Utilities target's General settings, commit, and run the script. It writes `build/release/<version>/Utilities-<version>.zip` and prints the zip's SHA-256. Keep the `Utilities.xcarchive` next to it, because it has the debug symbols for crash reports from that version. `--skip-notarization` tries the build and signing without notarizing, but Gatekeeper blocks that build on other Macs.

## License

MIT License - see [LICENSE](LICENSE) for details.
