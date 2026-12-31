// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionToCStyle

/// Controls what label appears for each document in the collection table of contents.
///
/// Version history:
///   1.0 — Session 128: introduced alongside `CollectionExportOptions`
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit with the export's other
///          payloads and options, public
public enum CollectionToCStyle: String, CaseIterable, Identifiable, Sendable {
    /// Use the formatted `history.state.gov`-style citation string (default).
    case citation
    /// Use the document's heading and dateline extracted from the TEI body.
    case headerAndDateline

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .citation:          return String(localized: "export.tocStyle.citation",
                                               defaultValue: "Citation")
        case .headerAndDateline: return String(localized: "export.tocStyle.headerAndDateline",
                                               defaultValue: "Header & Dateline")
        }
    }
}

// MARK: - CollectionPreset

/// A starting point for a `Collection`'s settings, which the app calls a **template** (Composer redesign 4a), taken in
/// two steps since L44 (the Collections design's §4.3, on the owner's direction of 2026-11-25): **Documents**, how each
/// document is presented, then **Apparatus**, what is added around the documents.
///
/// - **Step 1, `documents`,** sets seven of the collection's settings and nothing else
///   (``CollectionSetting/templateSettings``). The app writes the seven in view and says what changed, with *Undo*.
/// - **Step 2, `suggestedApparatus`,** is what decision 139's template added, now only suggested for it: the contents
///   list's style, the word cloud and the blocks, each set with the Note on the Text (the design's §4.3). Choosing in
///   step 1 does not change step 2 (decision 157). Step 2's shortcuts (``CollectionApparatusShortcut``) and its row's one
///   tap (``CollectionApparatusSettings/offer(documents:apparatus:)``) bring a suggested set in.
///
/// Six templates: decision 139's table divided, each case a document recipe with its suggested apparatus. Three are
/// renamed for what step 1 now does (decision 167): *Summaries*, *Citations with source notes* and *Full text with
/// everything*. The volume's heading leads in four and the citation in the two *Citations* templates (decision 158).
/// No two templates write the same seven settings, since *in force* is a comparison of the seven (``matching(_:)``):
/// two such templates would both be drawn active. A template is never stored, only what it writes, so renaming or
/// changing one leaves every existing collection as it was.
///
/// The rules run over values (``CollectionDocumentSettings``, ``CollectionApparatusSettings``) and are FRUSCoreKit's;
/// the writes to a SwiftData `Collection` and its outline are the app's (`CollectionExporter+App.swift`,
/// `CollectionOutline+App.swift`). A host with collections of its own reads the same rules.
///
/// Version history:
///   1.0 — Composer redesign 4a: the four presets
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with `recipe` and
///          `Recipe` public; `applyFields(to:)` and `matches(_:)` stay in the app
///   1.2 — 2026-11-18 (L25, decision 139): six templates named for what they do replace the four
///          (`teachingReader`, `briefingPacket`, `sourceDossier`, `scholarlyEdition`), each string
///          under a new `collection.preset.*` key; a summary-only template now leaves highlights off
///   1.3 — L44 (the design's §4.3; decisions 157, 158 and 167): `Recipe` divided into `documents`, step 1's seven
///          settings with *Opening* among them, and `suggestedApparatus`, step 2's, each set with the Note on the Text;
///          three cases renamed, with their keys (`summaries`, `citationsWithSourceNotes`, `fullTextWithEverything`);
///          a card's line says what the documents print and `needs` what the template needs (decision 192); the
///          chip's `shortName` and `shortTag` are gone, since the iPhone draws step 1's templates as rows; `matching(_:)`,
///          `nearest(to:)` and `suggestionOrder(for:)`
public enum CollectionPreset: String, CaseIterable, Identifiable, Sendable {
    /// The full text as the volume prints it, with its footnotes and source notes.
    case fullTextAsPrinted
    /// The full text with each document's source note and the researcher's notes, highlights and headnotes.
    case fullTextWithAnnotations
    /// A summary of each document in place of its text, with the researcher's notes: decision 139's *Summaries with
    /// overview*, renamed by decision 167, since the overview is step 2's.
    case summaries
    /// Each document's citation alone, with the researcher's notes.
    case citationsWithNotes
    /// Each document's citation alone, with its archival source note: decision 139's *Citations with archival
    /// sources*, renamed by decision 167, since the archives are step 2's.
    case citationsWithSourceNotes
    /// The full text with every option on: decision 139's *Everything included*, renamed by decision 167, since the
    /// five blocks are step 2's.
    case fullTextWithEverything

    public var id: String { rawValue }

    /// The template's name: how it presents the documents.
    public var displayName: String {
        switch self {
        case .fullTextAsPrinted:
            return String(localized: "collection.preset.fullTextAsPrinted",
                          defaultValue: "Full text as printed")
        case .fullTextWithAnnotations:
            return String(localized: "collection.preset.fullTextWithAnnotations",
                          defaultValue: "Full text with your annotations")
        case .summaries:
            return String(localized: "collection.preset.summaries",
                          defaultValue: "Summaries")
        case .citationsWithNotes:
            return String(localized: "collection.preset.citationsWithNotes",
                          defaultValue: "Citations with your notes")
        case .citationsWithSourceNotes:
            return String(localized: "collection.preset.citationsWithSourceNotes",
                          defaultValue: "Citations with source notes")
        case .fullTextWithEverything:
            return String(localized: "collection.preset.fullTextWithEverything",
                          defaultValue: "Full text with everything")
        }
    }

    /// A one-line summary of what each document prints, under the template's name: step 1's settings, never the
    /// apparatus, which is step 2's.
    public var subtitle: String {
        switch self {
        case .fullTextAsPrinted:
            return String(localized: "collection.preset.fullTextAsPrinted.documents",
                          defaultValue: "Full text · footnotes · source notes")
        case .fullTextWithAnnotations:
            return String(localized: "collection.preset.fullTextWithAnnotations.documents",
                          defaultValue: "Full text · source notes · notes · highlights · headnotes")
        case .summaries:
            return String(localized: "collection.preset.summaries.documents",
                          defaultValue: "A summary of each · notes")
        case .citationsWithNotes:
            return String(localized: "collection.preset.citationsWithNotes.documents",
                          defaultValue: "The citation alone · notes")
        case .citationsWithSourceNotes:
            return String(localized: "collection.preset.citationsWithSourceNotes.documents",
                          defaultValue: "The citation alone · source notes")
        case .fullTextWithEverything:
            return String(localized: "collection.preset.fullTextWithEverything.documents",
                          defaultValue: "Full text · every option")
        }
    }

    /// What the template needs to print as its name says, said on its card (decision 192: "L44's cards may also say a
    /// template's needs"), or `nil` where it needs nothing. A summary prints where one is stored and is written by Apple
    /// Intelligence where none is (#2018); a headnote prints only where the document has one, written or generated (the
    /// design's §4.4).
    public var needs: String? {
        switch self {
        case .summaries:
            return String(localized: "collection.preset.summaries.needs",
                          defaultValue: "Needs a summary prompt, and Apple Intelligence for a document with no summary yet.")
        case .fullTextWithAnnotations, .fullTextWithEverything:
            return String(localized: "collection.preset.headnotes.needs",
                          defaultValue: "A headnote prints only where the document has one.")
        case .fullTextAsPrinted, .citationsWithNotes, .citationsWithSourceNotes:
            return nil
        }
    }

    /// The template's symbol, for its menu item and its card. Each exists from macOS 14 and iOS 17 at the latest, so
    /// on every system the app runs on (`book.pages` is the newest, from 2023).
    public var systemImage: String {
        switch self {
        case .fullTextAsPrinted:        return "book.pages"
        case .fullTextWithAnnotations:  return "highlighter"
        case .summaries:                return "sparkles"
        case .citationsWithNotes:       return "list.bullet.clipboard"
        case .citationsWithSourceNotes: return "archivebox"
        case .fullTextWithEverything:   return "books.vertical"
        }
    }

    /// Step 1: the seven settings the template writes, decision 139's table with decision 158's openings.
    public var documents: CollectionDocumentSettings {
        switch self {
        case .fullTextAsPrinted:
            return CollectionDocumentSettings(opening: .volumeHeading, bodyDepth: .full, footnotes: true,
                                              sourceNote: true, notes: false, highlights: false, headnotes: false)
        case .fullTextWithAnnotations:
            return CollectionDocumentSettings(opening: .volumeHeading, bodyDepth: .full, footnotes: false,
                                              sourceNote: true, notes: true, highlights: true, headnotes: true)
        case .summaries:
            return CollectionDocumentSettings(opening: .volumeHeading, bodyDepth: .summaryOnly, footnotes: false,
                                              sourceNote: false, notes: true, highlights: false, headnotes: false)
        case .citationsWithNotes:
            return CollectionDocumentSettings(opening: .citation, bodyDepth: .index, footnotes: false,
                                              sourceNote: false, notes: true, highlights: false, headnotes: false)
        case .citationsWithSourceNotes:
            return CollectionDocumentSettings(opening: .citation, bodyDepth: .index, footnotes: false,
                                              sourceNote: true, notes: false, highlights: false, headnotes: false)
        case .fullTextWithEverything:
            return CollectionDocumentSettings(opening: .volumeHeading, bodyDepth: .full, footnotes: true,
                                              sourceNote: true, notes: true, highlights: true, headnotes: true)
        }
    }

    /// Step 2: the apparatus suggested for the template, decision 139's table, each set with the Note on the Text (the
    /// design's §4.3). No set gains a block of the design's §8.2 (decision 173).
    public var suggestedApparatus: CollectionApparatusSettings {
        switch self {
        case .fullTextAsPrinted:
            return CollectionApparatusSettings(contentsStyle: .citation, wordCloud: false,
                                               blocks: [.bibliography, .archivalSources, .noteOnTheText])
        case .fullTextWithAnnotations:
            return CollectionApparatusSettings(contentsStyle: .headerAndDateline, wordCloud: false,
                                               blocks: [.chronology, .personsIndex, .noteOnTheText])
        case .summaries:
            return CollectionApparatusSettings(contentsStyle: .headerAndDateline, wordCloud: true,
                                               blocks: [.chronology, .thematicIndex, .noteOnTheText])
        case .citationsWithNotes:
            return CollectionApparatusSettings(contentsStyle: .citation, wordCloud: false,
                                               blocks: [.bibliography, .thematicIndex, .noteOnTheText])
        case .citationsWithSourceNotes:
            return CollectionApparatusSettings(contentsStyle: .citation, wordCloud: false,
                                               blocks: [.archivalSources, .personsIndex, .noteOnTheText])
        case .fullTextWithEverything:
            return CollectionApparatusSettings(contentsStyle: .citation, wordCloud: true,
                                               blocks: [.bibliography, .chronology, .archivalSources, .personsIndex,
                                                        .thematicIndex, .noteOnTheText])
        }
    }

    /// The template whose seven settings are `settings`, if one's are: the template *in force*, whose card is drawn
    /// chosen. A comparison and not a record, since nothing stores which template was chosen.
    public static func matching(_ settings: CollectionDocumentSettings) -> CollectionPreset? {
        allCases.first { $0.documents == settings }
    }

    /// The template nearest `settings`, with the settings that differ from it in step 1's order: the fewest differences,
    /// and of two templates as near, the one earlier in the grid. A new collection (decision 159) equals none, and ties
    /// at two between *Full text as printed* and *Summaries* (the third review's J26), so it reads as like the first.
    public static func nearest(to settings: CollectionDocumentSettings)
        -> (preset: CollectionPreset, differences: [CollectionSetting]) {
        var best = (preset: CollectionPreset.fullTextAsPrinted,
                    differences: settings.differences(from: CollectionPreset.fullTextAsPrinted.documents))
        for preset in allCases.dropFirst() {
            let differences = settings.differences(from: preset.documents)
            if differences.count < best.differences.count { best = (preset, differences) }
        }
        return best
    }

    /// The templates in the order step 2's *Suggested for…* lists them (decision 168): the one for these documents
    /// first, the template in force or else the nearest, then the rest in the grid's order.
    public static func suggestionOrder(for settings: CollectionDocumentSettings) -> [CollectionPreset] {
        let first = nearest(to: settings).preset
        return [first] + allCases.filter { $0 != first }
    }
}

// MARK: - CollectionSetting

/// One of a collection's settings that a template, a section or a document can set (L44): one name for each, wherever
/// it shows (the design's §5.2), so step 1, a section's sheet, a document's settings and the lines that say what changed
/// or differs read one word.
///
/// Version history:
///   1.0 — L44: initial implementation
public enum CollectionSetting: String, CaseIterable, Sendable {
    /// Which line leads a document: the collection's alone.
    case opening
    /// How much of each document prints.
    case bodyDepth
    /// The prompt a summary is written under.
    case summaryPrompt
    /// The volume's footnotes.
    case footnotes
    /// The document's archival source note.
    case sourceNote
    /// The *See also* line under a document.
    case seeAlso
    /// The researcher's notes.
    case notes
    /// The researcher's highlights, drawn in the text.
    case highlights
    /// A headnote above the document.
    case headnotes

    /// The seven a document template sets, in step 1's order (the design's §4.3): *Opening*, then 1.0's *Document
    /// content* and *Your annotations*.
    public static let templateSettings: [CollectionSetting] =
        [.opening, .bodyDepth, .footnotes, .sourceNote, .notes, .highlights, .headnotes]

    /// The setting's name, as every control that sets it is labelled.
    public var displayName: String {
        switch self {
        case .opening:
            return String(localized: "collection.setting.opening", defaultValue: "Opening")
        case .bodyDepth:
            return String(localized: "collection.setting.bodyDepth", defaultValue: "Body depth")
        case .summaryPrompt:
            return String(localized: "collection.setting.summaryPrompt", defaultValue: "Summary prompt")
        case .footnotes:
            return String(localized: "collection.setting.footnotes", defaultValue: "Footnotes")
        case .sourceNote:
            return String(localized: "collection.setting.sourceNote", defaultValue: "Archival source note")
        case .seeAlso:
            return String(localized: "collection.setting.seeAlso", defaultValue: "See also")
        case .notes:
            return String(localized: "collection.setting.notes", defaultValue: "Research notes")
        case .highlights:
            return String(localized: "collection.setting.highlights", defaultValue: "Highlights in body")
        case .headnotes:
            return String(localized: "collection.setting.headnotes", defaultValue: "Headnotes")
        }
    }

    /// "On" or "Off", the words a switch's value is said in wherever a line names it.
    public static func onOff(_ value: Bool) -> String {
        value
            ? String(localized: "collection.setting.on", defaultValue: "On")
            : String(localized: "collection.setting.off", defaultValue: "Off")
    }

    /// What a choice that follows says it follows (the design's §4.2): *Follow the section: On*, where a section above
    /// sets the value, else *Follow the collection: Off*. A section's own choice follows the sections around it, and a
    /// document's the sections it is in; the collection always sets a value, so nothing reads *Not set above*.
    ///
    /// - Parameters:
    ///   - value: The words for the value in force there, such as ``onOff(_:)``'s.
    ///   - fromSection: Whether a section above sets it, rather than the collection.
    /// - Returns: The choice's words.
    public static func follows(_ value: String, fromSection: Bool) -> String {
        fromSection
            ? String(localized: "collection.setting.followSection", defaultValue: "Follow the section: \(value)")
            : String(localized: "collection.setting.followCollection", defaultValue: "Follow the collection: \(value)")
    }
}

// MARK: - CollectionDocumentSettings

/// The seven settings a document template sets (step 1; ``CollectionSetting/templateSettings``), as a collection holds
/// them or a template writes them (L44). The cascade below the collection, a section's or a document's own value, is not
/// among them: a template never touches it (the design's §4.3).
///
/// Version history:
///   1.0 — L44: initial implementation
public struct CollectionDocumentSettings: Sendable, Equatable {
    /// Which line leads a document with no title of the author's: the citation or the volume's heading.
    public var opening: CollectionDocumentPlan.Opening
    /// How much of each document prints.
    public var bodyDepth: CollectionBodyDepth
    /// Whether the volume's footnotes print.
    public var footnotes: Bool
    /// Whether each document's archival source note prints.
    public var sourceNote: Bool
    /// Whether the researcher's notes print.
    public var notes: Bool
    /// Whether the researcher's highlights are drawn in the text.
    public var highlights: Bool
    /// Whether a document prints its headnote by default.
    public var headnotes: Bool

    /// The seven settings, as given.
    public init(opening: CollectionDocumentPlan.Opening, bodyDepth: CollectionBodyDepth, footnotes: Bool,
                sourceNote: Bool, notes: Bool, highlights: Bool, headnotes: Bool) {
        self.opening = opening
        self.bodyDepth = bodyDepth
        self.footnotes = footnotes
        self.sourceNote = sourceNote
        self.notes = notes
        self.highlights = highlights
        self.headnotes = headnotes
    }

    /// A collection's seven, read from its values as its export reads them (``CollectionExportOptions/init(composing:)``):
    /// an absent field at the model's default, the footnote pair derived from the legacy `footnoteStyle` where it is
    /// unset, and an absent opening as the citation leading, 1.0's.
    ///
    /// - Parameter collection: The collection's values.
    public init(composing collection: CollectionExport) {
        let options = CollectionExportOptions(composing: collection)
        self.init(opening: options.volumeHeadingLeads ? .volumeHeading : .citation,
                  bodyDepth: CollectionBodyDepth(rawValue: collection.defaultBodyDepth ?? "full") ?? .full,
                  footnotes: options.includeFootnotes, sourceNote: options.includeSourceNote,
                  notes: options.includeNotes, highlights: options.applyHighlights,
                  headnotes: options.includeHeadnoteDefault)
    }

    /// The settings of these seven that differ from `other`'s, in step 1's order. An opening of the author's title
    /// reads as the citation's, as a collection's absent opening does: a collection never sets the title's.
    public func differences(from other: CollectionDocumentSettings) -> [CollectionSetting] {
        CollectionSetting.templateSettings.filter { setting in
            switch setting {
            case .opening:     return (opening == .volumeHeading) != (other.opening == .volumeHeading)
            case .bodyDepth:   return bodyDepth != other.bodyDepth
            case .footnotes:   return footnotes != other.footnotes
            case .sourceNote:  return sourceNote != other.sourceNote
            case .notes:       return notes != other.notes
            case .highlights:  return highlights != other.highlights
            case .headnotes:   return headnotes != other.headnotes
            case .summaryPrompt, .seeAlso: return false
            }
        }
    }

    /// The words for one setting's value here: an opening's or a body depth's name, or *On* or *Off*. Empty for a
    /// setting a template does not set.
    public func valueName(of setting: CollectionSetting) -> String {
        switch setting {
        case .opening:     return Self.openingName(opening)
        case .bodyDepth:   return bodyDepth.displayName
        case .footnotes:   return CollectionSetting.onOff(footnotes)
        case .sourceNote:  return CollectionSetting.onOff(sourceNote)
        case .notes:       return CollectionSetting.onOff(notes)
        case .highlights:  return CollectionSetting.onOff(highlights)
        case .headnotes:   return CollectionSetting.onOff(headnotes)
        case .summaryPrompt, .seeAlso: return ""
        }
    }

    /// The two openings a collection offers, in the words its picker shows.
    public static func openingName(_ opening: CollectionDocumentPlan.Opening) -> String {
        switch opening {
        case .volumeHeading:
            return String(localized: "composition.opening.volumeHeading", defaultValue: "The volume’s heading leads")
        case .citation, .title:
            return String(localized: "composition.opening.citation", defaultValue: "The citation leads")
        }
    }

    /// The line step 1 shows after a template is chosen (the design's §4.3): what changed, old to new — "Changed
    /// Footnotes from On to Off and Research notes from Off to On." — or that nothing did.
    ///
    /// - Parameter new: The settings after the choice.
    /// - Returns: The line.
    public func changeSentence(to new: CollectionDocumentSettings) -> String {
        let items = new.differences(from: self).map { setting in
            let name = setting.displayName, old = valueName(of: setting), now = new.valueName(of: setting)
            return String(localized: "collection.template.change.item",
                          defaultValue: "\(name) from \(old) to \(now)")
        }
        guard !items.isEmpty else {
            return String(localized: "collection.template.change.none",
                          defaultValue: "Nothing changed: this collection’s documents already had these settings.")
        }
        let list = CollectionTemplateWords.joined(items)
        return String(localized: "collection.template.change.sentence", defaultValue: "Changed \(list).")
    }
}

// MARK: - CollectionDocumentsState

/// What step 1's row, the Mac's New Collection menu and step 1's line under its templates say of a collection's
/// documents (L44; the design's §4.3): the template in force, or the nearest one and how many settings differ from it.
///
/// Version history:
///   1.0 — L44: initial implementation
public enum CollectionDocumentsState: Equatable, Sendable {
    /// The documents are this template's.
    case template(CollectionPreset)
    /// The documents are no template's: like this one but for `differences`.
    case like(CollectionPreset, differences: [CollectionSetting])

    /// The state of `settings`: the template that matches, else the nearest.
    public init(_ settings: CollectionDocumentSettings) {
        if let preset = CollectionPreset.matching(settings) {
            self = .template(preset)
        } else {
            let nearest = CollectionPreset.nearest(to: settings)
            self = .like(nearest.preset, differences: nearest.differences)
        }
    }

    /// The template named: the one in force or the nearest.
    public var preset: CollectionPreset {
        switch self {
        case .template(let preset), .like(let preset, _): return preset
        }
    }

    /// The row's words: *Full text as printed*, or *Like Full text as printed · 2 differ*.
    public var summary: String {
        switch self {
        case .template(let preset):
            return preset.displayName
        case .like(let preset, let differences):
            return CountCopy.phrase(
                differences.count,
                one: String(localized: "collection.documents.like.one", defaultValue: "Like %2$@ · %1$@ differs"),
                many: String(localized: "collection.documents.like.many", defaultValue: "Like %2$@ · %1$@ differ"),
                then: [preset.displayName])
        }
    }

    /// The line under step 1's templates for documents no template's equal, naming each setting that differs and its
    /// value here: "Like Full text as printed, except Archival source note, Off, and Research notes, On." `nil` where
    /// a template is in force.
    ///
    /// - Parameter settings: The collection's seven, whose values the line names.
    public func differencesSentence(_ settings: CollectionDocumentSettings) -> String? {
        guard case .like(let preset, let differences) = self else { return nil }
        let items = differences.map { setting in
            let name = setting.displayName, value = settings.valueName(of: setting)
            return String(localized: "collection.documents.difference.item", defaultValue: "\(name), \(value)")
        }
        let list = CollectionTemplateWords.joined(items)
        let template = preset.displayName
        return String(localized: "collection.documents.differences",
                      defaultValue: "Like \(template), except \(list).")
    }
}

// MARK: - CollectionApparatusSettings

/// Step 2's state (L44; the design's §4.3): the contents list's style and the word-cloud overview, as 1.0 stores them,
/// and the blocks the outline has a row of. A block's tick is not a setting: it says the outline has that block's row.
///
/// Version history:
///   1.0 — L44: initial implementation
public struct CollectionApparatusSettings: Sendable, Equatable {
    /// The contents list's style. The list always prints.
    public var contentsStyle: CollectionToCStyle
    /// Whether the word-cloud overview prints.
    public var wordCloud: Bool
    /// The block types the outline has a row of, whatever their places.
    public var blocks: Set<CollectionGeneratedBlockType>

    /// The settings, as given.
    public init(contentsStyle: CollectionToCStyle, wordCloud: Bool, blocks: Set<CollectionGeneratedBlockType>) {
        self.contentsStyle = contentsStyle
        self.wordCloud = wordCloud
        self.blocks = blocks
    }

    /// The blocks in step 2's order, the block types' own (`allCases`).
    public var orderedBlocks: [CollectionGeneratedBlockType] {
        CollectionGeneratedBlockType.allCases.filter { blocks.contains($0) }
    }

    /// Step 2's row's words, what the collection has: "Contents by citation · Bibliography · Note on the Text".
    public var summary: String {
        let contents: String
        switch contentsStyle {
        case .citation:
            contents = String(localized: "collection.apparatus.contents.citation", defaultValue: "Contents by citation")
        case .headerAndDateline:
            contents = String(localized: "collection.apparatus.contents.heading",
                              defaultValue: "Contents by heading and dateline")
        }
        var parts = [contents]
        if wordCloud {
            parts.append(String(localized: "collection.apparatus.wordCloud", defaultValue: "Word cloud"))
        }
        parts += orderedBlocks.map(\.displayName)
        return parts.joined(separator: " · ")
    }

    /// What step 2's row offers in one tap (decision 157; the third review's J14): where the collection's documents are
    /// a template's, that template's suggested set **added** to what the collection has — the blocks it lacks, and the
    /// word cloud where the set has it — and nothing removed, so the tap takes away nothing the author placed. The
    /// contents list's style is left as it is, since a style is replaced, never added; *Suggested for…* in step 2 sets
    /// it. `nil` where the documents are no template's, or the collection already has the whole set.
    ///
    /// - Parameters:
    ///   - documents: The collection's seven.
    ///   - apparatus: The collection's apparatus now.
    /// - Returns: The template, and the apparatus after the tap.
    public static func offer(documents: CollectionDocumentSettings, apparatus: CollectionApparatusSettings)
        -> (preset: CollectionPreset, adding: CollectionApparatusSettings)? {
        guard let preset = CollectionPreset.matching(documents) else { return nil }
        let suggested = preset.suggestedApparatus
        let after = CollectionApparatusSettings(contentsStyle: apparatus.contentsStyle,
                                                wordCloud: apparatus.wordCloud || suggested.wordCloud,
                                                blocks: apparatus.blocks.union(suggested.blocks))
        return after == apparatus ? nil : (preset, after)
    }
}

// MARK: - CollectionApparatusShortcut

/// One of step 2's three shortcuts (decision 168): *Suggested for…* a template, *All* and *None*. A shortcut both adds
/// and removes, in view, with *Undo* (the design's §4.3): it sets the blocks, and the word cloud and the contents list
/// where it says them. The colophon, the project stamp and the query log are no shortcut's (decision 170).
///
/// Version history:
///   1.0 — L44: initial implementation
public enum CollectionApparatusShortcut: Hashable, Sendable {
    /// A template's suggested set: its contents style, its word cloud and its blocks, exactly.
    case suggested(CollectionPreset)
    /// Every block and the word cloud; the contents list's style as it is.
    case all
    /// No block and no word cloud; the contents list, which always prints, in its style as it is.
    case none

    /// The apparatus after the shortcut, from `current`.
    public func applied(to current: CollectionApparatusSettings) -> CollectionApparatusSettings {
        switch self {
        case .suggested(let preset):
            return preset.suggestedApparatus
        case .all:
            return CollectionApparatusSettings(contentsStyle: current.contentsStyle, wordCloud: true,
                                               blocks: Set(CollectionGeneratedBlockType.allCases))
        case .none:
            return CollectionApparatusSettings(contentsStyle: current.contentsStyle, wordCloud: false, blocks: [])
        }
    }

    /// The shortcut's name: "Suggested for Summaries", "All", "None".
    public var title: String {
        switch self {
        case .suggested(let preset):
            let template = preset.displayName
            return String(localized: "collection.apparatus.shortcut.suggested", defaultValue: "Suggested for \(template)")
        case .all:
            return String(localized: "collection.apparatus.shortcut.all", defaultValue: "All")
        case .none:
            return String(localized: "collection.apparatus.shortcut.none", defaultValue: "None")
        }
    }
}

// MARK: - CollectionApparatusChange

/// What one of step 2's changes did (L44): the blocks added and removed, and the contents style and the word cloud where
/// they changed. Its sentence is the line step 2 shows where the change was made, with *Undo* (the third review's J17),
/// and the label of step 2's row's one tap, which lists every change it makes (J14).
///
/// Version history:
///   1.0 — L44: initial implementation
///   1.1 — L134 (#2249): a list that holds *Documents Cited, Not Included* is joined by semicolons
///          (`CollectionTemplateWords`), so it reads as the blocks it names
public struct CollectionApparatusChange: Equatable, Sendable {
    /// The blocks added, in step 2's order.
    public let added: [CollectionGeneratedBlockType]
    /// The blocks removed, in step 2's order.
    public let removed: [CollectionGeneratedBlockType]
    /// The contents list's style before and after, where it changed.
    public let contentsStyle: (from: CollectionToCStyle, to: CollectionToCStyle)?
    /// The word cloud after, where it changed.
    public let wordCloud: Bool?

    /// The change from `old` to `new`.
    public init(from old: CollectionApparatusSettings, to new: CollectionApparatusSettings) {
        added = new.orderedBlocks.filter { !old.blocks.contains($0) }
        removed = old.orderedBlocks.filter { !new.blocks.contains($0) }
        contentsStyle = old.contentsStyle == new.contentsStyle ? nil : (old.contentsStyle, new.contentsStyle)
        wordCloud = old.wordCloud == new.wordCloud ? nil : new.wordCloud
    }

    /// Whether nothing changed.
    public var isEmpty: Bool {
        added.isEmpty && removed.isEmpty && contentsStyle == nil && wordCloud == nil
    }

    /// The line: "Added Bibliography and Sources & Archives. Removed Chronology. Contents list from Header & Dateline
    /// to Citation. Word-cloud overview off." — or that nothing changed.
    public var sentence: String {
        guard !isEmpty else {
            return String(localized: "collection.apparatus.change.none",
                          defaultValue: "Nothing changed: this collection already had this apparatus.")
        }
        var sentences: [String] = []
        if !added.isEmpty {
            let list = CollectionTemplateWords.joined(added.map(\.displayName))
            sentences.append(String(localized: "collection.apparatus.change.added", defaultValue: "Added \(list)."))
        }
        if !removed.isEmpty {
            let list = CollectionTemplateWords.joined(removed.map(\.displayName))
            sentences.append(String(localized: "collection.apparatus.change.removed", defaultValue: "Removed \(list)."))
        }
        if let style = contentsStyle {
            let old = style.from.displayName, new = style.to.displayName
            sentences.append(String(localized: "collection.apparatus.change.contents",
                                    defaultValue: "Contents list from \(old) to \(new)."))
        }
        if let cloud = wordCloud {
            sentences.append(cloud
                ? String(localized: "collection.apparatus.change.wordCloudOn", defaultValue: "Word-cloud overview on.")
                : String(localized: "collection.apparatus.change.wordCloudOff", defaultValue: "Word-cloud overview off."))
        }
        return sentences.joined(separator: " ")
    }

    /// The one tap's label, which says every change it makes (J14): "Add Bibliography, Sources & Archives and the word
    /// cloud". Only additions, since the one tap only adds (``CollectionApparatusSettings/offer(documents:apparatus:)``).
    public var addLabel: String {
        var items = added.map(\.displayName)
        if wordCloud == true {
            items.append(String(localized: "collection.apparatus.offer.wordCloud", defaultValue: "the word cloud"))
        }
        let list = CollectionTemplateWords.joined(items)
        return String(localized: "collection.apparatus.offer.add", defaultValue: "Add \(list)")
    }

    public static func == (lhs: CollectionApparatusChange, rhs: CollectionApparatusChange) -> Bool {
        lhs.added == rhs.added && lhs.removed == rhs.removed && lhs.wordCloud == rhs.wordCloud
            && lhs.contentsStyle?.from == rhs.contentsStyle?.from && lhs.contentsStyle?.to == rhs.contentsStyle?.to
    }
}

// MARK: - CollectionTemplateWords

/// How the two steps' lines join a list: "a", "a and b", "a, b and c", as the Note on the Text writes one.
///
/// **Where an item holds a comma of its own, semicolons join them, with one before the last "and"** (#2249, L134; the
/// voice guide's rule 12, as the *Chicago Manual of Style* separates such items, 6.60): "Added Bibliography; Documents
/// Cited, Not Included; and Note on the Text." Joined by commas, a block whose name holds one read as two, so step 2's line
/// after *All* named nine blocks and read as ten; and every item of step 1's line holds one ("Archival source note, Off").
///
/// Version history:
///   1.0 — L44: initial implementation
///   1.1 — L134 (#2249): semicolons where an item holds a comma
enum CollectionTemplateWords {
    /// `items` joined into one phrase.
    static func joined(_ items: [String]) -> String {
        guard let last = items.last else { return "" }
        guard items.count > 1 else { return last }
        let andWord = String(localized: "collection.template.and", defaultValue: "and")
        if items.contains(where: { $0.contains(",") }) {
            return items.dropLast().joined(separator: "; ") + "; \(andWord) " + last
        }
        return items.dropLast().joined(separator: ", ") + " \(andWord) " + last
    }
}

// MARK: - CollectionExportOptions

// MARK: - CollectionBodyDepth

/// Controls how much of each document's body appears in a collection export.
///
/// Version history:
///   1.0 — Session 153: introduced alongside `CollectionFootnoteStyle`
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public; `available`, which
///          asks Apple Intelligence, stays in the app (`CollectionExporter+App.swift`)
///   1.2 — 2026-10-27 (FRUS Explorer Light, S18b): `available(summariesAvailable:)`, the rule `available`
///          reads, with whether summaries can be had passed in
///   1.3 — L46: `selectedPassages`, the fourth depth, offered at every scope and whether or not summaries can be had;
///          `printsText`, the two depths that print the document's text
public enum CollectionBodyDepth: String, CaseIterable, Identifiable, Sendable {
    /// Full document body — current default. Respects the document as written.
    case full
    /// Replace the body with an AI-generated summary. Requires Apple Intelligence.
    /// Summaries are generated on demand during export if none already exist for
    /// the selected prompt. Export fails with an error if generation fails.
    case summaryOnly
    /// No body text — citation, date, and research notes only. Produces a compact
    /// reference list or briefing outline.
    case index
    /// The passages chosen from the document, under its heading and dateline, with *Left out of this collection.* where
    /// its text is left out, with an editors' mark the text held under it (L46 and L70; the Collections design's §8.1,
    /// candidate 1): `CollectionSelectedPassages`. A document with no passage prints its heading only, as at `.index`.
    /// 1.0 (1861) reads the value as `.full`, as it reads any it does not know (`resolve`), and prints every word.
    case selectedPassages

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .full:        return String(localized: "export.bodyDepth.full",
                                         defaultValue: "Full document")
        case .summaryOnly: return String(localized: "export.bodyDepth.summaryOnly",
                                         defaultValue: "Summary only")
        case .index:       return String(localized: "export.bodyDepth.index",
                                         defaultValue: "Index / outline")
        case .selectedPassages: return String(localized: "export.bodyDepth.selectedPassages",
                                              defaultValue: "Selected passages")
        }
    }

    /// A short label for the compact override chip on a document row (Composer redesign 3):
    /// "Full" / "Summary" / "Index" / "Passages" — briefer than `displayName`, which labels full controls.
    public var chipLabel: String {
        switch self {
        case .full:        return String(localized: "collection.entry.chip.bodyDepth.full",
                                         defaultValue: "Full")
        case .summaryOnly: return String(localized: "collection.entry.chip.bodyDepth.summary",
                                         defaultValue: "Summary")
        case .index:       return String(localized: "collection.entry.chip.bodyDepth.index",
                                         defaultValue: "Index")
        case .selectedPassages: return String(localized: "collection.entry.chip.bodyDepth.selectedPassages",
                                              defaultValue: "Passages")
        }
    }

    /// Whether the document's text prints at this depth, all of it or the passages chosen from it, so that its body,
    /// its footnotes and its highlights are the plan's to draw: `.full` and `.selectedPassages`.
    public var printsText: Bool { self == .full || self == .selectedPassages }

    /// A document's effective body depth (Phase 3c cascade, most specific wins): the entry's
    /// own override → the section override (the nearest preceding heading's) → the collection
    /// default. Inputs are `CollectionBodyDepth` raw values; `nil` means "not set".
    public static func resolve(entryOverride: String?,
                               sectionOverride: String?,
                               collectionDefault: String) -> CollectionBodyDepth {
        CollectionBodyDepth(rawValue: entryOverride ?? sectionOverride ?? collectionDefault) ?? .full
    }

    /// The body depths a user can choose: every one when summaries can be had, else all but
    /// `.summaryOnly`. The app passes whether Apple Intelligence is available (`available`); a host
    /// without a summarizer passes whether it has summaries to show.
    public static func available(summariesAvailable: Bool) -> [CollectionBodyDepth] {
        summariesAvailable ? allCases : allCases.filter { $0 != .summaryOnly }
    }
}

// MARK: - CollectionFootnoteStyle

/// Controls which footnotes are included in each exported document.
///
/// **Legacy vocabulary (Authoring Phase 5).** The tri-state is superseded by the
/// `Collection.includeFootnotes`/`includeSourceNote` Bool pair (which can express
/// "all footnotes AND the source note"); the enum remains the raw-value vocabulary of
/// the synced `Collection.footnoteStyle` field, which keeps being written for old
/// readers, and of `.fruscollection` files. New code reads the collection's
/// `effectiveIncludeFootnotes`/`effectiveIncludeSourceNote` instead.
///
/// Version history:
///   1.0 — Session 153: initial implementation
///   1.1 — Authoring Phase 5: demoted to the legacy raw-value vocabulary (see above)
///   1.2 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public
///   1.3 — 2026-10-27 (FRUS Explorer Light, S18b): `derivedFlags(fromStyleRawValue:)` and
///          `bestFitRawValue(footnotes:sourceNote:)`, the two mappings between the raw value and the Bool
///          pair, moved from the app's `Collection`, whose statics of the same meaning forward to them
public enum CollectionFootnoteStyle: String, CaseIterable, Identifiable, Sendable {
    /// No footnotes — body text only.
    case none
    /// Archival source note only — strips editorial/explanatory footnotes but
    /// appends a "Source:" block showing the document's archival provenance.
    case sourceNoteOnly
    /// All footnotes — current default behavior.
    case all

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none:           return String(localized: "export.footnoteStyle.none",
                                            defaultValue: "None")
        case .sourceNoteOnly: return String(localized: "export.footnoteStyle.sourceNoteOnly",
                                            defaultValue: "Source note only")
        case .all:            return String(localized: "export.footnoteStyle.all",
                                            defaultValue: "All footnotes")
        }
    }

    /// Maps a legacy `footnoteStyle` raw value to the Bool pair it always meant:
    /// `all` → (true, false), `sourceNoteOnly` → (false, true), `none` → (false, false).
    /// An unknown raw value falls back to `all`, matching every pre-Phase-5 read site's
    /// `CollectionFootnoteStyle(rawValue:) ?? .all`.
    public static func derivedFlags(fromStyleRawValue raw: String) -> (footnotes: Bool, sourceNote: Bool) {
        switch raw {
        case "sourceNoteOnly": return (false, true)
        case "none":           return (false, false)
        default:               return (true, false)   // "all" + unknown values (legacy fallback)
        }
    }

    /// The best-fit legacy `footnoteStyle` raw value for a Bool pair, written alongside
    /// the pair so old readers/devices keep behaving sensibly: (true, false) → `all`,
    /// (false, true) → `sourceNoteOnly`, (false, false) → `none`. The one combination the
    /// tri-state cannot express — footnotes **and** the source note — writes `all`
    /// (documented lossy mapping: an old build shows the footnotes and drops the source
    /// note, which is the closer of the two degradations to the author's intent).
    public static func bestFitRawValue(footnotes: Bool, sourceNote: Bool) -> String {
        switch (footnotes, sourceNote) {
        case (true, false):  return "all"
        case (false, true):  return "sourceNoteOnly"
        case (false, false): return "none"
        case (true, true):   return "all"   // inexpressible in the tri-state; see doc
        }
    }
}

// MARK: - CollectionPaperSize

/// The paper a collection's PDF and Word file are laid out on (L48; the Collections design's §8.1, candidate 7): Letter
/// or A4.
///
/// - **It is the device's choice, not the collection's** (the owner's answer of 2026-11-27, "Split by who it follows"):
///   a paper size follows the person who prints, and a recipient in Europe prints A4. The app keeps it on the device,
///   as it keeps the format a collection last exported as (L35), so nothing is stored on the collection or promoted for
///   it, and a host passes it in ``CollectionExportOptions/paperSize``.
/// - **Before a device chooses, each format prints what it printed** (J28): the PDF on Letter, and the Word file with no
///   page size, which leaves the size to the application that opens it.
/// - **The web page names none.** A browser prints it on the paper its own print dialog chooses.
///
/// Version history:
///   1.0 — L48: initial implementation
public enum CollectionPaperSize: String, CaseIterable, Identifiable, Sendable {
    /// US Letter, 8.5 by 11 inches: the PDF's page since 1.0.
    case letter
    /// ISO A4, 210 by 297 millimetres.
    case a4

    public var id: String { rawValue }

    /// The page's width in points, 1/72 inch: 612 for Letter, 595.28 for A4 (210 mm to the hundredth of a point).
    public var widthInPoints: Double {
        switch self {
        case .letter: return 612
        case .a4: return 595.28
        }
    }

    /// The page's height in points: 792 for Letter, 841.89 for A4 (297 mm).
    public var heightInPoints: Double {
        switch self {
        case .letter: return 792
        case .a4: return 841.89
        }
    }

    /// The page's width in twentieths of a point, as Word's `w:pgSz` takes it: 12240 for Letter, 11906 for A4, the
    /// values Word itself writes for the two.
    public var widthInTwips: Int {
        switch self {
        case .letter: return 12240
        case .a4: return 11906
        }
    }

    /// The page's height in twentieths of a point: 15840 for Letter, 16838 for A4.
    public var heightInTwips: Int {
        switch self {
        case .letter: return 15840
        case .a4: return 16838
        }
    }

    /// The size's name: *Letter*, *A4*.
    public var displayName: String {
        switch self {
        case .letter: return String(localized: "export.paper.letter", defaultValue: "Letter")
        case .a4: return String(localized: "export.paper.a4", defaultValue: "A4")
        }
    }

    /// The size in the units it is defined in: *8.5 × 11 in*, *210 × 297 mm*.
    public var dimensions: String {
        switch self {
        case .letter: return String(localized: "export.paper.letter.dimensions", defaultValue: "8.5 × 11 in")
        case .a4: return String(localized: "export.paper.a4.dimensions", defaultValue: "210 × 297 mm")
        }
    }
}

// MARK: - CollectionDocumentBreak

/// Where a collection's exports break the page between its documents (L48; the Collections design's §8.1, candidate 7):
/// each document on a new page, or run on, each after the one before.
///
/// - **It is the collection's choice** (the owner's answer of 2026-11-27, "Split by who it follows"): it follows the
///   work, so it is stored on the collection (`Collection.documentBreak`), travels in its file and its research export,
///   and joins 1.1's CloudKit promotion.
/// - **Before a collection chooses, each format breaks its own way** (J28): the PDF starts each document on a new
///   page, the printed web page starts a new page after each document (L112), and Word runs on. So the stored value is
///   optional, `nil` reads as each format's own, and a raw value this build does not know, a later build's, reads as
///   `nil` too.
/// - **A new page** is what the PDF has always printed: each document begins a page, and what follows it begins
///   another, so that a document has its pages to itself. **Run on** is what Word has always printed: a document begins
///   where the item before it ends, on the same page where there is room.
///
/// Version history:
///   1.0 — L48: initial implementation
public enum CollectionDocumentBreak: String, CaseIterable, Identifiable, Sendable {
    /// Each document begins a new page, and what follows a document begins another.
    case newPage
    /// Each document begins where the item before it ends.
    case runOn

    public var id: String { rawValue }

    /// The choice's name in the collection's settings: *A new page for each*, *Run on*.
    public var displayName: String {
        switch self {
        case .newPage: return String(localized: "collection.page.break.newPage", defaultValue: "A new page for each")
        case .runOn: return String(localized: "collection.page.break.runOn", defaultValue: "Run on")
        }
    }

    /// The name of the choice a collection that has made none follows: *Each format’s own*.
    public static var formatDefaultName: String {
        String(localized: "collection.page.break.formatDefault", defaultValue: "Each format’s own")
    }

    /// The control's name: *Between documents*.
    public static var controlName: String {
        String(localized: "collection.page.break.label", defaultValue: "Between documents")
    }

    /// What `choice` prints in each of the three formats that print pages, the line under the control (J28): for no
    /// choice, what each format printed in 1.0.
    ///
    /// - Parameter choice: The collection's choice, or `nil` for none.
    /// - Returns: The sentence.
    public static func sentence(for choice: CollectionDocumentBreak?) -> String {
        switch choice {
        case nil:
            return String(localized: "collection.page.break.formatDefault.sentence",
                          defaultValue: "A PDF starts each document on a new page, a printed web page starts a new page after each document, and a Word file runs on.")
        case .newPage:
            return String(localized: "collection.page.break.newPage.sentence",
                          defaultValue: "Each document starts on a new page, in a PDF, a printed web page and a Word file.")
        case .runOn:
            return String(localized: "collection.page.break.runOn.sentence",
                          defaultValue: "Each document follows the one before it on the page, in a PDF, a printed web page and a Word file.")
        }
    }
}

// MARK: - HighlightPaintTracker

/// Walks exported text in flat-text traversal order, partitioning each chunk into
/// maximal left-to-right sub-ranges that share the same overlapping `ExportHighlight`
/// colour (or no highlight at all). Shared by `PDFCollectionExporter` and
/// `DocxCollectionExporter` so both formats annotate inline highlights using the
/// same flat-text coordinate space as `buildFlatText` and
/// `FRUSRenderNodeHTMLSerializer.injectHighlights`.
///
/// ## Usage contract
/// Callers must invoke `partition(_:)` exactly once, in left-to-right traversal
/// order, for every chunk of text that contributes to the document's flat text —
/// i.e. the same leaf content `appendFlatText` counts (`.plainText`, `.formulaText`,
/// and `.lineBreak` content). Structural separators that `appendFlatText` does not
/// count (list bullets, table-cell join strings, footnote labels, figure captions,
/// paragraph spacing, etc.) must NOT be passed to `partition(_:)`, or the internal
/// position counter will drift out of alignment with the stored offsets. Each call
/// advances that counter by `text.utf16.count`.
///
/// ## The unit is UTF-16
/// `DocumentHighlight.startOffset`/`endOffset` are UTF-16 code-unit positions — the JS
/// `charToNode` map holds one entry per code unit — so both the counter and the slicing
/// index in UTF-16. This counted in Swift `Character` (grapheme clusters) on both, which
/// made `hl.startOffset - chunkStart` a UTF-16 number minus a grapheme-space one; a single
/// astral character or combining sequence earlier in the document shifted every later
/// PDF/DOCX shading by one, and kept shifting.
///
/// **Measured 2026-09-10: no shippable volume can trigger it.** All 744 corpus files carry
/// zero non-BMP characters, zero combining marks and zero CR, and the only numeric character
/// references are `&#x93;`/`&#x94;`, both BMP. So the correction changes no export today —
/// which is also why nothing caught it, since this type had no tests at all and the
/// serializer's suite minted its offsets with `String.distance`, in the walker's own
/// wrong unit.
///
/// Overlapping highlights are resolved by preferring the one that opens first,
/// mirroring `FRUSRenderNodeHTMLSerializer.injectHighlights`.
///
/// Version history:
///   1.0 — Future (unnumbered): PDF/DOCX inline highlight annotation
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit with the Word exporter;
///          its colour is the kit's `HighlightColor`, which `DocumentHighlight.Color` names
final class HighlightPaintTracker {
    private let sorted: [ExportHighlight]
    private var flatPos = 0

    init(_ highlights: [ExportHighlight]) {
        sorted = highlights.sorted { $0.startOffset < $1.startOffset }
    }

    /// `true` when there is at least one highlight to annotate. Callers may use
    /// this as a fast-path check to skip partitioning work entirely.
    var isActive: Bool { !sorted.isEmpty }

    /// Partitions `text` into maximal left-to-right sub-ranges sharing the same
    /// highlight colour (`color == nil` means unhighlighted), and advances the
    /// flat-text position counter by `text.count`.
    ///
    /// - Returns: An ordered, non-overlapping list of `(range, color)` pairs whose
    ///   ranges concatenate to cover all of `text`. When inactive or `text` is
    ///   empty, returns the whole string as a single unhighlighted span.
    func partition(_ text: String) -> [(range: Range<String.Index>, color: HighlightColor?)] {
        let chunkStart = flatPos
        let chunkLen = text.utf16.count
        flatPos += chunkLen

        guard isActive, chunkLen > 0 else {
            return [(text.startIndex..<text.endIndex, nil)]
        }

        // Every Character boundary of `text`, as a (UTF-16 offset, index) pair. Built in
        // one pass so a cut costs a lookup rather than a re-walk, and so a cut can be
        // SNAPPED rather than dropped: the returned spans must concatenate to cover all
        // of `text`, so a cut that is not on a boundary has to move to one, never vanish.
        var boundaryOffsets: [Int] = []
        var boundaryIndices: [String.Index] = []
        var offset = 0
        var index = text.startIndex
        while true {
            boundaryOffsets.append(offset)
            boundaryIndices.append(index)
            if index == text.endIndex { break }
            offset += text[index].utf16.count
            index = text.index(after: index)
        }

        /// The boundary at or immediately after `utf16Offset`. A stored offset can only
        /// fall inside a grapheme cluster if the web view produced a mid-cluster
        /// selection; shading half a cluster is not representable, so the whole cluster
        /// goes to the span that follows.
        func boundarySlot(_ utf16Offset: Int) -> Int {
            var lo = 0, hi = boundaryOffsets.count - 1
            while lo < hi {
                let mid = (lo + hi) / 2
                if boundaryOffsets[mid] < utf16Offset { lo = mid + 1 } else { hi = mid }
            }
            return lo
        }

        // Collect every highlight start/end boundary that falls strictly inside
        // this chunk — those are the only points where the active colour can change.
        var slots = Set<Int>([0, boundaryOffsets.count - 1])
        for hl in sorted {
            let s = hl.startOffset - chunkStart
            let e = hl.endOffset - chunkStart
            if s > 0, s < chunkLen { slots.insert(boundarySlot(s)) }
            if e > 0, e < chunkLen { slots.insert(boundarySlot(e)) }
        }
        let cuts = slots.sorted()

        var spans: [(Range<String.Index>, HighlightColor?)] = []
        spans.reserveCapacity(cuts.count - 1)
        for i in 0..<(cuts.count - 1) {
            let startSlot = cuts[i], endSlot = cuts[i + 1]
            let startIdx = boundaryIndices[startSlot], endIdx = boundaryIndices[endSlot]
            guard startIdx < endIdx else { continue }
            // Probe the span start to find the overlapping highlight, preferring the
            // earliest-opening one. The probe is a UTF-16 position, matching the offsets.
            let probe = chunkStart + boundaryOffsets[startSlot]
            let color = sorted.first { $0.startOffset <= probe && probe < $0.endOffset }?.color
            spans.append((startIdx..<endIdx, color))
        }
        return spans
    }
}

// MARK: - CollectionExportOptions

/// Rendering options passed to every exporter.
///
/// Version history:
///   1.0 — Session 128: initial implementation
///   1.1 — Session 153: added `bodyDepth`, `footnoteStyle`, `applyHighlights`,
///          `includeNotes`, and `summaryPromptId`
///   1.2 — Collections rework Phase 1b: `bodyDepth` moved to per-document
///          `CollectionExportDocument.bodyDepth` (per-entry override); removed here
///   1.3 — Authoring Phase 5: `footnoteStyle` replaced by the `includeFootnotes` +
///          `includeSourceNote` Bool pair (both now expressible together). Callers build
///          these from `Collection.effectiveIncludeFootnotes`/`effectiveIncludeSourceNote`,
///          whose nil-pair derivation reproduces each legacy tri-state value exactly
///   1.4 — 2026-10-09: #1585 — `init(composing:)`, the one place a collection's composition
///          becomes options, which the export sheet and the content resolver each wrote out
///   1.5 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with its
///          initialiser spelled out with the same defaults; `init(composing:)`, which reads a
///          SwiftData `Collection`, stays in the app (`CollectionExporter+App.swift`)
///   1.6 — 2026-10-27 (FRUS Explorer Light, S18b): `init(composing:)` over a collection's values
///          (`CollectionExport`), the same eight fields, each absent one at the model's default, which the
///          content assembly reads and a host outside the app builds its options with
///   1.7 — L34: `volumeHeadingLeads`, the third opening of a document's plan, which nothing sets until L43
///   1.8 — L43: `citationStyle`, `wording` and `includeRelatedDocumentsDefault`, and `volumeHeadingLeads` read from the
///          collection's opening, each from its own stored fact in `init(composing:)`
///   1.9 — L48: the page. `documentBreak` and `pageNumbersInWord`, the collection's, read in `init(composing:)`; and
///          `paperSize`, the device's, which a host sets itself and `init(composing:)` leaves unset
///   1.10 — L193: `numbersDocuments`, the collection's, read in `init(composing:)`
public struct CollectionExportOptions: Sendable {
    /// Which label style to use in the table of contents.
    public var tocStyle: CollectionToCStyle = .citation
    /// When `true`, document footnotes are rendered where footnote rendering is gated
    /// (the shared HTML renderer / live preview). Defaults to `true` — the legacy
    /// `.all` behavior. (The PDF/DOCX exporters have never gated footnotes on the old
    /// tri-state; that pre-existing behavior is deliberately unchanged so untouched
    /// collections keep exporting byte-identically.)
    public var includeFootnotes: Bool = true
    /// When `true`, the resolver fetches each document's archival source note and every
    /// format appends a "Source:" block. Defaults to `false` — pre-Phase-5, only the
    /// legacy `.sourceNoteOnly` style resolved it.
    public var includeSourceNote: Bool = false
    /// When `true`, inline user highlights are annotated in the document body.
    /// Implemented for all three export formats: HTML (`FRUSRenderNodeHTMLSerializer.injectHighlights`),
    /// PDF (`PDFCollectionExporter.drawFrameWithHighlights`), and DOCX
    /// (`DocxCollectionExporter.runsXML(for:props:tracker:)`).
    public var applyHighlights: Bool = false
    /// When `true`, attached research notes appear below each document body.
    /// Default `true`; set `false` for a clean primary-source reader.
    public var includeNotes: Bool = true
    /// The `SummarizationPrompt.id` to use when `bodyDepth == .summaryOnly`.
    /// Summaries are generated on demand if none exist for this prompt.
    public var summaryPromptId: UUID? = nil
    /// When `true`, a word-cloud overview page/section of the collection's most
    /// frequent terms is included. The PDF, HTML and Word exporters draw it; the HTML and Word
    /// exporters, FRUSCoreKit's, with the drawing they are handed (`wordCloud`), which
    /// `ExportFormat.makeExporter()` passes, and none when they are handed none.
    public var includeWordCloud: Bool = false
    /// The collection-level default a document entry's `includeHeadnote == nil` (Default) resolves
    /// to (Composer redesign). `false` by default, so collections that never set a headnote default
    /// resolve exactly as before. Set from `Collection.defaultIncludeHeadnote`.
    public var includeHeadnoteDefault: Bool = false
    /// Whether a document with no title of the author's opens on the volume's heading, the citation a small
    /// line above it, rather than on the citation (`CollectionDocumentPlan.Opening`). `false`, 1.0's opening,
    /// by default. L34 builds the opening into the plan and nothing sets it: L43 makes it the collection's
    /// *Opening* setting (decision 158).
    public var volumeHeadingLeads: Bool = false
    /// The style every citation the export prints is in (L43; the design's §6): at a document's head, in a contents
    /// row, in a passage's source line, on the *See also* line and in the apparatus blocks. History at State, 1.0's,
    /// by default.
    public var citationStyle: CitationStyle = .historyAtState
    /// The collection's own words for the labels the export prints (L43; the design's §5.2): the app's by default.
    public var wording: CollectionWording = CollectionWording()
    /// The collection-level default a document's related-documents setting resolves to where neither it nor its
    /// section sets one (L43; *See also* for the collection). `false`, 1.0's, by default.
    public var includeRelatedDocumentsDefault: Bool = false
    /// The paper the PDF and the Word file are laid out on (L48): the device's choice, which the app's export sheet
    /// passes, or `nil`, where each prints as it did in 1.0, the PDF on Letter and the Word file with no page size. The
    /// web page names no paper. ``init(composing:)`` leaves it unset, since no collection holds it.
    public var paperSize: CollectionPaperSize? = nil
    /// Where the export breaks the page between documents (L48): the collection's choice, or `nil`, each format's own
    /// (J28): the PDF a new page for each document, the printed web page a new page after each document (L112), Word
    /// none.
    public var documentBreak: CollectionDocumentBreak? = nil
    /// Whether the Word file numbers its pages, at the foot of each (L48): the collection's choice. `false`, 1.0's, by
    /// default. The PDF numbers every page whatever this says, and the web page leaves page numbers to the browser.
    public var pageNumbersInWord: Bool = false
    /// Whether the export numbers the collection's documents itself (L193; ``CollectionDocumentNumbering``): *Item 1*,
    /// *Item 2* and so on, over each document and in every list that names one. The collection's choice. `false`, 1.0's, by
    /// default.
    public var numbersDocuments: Bool = false

    /// Creates options; every one defaults to the standard export, so `CollectionExportOptions()`
    /// is the look an untouched collection exports with.
    public init(tocStyle: CollectionToCStyle = .citation, includeFootnotes: Bool = true,
                includeSourceNote: Bool = false, applyHighlights: Bool = false,
                includeNotes: Bool = true, summaryPromptId: UUID? = nil,
                includeWordCloud: Bool = false, includeHeadnoteDefault: Bool = false,
                volumeHeadingLeads: Bool = false, citationStyle: CitationStyle = .historyAtState,
                wording: CollectionWording = CollectionWording(), includeRelatedDocumentsDefault: Bool = false,
                paperSize: CollectionPaperSize? = nil, documentBreak: CollectionDocumentBreak? = nil,
                pageNumbersInWord: Bool = false, numbersDocuments: Bool = false) {
        self.tocStyle = tocStyle
        self.includeFootnotes = includeFootnotes
        self.includeSourceNote = includeSourceNote
        self.applyHighlights = applyHighlights
        self.includeNotes = includeNotes
        self.summaryPromptId = summaryPromptId
        self.includeWordCloud = includeWordCloud
        self.includeHeadnoteDefault = includeHeadnoteDefault
        self.volumeHeadingLeads = volumeHeadingLeads
        self.citationStyle = citationStyle
        self.wording = wording
        self.includeRelatedDocumentsDefault = includeRelatedDocumentsDefault
        self.paperSize = paperSize
        self.documentBreak = documentBreak
        self.pageNumbersInWord = pageNumbersInWord
        self.numbersDocuments = numbersDocuments
    }

    /// The options a collection's own composition gives, read from its values: what the app's
    /// `init(composing:)` reads from the model, with each field the values leave out (a file written
    /// before format version 7) at the model's default, and the two footnote flags derived from the
    /// legacy `footnoteStyle` where they are unset, as the model's effective accessors derive them.
    ///
    /// The page's two choices are the collection's (L48), and read here; its paper is the device's, and left unset.
    ///
    /// - Parameter collection: The collection's values.
    public init(composing collection: CollectionExport) {
        let legacy = CollectionFootnoteStyle.derivedFlags(fromStyleRawValue: collection.footnoteStyle ?? "all")
        self.init(
            tocStyle:          CollectionToCStyle(rawValue: collection.tocStyle ?? "citation") ?? .citation,
            includeFootnotes:  collection.includeFootnotes ?? legacy.footnotes,
            includeSourceNote: collection.includeSourceNote ?? legacy.sourceNote,
            applyHighlights:   collection.applyHighlights ?? false,
            includeNotes:      collection.includeNotes ?? true,
            summaryPromptId:   collection.summaryPromptId,
            includeWordCloud:  collection.includeWordCloud ?? false,
            includeHeadnoteDefault: collection.defaultIncludeHeadnote ?? false,
            // L43: the collection's own facts, each absent one read as 1.0 prints.
            volumeHeadingLeads: collection.opening == CollectionDocumentPlan.Opening.volumeHeading.rawValue,
            citationStyle: collection.citationStyle.flatMap(CitationStyle.init(rawValue:)) ?? .historyAtState,
            wording: CollectionWording(json: collection.labelsJSON),
            includeRelatedDocumentsDefault: collection.defaultIncludeRelatedDocuments ?? false,
            // L48: the page's two choices; absent, or a break this build does not know, read as no choice made.
            documentBreak: collection.documentBreak.flatMap(CollectionDocumentBreak.init(rawValue:)),
            pageNumbersInWord: collection.pageNumbersInWord ?? false,
            // L193: the collection's own numbers for its documents; absent, none.
            numbersDocuments: collection.numbersDocuments ?? false
        )
    }
}

// MARK: - CollectionWording

/// A collection's own words for the labels its exports print over the author's material and over the apparatus
/// (L43; the Collections design's §5.2 and §7.3): *Contents*, *Headnote*, *Summary*, *Research Note*, *See also*, and
/// the blocks' titles, the five of 1.0, *Documents Cited, Not Included* (L51), *Abbreviations & Terms* (L52) and *Archival
/// Files Cited* (L53). A course reader's *Research Note* becomes *Commentary*, and a Bibliography *Works Cited*. Where the
/// collection numbers its documents (L193), the word before a number is a label too, *Item*, and the word before several,
/// *Items*: a course reader's become *Reading* and *Readings*.
///
/// - **Not among them:** *As published:*, which is the mark and fixed (decision 154); *Source:*, which the volumes
///   print themselves; and *Footnotes*, which heads the volume's notes.
/// - **A label cannot be emptied.** A word that is empty, or the app's own, is no word of the collection's: the label
///   prints the app's, and the field shows it as its placeholder. *Items* alone falls back to another word of the
///   collection's first, the one it gave *Item*, so that a reader who fills in one field has *Reading 3* and *Reading
///   10–12*, and never *Reading 3* and *Items 10–12* (``text(for:)``).
/// - **It is stored as one JSON object** from a label's name to its text (`Collection.labelsJSON`), read and written
///   as a plain map. A build that does not know a label's name, a later build's, carries it through an edit of
///   another (``updating(_:with:)``); the first review's first finding was that a build which decodes the keys it
///   knows and writes the value back erases the rest.
///
/// Version history:
///   1.0 — L43: initial implementation
///   1.1 — L51: *Documents Cited, Not Included*'s title, a label of its own (the design's §5.5)
///   1.2 — L52: *Abbreviations & Terms*'s title, a label of its own
///   1.3 — L53: *Archival Files Cited*'s title, a label of its own
///   1.4 — L193: *Item* and *Items*, the words before a document's own number
public struct CollectionWording: Sendable, Equatable {

    /// A label the author may reword, named as the stored map names it. The blocks' names are their
    /// `CollectionGeneratedBlockType` raw values.
    public enum Label: String, CaseIterable, Sendable {
        /// The contents list's heading.
        case contents
        /// The word before a document's own number, "Item" in "Item 3" (L193; ``CollectionDocumentNumbering``).
        case item
        /// The word before several of them, "Items" in "Items 10–12" (L193).
        case items
        /// The label over a headnote.
        case headnote
        /// The label over a summary.
        case summary
        /// The label over a research note.
        case researchNote
        /// The label before the *See also* line.
        case seeAlso
        /// The Bibliography's title.
        case bibliography
        /// The Chronology's title.
        case chronology
        /// The Sources & Archives title.
        case archivalSources
        /// The Persons Index's title.
        case personsIndex
        /// The Thematic Index's title.
        case thematicIndex
        /// *Documents Cited, Not Included*'s title (L51).
        case documentsCited
        /// *Abbreviations & Terms*'s title (L52).
        case abbreviations
        /// *Archival Files Cited*'s title (L53).
        case archivalFilesCited

        /// The app's own word for the label, which prints where the collection has none of its own.
        public var appWord: String {
            switch self {
            case .contents:
                return String(localized: "collection.contents.heading", defaultValue: "Contents")
            case .item: return String(localized: "collection.number.item", defaultValue: "Item")
            case .items: return String(localized: "collection.number.items", defaultValue: "Items")
            case .headnote: return CollectionDocumentPlan.headnoteLabel
            case .summary: return CollectionDocumentPlan.summaryLabel
            case .researchNote: return CollectionDocumentPlan.researchNoteLabel
            case .seeAlso: return CollectionDocumentPlan.seeAlsoLabel
            case .bibliography, .chronology, .archivalSources, .personsIndex, .thematicIndex, .documentsCited,
                 .abbreviations, .archivalFilesCited:
                return blockType?.displayName ?? rawValue
            }
        }

        /// Whether the label prints only where the collection numbers its documents (L193), which is where its field shows.
        public var isDocumentNumbers: Bool { self == .item || self == .items }

        /// The block whose title the label is, for the blocks' labels.
        public var blockType: CollectionGeneratedBlockType? {
            CollectionGeneratedBlockType(rawValue: rawValue)
        }
    }

    /// Every pair the stored map holds, the names this build does not know among them.
    public let storedWords: [String: String]

    /// The app's words for every label.
    public init() {
        storedWords = [:]
    }

    /// The words a stored map gives. Anything that is not a JSON object of strings reads as no words.
    ///
    /// - Parameter json: `Collection.labelsJSON`, or `nil`.
    public init(json: String?) {
        guard let data = json?.data(using: .utf8),
              let map = try? JSONDecoder().decode([String: String].self, from: data) else {
            storedWords = [:]
            return
        }
        storedWords = map
    }

    /// The word the export prints for `label`: the collection's own, else the app's. For several numbers, *Items*, the
    /// collection's own word for one stands before the app's (L193).
    public func text(for label: Label) -> String {
        ownWord(for: label) ?? (label == .items ? ownWord(for: .item) : nil) ?? label.appWord
    }

    /// The collection's own word for `label`, or `nil` where it has none: an empty word, or the app's own, is none.
    public func ownWord(for label: Label) -> String? {
        guard let word = storedWords[label.rawValue]?.trimmingCharacters(in: .whitespacesAndNewlines),
              !word.isEmpty, word != label.appWord else { return nil }
        return word
    }

    /// The labels the collection has reworded, in the table's order: what the Note on the Text names (L58).
    public var rewordedLabels: [Label] {
        Label.allCases.filter { ownWord(for: $0) != nil }
    }

    /// The stored map after `label` is given `text`, with every other pair kept as it was, a name this build does not
    /// know among them. An empty text, or the app's own word, removes the label's word, so the label cannot be emptied.
    /// `nil` when no pair is left.
    ///
    /// - Parameters:
    ///   - json: The stored map, `Collection.labelsJSON`.
    ///   - label: The label to reword.
    ///   - text: Its new text.
    /// - Returns: The map to store.
    public static func updating(_ json: String?, label: Label, with text: String) -> String? {
        var map = CollectionWording(json: json).storedWords
        let word = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if word.isEmpty || word == label.appWord {
            map[label.rawValue] = nil
        } else {
            map[label.rawValue] = word
        }
        guard !map.isEmpty else { return nil }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(map) else { return json }
        return String(data: data, encoding: .utf8)
    }
}

// MARK: - CollectionExportDocument

/// A pre-resolved document payload used by exporters.
///
/// The caller (typically `CollectionEditorView`) resolves titles, dates, body
/// text, and optional note text before handing off to an exporter. Exporters
/// are pure data consumers and perform no I/O other than writing the output file.
///
/// `renderModel` carries structured render-node output for rich formatting.
/// When non-nil, HTML and PDF exporters emit structured output (headings,
/// datelines, footnotes, emphasis); when nil they fall back to the flat
/// `bodyText` string.
///
/// Version history:
///   1.0 — Session 22: initial implementation
///   1.1 — Session 73: added `citation` (formatted citation string) and `historyStateGovURL`
///          fields with empty-string defaults; both included in PDF and HTML exports
///   1.2 — Session 81: added `renderModel: FRUSDocumentRenderModel?` for rich export output;
///          flat-text fallback preserved when render model is unavailable
///   1.3 — Session 128: added `header`, `dateline` (for headerAndDateline ToC style);
///          replaced single `noteText` with `noteTexts: [String]` (multi-note per entry);
///          added `includeDocumentBody: Bool`; `noteText` retained as computed backward-compat accessor
///   1.4 — Session 155: added `zoteroItem: ZoteroJSONExporter.Item?` for `.zoteroJSON` export
///   1.5 — Authoring Phase 5: added `includeHeadnote` + `headnoteText` (an opt-in italic
///          abstract above the body; a requested headnote with no stored summary renders
///          a placeholder note — headnote generation-on-demand is out of scope)
///   1.6 — Authoring Phase 5 (overrides): added the resolved per-entry override trio
///          `applyHighlightsOverride`/`includeNotesOverride`/`includeFootnotesOverride`
///          (nil = inherit `options`, so renderers gate on `doc.x ?? options.x`),
///          `summaryPromptIdOverride` (the effective prompt for `.summaryOnly`
///          generation/lookup), and `relatedDocumentCitations` — the pre-resolved
///          "See also:" line (decision A10). Carried on the document payload rather
///          than a new `CollectionExportItem` case so the exporter contract is
///          unchanged and every format renders the line inside the document section
///          it belongs to. All defaulted, so existing construction sites — and every
///          untouched collection — render byte-identically
///   1.7 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, so a host outside
///          the app resolves a document into the payload the app's exporters render
///   1.8 — 2026-10-31: added `summaryFormat` and `headnoteFormat`, the formats the two summaries
///          were written in, so the exporters print a structured one as its labelled fields
///          (`StructuredSummaryDisplay`) and not as its stored JSON. Both default to `.general`,
///          which prints as before. `withSummary(_:format:)` takes the summary's format, and now
///          keeps the headnote's authorship, which the copy had dropped to `.aiGenerated`
///   1.9 — L29 (#2000): `includesNotes(options:)`, the rule the web page, the PDF and Word print a
///          document's research notes by, and `citationRecord(options:)`, the Zotero item BibTeX, RIS
///          and the Zotero send carry by the same rule, where they had read the collection's switch
///          alone or none
///   1.10 — L34: `header` and `dateline` are the one reading's (`DocumentHeadingReading`): the heading as
///          the volume prints it, its calls left out and through an editorial note's wrapper, and the
///          dateline from the top level, an opener or a closer (#1992, #1994, #2003). `tocLabel(style:)`
///          gives way to the contents rows of the export's plan (`CollectionContentsRow`)
///   1.11 — L43: `dateLine`, the author's date line, which the plan prints under the author's title alone
///   1.12 — L58: `headnoteWriter`, who wrote the headnote by name (decision 194), which its caption names and the Note
///          on the Text counts by
///   1.13 — L49: `shortCitation`, the short form a contents row names the document by (`FRUSShortCitation`), where
///          the row printed the full citation
///   1.14 — L46: `passages`, what a document at the selected passages depth prints and leaves out, which the Note on
///          the Text says; its `renderModel` is then the cut (`CollectionSelectedPassages.cut(_:passages:)`)
///   1.15 — L68: `settledPages`, the document each printed page its references cite settled to, which a cross-reference
///          to the page leads to in the web page, Word and the PDF (`CollectionCrossReferences`)
///   1.16 — L75: `settledPages` holds too the document that holds each page break its references name by its id
///   1.17 — L174: `summaryPromptOrigin`, which setting chose the prompt the document follows
public struct CollectionExportDocument: Sendable {
    /// The FRUS document identifier (e.g. `"d1"`).
    public let documentId: String
    /// The containing volume identifier (e.g. `"frus1969-76v01"`).
    public let volumeId: String
    /// Position within the collection (ascending).
    public let sortOrder: Int
    /// How much of this document's body to render — the per-entry effective depth
    /// (`CollectionEntry.bodyDepthOverride`, else the collection's `defaultBodyDepth`).
    /// Exporters switch on this per document, so one collection can mix full documents,
    /// summaries, and citation-only entries.
    public let bodyDepth: CollectionBodyDepth
    /// Human-readable document title (volume title + document ID).
    public let title: String
    /// The user's per-entry title override (M3, D4). `nil`/empty uses the derived heading
    /// (`exportHeading`). A non-empty value replaces **both** the ToC label (`tocLabel`,
    /// for both styles) and the top-of-document export heading. Defaulted `nil` at every
    /// construction site so untouched exports stay byte-identical.
    public let titleOverride: String?
    /// The author's date line for the document (L43; decision 163), as the entry stores it. The plan prints it under
    /// the author's title, and only there (J41): a date line with no title prints nothing. `nil` by default.
    public let dateLine: String?
    /// ISO 8601 date string, if known.
    public let date: String?
    /// Plain-text body of the document. Preserved as fallback when `renderModel` is nil.
    public let bodyText: String
    /// Research note texts linked to this entry (one per linked `ResearchNote`).
    public let noteTexts: [String]
    /// The document's full citation, in the collection's style (L43), which its head prints.
    public let citation: String
    /// The document's short form in the collection's style (L49; `FRUSShortCitation`), "_FRUS_, 1946, vol. VI, doc.
    /// 475.": what a contents row names the document by, as everywhere else the collection names it again. Empty where
    /// the caller made none, and a row then prints `citation`.
    public let shortCitation: String
    /// `https://history.state.gov/historicaldocuments/{volumeId}/{documentId}`
    public let historyStateGovURL: String
    /// Fully converted render model for structured export output.
    /// Non-nil when the volume XML was successfully parsed during collection assembly.
    public let renderModel: FRUSDocumentRenderModel?
    /// The volume's heading as the volume prints it, its calls left out: its own number and its words
    /// (`"1. Memorandum From…"`, `"No. 98. Mr. Fish to Mr. Mathews."`), read through an editorial note's
    /// wrapper (`DocumentHeadingReading.printedHeading`). The plan and a citation record split the number
    /// from the words by its form (`DocumentHeadingReading.splitNumber(_:)`). Until L34 the collection read
    /// the top level alone, a numbered call kept as "[1]" (#1992) and an editorial note's heading unread
    /// (#2003).
    public let header: String
    /// The volume's dateline, its calls left out: the first at the top level or in an opener, else the
    /// first in a closer (`DocumentHeadingReading.dateline`, #1994). Until L34 the collection read a
    /// dateline at the top level alone, which 17 of 3,965 documents of eight volumes have.
    public let dateline: String?
    /// AI-generated summary text for this document, as stored. Populated when
    /// `options.bodyDepth == .summaryOnly`; `nil` otherwise.
    public let summaryText: String?
    /// The format `summaryText` was written in: a structured summary's text is a JSON object, which
    /// the exporters print as its labelled fields (`StructuredSummaryDisplay`). `.general` by default.
    public let summaryFormat: ResponseFormat
    /// User highlights to annotate inline in the body. Populated when
    /// `options.applyHighlights == true`; empty otherwise.
    public let highlights: [ExportHighlight]
    /// Raw archival source note text. Populated when
    /// `options.includeSourceNote == true`; `nil` otherwise.
    public let sourceNoteText: String?
    /// Whether this entry requested a headnote (Authoring Phase 5). When `true` and
    /// `headnoteText` is empty/nil, renderers emit a placeholder note instead — the
    /// resolver never generates a summary for a headnote.
    public let includeHeadnote: Bool
    /// The resolved headnote text — the chosen (or fallback) stored `GeneratedSummary`.
    /// Rendered as an italic abstract above the body when `includeHeadnote` is `true`.
    public let headnoteText: String?
    /// The format `headnoteText` was written in, printed as `summaryFormat` is. `.general` by default,
    /// and for a headnote the reader edited, which is saved as plain text.
    public let headnoteFormat: ResponseFormat
    /// The headnote summary's provenance (Composer redesign) — drives the export attribution so a
    /// user-edited/-written headnote is not labeled "AI-generated". `.aiGenerated` when no headnote.
    public let headnoteAuthorship: SummaryAuthorship
    /// Who wrote the headnote, by name (L58; decision 194): what its caption says and the Note on the Text counts. The
    /// assembly names a person by the name the headnote carries, else the collection's author line
    /// (``CollectionHeadnoteWriter``). Given no writer, a document takes `headnoteAuthorship`'s with no name.
    public let headnoteWriter: CollectionHeadnoteWriter
    /// The entry/section highlight override resolved by the cascade (Authoring Phase 5).
    /// `nil` = inherit — renderers gate inline highlights on
    /// `applyHighlightsOverride ?? options.applyHighlights`, so the default reproduces
    /// the collection-level behavior exactly.
    public let applyHighlightsOverride: Bool?
    /// The entry/section research-notes override resolved by the cascade (Phase 5).
    /// `nil` = inherit — every export reads it through `includesNotes(options:)`.
    public let includeNotesOverride: Bool?
    /// The entry/section footnote override resolved by the cascade (Phase 5). `nil` =
    /// inherit — every renderer (the shared HTML renderer / preview, PDF, and DOCX —
    /// the latter two gated since the 2026-07-03 owner decision) gates footnote bodies
    /// on `includeFootnotesOverride ?? options.includeFootnotes`.
    public let includeFootnotesOverride: Bool?
    /// The entry/section summary-prompt override resolved by the cascade (Phase 5).
    /// `nil` = inherit the collection's `summaryPromptId`. Drives which prompt's stored
    /// summary attaches (preview) or generates (export) for a `.summaryOnly` body, and
    /// the headnote fallback pick.
    public let summaryPromptIdOverride: UUID?
    /// Where the prompt the document follows was chosen (L174): the collection's settings, a section's, or its own. An
    /// export that can't find the prompt says which (`CollectionMissingPrompts`).
    public let summaryPromptOrigin: CollectionSummaryPromptOrigin
    /// The resolved "See also:" citations (decision A10, Authoring Phase 5): documents
    /// this one cross-references that are **also in the collection**, in collection
    /// order, deduplicated, self excluded. Empty (the default, and whenever the entry's
    /// `includeRelatedDocuments` resolves off) renders nothing — untouched collections
    /// are byte-identical.
    public let relatedDocumentCitations: [String]
    /// Pre-built Zotero JSON item for `.zoteroJSON` export. `nil` if volume
    /// metadata was unavailable when this document was resolved.
    public let zoteroItem: ZoteroJSONExporter.Item?
    /// What the document prints at the selected passages depth (L46): how many passages it offered and printed, how many
    /// were not found in its text, and where they came from (`CollectionSelectedPassages.Resolution`). `nil` at every
    /// other depth. Where it prints a passage, `renderModel` is the cut and `highlights` are placed in the cut's text;
    /// where it prints none, `renderModel` is `nil` and the document prints its heading only (the owner's answer 3).
    public let passages: CollectionSelectedPassages.Resolution?
    /// The document each printed page the document's references cite settled to, by the page (L68;
    /// `CollectionCrossReferences.settledPages(_:)`): where every row the index stores for its references to the page
    /// settled one document. A cross-reference to such a page leads to that document, and to any other page to the page
    /// itself on history.state.gov. Since L75 it holds too the document that holds each page break the references name
    /// by its id (a chart, `pg-seq-299-chart-1`), from the index's `page_break_holders`. Empty by default, and where the
    /// host keeps no cross-references.
    public let settledPages: [CollectionCrossReferences.Page: String]

    /// Backward-compatible single-note accessor.
    public var noteText: String? { noteTexts.first }

    /// Whether this document's research notes go out with it: its own setting or its section's, which the
    /// assembly hands on as `includeNotesOverride`, else the collection's (`options.includeNotes`). The web
    /// page, the PDF and Word print the notes by it, and BibTeX, RIS, the Zotero send and a shared file carry
    /// them by it (#2000).
    ///
    /// - Parameter options: The export's options.
    /// - Returns: Whether the document's notes print.
    public func includesNotes(options: CollectionExportOptions) -> Bool {
        includeNotesOverride ?? options.includeNotes
    }

    /// The document's citation record as BibTeX, RIS and the Zotero send carry it: its Zotero item, without its
    /// research notes where they do not print (`includesNotes(options:)`, #2000). Its tags stay either way. Until
    /// #2000 BibTeX and RIS read the collection's switch alone and the send read none, so a note its author had
    /// turned off for a document or a section went out.
    ///
    /// - Parameter options: The export's options.
    /// - Returns: The record, or `nil` for a document with no Zotero item.
    public func citationRecord(options: CollectionExportOptions) -> ZoteroJSONExporter.Item? {
        guard var item = zoteroItem else { return nil }
        if !includesNotes(options: options) { item.notes = nil }
        return item
    }

    /// The words the document's leading line prints (M3, D4): the user's `titleOverride` when non-empty,
    /// else the citation (or `title` when no citation). The preview's citation-only card names a document
    /// by it. What a document prints, and in what order, is its plan's (`CollectionDocumentPlan`, L34), and
    /// a contents row's words are `CollectionContentsRow`'s, which until L34 this type's `tocLabel(style:)`
    /// gave with the title alone (#1998) and the heading read whole (#1992, #2002).
    public var exportHeading: String {
        if let override = titleOverride, !override.isEmpty { return override }
        return citation.isEmpty ? title : citation
    }

    public init(
        documentId: String,
        volumeId: String,
        sortOrder: Int,
        bodyDepth: CollectionBodyDepth = .full,
        title: String,
        titleOverride: String? = nil,
        dateLine: String? = nil,
        date: String? = nil,
        bodyText: String,
        noteText: String? = nil,
        noteTexts: [String]? = nil,
        citation: String = "",
        shortCitation: String = "",
        historyStateGovURL: String = "",
        renderModel: FRUSDocumentRenderModel? = nil,
        header: String = "",
        dateline: String? = nil,
        summaryText: String? = nil,
        summaryFormat: ResponseFormat = .general,
        highlights: [ExportHighlight] = [],
        sourceNoteText: String? = nil,
        includeHeadnote: Bool = false,
        headnoteText: String? = nil,
        headnoteFormat: ResponseFormat = .general,
        headnoteAuthorship: SummaryAuthorship = .aiGenerated,
        headnoteWriter: CollectionHeadnoteWriter? = nil,
        applyHighlightsOverride: Bool? = nil,
        includeNotesOverride: Bool? = nil,
        includeFootnotesOverride: Bool? = nil,
        summaryPromptIdOverride: UUID? = nil,
        relatedDocumentCitations: [String] = [],
        zoteroItem: ZoteroJSONExporter.Item? = nil,
        passages: CollectionSelectedPassages.Resolution? = nil,
        settledPages: [CollectionCrossReferences.Page: String] = [:],
        summaryPromptOrigin: CollectionSummaryPromptOrigin = .collection
    ) {
        self.documentId = documentId
        self.volumeId = volumeId
        self.sortOrder = sortOrder
        self.bodyDepth = bodyDepth
        self.title = title
        self.titleOverride = titleOverride
        self.dateLine = dateLine
        self.date = date
        self.bodyText = bodyText
        if let noteTexts {
            self.noteTexts = noteTexts
        } else if let noteText {
            self.noteTexts = [noteText]
        } else {
            self.noteTexts = []
        }
        self.citation = citation
        self.shortCitation = shortCitation
        self.historyStateGovURL = historyStateGovURL
        self.renderModel = renderModel
        self.header = header
        self.dateline = dateline
        self.summaryText = summaryText
        self.summaryFormat = summaryFormat
        self.highlights = highlights
        self.sourceNoteText = sourceNoteText
        self.includeHeadnote = includeHeadnote
        self.headnoteText = headnoteText
        self.headnoteFormat = headnoteFormat
        self.headnoteAuthorship = headnoteAuthorship
        self.headnoteWriter = headnoteWriter
            ?? CollectionHeadnoteWriter(authorship: headnoteAuthorship, storedName: nil, authorLine: nil)
        self.applyHighlightsOverride = applyHighlightsOverride
        self.includeNotesOverride = includeNotesOverride
        self.includeFootnotesOverride = includeFootnotesOverride
        self.summaryPromptIdOverride = summaryPromptIdOverride
        self.summaryPromptOrigin = summaryPromptOrigin
        self.relatedDocumentCitations = relatedDocumentCitations
        self.zoteroItem = zoteroItem
        self.passages = passages
        self.settledPages = settledPages
    }

    /// Returns a copy of this document with `summaryText` set, written in `format` — used after
    /// on-demand summary generation, which only runs for entries whose effective `bodyDepth`
    /// is `.summaryOnly`. All other fields (including `bodyDepth`) are preserved.
    public func withSummary(_ text: String, format: ResponseFormat = .general) -> CollectionExportDocument {
        CollectionExportDocument(
            documentId: documentId, volumeId: volumeId, sortOrder: sortOrder,
            bodyDepth: bodyDepth, title: title, titleOverride: titleOverride, dateLine: dateLine,
            date: date, bodyText: bodyText,
            noteTexts: noteTexts, citation: citation, shortCitation: shortCitation,
            historyStateGovURL: historyStateGovURL,
            renderModel: renderModel, header: header, dateline: dateline,
            summaryText: text, summaryFormat: format, highlights: highlights, sourceNoteText: sourceNoteText,
            includeHeadnote: includeHeadnote, headnoteText: headnoteText,
            headnoteFormat: headnoteFormat, headnoteAuthorship: headnoteAuthorship,
            headnoteWriter: headnoteWriter,
            applyHighlightsOverride: applyHighlightsOverride,
            includeNotesOverride: includeNotesOverride,
            includeFootnotesOverride: includeFootnotesOverride,
            summaryPromptIdOverride: summaryPromptIdOverride,
            relatedDocumentCitations: relatedDocumentCitations,
            zoteroItem: zoteroItem,
            passages: passages,
            settledPages: settledPages,
            summaryPromptOrigin: summaryPromptOrigin)
    }
}

// MARK: - CollectionExportMetadata

/// Sendable snapshot of a `Collection`'s display properties for use by exporters.
///
/// Extracted from the SwiftData model before crossing async boundaries so that
/// exporters can run without holding a reference to the `@MainActor`-bound model.
///
/// The Phase 4 title-page fields (`subtitle`, `authorLine`) and the colophon opt-in are
/// **metadata-driven rendering**, not export items: they are frame furniture with fixed
/// positions (title block leading, colophon trailing) derived from `Collection` fields,
/// so `[CollectionExportItem]` stays a pure content stream and the byte-compat guarantee
/// is provable per renderer — every unset field renders exactly the pre-Phase-4 output.
///
/// Version history:
///   1.0 — Session 32: introduced to satisfy Swift 6 Sendable requirements
///   1.1 — Authoring Phase 4: `subtitle`, `authorLine`, `includeColophon` (defaulted so
///          every existing construction site and no-frame collection is unchanged)
///   1.2 — #377 Phase 4: `projectName`, `projectResearchQuestion` (the active project's
///          provenance, opt-in per `Collection.includeProjectProvenance`; defaulted `nil`)
///   1.3 — M-2: `methodAppendixLines` (the project's query log, opt-in per
///          `Collection.includeMethodAppendix`; defaulted empty, which every renderer skips)
///   1.4 — #1463: `init` resolves `name` through `CollectionExportNaming.title(savedName:)`, so a
///          collection with no name exports titled "Untitled Collection" rather than blank
///   1.5 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with `exportDate`
///          (defaulted `nil`, the app's case: an export is dated when it is rendered, as before);
///          `methodAppendix(enabled:appendix:)`, which reads the app's `QueryMethodAppendix`, stays
///          in the app (`CollectionExporter+App.swift`)
public struct CollectionExportMetadata: Sendable {
    /// The collection's display name — the export title. Never empty: `init` stores the name it is
    /// given trimmed, or "Untitled Collection" when that has no text (`CollectionExportNaming.title`).
    public let name: String
    /// Optional one-line description rendered under the title (pre-Phase-4 behavior).
    public let note: String?
    /// Optional title-page subtitle (Authoring Phase 4). `nil`/empty renders nothing,
    /// keeping the export header byte-identical to pre-Phase-4 output.
    public let subtitle: String?
    /// Optional title-page author/byline (Authoring Phase 4). `nil`/empty renders nothing.
    public let authorLine: String?
    /// Optional project provenance — the name of the project this export was generated under
    /// (#377 Phase 4). `nil` unless the collection opts in (`includeProjectProvenance`) *and* a
    /// project is active; renders a "Project: …" line between the author and the note. The value
    /// is the **live** active project at export time (like `authorLine`'s placeholder), not a
    /// value stored on the collection.
    public let projectName: String?
    /// Optional project research question, rendered under the project name (#377 Phase 4). `nil`
    /// unless a project is active with a non-empty question and the collection opts in.
    public let projectResearchQuestion: String?
    /// When `true`, renderers append a trailing colophon (`CollectionColophon`).
    /// Defaults to `false`, so collections that never opt in export exactly as today.
    public let includeColophon: Bool

    /// The method appendix as flat lines, or empty (M-2).
    ///
    /// Pre-rendered rather than carried as a `QueryMethodAppendix`, because the gating and the
    /// project narrowing both happen at the call site where the SwiftData fetch lives, and a
    /// renderer that received the whole appendix could render an un-narrowed one by mistake.
    /// Empty is the "feature unused" state and every renderer emits nothing for it, so a
    /// collection that never opts in exports byte-identically to before.
    public let methodAppendixLines: [String]

    /// The day the export is dated: what the Word cover's "Exported" line and every colophon print.
    ///
    /// `nil`, which the app passes, dates the export when it is rendered, in the device's own
    /// calendar, as every export always has. A host that must print the same bytes for the same
    /// collection wherever it runs (FRUS Explorer Light, S18a) names the moment, the locale and the
    /// time zone: in the app's Foundation the long date reads "October 26, 2026" in `en_US` and
    /// "26 October 2026" in `en_001`, the locale a Linux server takes when none is set.
    public let exportDate: CollectionExportDate?

    /// Creates a metadata snapshot. The Phase 4 parameters default to "feature unused"
    /// so pre-Phase-4 call sites compile — and render — unchanged.
    ///
    /// `name` is the collection's SAVED name, which may be empty (#1463); the snapshot's `name` is
    /// the title every exporter prints, resolved here so that no construction site can pass a blank
    /// one through.
    public init(name: String, note: String?, subtitle: String? = nil,
                authorLine: String? = nil, projectName: String? = nil,
                projectResearchQuestion: String? = nil, includeColophon: Bool = false,
                methodAppendixLines: [String] = [], exportDate: CollectionExportDate? = nil) {
        self.name = CollectionExportNaming.title(savedName: name)
        self.note = note
        self.subtitle = subtitle
        self.authorLine = authorLine
        self.projectName = projectName
        self.projectResearchQuestion = projectResearchQuestion
        self.includeColophon = includeColophon
        self.methodAppendixLines = methodAppendixLines
        self.exportDate = exportDate
    }

    /// Resolves the export's project provenance from the toggle + the active project's fields —
    /// pure, so the gating is unit-testable without the SwiftData `@Query` lookup at the call site.
    /// Returns `(nil, nil)` when disabled or when there's no active project with a non-empty name;
    /// the research question is dropped when blank. The name is the anchor: no name → no provenance.
    public static func projectProvenance(enabled: Bool, projectName: String?, researchQuestion: String?)
        -> (name: String?, question: String?) {
        guard enabled,
              let name = projectName?.trimmingCharacters(in: .whitespacesAndNewlines),
              !name.isEmpty
        else { return (nil, nil) }
        let question = researchQuestion?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (name, (question?.isEmpty == false) ? question : nil)
    }
}

// MARK: - CollectionExportDate

/// The moment an export is dated, and the calendar its day is written in: the Word cover's
/// "Exported" line and every colophon print the day, long, with no time.
///
/// The app never names one (`CollectionExportMetadata.exportDate` is `nil`), so an export is dated
/// when it is rendered, in the device's locale and time zone, as it always has been. A host outside
/// the app names all three, so the same collection prints the same bytes wherever it is rendered.
///
/// Version history:
///   1.0 — 2026-10-25 (FRUS Explorer Light, S18a): the date the Word exporter and the colophon each
///          took from `Date()` and a `DateFormatter` of the device's locale, passed in
public struct CollectionExportDate: Sendable {
    /// The moment the export is dated.
    public var date: Date
    /// The locale the day is written in; `nil` writes it in the device's own.
    public var locale: Locale?
    /// The time zone the day is read in; `nil` reads it in the device's own.
    public var timeZone: TimeZone?

    /// Creates an export date: now, in the device's locale and time zone, unless told otherwise.
    public init(date: Date = Date(), locale: Locale? = nil, timeZone: TimeZone? = nil) {
        self.date = date
        self.locale = locale
        self.timeZone = timeZone
    }

    /// The formatter an export writes the day with: `.long`, with no time, in this date's locale and
    /// time zone where it names them — otherwise exactly the formatter the exporters made for
    /// themselves.
    public var formatter: DateFormatter {
        let df = DateFormatter(); df.dateStyle = .long; df.timeStyle = .none
        if let locale { df.locale = locale }
        if let timeZone { df.timeZone = timeZone }
        return df
    }
}

// MARK: - CollectionColophon

/// Shared colophon text builder (Authoring Phase 4) — the single source for the trailing
/// "how this artifact was produced" line, so HTML, PDF, and DOCX cannot drift. Rendered
/// only when `CollectionExportMetadata.includeColophon` is set.
///
/// Version history:
///   1.0 — Authoring Phase 4: initial implementation
///   1.1 — Lane EXPORT review round 1 (PV-1): `sourceLines(for:embedsWordCloud:)` names the app's word lists when
///          the export embeds the collection's word cloud
///   1.2 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public; `text(for:dated:)`
///          takes the export's date (`CollectionExportMetadata.exportDate`), `nil` being now, as before
///   1.3 — L58 (#2005): the sources block ends with the collection's own sentence for its compiler's lines
///          (`ProvenanceStatement.compilersLinesSentence`) wherever a document prints one
public enum CollectionColophon {
    /// The colophon line for a resolved item list: app attribution, document/volume
    /// counts, and the compilation date.
    ///
    /// - Parameters:
    ///   - items: The resolved items whose `.document` payloads are counted.
    ///   - exportDate: The compilation date; `nil`, the default, is now, in the device's calendar.
    /// - Returns: A single localized colophon line.
    public static func text(for items: [CollectionExportItem],
                            dated exportDate: CollectionExportDate? = nil) -> String {
        let docs = items.documents
        let docCount = docs.count
        let volCount = Set(docs.map(\.volumeId)).count
        let exportDate = exportDate ?? CollectionExportDate()
        let df = exportDate.formatter, date = exportDate.date
        return String(
            localized: "export.colophon.line",
            defaultValue: "Compiled with FRUS Explorer · \(docCount) document\(docCount == 1 ? "" : "s") from \(volCount) volume\(volCount == 1 ? "" : "s") · \(df.string(from: date))")
    }

    /// The sources block that follows the colophon line (PV-1).
    ///
    /// **Here rather than in each renderer, for the reason this type already exists**: it is the
    /// single source for the trailing "how this artifact was produced" text, so HTML, PDF and DOCX
    /// cannot drift. A sources sentence added to one renderer would ship in one format and vanish
    /// from the other two — the failure W-13 recorded when it found `preambleLines` was not shared.
    ///
    /// The set is derived from the items, never passed in, so an export cannot name a source it did
    /// not use. Empty for a collection of headings alone, and the callers render nothing then.
    ///
    /// The one addition the items cannot show is the word cloud a rich export can embed
    /// (`CollectionExportOptions.includeWordCloud`, which the export sheet sets for PDF, HTML and
    /// Word, `ExportFormat.drawsWordCloud`): it is an export option, not an item, and it is
    /// counted through the app's own lexicons and stopwords, so it adds ``ProvenanceSource/appWordLists``
    /// — what the standalone word-cloud export states (`WordCloudView`). Each renderer passes whether
    /// it actually drew one (the image it holds, not the option, since a collection with no countable
    /// words draws none), so the block names the lists exactly when the figure is there (review round 1).
    ///
    /// - Parameters:
    ///   - items: The resolved items the export prints.
    ///   - embedsWordCloud: Whether this export draws the collection's word cloud.
    public static func sourceLines(for items: [CollectionExportItem], embedsWordCloud: Bool) -> [String] {
        // **No `includesCuratedResolutions`, and the omission is measured rather than an oversight.**
        // PV-1 shipped this call passing `true` whenever an archival-sources block was present, on
        // the assumption that such a block "may carry an identifier the owner matched by hand". It
        // cannot. The block's identifiers come from `ArchivalResolver.documentResolution`, which
        // reads `CentralFilesIndexStore` and `VolumeSourcesIndexStore` and nothing else — and two
        // shipped assertions in `CuratedLotResolutionsTests` prove curated rows are absent from
        // both of the artifacts behind them: `curatedLotsAreNotInCentralFilesIndex` and
        // `curatedLotsHaveNoAuthorityNAID`. `curated-lot-resolutions.json` says the same about
        // itself, and gives the reason: those bundles "feed surfaces that cannot express doubt".
        //
        // So the sentence added doubt to every archival-sources export that the app had in fact
        // guaranteed away — the opposite of this wave's purpose, and worse than saying nothing.
        // Every reader of the curated tables (`CuratedLotResolutionsStore`,
        // `CuratedLibraryResolutionsStore`) is a Source Explorer *view*; the trip packet's
        // `archivalResolution` returns `nil` outright. If an export path ever does render a curated
        // outcome, this is where the disclosure goes back in — `ProvenanceStatementTests` pins the
        // absence so that change cannot be silent. (It named `CollectionExporterTests`, which does
        // not exist; the pinning test is `archivalSourcesDoesNotClaimCuration`.)
        // PV §5 / Q-1: the residual is stated when — and only when — the export actually carries
        // an archival-sources block, since that block is a parse of the volumes' source notes.
        // Derived from the content, not passed by the caller, for the same reason the curated
        // sentence above was removed: a flag a caller sets is a flag a caller sets wrongly.
        let restsOnParse = items.contains { item in
            if case .generated(let block) = item, block.type == .archivalSources { return true }
            return false
        }
        let sources = items.provenanceSources.union(embedsWordCloud ? [.appWordLists] : [])
        // L58 (#2005): a collection's own sentence for the lines its compiler wrote, derived from what prints.
        return ProvenanceStatement.block(for: sources, restsOnSourceNoteParse: restsOnParse,
                                         printsCompilersLines: items.printsCompilersLines)
    }
}

// MARK: - CollectionAIAttribution

/// Shared AI-attribution caption builder (Session 2026-07-03) — the single source for
/// the "this text was written by a model, not a person" label that every exported
/// generated summary (a `.summaryOnly` body or a Phase 5 headnote) carries, so HTML,
/// PDF, DOCX, and the live preview cannot drift. Mirrors the in-app labeling
/// (`SummaryBlockView`'s "AI summary" badge and the Apple Intelligence wording used
/// throughout Summarization).
///
/// Version history:
///   1.0 — Session 2026-07-03: initial implementation
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public
public enum CollectionAIAttribution {
    /// The attribution caption for an exported generated summary.
    ///
    /// `GeneratedSummary` does not currently store a producing-model identifier — the
    /// app's sole `SummarizationProvider` is Apple Intelligence's on-device system
    /// language model (FoundationModels) — so callers today always take the generic
    /// wording. The `modelName` parameter is the seam a stored per-summary model name
    /// would flow through if one is ever recorded.
    ///
    /// - Parameter modelName: The producing model's display name, when the stored
    ///   summary carries one; `nil` (today, always) selects the generic wording.
    /// - Returns: A single localized attribution line.
    public static func label(modelName: String? = nil) -> String {
        if let modelName, !modelName.isEmpty {
            return String(
                localized: "export.aiAttribution.model",
                defaultValue: "AI-generated summary · \(modelName)")
        }
        return String(
            localized: "export.aiAttribution.generic",
            defaultValue: "AI-generated summary · Apple Intelligence (on-device)")
    }

    /// The caption under an exported **headnote**: who wrote it (L58; decision 194), in the words the collection
    /// labels a headnote with (``CollectionWording``, *Headnote* unless the compiler chose their own).
    ///
    /// - Apple Intelligence's, unedited: *Headnote by Apple Intelligence (on-device)*. A headnote the model wrote is
    ///   always labelled so, which is how the app's policy of labelling AI-generated content holds for headnotes.
    /// - A person's: *Headnote by Jane Doe*, by the name the headnote carries (``CollectionHeadnoteWriter``). With no
    ///   name, no caption, as a headnote its author wrote always printed.
    /// - Apple Intelligence's, edited by a person: *Headnote by Jane Doe, from a draft by Apple Intelligence*, or with no
    ///   name *Headnote drafted by Apple Intelligence and edited*.
    ///
    /// Until L58 the caption was worded for the device's user, "AI-generated summary, edited by you", so a recipient's
    /// export of a collection file presented the sender's headnote as the recipient's own (the third review's J8).
    ///
    /// - Parameters:
    ///   - writer: Who wrote the headnote.
    ///   - label: The word the collection labels a headnote with.
    /// - Returns: The localized caption, or `nil` for a person's headnote that names nobody.
    public static func headnoteLabel(writer: CollectionHeadnoteWriter, label: String) -> String? {
        switch writer {
        case .appleIntelligence:
            return String(localized: "export.headnote.by.appleIntelligence",
                          defaultValue: "\(label) by Apple Intelligence (on-device)")
        case .person(let name?):
            return String(localized: "export.headnote.by.person",
                          defaultValue: "\(label) by \(name)")
        case .person(nil):
            return nil
        case .personFromDraft(let name?):
            return String(localized: "export.headnote.by.personFromDraft",
                          defaultValue: "\(label) by \(name), from a draft by Apple Intelligence")
        case .personFromDraft(nil):
            return String(localized: "export.headnote.by.unnamedFromDraft",
                          defaultValue: "\(label) drafted by Apple Intelligence and edited")
        }
    }
}

// MARK: - CollectionHeadnoteWriter

/// Who wrote a headnote, as an export, the Note on the Text and a collection file name them (L58; decisions 194 and
/// 234): Apple Intelligence, a person by the name the headnote carries, or a person editing Apple Intelligence's draft.
///
/// **The name is the one the headnote was stamped with when it was written** (`GeneratedSummary.writerName`, L43): the
/// collection's author line at that moment, which serves as the compiler's name (decision 234). A headnote written
/// before L43, or in a collection with no author line, carries none, and is named by the collection's author line as it
/// reads now: it was written on this account, in this collection. **A headnote a collection file brought** carries its
/// sender's name (`FRUSCollectionFile.Headnote.writerName`), so a recipient's own author line never claims it; where the
/// file names nobody, the import stamps ``unnamed``, which names nobody and takes no author line after it.
///
/// Version history:
///   1.0 — L58: initial implementation
public enum CollectionHeadnoteWriter: Sendable, Equatable {
    /// Apple Intelligence wrote the headnote, and nobody edited it.
    case appleIntelligence
    /// A person wrote it: their name, or `nil` where the headnote names nobody.
    case person(name: String?)
    /// Apple Intelligence drafted it and a person edited it: their name, or `nil`.
    case personFromDraft(name: String?)

    /// The stored name of a headnote whose writer is named by no one (L58): what an import stamps on a person's
    /// headnote that its file names no writer for. It is empty, as no name the app stamps is (a stamp is trimmed and an
    /// empty author line stamps none), and unlike a missing name it takes no author line after it.
    public static let unnamed = ""

    /// The writer of a headnote with `authorship`, named by the name it carries, else the collection's author line.
    ///
    /// - Parameters:
    ///   - authorship: The headnote's authorship.
    ///   - storedName: The name it was stamped with (`writerName`): `nil` where it was never stamped, ``unnamed`` where
    ///     its file named nobody.
    ///   - authorLine: The collection's author line, which names a headnote that was never stamped.
    public init(authorship: SummaryAuthorship, storedName: String?, authorLine: String?) {
        switch authorship {
        case .aiGenerated:
            self = .appleIntelligence
        case .userWritten:
            self = .person(name: Self.name(storedName: storedName, authorLine: authorLine))
        case .aiEdited:
            self = .personFromDraft(name: Self.name(storedName: storedName, authorLine: authorLine))
        }
    }

    /// The writer's name: the stored one, trimmed, where it was stamped (``unnamed`` naming nobody), else the author
    /// line, trimmed; `nil` where neither gives one.
    public static func name(storedName: String?, authorLine: String?) -> String? {
        if let storedName {
            let name = storedName.trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty ? nil : name
        }
        guard let line = authorLine?.trimmingCharacters(in: .whitespacesAndNewlines), !line.isEmpty else { return nil }
        return line
    }

    /// The headnote's authorship, as the model and a collection file store it.
    public var authorship: SummaryAuthorship {
        switch self {
        case .appleIntelligence: return .aiGenerated
        case .person: return .userWritten
        case .personFromDraft: return .aiEdited
        }
    }

    /// The person's name, or `nil` for Apple Intelligence's headnote and one that names nobody.
    public var name: String? {
        switch self {
        case .appleIntelligence: return nil
        case .person(let name), .personFromDraft(let name): return name
        }
    }
}

// MARK: - CollectionExportExcerpt

/// A resolved excerpt payload (Authoring Phase 5): the frozen verbatim passage plus the
/// provenance metadata renderers need for the auto-citation source line and the optional
/// colour accent. Deliberately minimal — the entry's stored offsets/renderingVersion are
/// anchoring metadata for a later precision-rendering flip (A9), not rendering inputs, so
/// they never travel on the item.
///
/// Version history:
///   1.0 — Authoring Phase 5 (excerpts): initial implementation
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with its
///          initialiser spelled out; `color` is the kit's `HighlightColor`, which
///          `DocumentHighlight.Color` names
public struct CollectionExportExcerpt: Sendable {
    /// The frozen verbatim passage (the excerpt entry's `text`).
    public let text: String
    /// The source FRUS document identifier (provenance).
    public let documentId: String
    /// The source volume identifier (provenance).
    public let volumeId: String
    /// The formatted history.state.gov-style citation for the source line — the same
    /// citation formatting document items use; empty when no provenance could be
    /// resolved (renderers then omit the source line).
    public let citation: String
    /// The source highlight's colour raw value (`DocumentHighlight.Color`), when the
    /// excerpt was created from a highlight — drives the quote block's accent. `nil`
    /// for excerpts captured from a plain selection.
    public let colorTag: String?

    /// Creates an excerpt payload.
    public init(text: String, documentId: String, volumeId: String, citation: String, colorTag: String?) {
        self.text = text
        self.documentId = documentId
        self.volumeId = volumeId
        self.citation = citation
        self.colorTag = colorTag
    }

    /// The typed colour accent, or `nil` for a quotation that was made from no highlight.
    public var color: HighlightColor? {
        colorTag.map(HighlightColor.init(stored:))
    }
}

// MARK: - CollectionGeneratedRow

/// One row of a resolved generated apparatus block (Authoring Phase 6): text plus
/// optional secondary text, an optional external link, and an optional indent level —
/// generic enough that every block type (bibliography entry, chronology line, archival
/// collection, person, tag) renders through one row shape, so each exporter styles rows
/// in exactly ONE switch arm total (per-block designed layouts are a later,
/// exporter-local upgrade).
///
/// Version history:
///   1.0 — Authoring Phase 6 (core): initial implementation
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public
///   1.2 — L52: ``linkTargets``, the terms and persons whose links in the documents' text lead to the row on the web page
///          (decisions 174 and 202); empty, and so nothing new to print, for every row of every other block
public struct CollectionGeneratedRow: Sendable {
    /// The row's primary text (e.g. a citation, a person's name, a tag).
    public let text: String
    /// Optional secondary text rendered after/below the primary (e.g. a description or
    /// a "Documents 3, 7, 12" reference list). `nil` renders nothing.
    public let secondaryText: String?
    /// Optional external link for the row (e.g. a NARA catalog URL). HTML links the
    /// row text; DOCX emits a real hyperlink relationship; PDF renders the URL as
    /// visible small text (CoreText frame drawing has no link annotations — documented
    /// tradeoff in `PDFCollectionExporter`).
    public let url: String?
    /// Nesting indent (0 = flush; each level steps the row inward). Used by outline-
    /// shaped blocks such as the archival-sources tree.
    public let indentLevel: Int
    /// What leads to the row on the web page (L52; decisions 174 and 202): each term or person whose link in a document's
    /// text goes to this row, by its volume and the editors' id. *Abbreviations & Terms* gives each row its one term, the
    /// Persons Index each row the persons of its identity the collection's documents name. The web page gives such a row
    /// an anchor and writes each of those links to it; Word and the PDF print the row as any other. Empty for every
    /// other row.
    public let linkTargets: [CollectionLinkTarget]

    /// Creates a row; secondary text, URL, indent and link targets default to "none".
    public init(text: String, secondaryText: String? = nil, url: String? = nil, indentLevel: Int = 0,
                linkTargets: [CollectionLinkTarget] = []) {
        self.text = text
        self.secondaryText = secondaryText
        self.url = url
        self.indentLevel = indentLevel
        self.linkTargets = linkTargets
    }
}

// MARK: - CollectionLinkTarget

/// A term or a person a link in a document's text names (L52): what the link's row on the web page is found by, the
/// volume and the editors' id, which is how the index keys them (`terms`, `person_rollup_member`) and how one
/// abbreviation that means two things is two rows (the third review's J5: `frus1946v11`'s *BA* is `t_BA1`, Buenos Aires,
/// and `t_BA2`, the Division of Brazilian Affairs).
///
/// Version history:
///   1.0 — L52: initial implementation
public struct CollectionLinkTarget: Sendable, Hashable {
    /// What a link names.
    public enum Kind: String, Sendable, Hashable {
        /// A term of its volume's list, a `<gloss target>`.
        case term
        /// A person of its volume's list, a `<persName corresp>`.
        case person
    }

    /// What the link names.
    public let kind: Kind
    /// The volume of the document the link is in.
    public let volumeId: String
    /// The editors' id, bare, as the index stores it: `t_Dept1`, `p_BMG1`.
    public let ref: String

    /// A target, its id read as the index reads a link's (``IndexingPipeline/normalizeTermRef(_:)``): the part after a
    /// `#`, so `#t_Dept1` and `t_Dept1` are one target, and a person's `frus1932v03#p_JNT1` is `p_JNT1` in the document's
    /// own volume, where the index keys its mentions.
    public init(kind: Kind, volumeId: String, ref: String) {
        self.kind = kind
        self.volumeId = volumeId
        self.ref = IndexingPipeline.normalizeTermRef(ref) ?? ref
    }
}

// MARK: - CollectionGeneratedBlock

/// A fully **pre-resolved** generated apparatus block (Authoring Phase 6): the block
/// type, its localized title, and the resolved rows. Exporters are pure consumers — all
/// computation happens in `CollectionGeneratedBlocks.resolve` inside the single resolve
/// pipeline, so preview and every export format render identical block content.
///
/// Rows are never serialized anywhere; only the block *type* persists (on the entry and
/// in `.fruscollection` files) and rows re-resolve against the current data every time.
///
/// Version history:
///   1.0 — Authoring Phase 6 (core): initial implementation
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with its
///          initialiser spelled out
///   1.2 — L50: ``coverageLine``, printed under the title by every format; ``rows`` is empty only beside one
public struct CollectionGeneratedBlock: Sendable {
    /// Which apparatus block this is.
    public let type: CollectionGeneratedBlockType
    /// The localized block title — the rendered section title and the ToC label.
    public let title: String
    /// The resolved rows, in display order. Empty only where ``coverageLine`` says that none of the collection's volumes
    /// gives the block anything, and stands in the place of *Nothing to list* (L50).
    public let rows: [CollectionGeneratedRow]
    /// The line of coverage (L50; `CollectionBlockCoverage`), printed under the title: what the collection's volumes
    /// give the block, where some or all of them give it nothing. `nil` for a block every volume fills, and for one that
    /// fills from no layer of the editors'. After it, what the block leaves out (L52), and for *Archival Files Cited*
    /// (L53), which has no layer, what the footnote grammar reads, on every page that prints the block.
    public let coverageLine: String?

    /// Creates a resolved block.
    public init(type: CollectionGeneratedBlockType, title: String, rows: [CollectionGeneratedRow],
                coverageLine: String? = nil) {
        self.type = type
        self.title = title
        self.rows = rows
        self.coverageLine = coverageLine
    }
}

// MARK: - CollectionExportItem

/// One item in a composed collection export: a resolved document, a section heading, an
/// editorial prose block, an excerpt quotation, or a generated apparatus block.
/// Exporters render an ordered `[CollectionExportItem]`, so a collection can be an
/// authored, sectioned reader rather than a flat document list (Phase 3a).
///
/// Version history (contract changes are compile-caught across all exporters and covered
/// by the exporter contract tests):
///   Phase 3a — `document` / `heading` / `prose`
///   Authoring Phase 4 — `heading` gains `level: Int` (1...`CollectionOutline.maxLevel`);
///     producers emit `CollectionOutline`-resolved depths, renderers clamp defensively.
///     Level 1 renders exactly the pre-Phase-4 heading in every format.
///   Authoring Phase 5 — `excerpt(CollectionExportExcerpt)`: a frozen quotation rendered
///     as a styled block quote + auto-citation source line in HTML/PDF/DOCX; the
///     reference formats (Zotero RIS, BibTeX) skip it by design, like heading/prose.
///   Authoring Phase 6 — `generated(CollectionGeneratedBlock)`: a pre-resolved apparatus
///     block rendered as a titled plain table/list in HTML/PDF/DOCX and listed in ToCs
///     by title (like sections); the reference formats skip it by design.
///   2026-10-25 (FRUS Explorer Light, S18a) — moved to FRUSCoreKit, public; `prose` carries the
///     block's paragraphs of `ProseFormattedSpan`, decoded when the item is resolved, where it
///     carried the stored RTF and each exporter decoded it with `CollectionProse.paragraphs(fromRTF:)`
public enum CollectionExportItem: Sendable {
    /// A FRUS document, fully resolved.
    case document(CollectionExportDocument)
    /// A section heading: the title text plus its resolved nesting level (1 = top-level,
    /// exactly the pre-Phase-4 rendering; 2–3 render as stepped sub-section headings).
    case heading(String, level: Int)
    /// An editorial prose block (Phase 3b), as the paragraphs of formatted spans every format
    /// renders: bold, italic, underline, colour and links. The host decodes the stored rich text
    /// once, when it resolves the item — the app's resolver with
    /// `CollectionProse.paragraphs(fromRTF:)`, a host outside the app with its own reader of the
    /// same RTF — so HTML, Word and PDF render the same spans. `[]` renders nothing.
    case prose([[ProseFormattedSpan]])
    /// A frozen verbatim quotation with provenance (Authoring Phase 5) — rendered as a
    /// quote block plus a source-citation line in the rich formats; dropped by the
    /// flat reference formats.
    case excerpt(CollectionExportExcerpt)
    /// A pre-resolved generated apparatus block (Authoring Phase 6) — rendered as a
    /// titled row list in the rich formats; dropped by the flat reference formats.
    case generated(CollectionGeneratedBlock)
}

extension Array where Element == CollectionExportItem {

    /// What this collection's contents actually drew on, for the export's sources block (PV-1).
    ///
    /// **Derived from the items rather than declared by the caller**, so an export cannot claim a
    /// source it did not use or omit one it did. The mapping is per item kind and per apparatus
    /// block, and each entry is a claim about where the bytes came from:
    ///
    /// - a document or a frozen quotation is the printed record, so ``ProvenanceSource/frusText``;
    /// - a `.summaryOnly` body was written by the on-device model, so ``ProvenanceSource/appModel``,
    ///   and so was a headnote it wrote that the export prints, the author's edit of one included
    ///   (#2005, L34);
    /// - the researcher's own prose, and a thematic index built from their tags, are
    ///   ``ProvenanceSource/yourReading``;
    /// - an archival-sources block carries NARA identifiers where they resolved, so it adds
    ///   ``ProvenanceSource/naraCatalog`` — and the note it parsed remains FRUS's;
    /// - a persons index is rolled up through the authority join, so
    ///   ``ProvenanceSource/ohPeopleRegister``;
    /// - the documents cited and not included are the editors' own references, read from the
    ///   volumes' notes, so ``ProvenanceSource/frusText`` (L51);
    /// - the abbreviations and terms are the volumes' own lists, by the editors' links to them, so
    ///   ``ProvenanceSource/frusText`` (L52);
    /// - the archival files cited are the editors' own words in the volumes' notes, so ``ProvenanceSource/frusText``
    ///   (L53). The State Department's schedule decided at index time which decimal numbers the grammar reads as a
    ///   class, and the block prints none of its words.
    ///
    /// A bibliography and a chronology add nothing: both are built from the documents' own
    /// metadata, which `frusText` already covers.
    public var provenanceSources: Set<ProvenanceSource> {
        var out: Set<ProvenanceSource> = []
        for item in self {
            switch item {
            case .document(let d):
                out.insert(.frusText)
                if d.bodyDepth == .summaryOnly { out.insert(.appModel) }
                // A headnote the app's model wrote, or wrote and the author edited, prints the model's words
                // (#2005, L34). Until L34 the statement went on saying "and from no other source" over it.
                if d.includeHeadnote, let headnote = d.headnoteText, !headnote.isEmpty,
                   d.headnoteAuthorship != .userWritten {
                    out.insert(.appModel)
                }
            case .excerpt:
                out.insert(.frusText)
            case .prose:
                out.insert(.yourReading)
            case .heading:
                break
            case .generated(let block):
                switch block.type {
                case .bibliography, .chronology: out.insert(.frusText)
                case .archivalSources:           out.formUnion([.frusText, .naraCatalog])
                case .personsIndex:              out.formUnion([.frusText, .ohPeopleRegister])
                case .thematicIndex:             out.insert(.yourReading)
                case .documentsCited:            out.insert(.frusText)
                case .abbreviations:             out.insert(.frusText)
                case .archivalFilesCited:        out.insert(.frusText)
                // The app's account of what the collection's documents print (L58): it reads the volumes and the
                // compiler's settings, and every source it names is one the items already add.
                case .noteOnTheText:             break
                }
            }
        }
        return out
    }

    /// Whether a document prints a line its compiler wrote (L58; #2005): a title of theirs, which the date line under
    /// it goes with, or a headnote a person wrote or edited. The statement of sources then ends with the collection's
    /// own sentence for them (`ProvenanceStatement.compilersLinesSentence`). A headnote Apple Intelligence wrote adds the
    /// app's model instead (`provenanceSources`), and a note block the reader's own reading.
    public var printsCompilersLines: Bool {
        documents.contains { doc in
            if doc.trimmedTitleOverride != nil { return true }
            guard doc.includeHeadnote, let headnote = doc.headnoteText, !headnote.isEmpty else { return false }
            return doc.headnoteAuthorship != .aiGenerated
        }
    }

    /// The `.document` payloads, in order (heading/prose items dropped). Used where an
    /// exporter needs the documents alone — e.g. the collection word cloud.
    public var documents: [CollectionExportDocument] {
        compactMap { if case .document(let doc) = $0 { return doc } else { return nil } }
    }
}

// MARK: - ProseFormattedSpan

/// One run of editorial-prose text plus the concrete inline formatting decoded from a
/// Phase 3b rich-text blob. Bold/italic come from the run's `NSFont`/`UIFont` symbolic
/// traits, underline from the underline-style attribute, `colorHex` from the
/// foreground colour, and `linkURL` from the `.link` attribute (Session 2026-07-03 —
/// the editor's Link control; RTF round-trips it as a `HYPERLINK` field). Produced by
/// `CollectionProse.append(text:bold:italic:underline:colorHex:linkURL:to:)`, which the app's
/// `CollectionProse.paragraphs(fromRTF:)` calls for each run it reads, and a host's own reader
/// for each of its runs.
///
/// Version history:
///   1.0 — 2026-07-01: with `CollectionProse`
///   1.1 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with its
///          initialiser spelled out
public struct ProseFormattedSpan: Sendable {
    /// The run's text. May contain single `\n` line breaks; paragraph breaks (blank
    /// lines) are already split out into separate paragraphs by the decoder.
    public let text: String
    /// `true` when the run's font carries the bold symbolic trait.
    public let bold: Bool
    /// `true` when the run's font carries the italic symbolic trait.
    public let italic: Bool
    /// `true` when the run carries a non-zero underline style.
    public let underline: Bool
    /// Uppercase `RRGGBB` (no leading `#`), or `nil` for (near-)black default text so
    /// ordinary prose isn't tagged with a redundant colour. The colour as the light
    /// appearance draws it, whatever appearance the export runs under, so typed text is
    /// `nil` in dark mode too (see `CollectionProse`).
    public let colorHex: String?
    /// The run's `.link` URL as a string, or `nil` for unlinked text. HTML renders it as
    /// an `<a href>`, DOCX as a real `<w:hyperlink>` relationship, PDF as underlined text
    /// followed by the visible URL (CoreText frame drawing has no link annotations).
    public let linkURL: String?

    /// Creates a span.
    public init(text: String, bold: Bool, italic: Bool, underline: Bool, colorHex: String?,
                linkURL: String?) {
        self.text = text
        self.bold = bold
        self.italic = italic
        self.underline = underline
        self.colorHex = colorHex
        self.linkURL = linkURL
    }
}

// MARK: - CollectionProse

/// The rules that turn a rich-text prose block's formatted runs into the paragraphs of
/// `ProseFormattedSpan` every exporter (HTML, DOCX, PDF) renders, so no format reads prose
/// formatting its own way. Blank lines (`"\n\n"`) split paragraphs; each paragraph is an ordered
/// list of spans covering its text.
///
/// The host decodes a stored block into runs and hands each run to `append`: the app reads the
/// editor's RTF, or a legacy Phase 3b JSON blob, with `paragraphs(fromRTF:)`, which stays in the
/// app with AppKit and UIKit (`CollectionExporter+App.swift`); FRUS Explorer Light reads the same
/// RTF with a codec of its own, held to the app's reading by golden spans. A colour reaches a span
/// as `hex(r:g:b:)` writes it, as the light appearance draws it (see the app's extension).
///
/// Version history:
///   1.0 — 2026-07-01: the shared decoder, as PDF and DOCX began rendering headings and prose
///   1.1 — 2026-07-02: a legacy Phase 3b JSON payload decodes instead of being dropped
///   1.2 — 2026-07-03: `linkURL`, from the editor's Link control
///   1.3 — Session 2026-10-24 (FRUS Explorer Light, S15d's follow-up): a colour is read as the
///          light appearance draws it, whatever appearance the export or the live preview runs
///          under, so typed text is no longer white in either when that appearance is dark
///   1.4 — Session 2026-10-25: a colour outside sRGB is clamped to it before it is formatted, so
///          iOS writes six hex digits for it, as the Mac does
///   1.5 — 2026-10-25 (FRUS Explorer Light, S18a): the span rules, `append(text:bold:italic:
///          underline:colorHex:linkURL:to:)` and `hex(r:g:b:)`, are FRUSCoreKit's and public; decoding
///          a stored block stays in the app, whose resolver now decodes it when it builds the item
///   1.6 — L193 (L192's finding 9): a blank line whose two breaks are in two runs starts a paragraph too, where the text's
///          formatting changes between them
public enum CollectionProse {
    /// Splits one formatted run on blank lines (`"\n\n"`) and appends the resulting spans,
    /// starting a new paragraph at each blank line — the single splitting rule both decode
    /// paths share.
    ///
    /// **A blank line can be split between two runs** (L193; L192's finding 9): a bold title, a Return, Bold turned off, and
    /// another Return is a run ending in a break and a run beginning with one. Neither holds the blank line, so the title and
    /// the paragraph under it were one paragraph with two breaks in it. The two breaks are taken together here, so a text's
    /// paragraphs don't depend on where its formatting changes.
    public static func append(text: String, bold: Bool, italic: Bool, underline: Bool,
                              colorHex: String?, linkURL: String?,
                              to paragraphs: inout [[ProseFormattedSpan]]) {
        var text = text
        if text.hasPrefix("\n"), let last = paragraphs.last?.last, last.text.hasSuffix("\n") {
            paragraphs[paragraphs.count - 1].removeLast()
            if last.text.count > 1 {
                paragraphs[paragraphs.count - 1].append(
                    ProseFormattedSpan(text: String(last.text.dropLast()), bold: last.bold, italic: last.italic,
                                       underline: last.underline, colorHex: last.colorHex, linkURL: last.linkURL))
            }
            paragraphs.append([])
            text.removeFirst()
        }
        let parts = text.components(separatedBy: "\n\n")
        for (index, part) in parts.enumerated() {
            if index > 0 { paragraphs.append([]) }   // a blank line starts a new paragraph
            if !part.isEmpty {
                paragraphs[paragraphs.count - 1].append(
                    ProseFormattedSpan(text: part, bold: bold, italic: italic,
                                       underline: underline, colorHex: colorHex,
                                       linkURL: linkURL))
            }
        }
    }

    /// Formats an RGB triple as uppercase `RRGGBB`, returning `nil` for (near-)black so
    /// ordinary prose isn't tagged with a redundant colour.
    ///
    /// Each component is clamped to 0…1 first. UIKit reads a colour outside sRGB, such as a
    /// Display P3 red, back from RTF as extended sRGB (1.093, −0.227, −0.150), and `%02X` wrote
    /// that as `116FFFFFFC7FFFFFFDA`: no colour in HTML, and a `w:val` Word may call damaged. The
    /// Mac's `usingColorSpace(.sRGB)` already clamps, so both write `FF0000`. A component is
    /// still truncated, not rounded, so no colour inside sRGB changes its hex.
    public static func hex(r: CGFloat, g: CGFloat, b: CGFloat) -> String? {
        if r < 0.08, g < 0.08, b < 0.08 { return nil }   // (near-)black default text
        func byte(_ x: CGFloat) -> Int { Int(min(max(x, 0), 1) * 255) }
        return String(format: "%02X%02X%02X", byte(r), byte(g), byte(b))
    }
}

// MARK: - CollectionExporter

/// Protocol for turning a `CollectionExportMetadata` + its ordered items into a file on disk.
///
/// Implementations must write their output to a temporary URL and return it.
/// The caller is responsible for presenting a share sheet or saving the file.
///
/// All methods are `async` to accommodate I/O and rendering work.
///
/// Version history:
///   1.0 — Session 22: initial implementation
///   1.1 — Session 32: replaced `Collection` parameter with `CollectionExportMetadata`
///   1.2 — Session 73: `export()` marked `@MainActor` to satisfy CoreGraphics/CoreText
///          thread-safety requirements; previously crashed when called off the main thread
///   1.3 — Session 128: `options: CollectionExportOptions` parameter added; backward-compat
///          no-options overload provided via protocol extension
///   1.4 — Collections rework Phase 3a: primary parameter is now an ordered
///          `[CollectionExportItem]` (documents + headings + prose); a `documents:`
///          convenience overload wraps a flat document list as `.document` items
///   1.5 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, so an exporter in
///          the kit conforms to it; the PDF exporter, the app's, conforms as before
public protocol CollectionExporter {
    /// Exports `metadata` and its ordered `items` to a temporary file using the given `options`.
    ///
    /// - Returns: A `file://` URL pointing to the written output.
    /// - Throws: `ExportError` on rendering or I/O failure.
    @MainActor
    func export(
        metadata: CollectionExportMetadata,
        items: [CollectionExportItem],
        options: CollectionExportOptions
    ) async throws -> URL
}

extension CollectionExporter {
    /// Convenience: export a flat list of documents, wrapped as `.document` items.
    @MainActor
    public func export(
        metadata: CollectionExportMetadata,
        documents: [CollectionExportDocument],
        options: CollectionExportOptions = CollectionExportOptions()
    ) async throws -> URL {
        try await export(metadata: metadata, items: documents.map { .document($0) }, options: options)
    }

    /// Backward-compatible overload that uses default `CollectionExportOptions`.
    @MainActor
    public func export(
        metadata: CollectionExportMetadata,
        items: [CollectionExportItem]
    ) async throws -> URL {
        try await export(metadata: metadata, items: items, options: CollectionExportOptions())
    }
}

// MARK: - Source-note display

/// The one label rule every export surface applies to a stored source note (#960).
///
/// Post-1969 volumes' stored notes ALREADY lead with `Source:` — the TEI carries the label —
/// while every renderer prepends its own. Before this rule the doubling shipped in all three
/// formats **and the in-app preview** (the preview is the HTML renderer), masked in HTML from
/// naive search because the label carries markup (`<strong>Source:</strong> Source: …`).
/// Fixing it per-renderer would be three sites that can drift; this is the single point.
public enum SourceNoteDisplay {
    /// `sourceNote` without any leading `Source:` label, ready for a renderer that adds its own.
    public static func withoutLeadingLabel(_ sourceNote: String) -> String {
        var t = sourceNote.trimmingCharacters(in: .whitespaces)
        if let r = t.range(of: #"^Source\s*:\s*"#, options: [.regularExpression, .caseInsensitive]) {
            t.removeSubrange(r)
        }
        return t
    }
}

// MARK: - CollectionExportNaming

/// The name an export of a collection carries, in its title and in its file name (#1463).
///
/// A collection can be saved with no name: a reader clears it, or exports a new collection from its
/// editor before naming it — the editor names it "Untitled Collection" only when it closes. The export
/// sheet passed the saved name through, and each exporter named its file with a private sanitizer that
/// only replaced `/:\?%*|"<>`. So an unnamed collection exported as a hidden `.html`, `.docx`, `.pdf` or
/// `.bib` file (or as `-zotero.ris`) under a blank title, a name opening with a dot hid its file too,
/// and the live preview, which had a fallback of its own, was the one place that read "Untitled
/// Collection".
///
/// The title is #1359's rule for a collection listed by name, `CollectionEditorNaming.listName` — the
/// name trimmed, or "Untitled Collection" — applied by `CollectionExportMetadata.init`, so the HTML
/// `<title>` and heading, the Word and PDF covers and the word-cloud figure all print it. Every
/// exporter, and the shareable `.fruscollection` file, names its file through `fileName`.
///
/// Version history:
///   1.0 — #1463: initial implementation, replacing the five exporters' private `sanitized(_:)` and
///          the export sheet's inline copy of it for the native file
///   1.1 — #1498: `fileName` cuts a stem too long for the file system (`ExportFileName`); #1497:
///          `zoteroCollectionName`, the name of the Zotero collection a send creates
///   1.2 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with
///          `CollectionEditorNaming`, whose `listName` the title is
public enum CollectionExportNaming {

    /// The characters a file name may not carry here, each written as `-` — the set that the five
    /// exporters' private sanitizers and the export sheet's inline copy, which this replaces, each
    /// wrote as `-`: the path separators `/` and `:`, and `\?%*|"<>`.
    private static let hostileCharacters = CharacterSet(charactersIn: "/:\\?%*|\"<>")

    /// The title an export of a collection saved under `savedName` carries: the name trimmed, or
    /// "Untitled Collection" when it has no text — what a list row names the same collection.
    public static func title(savedName: String) -> String {
        CollectionEditorNaming.listName(savedName: savedName)
    }

    /// The file name an export of a collection saved under `savedName` is written under, ending in
    /// `suffix` (".html", "-zotero.ris"): its `title`, each hostile character written as `-`, with the
    /// dots and spaces that open it removed — so the file is never hidden. A title with nothing else
    /// in it names the file "Untitled Collection".
    ///
    /// A title too long for a file name is cut, on a whole character, so the name and its suffix fit
    /// (`ExportFileName`, #1498): uncut, a name past the file system's 255 UTF-16 units failed every
    /// format's write in the temporary directory. The export's title, and a `.fruscollection` file's own
    /// name field, keep the whole name; only the file's name is cut.
    public static func fileName(savedName: String, suffix: String) -> String {
        fileName(title: title(savedName: savedName), untitled: title(savedName: ""), suffix: suffix)
    }

    /// The same for anything else that has a name, such as a working corpus (row L195).
    ///
    /// - Parameters:
    ///   - title: Its name as its lists show it.
    ///   - untitled: What a list calls one with no name, for a title that leaves nothing a file can be named by.
    ///   - suffix: What the file's name ends in.
    /// - Returns: The file's name.
    public static func fileName(title: String, untitled: String, suffix: String) -> String {
        let written = title
            .components(separatedBy: hostileCharacters)
            .joined(separator: "-")
        let stem = ExportFileName.fitting(String(written.drop(while: { $0 == "." || $0.isWhitespace })),
                                          reserving: ExportFileName.length(of: suffix))
        return (stem.isEmpty ? untitled : stem) + suffix
    }

    /// The name of the Zotero collection a collection saved under `savedName` becomes when the export
    /// sheet sends it to the reader's Zotero library (#1497): the name trimmed, or "FRUS Explorer
    /// Collection - yyyy-mm-dd" for a collection with no name — the owner's decision D16 (2026-09-28).
    ///
    /// The send passed the saved name through untrimmed, and no name at all when it was empty, so an
    /// unnamed collection's items landed loose in the library, and a name of spaces made a Zotero
    /// collection named with spaces. Only the Zotero send reads this: a file export keeps "Untitled
    /// Collection" (`title`), while a send lands in a library that keeps every earlier one, where the
    /// day tells two unnamed sends apart.
    ///
    /// - Parameters:
    ///   - savedName: The collection's saved name, which may be empty or padded.
    ///   - date: When the send is made.
    ///   - timeZone: The zone the day is read in — the reader's own, so it is the day on their
    ///     calendar.
    public static func zoteroCollectionName(savedName: String, on date: Date = Date(),
                                            timeZone: TimeZone = .current) -> String {
        let trimmed = savedName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return String(format: String(localized: "export.zotero.collection.untitled %@",
                                     defaultValue: "FRUS Explorer Collection - %@"),
                      formatter.string(from: date))
    }

    /// Where an export of a collection saved under `savedName` is written: `fileName(savedName:suffix:)`
    /// in the temporary directory.
    public static func temporaryFileURL(savedName: String, suffix: String) -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(fileName(savedName: savedName, suffix: suffix))
    }
}

// MARK: - ExportFileName

/// An export's file name, cut to fit the file system (#1498).
///
/// Nothing capped the names the app writes: a collection's name became its export's stem whole, and an analytics
/// figure's title its file's. Both now pass through here — `CollectionExportNaming.fileName`, which every collection
/// exporter and the `.fruscollection` writer name their file through, `AnalyticsExportDelivery.filenameStem`, and the
/// Archives Visit packet's PDF (`TripPacketPDFRenderer.fileName(title:)`).
///
/// **What the limit counts was measured, and it is not bytes** (review round 1, 2026-10-01, on APFS — the build Mac's
/// temporary directory, which is also where the iOS simulator writes). A name may take 255 UTF-16 units of its
/// canonically DECOMPOSED form, the form Foundation hands the file system: 255 `a` or 251 `外` and `.pdf` (757 bytes of
/// UTF-8) are written, and one more of either fails with errno 63, "File name too long" — the error
/// `CollectionExportNamingTests` met. A file URL holds its last component decomposed too: `appendingPathComponent`
/// returns `ǖ` (U+01D6, two bytes as typed) as `u` and two combining marks, five bytes. A character can decompose into
/// more units than it takes bytes as typed — `ǖ` is 2 bytes and 1 unit, but 3 units decomposed — so 118 of them and
/// `.pdf`, 240 bytes as typed, failed the write. The 2026-09-27 triage measured 255 and 256 with ASCII names, which
/// cannot tell bytes from units, and this type first budgeted the bytes as typed, which let that name through.
///
/// So `length(of:)` counts the UTF-8 bytes of the decomposed form. That is never less than the UTF-16 units APFS
/// counts (a scalar takes at least as many UTF-8 bytes as UTF-16 units), it is the same whichever form a name arrives
/// in, and it is what a file system that limits bytes would be handed — ext4 and most Linux file systems, behind a
/// share — which is reasoned, not measured. The cost falls on decomposing scripts: an accented letter counts 3, a
/// Hangul syllable 6 to 9.
///
/// Version history:
///   1.0 — #1498 and the 2026-09-28 audit's analytics stem: initial implementation
///   1.1 — #1498 review, round 1: `length(of:)` counts the decomposed form's UTF-8 bytes, which bounds the UTF-16 units
///          the file system counts, and `maxBytes` is `maxLength`; the trip packet's PDF names its file here too
///   1.2 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with `CollectionExportNaming`
public enum ExportFileName {

    /// The longest a file name may be here, suffix included, by `length(of:)`: the file system's 255, less 15, so a
    /// name the system lengthens when the reader keeps a second copy beside the first — Finder adds " 2" — still fits.
    public static let maxLength = 240

    /// How long `name` is for a file name: the UTF-8 bytes of its canonically decomposed form, the form Foundation
    /// hands the file system. The count is additive over a string's characters and the same for every normalization
    /// of one name, so a name read back from a file URL — decomposed — measures what it measured when it was made.
    public static func length(of name: String) -> Int {
        name.decomposedStringWithCanonicalMapping.utf8.count
    }

    /// `stem` cut so that it, and `reservedLength` more, fit within `maxLength` by `length(of:)` — whole when it
    /// already fits. The cut falls between two characters, never inside one (a combining accent stays on its letter, a
    /// flag stays a flag), and any whitespace it leaves at the end is dropped.
    ///
    /// - Parameters:
    ///   - stem: The name's own part.
    ///   - reservedLength: The `length(of:)` of what the caller puts around it — a suffix, a prefix and a date.
    /// - Returns: The stem, cut to fit; empty when nothing fits.
    public static func fitting(_ stem: String, reserving reservedLength: Int) -> String {
        let budget = max(maxLength - reservedLength, 0)
        guard length(of: stem) > budget else { return stem }
        var used = 0
        var end = stem.startIndex
        for index in stem.indices {
            let size = length(of: String(stem[index]))
            if used + size > budget { break }
            used += size
            end = stem.index(after: index)
        }
        var cut = String(stem[..<end])
        while let last = cut.last, last.isWhitespace { cut.removeLast() }
        return cut
    }
}

// MARK: - CollectionWordCloud

/// A collection's word-cloud overview as an export embeds it: a PNG and its size in pixels (#960, #1585), and since
/// L55 the terms the image places, how they were counted and the same count's distinctive terms, which the web page and
/// Word print as tables under the image and the PDF as lines (the Collections design's A12; ``tables(locale:)``). The
/// HTML export embeds the PNG as a `data:` URL; the Word export stores it as `word/media/wordcloud.png` and sizes its
/// drawing by the pixels.
///
/// Version history:
///   1.0 — 2026-10-25 (FRUS Explorer Light, S18a): the image the HTML and Word exporters took from
///          the app's `WordCloudExporter.collectionCloudImage`, handed to them as data now that they
///          are FRUSCoreKit's
///   1.1 — L55: ``terms``, ``counting`` and ``distinctive``, which a host fills from the count it drew the image from,
///          each none by default; a cloud with no terms prints the image alone, with 1.0's description
///   1.2 — 2026-12-19 (#2197): ``place``, where the export is made: on a server, as the web edition's exports are, the
///          lines under the tables speak of the server that made the export, where the device's speak of the device
public struct CollectionWordCloud: Sendable {
    /// The image, as PNG.
    public let png: Data
    /// Its width in pixels.
    public let pixelWidth: Int
    /// Its height in pixels.
    public let pixelHeight: Int
    /// The terms the image places, in its order: the most frequent first, ties alphabetical (L55). They are the cloud's
    /// own list, the words a reader can find on it: at most the layout's 140, fewer where a term did not fit, and not
    /// every term the count kept (``Counting/termCount``). None, the default, prints no table.
    public let terms: [Term]
    /// How the terms were counted, which the lines under their table say (the third review's J22); `nil` says nothing.
    public let counting: Counting?
    /// The same count's distinctive terms, by the measure the Word Cloud calls *Distinctive*, or why there are none
    /// (L55); `nil`, the default, prints no second table.
    public let distinctive: Distinctive?
    /// Where the export is made (#2197), which the lines under the tables name: on the reader's device, whose lines
    /// speak of "the device that made the export", or on a server, as the web edition's exports are, whose lines speak
    /// of "the server that made the export". The device's by default. A count as printed
    /// (``Counting/dictionaryForms`` `false`) keeps the device's line wherever it is made, and so does the distinctive
    /// table's note on terms compared as printed.
    public let place: LibraryPlace

    /// Creates a word-cloud image, with the terms it places, how they were counted and the same count's distinctive
    /// terms, where a host has them.
    public init(png: Data, pixelWidth: Int, pixelHeight: Int, terms: [Term] = [], counting: Counting? = nil,
                distinctive: Distinctive? = nil) {
        self.init(png: png, pixelWidth: pixelWidth, pixelHeight: pixelHeight, terms: terms, counting: counting,
                  distinctive: distinctive, place: .device)
    }

    /// Creates a word-cloud image as the form without a place does, made where `place` says (#2197).
    public init(png: Data, pixelWidth: Int, pixelHeight: Int, terms: [Term] = [], counting: Counting? = nil,
                distinctive: Distinctive? = nil, place: LibraryPlace) {
        self.png = png
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.terms = terms
        self.counting = counting
        self.distinctive = distinctive
        self.place = place
    }
}

/// Draws the word cloud of a collection's documents — their body texts, in order — titled with
/// the collection's name, or returns `nil` when there is nothing to count. The app draws it with its
/// own tokenizer and SwiftUI renderer (`CollectionWordCloud.drawnByTheApp`, in the app).
public typealias CollectionWordCloudDrawing = @MainActor (_ texts: [String], _ title: String) async -> CollectionWordCloud?

// MARK: - ExportError

/// Why a collection export failed: it could not be rendered, or its file could not be written.
/// FRUSCoreKit's since FRUS Explorer Light's S18a, with the exporters that throw it.
///
/// Until row L198 (issue 2403) `writeFailure` gave the system's sentence after "Could not write export file:". It says what
/// to do now, one thing on a full device and another for anything else (the owner's answer 977).
public enum ExportError: Error, ReadableError {
    case renderingFailed
    /// The file couldn't be written: what stopped it, for its cause and a log's code.
    case writeFailure(underlying: Error)

    public var errorDescription: String? {
        switch self {
        case .renderingFailed:
            return String(localized: "export.error.rendering",
                          defaultValue: "The export could not be rendered.")
        case .writeFailure(let error):
            return Self.fileNotMade(FailureCause(error))
        }
    }

    public var errorBeneath: (any Error)? {
        if case .writeFailure(let underlying) = self { return underlying }
        return nil
    }

    /// Why a file the app makes to share, a chart's or a word cloud's on an iPhone or an iPad among them, couldn't be made.
    public static func fileNotMade(_ cause: FailureCause) -> String {
        cause == .noSpace
            ? String(localized: "export.error.write.noSpace",
                     defaultValue: "The app couldn’t make the file, because there isn’t enough space on this device. Free up some space, then export again.")
            : String(localized: "export.error.write.other",
                     defaultValue: "The app couldn’t make the file. Try exporting it again.")
    }
}

// MARK: - CollectionWordCloud: its terms, and the tables they print as (L55)

/// The terms a collection's word cloud places, how they were counted and the same count's distinctive terms, and the
/// tables an export prints them as (the Collections design's A12, the plan of record's L55).
///
/// The tables are worded here, once, and the three formats draw them: the web page and Word as tables whose first row
/// is a header for each column, under the image; the PDF as lines, a row's cells between bars, as it draws a volume's
/// tables (`PDFCollectionExporter`, in the app). So the three print the same rows in the same order, with the same
/// sentences under them.
///
/// **Which terms** (the third review's J22): the ones the image places, the cloud's own list, at most 140. Every term
/// the count kept would be thousands of rows for a few documents. **What was counted** (J22): every document's whole
/// text with its notes, whatever the export prints of it, in the word forms and without the words the device that drew
/// the cloud leaves out; the first table's lines say so. **Distinctive** is the Word Cloud's keyness against the
/// corpus reference, with the caveats it carries on screen (`WordCloudView.keynessCaveat`, in the app): what was
/// ranked, that a word rarer across the corpus than the reference's cutoff is unpriced, and that printed forms were
/// compared, where they were.
///
/// Version history:
///   1.0 — L55: initial implementation
extension CollectionWordCloud {

    /// A term the image places, and how many times the count found it (L55).
    public struct Term: Sendable, Equatable {
        /// The term, in the form the count kept it in.
        public let term: String
        /// How many times the count found it.
        public let count: Int

        /// Creates a term and its count.
        public init(term: String, count: Int) {
            self.term = term
            self.count = count
        }
    }

    /// What the count read, and how (the third review's J22): every document's whole text with its notes, whatever the
    /// export prints of it, in the word forms and without the words the device that drew the cloud leaves out.
    public struct Counting: Sendable, Equatable {
        /// How many documents' text was counted: every document of the collection, at whatever depth it prints.
        public let documentCount: Int
        /// How many distinct terms the count kept, of which the image places the most frequent.
        public let termCount: Int
        /// Whether each word was counted in its dictionary form. `false` counts it as printed, as a launch with no
        /// lemmatiser does (#1608).
        public let dictionaryForms: Bool

        /// Creates what a count read.
        public init(documentCount: Int, termCount: Int, dictionaryForms: Bool) {
            self.documentCount = documentCount
            self.termCount = termCount
            self.dictionaryForms = dictionaryForms
        }
    }

    /// The same count's distinctive terms as the export prints them (L55): a keyness reading's first rows with the
    /// facts its caveats say, or why there is no reading. A host builds it from its own reading with
    /// `init(_:limit:)` (`KeynessCloud.swift`), so it prints what the Word Cloud's *Distinctive* would rank.
    public enum Distinctive: Sendable, Equatable {
        /// The reading's first rows, and the facts its caveats say.
        case ranked(Ranking)
        /// Why there is no reading.
        case unavailable(Unavailable)

        /// A keyness reading, as the export prints it.
        public struct Ranking: Sendable, Equatable {
            /// The most distinctive terms first: at most the export's limit (``CollectionWordCloud/maximumDistinctiveRows``).
            public let rows: [Row]
            /// How many terms the collection uses more often than the corpus does, of which `rows` are the first.
            public let overRepresentedCount: Int
            /// The fewest times a word had to occur in the collection to be ranked.
            public let minimumCount: Int
            /// Whether only the collection's most frequent words were ranked, its first `candidateCount`, so that a word
            /// rare here but unique to it could not be reached.
            public let rankedAmongTopFrequent: Bool
            /// How many words were ranked.
            public let candidateCount: Int
            /// The fewest times a word occurs across the corpus for the reference to price it: one rarer is unpriced,
            /// and scores as if it were new.
            public let referenceCutoffCount: Int
            /// Whether the count and the reference were both counted as printed (#1608).
            public let comparedAsPrinted: Bool
            /// The day the series was counted for the reference, `yyyy-MM-dd`, or `nil` where it doesn't say (row L198).
            public let countedOn: String?

            /// Creates a reading as the export prints it.
            public init(rows: [Row], overRepresentedCount: Int, minimumCount: Int, rankedAmongTopFrequent: Bool,
                        candidateCount: Int, referenceCutoffCount: Int, comparedAsPrinted: Bool,
                        countedOn: String? = nil) {
                self.rows = rows
                self.overRepresentedCount = overRepresentedCount
                self.minimumCount = minimumCount
                self.rankedAmongTopFrequent = rankedAmongTopFrequent
                self.candidateCount = candidateCount
                self.referenceCutoffCount = referenceCutoffCount
                self.comparedAsPrinted = comparedAsPrinted
                self.countedOn = countedOn
            }
        }

        /// One distinctive term and its measures.
        public struct Row: Sendable, Equatable {
            /// The term.
            public let term: String
            /// Its keyness: the log-likelihood G², by which the rows are ranked.
            public let keyness: Double
            /// How many times as often, word for word, the collection uses it as the corpus does.
            public let fold: Double
            /// How many times the collection uses it.
            public let count: Int
            /// How many times the corpus uses it, or `nil` where the reference does not price it.
            public let corpusCount: Int?

            /// Creates a row.
            public init(term: String, keyness: Double, fold: Double, count: Int, corpusCount: Int?) {
                self.term = term
                self.keyness = keyness
                self.fold = fold
                self.count = count
                self.corpusCount = corpusCount
            }
        }

        /// Why there is no reading.
        public enum Unavailable: Sendable, Equatable {
            /// No word occurs `minimum` times or more in the collection, the fewest a word needs to be ranked.
            case noTermsAboveFloor(minimum: Int)
            /// No word is used more often in the collection than across the corpus.
            case nothingOverRepresented
            /// The Word Cloud's settings on the device that drew the cloud count words differently from the reference.
            case settingsDiffer
            /// The corpus reference could not be read, or does not count these words.
            case noReference
        }
    }

    /// A table the export prints under the image (L55): its caption, a header for each column, its rows and the
    /// sentences under it. One with no columns is its caption and its sentences alone, which say why it has no rows.
    public struct Table: Sendable, Equatable {
        /// What the table lists, printed above it.
        public let caption: String
        /// Each column's header, in order. None for a table that says why it has no rows.
        public let columns: [String]
        /// The columns that hold numbers, which the web page and Word align to the right.
        public let numericColumns: Set<Int>
        /// The rows, a cell for each column.
        public let rows: [[String]]
        /// The sentences printed under the table.
        public let notes: [String]

        /// Creates a table.
        public init(caption: String, columns: [String], numericColumns: Set<Int>, rows: [[String]], notes: [String]) {
            self.caption = caption
            self.columns = columns
            self.numericColumns = numericColumns
            self.rows = rows
            self.notes = notes
        }
    }

    /// The most rows the distinctive table prints: as many as the image places at most (L55).
    public static let maximumDistinctiveRows = 140

    /// What every collection's image was described as before L55, which a cloud with no terms keeps.
    public static let descriptionWithoutTerms = "Word cloud of the most frequent terms in this collection"

    /// The image's description, its alternative text in the web page and in Word (L55): the terms it is led by, and
    /// that the table after it lists every term it shows; for a cloud with no terms, the sentence every collection had.
    ///
    /// - Parameter locale: The locale the terms are listed in: the export's (`CollectionExportDate.locale`).
    /// - Returns: The description.
    public func imageDescription(locale: Locale = .autoupdatingCurrent) -> String {
        let leading = terms.prefix(3).map(\.term)
        guard !leading.isEmpty else { return Self.descriptionWithoutTerms }
        return String(format: String(
            localized: "collection.wordCloud.image.description %@",
            defaultValue: "Word cloud of this collection’s most frequent terms, led by %@. The table after it lists every term it shows, with its count."),
            leading.formatted(.list(type: .and).locale(locale)))
    }

    /// The tables the export prints under the image, in order (L55): the terms the image places with their counts, and
    /// what was counted; then, where the host ranked the count, its distinctive terms with the caveats the Word Cloud's
    /// *Distinctive* carries on screen, or a caption and the sentence that says why there are none. None for a cloud
    /// with no terms, which prints the image alone, as every export did before L55.
    ///
    /// - Parameter locale: The locale the numbers are written in: the export's (`CollectionExportDate.locale`).
    /// - Returns: The tables, in the order they print.
    public func tables(locale: Locale = .autoupdatingCurrent) -> [Table] {
        guard !terms.isEmpty else { return [] }
        var tables = [termsTable(locale: locale)]
        if let distinctive { tables.append(Self.distinctiveTable(distinctive, place: place, locale: locale)) }
        return tables
    }

    // MARK: The terms the image places

    /// The terms the image places, with their counts and the lines that say what was counted.
    private func termsTable(locale: Locale) -> Table {
        var notes: [String] = []
        if let counting {
            let documents = CountCopy.phrase(
                counting.documentCount,
                one: String(localized: "collection.wordCloud.table.documents.one",
                            defaultValue: "this collection’s one document"),
                many: String(localized: "collection.wordCloud.table.documents.many %@",
                             defaultValue: "this collection’s %@ documents"),
                locale: locale)
            let counted = switch (counting.dictionaryForms, place) {
            case (true, .device):
                String(localized: "collection.wordCloud.table.counted %@",
                       defaultValue: "Counted in the full text of %@, notes included, whatever this export prints: each word in its dictionary form, leaving out common words and those hidden by the user on the device that made the export.")
            case (true, .server):
                String(localized: "collection.wordCloud.table.counted.server %@",
                       defaultValue: "Counted in the full text of %@, notes included, whatever this export prints: each word in its dictionary form, leaving out common words and those hidden by the user on the server that made the export.")
            case (false, _):
                String(localized: "collection.wordCloud.table.countedAsPrinted %@",
                       defaultValue: "Counted in the full text of %@, notes included, whatever this export prints: each word as printed, which another device may count differently, leaving out common words and those hidden by the user on the device that made the export.")
            }
            notes.append(String(format: counted, documents))
            notes.append(terms.count >= counting.termCount
                ? String(localized: "collection.wordCloud.table.shownAll",
                         defaultValue: "The cloud shows every term counted.")
                : String(format: String(localized: "collection.wordCloud.table.shown %@ %@",
                                        defaultValue: "The cloud shows %1$@ of the %2$@ terms counted, the most frequent that fit it."),
                         Self.number(terms.count, locale), Self.number(counting.termCount, locale)))
        }
        return Table(
            caption: String(localized: "collection.wordCloud.table.caption", defaultValue: "Terms in the word cloud"),
            columns: [Self.termColumn,
                      String(localized: "collection.wordCloud.table.occurrences", defaultValue: "Occurrences")],
            numericColumns: [1],
            rows: terms.map { [$0.term, Self.number($0.count, locale)] },
            notes: notes)
    }

    /// The header of a table's first column, the term.
    private static var termColumn: String {
        String(localized: "collection.wordCloud.table.term", defaultValue: "Term")
    }

    // MARK: The distinctive terms

    /// The distinctive terms, with the caveats the measure carries on screen, or why there are none, in the words of the
    /// place the export is made (#2197); a ranking compared as printed keeps the device's note on it (``place``).
    private static func distinctiveTable(_ distinctive: Distinctive, place: LibraryPlace, locale: Locale) -> Table {
        let caption = String(localized: "collection.wordCloud.distinctive.caption", defaultValue: "Distinctive terms")
        let ranking: Distinctive.Ranking
        switch distinctive {
        case .unavailable(let reason):
            return Table(caption: caption, columns: [], numericColumns: [], rows: [],
                         notes: [unavailableSentence(reason, place: place, locale: locale)])
        case .ranked(let reading):
            ranking = reading
        }
        let rows = ranking.rows.map { row -> [String] in
            [row.term,
             row.keyness.formatted(.number.precision(.fractionLength(1)).locale(locale)),
             fold(row.fold, locale: locale),
             number(row.count, locale),
             row.corpusCount.map { number($0, locale) }
                ?? String(format: String(localized: "collection.wordCloud.distinctive.unpriced %@",
                                         defaultValue: "fewer than %@ (unpriced)"),
                          number(ranking.referenceCutoffCount, locale))]
        }
        return Table(
            caption: caption,
            columns: [termColumn,
                      String(localized: "collection.wordCloud.distinctive.keyness", defaultValue: "Keyness (G²)"),
                      String(localized: "collection.wordCloud.distinctive.moreOften", defaultValue: "More often here"),
                      String(localized: "collection.wordCloud.distinctive.here", defaultValue: "In this collection"),
                      String(localized: "collection.wordCloud.distinctive.series", defaultValue: "In the series")],
            numericColumns: [1, 2, 3, 4],
            rows: rows,
            notes: caveats(ranking, locale: locale))
    }

    /// What the reading can and cannot see, as the Word Cloud's *Distinctive* says it on screen
    /// (`WordCloudView.keynessCaveat`, in the app), for a reader of the export: what was ranked, which words are
    /// unpriced, that printed forms were compared where they were, and how many rows the table leaves out.
    private static func caveats(_ ranking: Distinctive.Ranking, locale: Locale) -> [String] {
        // Which words, in the sentence below: every one that's frequent enough, or the most frequent alone.
        let words = ranking.rankedAmongTopFrequent
            ? CountCopy.phrase(
                ranking.candidateCount,
                one: String(localized: "collection.wordCloud.distinctive.frequentWords.one.v2",
                            defaultValue: "this collection’s most frequent word"),
                many: String(localized: "collection.wordCloud.distinctive.frequentWords.many.v2 %@",
                             defaultValue: "each of this collection’s %@ most frequent words"),
                locale: locale)
            : String(format: String(
                localized: "collection.wordCloud.distinctive.everyWord %@",
                defaultValue: "each word that occurs at least %@ in this collection"),
                times(ranking.minimumCount, locale: locale))
        // It names the series and the day it was counted since row L198 (issue 2404; the owner's answer 978), and not
        // "corpus reference data".
        var notes: [String]
        if let countedOn = ranking.countedOn {
            notes = [String(format: String(
                localized: "collection.wordCloud.distinctive.ranked.v2 %@ %@",
                defaultValue: "Ranked by keyness (log-likelihood): how clearly %1$@ stands out against the whole FRUS series, as FRUS Explorer counted it on %2$@. A word is listed only where this collection uses it more often than the series does."),
                words, AnalyticsProvenance.dayText(ofStamp: countedOn, locale: locale) ?? countedOn)]
        } else {
            notes = [String(format: String(
                localized: "collection.wordCloud.distinctive.ranked.undated %@",
                defaultValue: "Ranked by keyness (log-likelihood): how clearly %@ stands out against the whole FRUS series. A word is listed only where this collection uses it more often than the series does."),
                words)]
        }
        if ranking.referenceCutoffCount > 1 {
            notes.append(String(format: String(
                localized: "collection.wordCloud.distinctive.unpricedNote.v2 %@",
                defaultValue: "A word that occurs fewer than %@ times in the whole series is unpriced: it has no series-wide count, so it scores as if the series never used it."),
                number(ranking.referenceCutoffCount, locale)))
        }
        if ranking.comparedAsPrinted {
            notes.append(String(localized: "collection.wordCloud.distinctive.comparedAsPrinted",
                                defaultValue: "Counted and compared as printed on this device; another device may count and compare differently."))
        }
        if ranking.overRepresentedCount > ranking.rows.count {
            notes.append(String(format: String(
                localized: "collection.wordCloud.distinctive.listed.v2 %@ %@",
                defaultValue: "The table lists the %1$@ most distinctive of the %2$@ words this collection uses more often than the series does."),
                number(ranking.rows.count, locale), number(ranking.overRepresentedCount, locale)))
        }
        return notes
    }

    /// Why there are no distinctive terms, in a sentence printed under the table's caption. Two of the reasons name the
    /// place the export is made, the device or the server (#2197).
    private static func unavailableSentence(_ reason: Distinctive.Unavailable, place: LibraryPlace,
                                            locale: Locale) -> String {
        switch reason {
        case .noTermsAboveFloor(let minimum):
            return String(format: String(
                localized: "collection.wordCloud.distinctive.unavailable.floor %@",
                defaultValue: "None is listed: no word occurs at least %@ in this collection, too few to rank."),
                times(minimum, locale: locale))
        case .nothingOverRepresented:
            return String(localized: "collection.wordCloud.distinctive.unavailable.nothing.v2",
                          defaultValue: "None is listed: this collection uses no word more often than the FRUS series does.")
        case .settingsDiffer where place == .server:
            return String(localized: "collection.wordCloud.distinctive.unavailable.settings.server.v2",
                          defaultValue: "None is listed: the Word Cloud’s settings on the server that made this export count words differently from FRUS Explorer’s count of the whole FRUS series, so the two cannot be compared.")
        case .settingsDiffer:
            return String(localized: "collection.wordCloud.distinctive.unavailable.settings.v2",
                          defaultValue: "None is listed: the Word Cloud’s settings on the device that made this export count words differently from FRUS Explorer’s count of the whole FRUS series, so the two cannot be compared.")
        case .noReference where place == .server:
            return String(localized: "collection.wordCloud.distinctive.unavailable.reference.server.v2",
                          defaultValue: "None is listed: the server that made this export could not compare its count with the whole FRUS series.")
        case .noReference:
            return String(localized: "collection.wordCloud.distinctive.unavailable.reference.v2",
                          defaultValue: "None is listed: the device that made this export could not compare its count with the whole FRUS series.")
        }
    }

    // MARK: Numbers

    /// A count, grouped for `locale`.
    private static func number(_ value: Int, _ locale: Locale) -> String {
        value.formatted(.number.locale(locale))
    }

    /// "once" or "3 times", for a floor of occurrences.
    private static func times(_ count: Int, locale: Locale) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "collection.wordCloud.distinctive.times.one", defaultValue: "once"),
                         many: String(localized: "collection.wordCloud.distinctive.times.many %@", defaultValue: "%@ times"),
                         locale: locale)
    }

    /// A fold difference as the Word Cloud writes it, "38×" from 10 up and "6.4×" below; empty where it is not a
    /// number a reader can use.
    private static func fold(_ value: Double, locale: Locale) -> String {
        guard value.isFinite, value > 0 else { return "" }
        let digits = value >= 10
            ? value.formatted(.number.precision(.fractionLength(0)).locale(locale))
            : value.formatted(.number.precision(.fractionLength(1)).locale(locale))
        return String(format: String(localized: "collection.wordCloud.distinctive.fold %@", defaultValue: "%@×"), digits)
    }
}
