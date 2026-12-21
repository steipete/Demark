//
// DemarkTypes.swift
// Demark
//
// Created by Peter Steinberger on 12/28/2025.
//

import Foundation

// MARK: - Supporting Types

/// Heading conversion style for Markdown output.
public enum DemarkHeadingStyle: String, Sendable {
    case setext
    case atx
}

/// Code block formatting style for Markdown output.
public enum DemarkCodeBlockStyle: String, Sendable {
    case indented
    case fenced
}

/// Conversion engine to use for HTML to Markdown transformation
public enum ConversionEngine: String, Sendable {
    /// Turndown.js - Full featured, handles complex HTML well
    case turndown

    /// html-to-md - Lightweight and fast, best for valid HTML
    case htmlToMd
}

/// Options shared by both conversion engines.
public struct DemarkOptions: Sendable {
    /// Turndown with ATX headings, dash bullets and fenced code.
    public static let `default` = DemarkOptions()

    /// Use ATX or Setext headings with Turndown.
    public var headingStyle: DemarkHeadingStyle

    /// The marker for unordered lists (`-`, `+` or `*`).
    public var bulletListMarker: String

    /// Use fenced or indented code blocks with Turndown.
    public var codeBlockStyle: DemarkCodeBlockStyle

    public var engine: ConversionEngine

    /// Turndown preserves these elements as HTML. With html-to-md, only their content remains.
    public var skipTags: [String]

    /// Discard these tags and their contents.
    public var ignoreTags: [String]

    /// Tags to process as empty elements in html-to-md.
    public var emptyTags: [String]

    /// Create a new options value with custom configuration.
    public init(
        engine: ConversionEngine = .turndown,
        headingStyle: DemarkHeadingStyle = .atx,
        bulletListMarker: String = "-",
        codeBlockStyle: DemarkCodeBlockStyle = .fenced,
        skipTags: [String] = [],
        ignoreTags: [String] = [],
        emptyTags: [String] = []
    ) {
        self.engine = engine
        self.headingStyle = headingStyle
        self.bulletListMarker = bulletListMarker
        self.codeBlockStyle = codeBlockStyle
        self.skipTags = skipTags
        self.ignoreTags = ignoreTags
        self.emptyTags = emptyTags
    }
}

// MARK: - URL Loading Options

/// Controls navigation, idle waiting and HTML extraction in a new ephemeral web view.
public struct URLLoadingOptions: Sendable {
    /// Default configuration with sensible settings
    public static let `default` = URLLoadingOptions()

    /// Maximum time in seconds for navigation, idle waiting and extraction.
    public var timeout: TimeInterval

    /// Wait for JavaScript to settle after page load
    public var waitForIdle: Bool

    /// Additional delay after page appears loaded (seconds)
    public var idleDelay: TimeInterval

    /// CSS selector to extract specific content (e.g., "article", "main")
    public var contentSelector: String?

    /// Custom user agent string
    public var userAgent: String?

    /// Create URL loading options with custom configuration
    ///
    /// - Parameters:
    ///   - timeout: Maximum time to wait for page load (default: 30 seconds)
    ///   - waitForIdle: Wait for JavaScript to settle after page load (default: true)
    ///   - idleDelay: Additional delay after page appears loaded (default: 0.5 seconds)
    ///   - contentSelector: CSS selector to extract specific content (default: nil, extracts full page)
    ///   - userAgent: Custom user agent string (default: nil, uses system default)
    public init(
        timeout: TimeInterval = 30,
        waitForIdle: Bool = true,
        idleDelay: TimeInterval = 0.5,
        contentSelector: String? = nil,
        userAgent: String? = nil
    ) {
        self.timeout = timeout
        self.waitForIdle = waitForIdle
        self.idleDelay = idleDelay
        self.contentSelector = contentSelector
        self.userAgent = userAgent
    }
}

// MARK: - Error Types

/// Errors that can occur during HTML to Markdown conversion.
public enum DemarkError: LocalizedError, Sendable {
    case jsEnvironmentInitializationFailed
    case libraryNotFound(String)
    case libraryLoadingFailed(String)
    case jsContextCreationFailed
    case turndownServiceCreationFailed
    case conversionFailed
    case emptyResult
    case invalidInput(String)
    case jsException(String)
    case bundleResourceMissing(String)
    case webViewInitializationFailed
    case urlLoadingTimeout(String)
    case urlNavigationFailed(String)
    case invalidURLScheme(String)
    case contentSelectorNotFound(String)
    case runtimeUnavailable(String)

    // MARK: Public

    /// Human-readable description of the error.
    public var errorDescription: String? {
        switch self {
        case .jsEnvironmentInitializationFailed:
            "Failed to initialize JavaScript environment"
        case let .libraryNotFound(libraryName):
            "\(libraryName) library not found in bundle"
        case let .libraryLoadingFailed(details):
            "Failed to load JavaScript libraries: \(details)"
        case .jsContextCreationFailed:
            "Failed to create JavaScript context"
        case .turndownServiceCreationFailed:
            "Failed to create TurndownService instance"
        case .conversionFailed:
            "Failed to convert HTML to Markdown"
        case .emptyResult:
            "Conversion produced empty result"
        case let .invalidInput(details):
            "Invalid input provided: \(details)"
        case let .jsException(details):
            "JavaScript execution error: \(details)"
        case let .bundleResourceMissing(resource):
            "Required bundle resource missing: \(resource)"
        case .webViewInitializationFailed:
            "Failed to initialize WKWebView"
        case let .urlLoadingTimeout(details):
            "URL loading timed out: \(details)"
        case let .urlNavigationFailed(details):
            "URL navigation failed: \(details)"
        case let .invalidURLScheme(details):
            "Invalid URL scheme: \(details)"
        case let .contentSelectorNotFound(selector):
            "Content selector '\(selector)' matched no elements"
        case let .runtimeUnavailable(details):
            "Runtime unavailable: \(details)"
        }
    }
}
