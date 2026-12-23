// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - RISExporter

/// Formats FRUS citation metadata as an RIS record.
///
/// Uses `TY  - CHAP` (book chapter) which maps cleanly to an edited-volume
/// primary-source document in Zotero, Mendeley, and EndNoteX.
///
/// ## Example output
/// ```
/// TY  - CHAP
/// TI  - Memorandum of Conversation
/// T2  - Foreign Relations of the United States, 1969-1976, Volume I
/// A3  - Smith, Louis J.
/// A3  - Herschler, David H.
/// PB  - Government Printing Office
/// CY  - Washington, D.C.
/// PY  - 1972
/// UR  - https://history.state.gov/historicaldocuments/frus1969-76v01/d1
/// M2  - FRUS Document 1
/// ER  -
/// ```
///
/// The FRUS document number is emitted as `M2`, which Zotero's RIS import maps to
/// the **Extra** field — not `N1` (Notes). Using `N1` would create a spurious note
/// alongside the researcher's own notes on import. User research notes remain on
/// `N1`, which Zotero imports as proper child notes.
///
/// Version history:
///   1.0 — Session 86
///   1.1 — FRUS Explorer Light: moved into the kit, for the web edition's Cite, and imports Foundation
///          itself
///   1.2 — row L172 (the owner's answer 823): a page the volume gives no number has no `M2` line
public struct RISExporter: Sendable {

    public init() {}

    /// Returns an RIS string for the given FRUS document.
    ///
    /// - Parameters:
    ///   - document: Metadata for the specific document being cited.
    ///   - volume: Metadata for the containing volume.
    ///   - year: Effective publication year string (e.g. `"1972"` or `"n.d."`).
    ///   - url: Canonical URL, or `nil` if unavailable.
    public func export(
        document: FRUSDocumentMetadata,
        volume: FRUSVolumeMetadata,
        year: String,
        url: String?
    ) -> String {
        var lines: [String] = ["TY  - CHAP"]

        let title = document.header.isEmpty ? document.documentId : document.header
        lines.append("TI  - \(title)")
        lines.append("T2  - \(volume.title)")

        for editor in volume.editors {
            lines.append("A3  - \(editor)")
        }

        lines.append("PB  - \(volume.publisher)")
        lines.append("CY  - \(volume.publicationPlace)")
        lines.append("PY  - \(year)")

        if let url {
            lines.append("UR  - \(url)")
        }

        // FRUS document number → Zotero "Extra" (M2), not Notes (N1). A chapter, a front matter section or a
        // document FRUS prints without a number has none to give: the app's own id for the page
        // ("FRUS Document ch7") is no number of the volume's, and is not said (row L172).
        if let number = document.documentNumber, !number.isEmpty {
            lines.append("M2  - FRUS Document \(number)")
        }
        lines.append("ER  - ")

        return lines.joined(separator: "\n")
    }

    /// Renders an RIS record from a pre-built Zotero `Item`.
    ///
    /// Used by the collection Zotero export, whose pipeline produces `Item`s rather than
    /// raw `FRUSDocumentMetadata`. RIS imports into **Zotero desktop** via File → Import
    /// (no Better BibTeX plugin required); the iOS Zotero app has no RIS import, so on
    /// iOS the Zotero Web API path is used instead.
    ///
    /// `extra` lines map to `M2` (→ Zotero "Extra"); research notes map to `N1`
    /// (→ Zotero child notes); tags map to `KW` (→ Zotero tags).
    public func export(zoteroItem item: ZoteroJSONExporter.Item) -> String {
        var lines: [String] = ["TY  - \(Self.risType(for: item.itemType))"]
        lines.append("TI  - \(item.title)")
        if let bookTitle = item.bookTitle { lines.append("T2  - \(bookTitle)") }
        for creator in item.creators ?? [] {
            lines.append("\(Self.risCreatorTag(for: creator.creatorType))  - \(creator.name)")
        }
        if let publisher = item.publisher { lines.append("PB  - \(publisher)") }
        if let place = item.place { lines.append("CY  - \(place)") }
        if let date = item.date { lines.append("PY  - \(date)") }
        if let url = item.url { lines.append("UR  - \(url)") }
        for tag in item.tags ?? [] { lines.append("KW  - \(tag.tag)") }
        // Each Extra line is its own M2 so Zotero accumulates them (newlines within a
        // single RIS field would break parsing); M2 → Zotero "Extra", not Notes.
        if let extra = item.extra, !extra.isEmpty {
            for line in extra.split(separator: "\n", omittingEmptySubsequences: true) {
                lines.append("M2  - \(line)")
            }
        }
        for note in item.notes ?? [] { lines.append("N1  - \(note.note)") }
        lines.append("ER  - ")
        return lines.joined(separator: "\n")
    }

    private static func risType(for itemType: String) -> String {
        switch itemType {
        case "bookSection": return "CHAP"
        case "book":        return "BOOK"
        default:            return "GEN"
        }
    }

    private static func risCreatorTag(for creatorType: String) -> String {
        switch creatorType {
        case "author": return "AU"
        case "editor": return "A3"
        default:       return "A2"
        }
    }
}
