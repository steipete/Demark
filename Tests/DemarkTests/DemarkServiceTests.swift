//
// DemarkServiceTests.swift
// Demark
//
// Created by Peter Steinberger on 12/28/2025.
//

import Testing
@testable import Demark

@MainActor
struct DemarkServiceTests {
    @Test
    func paragraphFormatting() async throws {
        let html = "<p>A <strong>bold</strong> and <em>quiet</em> line.</p><p>Another paragraph.</p>"
        let markdown = try await Demark().convertToMarkdown(html)
        #expect(markdown == "A **bold** and _quiet_ line.\n\nAnother paragraph.")
    }

    @Test
    func nestedContent() async throws {
        let html = """
        <article>
        <h1>Documentation</h1>
        <ol><li>First</li><li>Second<ul><li>Use <code>hello()</code></li></ul></li></ol>
        <blockquote><p>Read <a href="https://example.com">the guide</a>.</p></blockquote>
        <hr>
        <pre><code class="language-swift">let sample = 42</code></pre>
        </article>
        """
        let markdown = try await Demark().convertToMarkdown(html)
        #expect(markdown.contains("# Documentation"))
        #expect(markdown.contains("1.  First"))
        #expect(markdown.contains("2.  Second"))
        #expect(markdown.contains("    -   Use `hello()`"))
        #expect(markdown.contains("> Read [the guide](https://example.com)."))
        #expect(markdown.contains("\n---\n"))
        #expect(markdown.contains("```swift\nlet sample = 42\n```"))
    }

    @Test(arguments: [ConversionEngine.turndown, .htmlToMd])
    func preservesLiteralText(_ engine: ConversionEngine) async throws {
        let text = "café 🎉 αβγ ₹ $5"
        let options = DemarkOptions(engine: engine)
        let markdown = try await Demark().convertToMarkdown("<p>\(text) &amp; tea</p>", options: options)
        #expect(markdown == "\(text) & tea")
    }

    @Test
    func largeDocumentKeepsAllParagraphs() async throws {
        let html = (1 ... 100).map { "<p>Paragraph \($0) with <strong>bold</strong></p>" }.joined()
        let markdown = try await Demark().convertToMarkdown(html)
        let lines = markdown.split(separator: "\n").map(String.init)
        #expect(lines == (1 ... 100).map { "Paragraph \($0) with **bold**" })
    }

    @Test
    func longLineInsideNestedElements() async throws {
        let line = String(repeating: "a", count: 50_000)
        let html = String(repeating: "<div>", count: 50) + line + String(repeating: "</div>", count: 50)
        let markdown = try await Demark().convertToMarkdown(html)
        #expect(markdown == line)
    }
}
