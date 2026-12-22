//
// URLLoadingRuntime.swift
// Demark
//
// Copyright © 2026 atacan. All rights reserved.
//

import Foundation

#if canImport(WebKit)
    import WebKit

    @MainActor
    func makeDemarkWebView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        #if os(macOS)
            config.preferences.javaScriptCanOpenWindowsAutomatically = false
        #elseif os(iOS) || os(visionOS)
            config.allowsInlineMediaPlayback = false
            config.mediaTypesRequiringUserActionForPlayback = .all
        #endif
        return WKWebView(frame: .zero, configuration: config)
    }

    @MainActor
    final class URLLoadingRuntime {
        func loadAndExtract(url: URL, options: URLLoadingOptions) async throws -> String {
            try Task.checkCancellation()
            let webView = makeDemarkWebView()
            webView.customUserAgent = options.userAgent
            let delegate = URLNavigationDelegate(url: url, options: options)
            webView.navigationDelegate = delegate
            defer {
                webView.navigationDelegate = nil
                webView.stopLoading()
            }
            return try await withTaskCancellationHandler {
                try await delegate.load(in: webView)
            } onCancel: {
                Task { @MainActor in delegate.cancel() }
            }
        }
    }

    // MARK: - Navigation Delegate

    @MainActor
    private final class URLNavigationDelegate: NSObject, WKNavigationDelegate {
        private let url: URL
        private let options: URLLoadingOptions
        private var continuation: CheckedContinuation<String, Error>?
        private var timeoutTask: Task<Void, Never>?
        private var extraction: Task<Void, Never>?

        init(url: URL, options: URLLoadingOptions) {
            self.url = url
            self.options = options
        }

        func load(in view: WKWebView) async throws -> String {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuation in
                self.continuation = continuation
                var request = URLRequest(url: url)
                let timeout = clampedNanoseconds(options.timeout)
                if let timeout, timeout > 0 {
                    request.timeoutInterval = Double(timeout) / 1_000_000_000
                }
                guard view.load(request) != nil else {
                    complete(with: .failure(DemarkError.urlNavigationFailed(url.absoluteString)))
                    return
                }
                if let timeout {
                    timeoutTask = Task {
                        do {
                            try await Task.sleep(nanoseconds: timeout)
                        } catch {
                            return
                        }
                        self.handleTimeout(nanoseconds: timeout)
                    }
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish _: WKNavigation!) {
            guard continuation != nil, extraction == nil else { return }
            extraction = Task { @MainActor in
                do {
                    try Task.checkCancellation()

                    if options.waitForIdle {
                        try await waitForIdle(webView: webView)
                    }

                    if let nanoseconds = clampedNanoseconds(options.idleDelay), nanoseconds > 0 {
                        try await Task.sleep(nanoseconds: nanoseconds)
                    }

                    try Task.checkCancellation()
                    let html = try await extractHTML(from: webView)
                    complete(with: .success(html))
                } catch {
                    complete(with: .failure(error))
                }
            }
        }

        func webView(_: WKWebView, didFail _: WKNavigation!, withError error: Error) {
            fail(error)
        }

        func webView(_: WKWebView, didFailProvisionalNavigation _: WKNavigation!, withError error: Error) {
            fail(error)
        }

        func webViewWebContentProcessDidTerminate(_: WKWebView) {
            complete(with: .failure(DemarkError.urlNavigationFailed(url.absoluteString)))
        }

        private func fail(_ error: Error) {
            let details = "\(url.absoluteString): \(error.localizedDescription)"
            complete(with: .failure(DemarkError.urlNavigationFailed(details)))
        }

        private func handleTimeout(nanoseconds: UInt64) {
            let seconds = nanoseconds / 1_000_000_000
            let details = "\(url.absoluteString) after \(seconds) seconds"
            complete(with: .failure(DemarkError.urlLoadingTimeout(details)))
        }

        func cancel() {
            complete(with: .failure(CancellationError()))
        }

        private func waitForIdle(webView: WKWebView) async throws {
            for _ in 0 ..< 50 {
                try Task.checkCancellation()
                let readyState = try await webView.evaluateJavaScript("document.readyState") as? String
                if readyState == "complete" { return }
                try await Task.sleep(for: .milliseconds(100))
            }
        }

        private func extractHTML(from webView: WKWebView) async throws -> String {
            let result: Any?
            if let selector = options.contentSelector {
                result = try await webView.callAsyncJavaScript(
                    """
                    try {
                        return document.querySelector(selector)?.outerHTML ?? null;
                    } catch (error) {
                        if (error.name === 'SyntaxError') return false;
                        throw error;
                    }
                    """,
                    arguments: ["selector": selector],
                    in: nil,
                    contentWorld: .page
                )
                if result is Bool {
                    throw DemarkError.invalidInput("contentSelector is not valid CSS.")
                }
                if result == nil || result is NSNull {
                    throw DemarkError.contentSelectorNotFound(selector)
                }
            } else {
                result = try await webView.evaluateJavaScript("document.documentElement.outerHTML")
            }
            guard let html = result as? String else { throw DemarkError.conversionFailed }
            return html
        }

        private func complete(with result: Result<String, Error>) {
            guard let continuation else { return }
            self.continuation = nil
            timeoutTask?.cancel()
            extraction?.cancel()
            continuation.resume(with: result)
        }
    }

    func clampedNanoseconds(_ seconds: TimeInterval) -> UInt64? {
        guard seconds.isFinite else { return nil }
        let nanoseconds = max(0, seconds) * 1_000_000_000
        // Older Swift runtimes schedule sleeps using signed nanoseconds.
        return nanoseconds < Double(Int64.max) ? UInt64(nanoseconds) : UInt64(Int64.max)
    }
#else
    @MainActor
    final class URLLoadingRuntime {
        func loadAndExtract(url _: URL, options _: URLLoadingOptions) async throws -> String {
            throw DemarkError.runtimeUnavailable("URL loading requires WebKit, which is not available on this platform")
        }
    }
#endif
