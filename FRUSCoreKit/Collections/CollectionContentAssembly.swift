// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - CollectionResolveError

/// Errors thrown while resolving a collection into export items. Each case carries the
/// same user-facing message the export sheet showed before the resolver extraction, so
/// `error.localizedDescription` presents identically in the UI.
///
/// Version history:
///   1.0 — Session 2026-07-02 (Collections Authoring Phase 2a): extracted from the
///          inline `exportError` assignments in `ExportSheetView.runExport()`
///   1.1 — 2026-10-27 (FRUS Explorer Light, S18b): moved into FRUSCoreKit with the assembly that throws
///          `summaryPromptMissing`, public, so a host outside the app shows the app's messages
///   1.2 — L44 (J11): `summaryPromptMissing` names the screen that holds the prompt
///   1.3 — L174 (the owner's answer 787): `savedSearchTagDeleted`
///   1.4 — L174 (the owner's answer 789): `summaryPromptsNotFound`
///   1.5 — 2026-12-30: L210 (the owner's answer 1069) — `indexNotRead`
public enum CollectionResolveError: Error, ReadableError, Equatable {
    /// The FTS5-backed `SearchService` was unavailable while resolving a smart collection.
    case searchServiceUnavailable
    /// The smart collection's linked `SavedSearch` no longer exists.
    case savedSearchMissing
    /// The linked saved search filters by a tag that has been deleted, and found nothing: tags combine with "and"
    /// (L174). Until then the collection said only that it has no documents.
    case savedSearchTagDeleted
    /// An `.export` resolve found `.summaryOnly` documents but the collection has no
    /// summarization prompt configured.
    case summaryPromptMissing
    /// An `.export` resolve has summaries to write, under prompts the researcher's store doesn't hold (L174). Until then the
    /// export said only that it "could not be rendered", or that Apple Intelligence was missing.
    case summaryPromptsNotFound(CollectionMissingPrompts)
    /// The index couldn't be read for something that the collection prints (L210; ``IndexReads``). The log has what
    /// stopped it. Until then the file was made without it: a Chronology with every document under *Undated*, and Sources &
    /// Archives saying that none of them has anything to list.
    case indexNotRead

    /// User-facing description — the exact strings the export sheet showed pre-extraction.
    public var errorDescription: String? {
        switch self {
        case .searchServiceUnavailable:
            return String(localized: "export.smart.noSearchService.v2",
                          defaultValue: "Search is not ready yet. Try again in a moment.")
        case .savedSearchMissing:
            return String(localized: "export.smart.missingSearch",
                          defaultValue: "The linked saved search could not be found. It may have been deleted.")
        case .savedSearchTagDeleted:
            return String(localized: "export.smart.deletedTag",
                          defaultValue: "The linked saved search filters by a tag that has been deleted, here or on another device, so this collection has no documents.")
        case .summaryPromptMissing:
            // L44 (the third review's J11): it named a "Composition section" that no screen has had since the
            // Composer's redesign; the prompt is under the collection settings' first step.
            return String(localized: "export.summaryNoPrompt",
                          defaultValue: "Choose a summary prompt in the collection’s settings, under Documents, to export summaries.")
        case .summaryPromptsNotFound(let missing):
            return missing.sentences
        case .indexNotRead:
            return String(localized: "export.index.notRead",
                          defaultValue: "The app couldn’t read everything it needs for this collection from this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")
        }
    }
}

// MARK: - CollectionContentDataSource

/// Everything `CollectionContentAssembly` reads that is not the collection itself: the library (the
/// manifest, the index, the volumes' TEI, the cross-references, the people rollup and the archival
/// indexes), the researcher's store (highlights, summaries and tags; the notes come with the
/// collection), a smart collection's saved search, and the three things only an export does. The
/// app's is `CollectionContentResolver`'s, over SwiftData and `AppState`; a host outside the app
/// implements it over its own index and store. Like the assembly, it is main-actor isolated, as the
/// app's resolver always was.
///
/// The store's answers are the research data export's records (`DocumentHighlightExport`,
/// `GeneratedSummaryExport`, `UserTagExport`, `DocumentTagAssignmentExport`), the values a host's rows
/// already map to. Every read is **read-only**: only the three export methods may download, fetch or
/// generate anything, and the assembly calls them only for `.export`.
///
/// Version history:
///   1.0 — 2026-10-27 (FRUS Explorer Light, S18b): the reads `CollectionContentResolver` made of `AppState`
///          and its model context, behind a protocol
///   1.1 — 2026-10-31: `generateSummaries` answers with each summary's record, so its format reaches
///          the exporters
///   1.2 — L34: `summary(volumeId:documentId:promptId:)` answers with the newest summary under the prompt,
///          by `SummaryRecency`, the order the document's rail shows them in; `headnoteSummaries` in any
///          order, since the assembly orders them by the same rule
///   1.3 — L50: `volumeAnnotations`, the bundled file the blocks' line of coverage reads, `nil` by default
///   1.4 — L51: `citedReferences(for:)`, the documents' references as the index resolved them, with the page a page pass
///          chose a document by and how (decision 190), which *Documents Cited, Not Included* reads; by default the
///          targets `crossReferenceTargets` gives, with no page
///   1.5 — L54: `printedPages(for:)`, which the Bibliography prints under its volume's entry, and
///          `administrationProfiles`, whose terms the Chronology heads its documents by, each with a default of none; the
///          archival indexes carry the label tables and the scans Sources & Archives reads (`ArchivalIndexes` 1.1)
///   1.6 — L174: `holdsSummaryPrompt(_:)`, by default always true
///   1.7 — L168: `presidentialHandovers`, by which the Chronology puts a document of a day the presidency changed under
///          the president in office when it was written, with a default of none
@MainActor
public protocol CollectionContentDataSource {

    // MARK: The library

    /// The volume catalogue citations and titles are made from: the manifest's known entries, else its
    /// bundled copy. Read once per batch.
    var manifestEntries: [VolumeManifestEntry] { get }

    /// The index a document's plain body, printed number, source note, dates and parsed archival
    /// sources are read from, and its editorial-note flags; `nil` before one is open, when each of
    /// those reads answers nothing.
    var indexingPipeline: IndexingPipeline? { get }

    /// A document's parsed TEI, or `nil` when its volume is not here (a preview of a volume not
    /// downloaded) or the document cannot be parsed. The app's comes from its shared AST cache, and a
    /// miss is parsed once and stored back.
    func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST?

    /// The documents a document's outbound cross-references point at, in any order, duplicates
    /// allowed; `nil` when the host keeps no cross-references, which leaves the "See also:" line empty.
    ///
    /// - Throws: What stopped the read. The resolve then stops with `CollectionResolveError.indexNotRead` (L210), and so
    ///   for ``citedReferences(for:)`` and ``printedPages(for:)``. A host that throws nothing is asked as before.
    func crossReferenceTargets(volumeId: String, documentId: String) async throws
        -> [(volumeId: String, documentId: String)]?

    /// The references the documents' notes make, each as the index resolved it (L51; decision 190): the document or page
    /// its row names, the page a page pass chose the document by and how, and for a page left open what it names
    /// (`CrossReferenceStore.citedReferences(forDocuments:)`), in any order; `nil` when the host keeps no
    /// cross-references. *Documents Cited, Not Included* reads it. The default is the targets
    /// ``crossReferenceTargets(volumeId:documentId:)`` gives, with no page.
    func citedReferences(for documents: [(volumeId: String, documentId: String)]) async throws -> [CitedReference]?

    /// The People browser's materialised rollup, which the Persons Index reads, or `nil` when there is
    /// none, which lists no one.
    var personMentionStore: PersonMentionStore? { get }

    /// The indexes the Sources & Archives block links a lot through (`ArchivalResolver`).
    var archivalIndexes: ArchivalIndexes { get }

    /// What each catalogue volume's editors marked, counted by volume (L50): the bundled
    /// `volume-annotations-index.json`, which the blocks' line of coverage reads (`CollectionBlockCoverage`), passed to
    /// the blocks' data source as the archival indexes are. `nil` where the host has none, and then no block prints the
    /// line; the default, so a host that passes none prints what it printed before L50.
    var volumeAnnotations: VolumeAnnotationsIndex? { get }

    /// The pages each document is printed on (L54), keyed `"volumeId/documentId"`, which the Bibliography prints under
    /// its volume's entry: the app's reads its `PageRangeStore` (`printedPages(forDocuments:inVolume:)`). The default
    /// places none, so a host that passes nothing lists each document by its number alone.
    func printedPages(for documents: [(volumeId: String, documentId: String)]) async throws -> [String: ClosedRange<Int>]

    /// The bundled `administration-profiles-index.json` (L54), whose terms the Chronology heads its documents by where
    /// they fall under more than one president. `nil` where the host has none, the default, and then no heading prints.
    var administrationProfiles: AdministrationProfilesIndex? { get }

    /// The bundled `presidential-handovers.json` (L168): the days the presidency changed and the documents dated on them,
    /// by which the Chronology puts such a document under the president in office when it was written. `nil` where the
    /// host has none, the default, and then each goes by its first day.
    var presidentialHandovers: PresidentialHandovers? { get }

    // MARK: The researcher's store

    /// A document's highlights, in the store's order.
    func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport]

    /// The stored summary with `id`, if there is one.
    func summary(id: UUID) -> GeneratedSummaryExport?

    /// A document's stored summaries other than headnote drafts, in any order: where a headnote falls
    /// back to when its own summary is gone, the newest of them by `SummaryRecency`. A draft belongs to
    /// the entry that chose it.
    func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport]

    /// The newest summary stored for a document under `promptId` (`SummaryRecency`, the order the
    /// document's rail shows them in), a headnote draft included, if any.
    func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport?

    /// Whether the store holds the summary prompt with `id` (L174). An `.export` asks for each prompt it has to write a
    /// summary under, before it asks for any summary, and says which setting names one that's gone. The default is that it
    /// does, so a host that doesn't answer stops where it did.
    func holdsSummaryPrompt(_ id: UUID) -> Bool

    /// The names a document's Zotero item lists as its tags.
    func zoteroTags(volumeId: String, documentId: String) -> [String]

    /// Every user tag, which the Thematic Index lists where a tag reaches a member.
    func userTags() -> [UserTagExport]

    /// Every direct tag assignment, which the Thematic Index reads with the notes' tags.
    func tagAssignments() -> [DocumentTagAssignmentExport]

    // MARK: The saved search

    /// One reference per result of the collection's saved search, in relevance order — the app's runs
    /// `SmartCollectionSnapshot.documentRefs` — or the search's error, `CollectionResolveError` when it
    /// cannot run. Asked for a smart collection's full resolve in either purpose
    /// (`resolve(entries:introduction:purpose:printsFigureImages:)`, `resolveDocuments`); a capped preview
    /// runs the search itself and resolves the refs it keeps (`resolve(smartRefs:introduction:purpose:fullRefs:)`).
    func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef]

    // MARK: What only an export does

    /// Makes the volumes of a static collection's document entries ready to resolve: the app downloads
    /// and indexes the missing ones, reporting progress. Asked only for `.export`.
    func prepareVolumesForExport(_ volumeIds: Set<String>) async

    /// Fetches those of `images` that are not here, each printed by a document resolved at full body
    /// depth. Asked only for an `.export` whose format prints images; an image never fetched prints its
    /// placeholder.
    func fetchAbsentFigureImages(_ images: [FigureImageName]) async

    /// The summaries the `.summaryOnly` documents of an export print under `promptId`, keyed
    /// `"volumeId/documentId"`: a stored one where there is one, else one generated, or the reason none
    /// can be. A stored summary prints on any device; where a document has none and Apple Intelligence
    /// cannot write one here, the app throws `CollectionSummaryExportError.summariesNeedAppleIntelligence`
    /// (#2018, L35), which says how many documents lack one and why.
    /// `bodyTexts` holds each document's plain body, keyed the same way. Asked only for `.export`.
    ///
    /// Each answer is the summary's record, whose text and format the document prints (a structured
    /// summary as its fields, 2026-10-31); until then it was the text alone.
    func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                           bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport]
}

extension CollectionContentDataSource {

    /// No annotations file (L50): a host that passes none prints no line of coverage, as before L50.
    public var volumeAnnotations: VolumeAnnotationsIndex? { nil }

    /// No pages (L54): the Bibliography lists each document by its number alone.
    public func printedPages(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: ClosedRange<Int>] { [:] }

    /// No administrations (L54): the Chronology prints no heading.
    public var administrationProfiles: AdministrationProfilesIndex? { nil }

    /// Every prompt is taken to be there (L174), and `generateSummaries` stops as it did where one isn't.
    public func holdsSummaryPrompt(_ id: UUID) -> Bool { true }

    /// No list (L168): the Chronology goes by each document's first day.
    public var presidentialHandovers: PresidentialHandovers? { nil }

    /// Each document's targets as ``crossReferenceTargets(volumeId:documentId:)`` gives them (L51), with no page and no
    /// resolution: a host that keeps no page passes lists what its rows name. `nil` where it gives none for any document.
    public func citedReferences(for documents: [(volumeId: String, documentId: String)]) async throws -> [CitedReference]? {
        var references: [CitedReference]?
        for document in documents {
            guard let targets = try await crossReferenceTargets(volumeId: document.volumeId,
                                                                documentId: document.documentId) else { continue }
            references = (references ?? []) + targets.map {
                CitedReference(sourceVolumeId: document.volumeId, sourceDocumentId: document.documentId,
                               targetVolumeId: $0.volumeId, targetDocumentId: $0.documentId)
            }
        }
        return references
    }
}

// MARK: - CollectionEntryExport.entryKind

extension CollectionEntryExport {

    /// The entry's kind as `CollectionEntry.entryKind` reads its stored raw value: a raw value this
    /// build does not know (written by a newer version) reads as `.unrecognized`, never as a junk
    /// document. A record with no kind (a research data export before format version 7) is a
    /// document, as that format wrote only documents.
    public var entryKind: CollectionEntryKind {
        CollectionEntryKind(rawValue: kind ?? CollectionEntryKind.document.rawValue) ?? .unrecognized
    }
}

// MARK: - CollectionResolvedItem

/// An item of a resolve and the entry it was made from (L191, #2426):
/// `CollectionContentAssembly.resolveWithEntries(entries:introduction:purpose:printsFigureImages:)`.
///
/// Version history:
///   1.0 — L191: initial implementation
public struct CollectionResolvedItem: Sendable {
    /// The item, as an exporter prints it.
    public let item: CollectionExportItem
    /// The entry's id, which its row in the outline has. `nil` for the introduction, which is a field of the collection's,
    /// and for a smart collection's items, whose documents come from its saved search.
    public let entryId: UUID?
}

// MARK: - CollectionContentAssembly

/// Resolves a collection (static or smart) into the ordered `[CollectionExportItem]` that exporters —
/// and the live preview — consume, from the collection's values and a `CollectionContentDataSource`.
/// This is the single resolution pipeline for collection content: every format (PDF/HTML/DOCX/Zotero/
/// BibTeX) sees identical resolved items. The app's `CollectionContentResolver` builds one per resolve,
/// over its SwiftData models and `AppState`, and forwards every resolve here; a host outside the app
/// does the same over its own store.
///
/// ## Unified smart path (Phase 2a behavior change)
/// Smart (saved-search) collections previously resolved through a near-clone that dropped
/// research notes, highlights, and source notes. They now run through the same per-document
/// pipeline as static entries, so **collection-level composition is honored**: `includeNotes`
/// (every research note attached to the document travels on `noteTexts`), `applyHighlights`,
/// `effectiveIncludeSourceNote`, and the collection's default body depth (including
/// `.summaryOnly`). *Per-entry* overrides still don't apply to smart collections — their
/// entries are synthesized from search results and carry no overrides or note selections.
///
/// ## Render models
/// Each document's render model is converted from the AST the data source hands back
/// (`documentAST(volumeId:documentId:)`) by a fresh `ASTToRenderNodeConverter` at every resolve, so a
/// stale render model is never served; the app's data source keeps the AST, not the render model, in
/// its cache for that reason.
///
/// ## Purpose
/// `.export` behaves as the pre-extraction export flow did: missing volumes are downloaded
/// and indexed first, and `.summaryOnly` documents get on-demand AI summary generation.
/// `.preview` **never downloads volumes and never generates summaries** — documents from
/// un-downloaded volumes resolve to citation-only items (empty body, no render model), and
/// `.summaryOnly` documents keep a `nil` summary unless one is already stored (the preview
/// renders placeholders for those, Phase 2b).
///
/// ## Cooperative cancellation
/// The per-document loops — the batch-context load and the per-entry resolve pass — check
/// `Task.isCancelled` and stop early, so a superseded preview resolve does not SAX-parse
/// documents nobody will render. The loops themselves stay non-throwing and return a
/// *partial-safe* result (fewer loaded contexts / fewer items — never junk); the throwing
/// entry points (`resolve`, `resolve(smartRefs:…)`, `resolveDocuments`) then convert the
/// cancellation into a thrown `CancellationError` so no caller can mistake a truncated
/// result for a complete one.
///
/// ## The main actor
/// The assembly and its data source are main-actor isolated, as the app's resolver and the blocks' data
/// source were; a host resolves a collection on the main actor, and the heavy work runs inside the awaited
/// parses and index reads.
///
/// ## The collection's values
/// The collection comes as the research data export's record of it (`CollectionExport`, its `entries`
/// every entry in `sortOrder`), read once when the assembly is made: its composition, its default body
/// depth, its summary prompt, its whole document membership (the A10 universe and the blocks') and its
/// apparatus entries. The entries to resolve come as `Entry` values, a prose block's paragraphs
/// decoded by the host, since the kit reads no RTF; the notes as `ResearchNoteExport` records.
///
/// Version history:
///   1.0 — 2026-10-27 (FRUS Explorer Light, S18b): `CollectionContentResolver`'s assembly, moved into
///          FRUSCoreKit over values and a data source, unchanged in what it resolves: which notes and
///          highlights an entry takes, the overrides cascaded through sections, body depth, headnotes,
///          excerpts, the related-documents line, the five apparatus blocks, the Zotero items and the
///          summary phase. The resolver's own history, 1.0 to 1.14, is in `CollectionContentResolver.swift`
///   1.1 — 2026-10-31: a headnote and a `.summaryOnly` body carry the format their summary was written
///          in (`CollectionExportDocument.headnoteFormat`, `summaryFormat`), so the exporters print a
///          structured summary as its labelled fields; `generateSummaries` answers with the summaries'
///          records, not their text alone, so a summary generated for an export carries its format too
///   1.2 — L34: a document's heading and dateline are the one reading of its parse (`DocumentHeadingReading`),
///          the dateline read in the opener and the closer as well as at the top (#1994), the heading
///          without its calls (#1992) and through an editorial note's wrapper (#2003), and its record's
///          title and date line with them (decisions 165 and 198); a headnote with no summary chosen prints
///          the newest stored summary (`SummaryRecency`), where it printed the first the store returned
///   1.3 — L58: the Note on the Text, a rule over the resolved entries outside the block seam (J18): a batch reads it
///          once over the whole collection (`noteOnTheText(over:options:)`), through the cascade the per-entry loop
///          reads (`sectionOverrides`), and its row prints it, or nothing where it has nothing to say; a headnote
///          names its writer (`CollectionExportDocument.headnoteWriter`, decision 194)
///   1.4 — L49: wherever the collection names one of its documents again, the short form (`FRUSShortCitation`):
///          the *See also* line, a contents row (`CollectionExportDocument.shortCitation`) and, through the blocks'
///          data source, the Chronology's rows. A document's head, an excerpt's source line and the Bibliography keep
///          the full citation, which `fullCitation` names, where it was `shortCitation` though it made the full one
///   1.5 — L50: the blocks' data source passes the host's annotations file (`volumeAnnotations`), which the line of
///          coverage reads, and a block worded in the collection's own title keeps its line
///   1.6 — L51: the blocks' data source passes the host's references (`citedReferences(for:)`), cites a document the
///          collection does not hold as the Bibliography cites its own, reads a cited document's printed number from the
///          index where the batch has none, and names a volume by its short form, for *Documents Cited, Not Included*;
///          and the *See also* line reads the same references, naming by page too (`relatedDocuments`, candidate 10):
///          the collection's documents on a page a note cites that the index could not settle, the page after each
///   1.7 — L52: the blocks' data source reads the documents' linked terms from the People browser's store
///          (`PersonMentionStore.termsLinked(inDocuments:)`, index version 76) and what each document prints, through the
///          cascade, for *Abbreviations & Terms* (`printedParts(over:collection:options:)`, decision 188); and the
///          people's mentions with the editors' ids (`rollupMentionsWithRefs`), which their rows carry (decision 202)
///   1.8 — L53: the blocks' data source conforms to the Archives Visit packet's refinement of it,
///          `TripPacketReferenceDataSource`, and reads the documents' `external_citations` from the index, which *Archival
///          Files Cited* lists; the host passes nothing new
///   1.9 — L54: the blocks' data source cites a volume once in the collection's style (`formatVolume`) and passes the
///          host's pages, archival indexes and administrations, for the Bibliography by volume, Sources & Archives by
///          file class and the Chronology by administration; a source row carries the class the index stored
///   1.10 — L68: a document whose text prints reads its references once, for the *See also* line where it is on and for
///          the pages its cross-references cite (`CollectionExportDocument.settledPages`), which lead in the web page, Word
///          and the PDF to the document the index settled each to (`CollectionCrossReferences`)
///   1.11 — L70: a document at the selected passages depth is cut with the editors' marks of omission its volume prints
///          (`CollectionSelectedPassages.OmissionMarks(volumePublishedIn:)`), by its manifest entry's publication date
///   1.12 — L75: a page break a document's references name by its id settles to the document that holds it
///          (`IndexingPipeline.holder(ofPageBreak:inVolume:)`, through the host's pipeline), in the document's
///          `settledPages`; a host with no pipeline settles none, and the references lead to the break's page
///   1.13 — L173: a document's *Source:* line is asked for by `SourceNoteParser.sourceNote(_:inVolume:)`, so words of
///          the book's own such as "[Translation.]" are never printed as one
///   1.14 — L168: the blocks' data source passes the host's list of the days the presidency changed, and reads from a
///          document's parse the hour its own date prints, for a document of such a day that the list lacks
///   1.15 — L191 (#2426): a resolve can hand each item with the entry it was made from
///          (``resolveWithEntries(entries:introduction:purpose:printsFigureImages:)``), which the preview's page marks its
///          headings and notes by; `resolve` hands the items alone, as before
///   1.16 — 2026-12-30: L210 (the owner's answer 1069) — a resolve whose index couldn't be read for something it prints
///          throws `CollectionResolveError.indexNotRead`, where it handed over what it had read (``IndexReads``)
///   1.17 — L193: the collection's own numbers for its documents, where it asks for them, read over the whole collection
///          (``documentNumbering(over:options:)``) and handed to the blocks, the *See also* line and the Note on the Text;
///          and the blocks' data source gives a volume's short form without the series' name
@MainActor
public struct CollectionContentAssembly {

    // MARK: - Purpose

    /// What the resolved items are for. Gates the side-effecting phases of a resolve.
    public enum Purpose: Sendable {
        /// Full export behavior: missing volumes are downloaded and indexed before
        /// resolution, and `.summaryOnly` documents generate summaries on demand.
        case export
        /// Read-only resolution for the live preview: never downloads volumes and never
        /// triggers AI generation. Un-downloaded volumes yield citation-only items;
        /// `.summaryOnly` documents attach a stored summary when one exists, else `nil`.
        case preview
    }

    // MARK: - Dependencies

    /// The collection's values: composition, default body depth, summary prompt, saved search and
    /// every entry (the membership and the apparatus).
    private let collection: CollectionExport

    /// All research notes, for resolving entry note links and (smart path) per-document note
    /// attachment, and for the Thematic Index's note tags.
    private let notes: [ResearchNoteExport]

    /// The library and the researcher's store.
    private let source: any CollectionContentDataSource

    /// The locale the Chronology block's dates print in.
    private let locale: Locale

    /// What this assembly's resolves ask of the index, and the first of it that couldn't be read (L210). Each throwing
    /// entry point begins it, and looks at it before it hands anything over.
    private let reads = IndexReads()

    /// Creates the assembly for one collection.
    ///
    /// - Parameters:
    ///   - collection: The collection's values, `entries` every one of its entries (in any order;
    ///     each use sorts by `sortOrder`).
    ///   - notes: All research notes, in the order the host lists them.
    ///   - source: The library and the researcher's store.
    ///   - locale: The locale the Chronology block's dates print in: the device's by default, as the
    ///     app's always have.
    public init(collection: CollectionExport, notes: [ResearchNoteExport],
                source: any CollectionContentDataSource, locale: Locale = .autoupdatingCurrent) {
        self.collection = collection
        self.notes = notes
        self.source = source
        self.locale = locale
    }

    // MARK: - Public API

    /// Resolves the collection's content into ordered export items.
    ///
    /// Smart collections (non-nil `savedSearchId`) execute their linked saved search
    /// (`smartDocumentRefs()`) and resolve every result through the unified per-document pipeline (see
    /// the type doc for the composition semantics). Static collections resolve `entries`, preserving
    /// authored structure: headings and prose pass through, and the Phase 3c body-depth
    /// cascade (entry override → section override → collection default) applies per document.
    ///
    /// For `.export`, missing volumes are made ready first (static collections only —
    /// smart results come from the index, so their volumes are present by construction) and
    /// `.summaryOnly` documents generate summaries on demand. For `.preview`, neither
    /// side-effecting phase runs.
    ///
    /// - Parameters:
    ///   - entries: The entries to resolve (ignored for smart collections) — all of the collection's,
    ///     or a capped prefix of them.
    ///   - introduction: The collection's introduction, as the paragraphs the host decoded from its
    ///     rich text, or `nil` when it has none. A set introduction leads the items as one `.prose`.
    ///   - purpose: Gates volume preparation and summary generation (see `Purpose`).
    ///   - printsFigureImages: Whether what the items are resolved for prints a figure's image
    ///     (#1516) — PDF, Word and HTML. Only then, and only for `.export`, are the images that are
    ///     not here fetched first. Default `false`: BibTeX prints citations, and the preview must
    ///     fetch nothing.
    /// - Returns: Ordered export items ready for any `CollectionExporter`.
    /// - Throws: `CollectionResolveError` for smart-resolution and summary-prompt failures and for an index that
    ///   couldn't be read for something the collection prints, the data source's summary errors,
    ///   `CancellationError` when the surrounding task was cancelled mid-resolve.
    public func resolve(
        entries: [Entry],
        introduction: [[ProseFormattedSpan]]?,
        purpose: Purpose,
        printsFigureImages: Bool = false
    ) async throws -> [CollectionExportItem] {
        try await resolveWithEntries(entries: entries, introduction: introduction, purpose: purpose,
                                     printsFigureImages: printsFigureImages).map(\.item)
    }

    /// Resolves the collection as `resolve(entries:introduction:purpose:printsFigureImages:)` does, and hands each item with
    /// the entry it was made from (L191, #2426). A resolve leaves an entry out where it prints nothing, so an item's place
    /// says nothing of its entry's, and the preview, whose *Show Parts* leads from a heading or a note on the page to its
    /// row in Contents, needs the row by its id.
    ///
    /// - Parameters: See `resolve(entries:introduction:purpose:printsFigureImages:)`.
    /// - Returns: The items, in the page's order, each with its entry's id where an entry has made it.
    /// - Throws: As `resolve(entries:introduction:purpose:printsFigureImages:)`.
    public func resolveWithEntries(
        entries: [Entry],
        introduction: [[ProseFormattedSpan]]?,
        purpose: Purpose,
        printsFigureImages: Bool = false
    ) async throws -> [CollectionResolvedItem] {
        let items = try await resolveWithoutSummaries(
            entries: entries, purpose: purpose,
            fetchesAbsentFigures: purpose == .export && printsFigureImages)
        // A cancelled pass returned partial-safe items — surface the cancellation instead
        // of handing a truncated result to a caller that expected the whole collection.
        try Task.checkCancellation()
        let framed = Self.introductionItems(introduction).map { CollectionResolvedItem(item: $0, entryId: nil) } + items
        // The summary phase hands each item back in its own place, a document with its summary where it prints one.
        let printed = try await applySummaryPhase(to: framed.map(\.item), purpose: purpose)
        return zip(printed, framed).map { CollectionResolvedItem(item: $0, entryId: $1.entryId) }
    }

    /// Resolves a pre-fetched (and possibly capped) smart-reference list into export items,
    /// including the summary phase — the preview's smart path. The preview fetches the
    /// lightweight refs, caps them to its render limit, and only then pays per-document
    /// resolution here, so at most the cap is ever parsed.
    ///
    /// - Parameters:
    ///   - refs: The smart-collection document references to resolve, in order.
    ///   - introduction: As for `resolve(entries:introduction:purpose:printsFigureImages:)`.
    ///   - purpose: Gates the summary phase (see `Purpose`).
    ///   - fullRefs: The *uncapped* result set, when `refs` is a capped prefix of it. Membership-wide
    ///     computations — generated apparatus blocks and the A10 related-documents universe — use this
    ///     list, so a capped preview's blocks match the export's. `nil` (default) means `refs` IS the
    ///     full result set.
    /// - Returns: Ordered export items for exactly the given refs (plus the collection's
    ///   generated apparatus blocks — see `resolveSmartItems`).
    /// - Throws: `CancellationError` when the surrounding task was cancelled mid-resolve;
    ///   summary-phase errors for `.export` (see `applySummaryPhase`).
    public func resolve(
        smartRefs refs: [SmartCollectionDocumentRef],
        introduction: [[ProseFormattedSpan]]?,
        purpose: Purpose,
        fullRefs: [SmartCollectionDocumentRef]? = nil
    ) async throws -> [CollectionExportItem] {
        reads.begin()
        let items = await resolveSmartItems(refs, fullRefs: fullRefs)
        try Task.checkCancellation()
        try refuseWhatWasNotRead()
        let framed = Self.introductionItems(introduction) + items
        return try await applySummaryPhase(to: framed, purpose: purpose)
    }

    /// The collection's front-matter items (Authoring Phase 4): the introduction as a
    /// leading `.prose` item when set, else nothing — so a collection without one resolves to
    /// exactly the pre-Phase-4 item list. The introduction renders through the same path every
    /// prose block takes, so its formatting survives HTML, PDF, DOCX and the live preview. Title page
    /// and colophon are metadata-driven instead (see `CollectionExportMetadata`), keeping the item
    /// stream pure content.
    ///
    /// - Parameter introduction: The introduction's paragraphs, or `nil` when none is set.
    /// - Returns: `[.prose(introduction)]`, or `[]`.
    public static func introductionItems(_ introduction: [[ProseFormattedSpan]]?) -> [CollectionExportItem] {
        guard let introduction else { return [] }
        return [.prose(introduction)]
    }

    /// Documents-only resolution — for callers that need a flat document list and no
    /// summary phase (e.g. the Zotero RIS/Web-API send paths, which render citations and
    /// notes, never body content). Headings and prose are dropped, and `.summaryOnly` depths
    /// pass through without triggering generation. No figure image is fetched (#1516): a citation
    /// prints none.
    ///
    /// - Parameters: See `resolve(entries:introduction:purpose:printsFigureImages:)`.
    /// - Returns: The resolved `.document` payloads, in collection order.
    /// - Throws: `CollectionResolveError` for smart-resolution failures, `CancellationError`
    ///   when the surrounding task was cancelled mid-resolve.
    public func resolveDocuments(entries: [Entry], purpose: Purpose) async throws -> [CollectionExportDocument] {
        let documents = try await resolveWithoutSummaries(
            entries: entries, purpose: purpose, fetchesAbsentFigures: false)
            .map(\.item).documents
        // Same discipline as `resolve`: never hand back a cancellation-truncated list.
        try Task.checkCancellation()
        return documents
    }

    /// Resolves a single entry into its export item — the incremental API for the
    /// preview's refresh path. Shares the per-entry pipeline with the batch resolve, so a
    /// re-resolved row is guaranteed to match what a full resolve would produce.
    ///
    /// This path is inherently preview-safe: it never makes volumes ready and never generates
    /// summaries. A `.summaryOnly` document attaches a stored summary when one exists for
    /// its effective prompt; otherwise `summaryText` stays `nil`.
    ///
    /// It doesn't throw, so an item that the index couldn't be read for comes without what wasn't read, which the log has.
    /// Only a full resolve refuses it (L210).
    ///
    /// - Parameters:
    ///   - entry: The entry to resolve (document, heading, prose, excerpt or generated).
    ///   - sectionBodyDepth: The `bodyDepthOverride` of the nearest preceding heading, if
    ///     any — the caller tracks section state, since a single entry can't know it.
    ///     The Phase 5 section-level override defaults are likewise whole-list context a
    ///     single-entry resolve cannot have: they resolve as unset here (entry override →
    ///     collection default), exactly the body-depth limitation this parameter documents.
    ///   - headingLevel: The entry's outline-resolved heading level, when the caller has
    ///     run `CollectionOutline` over the full list. `nil` (default) clamps the entry's
    ///     raw level to `1...maxLevel` — correct except for orphan-jump correction, which
    ///     needs whole-list context a single-entry resolve cannot have.
    /// - Returns: The resolved item, or `nil` for `.unrecognized` kinds and malformed
    ///   document entries (empty ids), which a full resolve would also skip.
    public func resolveItem(
        _ entry: Entry,
        sectionBodyDepth: String? = nil,
        headingLevel: Int? = nil
    ) async -> CollectionExportItem? {
        let level = headingLevel ?? min(max(entry.level, 1), CollectionOutline.maxLevel)
        // Related-documents membership (A10) comes from the owning collection's entry
        // list, so a single-entry resolve matches what a full resolve would compute.
        let batch = await loadBatchContext(for: [entry], collectionDocuments: collectionDocumentRefs())
        guard let item = await resolveEntry(entry,
                                            section: SectionOverrides(bodyDepth: sectionBodyDepth),
                                            headingLevel: level, batch: batch) else {
            return nil
        }
        // Attach a stored summary when available; never generate (preview semantics).
        // The entry's effective prompt (override, else the collection's) picks it.
        if case .document(let doc) = item, doc.bodyDepth == .summaryOnly,
           let promptId = doc.summaryPromptIdOverride ?? collection.summaryPromptId,
           let stored = storedSummary(volumeId: doc.volumeId, documentId: doc.documentId,
                                      promptId: promptId) {
            return .document(doc.withSummary(stored.responseText, format: stored.responseFormat))
        }
        return item
    }

    // MARK: - Core resolution (shared by both public entry points)

    /// Runs the full resolution *except* the summary phase — the shared body of
    /// `resolve` (which adds summaries) and `resolveDocuments` (which must not).
    ///
    /// - Parameter fetchesAbsentFigures: Whether to fetch, once the items are resolved, the
    ///   figure images they print that are not here (#1516). One place for both the
    ///   smart and the static path, so neither can be wired without the other.
    private func resolveWithoutSummaries(
        entries: [Entry],
        purpose: Purpose,
        fetchesAbsentFigures: Bool
    ) async throws -> [CollectionResolvedItem] {
        reads.begin()
        let items = try await resolveItemsWithoutSummaries(entries: entries, purpose: purpose)
        // Before any image is fetched, and before any summary is written, for a file that won't be made.
        try refuseWhatWasNotRead()
        if fetchesAbsentFigures { await fetchAbsentFigureImages(printedBy: items.map(\.item)) }
        return items
    }

    /// Stops a resolve whose index couldn't be read for something the collection prints (L210; the owner's answer 1069):
    /// what was resolved lacks it, and nothing in the file would say so. A stopped task has its own error, thrown by the
    /// caller.
    private func refuseWhatWasNotRead() throws {
        if reads.failure != nil, !Task.isCancelled { throw CollectionResolveError.indexNotRead }
    }

    /// Asks the data source for the figure images `items` print (#1516): those of the documents
    /// resolved at full body depth, which the host fetches where they are not here. A summary-only or
    /// index entry prints no body, so none of its document's images is asked for. Nothing is asked
    /// once the task is cancelled, or when no image is printed.
    private func fetchAbsentFigureImages(printedBy items: [CollectionExportItem]) async {
        let printed = Self.printedFigureImages(in: items)
        guard !printed.isEmpty, !Task.isCancelled else { return }
        await source.fetchAbsentFigureImages(printed)
    }

    /// The figure images `items` print, each once, in reading order: those in the render model
    /// of each document resolved at `.full` body depth (#1516), and at the selected passages depth those in its cut,
    /// the passages', alone (L46).
    public nonisolated static func printedFigureImages(in items: [CollectionExportItem]) -> [FigureImageName] {
        var seen = Set<FigureImageName>()
        return items.documents
            .filter { $0.bodyDepth.printsText }
            .flatMap { $0.renderModel?.figureImages ?? [] }
            .filter { seen.insert($0).inserted }
    }

    /// The items of a collection, smart or static, before the summary phase and before any
    /// figure image is fetched: see ``resolveWithoutSummaries``. A smart collection's have no entry of their own.
    private func resolveItemsWithoutSummaries(
        entries: [Entry],
        purpose: Purpose
    ) async throws -> [CollectionResolvedItem] {
        // Smart collection path: resolve documents via the linked saved search, then run
        // them through the unified per-document pipeline.
        if collection.savedSearchId != nil {
            let refs = try await source.smartDocumentRefs()
            return await resolveSmartItems(refs).map { CollectionResolvedItem(item: $0, entryId: nil) }
        }

        // Static collection path.
        // Export only: ensure every referenced volume is ready first.
        // Preview must never trigger downloads — un-downloaded volumes resolve to
        // citation-only items instead.
        if purpose == .export {
            // Document entries only: excerpts carry a real volumeId as provenance but
            // render from their frozen text (A9), so they never require the volume.
            await source.prepareVolumesForExport(Set(
                entries.filter { $0.kind == .document }.map(\.volumeId)))
        }

        // Related-documents membership (A10) comes from the owning collection's full
        // entry list, NOT the passed entries — the preview passes a capped prefix, and
        // computing the universe from it would silently drop "See also:" targets past
        // the cap that the export (full list) shows. Matches `resolveItem`'s sourcing.
        let batch = await loadBatchContext(for: entries, collectionDocuments: collectionDocumentRefs())
        // #1465: an export leaves out every heading saved with no text; the preview shows it ("Untitled section").
        return await resolveItems(from: entries, batch: batch, dropsUntitledHeadings: purpose == .export)
    }

    /// Resolves smart-collection references through the unified per-document pipeline.
    ///
    /// The same per-entry body serves both paths, so smart documents carry composition-driven
    /// content (notes, highlights, source notes). Synthetic entries have no per-entry overrides or
    /// note selections, so the collection default body depth applies and note attachment falls back
    /// to *every* research note on the document (matching what the smart Zotero items already
    /// carried).
    ///
    /// Generated apparatus blocks: the collection's static `.generated` entries resolve here too,
    /// fed the smart result set as their membership — front-matter blocks (per
    /// `CollectionGeneratedBlockType.defaultPosition`) before the smart items, back-matter blocks
    /// after, each group in `sortOrder` order. Smart documents come from the saved search, so a
    /// hand-authored position *between* them cannot exist; the default position is the only
    /// meaningful placement.
    ///
    /// - Parameter fullRefs: The uncapped result set when `refs` is a capped prefix
    ///   (see `resolve(smartRefs:…)`); `nil` means `refs` is the full set.
    public func resolveSmartItems(
        _ refs: [SmartCollectionDocumentRef],
        fullRefs: [SmartCollectionDocumentRef]? = nil
    ) async -> [CollectionExportItem] {
        let entries = refs.map(Entry.init)
        // Membership-wide computations (generated blocks, A10 universe) see the FULL
        // result set even when per-document resolution was capped by the preview.
        let fullEntries = (fullRefs ?? refs).map(Entry.init)
        let membership = Self.documentRefs(in: fullEntries)
        let batch = await loadBatchContext(for: entries, collectionDocuments: membership, noteEntries: fullEntries)
        // A smart collection's entries are search results, never headings, so there is nothing to drop.
        let items = await resolveItems(from: entries, batch: batch, dropsUntitledHeadings: false).map(\.item)
        let (front, back) = await generatedItems(batch: batch)
        return front + items + back
    }

    /// Resolves the collection's `.generated` entries for the smart path,
    /// partitioned by their type's `defaultPosition` — `(front matter, back matter)`,
    /// each in `sortOrder` order. Unknown block types are skipped (the same
    /// newer-version guard as `resolveEntry`); a cancelled task returns the blocks
    /// resolved so far (partial-safe, matching the per-entry loops).
    private func generatedItems(
        batch: BatchContext
    ) async -> (front: [CollectionExportItem], back: [CollectionExportItem]) {
        var front: [CollectionExportItem] = []
        var back: [CollectionExportItem] = []
        let generatedEntries = collection.entries
            .filter { $0.entryKind == .generated }
            .sorted { $0.sortOrder < $1.sortOrder }
        for entry in generatedEntries {
            if Task.isCancelled { break }
            guard let raw = entry.generatedBlockType,
                  let blockType = CollectionGeneratedBlockType(rawValue: raw) else { continue }
            let block: CollectionGeneratedBlock
            if blockType.listsMembership {
                block = await Self.worded(CollectionGeneratedBlocks.resolve(
                    type: blockType, documents: batch.collectionDocuments,
                    dataSource: AssembledBlockDataSource(assembly: self, batch: batch), locale: locale),
                    options: batch.options)
            } else if let note = batch.noteOnTheText {
                // The Note on the Text, read over the whole result set (L58); nothing where it has nothing to say.
                block = note
            } else {
                continue
            }
            switch blockType.defaultPosition {
            case .frontMatter: front.append(.generated(block))
            case .backMatter:  back.append(.generated(block))
            }
        }
        return (front, back)
    }

    /// Runs the ordered per-entry loop: sorts by `sortOrder`, resolves each position's
    /// effective section body-depth override via `CollectionOutline` (the nearest
    /// *ancestor* heading's override by level — Phase 4's extension of the Phase 3c
    /// "nearest preceding heading" rule, identical for all-level-1 collections), and
    /// delegates each entry to `resolveEntry`. Out-of-range heading levels are clamped
    /// inside the outline resolution, never persisted back.
    ///
    /// Cooperative cancellation: a cancelled task stops the loop early and returns
    /// the items resolved so far (partial-safe — every returned item is complete); the
    /// throwing entry points convert the truncation into a thrown `CancellationError`.
    ///
    /// - Parameter dropsUntitledHeadings: Whether to leave out each heading saved with no text, lifting the named
    ///   headings under it a level (`CollectionOutline.exportLevels`) — `true` for an export, `false` for the preview,
    ///   which shows the heading as "Untitled section" (#1465, decision D4). The section cascades run over the whole
    ///   outline either way, so the documents under a dropped heading keep its Section defaults.
    private func resolveItems(from refs: [Entry], batch: BatchContext,
                              dropsUntitledHeadings: Bool) async -> [CollectionResolvedItem] {
        let ordered = refs.sorted { $0.sortOrder < $1.sortOrder }
        // Single-linearizer discipline: the ancestor cascade AND the emitted heading
        // levels are computed by CollectionOutline, never re-derived here — so items
        // always carry clamped, orphan-corrected depths, whatever the synced raw levels.
        let structuralRefs = ordered.map {
            CollectionOutline.StructuralRef(isHeading: $0.kind == .heading,
                                            level: $0.level,
                                            bodyDepthOverride: $0.bodyDepthOverride)
        }
        // #1465: the levels the items carry — an untitled heading's is nil in an export, which leaves it out.
        let emittedLevels: [Int?] = dropsUntitledHeadings
            ? CollectionOutline.exportLevels(structuralRefs, untitled: ordered.map {
                $0.kind == .heading
                    && ($0.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            })
            : CollectionOutline.resolvedDepths(structuralRefs).map(Optional.init)
        let sections = Self.sectionOverrides(ordered: ordered, structuralRefs: structuralRefs)
        var items: [CollectionResolvedItem] = []
        for (i, ref) in ordered.enumerated() {
            if Task.isCancelled { break }
            // A heading the export leaves out (#1465): its Section defaults are already in the cascades above.
            guard let level = emittedLevels[i] else { continue }
            if let item = await resolveEntry(ref, section: sections[i],
                                             headingLevel: max(level, 1),
                                             batch: batch) {
                items.append(CollectionResolvedItem(item: item, entryId: ref.id))
            }
        }
        return items
    }

    /// The section defaults in effect at each position of `ordered` (Phase 5): one generic outline walk per field,
    /// heading values only, so a document's own override never leaks into the section defaults. The per-entry loop
    /// and the Note on the Text (L58) read the same cascade.
    ///
    /// - Parameters:
    ///   - ordered: The entries, in `sortOrder`.
    ///   - structuralRefs: Their outline references, in the same order.
    /// - Returns: One `SectionOverrides` per entry.
    private nonisolated static func sectionOverrides(ordered: [Entry],
                                                     structuralRefs: [CollectionOutline.StructuralRef]) -> [SectionOverrides] {
        let sectionDepths = CollectionOutline.sectionBodyDepthOverrides(structuralRefs)
        func headingValues<Value>(_ value: (Entry) -> Value?) -> [Value?] {
            ordered.map { $0.kind == .heading ? value($0) : nil }
        }
        let secHighlights = CollectionOutline.sectionOverrideValues(
            structuralRefs, headingValues: headingValues { $0.applyHighlightsOverride })
        let secNotes = CollectionOutline.sectionOverrideValues(
            structuralRefs, headingValues: headingValues { $0.includeNotesOverride })
        let secSourceNote = CollectionOutline.sectionOverrideValues(
            structuralRefs, headingValues: headingValues { $0.includeSourceNoteOverride })
        let secFootnotes = CollectionOutline.sectionOverrideValues(
            structuralRefs, headingValues: headingValues { $0.includeFootnotesOverride })
        // The heading goes with its prompt, so that an export can say which section's prompt is gone (L174).
        let secPrompt = CollectionOutline.sectionOverrideValues(
            structuralRefs, headingValues: headingValues { heading in
                heading.summaryPromptIdOverride.map {
                    (id: $0, origin: CollectionSummaryPromptOrigin.section(sortOrder: heading.sortOrder,
                                                                           title: heading.text ?? ""))
                }
            })
        let secRelated = CollectionOutline.sectionOverrideValues(
            structuralRefs, headingValues: headingValues { $0.includeRelatedDocuments })
        // A section's headnote default (L43; J24): its own field, read on headings only.
        let secHeadnote = CollectionOutline.sectionOverrideValues(
            structuralRefs, headingValues: headingValues { $0.headnoteDefault })
        return ordered.indices.map { i in
            SectionOverrides(
                bodyDepth: sectionDepths[i],
                applyHighlights: secHighlights[i],
                includeNotes: secNotes[i],
                includeSourceNote: secSourceNote[i],
                includeFootnotes: secFootnotes[i],
                summaryPromptId: secPrompt[i]?.id,
                summaryPromptOrigin: secPrompt[i]?.origin,
                includeRelatedDocuments: secRelated[i],
                includeHeadnote: secHeadnote[i])
        }
    }

    // MARK: - The Note on the Text (L58)

    /// Whether the collection has a Note on the Text's row, so that a batch reads the Note at all.
    private var hasNoteOnTheText: Bool {
        collection.entries.contains {
            $0.entryKind == .generated
                && $0.generatedBlockType == CollectionGeneratedBlockType.noteOnTheText.rawValue
        }
    }

    /// The Note on the Text's reading of `entries` (L58; the third review's J18), with this assembly's store answering
    /// who wrote each headnote that prints (`headnoteText`), and `passages` what each document at the selected passages
    /// depth prints (L46; ``passageResolutions(over:renderModels:bodyTexts:)``): see
    /// ``noteOnTheText(over:collection:options:headnote:passages:)``.
    func noteOnTheText(over entries: [Entry], options: CollectionExportOptions,
                       passages: [String: CollectionSelectedPassages.Resolution] = [:]) -> CollectionNoteOnTheText {
        Self.noteOnTheText(over: entries, collection: collection, options: options, headnote: { ref, promptId in
            headnoteText(volumeId: ref.volumeId, documentId: ref.documentId,
                         summaryId: ref.headnoteSummaryId, preferredPromptId: promptId)
                .map { headnoteWriter($0.authorship, storedName: $0.writerName) }
        }, passages: { passages[Self.passageKey($0)] })
    }

    /// The key a document entry's resolution at the selected passages depth is kept by: its place and its document, since
    /// one document entered twice can choose its passages twice.
    nonisolated static func passageKey(_ entry: Entry) -> String {
        "\(entry.sortOrder)/\(entry.volumeId)/\(entry.documentId)"
    }

    /// What each document entry of `entries` at the selected passages depth prints (L46), keyed by ``passageKey(_:)``: for
    /// the Note on the Text, which reads the whole collection. A document the batch loaded is read from its model; one it
    /// did not, past a preview's cap, is parsed here, as the export parses it, so that the preview's Note is the export's.
    /// Only a collection with a Note's row asks, and only documents at this depth are read.
    ///
    /// - Parameters:
    ///   - entries: The entries the Note reads.
    ///   - renderModels: The batch's models, keyed `"volumeId/documentId"`.
    ///   - bodyTexts: The batch's indexed texts, keyed the same way.
    /// - Returns: Each such entry's resolution.
    private func passageResolutions(over entries: [Entry], renderModels: [String: FRUSDocumentRenderModel],
                                    bodyTexts: [String: String]) async -> [String: CollectionSelectedPassages.Resolution] {
        var resolutions: [String: CollectionSelectedPassages.Resolution] = [:]
        for ref in Self.entries(atDepth: .selectedPassages, in: entries, collection: collection) {
            if Task.isCancelled { break }
            let key = "\(ref.volumeId)/\(ref.documentId)"
            var model = renderModels[key]
            var printed: String?
            if model == nil, let ast = await source.documentAST(volumeId: ref.volumeId, documentId: ref.documentId) {
                var converter = ASTToRenderNodeConverter(volumeId: ref.volumeId)
                model = converter.convert(ast)
                printed = IndexingPipeline.extractBodyText(from: ast.nodes)
            }
            var body = bodyTexts[key]
            if body == nil { body = await indexedText(of: ref, orPrinted: { printed }) }
            resolutions[Self.passageKey(ref)] = CollectionSelectedPassages.resolve(
                highlights: source.highlights(volumeId: ref.volumeId, documentId: ref.documentId),
                selectedHighlightIds: ref.selectedHighlightIds, imported: ref.importedPassages,
                model: model, bodyText: body).resolution
        }
        return resolutions
    }

    /// The text the index holds for a document entry, or `nil` where it holds none.
    ///
    /// The document's own file has the same text, so an index that can't be read is no loss where the file is here, and only
    /// where it isn't does the resolve stop for it (L210).
    ///
    /// - Parameters:
    ///   - ref: The document entry.
    ///   - printed: The text of its parsed file, where its volume is here.
    private func indexedText(of ref: Entry, orPrinted printed: () async -> String?) async -> String? {
        guard let pipeline = source.indexingPipeline else { return nil }
        do {
            return try await pipeline.fetchDocumentBodyText(volumeId: ref.volumeId, documentId: ref.documentId)
        } catch {
            if let text = await printed() { return text }
            return await reads.answer("Reading a document’s text for a collection", else: nil) { throw error }
        }
    }

    /// The document entries of `entries` whose depth, through the cascade (`sectionOverrides`), is `depth`, in order.
    nonisolated static func entries(atDepth depth: CollectionBodyDepth, in entries: [Entry],
                                    collection: CollectionExport) -> [Entry] {
        let ordered = entries.sorted { $0.sortOrder < $1.sortOrder }
        let structuralRefs = ordered.map {
            CollectionOutline.StructuralRef(isHeading: $0.kind == .heading, level: $0.level,
                                            bodyDepthOverride: $0.bodyDepthOverride)
        }
        let sections = sectionOverrides(ordered: ordered, structuralRefs: structuralRefs)
        let defaultDepth = collection.defaultBodyDepth ?? CollectionBodyDepth.full.rawValue
        return ordered.indices.compactMap { i in
            let ref = ordered[i]
            guard ref.kind == .document, !ref.volumeId.isEmpty, !ref.documentId.isEmpty,
                  CollectionBodyDepth.resolve(entryOverride: ref.bodyDepthOverride, sectionOverride: sections[i].bodyDepth,
                                              collectionDefault: defaultDepth) == depth else { return nil }
            return ref
        }
    }

    /// The Note on the Text's reading of `entries` (L58; the third review's J18): each document as the cascade resolves
    /// it — its title and date line, its depth, its footnotes and source note, and who wrote the headnote it prints —
    /// numbered as the contents list numbers it, with the quoted passages, the collection's wording and whether it numbers
    /// its documents itself (L193). The per-entry
    /// loop and this read the same cascade (`sectionOverrides`), so what the Note says is what the documents print; the
    /// assembly answers `headnote` from its store as a document's headnote is resolved, and the collection's settings
    /// from the app's, for their line.
    ///
    /// - Parameters:
    ///   - entries: Every entry of the collection, in any order: a static collection's own, a smart one's results.
    ///   - collection: The collection's values, for its default body depth.
    ///   - options: The collection's options.
    ///   - headnote: Who wrote the headnote a document entry prints, under the prompt preferred for it (its own, its
    ///     section's, else the collection's); `nil` where none is stored. Asked only for a document whose headnote is on.
    ///   - passages: What a document entry at the selected passages depth prints (L46): how many of its passages print
    ///     and how many were not found; `nil` where the host has not read it, and the Note then names the document as one
    ///     given in selected passages and says nothing of what it leaves out. Asked only for a document at that depth.
    /// - Returns: The Note's reading.
    public static func noteOnTheText(
        over entries: [Entry], collection: CollectionExport, options: CollectionExportOptions,
        headnote: (_ entry: Entry, _ preferredPromptId: UUID?) -> CollectionHeadnoteWriter?,
        passages: (_ entry: Entry) -> CollectionSelectedPassages.Resolution? = { _ in nil }
    ) -> CollectionNoteOnTheText {
        let ordered = entries.sorted { $0.sortOrder < $1.sortOrder }
        let structuralRefs = ordered.map {
            CollectionOutline.StructuralRef(isHeading: $0.kind == .heading, level: $0.level,
                                            bodyDepthOverride: $0.bodyDepthOverride)
        }
        let sections = sectionOverrides(ordered: ordered, structuralRefs: structuralRefs)
        let defaultDepth = collection.defaultBodyDepth ?? CollectionBodyDepth.full.rawValue
        var documents: [CollectionNoteOnTheText.Document] = []
        var quotedPassages = 0
        for (i, ref) in ordered.enumerated() {
            switch ref.kind {
            case .excerpt:
                // An excerpt with no passage prints nothing (`excerptItem`), so it is not counted.
                if !(ref.text ?? "").isEmpty { quotedPassages += 1 }
            case .document:
                // A document entry with no ids prints nothing and takes no number (`resolveEntry`).
                guard !ref.volumeId.isEmpty, !ref.documentId.isEmpty else { continue }
                let section = sections[i]
                let title = ref.titleOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let dateLine = ref.dateLine?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let headnoteOn = ref.includeHeadnote ?? section.includeHeadnote ?? options.includeHeadnoteDefault
                let promptId = ref.summaryPromptIdOverride ?? section.summaryPromptId ?? options.summaryPromptId
                let writer = headnoteOn ? headnote(ref, promptId) : nil
                let depth = CollectionBodyDepth.resolve(entryOverride: ref.bodyDepthOverride,
                                                        sectionOverride: section.bodyDepth,
                                                        collectionDefault: defaultDepth)
                documents.append(CollectionNoteOnTheText.Document(
                    number: documents.count + 1,
                    hasTitle: !title.isEmpty,
                    hasDateLine: !dateLine.isEmpty,
                    bodyDepth: depth,
                    includesFootnotes: ref.includeFootnotesOverride ?? section.includeFootnotes
                        ?? options.includeFootnotes,
                    includesSourceNote: ref.includeSourceNoteOverride ?? section.includeSourceNote
                        ?? options.includeSourceNote,
                    headnote: writer,
                    passages: depth == .selectedPassages ? passages(ref) : nil))
            case .heading, .prose, .generated, .unrecognized:
                break
            }
        }
        return CollectionNoteOnTheText(documents: documents, quotedPassageCount: quotedPassages,
                                       wording: options.wording, numbersDocuments: options.numbersDocuments)
    }

    // MARK: - The collection's own numbers (L193)

    /// The collection's own numbers for its documents (L193; ``CollectionDocumentNumbering``), where its options ask for
    /// them: each document entry of `entries` in order, by the rule the export's plan counts them by, so that a list and a
    /// document's head give one number. A document entered twice has two, which the membership the blocks list
    /// (``documentRefs(in:)``) has already made one, so the entries are read here and not that. An entry with no ids prints
    /// nothing and takes no number (`resolveEntry`).
    ///
    /// - Parameters:
    ///   - entries: Every entry of the collection, in any order: a static collection's own, a smart one's results, never a
    ///     capped preview's prefix.
    ///   - options: The collection's options.
    /// - Returns: The numbers, or `nil` where the collection doesn't number its documents.
    static func documentNumbering(over entries: [Entry], options: CollectionExportOptions) -> CollectionDocumentNumbering? {
        guard options.numbersDocuments else { return nil }
        return CollectionDocumentNumbering(
            documents: entries.sorted { $0.sortOrder < $1.sortOrder }
                .filter { $0.kind == .document && !$0.volumeId.isEmpty && !$0.documentId.isEmpty }
                .map { (volumeId: $0.volumeId, documentId: $0.documentId) },
            wording: options.wording)
    }

    // MARK: - What each document prints (L52)

    /// Whether the collection has an *Abbreviations & Terms* row, so that a batch reads what each document prints.
    private var hasAbbreviations: Bool {
        collection.entries.contains {
            $0.entryKind == .generated
                && $0.generatedBlockType == CollectionGeneratedBlockType.abbreviations.rawValue
        }
    }

    /// The parts of each document of `entries` its settings print (L52; decision 188), keyed `"volumeId/documentId"`:
    /// its depth, its opening, its footnotes and its source note through the cascade the per-entry loop reads
    /// (`sectionOverrides`), by the plan's rule (`CollectionDocumentPlan.printedParts`). A document entered twice prints
    /// what either entry prints. *Abbreviations & Terms* lists a term for a document where a part that links it prints.
    ///
    /// - Parameters:
    ///   - entries: Every entry of the collection, in any order: a static collection's own, a smart one's results.
    ///   - collection: The collection's values, for its default body depth.
    ///   - options: The collection's options.
    /// - Returns: Each document's printed parts.
    public static func printedParts(over entries: [Entry], collection: CollectionExport,
                                    options: CollectionExportOptions) -> [String: TermMentionParts] {
        let ordered = entries.sorted { $0.sortOrder < $1.sortOrder }
        let structuralRefs = ordered.map {
            CollectionOutline.StructuralRef(isHeading: $0.kind == .heading, level: $0.level,
                                            bodyDepthOverride: $0.bodyDepthOverride)
        }
        let sections = sectionOverrides(ordered: ordered, structuralRefs: structuralRefs)
        let defaultDepth = collection.defaultBodyDepth ?? CollectionBodyDepth.full.rawValue
        var printed: [String: TermMentionParts] = [:]
        for (i, ref) in ordered.enumerated() where ref.kind == .document {
            guard !ref.volumeId.isEmpty, !ref.documentId.isEmpty else { continue }
            let section = sections[i]
            let titled = !(ref.titleOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "").isEmpty
            let opening: CollectionDocumentPlan.Opening = titled ? .title
                : (options.volumeHeadingLeads ? .volumeHeading : .citation)
            let parts = CollectionDocumentPlan.printedParts(
                bodyDepth: CollectionBodyDepth.resolve(entryOverride: ref.bodyDepthOverride,
                                                       sectionOverride: section.bodyDepth,
                                                       collectionDefault: defaultDepth),
                opening: opening,
                includesFootnotes: ref.includeFootnotesOverride ?? section.includeFootnotes ?? options.includeFootnotes,
                includesSourceNote: ref.includeSourceNoteOverride ?? section.includeSourceNote
                    ?? options.includeSourceNote)
            printed["\(ref.volumeId)/\(ref.documentId)", default: []].formUnion(parts)
        }
        return printed
    }

    /// Who wrote a headnote, by name (L58; decision 194): the name it was stamped with, else the collection's author
    /// line, which serves as the compiler's name (decision 234).
    private func headnoteWriter(_ authorship: SummaryAuthorship, storedName: String?) -> CollectionHeadnoteWriter {
        CollectionHeadnoteWriter(authorship: authorship, storedName: storedName, authorLine: collection.authorLine)
    }

    // MARK: - Entry

    /// How a resolved document's research-note texts are determined.
    enum NoteResolution: Sendable {
        /// Static entries: the entry's own selection — `selectedNoteIds`, falling back to
        /// the legacy single `researchNoteId` link.
        case entrySelection(selectedNoteIds: [UUID], legacyNoteId: UUID?)
        /// Synthetic smart-collection entries carry no selection: every research note
        /// attached to the document travels (the pre-unification smart Zotero behavior).
        case allDocumentNotes
    }

    /// Value snapshot of one entry — real (a collection entry's values) or synthetic (smart search
    /// result) — fed to the shared per-entry pipeline.
    public struct Entry: Sendable {
        /// The entry's id, which its row in the outline has; `nil` for a search result of a smart collection's, which no
        /// entry holds (L191).
        public let id: UUID?
        /// The entry kind (document/heading/prose/excerpt/generated/unrecognized).
        public let kind: CollectionEntryKind
        /// The FRUS document identifier; empty for heading/prose entries.
        public let documentId: String
        /// The containing volume identifier; empty for heading/prose entries.
        public let volumeId: String
        /// Position within the collection (ascending).
        public let sortOrder: Int
        /// Heading title text (`.heading` entries), or an excerpt's frozen passage.
        public let text: String?
        /// Heading nesting level (`.heading` entries only; raw model value — clamped by
        /// `CollectionOutline` during resolution, never trusted directly).
        public let level: Int
        /// A prose block's paragraphs (`.prose` entries only), decoded by the host from the
        /// block's rich text when it snapshots the entry.
        public let proseParagraphs: [[ProseFormattedSpan]]?
        /// The entry's own body-depth override raw value, if any.
        public let bodyDepthOverride: String?
        /// The entry's per-document title override (M3, D4; document entries only; `nil`
        /// on smart refs). Drives both the ToC label and the export heading.
        public let titleOverride: String?
        /// Per-entry headnote opt-in (`nil` = Default = inherit the collection default). Resolved
        /// against `CollectionExportOptions.includeHeadnoteDefault` at pack time (Composer redesign).
        public let includeHeadnote: Bool?
        /// The chosen summary's id for the headnote; `nil` = fallback pick.
        public let headnoteSummaryId: UUID?
        /// The source highlight's colour raw value (`.excerpt` entries only, Phase 5).
        public let excerptColorTag: String?
        /// The apparatus block type raw value (`.generated` entries only, Phase 6).
        public let generatedBlockType: String?
        /// Per-entry highlight override (Phase 5; `nil` = inherit; section default on
        /// headings).
        public let applyHighlightsOverride: Bool?
        /// Per-entry research-notes override (Phase 5; `nil` = inherit).
        public let includeNotesOverride: Bool?
        /// Per-entry source-note override (Phase 5; `nil` = inherit).
        public let includeSourceNoteOverride: Bool?
        /// Per-entry footnote override (Phase 5; `nil` = inherit).
        public let includeFootnotesOverride: Bool?
        /// Per-entry summary-prompt override (Phase 5; `nil` = inherit).
        public let summaryPromptIdOverride: UUID?
        /// The highlights to include when highlights apply (A8; empty = all).
        public let selectedHighlightIds: [UUID]
        /// Per-entry related-documents opt-in (A10; `nil` = inherit, ultimately the collection's See also, L43).
        public let includeRelatedDocuments: Bool?
        /// The author's date line under the entry's title (L43; decision 163; document entries only).
        public let dateLine: String?
        /// A heading's headnote default for its section (L43; J24; `nil` = follow the enclosing section, else the
        /// collection). Read on headings only.
        public let headnoteDefault: Bool?
        /// The passages a collection file brought for this document (L46; the owner's answer 8), which its entry keeps in
        /// `text` (`CollectionSelectedPassages.importedPassages(inEntryText:)`); `nil` where it keeps none, and on every
        /// kind but a document.
        public let importedPassages: [CollectionSelectedPassages.Passage]?
        /// How research-note texts are resolved for this entry.
        let noteResolution: NoteResolution

        /// Snapshots a collection entry from its values. A prose block's paragraphs are the host's,
        /// decoded from the entry's rich text (or its plain text) as the app's exporters read it;
        /// they are ignored on every other kind.
        ///
        /// - Parameters:
        ///   - entry: The entry's values, as the research data export records them.
        ///   - proseParagraphs: A `.prose` entry's paragraphs; `nil` on every other kind.
        public init(_ entry: CollectionEntryExport, proseParagraphs: [[ProseFormattedSpan]]?) {
            let kind = entry.entryKind
            id = entry.id
            self.kind = kind
            documentId = entry.documentId
            volumeId = entry.volumeId
            sortOrder = entry.sortOrder
            text = entry.text
            level = entry.level ?? 1
            self.proseParagraphs = kind == .prose ? proseParagraphs : nil
            bodyDepthOverride = entry.bodyDepthOverride
            titleOverride = entry.titleOverride
            includeHeadnote = entry.includeHeadnote
            headnoteSummaryId = entry.headnoteSummaryId
            excerptColorTag = kind == .excerpt ? entry.excerptColorTag : nil
            generatedBlockType = kind == .generated ? entry.generatedBlockType : nil
            applyHighlightsOverride = entry.applyHighlightsOverride
            includeNotesOverride = entry.includeNotesOverride
            includeSourceNoteOverride = entry.includeSourceNoteOverride
            includeFootnotesOverride = entry.includeFootnotesOverride
            summaryPromptIdOverride = entry.summaryPromptIdOverride
            selectedHighlightIds = entry.selectedHighlightIds ?? []
            includeRelatedDocuments = entry.includeRelatedDocuments
            dateLine = kind == .document ? entry.dateLine : nil
            headnoteDefault = kind == .heading ? entry.headnoteDefault : nil
            importedPassages = kind == .document
                ? CollectionSelectedPassages.importedPassages(inEntryText: entry.text) : nil
            noteResolution = .entrySelection(selectedNoteIds: entry.selectedNoteIds,
                                             legacyNoteId: entry.researchNoteId)
        }

        /// Synthesizes an entry for one smart-collection search result: always a
        /// `.document`, with no overrides and all-document note resolution — smart
        /// collections keep collection-level behavior by construction.
        public init(_ ref: SmartCollectionDocumentRef) {
            id = nil
            kind = .document
            documentId = ref.documentId
            volumeId = ref.volumeId
            sortOrder = ref.sortOrder
            text = nil
            level = 1
            proseParagraphs = nil
            bodyDepthOverride = nil
            titleOverride = nil
            includeHeadnote = nil
            headnoteSummaryId = nil
            excerptColorTag = nil
            generatedBlockType = nil
            applyHighlightsOverride = nil
            includeNotesOverride = nil
            includeSourceNoteOverride = nil
            includeFootnotesOverride = nil
            summaryPromptIdOverride = nil
            selectedHighlightIds = []
            includeRelatedDocuments = nil
            dateLine = nil
            headnoteDefault = nil
            importedPassages = nil
            noteResolution = .allDocumentNotes
        }

    }

    // MARK: - SectionOverrides

    /// The section-level defaults in effect at one position — each field the value of
    /// the nearest ancestor heading that sets it (`CollectionOutline`'s generic
    /// ancestor cascade, one walk per field), `nil` when no ancestor does. The per-entry
    /// resolution rule everywhere is `entry override ?? section value ?? collection
    /// default` — computed only in this assembly (Authoring Phase 5).
    struct SectionOverrides {
        /// Section body depth (the Phase 3c/4 cascade, unchanged).
        var bodyDepth: String? = nil
        /// Section highlight default (Phase 5).
        var applyHighlights: Bool? = nil
        /// Section research-notes default (Phase 5).
        var includeNotes: Bool? = nil
        /// Section source-note default (Phase 5).
        var includeSourceNote: Bool? = nil
        /// Section footnote default (Phase 5).
        var includeFootnotes: Bool? = nil
        /// Section summary-prompt default (Phase 5).
        var summaryPromptId: UUID? = nil
        /// The heading that sets it (L174).
        var summaryPromptOrigin: CollectionSummaryPromptOrigin? = nil
        /// Section related-documents default (A10, Phase 5).
        var includeRelatedDocuments: Bool? = nil
        /// Section headnote default (L43; J24), from the heading's own `headnoteDefault`.
        var includeHeadnote: Bool? = nil
    }

    // MARK: - BatchContext

    /// Per-resolve immutable inputs shared by every entry in one pass: composition
    /// options, manifest lookups, pre-loaded body texts and render models, editorial-note
    /// flags, the membership and the printed numbers. The notes are the assembly's.
    struct BatchContext {
        /// Composition options derived from the collection (highlights, footnote style,
        /// summary prompt). Used for resolution gating only — exporters receive the export
        /// sheet's own options, which add the format-dependent word-cloud gate.
        let options: CollectionExportOptions
        /// Manifest entries keyed by volume id, for citations and volume titles.
        let manifestMap: [String: VolumeManifestEntry]
        /// Formats every citation of the batch in the collection's style (L43; the design's §6): History at State
        /// unless the collection chose Chicago or Turabian.
        let formatter: any CitationFormatter
        /// The index's heading and dateline for every document the batch cites, keyed `"volumeId/documentId"`, which
        /// a Chicago or Turabian note names the document by (L43; `FRUSNoteHead`). Read from the index for every
        /// citation, so that one document is cited alike wherever it is cited, and a capped preview as its export.
        /// Empty in History at State, whose citation reads neither.
        let citationHeadings: [String: (header: String, dateline: String?)]
        /// Pre-loaded plain body texts keyed `"volumeId/documentId"`.
        let bodyTexts: [String: String]
        /// Pre-loaded render models keyed `"volumeId/documentId"`.
        let renderModels: [String: FRUSDocumentRenderModel]
        /// The one reading of each document's heading and dateline (L34), from the same parse as its
        /// render model, keyed `"volumeId/documentId"`.
        let readings: [String: DocumentHeadingReading]
        /// `true` per key for documents that are editorial notes (Zotero `extra` line).
        let editorialNoteFlags: [String: Bool]
        /// The collection's default body depth raw value (cascade fallback).
        let collectionDefaultBodyDepth: String
        /// The collection's document membership — `(volumeId, documentId)` in collection
        /// order, deduplicated — the A10 universe for the related-documents line (only
        /// cross-reference targets in this list ever appear on it).
        let collectionDocuments: [(volumeId: String, documentId: String)]
        /// The printed document numbers the index stores (`document_cache.document_number`),
        /// keyed `"volumeId/documentId"`, for every document this batch can cite — its document
        /// and excerpt entries and the whole membership (#1406). Read through
        /// `CitableDocumentNumber.resolve`, never directly.
        let documentNumbers: [String: String]
        /// The Note on the Text every row of that type prints (L58), read over the whole collection, never a capped
        /// preview's prefix; `nil` when the collection has no such row or the Note has nothing to say.
        let noteOnTheText: CollectionGeneratedBlock?
        /// What each of the collection's documents prints (L52; `printedParts(over:collection:options:)`), read over the
        /// whole collection as the Note is, keyed `"volumeId/documentId"`; empty when it has no *Abbreviations & Terms*.
        let printedParts: [String: TermMentionParts]
        /// The collection's own numbers for its documents (L193), read over the whole collection as the Note is; `nil` where
        /// it doesn't number them.
        let numbering: CollectionDocumentNumbering?
    }

    /// The ordered, deduplicated `(volumeId, documentId)` list of a batch's document
    /// entries — the related-documents membership for smart resolves, where the passed
    /// refs ARE the true membership. Static resolves use `collectionDocumentRefs()`
    /// instead: their refs may be a capped preview prefix of the real membership.
    private static func documentRefs(in refs: [Entry]) -> [(volumeId: String, documentId: String)] {
        var seen = Set<String>()
        return refs.sorted { $0.sortOrder < $1.sortOrder }
            .filter { $0.kind == .document && !$0.volumeId.isEmpty && !$0.documentId.isEmpty }
            .compactMap { ref in
                seen.insert("\(ref.volumeId)/\(ref.documentId)").inserted
                    ? (ref.volumeId, ref.documentId) : nil
            }
    }

    /// The ordered, deduplicated document membership of the collection — the
    /// related-documents membership for static resolves (full, capped-preview, and
    /// single-entry `resolveItem`), so every static pass agrees on the A10 universe
    /// regardless of how its entry list was capped.
    private func collectionDocumentRefs() -> [(volumeId: String, documentId: String)] {
        var seen = Set<String>()
        return collection.entries
            .sorted { $0.sortOrder < $1.sortOrder }
            .filter { $0.entryKind == .document && !$0.volumeId.isEmpty && !$0.documentId.isEmpty }
            .compactMap { entry in
                seen.insert("\(entry.volumeId)/\(entry.documentId)").inserted
                    ? (entry.volumeId, entry.documentId) : nil
            }
    }

    /// Pre-loads everything the per-entry pipeline needs for a batch of refs: body texts
    /// (the index's document cache first, the AST's extraction as the XML fallback), render
    /// models (converted from the data source's AST — see the type doc), editorial-note flags,
    /// and the manifest map.
    ///
    /// Cooperative cancellation: the per-document load loop — where each miss costs
    /// a SAX parse — stops early when the task is cancelled. The partially loaded context
    /// is safe (unloaded documents would merely resolve with empty bodies), and the
    /// throwing entry points surface `CancellationError` before any such result escapes.
    ///
    /// Figure images (#1516): each render model names its figures' images by this document's
    /// volume, so the exporters find them. Nothing is fetched here; an export that
    /// prints images asks for the ones it lacks once its items are resolved
    /// (`fetchAbsentFigureImages(printedBy:)`).
    ///
    /// - Parameter noteEntries: The entries the Note on the Text reads (L58), what each document prints is read over
    ///   (L52) and the documents are numbered over (L193): `nil`, a static collection's, reads every entry the collection
    ///   has; a smart collection passes its whole result set.
    private func loadBatchContext(
        for refs: [Entry],
        collectionDocuments: [(volumeId: String, documentId: String)],
        noteEntries: [Entry]? = nil
    ) async -> BatchContext {
        let manifest = source.manifestEntries
        let manifestMap = Dictionary(manifest.map { ($0.volumeId, $0) },
                                     uniquingKeysWith: { first, _ in first })

        var bodyTexts: [String: String] = [:]
        var renderModels: [String: FRUSDocumentRenderModel] = [:]
        var readings: [String: DocumentHeadingReading] = [:]

        let docRefs = refs.filter {
            $0.kind == .document && !$0.volumeId.isEmpty && !$0.documentId.isEmpty
        }
        for ref in docRefs {
            if Task.isCancelled { break }
            let key = "\(ref.volumeId)/\(ref.documentId)"

            // The index's document cache (fast) for the plain body text.
            if bodyTexts[key] == nil {
                bodyTexts[key] = await indexedText(of: ref) {
                    await source.documentAST(volumeId: ref.volumeId, documentId: ref.documentId)
                        .map { IndexingPipeline.extractBodyText(from: $0.nodes) }
                }
            }

            // One AST per document — the data source's cache hit, else a single parse — feeds both
            // the structured render model and the XML body-text fallback.
            if renderModels[key] == nil,
               let ast = await source.documentAST(volumeId: ref.volumeId, documentId: ref.documentId) {
                var converter = ASTToRenderNodeConverter(volumeId: ref.volumeId)
                renderModels[key] = converter.convert(ast)
                readings[key] = DocumentHeadingReading(documentNodes: ast.nodes)
                if bodyTexts[key] == nil {
                    bodyTexts[key] = IndexingPipeline.extractBodyText(from: ast.nodes)
                }
            }
        }

        // Editorial-note flags from the index, so collection-level Zotero items
        // carry the same "Editorial note" extra line as document-level exports.
        let editorialNoteFlags = await ZoteroJSONExporter.editorialNoteFlags(
            volumeIds: Set(docRefs.map(\.volumeId)), pipeline: source.indexingPipeline)

        // The printed numbers every citation in this batch names (#1406): the document entries,
        // the excerpts (their source line cites the excerpted document) and the membership (the
        // "See also:" line cites its members). One batched read; an unindexed document is absent
        // and falls back to its id where the id spells a number.
        var citable = refs
            .filter { ($0.kind == .document || $0.kind == .excerpt)
                && !$0.volumeId.isEmpty && !$0.documentId.isEmpty }
            .map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        citable += collectionDocuments
        let documentNumbers = await reads.answer("Reading the numbers of a collection’s documents", else: [:]) { [citable] in
            try await source.indexingPipeline?.documentNumbersByKey(citable) ?? [:]
        }

        // L43: the collection's style, and for a note the headings the citations name their documents by.
        let options = CollectionExportOptions(composing: collection)
        let citationHeadings = options.citationStyle == .historyAtState ? [:]
            : await reads.answer("Reading the headings of a collection’s documents", else: [:]) { [citable] in
                try await source.indexingPipeline?.documentHeadingsByKey(citable) ?? [:]
            }

        // L58: the Note on the Text, read once for the batch over the whole collection, where it has a row; with what each
        // document at the selected passages depth prints (L46), read over the same entries.
        let note: CollectionGeneratedBlock?
        if hasNoteOnTheText {
            let all = noteEntries ?? collection.entries.map { Entry($0, proseParagraphs: nil) }
            let passages = await passageResolutions(over: all, renderModels: renderModels, bodyTexts: bodyTexts)
            note = noteOnTheText(over: all, options: options, passages: passages)
                .block(title: CollectionGeneratedBlockType.noteOnTheText.displayName)
        } else {
            note = nil
        }
        // L52: what each document prints, read over the same entries, where a row of *Abbreviations & Terms* reads it.
        let printedParts = hasAbbreviations
            ? Self.printedParts(over: noteEntries ?? collection.entries.map { Entry($0, proseParagraphs: nil) },
                                collection: collection, options: options)
            : [:]
        // L193: the collection's own numbers for its documents, over the same entries.
        let numbering = options.numbersDocuments
            ? Self.documentNumbering(over: noteEntries ?? collection.entries.map { Entry($0, proseParagraphs: nil) },
                                     options: options)
            : nil

        return BatchContext(
            options: options,
            manifestMap: manifestMap,
            formatter: options.citationStyle.makeFormatter(),
            citationHeadings: citationHeadings,
            bodyTexts: bodyTexts,
            renderModels: renderModels,
            readings: readings,
            editorialNoteFlags: editorialNoteFlags,
            collectionDefaultBodyDepth: collection.defaultBodyDepth ?? CollectionBodyDepth.full.rawValue,
            collectionDocuments: collectionDocuments,
            documentNumbers: documentNumbers,
            noteOnTheText: note,
            printedParts: printedParts,
            numbering: numbering
        )
    }

    // MARK: - Per-entry pipeline

    /// Resolves one entry into its export item — the shared per-entry body used by both
    /// the batch loop and the incremental `resolveItem` API. A heading passes through as a
    /// structural item, and a prose entry as the spans the host decoded; document entries are
    /// fully resolved (citation, body, notes, highlights, source note, related documents, Zotero
    /// item) per the override cascade: entry override → `section` value → collection default.
    ///
    /// - Parameters:
    ///   - section: The section-level defaults in effect at this position (the outline
    ///     ancestor cascade's output — see `SectionOverrides`).
    ///   - headingLevel: The outline-resolved level emitted on `.heading` items
    ///     (already clamped/orphan-corrected by the caller via `CollectionOutline`).
    /// - Returns: `nil` for `.unrecognized` kinds (written by a newer app version — this
    ///   build cannot render them), for `.generated` entries whose block type this build
    ///   doesn't know (same newer-version guard), and for document entries with empty
    ///   ids (malformed sync payloads) — all skipped rather than emitted as junk items.
    private func resolveEntry(
        _ ref: Entry,
        section: SectionOverrides,
        headingLevel: Int,
        batch: BatchContext
    ) async -> CollectionExportItem? {
        switch ref.kind {
        case .heading:
            return .heading(ref.text ?? "", level: headingLevel)
        case .prose:
            return .prose(ref.proseParagraphs ?? [])
        case .excerpt:
            return excerptItem(for: ref, batch: batch)
        case .generated:
            // Generated apparatus (Phase 6): resolve the block from the collection's
            // resolved document membership via the single block-resolution seam,
            // fed by the assembled data source (index, rollup, archival indexes, store).
            // Read-only in both purposes — preview and export render identical blocks.
            // An unknown block type (a newer build's vocabulary) is skipped, mirroring
            // the `.unrecognized` kind guard: degraded, never corrupted.
            guard let raw = ref.generatedBlockType,
                  let blockType = CollectionGeneratedBlockType(rawValue: raw) else { return nil }
            // The Note on the Text is no list of the documents (L58; J18): the batch read it from the resolved
            // entries, and where it has nothing to say its row prints nothing.
            guard blockType.listsMembership else { return batch.noteOnTheText.map(CollectionExportItem.generated) }
            return await .generated(Self.worded(CollectionGeneratedBlocks.resolve(
                type: blockType, documents: batch.collectionDocuments,
                dataSource: AssembledBlockDataSource(assembly: self, batch: batch), locale: locale),
                options: batch.options))
        case .unrecognized:
            // Written by a newer app version — this build cannot render it.
            // Skip rather than emit a junk document item (Authoring Phase 1 guard).
            return nil
        case .document:
            break
        }
        // Defensive: a document entry without ids (e.g. malformed sync payload from a
        // future build) can produce nothing useful downstream.
        guard !ref.volumeId.isEmpty, !ref.documentId.isEmpty else { return nil }

        let manifestEntry = batch.manifestMap[ref.volumeId]
        let volMeta = manifestEntry.map { FRUSVolumeMetadata($0) }
        let key = "\(ref.volumeId)/\(ref.documentId)"
        // At the selected passages depth this becomes the cut (L46), below.
        var renderModel = batch.renderModels[key]

        // The one reading of the heading and the dateline (L34), from the document's parse: the heading
        // as the volume prints it, its calls left out (#1992) and through an editorial note's wrapper
        // (#2003), and the dateline from the top level, an opener or a closer (#1994). A document with no
        // parse reads none, as before.
        let reading = batch.readings[key]
        let header = reading?.printedHeading ?? ""
        let dateline = reading?.dateline

        // The volume's printed number (#1406) — `373a`, `ETA–1` — not the id's integer, which
        // `d373a` does not have.
        let docNum = CitableDocumentNumber.resolve(printed: batch.documentNumbers[key],
                                                   documentId: ref.documentId)
        let docMeta = FRUSDocumentMetadata(
            documentId: ref.documentId, documentNumber: docNum,
            header: header, dateline: dateline)
        // The citation, in the collection's style (L43): a note names the document by the index's heading and
        // dateline, as every other citation of it in the collection does, else by its parse's.
        let citation = volMeta.map {
            citationText(volumeId: ref.volumeId, documentId: ref.documentId, documentNumber: docNum,
                         volume: $0, batch: batch, parsedHeader: header, parsedDateline: dateline)
        } ?? "\(ref.volumeId)/\(ref.documentId)"
        // The short form a contents row names the document by (L49), since the export prints the citation above.
        let shortForm = shortCitation(volumeId: ref.volumeId, documentId: ref.documentId,
                                      printedNumber: batch.documentNumbers[key], batch: batch)
        let urlString = "https://history.state.gov/historicaldocuments/\(ref.volumeId)/\(ref.documentId)"
        let volumeTitle = manifestEntry?.displayTitle ?? ref.volumeId
        let bodyText = batch.bodyTexts[key] ?? ""

        // Resolve note texts per the entry's note-resolution mode.
        let resolvedNoteTexts: [String]
        switch ref.noteResolution {
        case .entrySelection(let selectedNoteIds, let legacyNoteId):
            // selectedNoteIds takes precedence over the legacy researchNoteId link.
            if !selectedNoteIds.isEmpty {
                resolvedNoteTexts = selectedNoteIds.compactMap { nid in
                    notes.first { $0.id == nid }?.bodyText
                }.filter { !$0.isEmpty }
            } else if let legacyNote = legacyNoteId.flatMap({ nid in
                notes.first { $0.id == nid }
            }) {
                // Un-migrated legacy single-note link: honored only while no multi-note
                // selection exists (write paths migrate legacy → array on first edit).
                resolvedNoteTexts = legacyNote.bodyText.isEmpty ? [] : [legacyNote.bodyText]
            } else {
                // D5: an empty selection with no legacy link means **all** of the
                // document's notes (mirroring `selectedHighlightIds` and `.allDocumentNotes`),
                // so future notes auto-flow in and enabling notes on an untouched entry
                // actually exports them. Populated only on the first inspector deselect.
                resolvedNoteTexts = notes
                    .filter { $0.documentId == ref.documentId && $0.volumeId == ref.volumeId }
                    .map(\.bodyText)
                    .filter { !$0.isEmpty }
            }
        case .allDocumentNotes:
            // Smart entries: every research note on the document travels, matching what
            // the pre-unification smart Zotero items carried.
            resolvedNoteTexts = notes
                .filter { $0.documentId == ref.documentId && $0.volumeId == ref.volumeId }
                .map(\.bodyText)
                .filter { !$0.isEmpty }
        }

        // Effective body depth cascade (Phase 3c): the entry's own override, else the
        // section override (nearest ancestor heading), else the collection default.
        // Drives per-document rendering and gates inline highlights.
        let effectiveDepth = CollectionBodyDepth.resolve(
            entryOverride: ref.bodyDepthOverride,
            sectionOverride: section.bodyDepth,
            collectionDefault: batch.collectionDefaultBodyDepth)

        // Phase 5 cascaded overrides: entry ?? section (nil = inherit the collection
        // default, which renderers read from `options`). The entry-or-section value —
        // not the fully-collapsed Bool — travels on the payload so renderers apply
        // `doc.x ?? options.x` and untouched documents keep collection behavior.
        let highlightsOverride = ref.applyHighlightsOverride ?? section.applyHighlights
        let notesOverride = ref.includeNotesOverride ?? section.includeNotes
        let sourceNoteOverride = ref.includeSourceNoteOverride ?? section.includeSourceNote
        let footnotesOverride = ref.includeFootnotesOverride ?? section.includeFootnotes
        let promptOverride = ref.summaryPromptIdOverride ?? section.summaryPromptId
        let promptOrigin: CollectionSummaryPromptOrigin = ref.summaryPromptIdOverride != nil
            ? .document : section.summaryPromptOrigin ?? .collection

        // Highlights (when highlights apply here and body is full). The entry's
        // selectedHighlightIds filter the set (A8): empty means all. A highlight's colour reads
        // its stored tag as `DocumentHighlight.color` does: yellow for a tag this build does not know.
        // At the selected passages depth (L46) the passages are the highlights chosen, else the file's, else all of them;
        // the document prints the cut of its model to them, and *Highlights in body* says only whether they are drawn in
        // their colours (the owner's answer 6). Where none prints, the document prints its heading only (answer 3).
        let resolvedHighlights: [ExportHighlight]
        var passages: CollectionSelectedPassages.Resolution? = nil
        if effectiveDepth == .selectedPassages {
            let (resolution, printed) = CollectionSelectedPassages.resolve(
                highlights: source.highlights(volumeId: ref.volumeId, documentId: ref.documentId),
                selectedHighlightIds: ref.selectedHighlightIds, imported: ref.importedPassages,
                model: renderModel, bodyText: batch.bodyTexts[key])
            passages = resolution
            if let model = renderModel, !printed.isEmpty {
                // The editors' marks of omission its volume prints, by the year it was published (L70), kept beside the
                // sign where the text left out held one.
                let marks = CollectionSelectedPassages.OmissionMarks(
                    volumePublishedIn: FRUSVolumeMetadata.firstYear(in: manifestEntry?.publicationDate))
                let cut = CollectionSelectedPassages.cut(model, passages: printed.map { $0.range }, marks: marks)
                renderModel = cut.model
                resolvedHighlights = (highlightsOverride ?? batch.options.applyHighlights)
                    ? cut.highlights(printed.map {
                        ExportHighlight(startOffset: $0.range.lowerBound, endOffset: $0.range.upperBound, color: $0.color)
                    })
                    : []
            } else {
                renderModel = nil
                resolvedHighlights = []
            }
        } else if (highlightsOverride ?? batch.options.applyHighlights) && effectiveDepth == .full {
            resolvedHighlights = source.highlights(volumeId: ref.volumeId, documentId: ref.documentId)
                .filter { ref.selectedHighlightIds.isEmpty
                    || ref.selectedHighlightIds.contains($0.id) }
                .map { ExportHighlight(startOffset: $0.startOffset,
                                      endOffset:   $0.endOffset,
                                      color:       HighlightColor(rawValue: $0.colorTag) ?? .yellow) }
        } else {
            resolvedHighlights = []
        }

        // Source note — resolved whenever the cascaded include-source-note flag is on
        // (Authoring Phase 5; the collection default previously gated on the legacy
        // tri-state's `.sourceNoteOnly`, which the nil-pair derivation reproduces).
        let resolvedSourceNote: String?
        if sourceNoteOverride ?? batch.options.includeSourceNote {
            let stored = await reads.answer("Reading a document’s source note for a collection", else: nil) {
                try await source.indexingPipeline?
                    .fetchDocumentSourceNote(volumeId: ref.volumeId, documentId: ref.documentId)
            }
            // An index made before the rule still holds words of the book's own as a note (L173).
            resolvedSourceNote = SourceNoteParser.sourceNote(stored, inVolume: ref.volumeId)
        } else {
            resolvedSourceNote = nil
        }

        // Headnote (Authoring Phase 5): a stored summary rendered above the
        // body. Stored summaries only — never generated, in either purpose; renderers
        // show a placeholder when the entry asked for one and none is stored. The
        // fallback pick prefers the entry's effective prompt.
        // Headnote resolves through the cascade: the entry's own opt-in, else its section's headnote default (L43;
        // the heading's own `headnoteDefault`, never its `includeHeadnote`, J24), else the collection default.
        let effectiveHeadnote = ref.includeHeadnote ?? section.includeHeadnote ?? batch.options.includeHeadnoteDefault
        let resolvedHeadnotePair = effectiveHeadnote
            ? headnoteText(volumeId: ref.volumeId, documentId: ref.documentId,
                           summaryId: ref.headnoteSummaryId,
                           preferredPromptId: promptOverride ?? batch.options.summaryPromptId)
            : nil
        let resolvedHeadnote = resolvedHeadnotePair?.text
        // A structured headnote prints as its fields; an edited one is plain text.
        let resolvedHeadnoteFormat = resolvedHeadnotePair?.format ?? .general
        // The headnote's provenance drives its export attribution (a user-edited/-written headnote
        // is not labeled AI). Absent a stored summary, .aiGenerated is inert (no attribution shows).
        let resolvedHeadnoteAuthorship = resolvedHeadnotePair?.authorship ?? .aiGenerated
        // Who wrote it, by name (L58; decision 194): the name it was stamped with, else the collection's author line.
        let resolvedHeadnoteWriter = resolvedHeadnotePair.map { headnoteWriter($0.authorship, storedName: $0.writerName) }

        // Related documents (A10): outbound cross-reference targets that are also in
        // this collection, rendered as a "See also:" citation line, each by its short form (L49), since the collection
        // prints the document cited. The entry's setting, else its section's, else the collection's See also (L43),
        // which is off unless set; empty when the host keeps no cross-references. By page (L51, candidate 10): where a
        // note cites a page and the index could not say which of its documents is meant, every document of the
        // collection on that page, the page after it (`relatedDocuments(references:selfVolumeId:selfDocumentId:collectionDocuments:)`).
        //
        // L68: the references are read once, for the line where it is on and for a document whose text prints, whose
        // cross-references to a printed page lead to the document the index settled each to (`settledPages`).
        let includesSeeAlso = ref.includeRelatedDocuments ?? section.includeRelatedDocuments
            ?? batch.options.includeRelatedDocumentsDefault
        var documentReferences: [CitedReference]?
        if includesSeeAlso || renderModel != nil {
            documentReferences = await reads.answer("Reading a document’s references for a collection", else: nil) {
                try await source.citedReferences(for: [(volumeId: ref.volumeId, documentId: ref.documentId)])
            }
        }
        let relatedCitations: [String]
        if includesSeeAlso, let references = documentReferences {
            let related = Self.relatedDocuments(
                references: references,
                selfVolumeId: ref.volumeId, selfDocumentId: ref.documentId,
                collectionDocuments: batch.collectionDocuments)
            relatedCitations = related.map {
                let short = shortCitation(volumeId: $0.volumeId, documentId: $0.documentId,
                                          printedNumber: batch.documentNumbers["\($0.volumeId)/\($0.documentId)"],
                                          batch: batch)
                let citation = $0.citedPage.map { Self.citedByPage(short, page: $0) } ?? short
                // Where the collection numbers its documents, by that number first (L193), as every list names it.
                return batch.numbering?.named(citation, volumeId: $0.volumeId, documentId: $0.documentId) ?? citation
            }
        } else {
            relatedCitations = []
        }
        var settledPages = renderModel == nil ? [:] : CollectionCrossReferences.settledPages(documentReferences ?? [])
        // L75: a page break a reference names by its id (`frus1943CairoTehran`'s charts) settles to the document the
        // index's `page_break_holders` says holds it, so the reference leads to that document's place where the collection
        // holds it; a break the host cannot read, or holds nothing, is left to its page on history.state.gov.
        if let renderModel, let pipeline = source.indexingPipeline {
            for target in CollectionCrossReferences.targets(in: renderModel) {
                guard case .pageAnchor(let volume, let anchor) = FRUSURLScheme.resolveCrossRefTarget(
                    target, volumeId: ref.volumeId) else { continue }
                let page = CollectionCrossReferences.Page(volumeId: volume ?? ref.volumeId, pageId: anchor)
                guard settledPages[page] == nil else { continue }
                do {
                    guard let holder = try await pipeline.holder(ofPageBreak: anchor, inVolume: page.volumeId) else { continue }
                    settledPages[page] = holder
                } catch {
                    FailureCause.note(error, "Reading which document holds a page break")
                }
            }
        }

        // Zotero JSON item (for ExportFormat.zoteroJSON)
        let zoteroItem: ZoteroJSONExporter.Item?
        if let volMeta {
            let year = FRUSVolumeMetadata.firstYear(in: volMeta.publicationDate).map(String.init) ?? "n.d."
            let tags = source.zoteroTags(volumeId: ref.volumeId, documentId: ref.documentId)
            zoteroItem = ZoteroJSONExporter.makeItem(
                document: docMeta,
                volume: volMeta,
                year: year,
                url: urlString,
                isEditorialNote: batch.editorialNoteFlags[key] ?? false,
                tags: tags,
                notes: resolvedNoteTexts
            )
        } else {
            zoteroItem = nil
        }

        return .document(CollectionExportDocument(
            documentId: ref.documentId,
            volumeId: ref.volumeId,
            sortOrder: ref.sortOrder,
            bodyDepth: effectiveDepth,
            title: "\(volumeTitle) — \(ref.documentId)",
            titleOverride: ref.titleOverride,
            dateLine: ref.dateLine,
            date: manifestEntry?.dateRange.earliest,
            bodyText: bodyText,
            noteTexts: resolvedNoteTexts,
            citation: citation,
            shortCitation: shortForm,
            historyStateGovURL: urlString,
            renderModel: renderModel,
            header: header,
            dateline: dateline,
            highlights: resolvedHighlights,
            sourceNoteText: resolvedSourceNote,
            includeHeadnote: effectiveHeadnote,
            headnoteText: resolvedHeadnote,
            headnoteFormat: resolvedHeadnoteFormat,
            headnoteAuthorship: resolvedHeadnoteAuthorship,
            headnoteWriter: resolvedHeadnoteWriter,
            applyHighlightsOverride: highlightsOverride,
            includeNotesOverride: notesOverride,
            includeFootnotesOverride: footnotesOverride,
            summaryPromptIdOverride: promptOverride,
            relatedDocumentCitations: relatedCitations,
            zoteroItem: zoteroItem,
            passages: passages,
            settledPages: settledPages,
            summaryPromptOrigin: promptOrigin
        ))
    }

    // MARK: - Related documents (A10)

    /// The A10 pure core: of a document's outbound cross-reference
    /// targets, keep only those **also in the collection**, returned in collection
    /// order, deduplicated, with the document itself excluded. `collectionDocuments`
    /// (ordered, deduped) is the single membership universe, so the line is bounded by
    /// the artifact's own contents — never the full cross-reference fan-out.
    ///
    /// - Parameters:
    ///   - outboundTargets: The targets of the document's outbound edges (any order,
    ///     duplicates allowed).
    ///   - selfVolumeId: The referencing document's volume id (self-references dropped).
    ///   - selfDocumentId: The referencing document's document id.
    ///   - collectionDocuments: The collection's document membership in collection order.
    /// - Returns: The in-collection targets, in collection order.
    public nonisolated static func relatedDocumentTargets(
        outboundTargets: [(volumeId: String, documentId: String)],
        selfVolumeId: String,
        selfDocumentId: String,
        collectionDocuments: [(volumeId: String, documentId: String)]
    ) -> [(volumeId: String, documentId: String)] {
        let selfKey = "\(selfVolumeId)/\(selfDocumentId)"
        let targetKeys = Set(outboundTargets.map { "\($0.volumeId)/\($0.documentId)" })
        return collectionDocuments.filter {
            let key = "\($0.volumeId)/\($0.documentId)"
            return key != selfKey && targetKeys.contains(key)
        }
    }

    /// A document the *See also* line names (A10; L51): one of the collection's, and the page the note cited it by,
    /// where the reference left its page open, which the line prints after it.
    public struct RelatedDocument: Sendable, Equatable {
        /// The document's volume.
        public let volumeId: String
        /// The document's id.
        public let documentId: String
        /// The page the note cited, where the reference did not settle the document; `nil` where it did.
        public let citedPage: Int?

        /// A related document as given.
        public init(volumeId: String, documentId: String, citedPage: Int? = nil) {
            self.volumeId = volumeId
            self.documentId = documentId
            self.citedPage = citedPage
        }
    }

    /// The *See also* line's documents, by page too (L51; the Collections design's candidate 10): of a document's
    /// references, the collection's documents they name, in collection order, the document itself excluded.
    ///
    /// - A reference that settles its document (it names it, or a page pass resolved the page to it alone or by the
    ///   note's number or day) names it, as ``relatedDocumentTargets(outboundTargets:selfVolumeId:selfDocumentId:collectionDocuments:)``
    ///   does.
    /// - A reference that leaves its page open names every document on that page (`CitedReference.documentsOnOpenPage`),
    ///   with the page: a page several documents share whose note names none of them (`first`), whose pick the line no
    ///   longer passes off as the editors' citation (decision 190); and a page the index left on its page ("ff.", an end
    ///   of a range across documents), which until L51 matched nothing.
    /// - A document named both ways is named as settled; one on two open pages, by the first in the index's order.
    ///
    /// - Parameters:
    ///   - references: The document's references, as the index resolved them.
    ///   - selfVolumeId: The referencing document's volume id (self-references dropped).
    ///   - selfDocumentId: The referencing document's document id.
    ///   - collectionDocuments: The collection's document membership in collection order.
    /// - Returns: The collection's documents the references name, in collection order.
    public nonisolated static func relatedDocuments(
        references: [CitedReference],
        selfVolumeId: String,
        selfDocumentId: String,
        collectionDocuments: [(volumeId: String, documentId: String)]
    ) -> [RelatedDocument] {
        let selfKey = "\(selfVolumeId)/\(selfDocumentId)"
        var settled: Set<String> = []
        var byPage: [String: Int] = [:]
        for reference in references {
            if let page = reference.openPage, let onPage = reference.documentsOnOpenPage {
                for documentId in onPage where byPage["\(reference.targetVolumeId)/\(documentId)"] == nil {
                    byPage["\(reference.targetVolumeId)/\(documentId)"] = page
                }
            } else {
                settled.insert("\(reference.targetVolumeId)/\(reference.targetDocumentId)")
            }
        }
        var seen: Set<String> = []
        return collectionDocuments.compactMap { document in
            let key = "\(document.volumeId)/\(document.documentId)"
            guard key != selfKey, seen.insert(key).inserted else { return nil }
            if settled.contains(key) { return RelatedDocument(volumeId: document.volumeId, documentId: document.documentId) }
            return byPage[key].map {
                RelatedDocument(volumeId: document.volumeId, documentId: document.documentId, citedPage: $0)
            }
        }
    }

    /// A *See also* citation of a document the note cited by its page (L51): its short form, then the page, "_FRUS_,
    /// 1946, vol. VI, doc. 660 (p. 931).", so the line says the editors cited the page, not the document.
    ///
    /// - Parameters:
    ///   - citation: The document's short form, ending in its period.
    ///   - page: The page the note cited.
    public nonisolated static func citedByPage(_ citation: String, page: Int) -> String {
        String(localized: "collection.seeAlso.byPage",
               defaultValue: "\(CitationPunctuation.withoutTerminalPeriod(citation)) (p. \(String(page))).")
    }

    /// Resolves an `.excerpt` entry into its export item (Authoring Phase 5): the frozen
    /// verbatim passage plus a source citation built through the exact citation path
    /// document items use (`manifestMap` + the batch's formatter, in the collection's style). No volume
    /// XML is touched — the passage was frozen at creation — so an excerpt renders fully
    /// even when its source volume isn't downloaded (in exports and the preview alike).
    ///
    /// - Returns: The `.excerpt` item, or `nil` when the entry carries no passage text
    ///   (a malformed sync payload — nothing to quote, so it is skipped defensively,
    ///   matching the empty-ids document guard).
    private func excerptItem(for ref: Entry, batch: BatchContext) -> CollectionExportItem? {
        guard let passage = ref.text, !passage.isEmpty else { return nil }
        let citation: String
        if !ref.volumeId.isEmpty, !ref.documentId.isEmpty {
            // The full citation (the owner's answer for L49): a passage's source line cites it in full.
            citation = fullCitation(volumeId: ref.volumeId, documentId: ref.documentId,
                                    printedNumber: batch.documentNumbers[
                                        "\(ref.volumeId)/\(ref.documentId)"],
                                    batch: batch)
        } else {
            // No provenance (defensive): renderers omit the source line for an
            // empty citation rather than printing a junk reference.
            citation = ""
        }
        return .excerpt(CollectionExportExcerpt(
            text: passage,
            documentId: ref.documentId,
            volumeId: ref.volumeId,
            citation: citation,
            colorTag: ref.excerptColorTag))
    }

    /// The full citation for a document reference, in the collection's style — the same
    /// manifest + formatter path document items use, without needing the volume XML: History at
    /// State reads only volume metadata and the document number, and a Chicago or Turabian note the
    /// index's heading and dateline as well (`citationText`, L43), which every citation of a document
    /// reads alike, so this IS the citation at the document's head.
    /// Shared by the excerpt source line and the generated-blocks data source's `citation`, which the Bibliography
    /// prints; falls back to `"volumeId/documentId"` when the manifest doesn't know the volume. Until L49 it was
    /// named `shortCitation`, and the "See also:" line read it too.
    ///
    /// `printedNumber` is what the index stores for the document (`batch.documentNumbers`, or the
    /// block's own `documentNumbers(for:)` read), resolved through `CitableDocumentNumber` (#1406).
    private func fullCitation(volumeId: String, documentId: String, printedNumber: String?,
                              batch: BatchContext) -> String {
        let docNum = CitableDocumentNumber.resolve(printed: printedNumber, documentId: documentId)
        return batch.manifestMap[volumeId]
            .map { citationText(volumeId: volumeId, documentId: documentId, documentNumber: docNum,
                                volume: FRUSVolumeMetadata($0), batch: batch) }
            ?? "\(volumeId)/\(documentId)"
    }

    /// The short form for a document reference (L49; `FRUSShortCitation`), "_FRUS_, 1946, vol. VI, doc. 475.", in the
    /// collection's style, its italics as the exporters read them: what the collection prints wherever it names one of
    /// its documents again, the "See also:" line, a contents row and the Chronology's rows (the owner's answer for
    /// L49, "Wherever a document repeats"). It reads the manifest's entry and the number alone, so a document's short
    /// form is the same in every place and in the preview as in an export. Falls back to `"volumeId/documentId"` when
    /// the manifest doesn't know the volume, as `fullCitation` does.
    ///
    /// `printedNumber` as for `fullCitation`.
    private func shortCitation(volumeId: String, documentId: String, printedNumber: String?,
                               batch: BatchContext) -> String {
        let docNum = CitableDocumentNumber.resolve(printed: printedNumber, documentId: documentId)
        return batch.manifestMap[volumeId]
            .map { CitationItalics.underscored(FRUSShortCitation($0).citation(documentNumber: docNum,
                                                                               in: batch.options.citationStyle)) }
            ?? "\(volumeId)/\(documentId)"
    }

    /// One citation of the batch, in the collection's style, its italics as the exporters read them (L43): the
    /// formatter's `*…*` made `_…_` (`CitationItalics`). A Chicago or Turabian note names the document by the
    /// index's heading and dateline (`BatchContext.citationHeadings`), the same for every citation of it, else by
    /// `parsedHeader` and `parsedDateline` where the caller has the document's parse and the index holds nothing.
    /// History at State reads neither.
    private func citationText(volumeId: String, documentId: String, documentNumber: String?,
                              volume: FRUSVolumeMetadata, batch: BatchContext,
                              parsedHeader: String = "", parsedDateline: String? = nil) -> String {
        let indexed = batch.citationHeadings["\(volumeId)/\(documentId)"]
        let metadata = FRUSDocumentMetadata(
            documentId: documentId, documentNumber: documentNumber,
            header: indexed?.header ?? parsedHeader, dateline: indexed.map { $0.dateline } ?? parsedDateline)
        return CitationItalics.underscored(batch.formatter.format(document: metadata, volume: volume))
    }

    /// `block` titled in the collection's own word for it (L43; `CollectionWording`), or as it was where the
    /// collection has none; its rows and its line of coverage (L50) as they were.
    nonisolated static func worded(_ block: CollectionGeneratedBlock,
                                   options: CollectionExportOptions) -> CollectionGeneratedBlock {
        guard let label = CollectionWording.Label(rawValue: block.type.rawValue),
              let word = options.wording.ownWord(for: label) else { return block }
        return CollectionGeneratedBlock(type: block.type, title: word, rows: block.rows, coverageLine: block.coverageLine)
    }

    // MARK: - Assembled generated-block data source (Phase 6)

    /// The `CollectionGeneratedBlockDataSource` every resolve hands the block resolvers: citations
    /// through the batch's own manifest/formatter path, the batch's printed numbers, and the data
    /// source's index (`document_dates`, `document_sources`), people rollup (`PersonMentionStore`),
    /// archival indexes (`ArchivalResolver`) and tags — all read-only, so blocks answer identically
    /// for `.preview` and `.export`. Every accessor degrades to empty when its backing service is
    /// unavailable (e.g. tests without a pipeline), which the blocks render as their localized
    /// "nothing to list" row. A service that is there and can't be read answers the same, and the
    /// assembly's record of it (``IndexReads``) stops the resolve before that row reaches anyone (L210).
    ///
    /// It conforms to the Archives Visit packet's refinement, ``TripPacketReferenceDataSource`` (L53; the third review's
    /// J35), whose one read, the documents' `external_citations`, *Archival Files Cited* lists: the query stays out of the
    /// blocks' own protocol, so every other source of it compiles as it did and lists no file.
    private struct AssembledBlockDataSource: TripPacketReferenceDataSource {
        /// The owning assembly — supplies the citation path, the notes and the data source.
        let assembly: CollectionContentAssembly
        /// The batch whose manifest map / formatter / numbers serve citations.
        let batch: BatchContext

        func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
            // The single citation path: what a note names a document by is the index's heading and dateline
            // for every citation of it (L43), so block rows match the document items' citations and capped
            // previews match exports by construction.
            assembly.fullCitation(volumeId: volumeId, documentId: documentId,
                                  printedNumber: printedNumber, batch: batch)
        }

        func shortCitation(volumeId: String, documentId: String, printedNumber: String?) -> String {
            // The short form the "See also:" line and a contents row print too (L49), so a document is named again
            // alike in every place.
            assembly.shortCitation(volumeId: volumeId, documentId: documentId,
                                   printedNumber: printedNumber, batch: batch)
        }

        /// Read from the batch rather than the index a second time: both block call sites resolve
        /// over `batch.collectionDocuments`, whose numbers `loadBatchContext` already fetched. A document the batch
        /// has no number for, which *Documents Cited, Not Included* names outside the collection (L51), is read from
        /// the index; an unindexed member is read again and found again absent.
        func documentNumbers(
            for documents: [(volumeId: String, documentId: String)]
        ) async -> [String: String] {
            let requested = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
            var numbers = batch.documentNumbers.filter { requested.contains($0.key) }
            let missing = documents.filter { numbers["\($0.volumeId)/\($0.documentId)"] == nil }
            if !missing.isEmpty, let pipeline = assembly.source.indexingPipeline {
                let read = await assembly.reads.answer("Reading the numbers of the documents a block names", else: [:]) {
                    try await pipeline.documentNumbersByKey(missing)
                }
                numbers.merge(read) { kept, _ in kept }
            }
            return numbers
        }

        /// The host's references (L51), for *Documents Cited, Not Included*; none where it keeps none.
        func citedReferences(for documents: [(volumeId: String, documentId: String)]) async -> [CitedReference] {
            await assembly.reads.answer("Reading the references of a collection’s documents", else: []) {
                try await assembly.source.citedReferences(for: documents) ?? []
            }
        }

        /// The documents' archival pointers (L53), for *Archival Files Cited*: the index's `external_citations`, read as
        /// the Archives Visit packet reads them (`TripPacketDataSource`), in reading order within each document; none
        /// before an index is open.
        func externalCitations(
            for documents: [(volumeId: String, documentId: String)]
        ) async -> [String: [ExternalCitation]] {
            guard let pipeline = assembly.source.indexingPipeline else { return [:] }
            return await assembly.reads.answer("Reading the archival files a collection’s documents cite", else: [:]) {
                try await pipeline.externalCitationsByKey(documents)
            }
        }

        /// Each document cited as the Bibliography cites the collection's own (L51): in the collection's style, its
        /// printed number from the index, and for a note its heading, read here since the batch read only the
        /// collection's; `"volumeId/documentId"` where the catalogue does not know the volume.
        func citations(ofDocumentsOutside documents: [(volumeId: String, documentId: String)]) async
            -> [String: String] {
            guard !documents.isEmpty else { return [:] }
            let numbers = await documentNumbers(for: documents)
            let headings = batch.options.citationStyle == .historyAtState ? [:]
                : await assembly.reads.answer("Reading the headings of the documents a block names", else: [:]) {
                    try await assembly.source.indexingPipeline?.documentHeadingsByKey(documents) ?? [:]
                }
            var citations: [String: String] = [:]
            for document in documents {
                let key = "\(document.volumeId)/\(document.documentId)"
                let number = CitableDocumentNumber.resolve(printed: numbers[key], documentId: document.documentId)
                citations[key] = batch.manifestMap[document.volumeId].map {
                    assembly.citationText(volumeId: document.volumeId, documentId: document.documentId,
                                          documentNumber: number, volume: FRUSVolumeMetadata($0), batch: batch,
                                          parsedHeader: headings[key]?.header ?? "",
                                          parsedDateline: headings[key]?.dateline)
                } ?? key
            }
            return citations
        }

        /// A volume by its short form in the collection's style (L49's `FRUSShortCitation.volume(in:)`), its italics as
        /// the exporters read them, which *Documents Cited, Not Included* names a page by (L51); the volume's id where
        /// the catalogue does not know it.
        func shortVolumeCitation(volumeId: String) -> String {
            batch.manifestMap[volumeId]
                .map { CitationItalics.underscored(FRUSShortCitation($0).volume(in: batch.options.citationStyle)) }
                ?? volumeId
        }

        /// A volume by its short form without the series' name, in the collection's style (L193;
        /// `FRUSShortCitation.volume(in:namesSeries:)`), which a list across volumes names it by; its id where the catalogue
        /// does not know it.
        func shortVolumeName(volumeId: String) -> String {
            batch.manifestMap[volumeId]
                .map { FRUSShortCitation($0).volume(in: batch.options.citationStyle, namesSeries: false) } ?? volumeId
        }

        /// The collection's own numbers for its documents (L193), where it has them.
        var documentNumbering: CollectionDocumentNumbering? { batch.numbering }

        /// The collection's style (L54), in whose words the Bibliography names a document under its volume.
        var citationStyle: CitationStyle { batch.options.citationStyle }

        /// A volume cited once, in the collection's style (L54; `CitationFormatter.formatVolume(_:)`), its italics as the
        /// exporters read them: the Bibliography's entry. `nil` where the catalogue does not know the volume.
        func volumeCitation(volumeId: String) -> String? {
            batch.manifestMap[volumeId].map { CitationItalics.underscored(batch.formatter.formatVolume(FRUSVolumeMetadata($0))) }
        }

        /// The pages each document is printed on (L54), as the host reads them.
        func printedPages(for documents: [(volumeId: String, documentId: String)]) async -> [String: ClosedRange<Int>] {
            await assembly.reads.answer("Reading the pages of a collection’s documents", else: [:]) {
                try await assembly.source.printedPages(for: documents)
            }
        }

        /// The host's archival indexes (L54), whose label tables and scans Sources & Archives reads.
        var archivalIndexes: ArchivalIndexes { assembly.source.archivalIndexes }

        /// The host's administrations (L54), which the Chronology heads its documents by.
        var administrations: [AdministrationProfile] { assembly.source.administrationProfiles?.administrations ?? [] }

        /// The host's list of the days the presidency changed (L168), which the Chronology places those days' documents by.
        var presidentialHandovers: PresidentialHandovers? { assembly.source.presidentialHandovers }

        /// What each document prints of the hour (L168), from its own `<date>`, since the index stores days alone: from the
        /// host's parse, which a document printed in full is read from too. None for a volume that isn't here.
        func printedDates(for documents: [(volumeId: String, documentId: String)]) async -> [String: PrintedDate] {
            var dates: [String: PrintedDate] = [:]
            for document in documents {
                guard let parsed = await assembly.source.documentAST(volumeId: document.volumeId,
                                                                      documentId: document.documentId) else { continue }
                dates["\(document.volumeId)/\(document.documentId)"] = IndexingPipeline.printedDate(from: parsed.nodes)
            }
            return dates
        }

        func dateMetadata(
            for documents: [(volumeId: String, documentId: String)]
        ) async -> [String: DocumentDateMetadata] {
            guard let pipeline = assembly.source.indexingPipeline else { return [:] }
            return await assembly.reads.answer("Reading the dates of a collection’s documents", else: [:]) {
                try await pipeline.dateMetadataByDocumentKey(documents)
            }
        }

        func documentSources(
            for documents: [(volumeId: String, documentId: String)]
        ) async -> [CollectionGeneratedBlocks.SourceRecord] {
            guard let pipeline = assembly.source.indexingPipeline else { return [] }
            let rows = await assembly.reads.answer("Reading the sources of a collection’s documents", else: [:]) {
                try await pipeline.documentSourcesByKey(documents)
            }
            return rows.values.map {
                CollectionGeneratedBlocks.SourceRecord(
                    volumeId: $0.volumeId, documentId: $0.documentId,
                    repository: $0.repository, recordGroup: $0.recordGroup,
                    lotFile: $0.lotFile, seriesName: $0.seriesName, rawText: $0.rawText,
                    citationEra: $0.citationEra, decimalClass: $0.decimalClass)
            }
        }

        // #372/N-5: a document citation resolves through its LOT and nothing else —
        // `documentResolution` does not take a record group, so this block can no longer
        // answer "740.00119 (Potsdam)/5-2446" with a link to the whole of RG 59. The record
        // group still appears in the row's label; only the hyperlink is withheld. The lot half
        // is central-files first, volume-sources second, over the indexes the host passed in.
        // See `ArchivalResolver`.
        //
        // `recordGroup` stays in the signature because `CollectionGeneratedBlocks` groups and
        // labels by it — it is simply not part of the resolution any more.
        func archivalResolution(recordGroup: String?, lotFile: String?)
            -> CollectionGeneratedBlocks.ArchivalLink? {
            ArchivalResolver.documentResolution(lotFile: lotFile, indexes: assembly.source.archivalIndexes)
                .map { CollectionGeneratedBlocks.ArchivalLink(title: $0.title,
                                                              urlString: $0.catalogURL) }
        }

        /// With the editors' id each document names the person by (L52), which a name's link on the web page leads to its
        /// row by (decision 202); a person named by two ids is two mentions of one identity, which the block counts once.
        func personMentions(
            for documents: [(volumeId: String, documentId: String)]
        ) async -> [CollectionGeneratedBlocks.PersonMention] {
            guard let store = assembly.source.personMentionStore else { return [] }
            let mentions = await assembly.reads.answer("Reading the people a collection’s documents name", else: []) {
                try await store.rollupMentionsWithRefs(forDocuments: documents)
            }
            return mentions.map {
                CollectionGeneratedBlocks.PersonMention(
                    identityKey: "r\($0.rollupId)", name: $0.canonicalName,
                    description: $0.description, role: $0.role,
                    volumeId: $0.volumeId, documentId: $0.documentId, ref: $0.personRef)
            }
        }

        /// The documents' linked terms (L52), from the People browser's store, which reads the index's `terms` and
        /// `term_mentions`; none where the host has no store, or the index is older than version 76.
        func linkedTerms(for documents: [(volumeId: String, documentId: String)]) async
            -> [CollectionGeneratedBlocks.TermMention] {
            guard let store = assembly.source.personMentionStore else { return [] }
            let linked = await assembly.reads.answer("Reading the terms a collection’s documents link", else: [:]) {
                try await store.termsLinked(inDocuments: documents)
            }
            return documents.flatMap { document in
                (linked["\(document.volumeId)/\(document.documentId)"] ?? []).map {
                    CollectionGeneratedBlocks.TermMention(
                        volumeId: document.volumeId, documentId: document.documentId, ref: $0.entry.ref,
                        term: $0.entry.term, definition: $0.entry.definition, parts: $0.parts)
                }
            }
        }

        /// What each document prints (L52), read once for the batch.
        func printedParts(for documents: [(volumeId: String, documentId: String)]) -> [String: TermMentionParts] {
            batch.printedParts
        }

        /// The host's annotations file (L50), for the blocks' line of coverage, read as the archival indexes are.
        var volumeAnnotations: VolumeAnnotationsIndex? { assembly.source.volumeAnnotations }

        func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] {
            let tags = assembly.source.userTags()
            guard !tags.isEmpty else { return [] }
            let assignments = assembly.source.tagAssignments()
                .map { (volumeId: $0.volumeId, documentId: $0.documentId, tagId: $0.tagId) }
            // The assembly already carries every research note — the same pool entry
            // note-links resolve against — so no second read is needed.
            let noteTags = assembly.notes
                .map { (volumeId: $0.volumeId, documentId: $0.documentId, tagIds: $0.userTagIds) }
            return tags.map { tag in
                let refs = CollectionGeneratedBlocks.tagDocumentRefs(
                    tagId: tag.id, noteTags: noteTags, assignments: assignments)
                return CollectionGeneratedBlocks.TagRecord(
                    name: tag.name,
                    documents: refs.map { (volumeId: $0.volumeId, documentId: $0.documentId) })
            }
        }
    }

    /// Resolves the stored summary text for a headnote, with its authorship and the format it was
    /// written in: the explicitly chosen `summaryId` when set (and non-empty), else the document's
    /// newest summary for `preferredPromptId` (the collection's prompt), else its newest non-empty
    /// stored summary (`SummaryRecency.headnoteFallback`, the order the document's rail shows them in).
    /// Returns `nil` when nothing is stored — headnote resolution **never** generates
    /// (renderers emit a placeholder note instead; see the type doc).
    private func headnoteText(
        volumeId: String,
        documentId: String,
        summaryId: UUID?,
        preferredPromptId: UUID?
    ) -> (text: String, authorship: SummaryAuthorship, format: ResponseFormat, writerName: String?)? {
        /// What a headnote prints, with the name its writer was stamped with (L58).
        func printed(_ summary: GeneratedSummaryExport) -> (text: String, authorship: SummaryAuthorship,
                                                            format: ResponseFormat, writerName: String?) {
            (summary.responseText, summary.authorship ?? .aiGenerated, summary.responseFormat, summary.writerName)
        }
        if let sid = summaryId {
            if let chosen = source.summary(id: sid), !chosen.responseText.isEmpty {
                return printed(chosen)
            }
            // The chosen summary no longer exists (deleted / not yet synced): fall
            // through to the stored-summary fallback rather than silently dropping
            // the requested headnote.
        }
        // Headnote drafts are out of the fallback (`headnoteSummaries` leaves them out): a draft is
        // a per-entry private summary reachable ONLY via its owning entry's explicit
        // `headnoteSummaryId` (handled above). Without this, a second entry for the same document
        // with no headnote of its own could fall back onto the first entry's private draft.
        let stored = source.headnoteSummaries(volumeId: volumeId, documentId: documentId)
            .filter { !$0.responseText.isEmpty }
        return SummaryRecency.headnoteFallback(stored, preferredPromptId: preferredPromptId,
                                               promptId: { $0.promptId }, recency: { $0.recency })
            .map(printed)
    }

    // MARK: - Summary phase

    /// Applies the summary phase to resolved items: for every document whose effective
    /// body depth is `.summaryOnly`, attaches summary text per the purpose — `.export`
    /// asks the data source to generate on demand (pre-extraction behavior, error-for-error),
    /// `.preview` attaches stored summaries only and leaves the rest `nil` for placeholder
    /// rendering.
    ///
    /// Documents are grouped by their **effective prompt** (the cascaded
    /// `summaryPromptIdOverride`, else the collection's `summaryPromptId` — Phase 5), so
    /// one collection can mix prompts; a collection with no overrides forms exactly one
    /// group under the collection prompt, reproducing the prior behavior including the
    /// `summaryPromptMissing` error when none is configured. A prompt the store no longer
    /// holds stops an export with `summaryPromptsNotFound`, once a document needs a summary
    /// written under it (L174), which says that none is configured too where a document has none (L191).
    public func applySummaryPhase(
        to items: [CollectionExportItem],
        purpose: Purpose
    ) async throws -> [CollectionExportItem] {
        let summaryDocs = items.documents.filter { $0.bodyDepth == .summaryOnly }
        guard !summaryDocs.isEmpty else { return items }

        /// The prompt that supplies this document's summary (cascade, else collection).
        func effectivePrompt(_ doc: CollectionExportDocument) -> UUID? {
            doc.summaryPromptIdOverride ?? collection.summaryPromptId
        }
        /// Summary lookup key: document identity + effective prompt, so the same
        /// document under two different prompts attaches two different summaries.
        func summaryKey(_ doc: CollectionExportDocument) -> String {
            "\(doc.volumeId)/\(doc.documentId)|\(effectivePrompt(doc)?.uuidString ?? "")"
        }

        var summaries: [String: GeneratedSummaryExport] = [:]
        switch purpose {
        case .export:
            // A prompt that's gone is said before anything is written (L174), and before Apple Intelligence is asked
            // about: where a summary is stored for every document that follows it, nothing needs it.
            let missing = CollectionMissingPrompts(
                needing: summaryDocs.filter { doc in
                    effectivePrompt(doc).map {
                        storedSummary(volumeId: doc.volumeId, documentId: doc.documentId, promptId: $0) == nil
                    } ?? true
                },
                collectionPromptId: collection.summaryPromptId, holds: source.holdsSummaryPrompt)
            guard missing.isEmpty else {
                // None chosen, where no other is gone, keeps the error a host has told it by since 1.0 (L191, #2373).
                throw missing.namesNoneGone ? CollectionResolveError.summaryPromptMissing : .summaryPromptsNotFound(missing)
            }
            // Deterministic group order (by prompt id) so progress and failures are stable.
            let groups = Dictionary(grouping: summaryDocs, by: { effectivePrompt($0) })
                .sorted { ($0.key?.uuidString ?? "") < ($1.key?.uuidString ?? "") }
            for (promptId, docs) in groups {
                guard let promptId else {
                    throw CollectionResolveError.summaryPromptMissing
                }
                // uniquingKeysWith: the same document may legitimately appear in a
                // collection more than once; the duplicate pairs are identical.
                let bodyTexts = Dictionary(
                    docs.map { ("\($0.volumeId)/\($0.documentId)", $0.bodyText) },
                    uniquingKeysWith: { first, _ in first })
                let generated = try await source.generateSummaries(for: docs, promptId: promptId,
                                                                   bodyTexts: bodyTexts)
                for (docKey, summary) in generated {
                    summaries["\(docKey)|\(promptId.uuidString)"] = summary
                }
            }
        case .preview:
            // Never generate: attach stored summaries where they exist; a summary-depth
            // document without one — or with no effective prompt — keeps a nil summary
            // (the preview renders a placeholder).
            for doc in summaryDocs {
                guard let promptId = effectivePrompt(doc) else { continue }
                let key = summaryKey(doc)
                if summaries[key] == nil,
                   let stored = storedSummary(volumeId: doc.volumeId, documentId: doc.documentId,
                                              promptId: promptId) {
                    summaries[key] = stored
                }
            }
        }

        return items.map { item in
            guard case .document(let doc) = item, doc.bodyDepth == .summaryOnly,
                  let summary = summaries[summaryKey(doc)] else { return item }
            return .document(doc.withSummary(summary.responseText, format: summary.responseFormat))
        }
    }

    /// Returns the stored summary for a document under `promptId`, or
    /// `nil` when none exists (or its text is empty). Never generates.
    private func storedSummary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? {
        guard let existing = source.summary(volumeId: volumeId, documentId: documentId, promptId: promptId),
              !existing.responseText.isEmpty else { return nil }
        return existing
    }

    // MARK: - Render Model Extraction Helpers

    /// Recursively extracts plain text from an array of `FRUSRenderNode` values.
    ///
    /// `nonisolated static` since #1371 so a test can pin the list branch below; it reads no
    /// assembly state.
    public nonisolated static func renderNodePlainText(_ nodes: [FRUSRenderNode]) -> String {
        nodes.map { renderNodePlainText($0) }.joined()
    }

    /// Recursively extracts plain text from a single `FRUSRenderNode`.
    public nonisolated static func renderNodePlainText(_ node: FRUSRenderNode) -> String {
        switch node {
        case .plainText(let s):
            return s
        case .boldText(let c), .italicText(let c), .smallCapsText(let c),
             .underlineText(let c), .termText(let c), .corrText(let c),
             .suppliedText(let c), .sicText(let c):
            return renderNodePlainText(c)
        case .heading(let c), .dateline(let c), .salutation(let c),
             .paragraph(let c), .attachmentHeading(let c), .printedMark(let c):
            return renderNodePlainText(c)
        case .letterOpener(let c), .letterCloser(let c),
             .editorialNoteBlock(let c), .titlePageBlock(let c):
            return renderNodePlainText(c)
        case .attachmentBlock(_, let c), .unknown(_, let c):
            return renderNodePlainText(c)
        case .persNameLink(_, let c, _), .glossLink(_, let c, _),
             .crossRefLink(_, _, _, _, let c):
            return renderNodePlainText(c)
        case .formulaText(let s):
            return s
        case .lineBreak, .elementSpace:
            // `.elementSpace` (#1516 fold-in): the space between two inline elements, so an
            // exported dateline reads "Washington, February 28, 1861" as the reader draws it.
            return " "
        case .footnoteMarker(_, _, _, let label):
            // #985: an unnumbered note contributes nothing to plain text. This walk reaches
            // document heads and datelines, where a head-nested source note previously emitted a
            // fabricated "[1]" into the exported title.
            return label.map { "[\($0)]" } ?? ""
        case .listBlock(_, let heading, let items, let trailing):
            // #1371: the printed text in order — heading, then each item after its label and any
            // other list child — as the reader draws it. Plain text, so no offset space to keep.
            // Defensive today: no document head or dateline in the corpus holds a list outside a
            // footnote (measured 0 at `550a8c5c5`), and a footnote's body is not walked here.
            let lead = { (parts: [ListLead]) -> [String] in
                parts.map { part in
                    switch part {
                    case .label(let c), .other(let c): return renderNodePlainText(c)
                    }
                }
            }
            let pieces = [heading.map { renderNodePlainText($0) } ?? ""]
                + items.flatMap { lead($0.lead) + [renderNodePlainText($0.children)] }
                + lead(trailing)
            return pieces.filter { !$0.isEmpty }.joined(separator: " ")
        case .tableBlock(let caption, let rows):
            let body = rows.map { row in row.map { renderNodePlainText($0.children) }.joined(separator: " | ") }
                .joined(separator: "\n")
            // #1495: the caption the volume printed, on a line of its own above the rows, as the
            // reader draws it. Defensive, as the list branch is: no document head or dateline in
            // the corpus holds a table outside a footnote (measured 0 at `550a8c5c5`).
            guard let caption else { return body }
            return renderNodePlainText(caption) + "\n" + body
        case .footnoteBody, .pageBreak, .figureBlock:
            return ""
        }
    }
}
