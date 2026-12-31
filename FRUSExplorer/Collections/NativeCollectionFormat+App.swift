// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import UniformTypeIdentifiers

// The app's half of `.fruscollection` (FRUS Explorer Light, S18b): what reads or writes SwiftData, the
// file system or the index. The file's shape, its encoder and decoder, and the writer and importer over
// values are FRUSCoreKit's (`FRUSCoreKit/Collections/NativeCollectionFormat.swift`).

// MARK: - UTType.fruscollection

extension UTType {
    /// The exported `.fruscollection` document type, matching the
    /// `UTExportedTypeDeclarations` entry in both platforms' Info.plists (Phase 4, D6/D9
    /// OS file-association work). Used by the in-app import `fileImporter`s so the open
    /// panel only offers native collection files rather than any `.data` file
    /// (Authoring Phase 1 housekeeping).
    static var fruscollection: UTType {
        UTType(exportedAs: "bottsywattsy.FRUS-Explorer.fruscollection")
    }
}

// MARK: - CollectionImportError

/// Why a `.fruscollection` file didn't become a collection here, and what to do (row L198, issue 2403; the owner's answer 977).
/// The kit's `NativeCollectionError` says the rest: a file of another kind, and one that a newer version wrote.
///
/// Until then the alert gave the system's sentence: "The data couldn’t be read because it isn’t in the correct format.", or
/// "The operation couldn’t be completed. (NSSQLiteErrorDomain error 13.)"
enum CollectionImportError: ReadableError, Equatable {
    /// The file couldn't be opened or read.
    case notOpened
    /// It isn't a collection's file, or it isn't whole.
    case notACollection
    /// The collection couldn't be saved, and nothing of it was kept.
    case notSaved

    var errorDescription: String? {
        switch self {
        case .notOpened:
            return FailureWords.fileNotOpened
        case .notACollection:
            return String(localized: "collection.import.error.damaged",
                          defaultValue: "This file isn’t a FRUS Explorer collection, or it’s damaged.")
        case .notSaved:
            return String(localized: "collection.import.error.notSaved",
                          defaultValue: "The app couldn’t save the collection, so nothing was added. Make sure this device has free space, then try again.")
        }
    }

    /// What the alert says of `error`, met while a file was opened, read or saved: one sentence for *Import Collection…* on
    /// each platform and for a file opened from Files or Finder.
    static func sentence(for error: any Error) -> String {
        switch error {
        case let failed as ModelContext.TakenBack:
            FailureWords.note(failed.underlying, "Saving an imported collection")
            return notSaved.errorDescription ?? ""
        case is DecodingError:
            FailureWords.note(error, "Reading a collection’s file")
            return notACollection.errorDescription ?? ""
        default:
            return FailureWords.sentence(for: error, "Opening a collection’s file") { _ in FailureWords.fileNotOpened }
        }
    }
}

// MARK: - NativeCollectionSerializer + the app's models

extension NativeCollectionSerializer {

    // MARK: - Write to a temporary file

    /// Encodes `file` and writes it to a temporary `.fruscollection` file named after the collection, returning its
    /// URL — the export sheet's native path.
    ///
    /// The file is named the way every rendered export is (`CollectionExportNaming`, #1463): a collection with no name
    /// writes `Untitled Collection.fruscollection`, where this path used to fall back to `collection.fruscollection`,
    /// and a name opening with a dot no longer hides the file. The file's own `name` is left as it was saved, so an
    /// import restores the collection as it was.
    static func writeTemporaryFile(_ file: FRUSCollectionFile) throws -> URL {
        let data = try encode(file)
        let url = CollectionExportNaming.temporaryFileURL(savedName: file.name, suffix: "." + fileExtension)
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: - Build the DTO from a live Collection

    /// Builds the portable file DTO from a live `Collection`: FRUSCoreKit's
    /// `makeFile(from:includeNotes:resolveNoteTexts:)` over its values, writing the minimum version
    /// the content needs.
    ///
    /// The file schema promises RTF, but a pre-RTF (Phase 3b) prose entry still holds a JSON-encoded
    /// AttributedString — so each prose entry is healed here first, in `sortOrder`, before its values
    /// are read, and shared files never propagate the legacy encoding.
    ///
    /// A document's headnote travels as its text (L58; decision 166): the one its export prints, read from the
    /// collection's own store by the rule the export reads it by (`headnoteForFile`), with its writer named as the
    /// export names them. A document at the selected passages depth carries its passages as their text (L46;
    /// `passagesForFile`), since its highlights do not travel.
    ///
    /// - Parameters:
    ///   - collection: The collection to serialize. Its entries are emitted in `sortOrder`.
    ///   - includeNotes: When `true`, each document entry whose notes print — its own setting, else its
    ///     section's, else the collection's (#2000) — carries the inline note texts from
    ///     `resolveNoteTexts`; when `false` (the D9a default), notes are omitted entirely.
    ///   - resolveNoteTexts: Supplies the research-note bodies for a document entry (the caller
    ///     resolves `selectedNoteIds`/`researchNoteId` against its store). Only invoked when
    ///     `includeNotes` is `true`, for a document entry whose notes print.
    static func makeFile(
        from collection: Collection,
        includeNotes: Bool,
        resolveNoteTexts: (CollectionEntry) -> [String]
    ) -> FRUSCollectionFile {
        let entries = (collection.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        for entry in entries where entry.entryKind == .prose {
            ProseRichText.migrateLegacyJSONIfNeeded(entry)
        }
        // Each value is answered with its own model: the writer asks for the document entries in
        // order, so the first unanswered model whose values are these is the one asked for, even where
        // sync left two copies of an entry under one id (#1791) that differ in their selection.
        let values = entries.map(CollectionEntryExport.init)
        var unanswered = Array(zip(values, entries))
        let context = collection.modelContext
        return makeFile(from: CollectionExport(collection, entries: values),
                        includeNotes: includeNotes,
                        resolveNoteTexts: { value in
                            guard let index = unanswered.firstIndex(where: { $0.0 == value }) else { return [] }
                            return resolveNoteTexts(unanswered.remove(at: index).1)
                        },
                        resolveHeadnote: { value, preferredPromptId in
                            guard let context else { return nil }
                            return headnoteForFile(volumeId: value.volumeId, documentId: value.documentId,
                                                   summaryId: value.headnoteSummaryId,
                                                   preferredPromptId: preferredPromptId,
                                                   authorLine: collection.authorLine, in: context)
                        },
                        resolvePassages: { value in
                            guard let context else {
                                return CollectionSelectedPassages.importedPassages(inEntryText: value.text) ?? []
                            }
                            return passagesForFile(of: value, in: context)
                        },
                        standardPromptName: { id in
                            context.flatMap { try? $0.fetch(FetchDescriptor<SummarizationPrompt>(predicate: #Predicate { $0.id == id && $0.isStandard })) }?
                                .first?.name
                        })
    }

    /// The passages a document entry prints from at the selected passages depth, as a collection file carries them (L46):
    /// the highlights chosen for it, else those an earlier file brought, which the entry keeps, else all of the document's
    /// highlights (`CollectionSelectedPassages.candidates`), each as its words with where they were. The recipient finds
    /// each in their own text, so a passage the sender's text no longer holds travels as it is and prints nowhere there
    /// either, unless their text holds it.
    ///
    /// - Parameters:
    ///   - entry: The document entry's values.
    ///   - context: The collection's store.
    /// - Returns: The passages, in the document's order.
    static func passagesForFile(of entry: CollectionEntryExport, in context: ModelContext)
        -> [CollectionSelectedPassages.Passage] {
        let vid = entry.volumeId
        let did = entry.documentId
        let highlights = ((try? context.fetch(FetchDescriptor<DocumentHighlight>(
            predicate: #Predicate { $0.volumeId == vid && $0.documentId == did }))) ?? [])
            .map(DocumentHighlightExport.init)
        return CollectionSelectedPassages.candidates(
            highlights: highlights, selectedHighlightIds: entry.selectedHighlightIds ?? [],
            imported: CollectionSelectedPassages.importedPassages(inEntryText: entry.text)).passages
    }

    /// The headnote a document entry's export prints, as a collection file carries it (L58): the summary its entry
    /// chose, where it has words, else the document's newest stored summary under `preferredPromptId`, else its newest
    /// (`SummaryRecency.headnoteFallback`, which the export, the inspector's card and the rail read), headnote drafts
    /// left out of the fallback as the export leaves them out. `nil` where nothing is stored, and the file then
    /// carries no headnote for it. The collection settings' Note on the Text line reads it too.
    ///
    /// - Parameters:
    ///   - volumeId: The document's volume.
    ///   - documentId: The document.
    ///   - summaryId: The summary its entry chose for its headnote, if any.
    ///   - preferredPromptId: The prompt the export prefers for it: its own, its section's, else the collection's.
    ///   - authorLine: The collection's author line, which names a person's headnote stamped with no name.
    ///   - context: The collection's store.
    static func headnoteForFile(volumeId: String, documentId: String, summaryId: UUID?, preferredPromptId: UUID?,
                                authorLine: String?, in context: ModelContext) -> FRUSCollectionFile.Headnote? {
        if let sid = summaryId,
           let chosen = try? context.fetch(FetchDescriptor<GeneratedSummary>(predicate: #Predicate { $0.id == sid })).first,
           !chosen.responseText.isEmpty {
            return FRUSCollectionFile.Headnote(summary: GeneratedSummaryExport(chosen), authorLine: authorLine)
        }
        let (vid, did) = (volumeId, documentId)
        let stored = ((try? context.fetch(FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate { $0.volumeId == vid && $0.documentId == did && !$0.isHeadnoteDraft }))) ?? [])
            .filter { !$0.responseText.isEmpty }
        return SummaryRecency.headnoteFallback(stored, preferredPromptId: preferredPromptId,
                                               promptId: { $0.promptId }, recency: { $0.recency })
            .flatMap { FRUSCollectionFile.Headnote(summary: GeneratedSummaryExport($0), authorLine: authorLine) }
    }

    // MARK: - Apply the DTO into a context (import)

    /// Reconstructs a new `Collection` (plus its entries and any inline notes) from a decoded
    /// file, inserting everything into `context`: the values FRUSCoreKit's `importedValues(from:)`
    /// makes, inserted in the order a reader's store expects — the collection, then each entry after
    /// the notes it brought.
    ///
    /// The imported collection gets fresh identity: new `id`/timestamps, no `projectIds`
    /// (device-local), and entry order normalized to the file's positions. Inline notes are recreated
    /// as new `ResearchNote` records in the recipient's store and linked via `selectedNoteIds`. Every
    /// model mints its own id, as before, and every field the values leave out keeps the model's
    /// default.
    ///
    /// A headnote the file carries as its text (L58; decision 166) becomes a draft of the import's own
    /// (`NativeCollectionImport.headnoteDrafts`), with its writer's name. A headnote a file before L58 names by a
    /// draft this store holds — a file opened on its author's own account — gets a draft of its own, as Duplicate
    /// gives one (`GeneratedSummary.duplicateHeadnoteDraft(id:to:in:)`, #1999). Until then the imported entry named
    /// the original's draft: editing the copy's headnote deleted the original's, and deleting the copy deleted them
    /// all. A document's own summary, and an id this store does not hold, are kept as the file names them.
    ///
    /// **A summary prompt that a document or a section chose is kept only where this store holds it** (L191; the owner's
    /// answer 935), so that a colleague's file follows the reader's own prompt and its export doesn't stop. One of the app's
    /// own, the collection's too, is this store's of the same name (L212): of two, before the app has made them one, the one it
    /// will keep. The reader's own file keeps its prompts on every device they have reached. On a new device it can be opened
    /// before iCloud has brought them, and its documents then follow the collection's prompt; the collection it was made from
    /// comes by iCloud too, with every choice as it was.
    ///
    /// - Returns: The newly inserted `Collection` (the caller saves the context).
    @discardableResult
    static func apply(_ file: FRUSCollectionFile, into context: ModelContext) -> Collection {
        // Where the prompts can't be read, every id is kept, as before L191.
        let prompts = try? context.fetch(FetchDescriptor<SummarizationPrompt>())
        let held = prompts.map { Set($0.map(\.id)) }
        let imported = importedValues(from: file, holdsPrompt: { held?.contains($0) ?? true }, standardPrompt: { name in
            let named = prompts?.filter { $0.isStandard && $0.name == name } ?? []
            return named.isEmpty ? nil : SummarizationPromptSeeder.stableKeeper(named).id
        })
        let values = imported.collection
        let collection = Collection(name: values.name, note: values.note)
        collection.defaultBodyDepth = values.defaultBodyDepth ?? collection.defaultBodyDepth
        collection.footnoteStyle = values.footnoteStyle ?? collection.footnoteStyle
        collection.includeFootnotes = values.includeFootnotes
        collection.includeSourceNote = values.includeSourceNote
        collection.tocStyle = values.tocStyle ?? collection.tocStyle
        collection.applyHighlights = values.applyHighlights ?? collection.applyHighlights
        collection.includeNotes = values.includeNotes ?? collection.includeNotes
        collection.includeWordCloud = values.includeWordCloud ?? collection.includeWordCloud
        collection.summaryPromptId = values.summaryPromptId
        collection.defaultIncludeHeadnote = values.defaultIncludeHeadnote ?? collection.defaultIncludeHeadnote
        collection.subtitle = values.subtitle
        collection.authorLine = values.authorLine
        collection.introductionText = values.introductionText
        collection.introductionRichText = values.introductionRichText
        collection.includeColophon = values.includeColophon ?? collection.includeColophon
        collection.includeProjectProvenance = values.includeProjectProvenance ?? collection.includeProjectProvenance
        collection.includeMethodAppendix = values.includeMethodAppendix ?? collection.includeMethodAppendix
        // L58: the collection's own facts, as the file carries them (absent → nil, which reads as 1.0 prints).
        collection.citationStyle = values.citationStyle
        collection.opening = values.opening
        collection.labelsJSON = values.labelsJSON
        collection.defaultIncludeRelatedDocuments = values.defaultIncludeRelatedDocuments
            ?? collection.defaultIncludeRelatedDocuments
        // L48: the page's two choices the collection keeps, as the file carries them (absent → 1.0's).
        collection.documentBreak = values.documentBreak
        collection.pageNumbersInWord = values.pageNumbersInWord ?? collection.pageNumbersInWord
        // L193: the collection's own numbers for its documents (absent → none).
        collection.numbersDocuments = values.numbersDocuments ?? collection.numbersDocuments
        context.insert(collection)

        let notesById = Dictionary(imported.notes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let draftsById = Dictionary(imported.headnoteDrafts.map { ($0.id, $0) },
                                    uniquingKeysWith: { first, _ in first })
        for value in values.entries {
            let entry = CollectionEntry(
                collectionId: collection.id,
                documentId: value.documentId,
                volumeId: value.volumeId,
                sortOrder: value.sortOrder
            )
            if let kind = value.kind.flatMap(CollectionEntryKind.init(rawValue:)) {
                entry.entryKind = kind
            }
            entry.bodyDepthOverride = value.bodyDepthOverride
            entry.text = value.text
            entry.richText = value.richText
            entry.includeHeadnote = value.includeHeadnote
            entry.headnoteSummaryId = value.headnoteSummaryId
            entry.titleOverride = value.titleOverride
            entry.applyHighlightsOverride = value.applyHighlightsOverride
            entry.includeNotesOverride = value.includeNotesOverride
            entry.includeSourceNoteOverride = value.includeSourceNoteOverride
            entry.includeFootnotesOverride = value.includeFootnotesOverride
            entry.summaryPromptIdOverride = value.summaryPromptIdOverride
            entry.includeRelatedDocuments = value.includeRelatedDocuments
            entry.excerptStart = value.excerptStart
            entry.excerptEnd = value.excerptEnd
            entry.excerptRenderingVersion = value.excerptRenderingVersion
            entry.excerptColorTag = value.excerptColorTag
            entry.generatedBlockType = value.generatedBlockType
            entry.level = value.level ?? entry.level
            entry.dateLine = value.dateLine
            entry.headnoteDefault = value.headnoteDefault
            entry.collection = collection

            // The notes a document entry brought, recreated in the recipient's store and pinned to it.
            var noteIds: [UUID] = []
            for noteId in value.selectedNoteIds {
                guard let noteValues = notesById[noteId] else { continue }
                let note = ResearchNote(
                    documentId: noteValues.documentId,
                    volumeId: noteValues.volumeId,
                    bodyText: noteValues.bodyText
                )
                context.insert(note)
                noteIds.append(note.id)
            }
            entry.selectedNoteIds = noteIds

            context.insert(entry)
            if let draftId = value.headnoteSummaryId, let draft = draftsById[draftId] {
                // L58: the headnote the file carried as its text, a draft of this import's own, which the entry names.
                let summary = GeneratedSummary(
                    documentId: draft.documentId, volumeId: draft.volumeId, promptId: draft.promptId,
                    responseText: draft.responseText, responseFormat: draft.responseFormat,
                    wasChunked: draft.wasChunked, authorship: draft.authorship ?? .aiGenerated,
                    isHeadnoteDraft: true, writerName: draft.writerName)
                context.insert(summary)
                entry.headnoteSummaryId = summary.id
            } else {
                GeneratedSummary.duplicateHeadnoteDraft(id: value.headnoteSummaryId, to: entry, in: context)
            }
        }

        return collection
    }

    // MARK: - Import a file from disk

    /// Reads a `.fruscollection` file at `url`, decodes + validates it, and reconstructs the
    /// collection into `context`. Handles security-scoped access for a user-picked URL. The
    /// caller is responsible for saving the context and presenting/selecting the result.
    ///
    /// - Throws: `NativeCollectionError` for a non-collection/unsupported file, a `DecodingError`
    ///   for malformed JSON, or a file-read error.
    @discardableResult
    static func importCollection(from url: URL, into context: ModelContext) throws -> Collection {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        let file = try decode(data)
        return apply(file, into: context)
    }

    // MARK: - Index an import's notes

    /// Puts the notes an import brought into the search index, so they are findable at once rather than
    /// at the next launch's replay (the 2026-09-28 audit, from #1280's session log).
    ///
    /// `apply` recreates each note a file carries as a new `ResearchNote` linked to its entry, and every
    /// import path only saved, so search could not see an imported note until the app relaunched. Each
    /// document an imported note sits on is rewritten through the column's one writer,
    /// `ResearchNote.reindexNoteText`, which reads every note on the document — the reader's own as well
    /// as the imported ones — so an import never narrows what the column held. All three import paths
    /// call it after they save, since that save is what the writer's read sees: Import Collection… in
    /// `CollectionListView` and in the Mac collection window, and a file opened from Files, Mail, AirDrop
    /// or Finder (`FRUSExplorerApp.importOpenedCollection`). `ImportedNoteIndexTests.everyImportPathIndexes`
    /// finds the paths by their call to `apply` or `importCollection(from:into:)`, not from a list.
    ///
    /// - Parameters:
    ///   - collection: The collection `apply` made.
    ///   - context: The context it was saved in.
    ///   - pipeline: The index to write through.
    @MainActor
    static func indexImportedNotes(of collection: Collection, in context: ModelContext,
                                   pipeline: IndexingPipeline) async {
        var indexed = Set<String>()
        let entries = (collection.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        for entry in entries where entry.entryKind == .document && !entry.selectedNoteIds.isEmpty {
            let (volumeId, documentId) = (entry.volumeId, entry.documentId)
            guard !volumeId.isEmpty, !documentId.isEmpty,
                  indexed.insert("\(volumeId)/\(documentId)").inserted else { continue }
            await ResearchNote.reindexNoteText(volumeId: volumeId, documentId: documentId,
                                               in: context, pipeline: pipeline)
        }
    }
}
