# Demark example

The example converts pasted HTML or a web page on demand. Select Turndown or html-to-md, choose a list marker and press **Convert**. Only Turndown uses the heading and code block settings.

## Run

Open `DemarkExample.xcodeproj` and select `DemarkExample-macOS` or `DemarkExample-iOS`. Choose a Mac or an iOS simulator, then press ⌘R. The deployment targets are macOS 14 and iOS 16. Both require a Swift 6 toolchain.

To build the macOS example from the repository root, run `swift build --package-path Example`. Use `./run-example.sh --help` for usage or `--version` for the package version. Neither option launches the app. An empty optional selector field requests the full page.

On macOS, ⌘Return converts the input. Switch between **Source** and **Rendered** to compare Markdown with the basic preview. The iOS app shows the Markdown source.

## Samples

The `SampleHTML` enum in [ContentView.swift](Sources/DemarkExample/ContentView.swift) contains the built-in examples. Add a case with a name and HTML string to include another sample.
