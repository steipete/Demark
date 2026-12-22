//
// Demark.swift
// Demark
//
// Created by Peter Steinberger on 12/28/2025.
//

import Foundation

/// Converts HTML strings or rendered pages to Markdown. Reuse an instance to share the conversion engines.
@MainActor
public final class Demark {
    private let turndownRuntime = TurndownRuntime()
    private let htmlToMdRuntime = HTMLToMdRuntime()
    private let urlLoadingRuntime = URLLoadingRuntime()

    public init() {}

    /// Retries a failed Turndown conversion with html-to-md. Cancellation skips the fallback.
    public func convertToMarkdown(_ html: String, options: DemarkOptions = DemarkOptions()) async throws -> String {
        try Task.checkCancellation()
        try validateTagFilters(options)
        return try await convertHTML(html, options: options)
    }

    private func validateTagFilters(_ options: DemarkOptions) throws {
        for (name, tags) in [
            ("skipTags", options.skipTags),
            ("ignoreTags", options.ignoreTags),
            ("emptyTags", options.emptyTags),
        ] where tags.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            throw DemarkError.invalidInput("\(name) must not contain a blank tag name.")
        }
    }

    private func convertHTML(_ html: String, options: DemarkOptions) async throws -> String {
        guard !html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DemarkError.emptyResult
        }

        let rawMarkdown = try await convert(html, options: options)
        try Task.checkCancellation()
        let markdown = normalizeMarkdown(rawMarkdown, bulletMarker: options.bulletListMarker)
        try Task.checkCancellation()
        return markdown
    }

    private func convert(_ html: String, options: DemarkOptions) async throws -> String {
        if options.engine == .turndown {
            do {
                return try await turndownRuntime.convert(html, options: options)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                try Task.checkCancellation()
            }
        }
        return try await htmlToMdRuntime.convert(html, options: options)
    }

    /// Loads an HTTP or HTTPS page in a fresh, non-persistent web view. Plain HTTP may require an ATS exception.
    public func convertToMarkdown(
        url: URL,
        options: DemarkOptions = DemarkOptions(),
        loadingOptions: URLLoadingOptions = URLLoadingOptions()
    ) async throws -> String {
        try Task.checkCancellation()
        let scheme = url.scheme?.lowercased()
        guard scheme == "http" || scheme == "https" else {
            throw DemarkError.invalidURLScheme("Only http and https URLs are supported, got: \(url.scheme ?? "nil")")
        }

        if loadingOptions.contentSelector?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw DemarkError
                .invalidInput("contentSelector must be a nonblank CSS selector. Use nil for the full page.")
        }
        try validateTagFilters(options)
        let html = try await urlLoadingRuntime.loadAndExtract(url: url, options: loadingOptions)
        try Task.checkCancellation()
        return try await convertHTML(html, options: options)
    }

    private func normalizeMarkdown(_ markdown: String, bulletMarker: String) -> String {
        guard bulletMarker.count == 1, let bulletMarker = bulletMarker.first, "-+*".contains(bulletMarker) else {
            return markdown
        }

        // Normalize unordered list markers (html-to-md currently always uses '*') and spacing,
        // while avoiding fenced code blocks and thematic breaks.
        guard let listItemRegex = try? NSRegularExpression(pattern: "^( {0,3})[*+\\-]\\s+(\\S)") else {
            return markdown
        }

        var openFence: (marker: Character, length: Int)?
        let lines = markdown.split(separator: "\n", omittingEmptySubsequences: false)
        let normalized = lines.map { line -> String in
            let rawLine = String(line)

            let indentation = rawLine.prefix(while: { $0 == " " }).count
            let trimmedLeft = rawLine.dropFirst(indentation)
            if indentation <= 3, let marker = trimmedLeft.first, marker == "`" || marker == "~" {
                let length = trimmedLeft.prefix(while: { $0 == marker }).count
                let suffix = trimmedLeft.dropFirst(length)
                if length >= 3 {
                    if let fence = openFence {
                        // Code may contain shorter fences or the other marker without closing the block.
                        let hasOnlyTrailingWhitespace = suffix.allSatisfy { $0 == " " || $0 == "\t" }
                        if marker == fence.marker, length >= fence.length, hasOnlyTrailingWhitespace {
                            openFence = nil
                        }
                    } else if marker == "~" || !suffix.contains("`") {
                        openFence = (marker, length)
                    }
                    return rawLine
                }
            }

            guard openFence == nil else {
                return rawLine
            }

            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            let compact = trimmed.filter { $0 != " " && $0 != "\t" }
            if let mark = compact.first, "-*_".contains(mark), compact.count >= 3, compact.allSatisfy({ $0 == mark }) {
                return rawLine
            }

            let range = NSRange(rawLine.startIndex ..< rawLine.endIndex, in: rawLine)
            return listItemRegex.stringByReplacingMatches(
                in: rawLine,
                options: [],
                range: range,
                withTemplate: "$1\(bulletMarker) $2"
            )
        }

        return normalized.joined(separator: "\n")
    }
}
