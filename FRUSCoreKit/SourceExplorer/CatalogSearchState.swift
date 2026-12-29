// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CatalogSearchState

/// What the NARA Catalog has answered for the document in Source Explorer, and whether an answer is still to come.
///
/// ## Why each request has a number
/// Source Explorer's Mac window stays open while the document in it changes, and a request that was sent for the last document can
/// be answered after the next one is on screen. A load that is replaced is cancelled, so its request comes back too, as an
/// error that says "cancelled". A search the reader typed runs in a task of its own, which nothing cancels. The view kept
/// whatever came back last, so a record found for one document could stand under another (row L175, the owner's answer 821).
/// Now the newest request's answer is the only one kept, and a load begins by disowning every request before it.
///
/// Both views hold one, and neither writes an answer by any other way.
///
/// Version history:
///   1.0 — 2026-12-23: row L175
struct CatalogSearchState {

    /// The records found, best first.
    private(set) var results: [NARACatalogResult] = []
    /// What went wrong, in the words the reader is shown, or `nil`.
    private(set) var error: String?
    /// Whether the newest request is still out.
    private(set) var isSearching = false
    /// Whether ``results`` came from the app's own lookup and not from words the reader typed, which go to another endpoint with no
    /// record-group filter and no acceptance test (#680).
    private(set) var isAutomatic = true
    /// Whether anything has been asked about this document, found or not. The Mac's box for the catalog's answer comes back beside a
    /// library that the app knows by this: a search that finds nothing, or that has no key, has to be seen to have run (#681).
    /// The view kept the fact itself and never cleared it, so after one search every later document of such a library had a second
    /// box, which said that no record was found where none was looked for.
    private(set) var hasAsked = false

    /// The newest request's number.
    private var latest = 0

    /// A load begins, so nothing asked before it may land from now on.
    ///
    /// - Parameter keepsAnswer: Whether what is on screen stays until the new load's answer replaces it, for a load of the
    ///   document already shown.
    mutating func beginLoad(keepingAnswer keepsAnswer: Bool = false) {
        let next = latest + 1
        if !keepsAnswer { self = CatalogSearchState() }
        isSearching = false
        latest = next
    }

    /// A request goes out, and takes the place of any before it.
    ///
    /// - Parameter automatic: Whether the app asks for the document's own citation, rather than the reader with words they typed.
    /// - Returns: The request's number, for ``finish(_:with:)``.
    mutating func beginRequest(automatic: Bool = true) -> Int {
        latest += 1
        isSearching = true
        hasAsked = true
        error = nil
        pendingIsAutomatic = automatic
        return latest
    }

    /// A request came back. Its answer is kept only while no load and no other request has begun since.
    ///
    /// - Parameters:
    ///   - request: The number ``beginRequest(automatic:)`` gave it.
    ///   - outcome: What it found, or how it failed.
    mutating func finish(_ request: Int, with outcome: Result<[NARACatalogResult], any Error>) {
        guard request == latest else { return }
        isSearching = false
        switch outcome {
        case .success(let found):
            results = found
            isAutomatic = pendingIsAutomatic
        case .failure(let failure):
            // The client throws the app's own errors. Were another to come, its text would be the system's (row L198).
            error = ((failure as? any ReadableError) ?? NARACatalogError.decodingError).errorDescription
        }
    }

    /// What ``isAutomatic`` becomes when the newest request finds something.
    private var pendingIsAutomatic = true
}
