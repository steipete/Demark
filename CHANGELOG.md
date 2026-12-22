# Changelog

## Unreleased

## [1.2.4] - 2026-12-22

**Highlights:** Both engines now remove ignored tags and their contents, even when they would normally format or keep the text.

- Honor ignored tags even when an engine would otherwise format or unwrap them. Reject blank filter entries and blank page selectors before conversion or loading, and report invalid CSS as invalid input.
- Show help and the package version from `run-example.sh` without launching the app.

## [1.2.3] - 2026-12-21

**Highlights:** Both engines now throw `CancellationError` when you cancel an HTML conversion. Large URL timeouts and idle delays no longer overflow.

- Throw `CancellationError` for cancelled HTML conversions on both engines and skip fallback after cancellation. Thanks @SebTardif! #15
- Prevent very large finite URL timeouts and idle delays from overflowing during conversion to nanoseconds.

## [1.2.2] - 2026-11-15

**Highlights:** HTML conversion now prevents JavaScript execution through custom skip-tag names, preserves content after closing `x-turndown` tags, and releases the html-to-md runtime after conversion.

- Prevent custom skip-tag names from executing JavaScript, retain HTML after closing `x-turndown` tags, and release the html-to-md runtime after conversion. Thanks @SebTardif!
- Update bundled Turndown to 7.2.5, reducing repeated string concatenation during conversion.
- Pin CI and local lint tooling to SwiftFormat 0.64.1 and SwiftLint 0.65.1 with checksum-verified downloads so upstream formatting changes do not break unchanged code.
- Move CI and release verification to Xcode 27 runners while retaining macOS 14 and the existing Apple platform minimums.

## [1.2.1] - 2026-09-13

**Highlights:** Literal bullet markers are preserved inside fenced code, including nested fence-like text.

### Fixed
- Preserve literal bullet markers inside fenced code containing shorter fences, mixed fence markers, or indented fence-like text, and continue normalizing lists after the closing fence.
- Build the example package from checkouts with directory names other than `Demark` by naming its local dependency explicitly.

## [1.2.0] - 2026-08-02

### Added
- URL conversion API: `convertToMarkdown(url:options:loadingOptions:)` loads pages in WKWebView, extracts rendered HTML, and converts it through the existing Markdown pipeline. Thanks @atacan.

### Fixed
- URL conversion now accepts case-insensitive HTTP and HTTPS schemes as required by URL standards.

### Changed
- Reworked the README into a concise installation and usage guide, with detailed API documentation moved to `docs/usage.md`.
- Updated bundled Turndown.js from 7.2.2 to 7.2.4, fixing link/image escaping while making WKWebView initialization navigation-safe, serialized, and time-bounded.
- Live URL loading tests are now opt-in with `DEMARK_LIVE_TESTS=1`, keeping the default test suite deterministic and offline-safe.
- Platform/runtime availability is now explicit: WebKit-backed conversion throws `runtimeUnavailable` when WebKit is unavailable, and html-to-md throws the same clear error when JavaScriptCore is unavailable.

## [1.1.0] - 2025-12-28

### Changed
- Example app targets iOS 16 and avoids iOS 17-only SwiftUI APIs.
- Documentation updated for iOS 16 requirements.
- SwiftLint/SwiftFormat rules aligned and remaining tests moved to Swift Testing.

## [1.0.1] - 2025-12-27

### Changed
- Minimum iOS deployment target is now iOS 16.
- Updated Turndown.js to 7.2.2.
- Unordered list markers are normalized to match `bulletListMarker` for both engines.

## [1.0.0] - 2024-05-30

### 🎉 Initial Release

The first stable release of **Demark** - a modern Swift package for converting HTML to Markdown using Turndown.js in a WKWebView environment.

### Added

#### Core Library
- **Cross-Platform Support**: Full compatibility with iOS 17.0+, macOS 14.0+, watchOS 10.0+, tvOS 17.0+, and visionOS 1.0+
- **Swift 6 Ready**: Complete Swift 6 support with strict concurrency checking enabled
- **WKWebView Integration**: Real browser DOM environment for accurate HTML parsing using WebKit framework
- **Turndown.js Powered**: Industry-standard HTML to Markdown conversion engine (v7.1.1)
- **Zero Dependencies**: Only requires WebKit framework - no external dependencies
- **Async/Await Support**: Modern Swift concurrency with `@MainActor` isolation

#### Conversion Features
- **Comprehensive HTML Support**: All standard HTML elements including headings, lists, links, images, code blocks, tables, and more
- **Configurable Output**: Extensive customization options through `DemarkOptions`
  - Heading styles: ATX (`#`) or Setext (underline)
  - List markers: `-`, `*`, or `+` for bullet points
  - Code block styles: Fenced (```) or indented
- **CommonMark Compliant**: Standard Markdown output that works everywhere
- **Error Handling**: Comprehensive error types with detailed messages and recovery suggestions
- **Performance Optimized**: ~100ms first conversion, ~10-50ms subsequent conversions

#### API Design
- **Simple API**: Single `Demark` class with `convertToMarkdown` methods
- **Options Support**: Optional `DemarkOptions` parameter for customization
- **Thread Safety**: Main actor requirement clearly documented and enforced
- **Resource Management**: Automatic JavaScript library bundling and loading

#### Testing
- **Modern swift-testing Framework**: Uses swift-testing (included in Xcode 16.3+) instead of legacy XCTest
- **Comprehensive Test Suite**: 900+ lines of tests covering:
  - Basic HTML conversion (headings, paragraphs, emphasis, links, lists, code blocks)
  - Complex HTML structures and nested elements
  - Custom options testing (heading styles, bullet markers, code block styles)
  - Edge cases and error handling (empty HTML, malformed HTML, special characters)
  - Performance tests with concurrent conversions and large documents
  - Empty result error handling with detailed test cases
- **Integration Tests**: JavaScript library loading, WKWebView setup, and basic conversion verification
- **Cross-Platform Testing**: Tests work across all supported Apple platforms

#### Example Application
- **Dual-Pane Interface**: HTML input on left, Markdown output on right
- **Live Preview**: Real-time conversion with Source and Rendered tabs
- **Sample Documents**: Pre-built HTML examples (Simple, Blog, Documentation, Complex)
- **Configuration Panel**: Interactive options adjustment
- **SwiftUI Architecture**: Modern UI with Swift 6 concurrency
- **Cross-Platform**: Works on both macOS and iOS

#### Documentation
- **Comprehensive README**: Complete usage guide with examples
- **API Documentation**: Detailed documentation for all public APIs
- **Example Code**: Multiple usage scenarios and platform-specific examples
- **Performance Guidelines**: Thread safety and performance characteristics
- **Migration Guide**: Clear requirements and installation instructions

#### Developer Experience
- **Swift Package Manager**: Easy integration with SPM
- **Xcode Integration**: Generate Xcode projects for development
- **Build Scripts**: Convenience scripts for building and running
- **CI Ready**: All tests pass and build successfully

### Technical Details

#### Supported HTML Elements
- **Headings**: `<h1>` through `<h6>` with configurable styles
- **Text Formatting**: `<strong>`, `<em>`, `<code>`, `<del>`, `<ins>`, `<sup>`, `<sub>`
- **Lists**: `<ul>`, `<ol>`, `<li>` with proper nesting and configurable markers
- **Links and Media**: `<a>`, `<img>` with full attribute preservation
- **Code**: `<pre>`, `<code>` with language detection and configurable styles
- **Tables**: `<table>`, `<tr>`, `<td>`, `<th>` (GitHub Flavored Markdown)
- **Block Elements**: `<div>`, `<p>`, `<blockquote>`, `<hr>`
- **Semantic Elements**: `<article>`, `<section>`, `<header>`, `<footer>`

#### Error Types
- `turndownLibraryNotFound`: JavaScript library missing from bundle
- `conversionFailed`: HTML conversion process failed
- `invalidInput`: Invalid HTML input with details
- `webViewInitializationFailed`: WKWebView couldn't be created
- `emptyResult`: Conversion produced empty result
- `jsException`: JavaScript execution error

#### Performance Characteristics
- **Memory Efficient**: Single WKWebView instance per Demark object
- **Platform Optimized**: Different configurations for each platform
- **Lazy Loading**: JavaScript libraries loaded on first use
- **Resource Cleanup**: Automatic resource management

### Platform Support

#### macOS (14.0+)
- Full functionality with desktop optimizations
- Enhanced JavaScript execution environment
- Optimized for large document processing

#### iOS (17.0+) & visionOS (1.0+)
- Full functionality with mobile/spatial optimizations
- Respects system memory constraints
- Optimized for touch/gesture interfaces

#### watchOS (10.0+) & tvOS (17.0+)
- Core functionality with minimal WebView footprint
- Optimized for limited resources
- Essential conversion features available

### Breaking Changes
- N/A (initial release)

### Known Issues
- WKWebView requires main thread execution (by design)
- Some concurrent operations may fail in test environments
- JavaScript exceptions may occur with deeply malformed HTML

### Contributors
- **Peter Steinberger** ([@steipete](https://github.com/steipete)) - Initial implementation and architecture

### Acknowledgments
- **Turndown.js**: The powerful HTML to Markdown conversion engine by [Dom Christie](https://github.com/mixmark-io/turndown)
- **Swift Community**: For the amazing Swift language and ecosystem
- **WebKit Team**: For providing the robust WKWebView framework

---

**Full Changelog**: https://github.com/steipete/Demark/commits/1.0.0
