// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// Same settings as… (L47; the Collections design's candidate 9, decision 164): one document's settings given to other
// documents of its collection. It writes fields 1.0 has and stores nothing new. The rule over values is here; the
// action on a document's row, its sheet and the writes to the SwiftData entries are the app's
// (`CollectionSameSettingsSheet.swift`).

// MARK: - CollectionEntryChoices

/// A document's own choices for the eight settings that cascade to it (L47; the third review's J1): its text depth, its
/// summary prompt, and its six Default / On / Off choices, which are its footnotes, archival source note, *See also*,
/// research notes, highlights and headnote. Each `nil` follows: the nearest section around the document that sets it,
/// else the collection.
///
/// **What *Same settings as…* copies is these eight and nothing else.** A document's title, its date line, which of its
/// notes and highlights print, and its headnote's text are never copied (J1): each names the source's own words or
/// records, and the kit takes a chosen note and a headnote by id with no check of their document
/// (`CollectionContentAssembly`), so a copy would print the source's under the target, and an edit of the target's
/// headnote, which deletes the draft it names, would delete the source's. So a target keeps its own: with research
/// notes on, its own notes print, all of them unless it has chosen some; with highlights on, its own; with a headnote
/// on, its own, written or stored.
///
/// **A choice that follows is copied as following** (the design's §4.2): the target's own value for that setting is
/// cleared, so it follows what is above it, as the source does. Where the two documents are in different sections, two
/// choices that follow can then print differently, as each section decides.
///
/// Version history:
///   1.0 — L47: initial implementation
public struct CollectionEntryChoices: Sendable, Equatable {
    /// `bodyDepthOverride`: a `CollectionBodyDepth` raw value.
    public var bodyDepth: String?
    /// `summaryPromptIdOverride`.
    public var summaryPromptId: UUID?
    /// `includeFootnotesOverride`.
    public var footnotes: Bool?
    /// `includeSourceNoteOverride`.
    public var sourceNote: Bool?
    /// `includeRelatedDocuments`, *See also*.
    public var seeAlso: Bool?
    /// `includeNotesOverride`.
    public var notes: Bool?
    /// `applyHighlightsOverride`.
    public var highlights: Bool?
    /// `includeHeadnote`, a document's headnote switch.
    public var headnote: Bool?

    /// The settings it holds, in the order a document's settings show them (``CollectionSetting``'s names): every
    /// setting a document can set, which is every setting but the opening, the collection's alone.
    public static let settings: [CollectionSetting] =
        [.bodyDepth, .summaryPrompt, .footnotes, .sourceNote, .seeAlso, .notes, .highlights, .headnotes]

    /// The choices, as given; each omitted one follows.
    public init(bodyDepth: String? = nil, summaryPromptId: UUID? = nil, footnotes: Bool? = nil,
                sourceNote: Bool? = nil, seeAlso: Bool? = nil, notes: Bool? = nil, highlights: Bool? = nil,
                headnote: Bool? = nil) {
        self.bodyDepth = bodyDepth
        self.summaryPromptId = summaryPromptId
        self.footnotes = footnotes
        self.sourceNote = sourceNote
        self.seeAlso = seeAlso
        self.notes = notes
        self.highlights = highlights
        self.headnote = headnote
    }

    /// A document entry's choices, as stored.
    ///
    /// - Parameter entry: The entry's values.
    public init(of entry: CollectionEntryExport) {
        self.init(bodyDepth: entry.bodyDepthOverride, summaryPromptId: entry.summaryPromptIdOverride,
                  footnotes: entry.includeFootnotesOverride, sourceNote: entry.includeSourceNoteOverride,
                  seeAlso: entry.includeRelatedDocuments, notes: entry.includeNotesOverride,
                  highlights: entry.applyHighlightsOverride, headnote: entry.includeHeadnote)
    }

    /// `entry` with these eight choices in place of its own, and every other field as it was: what *Same settings as…*
    /// makes of a target.
    ///
    /// - Parameter entry: The target's values.
    /// - Returns: The target after the copy.
    public func applied(to entry: CollectionEntryExport) -> CollectionEntryExport {
        var copy = entry
        copy.bodyDepthOverride = bodyDepth
        copy.summaryPromptIdOverride = summaryPromptId
        copy.includeFootnotesOverride = footnotes
        copy.includeSourceNoteOverride = sourceNote
        copy.includeRelatedDocuments = seeAlso
        copy.includeNotesOverride = notes
        copy.applyHighlightsOverride = highlights
        copy.includeHeadnote = headnote
        return copy
    }

    /// The settings of these eight whose choice differs from `other`'s, in ``settings``' order.
    public func differences(from other: CollectionEntryChoices) -> [CollectionSetting] {
        Self.settings.filter { setting in
            switch setting {
            case .bodyDepth:     return bodyDepth != other.bodyDepth
            case .summaryPrompt: return summaryPromptId != other.summaryPromptId
            case .footnotes:     return footnotes != other.footnotes
            case .sourceNote:    return sourceNote != other.sourceNote
            case .seeAlso:       return seeAlso != other.seeAlso
            case .notes:         return notes != other.notes
            case .highlights:    return highlights != other.highlights
            case .headnotes:     return headnote != other.headnote
            case .opening:       return false
            }
        }
    }
}

// MARK: - CollectionSameSettings

/// *Same settings as…* (L47; the design's candidate 9): which documents a source's settings can go to, and the line the
/// copy writes.
///
/// Version history:
///   1.0 — L47: initial implementation
public enum CollectionSameSettings {

    /// The documents of `entries` that can take `source`'s settings, in the outline's order: every document entry but
    /// the source itself. A document entered twice is two entries, and each can take them. A heading, a note block, a
    /// passage and an apparatus block set no document's settings, and an entry a newer build wrote is left as it is.
    ///
    /// - Parameters:
    ///   - source: The id of the document entry whose settings are given.
    ///   - entries: The collection's entries.
    public static func targets(for source: UUID, in entries: [CollectionEntryExport]) -> [CollectionEntryExport] {
        entries
            .filter { $0.id != source && $0.entryKind == .document && !$0.documentId.isEmpty }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    /// The line the copy writes where it was made, with *Undo* (L44's change line): "3 documents now have the same
    /// settings as The Long Telegram." Where every target already had them: "The 2 documents chosen already had…".
    ///
    /// - Parameters:
    ///   - count: How many documents took the settings.
    ///   - changed: How many of them had another choice for one of the eight before.
    ///   - source: The source's name, as its row shows it.
    public static func doneSentence(count: Int, changed: Int, source: String) -> String {
        guard changed > 0 else {
            return CountCopy.phrase(
                count,
                one: String(localized: "collection.sameSettings.done.unchanged.one",
                            defaultValue: "The %1$@ document chosen already had the same settings as %2$@."),
                many: String(localized: "collection.sameSettings.done.unchanged.many",
                             defaultValue: "The %1$@ documents chosen already had the same settings as %2$@."),
                then: [source])
        }
        return CountCopy.phrase(
            count,
            one: String(localized: "collection.sameSettings.done.one",
                        defaultValue: "%1$@ document now has the same settings as %2$@."),
            many: String(localized: "collection.sameSettings.done.many",
                         defaultValue: "%1$@ documents now have the same settings as %2$@."),
            then: [source])
    }
}
