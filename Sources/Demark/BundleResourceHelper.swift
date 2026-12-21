//
// BundleResourceHelper.swift
// Demark
//
// Created by Peter Steinberger on 12/28/2025.
//

import Foundation

enum BundleResourceHelper {
    static func script(named name: String) throws -> String {
        guard let url = Bundle.module.url(forResource: name, withExtension: "js") else {
            throw DemarkError.libraryNotFound("\(name).js")
        }
        return try String(contentsOf: url, encoding: .utf8)
    }
}
