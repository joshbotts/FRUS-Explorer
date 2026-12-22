// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation

// MARK: - CollectionExportSentence (L35)

/// The export sheet's sentence: what an export will print, written from what the export counts
/// (`CollectionContentResolver.exportTally`; L35, the third review's J9, decision 192).
///
/// It took the place of `Collection.compositionSummarySentence` in the sheet, which reads the collection's defaults:
/// it said "with headnotes" over documents with none to print, and said what the collection's default prints of a
/// document set to print otherwise. The sentence follows the format chosen, since BibTeX and RIS print citations and the
/// collection file the collection itself.
///
/// Version history:
///   1.0 — L35 (J9, decision 192): initial implementation
///   1.1 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit word for word, over ``Prints``, what the format chosen
///         prints, and a locale; the list is joined by `formatted(.list(type: .and))`, which the kit builds on Linux,
///         where it was `ListFormatter`. The app keeps the overload over its `ExportFormat` and `deviceLacks`
public enum CollectionExportSentence {

    /// What an export prints of the collection's documents, which decides how the sentence reads.
    public enum Prints: Equatable, Sendable {
        /// An editable copy of the collection itself: the collection file.
        case collectionFile
        /// A citation for each document: BibTeX and RIS.
        case citations
        /// The documents' text, as the collection composes it: PDF, HTML and Word.
        case renderedText
    }

    /// What an export that prints `prints` prints of a collection that counts `tally`.
    ///
    /// - Parameters:
    ///   - tally: What the export resolves the collection's documents to.
    ///   - prints: What the format chosen prints.
    ///   - drawsWordCloud: Whether the export draws the collection's word-cloud overview: asked for, in a format that
    ///     draws one.
    ///   - locale: The locale that groups the counts and joins the list; the user's own unless a test passes one.
    /// - Returns: One sentence: the documents and how each prints, then what prints with them.
    public static func text(for tally: CollectionExportTally, prints: Prints, drawsWordCloud: Bool,
                            locale: Locale = .autoupdatingCurrent) -> String {
        let count = tally.documents
        guard count > 0 else {
            return String(localized: "export.sentence.noDocuments", defaultValue: "This collection has no documents.")
        }
        switch prints {
        case .collectionFile:
            return CountCopy.phrase(
                count,
                one: String(localized: "export.sentence.native.one %@",
                            defaultValue: "An editable copy of this collection and its %@ document."),
                many: String(localized: "export.sentence.native.many %@",
                             defaultValue: "An editable copy of this collection and its %@ documents."),
                locale: locale)
        case .citations:
            return sentence(lead: citationsLead(count, locale: locale), with: tally.printsNotes ? [yourNotes] : [],
                            locale: locale)
        case .renderedText:
            var parts: [String] = []
            if tally.headnotesAsked > 0 {
                parts.append(headnotes(printed: tally.headnotesPrinted, of: count, locale: locale))
            }
            if tally.printsNotes { parts.append(yourNotes) }
            if tally.printsHighlights {
                parts.append(String(localized: "export.sentence.highlights", defaultValue: "your highlights"))
            }
            if drawsWordCloud {
                parts.append(String(localized: "collection.export.summary.wordCloud",
                                    defaultValue: "a word-cloud overview"))
            }
            return sentence(lead: renderedLead(tally, locale: locale), with: parts, locale: locale)
        }
    }


    // MARK: The sentence's parts

    /// "your notes": a document's research notes print with it.
    private static var yourNotes: String {
        String(localized: "export.sentence.notes", defaultValue: "your notes")
    }

    /// `lead`, then ", with" and `parts` as a list, and a full stop.
    private static func sentence(lead: String, with parts: [String], locale: Locale) -> String {
        guard !parts.isEmpty else { return lead + "." }
        return String(format: String(localized: "export.sentence.with %1$@ %2$@", defaultValue: "%1$@, with %2$@."),
                      lead, parts.formatted(.list(type: .and).locale(locale)))
    }

    /// The documents of a citations-only export: "A citation for each of 6 documents".
    private static func citationsLead(_ count: Int, locale: Locale) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "export.sentence.citations.one %@",
                                     defaultValue: "A citation for %@ document"),
                         many: String(localized: "export.sentence.citations.many %@",
                                      defaultValue: "A citation for each of %@ documents"),
                         locale: locale)
    }

    /// The documents of a rendered export and how each prints: "The full text of 6 documents", or, where they print
    /// differently, "6 documents: 2 in full, 2 as summaries and 2 as citations"; since L46, "Passages chosen from each of
    /// 6 documents", and "2 in selected passages" among the ways.
    private static func renderedLead(_ tally: CollectionExportTally, locale: Locale) -> String {
        let count = tally.documents
        if tally.inPassages == count {
            return CountCopy.phrase(count,
                                    one: String(localized: "export.sentence.passages.one %@",
                                                defaultValue: "Passages chosen from %@ document"),
                                    many: String(localized: "export.sentence.passages.many %@",
                                                 defaultValue: "Passages chosen from each of %@ documents"),
                                    locale: locale)
        }
        if tally.inFull == count {
            return CountCopy.phrase(count,
                                    one: String(localized: "export.sentence.full.one %@",
                                                defaultValue: "The full text of %@ document"),
                                    many: String(localized: "export.sentence.full.many %@",
                                                 defaultValue: "The full text of %@ documents"),
                                    locale: locale)
        }
        if tally.asSummaries == count {
            return CountCopy.phrase(count,
                                    one: String(localized: "export.sentence.summaries.one %@",
                                                defaultValue: "A summary of %@ document"),
                                    many: String(localized: "export.sentence.summaries.many %@",
                                                 defaultValue: "A summary of each of %@ documents"),
                                    locale: locale)
        }
        if tally.asCitations == count { return citationsLead(count, locale: locale) }
        var ways: [String] = []
        if tally.inFull > 0 {
            ways.append(String(format: String(localized: "export.sentence.mixed.full %@", defaultValue: "%@ in full"),
                               tally.inFull.formatted(.number.locale(locale))))
        }
        if tally.inPassages > 0 {
            ways.append(String(format: String(localized: "export.sentence.mixed.passages %@",
                                              defaultValue: "%@ in selected passages"),
                               tally.inPassages.formatted(.number.locale(locale))))
        }
        if tally.asSummaries > 0 {
            ways.append(CountCopy.phrase(tally.asSummaries,
                                         one: String(localized: "export.sentence.mixed.summaries.one %@",
                                                     defaultValue: "%@ as a summary"),
                                         many: String(localized: "export.sentence.mixed.summaries.many %@",
                                                      defaultValue: "%@ as summaries"),
                                         locale: locale))
        }
        if tally.asCitations > 0 {
            ways.append(CountCopy.phrase(tally.asCitations,
                                         one: String(localized: "export.sentence.mixed.citations.one %@",
                                                     defaultValue: "%@ as a citation"),
                                         many: String(localized: "export.sentence.mixed.citations.many %@",
                                                      defaultValue: "%@ as citations"),
                                         locale: locale))
        }
        return String(format: String(localized: "export.sentence.mixed %1$@ %2$@", defaultValue: "%1$@ documents: %2$@"),
                      count.formatted(.number.locale(locale)), ways.formatted(.list(type: .and).locale(locale)))
    }

    /// How many of the documents print a headnote (decision 192): "headnotes for 4 of 6", or of a collection of one,
    /// "its headnote" or "no stored headnote". A headnote prints where one is asked for and a summary is stored for it.
    private static func headnotes(printed: Int, of count: Int, locale: Locale) -> String {
        if count == 1 {
            return printed == 1
                ? String(localized: "export.sentence.headnote.one", defaultValue: "its headnote")
                : String(localized: "export.sentence.headnote.none", defaultValue: "no stored headnote")
        }
        return String(format: String(localized: "export.sentence.headnotes %1$@ %2$@",
                                     defaultValue: "headnotes for %1$@ of %2$@"),
                      printed.formatted(.number.locale(locale)), count.formatted(.number.locale(locale)))
    }
}

// MARK: - CollectionExportTally

/// What an export prints, counted from its resolved documents (`CollectionContentResolver.exportTally`): what the
/// export sheet's sentence is written from (L35, decision 192).
///
/// Version history:
///   1.0 — L35 (J9, decision 192): initial implementation
///   1.1 — L46: `inPassages`, the documents printed in selected passages; one at that depth with no passage to print is
///          counted with the citations, which it prints as
///   1.2 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged, with the sentence written from it
///   1.3 — 2026-12-19 (#2273): `init(documents:options:)` public, for a host outside the app, the web edition, whose
///          export sheet says the sentence written from it
///   1.4 — L174 (the owner's answer 789): `missingPrompts`, the prompts it can't find for the summaries to write
public struct CollectionExportTally: Equatable, Sendable {
    /// The documents the export prints.
    public var documents = 0
    /// Of those, the ones printed in full.
    public var inFull = 0
    /// The ones printed in the passages chosen from them (L46).
    public var inPassages = 0
    /// The ones printed as a summary.
    public var asSummaries = 0
    /// The ones printed as a citation alone: at Index depth, and at the selected passages depth with no passage to print
    /// (the owner's answer 3 for L46).
    public var asCitations = 0
    /// The documents that ask for a headnote, by their own setting or the collection's.
    public var headnotesAsked = 0
    /// Of those, the documents with a stored summary for the headnote to print.
    public var headnotesPrinted = 0
    /// The documents printed as a summary with none stored, which the export has Apple Intelligence write: each
    /// document once, however often the collection holds it, as the export writes and counts them (#2018).
    public var summariesToWrite = 0
    /// The prompts the export would write those summaries under and can't find, by where each was chosen (L174). The host
    /// fills it in, since only its store knows which prompts there are.
    public var missingPrompts = CollectionMissingPrompts()
    /// Whether any document prints the researcher's notes.
    public var printsNotes = false
    /// Whether any document prints the researcher's highlights.
    public var printsHighlights = false

    /// Counts nothing: a collection with no documents.
    init() {}

    /// Counts `documents`, resolved for an export of a collection composed as `options` says: each document's body
    /// depth, its headnote where it asks for one, its summary where one is stored, and its notes and highlights where
    /// they print (`CollectionExportDocument.includesNotes(options:)`, the renderers' rule).
    public init(documents resolved: [CollectionExportDocument], options: CollectionExportOptions) {
        documents = resolved.count
        var toWrite = Set<String>()
        for document in resolved {
            switch document.bodyDepth {
            case .full:
                inFull += 1
            case .summaryOnly:
                asSummaries += 1
                if document.summaryText == nil { toWrite.insert("\(document.volumeId)/\(document.documentId)") }
            case .index:
                asCitations += 1
            case .selectedPassages:
                if document.passages?.printsHeadingOnly == true { asCitations += 1 } else { inPassages += 1 }
            }
            if document.includeHeadnote {
                headnotesAsked += 1
                if let headnote = document.headnoteText, !headnote.isEmpty { headnotesPrinted += 1 }
            }
            if document.includesNotes(options: options), document.noteTexts.contains(where: { !$0.isEmpty }) {
                printsNotes = true
            }
            if !document.highlights.isEmpty { printsHighlights = true }
        }
        summariesToWrite = toWrite.count
    }
}
