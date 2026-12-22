//
// TurndownRuntime.swift
// Demark
//
// Created by Peter Steinberger on 12/28/2025.
//

import Foundation

#if canImport(WebKit)
    import WebKit

    @MainActor
    final class TurndownRuntime {
        private var webView: WKWebView?
        private var initialization: Task<WKWebView, Error>?

        func convert(_ html: String, options: DemarkOptions) async throws -> String {
            let view = try await readyWebView()
            try Task.checkCancellation()
            let settings = [
                "headingStyle": options.headingStyle.rawValue,
                "hr": "---",
                "bulletListMarker": options.bulletListMarker,
                "codeBlockStyle": options.codeBlockStyle.rawValue,
                "fence": "```",
                "emDelimiter": "_",
                "strongDelimiter": "**",
                "linkStyle": "inlined",
                "linkReferenceStyle": "full",
            ]
            // Use a detached fragment so a stray closing x-turndown tag cannot end the input.
            let result = try await view.callAsyncJavaScript(
                """
                const service = new window.TurndownService(settings);
                service.keep(['del', 'ins', 'sup', 'sub']);
                service.remove(['script', 'style']);
                if (skipTags.length) service.keep(skipTags);
                const holder = document.createElement('template');
                holder.innerHTML = html;
                // Built-in rules and keep() take precedence over remove() in Turndown.
                if (ignoreTags.length) {
                    const ignored = new Set(ignoreTags.map(tag => tag.toLowerCase()));
                    for (const element of holder.content.querySelectorAll('*')) {
                        if (ignored.has(element.localName.toLowerCase())) element.remove();
                    }
                }
                return service.turndown(holder.content);
                """,
                arguments: [
                    "html": html, "settings": settings, "skipTags": options.skipTags, "ignoreTags": options.ignoreTags,
                ],
                in: nil,
                contentWorld: .page
            )
            guard let markdown = result as? String else { throw DemarkError.conversionFailed }
            guard !markdown.isEmpty else { throw DemarkError.emptyResult }
            return markdown
        }

        private func readyWebView() async throws -> WKWebView {
            if let webView {
                let available = try? await webView.evaluateJavaScript("typeof window.TurndownService === 'function'")
                try Task.checkCancellation()
                if available as? Bool == true { return webView }
                if self.webView === webView { self.webView = nil }
            }
            if let initialization { return try await initialization.value }
            if let webView { return webView }

            // One cancelled caller must not tear down another caller's shared initialization.
            let task = Task { @MainActor in try await Self.makeWebView() }
            initialization = task
            defer { initialization = nil }
            let view = try await task.value
            webView = view
            return view
        }

        private static func makeWebView() async throws -> WKWebView {
            let view = makeDemarkWebView()
            let script = try BundleResourceHelper.script(named: "turndown.min")
            try await loadBlankPage(in: view)
            let bootstrap = "\(script)\nwindow.TurndownService = TurndownService;\ntypeof window.TurndownService;"
            guard try await view.evaluateJavaScript(bootstrap) as? String == "function" else {
                throw DemarkError.libraryLoadingFailed("TurndownService not available in global scope")
            }
            return view
        }

        private static func loadBlankPage(in webView: WKWebView) async throws {
            var delegate: InitializationNavigationDelegate?
            defer {
                webView.navigationDelegate = nil
                withExtendedLifetime(delegate) {}
            }
            try await withCheckedThrowingContinuation { continuation in
                let navigation = InitializationNavigationDelegate(
                    continuation: continuation,
                    onTimeout: { [weak webView] in webView?.stopLoading() }
                )
                delegate = navigation
                webView.navigationDelegate = navigation
                if webView.loadHTMLString("<html></html>", baseURL: nil) == nil {
                    navigation.failToStart()
                }
            }
        }
    }

    @MainActor
    final class InitializationNavigationDelegate: NSObject, WKNavigationDelegate {
        private var continuation: CheckedContinuation<Void, Error>?
        private var timeoutTask: Task<Void, Never>?

        init(
            continuation: CheckedContinuation<Void, Error>,
            timeout: Duration = .seconds(5),
            onTimeout: @escaping @MainActor @Sendable () -> Void
        ) {
            self.continuation = continuation
            super.init()
            timeoutTask = Task { @MainActor [weak self] in
                do {
                    try await Task.sleep(for: timeout)
                } catch {
                    return
                }
                guard !Task.isCancelled else { return }
                onTimeout()
                self?.complete(with: .failure(DemarkError.jsEnvironmentInitializationFailed))
            }
        }

        func webView(_: WKWebView, didFinish _: WKNavigation!) {
            complete(with: .success(()))
        }

        func webView(_: WKWebView, didFail _: WKNavigation!, withError _: Error) {
            complete(with: .failure(DemarkError.jsEnvironmentInitializationFailed))
        }

        func webView(_: WKWebView, didFailProvisionalNavigation _: WKNavigation!, withError _: Error) {
            complete(with: .failure(DemarkError.jsEnvironmentInitializationFailed))
        }

        func webViewWebContentProcessDidTerminate(_: WKWebView) {
            complete(with: .failure(DemarkError.jsEnvironmentInitializationFailed))
        }

        func failToStart() {
            complete(with: .failure(DemarkError.jsEnvironmentInitializationFailed))
        }

        private func complete(with result: Result<Void, Error>) {
            guard let continuation else { return }
            self.continuation = nil
            timeoutTask?.cancel()
            timeoutTask = nil
            continuation.resume(with: result)
        }
    }
#else
    @MainActor
    final class TurndownRuntime {
        func convert(_: String, options _: DemarkOptions) async throws -> String {
            throw DemarkError.runtimeUnavailable("Turndown requires WebKit, which is not available on this platform")
        }
    }
#endif
