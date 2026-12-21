import Testing
@testable import Demark

@MainActor
struct DemarkServiceConcurrencyTests {
    @Test(arguments: [ConversionEngine.htmlToMd, .turndown])
    func cancelledConversionDoesNotReturnMarkdown(_ engine: ConversionEngine) async throws {
        let service = Demark()
        let options = DemarkOptions(engine: engine)
        let task = Task {
            try await service.convertToMarkdown("<h1>Cancelled</h1>", options: options)
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        let result = try await service.convertToMarkdown("<h1>Next</h1>", options: options)
        #expect(result == "# Next")
    }

    @Test(arguments: [ConversionEngine.htmlToMd, .turndown])
    func concurrentConversions(_ engine: ConversionEngine) async throws {
        let service = Demark()
        let options = DemarkOptions(engine: engine)
        let tasks = (1 ... 6).map { index in
            Task {
                try await service.convertToMarkdown(
                    "<h1>Test \(index)</h1><p><strong>bold</strong></p>",
                    options: options
                )
            }
        }
        for (index, task) in tasks.enumerated() {
            let result = try await task.value
            #expect(result == "# Test \(index + 1)\n\n**bold**")
        }
    }
}
