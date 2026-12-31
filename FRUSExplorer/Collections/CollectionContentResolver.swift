// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - CollectionContentResolver

// `CollectionResolveError` moved to FRUSCoreKit for FRUS Explorer Light (S18b), unchanged but public, with the
// assembly that throws it: `FRUSCoreKit/Collections/CollectionContentAssembly.swift`.

/// Resolves a `Collection` (static or smart) into the ordered `[CollectionExportItem]`
/// that exporters — and, from Phase 2b, the live preview — consume. This is the single
/// resolution pipeline for collection content: the export sheet keeps only UI and file
/// delivery, and every format (PDF/HTML/DOCX/Zotero/BibTeX) sees identical resolved items.
///
/// ## The assembly is FRUSCoreKit's
/// Since FRUS Explorer Light's S18b the resolution itself — which notes and highlights an entry
/// takes, the overrides cascaded through sections, body depth, headnotes, excerpts, the
/// related-documents line, the apparatus blocks, the Zotero items, the summary phase — is
/// `CollectionContentAssembly`, over values. This class keeps its API and builds one per resolve:
/// the collection and its entries as their values (`CollectionExport`, `CollectionContentAssembly.Entry`,
/// each prose block decoded by `CollectionProse.paragraphs(fromRTF:)`), the notes as
/// `ResearchNoteExport`, and itself as the `CollectionContentDataSource`, reading SwiftData through
/// `modelContext` and the library through `appState`. What the app's services do stays here: the
/// saved search's run (`smartRefs(for:)`), and the three things only an export does, the volumes'
/// download (`prepareVolumesForExport`), the figure images' fetch and Apple Intelligence's
/// summaries. A static export downloads its missing volumes before it reads the collection's values,
/// as it always read them after, and a smart collection's own entries are not read at all. See the
/// assembly's doc for the smart path, the purposes and cancellation.
///
/// ## Render-model cache
/// Parsed documents are served from the app-wide `DocumentASTCache` actor
/// (`appState.documentASTCache`), keyed `(volumeId, documentId)`, so repeated resolves in a
/// session skip the expensive SAX re-parse; cache misses parse once and store back. The AST —
/// not the converted render model — is cached deliberately: `DocumentASTCache` is already
/// invalidated on volume deletion/re-index by `FRUSExplorerApp`, and the resolver always runs
/// a fresh `ASTToRenderNodeConverter` over the cached AST, so a stale render model can never
/// be served. `ASTToRenderNodeConverter.renderingVersion(for:)` is *not* used for validation
/// here: that hash detects staleness across converter-version bumps (i.e. across app builds)
/// for *persisted* highlights, which cannot occur inside a purely in-memory, per-launch cache.
///
/// Version history:
///   1.0 — Session 2026-07-02 (Collections Authoring Phase 2a): extracted from
///          `ExportSheetView` (`resolveItems`, `resolveDocuments`, `resolveSmartDocuments`,
///          `resolveSummaries`, `prepareVolumes`, render-model helpers); smart path unified
///          with the static per-document pipeline; AST-cache-backed render models;
///          `purpose` gating; per-item incremental API for the Phase 2b preview
///   1.1 — Authoring Phase 2b (preview-review fixes): cooperative cancellation in the
///          per-document loops with `CancellationError` surfaced by the throwing entry
///          points; `smartRefs(for:)` exposed and `resolve(smartRefs:…)` added so the
///          preview can cap the smart result list *before* per-document resolution
///   1.2 — Authoring Phase 4: the flat `currentSectionDepth` tracking replaced with
///          `CollectionOutline.sectionBodyDepthOverrides` (nearest-*ancestor* heading by
///          level — behavior-identical for all-level-1 collections); `EntryRef` snapshots
///          the heading `level`, defensively clamped by the outline's resolution so a
///          synced out-of-range value degrades instead of corrupting
///   1.3 — Authoring Phase 4 (exporter frame): `.heading` items carry their
///          `CollectionOutline`-resolved level; a set collection introduction is emitted
///          as the leading `.prose` item by the two full-resolve entry points (reusing
///          the shared RTF prose path, so formatting survives every format and the
///          preview for free — an unset introduction adds nothing, keeping no-frame
///          collections byte-identical)
///   1.4 — Authoring Phase 5 (footnote pair + headnotes): the source note now resolves
///          whenever `effectiveIncludeSourceNote` (previously gated on the legacy
///          `footnoteStyle == .sourceNoteOnly` — the nil-pair derivation reproduces that
///          behavior exactly); document entries with `includeHeadnote` attach a stored
///          `GeneratedSummary` as `headnoteText` (the chosen `headnoteSummaryId`, else
///          the collection's prompt's summary, else any stored one). Headnote resolution
///          **never generates** — in either purpose — so a missing stored summary renders
///          a placeholder note (generation-on-demand stays exclusive to `.summaryOnly`
///          bodies, exactly as today; headnote generation-on-demand is out of scope)
///   1.5 — Authoring Phase 5 (excerpts): `.excerpt` entries resolve to
///          `CollectionExportItem.excerpt` — the frozen passage plus a citation built
///          through the same manifest + `HistoryAtStateCitationFormatter` path document
///          items use (no volume XML needed, so excerpts render fully even when the
///          source volume isn't downloaded). Per A9 the stored offsets/renderingVersion
///          are NOT read here — the frozen `text` is the rendering source of truth
///   1.6 — Authoring Phase 5 (overrides + related documents): the per-entry overrides
///          resolve HERE and only here — entry override → nearest ancestor heading's
///          (via `CollectionOutline.sectionOverrideValues`, the generic cascade) →
///          collection default. Highlights honor `selectedHighlightIds` (A8: empty =
///          all); the source-note fetch gates on the cascaded flag; footnote/notes/
///          highlight decisions travel to renderers as resolved payload overrides
///          (`doc.x ?? options.x`); the summary phase groups by each document's
///          effective prompt. `includeRelatedDocuments` (A10) computes the "See also:"
///          line from outbound `cross_references` edges whose targets are also in the
///          collection (in collection order, deduped, self excluded). Smart-collection
///          entries are synthesized with no overrides, so smart behavior is unchanged
///   1.7 — Authoring Phase 5 review fixes: static resolves compute the A10 membership
///          from the owning collection's full entry list (`collectionDocumentRefs`),
///          not the passed entries — the capped preview passes a prefix, which silently
///          dropped "See also:" targets past the cap that the export showed
///   1.8 — Authoring Phase 6 (generated apparatus): `.generated` entries resolve to
///          `CollectionExportItem.generated` via the `CollectionGeneratedBlocks` seam,
///          computed from the batch's `collectionDocuments` (the same resolved
///          membership the A10 line uses — the full static collection, or the smart
///          result set). Block resolution is read-only and purpose-independent, so
///          `.preview` and `.export` render identical blocks. An entry whose
///          `generatedBlockType` this build doesn't know resolves to `nil` (skipped —
///          degraded, never corrupted), mirroring the `.unrecognized` kind guard
///   1.9 — Authoring Phase 6 (blocks): `LiveGeneratedBlockDataSource` feeds the real
///          block resolvers — citations via the document items' own manifest/formatter
///          path, `document_dates` metadata, `document_sources` + the bundled NARA
///          resolution index, the People-browser rollup, and the notes/assignments tag
///          union. All read-only; every accessor degrades to empty (→ the blocks'
///          "nothing to list" row) when its backing service is unavailable
///   1.10 — Authoring Phase 6 review fixes: the smart path now resolves the collection's
///          `.generated` entries too — front-matter blocks before the smart items,
///          back-matter blocks after (per `defaultPosition`; smart documents come from
///          the search, so authored positions between them don't exist), fed the smart
///          result set as membership. `resolve(smartRefs:…)` gains `fullRefs` so the
///          capped preview computes blocks (and the A10 membership) from the FULL
///          result set, matching what the export shows. `fullCitation` deleted: the
///          history.state.gov formatter never reads header/dateline, so it was provably
///          byte-identical to `shortCitation` while paying a render-model walk per row
///   1.11 — #1406: every citation names the volume's printed number. The batch reads the
///          stored `document_number` for its documents, excerpts and membership in one query
///          (`BatchContext.documentNumbers`), and the document heading, the excerpt source line,
///          the "See also:" line and the blocks resolve it through `CitableDocumentNumber` —
///          `d373a` was cited with no number because only `d` + an integer had one
///   1.12 — #1465: an export leaves out every Section heading saved with no text, with documents under it or none,
///          and lifts each named heading under it a level (`CollectionOutline.exportLevels`); the preview keeps it,
///          and the HTML renderer prints it as "Untitled section". The Section defaults it sets still reach the
///          documents beneath it, because the cascades run over the whole outline
///   1.13 — #1516: each render model names its figures' images by its document's volume, and an export that prints
///          images — PDF, Word, HTML (`ExportFormat.printsFigureImages`) — fetches the ones not on the device once its
///          items are resolved, for the documents resolved at full body depth only. BibTeX, RIS and the Zotero send
///          fetch none; nor does the preview
///   1.14 — 2026-10-25 (FRUS Explorer Light, S18a): a prose block and the introduction resolve to the spans every
///          format renders (`CollectionProse.paragraphs(fromRTF:)`, the decoder each exporter called before), since the
///          exporters' payloads are FRUSCoreKit's and take spans, not RTF
///   1.15 — 2026-10-27 (FRUS Explorer Light, S18b): the assembly is FRUSCoreKit's `CollectionContentAssembly`, over the
///          collection's values and a `CollectionContentDataSource`, which this class implements with SwiftData and
///          `AppState`; every entry point keeps its signature and forwards. What the app's services do stays here, as
///          the data source's last four methods: the saved search's run and, for an export only, the volumes'
///          download, the figure images' fetch and Apple Intelligence's summaries; a static export still downloads
///          its volumes before the collection is read. `CollectionResolveError` moved with the assembly, the generated
///          blocks' live data source is the assembly's, and `ResolvePurpose` and `SmartDocumentRef` name the kit's
///          types
///   1.16 — 2026-10-31: the data source's `generateSummaries` answers with each summary's record, stored or
///          generated, so a structured summary's format reaches the exporters, which print its fields
///   1.17 — L14 (plan of record decision 124): an export's indexing of the volumes it needs starts through
///          `AppState.indexWorkInFlight`, so a run of the iOS background task waits for it
///   1.18 — L34 (R2b's finding): the data source's summary under a prompt is the newest stored
///          (`SummaryRecency`), where it was the first the store returned, the oldest
///   1.19 — L35 (#2018, decision 198): an export of summaries prints each one stored and asks Apple Intelligence, the
///          summarization service and the prompt only for a document with none, and where Apple Intelligence cannot
///          write it says how many and why (`CollectionSummaryExportError`); it checked Apple Intelligence first, and
///          ended "The export could not be rendered." with every summary stored. `exportTally` counts what an export
///          prints, for the export sheet's sentence (decision 192)
///   1.20 — L58: a summary's values carry its writer's name (L43's `writerName`), which a headnote's caption and
///          the Note on the Text name its writer by (decision 194)
///   1.21 — L51: the data source's `citedReferences(for:)`, the documents' references from the cross-reference store
///          with index version 76's page and resolution (decision 190), which *Documents Cited, Not Included* reads
///   1.22 — L84: `leadsWithIntroduction(_:)`, whether a resolve leads with the collection's introduction, which the
///          preview tells its renderer so that *Show Parts* marks it
///   1.23 — 2026-12-12: #2210 (L124) — a smart collection's search by person finds its person in the index as it stands
///   1.24 — L174 (the owner's answer 789): the data source says which summary prompts the store holds, and `exportTally`
///          which of those an export needs are gone
///   1.25 — L168: the data source's `presidentialHandovers`, the bundled list the Chronology places the documents of the
///          days two presidents share by
///   1.26 — L191 (#2426): ``resolveWithEntries(collection:entries:allNotes:purpose:)``, each item with the entry it was made
///          from, which the preview marks its headings and notes by
///   1.27 — 2026-12-30: L210 (the owner's answer 1069) — the data source's references and printed pages throw where the
///          index can't be read, and a collection with documents in it isn't resolved where the index wouldn't open. Either
///          way no file is made, and the preview says so
@MainActor
class CollectionContentResolver {

    // MARK: - ResolvePurpose

    /// What the resolved items are for, which gates the side-effecting phases of a resolve:
    /// FRUSCoreKit's `CollectionContentAssembly.Purpose` since FRUS Explorer Light's S18b.
    typealias ResolvePurpose = CollectionContentAssembly.Purpose

    // MARK: - SmartDocumentRef

    /// Lightweight document reference used for smart-collection resolution — one search
    /// result to resolve: FRUSCoreKit's `SmartCollectionDocumentRef` since FRUS Explorer Light's S18b.
    typealias SmartDocumentRef = SmartCollectionDocumentRef

    // MARK: - Dependencies

    /// Source of the shared services used during resolution: manifest store, indexing
    /// pipeline, download manager, AST cache, summarization service, and active project.
    private let appState: AppState

    /// SwiftData context for fetching highlights, prompts, stored summaries, saved
    /// searches, and Zotero tag/note lookups.
    private let modelContext: ModelContext

    /// Reports volume-preparation progress messages (nil clears). Driven only during
    /// `.export` resolves; the export sheet binds this to its `preparingMessage` state.
    private let onPreparingStatus: ((String?) -> Void)?

    /// Reports on-demand summary-generation progress messages (nil clears). Driven only
    /// during `.export` resolves; the export sheet binds this to its
    /// `summaryGeneratingMessage` state.
    private let onSummaryStatus: ((String?) -> Void)?

    /// Where an export's absent figure images are fetched through (#1516). The app's store; a
    /// test sets its own.
    var figureImages: FigureImageStore = .shared

    /// Whether Apple Intelligence can write a summary here: the system's answer, read when an export has a summary to
    /// write (#2018). A test sets its own, since a simulator's answer is its Mac's.
    var appleIntelligence: () -> AppleIntelligenceAvailability = { .forExport }

    /// Shown while an export fetches the figure images it lacks (`fetchAbsentFigureImages`).
    static var fetchingFiguresStatus: String {
        String(localized: "collection.export.status.fetchingFigures", defaultValue: "Fetching figure images…")
    }

    /// Creates a resolver bound to the app's shared services.
    ///
    /// - Parameters:
    ///   - appState: Provides the manifest store, indexing pipeline, download manager,
    ///     document AST cache, and summarization service.
    ///   - modelContext: SwiftData context for user-data lookups during resolution.
    ///   - onPreparingStatus: Optional volume-preparation progress callback (export only).
    ///   - onSummaryStatus: Optional summary-generation progress callback (export only).
    init(
        appState: AppState,
        modelContext: ModelContext,
        onPreparingStatus: ((String?) -> Void)? = nil,
        onSummaryStatus: ((String?) -> Void)? = nil
    ) {
        self.appState = appState
        self.modelContext = modelContext
        self.onPreparingStatus = onPreparingStatus
        self.onSummaryStatus = onSummaryStatus
    }

    // MARK: - Public API

    /// Resolves a collection's content into ordered export items: FRUSCoreKit's
    /// `CollectionContentAssembly.resolve(entries:introduction:purpose:printsFigureImages:)` over the
    /// collection's values, with this resolver as its data source.
    ///
    /// Smart collections (non-nil `savedSearchId`) execute their linked saved search
    /// (`smartRefs(for:)`) and resolve every result through the unified per-document pipeline.
    /// Static collections resolve their `entries`, preserving authored structure: headings and
    /// prose pass through, and the Phase 3c body-depth cascade (entry override → section override →
    /// collection default) applies per document.
    ///
    /// For `.export`, missing volumes are downloaded/indexed first (static collections only —
    /// smart results come from the index, so their volumes are present by construction) and
    /// `.summaryOnly` documents generate summaries on demand. For `.preview`, neither
    /// side-effecting phase runs.
    ///
    /// - Parameters:
    ///   - collection: The collection to resolve.
    ///   - entries: The collection's entries (ignored for smart collections).
    ///   - allNotes: All research notes, for resolving entry note links and (smart path)
    ///     per-document note attachment.
    ///   - purpose: Gates volume preparation and summary generation (see `ResolvePurpose`).
    ///   - printsFigureImages: Whether what the items are resolved for prints a figure's image
    ///     (#1516): `ExportFormat.printsFigureImages` — PDF, Word and HTML. Only then, and only
    ///     for `.export`, are the images that are not on the device fetched first. Default
    ///     `false`: BibTeX prints citations, and the preview must fetch nothing.
    /// - Returns: Ordered export items ready for any `CollectionExporter`.
    /// - Throws: `CollectionResolveError` for smart-resolution and summary-prompt failures and for an index that couldn't
    ///   be read (L210), `BrowserIndexingError.pipelineUnavailable` for one that wouldn't open,
    ///   `ExportError.renderingFailed` when on-demand summary generation is impossible,
    ///   `CancellationError` when the surrounding task was cancelled mid-resolve (v1.1).
    func resolve(
        collection: Collection,
        entries: [CollectionEntry],
        allNotes: [ResearchNote],
        purpose: ResolvePurpose,
        printsFigureImages: Bool = false
    ) async throws -> [CollectionExportItem] {
        try checkTheIndexOpened(for: entries)
        let volumesReady = await readyVolumes(of: collection, entries: entries, purpose: purpose)
        return try await assembly(for: collection, allNotes: allNotes, volumesReady: volumesReady)
            .resolve(entries: Self.entries(entries, of: collection), introduction: Self.introduction(of: collection),
                     purpose: purpose, printsFigureImages: printsFigureImages)
    }

    /// Resolves the collection as `resolve(collection:entries:allNotes:purpose:printsFigureImages:)` does, each item with the
    /// entry it was made from (L191): FRUSCoreKit's
    /// `CollectionContentAssembly.resolveWithEntries(entries:introduction:purpose:printsFigureImages:)`. The preview's, whose
    /// *Show Parts* leads from a heading or a note on the page to its row in Contents.
    ///
    /// - Parameters: See `resolve(collection:entries:allNotes:purpose:printsFigureImages:)`.
    /// - Returns: The items, in the page's order, each with its entry's id where an entry has made it.
    /// - Throws: As `resolve(collection:entries:allNotes:purpose:printsFigureImages:)`.
    func resolveWithEntries(
        collection: Collection,
        entries: [CollectionEntry],
        allNotes: [ResearchNote],
        purpose: ResolvePurpose
    ) async throws -> [CollectionResolvedItem] {
        try checkTheIndexOpened(for: entries)
        let volumesReady = await readyVolumes(of: collection, entries: entries, purpose: purpose)
        return try await assembly(for: collection, allNotes: allNotes, volumesReady: volumesReady)
            .resolveWithEntries(entries: Self.entries(entries, of: collection),
                                introduction: Self.introduction(of: collection), purpose: purpose)
    }

    /// Resolves a pre-fetched (and possibly capped) smart-reference list into export items,
    /// including the summary phase — the preview's smart path (v1.1): FRUSCoreKit's
    /// `CollectionContentAssembly.resolve(smartRefs:introduction:purpose:fullRefs:)`. The preview
    /// fetches the lightweight refs with `smartRefs(for:)`, caps them to its render limit, and only
    /// then pays per-document resolution here, so at most the cap is ever parsed.
    ///
    /// - Parameters:
    ///   - refs: The smart-collection document references to resolve, in order.
    ///   - collection: The owning collection (composition + default body depth).
    ///   - allNotes: All research notes, for per-document note attachment.
    ///   - purpose: Gates the summary phase (see `ResolvePurpose`).
    ///   - fullRefs: The *uncapped* result set, when `refs` is a capped prefix of it
    ///     (v1.10). Membership-wide computations — generated apparatus blocks and the
    ///     A10 related-documents universe — use this list, so a capped preview's blocks
    ///     match the export's. `nil` (default) means `refs` IS the full result set.
    /// - Returns: Ordered export items for exactly the given refs (plus the collection's
    ///   generated apparatus blocks).
    /// - Throws: `CancellationError` when the surrounding task was cancelled mid-resolve;
    ///   summary-phase errors for `.export`.
    func resolve(
        smartRefs refs: [SmartDocumentRef],
        collection: Collection,
        allNotes: [ResearchNote],
        purpose: ResolvePurpose,
        fullRefs: [SmartDocumentRef]? = nil
    ) async throws -> [CollectionExportItem] {
        try await assembly(for: collection, allNotes: allNotes)
            .resolve(smartRefs: refs, introduction: Self.introduction(of: collection), purpose: purpose,
                     fullRefs: fullRefs)
    }

    /// Documents-only resolution — for callers that need a flat document list and no
    /// summary phase (e.g. the Zotero RIS/Web-API send paths, which render citations and
    /// notes, never body content): FRUSCoreKit's `CollectionContentAssembly.resolveDocuments`.
    /// Headings and prose are dropped, and `.summaryOnly` depths pass through without triggering
    /// generation. No figure image is fetched (#1516): a citation prints none.
    ///
    /// - Parameters: See `resolve(collection:entries:allNotes:purpose:)`.
    /// - Returns: The resolved `.document` payloads, in collection order.
    /// - Throws: `CollectionResolveError` for smart-resolution failures, `CancellationError`
    ///   when the surrounding task was cancelled mid-resolve (v1.1).
    func resolveDocuments(
        collection: Collection,
        entries: [CollectionEntry],
        allNotes: [ResearchNote],
        purpose: ResolvePurpose
    ) async throws -> [CollectionExportDocument] {
        try checkTheIndexOpened(for: entries)
        let volumesReady = await readyVolumes(of: collection, entries: entries, purpose: purpose)
        return try await assembly(for: collection, allNotes: allNotes, volumesReady: volumesReady)
            .resolveDocuments(entries: Self.entries(entries, of: collection), purpose: purpose)
    }

    /// Resolves a single entry into its export item — the incremental API for the Phase 2b
    /// preview's refresh path: FRUSCoreKit's `CollectionContentAssembly.resolveItem`, which shares the
    /// per-entry pipeline with the batch resolve, so a re-resolved row is guaranteed to match what a
    /// full resolve would produce.
    ///
    /// This path is inherently preview-safe: it never downloads volumes and never generates
    /// summaries. A `.summaryOnly` document attaches a stored summary when one exists for
    /// the collection's prompt; otherwise `summaryText` stays `nil`.
    ///
    /// - Parameters:
    ///   - entry: The entry to resolve (document, heading, or prose).
    ///   - collection: The owning collection (composition + default body depth).
    ///   - allNotes: All research notes, for resolving the entry's note links.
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
    func resolveItem(
        _ entry: CollectionEntry,
        collection: Collection,
        allNotes: [ResearchNote],
        sectionBodyDepth: String? = nil,
        headingLevel: Int? = nil
    ) async -> CollectionExportItem? {
        await assembly(for: collection, allNotes: allNotes)
            .resolveItem(Self.entry(entry), sectionBodyDepth: sectionBodyDepth, headingLevel: headingLevel)
    }

    /// Resolves smart-collection references through the unified per-document pipeline, with the
    /// collection's generated apparatus blocks around them: FRUSCoreKit's
    /// `CollectionContentAssembly.resolveSmartItems`.
    ///
    /// Internal (not private) so tests can exercise the unified pipeline without standing
    /// up a live FTS5 search service.
    ///
    /// - Parameter fullRefs: The uncapped result set when `refs` is a capped prefix
    ///   (see `resolve(smartRefs:…)`); `nil` means `refs` is the full set.
    func resolveSmartItems(
        _ refs: [SmartDocumentRef],
        collection: Collection,
        allNotes: [ResearchNote],
        fullRefs: [SmartDocumentRef]? = nil
    ) async -> [CollectionExportItem] {
        await assembly(for: collection, allNotes: allNotes).resolveSmartItems(refs, fullRefs: fullRefs)
    }

    /// Executes a smart collection's linked saved search and returns one reference per
    /// result, in relevance order. Mirrors the pre-extraction smart export flow, including
    /// the full-result-set fetch (`SmartCollectionSnapshot.resultLimit`, not the default page), through
    /// FRUSCoreKit's `SmartCollectionSnapshot.documentRefs`.
    ///
    /// Internal (v1.1) so the live preview can fetch the *lightweight* result list, cap it
    /// to its render limit, and resolve only the capped refs via `resolve(smartRefs:…)` —
    /// the refs are cheap (an FTS5 query); per-document resolution is what parses XML. A full
    /// resolve of a smart collection asks for them here too, through the data source, so a test's
    /// override stands in for the search.
    ///
    /// - Parameter collection: The smart collection whose saved search to execute.
    /// - Returns: One reference per search result, `sortOrder` ascending.
    /// - Throws: `CollectionResolveError.searchServiceUnavailable` /
    ///   `.savedSearchMissing`, `.savedSearchTagDeleted` for a search that a deleted tag left with nothing (L174), or
    ///   ``CollectionSearchError`` for one that didn't run (row L198).
    func smartRefs(for collection: Collection) async throws -> [SmartDocumentRef] {
        guard let searchId = collection.savedSearchId else { return [] }
        guard let searchService = appState.searchService else {
            throw appState.whyNoSearchService
        }
        let descriptor = FetchDescriptor<SavedSearch>(
            predicate: #Predicate { $0.id == searchId }
        )
        guard let savedSearch = try? modelContext.fetch(descriptor).first else {
            throw CollectionResolveError.savedSearchMissing
        }
        // Resolve the full result set (not just the first page) — the default `search`
        // limit is `defaultPageSize` (20), which silently truncated smart-collection
        // exports. At a smart collection's own limit, through FRUSCoreKit's run (S18b).
        // Its person is found in the index as it stands, as Search finds them (#2210).
        let refs = try await SmartCollectionSnapshot.resultRefs(
            of: savedSearch.searchParameters.findingPerson(using: appState.personMentionStore),
            searchService: searchService)
        if refs.isEmpty, appState.filtersByDeletedTag(savedSearch.searchParameters.userTagIds, in: modelContext) {
            throw CollectionResolveError.savedSearchTagDeleted
        }
        return refs
    }

    /// The figure images `items` print, each once, in reading order: FRUSCoreKit's
    /// `CollectionContentAssembly.printedFigureImages(in:)` (#1516).
    nonisolated static func printedFigureImages(in items: [CollectionExportItem]) -> [FigureImageName] {
        CollectionContentAssembly.printedFigureImages(in: items)
    }

    /// Composition options derived from the collection's persisted settings, used to gate
    /// resolution work (highlights, source notes, summary prompt). The word-cloud flag is
    /// format-dependent and irrelevant to resolution; exporters receive the options the export
    /// sheet takes from `ExportFormat.exportOptions(for:)`, which applies that gate. The model's
    /// `init(composing:)` reads FRUSCoreKit's over the collection's values, which the assembly reads,
    /// so the two cannot differ.
    ///
    /// Internal (not private) so tests can assert the legacy `footnoteStyle` → Bool-pair
    /// mapping end-to-end without standing up a full resolve.
    func resolutionOptions(for collection: Collection) -> CollectionExportOptions {
        CollectionExportOptions(composing: collection)
    }

    /// The A10 pure core, internal for tests: FRUSCoreKit's
    /// `CollectionContentAssembly.relatedDocumentTargets`.
    nonisolated static func relatedDocumentTargets(
        outboundTargets: [(volumeId: String, documentId: String)],
        selfVolumeId: String,
        selfDocumentId: String,
        collectionDocuments: [(volumeId: String, documentId: String)]
    ) -> [(volumeId: String, documentId: String)] {
        CollectionContentAssembly.relatedDocumentTargets(
            outboundTargets: outboundTargets, selfVolumeId: selfVolumeId, selfDocumentId: selfDocumentId,
            collectionDocuments: collectionDocuments)
    }

    /// Recursively extracts plain text from an array of `FRUSRenderNode` values: FRUSCoreKit's
    /// `CollectionContentAssembly.renderNodePlainText`.
    ///
    /// `nonisolated static` since #1371 so a test can pin the list branch; it reads no
    /// resolver state.
    nonisolated static func renderNodePlainText(_ nodes: [FRUSRenderNode]) -> String {
        CollectionContentAssembly.renderNodePlainText(nodes)
    }

    /// Recursively extracts plain text from a single `FRUSRenderNode`: FRUSCoreKit's
    /// `CollectionContentAssembly.renderNodePlainText`.
    nonisolated static func renderNodePlainText(_ node: FRUSRenderNode) -> String {
        CollectionContentAssembly.renderNodePlainText(node)
    }

    /// Stops a resolve of `entries` where the app's index wouldn't open and there's a document among them (L210): its
    /// number, its date and its sources are all the index's, and the file said of each that there is none. An app that's
    /// still starting is asked again when its index opens, as before.
    private func checkTheIndexOpened(for entries: [CollectionEntry]) throws {
        if appState.searchIndexFailure != nil, entries.contains(where: { $0.entryKind == .document }) {
            throw BrowserIndexingError.pipelineUnavailable
        }
    }

    // MARK: - The values the assembly reads

    /// The assembly for one resolve of `collection`: its values with every entry, `allNotes` as
    /// their records, and this resolver, over `collection`, as the data source.
    ///
    /// - Parameter volumesReady: Whether this resolve already readied the volumes an export needs
    ///   (`readyVolumes(of:entries:purpose:)`), so the assembly's own ask has nothing left to do.
    private func assembly(for collection: Collection, allNotes: [ResearchNote],
                          volumesReady: Bool = false) -> CollectionContentAssembly {
        CollectionContentAssembly(
            collection: CollectionExport(collection),
            notes: allNotes.map(Self.noteValues),
            source: AppContentSource(resolver: self, collection: collection, volumesReady: volumesReady))
    }

    /// Readies a static collection's volumes for an export before anything of the collection is read:
    /// the volumes of its document entries, as the assembly would ask for them, downloaded and indexed
    /// where they are missing. The resolver always read the collection after this step, which can wait
    /// minutes, so an edit synced in meanwhile still reaches the export. Returns whether it ran; a
    /// preview and a smart collection ready nothing.
    private func readyVolumes(of collection: Collection, entries: [CollectionEntry],
                              purpose: ResolvePurpose) async -> Bool {
        guard collection.savedSearchId == nil, purpose == .export else { return false }
        // Document entries only: excerpts carry a real volumeId as provenance but render from their
        // frozen text (A9), so they never require the volume.
        await prepareVolumesForExport(Set(entries.filter { $0.entryKind == .document }.map(\.volumeId)))
        return true
    }

    /// The entries the assembly resolves: each one's values, for a static collection. A smart
    /// collection resolves its saved search's results and none of its own entries, so none is read,
    /// and no legacy prose blob of one is healed.
    private static func entries(_ entries: [CollectionEntry],
                                of collection: Collection) -> [CollectionContentAssembly.Entry] {
        collection.savedSearchId == nil ? entries.map(entry) : []
    }

    /// A collection entry as the assembly reads it: its values, and a prose block's paragraphs, decoded
    /// from its export RTF (which also heals a legacy Phase 3b blob in place — see `ProseRichText`).
    private static func entry(_ entry: CollectionEntry) -> CollectionContentAssembly.Entry {
        let paragraphs = entry.entryKind == .prose
            ? CollectionProse.paragraphs(fromRTF: ProseRichText.exportRTF(from: entry)) : nil
        return CollectionContentAssembly.Entry(CollectionEntryExport(entry), proseParagraphs: paragraphs)
    }

    /// The collection's introduction (Authoring Phase 4) as the paragraphs the assembly leads with:
    /// its RTF (`ProseRichText.exportRTF(richText:plainText:)`) decoded by `CollectionProse`, through
    /// the exact path every prose block takes, or `nil` when no introduction is set — so a collection
    /// without one resolves to exactly the pre-Phase-4 item list.
    private static func introduction(of collection: Collection) -> [[ProseFormattedSpan]]? {
        ProseRichText.exportRTF(richText: collection.introductionRichText,
                                plainText: collection.introductionText)
            .map { CollectionProse.paragraphs(fromRTF: $0) }
    }

    /// Whether a resolve of `collection` leads its items with its introduction (L84): whether it has one, by the rule
    /// the resolve itself reads (`introduction(of:)`). The preview tells its renderer, which marks that item as the
    /// collection's own part with *Show Parts*; nothing in the items tells it from a note block of the author's.
    static func leadsWithIntroduction(_ collection: Collection) -> Bool {
        introduction(of: collection) != nil
    }

    /// The fields of a research note the assembly reads: its identity, its document, its text and its
    /// tags (for the Thematic Index). The rest of the record is left empty.
    private static func noteValues(_ note: ResearchNote) -> ResearchNoteExport {
        ResearchNoteExport(id: note.id, documentId: note.documentId, volumeId: note.volumeId,
                           bodyText: note.bodyText, projectIds: [], userTagIds: note.userTagIds,
                           selectedSummaryIds: [], linkedHighlightIds: [])
    }

    // MARK: - The data source

    /// The app's `CollectionContentDataSource`: the library through `AppState` (the manifest store,
    /// the indexing pipeline, the AST cache over the download manager's volumes, the cross-reference
    /// and person-mention stores, the bundled archival indexes) and the researcher's store through the
    /// resolver's SwiftData context. Every read answers what the resolver read before the assembly
    /// moved into FRUSCoreKit, from the same fetch; the export steps forward to the resolver, so a test
    /// subclass's `smartRefs(for:)` and `prepareVolumesForExport(_:)` stand in for them.
    private struct AppContentSource: CollectionContentDataSource {
        /// The resolver whose services and context answer.
        let resolver: CollectionContentResolver
        /// The collection being resolved, whose saved search a smart resolve runs.
        let collection: Collection
        /// Whether the resolver readied this export's volumes before the collection was read.
        let volumesReady: Bool

        var manifestEntries: [VolumeManifestEntry] {
            resolver.appState.manifestStore.catalogueEntries
        }

        var indexingPipeline: IndexingPipeline? { resolver.appState.indexingPipeline }

        func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? {
            await resolver.cachedAST(volumeId: volumeId, documentId: documentId)
        }

        func crossReferenceTargets(volumeId: String, documentId: String) async throws
            -> [(volumeId: String, documentId: String)]? {
            guard let store = resolver.appState.crossReferenceStore else { return nil }
            return try await store.outboundEdges(forDocumentId: documentId, volumeId: volumeId)
                .map { (volumeId: $0.targetVolumeId, documentId: $0.targetDocumentId) }
        }

        /// The documents' references as the index resolved them (L51; decision 190), from the cross-reference store,
        /// with the page a page pass chose a document by and what a page left open names; `nil` before the store is
        /// open, as `crossReferenceTargets` answers.
        func citedReferences(for documents: [(volumeId: String, documentId: String)]) async throws -> [CitedReference]? {
            guard let store = resolver.appState.crossReferenceStore else { return nil }
            return try await store.citedReferences(forDocuments: documents)
        }

        var personMentionStore: PersonMentionStore? { resolver.appState.personMentionStore }

        /// The bundled archival indexes, with the class label tables and the scans Sources & Archives reads (L54).
        var archivalIndexes: ArchivalIndexes { .bundledForCollections }

        /// The bundled annotations file (L50), which the blocks' line of coverage reads.
        var volumeAnnotations: VolumeAnnotationsIndex? { VolumeAnnotationsStore.shared }

        /// The pages each document is printed on (L54), from the reader's page store, by volume; none before the index
        /// is open.
        func printedPages(for documents: [(volumeId: String, documentId: String)]) async throws
            -> [String: ClosedRange<Int>] {
            guard let store = resolver.appState.pageRangeStore else { return [:] }
            var pages: [String: ClosedRange<Int>] = [:]
            for (volumeId, members) in Dictionary(grouping: documents, by: \.volumeId) {
                let found = try await store.printedPages(forDocuments: members.map(\.documentId), inVolume: volumeId)
                for (documentId, range) in found { pages["\(volumeId)/\(documentId)"] = range }
            }
            return pages
        }

        /// The bundled administrations (L54), which the Chronology heads its documents by.
        var administrationProfiles: AdministrationProfilesIndex? { resolver.appState.administrationProfilesStore.index }

        /// The bundled list of the days the presidency changed (L168), which the Chronology places their documents by.
        var presidentialHandovers: PresidentialHandovers? { PresidentialHandoversStore.shared }

        func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] {
            let all = (try? resolver.modelContext.fetch(FetchDescriptor<DocumentHighlight>())) ?? []
            return all
                .filter { $0.volumeId == volumeId && $0.documentId == documentId }
                .map(Self.values)
        }

        func summary(id: UUID) -> GeneratedSummaryExport? {
            let descriptor = FetchDescriptor<GeneratedSummary>(
                predicate: #Predicate<GeneratedSummary> { $0.id == id }
            )
            return (try? resolver.modelContext.fetch(descriptor).first).map(Self.values)
        }

        func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] {
            // Capture scalars — #Predicate can't use struct fields.
            let vid = volumeId
            let did = documentId
            let descriptor = FetchDescriptor<GeneratedSummary>(
                predicate: #Predicate<GeneratedSummary> { s in
                    s.volumeId == vid && s.documentId == did && s.isHeadnoteDraft == false
                }
            )
            return ((try? resolver.modelContext.fetch(descriptor)) ?? []).map(Self.values)
        }

        func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? {
            resolver.storedSummaryRecord(volumeId: volumeId, documentId: documentId, promptId: promptId)
                .map(Self.values)
        }

        func holdsSummaryPrompt(_ id: UUID) -> Bool { resolver.holdsSummaryPrompt(id) }

        func zoteroTags(volumeId: String, documentId: String) -> [String] {
            ZoteroJSONExporter.fetchTagsAndNotes(documentId: documentId, volumeId: volumeId,
                                                 context: resolver.modelContext).tags
        }

        func userTags() -> [UserTagExport] {
            ((try? resolver.modelContext.fetch(FetchDescriptor<UserTag>())) ?? [])
                .map { UserTagExport(id: $0.id, name: $0.name) }
        }

        func tagAssignments() -> [DocumentTagAssignmentExport] {
            ((try? resolver.modelContext.fetch(FetchDescriptor<DocumentTagAssignment>())) ?? [])
                .map { DocumentTagAssignmentExport(id: $0.id, volumeId: $0.volumeId,
                                                   documentId: $0.documentId, tagId: $0.tagId) }
        }

        func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] {
            try await resolver.smartRefs(for: collection)
        }

        func prepareVolumesForExport(_ volumeIds: Set<String>) async {
            // The resolver readied these before it read the collection (`readyVolumes`), the same set.
            guard !volumesReady else { return }
            await resolver.prepareVolumesForExport(volumeIds)
        }

        func fetchAbsentFigureImages(_ images: [FigureImageName]) async {
            await resolver.fetchAbsentFigureImages(images)
        }

        func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                               bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] {
            try await resolver.resolveSummaries(for: documents, promptId: promptId, bodyTexts: bodyTexts)
                .mapValues(Self.values)
        }

        /// A stored summary's values: what the assembly reads of it is its text, its prompt, its
        /// authorship and its writer's name (L58: a headnote's caption and the Note on the Text name its
        /// writer by it, decision 194); the rest is carried as stored. `TallySource` maps its records with it too.
        fileprivate static func values(_ summary: GeneratedSummary) -> GeneratedSummaryExport {
            GeneratedSummaryExport(id: summary.id, documentId: summary.documentId, volumeId: summary.volumeId,
                                   promptId: summary.promptId, responseText: summary.responseText,
                                   responseFormat: summary.responseFormat, wasChunked: summary.wasChunked,
                                   projectId: summary.projectId, createdAt: summary.createdAt,
                                   lastModified: summary.lastModified, authorship: summary.authorship,
                                   isHeadnoteDraft: summary.isHeadnoteDraft, writerName: summary.writerName)
        }

        /// A highlight's values, as the assembly reads them. `TallySource` maps its records with it too.
        fileprivate static func values(_ highlight: DocumentHighlight) -> DocumentHighlightExport {
            DocumentHighlightExport(id: highlight.id, volumeId: highlight.volumeId, documentId: highlight.documentId,
                                    startOffset: highlight.startOffset, endOffset: highlight.endOffset,
                                    colorTag: highlight.colorTag, noteId: highlight.noteId,
                                    selectedText: highlight.selectedText,
                                    renderingVersion: highlight.renderingVersion, createdAt: highlight.createdAt)
        }
    }

    // MARK: - What an export will print (L35)

    /// What an export of `collection` will print, counted for the export sheet's sentence (L35, decision 192): each
    /// document as the export resolves it, with its body depth, its headnote, its stored summary, and its notes and
    /// highlights where they print.
    ///
    /// It runs the export's own assembly in its preview purpose over the store alone (`TallySource`): no volume is
    /// parsed or readied, no figure image fetched, no index read (but for one heading, where a document's own prompt is
    /// gone) and Apple Intelligence never asked, so the sheet can say it as it opens. Only the documents are resolved, with the headings whose section defaults reach them; the
    /// collection's prose, passages and apparatus blocks print as the export prints them and are not counted. A smart
    /// collection runs its saved search, as its export does.
    ///
    /// - Parameters:
    ///   - collection: The collection to count.
    ///   - entries: Its entries, as the sheet holds them (ignored for a smart collection).
    ///   - allNotes: Every research note, for the notes each document prints.
    /// - Returns: What the export prints, counted.
    /// - Throws: `CollectionResolveError` when a smart collection's search cannot run; `CancellationError`.
    func exportTally(collection: Collection, entries: [CollectionEntry],
                     allNotes: [ResearchNote]) async throws -> CollectionExportTally {
        let counted = collection.savedSearchId == nil
            ? entries.filter { $0.entryKind == .document || $0.entryKind == .heading } : []
        let values = CollectionExport(collection, entries: counted.map(CollectionEntryExport.init))
        let assembly = CollectionContentAssembly(
            collection: values, notes: allNotes.map(Self.noteValues),
            source: TallySource(resolver: self, collection: collection))
        let items = try await assembly.resolve(
            entries: counted.map { CollectionContentAssembly.Entry(CollectionEntryExport($0), proseParagraphs: nil) },
            introduction: nil, purpose: .preview)
        var tally = CollectionExportTally(documents: items.documents, options: CollectionExportOptions(composing: values))
        tally.missingPrompts = await named(CollectionMissingPrompts(
            needing: items.documents.filter { $0.bodyDepth == .summaryOnly && $0.summaryText == nil },
            collectionPromptId: collection.summaryPromptId, holds: holdsSummaryPrompt))
        return tally
    }

    /// `missing` with the one document its sentence names given its heading from the index, since the count reads none
    /// (L174). A document not indexed goes by its volume and number, as in the editor's lists.
    private func named(_ missing: CollectionMissingPrompts) async -> CollectionMissingPrompts {
        guard missing.documents.count == 1, missing.documents[0].name == nil else { return missing }
        var named = missing
        named.documents[0].name = try? await appState.indexingPipeline?.documentHeader(
            volumeId: missing.documents[0].volumeId, documentId: missing.documents[0].documentId)
        return named
    }

    /// Whether the store holds the summary prompt with `id` (L174). A store that can't be read isn't taken to have lost it.
    private func holdsSummaryPrompt(_ id: UUID) -> Bool {
        (try? modelContext.fetchCount(FetchDescriptor<SummarizationPrompt>(predicate: #Predicate { $0.id == id }))) != 0
    }

    /// The data source `exportTally` resolves through: the researcher's store, each kind of record fetched once, and a
    /// smart collection's search. It reads nothing of the library: without the manifest a document resolves with no
    /// citation, without the index with no source note, and without its parsed text with no body, none of which the
    /// tally counts. It never readies, fetches or writes anything, which the preview purpose never asks of it either.
    private struct TallySource: CollectionContentDataSource {
        /// The resolver whose context and saved search answer.
        let resolver: CollectionContentResolver
        /// The collection being counted, whose saved search a smart collection runs.
        let collection: Collection
        /// Every stored summary, by `volumeId/documentId`; a prompt's is the newest (`SummaryRecency`), as the export's.
        private let summaries: [String: [GeneratedSummary]]
        /// Every highlight, by `volumeId/documentId`.
        private let highlightsByDocument: [String: [DocumentHighlight]]

        init(resolver: CollectionContentResolver, collection: Collection) {
            self.resolver = resolver
            self.collection = collection
            let context = resolver.modelContext
            summaries = Dictionary(grouping: (try? context.fetch(FetchDescriptor<GeneratedSummary>())) ?? [],
                                   by: { "\($0.volumeId)/\($0.documentId)" })
            highlightsByDocument = Dictionary(
                grouping: (try? context.fetch(FetchDescriptor<DocumentHighlight>())) ?? [],
                by: { "\($0.volumeId)/\($0.documentId)" })
        }

        var manifestEntries: [VolumeManifestEntry] { [] }
        var indexingPipeline: IndexingPipeline? { nil }
        func documentAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? { nil }
        func crossReferenceTargets(volumeId: String, documentId: String) async
            -> [(volumeId: String, documentId: String)]? { nil }
        var personMentionStore: PersonMentionStore? { nil }
        var archivalIndexes: ArchivalIndexes { ArchivalIndexes() }

        func highlights(volumeId: String, documentId: String) -> [DocumentHighlightExport] {
            (highlightsByDocument["\(volumeId)/\(documentId)"] ?? []).map(AppContentSource.values)
        }

        func summary(id: UUID) -> GeneratedSummaryExport? {
            summaries.values.lazy.flatMap { $0 }.first { $0.id == id }.map(AppContentSource.values)
        }

        func headnoteSummaries(volumeId: String, documentId: String) -> [GeneratedSummaryExport] {
            (summaries["\(volumeId)/\(documentId)"] ?? []).filter { !$0.isHeadnoteDraft }
                .map(AppContentSource.values)
        }

        func summary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummaryExport? {
            SummaryRecency.newest((summaries["\(volumeId)/\(documentId)"] ?? []).filter { $0.promptId == promptId },
                                  recency: { $0.recency }).map(AppContentSource.values)
        }

        func holdsSummaryPrompt(_ id: UUID) -> Bool { resolver.holdsSummaryPrompt(id) }
        func zoteroTags(volumeId: String, documentId: String) -> [String] { [] }
        func userTags() -> [UserTagExport] { [] }
        func tagAssignments() -> [DocumentTagAssignmentExport] { [] }

        func smartDocumentRefs() async throws -> [SmartCollectionDocumentRef] {
            try await resolver.smartRefs(for: collection)
        }

        func prepareVolumesForExport(_ volumeIds: Set<String>) async {}
        func fetchAbsentFigureImages(_ images: [FigureImageName]) async {}
        func generateSummaries(for documents: [CollectionExportDocument], promptId: UUID,
                               bodyTexts: [String: String]) async throws -> [String: GeneratedSummaryExport] {
            [:]
        }
    }

    // MARK: - Figure images (export only)

    /// Fetches those of `images` that are not on the device (#1516), each printed by a document
    /// resolved at full body depth. An image that cannot be fetched prints its placeholder. Reports
    /// `fetchingFiguresStatus` through `onPreparingStatus` while it asks, and nothing when every image
    /// is on the device; stops when the task is cancelled.
    private func fetchAbsentFigureImages(_ images: [FigureImageName]) async {
        let absent = images.filter { figureImages.data(for: $0) == nil }
        guard !absent.isEmpty, !Task.isCancelled else { return }
        onPreparingStatus?(Self.fetchingFiguresStatus)
        await figureImages.fetchAbsent(absent)
        onPreparingStatus?(nil)
    }

    // MARK: - Parsed documents

    /// Returns the parsed AST for a document — shared `DocumentASTCache` hit when
    /// available, else a fresh parse that is stored back into the cache. Returns `nil`
    /// when the volume XML is unavailable (e.g. `.preview` of an un-downloaded volume)
    /// or the document cannot be parsed.
    private func cachedAST(volumeId: String, documentId: String) async -> FRUSDocumentAST? {
        await Self.cachedAST(volumeId: volumeId, documentId: documentId, appState: appState)
    }

    /// The parsed AST for a document through `appState`'s cache, as a resolve reads it: the editor's row and a document's
    /// settings read a document at the selected passages depth through it (L46), so they read what its export reads.
    static func cachedAST(volumeId: String, documentId: String, appState: AppState) async -> FRUSDocumentAST? {
        if let hit = await appState.documentASTCache.ast(volumeId: volumeId, documentId: documentId) {
            return hit
        }
        guard let dm = appState.downloadManager else { return nil }
        let volumeURL = dm.volumeURL(for: volumeId)
        guard FileManager.default.fileExists(atPath: volumeURL.path) else { return nil }
        guard let ast = try? await FRUSDocumentParser().parseDocument(
            documentId: documentId, volumeURL: volumeURL) else { return nil }
        await appState.documentASTCache.store([ast], volumeId: volumeId)
        #if DEBUG
        print("[CollectionContentResolver] Parsed and cached \(volumeId)/\(documentId)")
        #endif
        return ast
    }

    // MARK: - Volume preparation (export only)

    /// Downloads and indexes any referenced volumes that are not yet available locally,
    /// reporting live progress via `onPreparingStatus`. Called only for `.export` resolves
    /// of static collections — `.preview` must never trigger downloads.
    ///
    /// Internal and overridable so tests can observe the purpose gating without real
    /// downloads (the production seam: `appState.downloadManager` / `indexingPipeline`).
    func prepareVolumesForExport(_ neededVolumeIds: Set<String>) async {
        guard let dm = appState.downloadManager,
              let pipeline = appState.indexingPipeline else { return }

        let manifest = appState.manifestStore.catalogueEntries

        // Classify each needed volume.
        var toDownload: [(volumeId: String, downloadUrl: String)] = []
        var toIndex: [String] = []
        for vid in neededVolumeIds {
            if !dm.isVolumeDownloaded(vid) {
                // #777: `manifest` is the catalogue, so a side-loaded volume is not in it — and
                // a volume whose file has been removed cannot be re-fetched either way. The
                // `downloadUrl` guard makes that explicit rather than depending on the lookup miss.
                if let entry = manifest.first(where: { $0.volumeId == vid }),
                   let url = entry.downloadUrl {
                    toDownload.append((vid, url))
                }
            } else if (try? !pipeline.isVolumeIndexed(vid)) == true {
                toIndex.append(vid)
            }
        }

        guard !toDownload.isEmpty || !toIndex.isEmpty else { return }

        let totalNeeded = toDownload.count + toIndex.count
        onPreparingStatus?(String(
            localized: "export.preparing.volumes",
            defaultValue: "Preparing \(totalNeeded) volume\(totalNeeded == 1 ? "" : "s")…"
        ))

        // Kick off indexing for downloaded-but-unindexed volumes, each counted while it runs, for a
        // run of the iOS background task to wait for (L14).
        for vid in toIndex {
            appState.indexWorkInFlight.start { try? await pipeline.indexVolume(vid) }
        }
        // Enqueue downloads; indexing follows automatically via onVolumeDownloaded.
        for (vid, url) in toDownload {
            await dm.enqueueDownload(volumeId: vid, downloadUrl: url)
        }

        // Poll until every needed volume is indexed (or we time out after ~5 min).
        let waitSet = Set(toDownload.map(\.volumeId) + toIndex)
        var remaining = waitSet
        var elapsedMs = 0
        let pollInterval = 1_000_000_000   // 1 second in nanoseconds
        let timeoutMs   = 300_000          // 5 minutes

        while !remaining.isEmpty && elapsedMs < timeoutMs {
            try? await Task.sleep(nanoseconds: UInt64(pollInterval))
            elapsedMs += 1_000
            remaining = remaining.filter { vid in
                (try? !pipeline.isVolumeIndexed(vid)) != false
            }
            let ready = waitSet.count - remaining.count
            let total = waitSet.count
            onPreparingStatus?(String(
                localized: "export.preparing.progress",
                defaultValue: "Preparing volumes: \(ready) of \(total) ready…"
            ))
        }

        onPreparingStatus?(nil)
    }

    // MARK: - Summary generation (export only)

    /// The newest `GeneratedSummary` stored for a document under `promptId` (`SummaryRecency`, the order
    /// the document's rail shows them in), a headnote draft included, or `nil` when none exists — the
    /// record the data source's `summary(volumeId:documentId:promptId:)` answers with and `storedSummary`
    /// reads. Until L34 it was the first the store returned, the oldest.
    private func storedSummaryRecord(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummary? {
        // Capture scalars — #Predicate can't use struct fields.
        let vid = volumeId
        let did = documentId
        let pid = promptId
        let descriptor = FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate<GeneratedSummary> { s in
                s.volumeId == vid && s.documentId == did && s.promptId == pid
            }
        )
        return SummaryRecency.newest((try? modelContext.fetch(descriptor)) ?? [], recency: { $0.recency })
    }

    /// Returns the stored `GeneratedSummary` for a document under `promptId`, or
    /// `nil` when none exists (or its text is empty). Never generates.
    private func storedSummary(volumeId: String, documentId: String, promptId: UUID) -> GeneratedSummary? {
        guard let existing = storedSummaryRecord(volumeId: volumeId, documentId: documentId, promptId: promptId),
              !existing.responseText.isEmpty else { return nil }
        return existing
    }

    /// The summaries `docs` print under `promptId`, keyed `"volumeId/documentId"`: each one stored, and one written by
    /// Apple Intelligence for each document that has none. Throws if any generation fails. Export only — `.preview`
    /// uses `storedSummary` and never reaches this path. The data source's
    /// `generateSummaries(for:promptId:bodyTexts:)`, which the assembly's summary phase calls for each group of documents
    /// under one prompt.
    ///
    /// What is stored is read first, and prints on any device (#2018): Apple Intelligence, the summarization service and
    /// the prompt's record are asked for only when a document has no stored summary. The assembly has looked for each such
    /// prompt before this is called (`holdsSummaryPrompt`, L174), so one that isn't here went in the meantime. Where Apple Intelligence cannot
    /// write one here, the export stops with `CollectionSummaryExportError`, which says how many documents have none and
    /// why; it checked Apple Intelligence first, and ended "The export could not be rendered." with every summary stored.
    private func resolveSummaries(
        for docs: [CollectionExportDocument],
        promptId: UUID,
        bodyTexts: [String: String]
    ) async throws -> [String: GeneratedSummary] {
        var result: [String: GeneratedSummary] = [:]
        // Each document once: the same document entered twice prints the same summary, and is written once.
        var toWrite: [CollectionExportDocument] = []
        var seen = Set<String>()
        for doc in docs {
            let key = "\(doc.volumeId)/\(doc.documentId)"
            guard seen.insert(key).inserted else { continue }
            if let existing = storedSummary(volumeId: doc.volumeId, documentId: doc.documentId,
                                            promptId: promptId) {
                result[key] = existing
            } else {
                toWrite.append(doc)
            }
        }
        guard !toWrite.isEmpty else { return result }

        let availability = appleIntelligence()
        guard availability.isAvailable else {
            throw CollectionSummaryExportError.summariesNeedAppleIntelligence(missing: toWrite.count,
                                                                              availability: availability)
        }
        guard let service = appState.summarizationService else {
            throw ExportError.renderingFailed
        }
        guard let prompt = (try? modelContext.fetch(
            FetchDescriptor<SummarizationPrompt>(
                predicate: #Predicate { $0.id == promptId }
            )))?.first else {
            throw ExportError.renderingFailed
        }
        let snapshot = SummarizationPromptSnapshot(from: prompt)

        let total = toWrite.count
        for (i, doc) in toWrite.enumerated() {
            let key = "\(doc.volumeId)/\(doc.documentId)"
            onSummaryStatus?(String(
                localized: "export.summaryProgress",
                defaultValue: "Generating summaries (\(i + 1) of \(total))…"))

            // Generate on demand.
            let text = bodyTexts[key] ?? doc.bodyText
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ExportError.renderingFailed
            }
            let generated: GeneratedSummary
            do {
                generated = try await service.summarize(
                    documentId:    doc.documentId,
                    volumeId:      doc.volumeId,
                    documentText:  text,
                    prompt:        snapshot,
                    provider:      AppleIntelligenceProvider.shared,
                    activeProjectId: appState.activeProjectId
                )
            } catch {
                throw Self.summaryStop(error)
            }
            result[key] = generated
        }
        onSummaryStatus?(nil)
        return result
    }

    /// What stops an export whose summary couldn't be written (row L198): the app's own reason where it has one, of the
    /// document or of the device; a cancelled export's as it is; and ``CollectionSummaryExportError/stoppedPartway`` for an
    /// error of Apple Intelligence's that may pass, since what's written so far is kept.
    static func summaryStop(_ error: any Error) -> any Error {
        switch error {
        case is CancellationError:
            return error
        case SummarizationError.synthesisFailed(let underlying):
            return summaryStop(underlying)
        case is SummarizationError:
            return error
        default:
            FailureWords.note(error, "Writing an export’s summaries")
            return AppleIntelligenceProvider.lack(in: error) == nil
                ? CollectionSummaryExportError.stoppedPartway : SummarizationError.synthesisFailed(underlying: error)
        }
    }
}

// MARK: - CollectionSummaryExportError (#2018)

/// Why an export of summaries stops before it is made: documents that print a summary have none stored, and Apple
/// Intelligence cannot write one on this device (#2018, decision 198). The export sheet says the same words before
/// Export (`CollectionExportSentence.deviceLacks`).
///
/// Version history:
///   1.0 — L35 (#2018): initial implementation; the export ended "The export could not be rendered." until then
///   1.1 — 2026-12-29 (row L198, issue 2403): `stoppedPartway`, where the export gave Apple Intelligence's own text
enum CollectionSummaryExportError: ReadableError, Equatable {
    /// `missing` documents print a summary and have none stored, and `availability` says why this device cannot write
    /// one.
    case summariesNeedAppleIntelligence(missing: Int, availability: AppleIntelligenceAvailability)
    /// Apple Intelligence stopped before it had written each summary the export prints. Those it wrote are stored, and
    /// the next export prints them, so it goes on from there.
    case stoppedPartway

    /// How many documents have no stored summary, then why this device cannot write one, in the words the app's other
    /// surfaces use (`AppleIntelligenceAvailability.unavailableSentence(notEligible:consequence:)`).
    var errorDescription: String? {
        switch self {
        case .summariesNeedAppleIntelligence(let missing, let availability):
            let count = CountCopy.phrase(missing,
                                         one: String(localized: "export.summaries.missing.one %@",
                                                     defaultValue: "%@ document has no stored summary."),
                                         many: String(localized: "export.summaries.missing.many %@",
                                                      defaultValue: "%@ documents have no stored summary."))
            return count + " " + availability.unavailableSentence(notEligible: Self.notEligibleSentence)
        case .stoppedPartway:
            return String(localized: "export.summaries.stoppedPartway",
                          defaultValue: "Apple Intelligence couldn’t write every summary this export prints. The app kept the ones it finished. Export again to go on from there.")
        }
    }

    /// The reason given on a device that cannot run Apple Intelligence.
    static var notEligibleSentence: String {
        String(localized: "export.summaries.notEligible",
               defaultValue: "Apple Intelligence, which writes summaries, is not available on this device.")
    }
}

// MARK: - CollectionExportTally (L35)

// MARK: - AppleIntelligenceAvailability.forExport

extension AppleIntelligenceAvailability {

    /// Whether Apple Intelligence can write a summary for an export here: the system's answer
    /// (`AppleIntelligenceAvailability.current`). In a DEBUG build a UI test can name it instead with
    /// `FRUS_UI_TEST_APPLE_INTELLIGENCE` (`available`, `notEnabled`, `modelNotReady` or `notEligible`), since a
    /// simulator's answer is its Mac's: `CollectionExportSheetFitTests` measures the sheet with what this device lacks
    /// said (L35).
    static var forExport: AppleIntelligenceAvailability {
        #if DEBUG
        switch ProcessInfo.processInfo.environment["FRUS_UI_TEST_APPLE_INTELLIGENCE"] {
        case "available": return .available
        case "notEnabled": return .notEnabled
        case "modelNotReady": return .modelNotReady
        case "notEligible": return .notEligible
        default: break
        }
        #endif
        return .current
    }
}
