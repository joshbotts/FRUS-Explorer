// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionGeneratedBlockType

/// The vocabulary of generated apparatus blocks (Authoring Phase 6, decision A11):
/// placeable `CollectionEntryKind.generated` entries whose content is computed from the
/// collection's resolved document set at resolve time — never authored, never stored.
///
/// The raw value is the persisted `CollectionEntry.generatedBlockType` string AND the
/// `.fruscollection` `generatedBlockType` key, so it must never be renamed. An unknown
/// raw value (written by a newer app version, via CloudKit sync or a shared file) reads
/// as `nil` here; the entry stays inert (see `CollectionEntry.generatedBlockType`) and
/// the resolver skips it — degraded, never corrupted.
///
/// Version history:
///   1.0 — Authoring Phase 6 (core): the five block types, display metadata, and the
///          default-position hint driving the Apparatus menu's live insertion point
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public and otherwise unchanged,
///          from `CollectionGeneratedBlocks.swift`, with the export payloads that name it; the blocks'
///          resolution stays in the app
///   1.2 — L58: `noteOnTheText`, the Note on the Text (the Collections design's §3.6), the first block that is not a
///          list of the collection's documents: the assembly writes it from the resolved entries
///          (`CollectionNoteOnTheText`), outside the block seam (the third review's J18), and it prints nothing when it
///          has nothing to say. `listsMembership` tells it from the five lists. A build before L58 keeps it as an inert
///          block, in its place, and prints nothing for it
///   1.3 — L51: `documentsCited`, *Documents Cited, Not Included* (the design's A4; the owner's title, Wave 6 prep): the
///          documents and pages the collection's documents cite and the collection does not hold. Placed before the
///          Note on the Text, so step 2 lists it with the other lists and the Note last. A build before L51 keeps it as
///          an inert block
///   1.4 — L52: `abbreviations`, *Abbreviations & Terms* (the design's A2; the owner's title, Wave 6 prep): each term of
///          its volume's list that the collection's documents link where the collection prints them, with the volume's
///          definition (decisions 172, 188 and 189). Placed before the Note on the Text, after *Documents Cited, Not
///          Included*. A build before L52 keeps it as an inert block
///   1.5 — L53: `archivalFilesCited`, *Archival Files Cited* (the design's A3, *Unprinted material cited*; the owner's
///          title, decision 196 and Wave 6 prep): the archival files the collection's documents' footnotes name, grouped
///          by file, each with the documents' notes and the editors' words, as the footnote grammar reads them at index
///          version 76 (decision 191). Placed before the Note on the Text, after *Abbreviations & Terms*. A build before
///          L53 keeps it as an inert block
public enum CollectionGeneratedBlockType: String, CaseIterable, Identifiable, Sendable {
    /// Deduplicated, sorted citations of every document in the collection.
    case bibliography
    /// The collection's documents in date order (the `document_dates` data).
    case chronology
    /// The archival collections the documents draw on, with NARA links where resolved.
    case archivalSources
    /// Persons mentioned across the collection's documents, rolled up by identity.
    case personsIndex
    /// The researcher's tags mapped to the documents that carry them.
    case thematicIndex
    /// *Documents Cited, Not Included* (L51; the design's A4): what the collection's documents cite and the collection
    /// does not hold, most cited first, each with the documents citing it, a page the index could not settle to one
    /// document named as its page (decision 190).
    case documentsCited
    /// *Abbreviations & Terms* (L52; the design's A2): each term of its volume's list that the collection's documents link
    /// in a part the collection prints, with the volume's definition and the documents that link it, one row for each
    /// volume's entry (the third review's J5) and each spelling (decision 189).
    case abbreviations
    /// *Archival Files Cited* (L53; the design's A3): the archival files the collection's documents' footnotes name, the
    /// unprinted material the editors point to, grouped by file, with each note that names it, as the footnote grammar
    /// reads them (`external_citations`): lot files and presidential library collections, the Department's central files
    /// by decimal number and by subject, and the Central Foreign Policy File (decision 191).
    case archivalFilesCited
    /// The Note on the Text (L58; the design's §3.6): the collection's statement of method, written from what its
    /// documents print — the compiler's titles and date lines, what is left out, who wrote the summaries and
    /// headnotes, the quoted passages and the labels reworded. Not a list of the documents: see `listsMembership`.
    case noteOnTheText

    public var id: String { rawValue }

    /// Whether the block is a list the block seam resolves from the collection's documents alone
    /// (`CollectionGeneratedBlocks.resolve`), printing *Nothing to list* when it finds nothing: every block but the
    /// Note on the Text, which needs every entry's resolved title, depth and switches and prints nothing when it has
    /// nothing to say (the third review's J18), so the assembly writes it from the resolved entries.
    public var listsMembership: Bool {
        self != .noteOnTheText
    }

    /// Where the Apparatus menu inserts a new block by default. The entry remains fully
    /// movable afterwards — this is an insertion hint, not a constraint.
    public enum DefaultPosition: Sendable {
        /// Inserted before the first entry (e.g. a chronology that opens the reader).
        case frontMatter
        /// Appended after the last entry (classic back-matter apparatus).
        case backMatter
    }

    /// The localized block title — used by the editors' rows and menus AND as the
    /// resolved block's rendered section title, so the artifact and the editor agree.
    public var displayName: String {
        switch self {
        case .bibliography:
            return String(localized: "collection.generated.bibliography",
                          defaultValue: "Bibliography")
        case .chronology:
            return String(localized: "collection.generated.chronology",
                          defaultValue: "Chronology")
        case .archivalSources:
            return String(localized: "collection.generated.archivalSources",
                          defaultValue: "Sources & Archives")
        case .personsIndex:
            return String(localized: "collection.generated.personsIndex",
                          defaultValue: "Persons Index")
        case .thematicIndex:
            return String(localized: "collection.generated.thematicIndex",
                          defaultValue: "Thematic Index")
        case .documentsCited:
            return String(localized: "collection.generated.documentsCited",
                          defaultValue: "Documents Cited, Not Included")
        case .abbreviations:
            return String(localized: "collection.generated.abbreviations",
                          defaultValue: "Abbreviations & Terms")
        case .archivalFilesCited:
            return String(localized: "collection.generated.archivalFilesCited",
                          defaultValue: "Archival Files Cited")
        case .noteOnTheText:
            return String(localized: "collection.generated.noteOnTheText",
                          defaultValue: "Note on the Text")
        }
    }

    /// SF Symbol for the editors' rows and the Apparatus menu.
    public var systemImage: String {
        switch self {
        case .bibliography:    return "books.vertical"
        case .chronology:      return "calendar"
        case .archivalSources: return "archivebox"
        case .personsIndex:    return "person.2"
        case .thematicIndex:   return "tag"
        // The cross-reference graph's own symbol: the block is the graph's outbound half, as a list (the design's A4).
        case .documentsCited:  return "point.3.connected.trianglepath.dotted"
        // The app's symbol for the editors' abbreviations: Browse's layer of them (`AnnotationCategory.symbol`) and the
        // glossary's lookup.
        case .abbreviations:   return "character.book.closed"
        // Sources & Archives' box, ringed: the archival block that lists what the notes point to, beside the one that
        // lists where the documents were printed from.
        case .archivalFilesCited: return "archivebox.circle"
        case .noteOnTheText:   return "text.book.closed"
        }
    }

    /// The default insertion position: a chronology reads naturally as front matter;
    /// every other apparatus block is classic back matter, the Note on the Text last of all, as it is added after
    /// every row the collection has (the design's §4.3).
    public var defaultPosition: DefaultPosition {
        switch self {
        case .chronology: return .frontMatter
        case .bibliography, .archivalSources, .personsIndex, .thematicIndex, .documentsCited, .abbreviations,
             .archivalFilesCited, .noteOnTheText:
            return .backMatter
        }
    }
}
