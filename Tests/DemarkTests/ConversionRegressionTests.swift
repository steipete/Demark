//
// ConversionRegressionTests.swift
// Demark
//
// Created by Peter Steinberger on 11/13/2026.
//

import Foundation
import Testing
@testable import Demark

@MainActor
struct ConversionRegressionTests {
    @Test(arguments: [ConversionEngine.turndown, .htmlToMd])
    func ignoredTagsWinOverEngineRules(_ engine: ConversionEngine) async throws {
        let service = Demark()
        let html = """
        <header>kept</header><aside><b>hidden</b></aside><p>paragraph</p>
        <div>container</div><script>scriptText</script><strong>bold</strong>
        """
        let options = DemarkOptions(
            engine: engine,
            skipTags: ["div"],
            ignoreTags: ["aside", "p", "div", "strong"],
            emptyTags: ["aside"]
        )
        let result = try await service.convertToMarkdown(html, options: options)
        #expect(result.contains("kept"))
        for text in ["hidden", "paragraph", "container", "scriptText", "bold"] {
            #expect(!result.contains(text))
        }
        let again = try await service.convertToMarkdown("<aside>visible</aside>", options: .init(engine: engine))
        #expect(again.contains("visible"))
    }

    @Test(arguments: ["", " \t\n"])
    func blankFiltersFailBeforeNavigation(_ blank: String) async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.invalid"))
        do {
            _ = try await service.convertToMarkdown(url: url, loadingOptions: .init(timeout: 0, contentSelector: blank))
            Issue.record("Expected a blank selector to fail")
        } catch let DemarkError.invalidInput(message) {
            #expect(message.contains("contentSelector"))
        }
        for options in [
            DemarkOptions(skipTags: [blank]),
            DemarkOptions(ignoreTags: ["div", blank]),
            DemarkOptions(emptyTags: [blank]),
        ] {
            do {
                _ = try await service.convertToMarkdown("<p>example</p>", options: options)
                Issue.record("Expected a blank tag to fail")
            } catch DemarkError.invalidInput {}
            do {
                _ = try await service.convertToMarkdown(url: url, options: options, loadingOptions: .init(timeout: 0))
                Issue.record("Expected invalid tag filters to prevent navigation")
            } catch DemarkError.invalidInput {}
        }
    }

    #if canImport(WebKit)
        @Test
        func skipTagPayloadIsInertAndOrdinaryTagsArePreserved() async throws {
            let options = DemarkOptions(
                engine: .turndown,
                headingStyle: .setext,
                skipTags: ["x-widget", "']); return 'owned'; //"]
            )
            let markdown = try await Demark().convertToMarkdown(
                "<h1>Heading</h1><x-widget>Preserved</x-widget>", options: options
            )
            #expect(markdown.contains("Heading\n======="))
            #expect(markdown.contains("<x-widget>Preserved</x-widget>"))
            #expect(!markdown.contains("owned"))
        }

        @Test
        func wrapperCloserKeepsTailAndRawText() async throws {
            let options = DemarkOptions(engine: .turndown, headingStyle: .setext)
            let markdown = try await Demark().convertToMarkdown(
                "<h1>Heading</h1></x-turndown><textarea>before </textareax> after</textarea><p>Tail</p>",
                options: options
            )
            #expect(markdown.contains("Heading\n======="))
            #expect(markdown.contains("before </textareax> after"))
            #expect(markdown.contains("Tail"))
            let raw = try await Demark().convertToMarkdown(
                "<xmp>literal </x-turndown> value</xmp><p>Tail</p>", options: options
            )
            #expect(raw.contains("literal </x-turndown> value"))
            #expect(raw.contains("Tail"))
        }
    #endif

    #if canImport(JavaScriptCore)
        @Test
        func htmlToMdKeepsCodeLineBreaks() async throws {
            let markdown = try await Demark().convertToMarkdown(
                "<pre><code>a\r\nb\rc\n</code></pre>", options: DemarkOptions(engine: .htmlToMd)
            )
            #expect(markdown.contains("a\nb\nc"))
        }

        @Test
        func htmlToMdRuntimeIsReleased() async throws {
            weak var reference: HTMLToMdRuntime?
            do {
                let runtime = HTMLToMdRuntime()
                reference = runtime
                let markdown = try await runtime.convert("<p>Hi</p>", options: DemarkOptions())
                #expect(markdown == "Hi")
            }
            let deadline = ContinuousClock.now.advanced(by: .milliseconds(500))
            while reference != nil, ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(reference == nil)
        }
    #endif
}
