// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// Save as Template (L47; the Collections design's candidate 2, decision 164): step 1's seven settings kept under a
// name (decision 195, C2-4), listed in step 1 after the six for every collection, chosen as one of the six is, and
// renamed and deleted there. The rules over values are here; the record (`CollectionTemplate`) and the screens are the
// app's (`CollectionTemplate.swift`, `CollectionCompositionRows.swift`).

// MARK: - CollectionSavedTemplate

/// A template the reader saved: step 1's seven settings (``CollectionSetting/templateSettings``) under a name, for other
/// collections (L47; the design's candidate 2).
///
/// It holds step 1 alone, as each of the six does (C2-4, decision 195), so choosing one changes no apparatus (decision
/// 157). It has no suggested set: step 2's *Suggested for…* and the offer under its row name the six alone.
///
/// A collection stores what a template writes and never which template wrote it (the design's §4.3), so renaming or
/// deleting a saved template leaves every collection as it is, and a collection file carries the settings and not the
/// template (the design's §8.1, item 2).
///
/// Version history:
///   1.0 — L47: initial implementation
public struct CollectionSavedTemplate: Sendable, Equatable, Identifiable {
    /// The record's id.
    public var id: UUID
    /// The name the reader gave it. Not unique: two devices can save two of one name, as working corpora can.
    public var name: String
    /// The seven settings it writes.
    public var documents: CollectionDocumentSettings
    /// When it was saved or last renamed.
    public var lastModified: Date?

    /// A saved template, as given.
    public init(id: UUID, name: String, documents: CollectionDocumentSettings, lastModified: Date? = nil) {
        self.id = id
        self.name = name
        self.documents = documents
        self.lastModified = lastModified
    }
}

// MARK: - CollectionSavedTemplates

/// The rules step 1 reads saved templates by (L47): their order, which are in force, the row's words, when saving is
/// refused, a name, and a card's line.
///
/// **In force is a comparison of the seven,** as it is for the six (``CollectionPreset/matching(_:)``): a saved template
/// is drawn chosen where its seven equal the collection's, and nothing records which template a collection chose. The
/// six come first: where one of them is in force the row names it, and saving is refused, since a saved copy of it would
/// be drawn chosen beside it. Two saved templates can be in force at once only where two devices saved the same
/// settings; each is drawn chosen, which is true of each.
///
/// Version history:
///   1.0 — L47: initial implementation
public enum CollectionSavedTemplates {

    /// The order step 1 lists saved templates in: by name as the Finder sorts names, then by id, so two devices list one
    /// set alike.
    public static func sorted(_ templates: [CollectionSavedTemplate]) -> [CollectionSavedTemplate] {
        templates.sorted { lhs, rhs in
            switch lhs.name.localizedStandardCompare(rhs.name) {
            case .orderedAscending:  return true
            case .orderedDescending: return false
            case .orderedSame:       return lhs.id.uuidString < rhs.id.uuidString
            }
        }
    }

    /// The saved templates whose seven equal `settings`, in step 1's order: those step 1 draws chosen. An opening of the
    /// author's title reads as the citation's, as ``CollectionDocumentSettings/differences(from:)`` reads it.
    ///
    /// - Parameters:
    ///   - settings: The collection's seven.
    ///   - templates: The saved templates.
    public static func inForce(_ settings: CollectionDocumentSettings,
                               among templates: [CollectionSavedTemplate]) -> [CollectionSavedTemplate] {
        sorted(templates).filter { settings.differences(from: $0.documents).isEmpty }
    }

    /// Step 1's row's words, with the saved templates (L47): one of the six in force by its name; else a saved template
    /// in force by its name; else what the six's comparison says, *Like Full text as printed · 2 differ*, since the
    /// nearest is read among the six alone (``CollectionPreset/nearest(to:)``).
    ///
    /// - Parameters:
    ///   - settings: The collection's seven.
    ///   - templates: The saved templates.
    public static func summary(of settings: CollectionDocumentSettings,
                               saved templates: [CollectionSavedTemplate]) -> String {
        let state = CollectionDocumentsState(settings)
        if case .like = state, let saved = inForce(settings, among: templates).first {
            return saved.name
        }
        return state.summary
    }

    /// Why `settings` cannot be saved as a template, or `nil` where they can: they are already one of the six's or a
    /// saved template's, and a second template of the same seven would be drawn chosen beside it.
    ///
    /// - Parameters:
    ///   - settings: The collection's seven.
    ///   - templates: The saved templates.
    /// - Returns: The line said under *Save as Template…*, which is then not offered.
    public static func saveRefusal(for settings: CollectionDocumentSettings,
                                   saved templates: [CollectionSavedTemplate]) -> String? {
        let name: String
        if let preset = CollectionPreset.matching(settings) {
            name = preset.displayName
        } else if let saved = inForce(settings, among: templates).first {
            name = saved.name
        } else {
            return nil
        }
        return String(localized: "collection.savedTemplate.refusal",
                      defaultValue: "\(name) already has these settings. Change one to save a template of your own.")
    }

    /// The name Save and Rename write: the text trimmed, or `nil` where nothing is left, which neither writes.
    public static func validName(_ text: String) -> String? {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    /// A saved template's card's line, in the six's words (``CollectionPreset/subtitle``): what each document prints,
    /// then which line leads. *Full text · footnotes · notes · the citation leads*. Highlights are named only where the
    /// depth prints the text (``CollectionBodyDepth/printsText``: the full text, or L46's selected passages), the two
    /// depths that draw them.
    ///
    /// - Parameter settings: The template's seven.
    public static func documentsLine(_ settings: CollectionDocumentSettings) -> String {
        var items: [String] = []
        switch settings.bodyDepth {
        case .full:
            items.append(String(localized: "collection.savedTemplate.line.full", defaultValue: "Full text"))
        case .summaryOnly:
            items.append(String(localized: "collection.savedTemplate.line.summary", defaultValue: "A summary of each"))
        case .index:
            items.append(String(localized: "collection.savedTemplate.line.index", defaultValue: "The citation alone"))
        case .selectedPassages:
            items.append(String(localized: "collection.savedTemplate.line.passages", defaultValue: "Selected passages"))
        }
        if settings.footnotes {
            items.append(String(localized: "collection.savedTemplate.line.footnotes", defaultValue: "footnotes"))
        }
        if settings.sourceNote {
            items.append(String(localized: "collection.savedTemplate.line.sourceNotes", defaultValue: "source notes"))
        }
        if settings.notes {
            items.append(String(localized: "collection.savedTemplate.line.notes", defaultValue: "notes"))
        }
        if settings.highlights && settings.bodyDepth.printsText {
            items.append(String(localized: "collection.savedTemplate.line.highlights", defaultValue: "highlights"))
        }
        if settings.headnotes {
            items.append(String(localized: "collection.savedTemplate.line.headnotes", defaultValue: "headnotes"))
        }
        items.append(settings.opening == .volumeHeading
            ? String(localized: "collection.savedTemplate.line.headingLeads", defaultValue: "the volume’s heading leads")
            : String(localized: "collection.savedTemplate.line.citationLeads", defaultValue: "the citation leads"))
        return items.joined(separator: " · ")
    }

    /// The line a save writes where it was made, with *Undo* (L44's change line): "Saved Course reader. It is listed
    /// here for every collection, on each of your devices."
    public static func savedSentence(name: String) -> String {
        String(localized: "collection.savedTemplate.saved",
               defaultValue: "Saved \(name). It is listed here for every collection, on each of your devices.")
    }

    /// The line a delete writes where it was made, with *Undo*: "Deleted Course reader. Every collection keeps the
    /// settings it has." A collection keeps what a template wrote, since it never records which template wrote it.
    public static func deletedSentence(name: String) -> String {
        String(localized: "collection.savedTemplate.deleted",
               defaultValue: "Deleted \(name). Every collection keeps the settings it has.")
    }
}
