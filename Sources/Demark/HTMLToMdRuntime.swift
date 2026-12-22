//
// HTMLToMdRuntime.swift
// Demark
//
// Created by Peter Steinberger on 12/28/2025.
//

import Foundation

#if canImport(JavaScriptCore)
    import JavaScriptCore

    /// The queue owns the context and all JSValue access, including first use.
    final class HTMLToMdRuntime: @unchecked Sendable {
        private let queue = DispatchQueue(label: "com.demark.html-to-md", qos: .userInitiated)
        private var converter: JSValue?

        func convert(_ html: String, options: DemarkOptions) async throws -> String {
            try Task.checkCancellation()
            let result: Result<String, Error> = await withCheckedContinuation { continuation in
                queue.async {
                    continuation.resume(returning: Result { try self.evaluate(html, options: options) })
                }
            }
            // A DispatchQueue closure has no access to the calling task's cancellation state.
            try Task.checkCancellation()
            return try result.get()
        }

        private func evaluate(_ html: String, options: DemarkOptions) throws -> String {
            let function = try loadConverter()
            // Match the line endings produced by JavaScript template literals, including inside code blocks.
            let input = html.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            guard let result = function.call(withArguments: [input, buildOptionsDict(options), true]),
                  !result.isUndefined, let markdown = result.toString()
            else {
                throw DemarkError.conversionFailed
            }
            return markdown
        }

        private func loadConverter() throws -> JSValue {
            if let converter { return converter }
            guard let context = JSContext() else { throw DemarkError.jsContextCreationFailed }
            let script = try BundleResourceHelper.script(named: "html-to-md.min")
            context.evaluateScript(script)
            guard let converter = context.objectForKeyedSubscript("html2md"), !converter.isUndefined else {
                throw DemarkError.libraryLoadingFailed("html-to-md not available in JSContext")
            }
            self.converter = converter
            return converter
        }

        private func buildOptionsDict(_ options: DemarkOptions) -> [String: Any] {
            var optionsDict: [String: Any] = [:]
            // html-to-md 0.8.8 checks skip/empty before ignore. Replace the supplied lists
            // instead of appending to its defaults so an ignored container cannot leak its contents.
            let ignored = Set(options.ignoreTags.map { $0.lowercased() })
            if !options.skipTags.isEmpty || !ignored.isEmpty {
                let defaults = ["div", "html", "body", "nav", "section", "footer", "main", "aside", "article", "header"]
                optionsDict["skipTags"] = (defaults + options.skipTags).filter { !ignored.contains($0.lowercased()) }
            }
            if !ignored.isEmpty {
                let defaults = ["", "style", "head", "!doctype", "form", "svg", "noscript", "script", "meta"]
                optionsDict["ignoreTags"] = defaults + ignored.sorted()
            }
            if !options.emptyTags.isEmpty {
                optionsDict["emptyTags"] = options.emptyTags.filter { !ignored.contains($0.lowercased()) }
            }
            if options.bulletListMarker != "-" {
                optionsDict["bulletMarker"] = options.bulletListMarker
            }
            return optionsDict
        }
    }
#else
    final class HTMLToMdRuntime: @unchecked Sendable {
        func convert(_: String, options _: DemarkOptions) async throws -> String {
            throw DemarkError
                .runtimeUnavailable("html-to-md requires JavaScriptCore, which is not available on this platform")
        }
    }
#endif
