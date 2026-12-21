import Testing
@testable import Demark

@MainActor
struct DemarkServiceEdgeCasesTests {
    @Test(arguments: ["", "   \n\t  "])
    func emptyInputThrows(_ html: String) async throws {
        do {
            _ = try await Demark().convertToMarkdown(html)
            Issue.record("Expected emptyResult")
        } catch DemarkError.emptyResult {
            return
        }
    }

    @Test("Malformed HTML preserves content")
    func malformedHTMLPreservesContent() async throws {
        let service = Demark()
        let html = "<p>Unclosed paragraph <strong>bold text"

        let markdown = try await service.convertToMarkdown(html)

        #expect(markdown.contains("Unclosed paragraph"))
        #expect(markdown.contains("bold text"))
    }

    @Test("Script and style content is removed (Turndown)")
    func scriptAndStyleRemoval() async throws {
        let service = Demark()
        let html = """
        <div>
            <p>Visible content</p>
            <script>alert('This should be removed');</script>
            <style>body { color: red; }</style>
            <p>More visible content</p>
        </div>
        """

        let markdown = try await service.convertToMarkdown(html, options: DemarkOptions(engine: .turndown))

        #expect(markdown.contains("Visible content"))
        #expect(markdown.contains("More visible content"))
        #expect(!markdown.contains("alert"))
        #expect(!markdown.contains("body { color: red; }"))
    }
}
