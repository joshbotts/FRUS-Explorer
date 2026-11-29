// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - RefDestination

/// The navigable destination of a TEI `<ref target>`: a case-for-case twin of the app's
/// `CrossRefDestination` (`FRUSCoreKit/TEI/FRUSURLScheme.swift`).
///
/// This is a Foundation-only twin of the app enum so the generators can reason about ref
/// navigation without linking the app. `CrossRefGrammar.resolveDestination` is written branch for
/// branch from `resolveCrossRefTarget`, and `CrossRefGrammarTests` pins it with a fixture table
/// drawn from the app's documented cases. The table is hard-coded and never calls the app, so
/// it cannot see the app's copy change: the twin had drifted on three branches — a footnote
/// anchor (`.footnote`, #988), a `mailto:` target and a whole volume (`.volume`, #1603) — until
/// #1693 brought it back. `CrossRefGrammarAppParityTests` (in `ResolvedEdgeIndexGeneratorTests`)
/// holds the two to each other over every branch, through FRUSCoreKit, which that target links.
///
/// > Note: Validation (`CrossRefGrammar.classifyForValidation`) does **not** use this type — a
/// > ref's navigability is a separate question from whether its target xml:id exists. A footnote
/// > anchor resolves to `.footnote` here yet is validated by anchor existence; a roman-numeral
/// > page is `.romanPage` here, and is valid or not by whether its `pg_` xml:id exists.
///
/// Version history:
///   1.0 — Session 6 (#240A): `document`, `page`, `external` and `unresolved`
///   1.1 — #1693: `footnote` (the app's since #988) and `volume` (since #1603)
///   1.2 — 2026-11-08: `indexEntry` (the app's the same day), which cites no document: the edge
///          and flow generators dropped an `inN` target at their document check before, so neither
///          output moves
///   1.3 — 2026-11-27 (L39): `romanPage` (the app's the same day), a page of the front matter, which
///          cites no document, as `.unresolved` cited none: neither generator's output moves
///   1.4 — 2026-11-29 (L72, #2075): `pageAnchor` (the app's the same day), a page break named by its
///          id, which cites no document, as `.unresolved` cited none: neither generator's output moves
public enum RefDestination: Equatable, Sendable {
    /// A FRUS document.
    case document(volumeId: String?, documentId: String)
    /// A specific footnote inside a FRUS document (#988). `anchor` is the note's TEI `xml:id`
    /// (`d748fn3`); `documentId` is the document holding it, which is where the reader's link goes
    /// and what the app's index stores as the reference's target (#1613).
    case footnote(volumeId: String?, documentId: String, anchor: String)
    /// A printed page in a volume.
    case page(volumeId: String?, page: Int)
    /// A page of a volume's front matter, numbered in Roman numerals (`#pg_III`): the app's since
    /// L39, which opens the division that begins on it. `page` is the number the numeral names.
    case romanPage(volumeId: String?, page: Int)
    /// A page break named by its `xml:id` and by no number (`#pg-seq-299-chart-1`, a chart of
    /// `frus1943CairoTehran`): the app's since L72, which opens what holds the break. Any page anchor
    /// that is neither arabic nor roman.
    case pageAnchor(volumeId: String?, anchor: String)
    /// A whole volume, not a document in it (#1603): a target with no `#` that is a volume's id
    /// (`frus1961-63v05`), as the target gives it. It may name a volume outside the catalogue.
    case volume(volumeId: String)
    /// An entry of a back-of-volume index (`#in2`), which a "See" reference names: the app's
    /// since 2026-11-08 (Lane 2 of the editors' annotations follow-ups plan). Not a document, so
    /// it cites none.
    case indexEntry(volumeId: String?, anchor: String)
    /// A non-FRUS absolute URL, or a `mailto:` address — opens outside the reader.
    case external(URL)
    /// Nothing navigable: same-document footnote/figure/table anchors, or an empty target.
    case unresolved

    /// The document this destination is a citation of, as the app's index stores it: a document,
    /// or the document holding a footnote (#1613, `SettledCrossReferenceTarget`); `nil` for a page,
    /// a whole volume, an address and nothing. `volumeId` is the destination's own: the target's
    /// prefix, else the volume it was resolved in, `nil` when that was `nil`.
    ///
    /// What the generators that count document-to-document references take, so the footnote case
    /// loses none of their edges: until #1693 the twin read a `dNfnM` anchor as `.document` of the
    /// note's document, and each kept only `.document`.
    public var citedDocument: (volumeId: String?, documentId: String)? {
        switch self {
        case .document(let volumeId, let documentId),
             .footnote(let volumeId, let documentId, _):
            return (volumeId, documentId)
        case .page, .romanPage, .pageAnchor, .volume, .indexEntry, .external, .unresolved:
            return nil
        }
    }
}

// MARK: - CrossRefGrammar

/// The FRUS cross-reference target grammar, mirrored from the app so the offline generators
/// classify `<ref target>` values exactly as the reading view navigates them.
///
/// Two app functions are mirrored:
///   - `resolveDestination` ≡ `FRUSURLScheme.resolveCrossRefTarget` (render-time navigation; in
///     FRUSCoreKit, which `FRUSURLSchemeHandler` forwards to), branch for branch since #1693: a
///     `mailto:` target is external, a target with no `#` that is a volume's id is `.volume`, and
///     a footnote anchor is `.footnote` under the app's widened pattern.
///   - `parseVolumePrefix` ≡ `FRUSDocumentParser.parseRefTarget` (index-time volume-id split).
///
/// Both are pure string transformations with no app dependencies. The app keeps its own copies;
/// `CrossRefKit` carries parity-tested twins, so a generator can classify a target without linking
/// FRUSCoreKit (the validator and the provenance flow generator do not link it).
///
/// Version history:
///   1.0 — Session 6 (#240A): `resolveDestination`, `parseVolumePrefix`
///   1.1 — #1693: `resolveDestination` takes the app's three later branches — `mailto:` (external),
///          a whole volume (`.volume`, #1603, through `isVolumeId(_:)`) and a footnote anchor
///          (`.footnote`, #988, on the widened `.*d\d+[A-Za-z]?` + `fn[\w-]*` pattern) — where it
///          read the first two as a document named after the target, and a footnote anchor as its
///          document when it was `dNfnM` and as a document named after the note when it was not
///   1.2 — 2026-11-08: an `inN` anchor is `.indexEntry`, as the app reads it the same day
///   1.3 — 2026-11-27 (L39): a roman-numeral page anchor (`pg_III`) is `.romanPage`, as the app
///          reads it the same day, where it was `.unresolved`
///   1.4 — 2026-11-29 (L72, #2075): any other page anchor (`pg-seq-299-chart-1`, `pg_313a`) is
///          `.pageAnchor`, a break named by its id, as the app reads it the same day, where it was
///          `.unresolved`
public enum CrossRefGrammar {

    // MARK: Navigation parity (mirrors resolveCrossRefTarget)

    /// Resolves a raw `<ref target>` to its navigable destination — a branch-for-branch mirror of
    /// FRUSCoreKit's `FRUSURLScheme.resolveCrossRefTarget(_:volumeId:)`.
    ///
    /// - `vol#anchor` prefixes override `volumeId`; bare `#anchor` keeps it.
    /// - A target with no `#` that is a volume's id (`frus1961-63v05`) is `.volume`. Any other
    ///   target with no `#` (`pg_1602`, an anchor printed without its `#`) is read as an anchor in
    ///   `volumeId`.
    /// - A footnote anchor (`d748fn3`, `cr_d6fn4`, `d705fn-sym1`) is `.footnote`, naming the
    ///   document that holds the note.
    /// - An `inN` anchor is an index's entry (`.indexEntry`).
    /// - `pg_313` / `pg313` / `page313` anchors resolve to a page number; a roman numeral
    ///   (`pg_XIII`, the front matter's numbering) is `.romanPage`, and any other page anchor
    ///   (`pg-seq-299-chart-1`, `pg_313a`) is `.pageAnchor`, a break named by its id.
    /// - Bare `fn…`/`note…`/`fig…`/`tbl…` anchors point within the current document and are
    ///   `.unresolved`.
    /// - Absolute `http(s)` URLs and `mailto:` addresses are `.external`.
    ///
    /// - Parameters:
    ///   - rawTarget: The verbatim `target` attribute value.
    ///   - volumeId: The volume the ref lives in (the same-volume default when no `vol#` prefix).
    /// - Returns: The classified navigation destination.
    public static func resolveDestination(
        _ rawTarget: String,
        volumeId: String?
    ) -> RefDestination {
        let target = rawTarget.trimmingCharacters(in: .whitespaces)
        // `mailto:` alongside http(s), as the app's copy has it: the front matter's
        // "mailto:history@state.gov" is an address, not a document.
        if target.hasPrefix("http://") || target.hasPrefix("https://")
            || target.hasPrefix("mailto:") {
            return URL(string: target).map { .external($0) } ?? .unresolved
        }

        var vol = volumeId
        var anchor = target
        if let hash = target.firstIndex(of: "#") {
            let prefix = String(target[..<hash])
            if !prefix.isEmpty { vol = prefix }
            anchor = String(target[target.index(after: hash)...])
        } else if isVolumeId(target) {
            return .volume(volumeId: target)
        }
        guard !anchor.isEmpty else { return .unresolved }

        let lower = anchor.lowercased()
        if lower.hasPrefix("pg") || lower.hasPrefix("page") {
            let digits = anchor.drop { !$0.isNumber }
            if !digits.isEmpty, digits.allSatisfy(\.isNumber), let page = Int(digits) {
                return .page(volumeId: vol, page: page)
            }
            // The app's rule since L39: a page of the front matter, `pg_III`.
            if let page = romanPage(ofAnchor: lower) {
                return .romanPage(volumeId: vol, page: page)
            }
            // The app's rule since L72: any other page anchor is a break named by its id.
            return .pageAnchor(volumeId: vol, anchor: anchor)
        }
        if lower.hasPrefix("fn") || lower.hasPrefix("note")
            || lower.hasPrefix("fig") || lower.hasPrefix("tbl") {
            return .unresolved
        }
        // The app's rule since 2026-11-08: an index entry's anchor, `in` and digits, the whole
        // anchor, which no document id has the shape of.
        if anchor.wholeMatch(of: /in\d+/) != nil {
            return .indexEntry(volumeId: vol, anchor: anchor)
        }
        // The app's pattern since #988: a section-prefixed or symbol-suffixed note id (`cr_d6fn4`,
        // `d705fn-sym1`) names its document as a plain one does. Anchored on `d\d+`, so a document
        // id that merely contains "fn" is not split.
        if let match = anchor.wholeMatch(of: /(.*d\d+[A-Za-z]?)fn[\w-]*/) {
            return .footnote(volumeId: vol, documentId: String(match.1), anchor: anchor)
        }
        return .document(volumeId: vol, documentId: anchor)
    }

    /// Whether `token` has the form of a volume's id: `frus` and then a digit, the year every
    /// volume id opens with (`frus1861`, `frus1969-76v41`, `frus1958-60v15-16mSupp1`) — a mirror
    /// of FRUSCoreKit's `FRUSURLScheme.isVolumeId(_:)`.
    ///
    /// - Parameter token: A target with no `#`.
    /// - Returns: `true` when the token has a volume id's form.
    static func isVolumeId(_ token: String) -> Bool {
        guard token.hasPrefix("frus") else { return false }
        return token.dropFirst(4).first?.isASCII == true && token.dropFirst(4).first?.isNumber == true
    }

    /// The number a page anchor's roman numeral names — a mirror of FRUSCoreKit's
    /// `FRUSURLScheme.romanPage(ofAnchor:)`, which reads the numeral with `PageNumber.parse(_:)`:
    /// `pg` or `page`, an optional `_`, and the letters `ivxlcdm` alone, summed as that parse sums
    /// them (a letter before a greater one is subtracted).
    ///
    /// - Parameter lowercasedAnchor: The anchor after its `#`, lowercased.
    /// - Returns: The number, or `nil` for any other anchor (`pg_313a`, `pg_`).
    static func romanPage(ofAnchor lowercasedAnchor: String) -> Int? {
        var numeral = Substring(lowercasedAnchor)
        if numeral.hasPrefix("page") {
            numeral = numeral.dropFirst(4)
        } else if numeral.hasPrefix("pg") {
            numeral = numeral.dropFirst(2)
        } else {
            return nil
        }
        if numeral.hasPrefix("_") { numeral = numeral.dropFirst() }
        let values: [Character: Int] = ["i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000]
        guard !numeral.isEmpty, numeral.allSatisfy({ values[$0] != nil }) else { return nil }
        var result = 0
        var previous = 0
        for letter in numeral.reversed() {
            let value = values[letter] ?? 0
            result += value < previous ? -value : value
            previous = value
        }
        return result > 0 ? result : nil
    }

    // MARK: Volume-prefix split (mirrors parseRefTarget)

    /// Extracts the leading `vol#` volume id from a raw target — a mirror of
    /// `FRUSDocumentParser.parseRefTarget(_:)` (index-time). Returns the original target unchanged
    /// plus the extracted volume id (`nil` for same-volume `#anchor` refs and `http…` URLs).
    ///
    /// - Parameter target: The verbatim `target` attribute value.
    /// - Returns: The original `target` and the extracted `volumeId`, if any.
    public static func parseVolumePrefix(_ target: String) -> (target: String, volumeId: String?) {
        guard !target.hasPrefix("#"), !target.hasPrefix("http") else {
            return (target, nil)
        }
        if let hashIndex = target.firstIndex(of: "#") {
            let volumeId = String(target[target.startIndex..<hashIndex])
            return (target, volumeId.isEmpty ? nil : volumeId)
        }
        return (target, nil)
    }
}
