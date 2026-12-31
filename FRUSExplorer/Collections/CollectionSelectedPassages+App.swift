// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - CollectionSelectedPassages over the app's store (L46)

/// The selected passages depth read over the app's store (L46): a document entry's depth through the cascade, and what it
/// prints, by the kit's rule (`CollectionSelectedPassages.resolve`), for the editor's row and the document's settings,
/// which say what an export of it prints and leaves out (the owner's answers 3 and 4).
///
/// Version history:
///   1.0 — L46: initial implementation
///   1.1 — L113 (#2090): ``leftOutMark``, which the document's settings put on each passage the export leaves out
extension CollectionSelectedPassages {

    /// The depth `entry` prints at: its own, else what it follows (its section's, else the collection's), else the full
    /// text, as the export's cascade resolves it (`CollectionOwnSettings.followed`). Each document row asks, so the
    /// common case, where no section sets a depth, costs no sort.
    @MainActor
    static func depth(of entry: CollectionEntry) -> CollectionBodyDepth {
        if let own = entry.bodyDepthOverride { return CollectionBodyDepth(rawValue: own) ?? .full }
        guard let collection = entry.collection else { return .full }
        guard (collection.documentEntries ?? []).contains(where: {
            $0.entryKind == .heading && $0.bodyDepthOverride != nil
        }) else {
            return CollectionBodyDepth(rawValue: collection.defaultBodyDepth) ?? .full
        }
        let raw = CollectionOwnSettings.followed(.bodyDepth, by: entry).value as? String
        return raw.flatMap(CollectionBodyDepth.init(rawValue:)) ?? .full
    }

    /// The passages `entry` offers before any is placed: its chosen highlights, else the file's, else all of its
    /// document's highlights (`candidates(highlights:selectedHighlightIds:imported:)`), from its store.
    @MainActor
    static func offered(by entry: CollectionEntry, in context: ModelContext) -> (passages: [Passage], origin: Origin) {
        candidates(highlights: highlightValues(of: entry, in: context), selectedHighlightIds: entry.selectedHighlightIds,
                   imported: importedPassages(inEntryText: entry.text))
    }

    /// What `entry` prints at the selected passages depth, as its export resolves it; `nil` at another depth.
    ///
    /// A document whose passages were all made against the text its volume holds now (its revision row's `bodyHash`,
    /// which is its `renderingVersion`) prints each where it was, so nothing is parsed to say so. One with a passage made
    /// against another text, or brought by a collection file, is read through the document's parse, as its export reads
    /// it: the reader's cache, else one parse of its volume.
    ///
    /// - Parameters:
    ///   - entry: A document entry.
    ///   - appState: The app's services: the index, the parse cache and the downloads.
    ///   - context: The collection's store.
    /// - Returns: The resolution, or `nil`.
    @MainActor
    static func resolution(of entry: CollectionEntry, appState: AppState,
                           in context: ModelContext) async -> Resolution? {
        guard entry.entryKind == .document, depth(of: entry) == .selectedPassages else { return nil }
        let (vid, did) = (entry.volumeId, entry.documentId)
        let highlights = highlightValues(of: entry, in: context)
        let imported = importedPassages(inEntryText: entry.text)
        let (passages, origin) = candidates(highlights: highlights, selectedHighlightIds: entry.selectedHighlightIds,
                                            imported: imported)
        guard !passages.isEmpty else {
            return Resolution(origin: origin, offered: 0, printed: 0, notFound: 0, placed: true)
        }
        if origin != .collectionFile, let pipeline = appState.indexingPipeline,
           let revision = await FailureWords.passingOver("Reading which text a passage is of", { try await pipeline.documentRevision(volumeId: vid, documentId: did) }),
           !revision.bodyHash.isEmpty, passages.allSatisfy({ $0.renderingVersion == revision.bodyHash }) {
            return Resolution(origin: origin, offered: passages.count, printed: passages.count, notFound: 0, placed: true)
        }
        var model: FRUSDocumentRenderModel?
        if let ast = await CollectionContentResolver.cachedAST(volumeId: vid, documentId: did, appState: appState) {
            var converter = ASTToRenderNodeConverter(volumeId: vid)
            model = converter.convert(ast)
        }
        var body: String?
        if origin == .collectionFile, let pipeline = appState.indexingPipeline {
            body = await FailureWords.passingOver("Reading a document to place its passages") { try await pipeline.fetchDocumentBodyText(volumeId: vid, documentId: did) }
        }
        return resolve(highlights: highlights, selectedHighlightIds: entry.selectedHighlightIds, imported: imported,
                       model: model, bodyText: body).resolution
    }

    /// The highlights of `entry`'s document, as values.
    @MainActor
    private static func highlightValues(of entry: CollectionEntry, in context: ModelContext) -> [DocumentHighlightExport] {
        let (vid, did) = (entry.volumeId, entry.documentId)
        return ((try? context.fetch(FetchDescriptor<DocumentHighlight>(
            predicate: #Predicate { $0.volumeId == vid && $0.documentId == did }))) ?? [])
            .map(DocumentHighlightExport.init)
    }

    // MARK: What the row and the settings say

    /// The mark the document's settings put under each passage the export leaves out (#2090, L113), in the list of its
    /// highlights and of a collection file's passages. ``sentence(_:)``, under the list, says how many and why.
    static var leftOutMark: String {
        String(localized: "collection.passages.mark.leftOut", defaultValue: "Left out")
    }

    /// The chip the row shows at this depth: *No passages*, *No passage found*, *1 passage left out*, or the count that
    /// prints, *3 passages*. `nil` before it is read.
    static func chipText(_ resolution: Resolution?) -> String? {
        guard let resolution else { return nil }
        if resolution.offered == 0 {
            return String(localized: "collection.entry.chip.passages.none", defaultValue: "No passages")
        }
        if resolution.placed, resolution.printed == 0 {
            return String(localized: "collection.entry.chip.passages.noneFound", defaultValue: "No passage found")
        }
        if resolution.notFound > 0 {
            return CountCopy.phrase(resolution.notFound,
                                    one: String(localized: "collection.entry.chip.passages.leftOut.one",
                                                defaultValue: "%@ passage left out"),
                                    many: String(localized: "collection.entry.chip.passages.leftOut.many",
                                                 defaultValue: "%@ passages left out"))
        }
        return CountCopy.phrase(resolution.offered,
                                one: String(localized: "collection.entry.chip.passages.one", defaultValue: "%@ passage"),
                                many: String(localized: "collection.entry.chip.passages.many", defaultValue: "%@ passages"))
    }

    /// What the row's chip says in full, which VoiceOver reads, and the document's settings print under its passages:
    /// what the export prints of the document and why. `nil` before it is read.
    static func sentence(_ resolution: Resolution?) -> String? {
        guard let resolution else { return nil }
        if resolution.offered == 0 {
            return String(localized: "collection.passages.sentence.none",
                          defaultValue: "No passage of this document is chosen, so it prints its heading only.")
        }
        if resolution.placed, resolution.printed == 0 {
            return String(localized: "collection.passages.sentence.noneFound",
                          defaultValue: "None of this document’s passages is found in its text as it now reads, so it prints its heading only.")
        }
        if resolution.notFound > 0 {
            return CountCopy.phrase(resolution.notFound,
                                    one: String(localized: "collection.passages.sentence.leftOut.one",
                                                defaultValue: "%@ passage is left out: its words are not found in the document’s text as it now reads."),
                                    many: String(localized: "collection.passages.sentence.leftOut.many",
                                                 defaultValue: "%@ passages are left out: their words are not found in the document’s text as it now reads."))
        }
        return CountCopy.phrase(resolution.offered,
                                one: String(localized: "collection.passages.sentence.one",
                                            defaultValue: "%@ passage prints, under the document’s heading and dateline."),
                                many: String(localized: "collection.passages.sentence.many",
                                             defaultValue: "%@ passages print, under the document’s heading and dateline."))
    }
}
