import Foundation
import Testing
@testable import Demark

private let liveURLTestsEnabled = ProcessInfo.processInfo.environment["DEMARK_LIVE_TESTS"] == "1"

@MainActor
struct DemarkURLLoadingTests {
    #if canImport(WebKit)
        @Test
        func durationBounds() {
            #expect(clampedNanoseconds(.greatestFiniteMagnitude) == UInt64(Int64.max))
            #expect(clampedNanoseconds(0.5) == 500_000_000)
            #expect(clampedNanoseconds(-1) == 0)
            #expect(clampedNanoseconds(.infinity) == nil)
            #expect(clampedNanoseconds(.nan) == nil)
        }
    #endif

    // MARK: - Unit Tests: Invalid URL Schemes

    @Test("Invalid URL scheme - file:// rejected")
    func invalidURLSchemeFile() async throws {
        let service = Demark()
        let url = try #require(URL(string: "file:///tmp/test.html"))

        do {
            _ = try await service.convertToMarkdown(url: url)
            #expect(Bool(false), "Expected DemarkError.invalidURLScheme for file:// URL")
        } catch let DemarkError.invalidURLScheme(details) {
            #expect(details.contains("file"))
            #expect(details.contains("Only http and https"))
        } catch {
            #expect(Bool(false), "Unexpected error: \(error)")
        }
    }

    @Test("Invalid URL scheme - ftp:// rejected")
    func invalidURLSchemeFTP() async throws {
        let service = Demark()
        let url = try #require(URL(string: "ftp://example.com/file.txt"))

        do {
            _ = try await service.convertToMarkdown(url: url)
            #expect(Bool(false), "Expected DemarkError.invalidURLScheme for ftp:// URL")
        } catch let DemarkError.invalidURLScheme(details) {
            #expect(details.contains("ftp"))
        } catch {
            #expect(Bool(false), "Unexpected error: \(error)")
        }
    }

    @Test("Invalid URL scheme - custom scheme rejected")
    func invalidURLSchemeCustom() async throws {
        let service = Demark()
        let url = try #require(URL(string: "myapp://page/content"))

        do {
            _ = try await service.convertToMarkdown(url: url)
            #expect(Bool(false), "Expected DemarkError.invalidURLScheme for custom scheme")
        } catch let DemarkError.invalidURLScheme(details) {
            #expect(details.contains("myapp"))
        } catch {
            #expect(Bool(false), "Unexpected error: \(error)")
        }
    }

    // MARK: - Unit Tests: URLLoadingOptions

    @Test("URLLoadingOptions default values")
    func urlLoadingOptionsDefaults() {
        let options = URLLoadingOptions()

        #expect(options.timeout == 30)
        #expect(options.waitForIdle == true)
        #expect(options.idleDelay == 0.5)
        #expect(options.contentSelector == nil)
        #expect(options.userAgent == nil)
    }

    @Test("URLLoadingOptions custom values")
    func urlLoadingOptionsCustom() {
        let options = URLLoadingOptions(
            timeout: 60,
            waitForIdle: false,
            idleDelay: 1.0,
            contentSelector: "article",
            userAgent: "TestBot/1.0"
        )

        #expect(options.timeout == 60)
        #expect(options.waitForIdle == false)
        #expect(options.idleDelay == 1.0)
        #expect(options.contentSelector == "article")
        #expect(options.userAgent == "TestBot/1.0")
    }

    @Test("URLLoadingOptions.default matches init()")
    func urlLoadingOptionsDefaultStatic() {
        let defaultOptions = URLLoadingOptions.default
        let initOptions = URLLoadingOptions()

        #expect(defaultOptions.timeout == initOptions.timeout)
        #expect(defaultOptions.waitForIdle == initOptions.waitForIdle)
        #expect(defaultOptions.idleDelay == initOptions.idleDelay)
        #expect(defaultOptions.contentSelector == initOptions.contentSelector)
        #expect(defaultOptions.userAgent == initOptions.userAgent)
    }

    // MARK: - Unit Tests: Error Descriptions

    @Test("Error description - urlLoadingTimeout")
    func errorDescriptionTimeout() {
        let error = DemarkError.urlLoadingTimeout("https://example.com after 30 seconds")
        let description = error.errorDescription ?? ""

        #expect(description.contains("timed out"))
        #expect(description.contains("https://example.com"))
        #expect(description.contains("30 seconds"))
    }

    @Test("Error description - urlNavigationFailed")
    func errorDescriptionNavigation() {
        let error = DemarkError.urlNavigationFailed("https://example.com: Connection refused")
        let description = error.errorDescription ?? ""

        #expect(description.contains("navigation failed"))
        #expect(description.contains("https://example.com"))
    }

    @Test("Error description - invalidURLScheme")
    func errorDescriptionScheme() {
        let error = DemarkError.invalidURLScheme("Only http and https URLs are supported, got: file")
        let description = error.errorDescription ?? ""

        #expect(description.contains("Invalid URL scheme"))
        #expect(description.contains("file"))
    }

    @Test("Error description - contentSelectorNotFound")
    func errorDescriptionSelector() {
        let error = DemarkError.contentSelectorNotFound("article.main-content")
        let description = error.errorDescription ?? ""

        #expect(description.contains("selector"))
        #expect(description.contains("article.main-content"))
        #expect(description.contains("matched no elements"))
    }

    @Test("Error description - runtimeUnavailable")
    func errorDescriptionRuntimeUnavailable() {
        let error = DemarkError.runtimeUnavailable("WebKit is not available")
        let description = error.errorDescription ?? ""

        #expect(description.contains("Runtime unavailable"))
        #expect(description.contains("WebKit"))
    }
}

// MARK: - Integration Tests

@Suite(.enabled(if: liveURLTestsEnabled, "Set DEMARK_LIVE_TESTS=1 to run live URL tests."))
@MainActor
struct DemarkURLLoadingIntegrationTests {
    @Test("Mixed-case HTTPS scheme accepted")
    func mixedCaseHTTPSSchemeAccepted() async throws {
        let service = Demark()
        let url = try #require(URL(string: "HTTPS://example.com"))

        let markdown = try await service.convertToMarkdown(url: url)

        #expect(markdown.contains("Example Domain"))
    }

    @Test("Load example.com and convert to markdown")
    func loadExampleDotCom() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        let loadingOptions = URLLoadingOptions(
            timeout: 30,
            waitForIdle: true,
            idleDelay: 0.5
        )

        let markdown = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)

        // example.com has a simple page with "Example Domain" heading
        #expect(markdown.contains("Example Domain"))
        #expect(!markdown.isEmpty)
    }

    @Test("Load with content selector extracts specific element")
    func loadWithContentSelector() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        let loadingOptions = URLLoadingOptions(contentSelector: "p")

        let markdown = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)

        #expect(!markdown.isEmpty)
        #expect(!markdown.contains("iana.org"))
        #expect(!markdown.contains("Example Domain"))
    }

    @Test("Malformed CSS reports invalid input")
    func invalidCSSSelector() async throws {
        let url = try #require(URL(string: "https://example.com"))
        do {
            _ = try await Demark().convertToMarkdown(url: url, loadingOptions: .init(contentSelector: "["))
            Issue.record("Expected malformed CSS to fail")
        } catch let DemarkError.invalidInput(message) {
            #expect(message.contains("contentSelector"))
        }
    }

    @Test("Content selector not found throws error")
    func contentSelectorNotFound() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        let loadingOptions = URLLoadingOptions(
            timeout: 30,
            contentSelector: "article.nonexistent-class-xyz"
        )

        do {
            _ = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)
            #expect(Bool(false), "Expected DemarkError.contentSelectorNotFound")
        } catch let DemarkError.contentSelectorNotFound(selector) {
            #expect(selector == "article.nonexistent-class-xyz")
        } catch {
            #expect(Bool(false), "Unexpected error: \(error)")
        }
    }

    @Test("Custom user agent is applied")
    func customUserAgent() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        let loadingOptions = URLLoadingOptions(
            timeout: 30,
            userAgent: "DemarkTest/1.0"
        )

        // Just verify the request succeeds with custom user agent
        let markdown = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)
        #expect(!markdown.isEmpty)
    }

    @Test("Short timeout with slow request")
    func shortTimeoutError() async throws {
        let service = Demark()
        // Use a URL that will definitely timeout with 0.1s timeout
        let url = try #require(URL(string: "https://example.com"))

        let loadingOptions = URLLoadingOptions(
            timeout: 0.001, // 1ms - will timeout
            waitForIdle: false,
            idleDelay: 0
        )

        do {
            _ = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)
            // If it succeeds (very fast network), that's fine too
        } catch let DemarkError.urlLoadingTimeout(details) {
            #expect(details.contains("example.com"))
        } catch {
            // Other network errors are acceptable
        }
    }
}

// MARK: - Edge Case Tests

@Suite(.enabled(if: liveURLTestsEnabled, "Set DEMARK_LIVE_TESTS=1 to run live URL tests."))
@MainActor
struct DemarkURLLoadingEdgeCaseTests {
    @Test("URL with query parameters")
    func urlWithQueryParams() async throws {
        let service = Demark()
        // example.com ignores query params but we're testing URL handling
        let url = try #require(URL(string: "https://example.com/?foo=bar&baz=123"))

        let markdown = try await service.convertToMarkdown(url: url)
        #expect(markdown.contains("Example Domain"))
    }

    @Test("URL with fragment")
    func urlWithFragment() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com/#section"))

        let markdown = try await service.convertToMarkdown(url: url)
        #expect(markdown.contains("Example Domain"))
    }

    @Test("URL with encoded characters")
    func urlWithEncodedChars() async throws {
        let service = Demark()
        // %20 is space, example.com will handle this gracefully
        let url = try #require(URL(string: "https://example.com/path%20with%20spaces"))

        do {
            let markdown = try await service.convertToMarkdown(url: url)
            // May get error page but shouldn't crash
            #expect(!markdown.isEmpty)
        } catch DemarkError.urlNavigationFailed {
            // 404 or similar is acceptable
        }
    }

    @Test("Selector with attribute")
    func selectorWithAttribute() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        // Test that attribute selectors work
        let loadingOptions = URLLoadingOptions(
            contentSelector: "a[href]"
        )

        let markdown = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)
        // example.com has a link - verify we got a markdown link
        #expect(markdown.contains("[") && markdown.contains("]("))
    }

    @Test("Selector with quotes in attribute")
    func selectorWithQuotes() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        // Test selector with quoted attribute value - use the actual IANA link
        let loadingOptions = URLLoadingOptions(
            contentSelector: "a[href*=\"iana.org\"]"
        )

        let markdown = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)
        // Verify we got the link content
        #expect(markdown.contains("iana.org"))
    }

    @Test("Minimal timeout and idle settings")
    func minimalDelays() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        let loadingOptions = URLLoadingOptions(
            timeout: 30,
            waitForIdle: false,
            idleDelay: 0
        )

        let markdown = try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)
        #expect(!markdown.isEmpty)
    }

    @Test("HTTP URL scheme accepted")
    func httpSchemeAccepted() async throws {
        let service = Demark()
        // Note: May fail due to ATS, but should not throw invalidURLScheme
        let url = try #require(URL(string: "http://example.com"))

        do {
            let markdown = try await service.convertToMarkdown(url: url)
            #expect(!markdown.isEmpty)
        } catch DemarkError.invalidURLScheme {
            #expect(Bool(false), "http:// should be accepted, not rejected as invalid scheme")
        } catch {
            // Network errors (ATS, connection issues) are acceptable
        }
    }
}

// MARK: - Cancellation Tests

@Suite(.enabled(if: liveURLTestsEnabled, "Set DEMARK_LIVE_TESTS=1 to run live URL tests."))
@MainActor
struct DemarkURLLoadingCancellationTests {
    @Test("Task cancellation stops loading")
    func taskCancellation() async throws {
        let service = Demark()
        let url = try #require(URL(string: "https://example.com"))

        let loadingOptions = URLLoadingOptions(
            timeout: 60, // Long timeout
            waitForIdle: true,
            idleDelay: 5 // Long delay to ensure we can cancel
        )

        let task = Task {
            try await service.convertToMarkdown(url: url, loadingOptions: loadingOptions)
        }

        try await Task.sleep(for: .milliseconds(100))
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}

// MARK: - Concurrent Load Tests

@Suite(.enabled(if: liveURLTestsEnabled, "Set DEMARK_LIVE_TESTS=1 to run live URL tests."))
@MainActor
struct DemarkURLLoadingConcurrencyTests {
    @Test("Concurrent URL loads don't cross-cancel")
    func concurrentURLLoads() async throws {
        let service = Demark()
        let urls = try [
            #require(URL(string: "https://example.com")),
            #require(URL(string: "https://example.org")),
        ]

        try await withThrowingTaskGroup(of: String.self) { group in
            for url in urls {
                group.addTask { try await service.convertToMarkdown(url: url) }
            }
            for try await result in group {
                #expect(!result.isEmpty)
            }
        }
    }
}
