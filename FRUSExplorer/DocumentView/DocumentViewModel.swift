// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Observation
import SwiftData

// MARK: - DocumentViewModel

/// Manages state for the Document view: loading the rendered document, person/gloss
/// lookup tables, and research-note cross-project indicator.
///
/// ## Loading Sequence
/// 1. `load()` is called on appear with the volume URL.
/// 2. Parses the document AST and persons/terms in parallel.
/// 3. Converts the AST to a `FRUSDocumentRenderModel` with person/gloss lookup closures.
/// 4. `recordReadingHistory()` inserts a `ReadingHistoryEntry` into SwiftData.
///
/// ## persName / gloss Sheets
/// `selectedPerson` and `selectedGloss` are set by the renderer callbacks and drive
/// sheet presentation. Cross-reference navigation appends a new `.document` level to
/// `BrowserViewModel.navigationPath`.
///
/// ## Summarization
/// `generateSummary(prompt:provider:service:activeProjectId:context:)` builds a
/// `SummarizationPromptSnapshot` on the main actor (safe for `@Model` access), then
/// calls `SummarizationService.summarize` across the actor boundary.
/// `documentPlainText` is populated during `load()` from `FRUSASTNode.plainText`.
///
/// Version history:
///   1.0 — Session 12: initial implementation
///   1.1 — Session 20: add documentPlainText, isSummarizing, showSummarizeSheet, generateSummary
///   1.2 — Session 40: personMentionStore dependency; selectedPersonMentionCount; loadPersonMentionCount
///   1.3 — Session 41: persons/terms resolved from SQLite first; XML parse kept as fallback
///   1.4 — Session 149: `DocumentSheet.personNotFound`/`glossNotFound` cases added; both iOS
///          and macOS document views now surface a user-facing message when the person/gloss
///          lookup returns nil, instead of silently doing nothing
///   1.4 — Session 66: `documentTitle` stored property added; set from first `<head>` element
///          after load so cross-reference targets (created with `header: ""`) can supply
///          a meaningful navigation title once the document has been parsed
///   1.5 — Session 155: `bibtexCitation`, `risCitation`, `zoteroItem(tags:notes:)` added for
///          the citation Export menu's "Send to Zotero" actions
///   1.6 — Session 2026-07-03 (people-eval finding G): `selectedPersonRollupId` keeps the
///          rollup resolved by `loadPersonMentionCount`, so "Find all mentions" can search
///          the cross-corpus rollup identity (the same count the sheet displays) instead of
///          the raw per-volume `ref` string, which collides across volumes
///   1.7 — Source Explorer Phase 1 (Session 2026-07-03): the file's `extractSourceNote`
///          free function now delegates to `IndexingPipeline.extractSourceNote(from:)`,
///          the canonical frus-sources locator chain, so the document Source sheet shows
///          the same note the index stores. Display changes with it: head-nested notes
///          found first (with the dual-encoding gate deferring non-`Source:`-prefixed
///          head remarks to top-level citations), `[Source: …]` wrapper stripped,
///          interior whitespace collapsed, e-volume summary segs excluded
///   Session 09: subject-tag loading removed with the document-level taxonomy
///         (`subjectTags` property and the `subjectTagStore` init dependency are gone).
///   1.8 — #1361: a visit is recorded under the parsed title (`readingHistoryTitle`), not the
///          opener's header, which a `frusexplorer://` link sets to the volume's title; the
///          header fallback refuses the volume's title and the identifier pair (a failed macOS
///          load records too)
///   1.9 — #1491: every citation the view model builds cites the document through
///          `CitableDocumentNumber.resolve` (`citedDocument`), as the exports do
///   1.10 — FRUSCoreKit, part 1: `load` builds its lookups and its converter through FRUSCoreKit's
///          `ReaderLookups` and `ASTToRenderNodeConverter.init(readerOf:lookups:brokenRefs:)`,
///          which FRUS Explorer Light renders through too
///   1.11 — FRUS Explorer Light: `loadPublicationYear(from:)` reads the header with the kit's
///          `TEIPublicationYear`, the scan this type and the Mac's `DocumentExportSupport` each kept a
///          copy of
///   1.12 — #1791: the cross-project notes are one copy of each, however many are stored
///   1.13 — 2026-12-05 (#2071, L105): `sourceExplorerYear`, the year the reader's routes open Source Explorer and
///          Related Documents with, read from the parse by the kit's rule
///   1.14 — L133: `copyOutcome`, what the reader says for a document the copy on this device doesn't hold as
///          published; `DocumentLoadError` says it in words a reader can read
///   1.15 — L165 (the owner's answer 732): `entryAsRead`, the document under its own heading and number, which the
///          Mac draws in place of what the route in passed; `printedHeading`
///   1.16 — L165 (the owner's answer 742): every citation cites `entryAsRead`, which carries the dateline and the note
///          flag as well, so BibTeX, RIS, Zotero and a Chicago or Turabian note say the same whichever way the
///          document was opened; `printedDateline`
///   1.17 — L171 (the owner's answer 747): a chapter opened as a page of its own has no document number
///   1.18 — L173: `redrawAsClassified()`, which both pages call once the reader has corrected the document's type or
///          taken the correction back; `load`, which they called, does nothing for a document already drawn
///   1.19 — L173: `sourceNote` is asked for by `SourceNoteParser.sourceNote(_:inVolume:)`, so words of the book's own,
///          such as "[Translation.]", are no document's source
///   1.20 — L197 (#2422): a summary being made is a `SummaryRun`, which says its part and can be stopped
///   1.21 — L210: `selectedPersonIsUnread`, for a person whose documents couldn't be counted, who read as one that no
///          document mentions
@Observable
@MainActor
public final class DocumentViewModel {

    // MARK: - Document State

    /// The fully-rendered model, set after a successful load.
    public var renderModel: FRUSDocumentRenderModel?

    /// Plain-text document title extracted from the first `<head>` element, set
    /// after a successful load.  Used as the navigation title when the
    /// `DocumentBrowserEntry` was created without a header (e.g. cross-reference
    /// targets, which are constructed with `header: ""` because the title is not
    /// known until the XML is parsed), and as the title a visit is recorded under
    /// (``readingHistoryTitle``, #1361).
    public var documentTitle: String?

    /// Canonical document number resolved from the parsed document (the div's `@n` — the
    /// history.state.gov document number — falling back to the `<head>` leading number), or `nil`
    /// for a section of the volume, which has none (`IndexingPipeline.documentNumber(of:)`).
    /// Set during `load`.
    ///
    /// Used by `formattedCitation` in preference to `entry.documentNumber`, which is `nil`
    /// when the document was opened via a path that doesn't carry the number (e.g. a
    /// cross-reference tap) — that was leaving some shared citations without a document
    /// number.
    public var resolvedDocumentNumber: String?

    /// The heading the volume prints over the document, as the index stores it
    /// (`IndexingPipeline.extractHeader(from:)`). Set during `load`; `nil` until then, and for the seven documents
    /// that print none.
    ///
    /// ``documentTitle`` is the name a list shows instead: it adds the number to a note headed only *Editorial Note*
    /// (#1372). A citation prints this one, so ``entryAsRead`` carries this one.
    public private(set) var printedHeading: String?

    /// The dateline the volume prints on the document, as the index stores it
    /// (`IndexingPipeline.extractDateline(from:)`). Set during `load`; `nil` until then, and for a document that
    /// prints none.
    public private(set) var printedDateline: String?

    /// `true` while the document is being parsed/converted.
    public var isLoading: Bool = false

    /// Non-nil if loading failed.
    public var loadError: Error? = nil

    /// What the reader says in place of the document, where the copy of its volume on this device doesn't hold it as
    /// published (L133): `.notInYourCopy`, with *Update Volume*, or `.notFound`. `.readAsUsual` otherwise, which is
    /// every document the copy holds. Set during `load`.
    private(set) var copyOutcome: DocumentCopyOutcome = .readAsUsual

    // MARK: - Person / Gloss Lookup Tables

    /// Persons from the volume's `<listPerson>`, indexed by `ref` attribute.
    public var personsByRef: [String: PersonEntry] = [:]

    /// Glossary terms from the volume's `<glossary>`, indexed by `ref` attribute.
    public var termsByRef: [String: GlossEntry] = [:]

    // MARK: - Sheet State

    /// Person selected via a `<persName>` tap; drives the List of Persons sheet.
    public var selectedPerson: PersonEntry? = nil

    /// Gloss entry selected via a `<gloss>` tap; drives the Terms sheet.
    public var selectedGloss: GlossEntry? = nil

    /// Count of indexed documents that mention the currently-selected person.
    /// Set to 0 when no person is selected or when `personMentionStore` is nil.
    public var selectedPersonMentionCount: Int = 0

    /// What the sheet says in place of that count, where the index couldn't be read (row L210), or `nil`. It said "Not found
    /// in indexed documents" of someone whose name the reader had just selected in one.
    public private(set) var selectedPersonIsUnread: String?

    /// The cross-corpus rollup id resolved for the currently-selected person by
    /// `loadPersonMentionCount`, or `nil` when the rollup hasn't been built or has no row for
    /// this `(volume, ref)`. "Find all mentions" passes this to the search so results match
    /// the displayed cross-corpus count — the raw per-volume `ref` string is shared by
    /// unrelated people across volumes (people-eval finding G).
    public var selectedPersonRollupId: Int? = nil

    // MARK: - Research Note Indicator

    /// Count of research notes attached to this document that belong to a
    /// project OTHER than the currently active project.
    public var crossProjectNoteCount: Int = 0

    /// The actual notes counted above, stored for cross-project reveal UI.
    var crossProjectNotes: [ResearchNote] = []

    // MARK: - Volume Navigation

    /// The document immediately before this one in the volume's document order,
    /// or `nil` if this is the first document. Populated by `loadAdjacentEntries`.
    /// Drives `MacDocumentView`'s prev/next chevron buttons and `DocumentView`'s
    /// edge-tap "previous document" gesture in Read mode.
    public var previousEntry: DocumentBrowserEntry? = nil

    /// The document immediately after this one in the volume's document order,
    /// or `nil` if this is the last document. Populated by `loadAdjacentEntries`.
    public var nextEntry: DocumentBrowserEntry? = nil

    // MARK: - Summaries

    /// Summaries for this document, ordered newest-first.
    var summaries: [GeneratedSummary] = []

    /// Index of the summary currently displayed (0 = most recent).
    public var activeSummaryIndex: Int = 0

    var activeSummary: GeneratedSummary? {
        guard !summaries.isEmpty, summaries.indices.contains(activeSummaryIndex) else { return nil }
        return summaries[activeSummaryIndex]
    }

    // MARK: - Summarization

    /// Plain text of the document body, set during `load()`. Used as input to `SummarizationService`.
    public var documentPlainText: String = ""

    /// The summary being made for this document, whichever page or sheet started it, or `nil` when none is (L197,
    /// #2422). It says which part it's on, and `SummaryRun.stop()` stops it.
    var summaryRun: SummaryRun? {
        SummaryRuns.shared.run(volumeId: entry.volumeId, documentId: entry.documentId)
    }

    /// `true` while a summary of this document is being made (``summaryRun``).
    public var isSummarizing: Bool { summaryRun != nil }

    /// A summary for a page to follow, as a reader watches it: the run, and the model that takes what it comes to.
    ///
    /// Either can change while the other stands. The Mac's reader makes a page's model as the page is created, and another
    /// as it loads. An iPad's goes on to the next document in place, and a summary of that one may be being made too. A
    /// reader that looked only for whether there is a summary would see no change in either, and the page on the screen would
    /// never have it.
    struct SummaryToFollow: Equatable {
        /// The page's model.
        let page: ObjectIdentifier
        /// The run.
        let run: ObjectIdentifier
    }

    /// The summary this page has to follow, or `nil` when none of its document is being made. Each reader watches it, from
    /// the moment it opens, and calls ``followSummary(context:)``.
    var summaryToFollow: SummaryToFollow? {
        summaryRun.map { SummaryToFollow(page: ObjectIdentifier(self), run: $0.id) }
    }

    /// The run this page followed last, so that it takes each once (``follow(_:context:)``).
    @ObservationIgnored private weak var followedRun: SummaryRun?

    /// Human-readable description of the most recent summarization failure, or
    /// `nil` when the last attempt succeeded or was stopped (or none has run). Set by
    /// `generateSummary`; cleared at the start of each new attempt. Displayed as
    /// an alert on iOS and inline in the macOS summary block.
    public var summarizationError: String? = nil

    // MARK: - Source Explorer

    /// Raw plain-text source note extracted during `load()`. `nil` if the document has no source note.
    public var sourceNote: String? = nil

    /// The year Source Explorer and Related Documents open with for this document, read from the parse by the one
    /// rule the index's hydration and the export read it by (`SourceExplorerDocumentContext.year(of:volumeId:)`):
    /// the dateline's year, else the Office's date, and the Office's date where the dateline misprints its year
    /// (#2071). Set by `load()`; `nil` until then, and for a document neither dates.
    public private(set) var sourceExplorerYear: Int?

    // MARK: - Citation

    /// Publication year extracted live from the volume's TEI `<publicationStmt><date>`,
    /// populated by `loadPublicationYear(from:)`. Preferred over the bundled
    /// manifest's `publicationDate`, which may hold a coverage range (e.g.
    /// "1969–1976") rather than the volume's actual print year — the same
    /// "indexed coverage range as publication year" bug fixed for the macOS
    /// citation popover in commit e67bed9 (Session 2026-06-07 port to iOS).
    public var parsedPublicationYear: String? = nil

    /// The formatted citation string, available when a volume entry was supplied at init.
    ///
    /// Uses the user's persisted `CitationStyle.current` preference (history.state.gov
    /// by default; Chicago and Turabian also available — see Settings → Display).
    /// Uses `parsedPublicationYear` (live-parsed from the volume XML) in place of
    /// the manifest's `publicationDate` when available — see `loadPublicationYear(from:)`.
    ///
    /// The returned string contains Markdown italic markers (`_..._` or `*...*`)
    /// for the series/volume title. Use `plainTextFormattedCitation` for the
    /// clipboard and share sheet.
    public var formattedCitation: String? {
        guard let volumeEntry else { return nil }
        var volMeta = FRUSVolumeMetadata(volumeEntry)
        if let liveYear = parsedPublicationYear {
            volMeta = volMeta.overridingPublicationYear(liveYear)
        }
        return CitationStyle.current.makeFormatter().format(document: citedDocument, volume: volMeta)
    }

    /// The document as every citation this view model builds cites it — Copy Citation, its share
    /// message, BibTeX, RIS and Zotero: the parsed number (`resolvedDocumentNumber`), or the entry's until
    /// the document is read, through `CitableDocumentNumber.resolve` (#1491). So a document printed without a
    /// number is cited with none, as every export cites it, rather than with the editors'
    /// bracketed description as its number; and the four routes agree, where BibTeX, RIS and
    /// Zotero read the entry's number alone and dropped it for a document opened without one.
    ///
    /// Its heading and dateline are the document's own too, by way of ``entryAsRead`` (L165, the owner's answer 742).
    /// Until then they were whatever the route in had passed. Document 34 of 1961–1963, Volume VI, opened from
    /// Citation Lookup, was exported under the title *Exact match*, and from a link under its volume's; and a
    /// document opened from History, a collection or a cross-reference lost its place and date from a Chicago note.
    var citedDocument: FRUSDocumentMetadata {
        let read = entryAsRead
        return FRUSDocumentMetadata(citing: read, printedNumber: resolvedDocumentNumber ?? read.documentNumber)
    }

    /// Plain-text version of `formattedCitation` with Markdown italic markers stripped.
    ///
    /// Citation formatters wrap the title in `_..._` (history.state.gov) or
    /// `*...*` (Chicago/Turabian) for Markdown italics. The clipboard and share
    /// sheet should receive clean text without raw delimiter characters — which
    /// `CitationPlainText.plain` makes, for the Mac's copy too (#1505).
    public var plainTextFormattedCitation: String? {
        formattedCitation.map(CitationPlainText.plain)
    }

    /// The canonical `history.state.gov` URL for this document.
    ///
    /// Shared by the citation share-sheet action and (in spirit) the same
    /// `historicaldocuments/{volumeId}/{documentId}` convention used by the
    /// macOS `CitationPopoverView`, `CollectionEditorView`, and the citation
    /// exporters (BibTeX/RIS).
    /// **`nil` for a side-loaded volume (#777).** The URL is *constructed* from the volume and
    /// document ids, so it is always well-formed and says nothing about whether the page exists.
    /// For a volume the app got from the user rather than from the catalogue it very likely does
    /// not: emitting it would put a canonical, authoritative-looking Office of the Historian link
    /// on a document that has not been published there — in a BibTeX record, an RIS record, a
    /// Zotero item, and a shared message. A citation with no URL is a smaller error than a
    /// citation with a wrong one, because the reader can see that something is missing.
    public var canonicalDocumentURL: URL? {
        guard volumeEntry?.provenance != .sideloaded else { return nil }
        return URL(string: "https://history.state.gov/historicaldocuments/\(entry.volumeId)/\(entry.documentId)")
    }

    /// A one-line note for a citation the app cannot vouch for, or `nil` for catalogue volumes.
    ///
    /// Shown beneath the formatted citation. The volume may be perfectly real — a pre-release, a
    /// corrected copy — but the app has no catalogue record of it, so it cannot claim the document
    /// is published, and a reader copying the citation should know that before it reaches a
    /// footnote.
    public var citationProvenanceNote: String? {
        guard volumeEntry?.provenance == .sideloaded else { return nil }
        return Self.provenanceNote(readerAddedIt: DownloadManager.recordsSideload(of: entry.volumeId))
    }

    /// The note's words. The same provenance covers two volumes: one the reader added from a file, and one they downloaded
    /// that the Office of the Historian has withdrawn from its list since. The app keeps a record of the first kind
    /// (`DownloadManager.markSideloaded(_:)`); without one it says only what is so of both (L174, the owner's answer 803).
    nonisolated static func provenanceNote(readerAddedIt: Bool) -> String {
        readerAddedIt
            ? String(localized: "citation.sideloaded.note",
                     defaultValue: "You added this volume from a file; it wasn’t downloaded from the published catalog. The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it.")
            : String(localized: "citation.unlisted.note",
                     defaultValue: "The app’s catalog doesn’t list this volume. The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it.")
    }

    /// A formatted citation plus its canonical URL, suitable for sharing via
    /// the system share sheet (Messages, Mail, etc.). `nil` until both the
    /// citation and canonical URL are available. Uses `plainTextFormattedCitation`
    /// so Markdown italic markers (`_..._`) do not appear as raw underscores in
    /// the share payload.
    public var shareableCitationMessage: String? {
        guard let citation = plainTextFormattedCitation,
              let url = canonicalDocumentURL else { return nil }
        return "\(citation)\n\n\(url.absoluteString)"
    }

    /// The document's citation formatted as a BibTeX `@incollection` record,
    /// for "Copy BibTeX" and "Send to Zotero (BibTeX)…" actions. `nil` until a
    /// volume entry is available.
    public var bibtexCitation: String? {
        guard let volumeEntry else { return nil }
        let docMeta = citedDocument
        let volMeta = effectiveVolumeMetadata(volumeEntry)
        return BibtexExporter().export(
            volumeId: entry.volumeId,
            document: docMeta,
            volume: volMeta,
            year: effectivePublicationYear(volMeta: volMeta),
            url: canonicalDocumentURL?.absoluteString
        )
    }

    /// The document's citation formatted as a RIS record, for "Copy RIS".
    /// `nil` until a volume entry is available.
    public var risCitation: String? {
        guard let volumeEntry else { return nil }
        let docMeta = citedDocument
        let volMeta = effectiveVolumeMetadata(volumeEntry)
        return RISExporter().export(
            document: docMeta,
            volume: volMeta,
            year: effectivePublicationYear(volMeta: volMeta),
            url: canonicalDocumentURL?.absoluteString
        )
    }

    /// Builds a Zotero JSON `bookSection` item for this document, attaching
    /// the supplied `tags` and `notes` (typically resolved via
    /// `ZoteroJSONExporter.fetchTagsAndNotes`). `nil` until a volume entry is
    /// available.
    public func zoteroItem(tags: [String], notes: [String]) -> ZoteroJSONExporter.Item? {
        guard let volumeEntry else { return nil }
        let docMeta = citedDocument
        let volMeta = effectiveVolumeMetadata(volumeEntry)
        return ZoteroJSONExporter.makeItem(
            document: docMeta,
            volume: volMeta,
            year: effectivePublicationYear(volMeta: volMeta),
            url: canonicalDocumentURL?.absoluteString,
            isEditorialNote: entryAsRead.isEditorialNote,
            tags: tags,
            notes: notes
        )
    }

    /// Returns `volumeEntry`'s metadata with the publication year overridden by
    /// `parsedPublicationYear` when available — see `formattedCitation`.
    private func effectiveVolumeMetadata(_ volumeEntry: VolumeManifestEntry) -> FRUSVolumeMetadata {
        var volMeta = FRUSVolumeMetadata(volumeEntry)
        if let liveYear = parsedPublicationYear {
            volMeta = volMeta.overridingPublicationYear(liveYear)
        }
        return volMeta
    }

    /// Extracts a display year from `volMeta.publicationDate`, falling back to "n.d.".
    private func effectivePublicationYear(volMeta: FRUSVolumeMetadata) -> String {
        FRUSVolumeMetadata.firstYear(in: volMeta.publicationDate).map(String.init) ?? "n.d."
    }

    /// Reads the volume's downloaded TEI XML and extracts the live publication
    /// year into `parsedPublicationYear`, so `formattedCitation` can prefer it
    /// over the manifest's (possibly coverage-range) `publicationDate`.
    ///
    /// Mirrors `CitationPopoverView.loadPublicationYear` on macOS (added in
    /// commit e67bed9 to fix citations showing a document's coverage-range
    /// start year, e.g. "1969", instead of the volume's actual print year,
    /// e.g. "2010"). Idempotent — a no-op once a year has been parsed.
    public func loadPublicationYear(from volumeURL: URL) async {
        guard parsedPublicationYear == nil else { return }
        parsedPublicationYear = await Self.extractPublicationYear(from: volumeURL)
    }

    /// The publication year the TEI header at `url` states, read off the main actor by the kit's
    /// `TEIPublicationYear.read(from:)`: `<publicationStmt><date @when>`'s year — the authoritative
    /// ISO publication date — falling back to the element's bare text content (e.g.
    /// `<date>2010</date>`).
    private static func extractPublicationYear(from url: URL) async -> String? {
        await Task.detached(priority: .utility) { TEIPublicationYear.read(from: url) }.value
    }

    /// What the volume's file holds of the document, and the lookups it's drawn with: what ``redrawAsClassified()``
    /// draws again. Set by `load`.
    @ObservationIgnored private var parsed: (ast: FRUSDocumentAST, lookups: ReaderLookups)?

    // MARK: - Dependencies

    public let entry: DocumentBrowserEntry
    /// Volume manifest entry used for citation generation. `nil` when not found in manifest.
    public let volumeEntry: VolumeManifestEntry?
    private let parser: FRUSDocumentParser

    /// Resolves the document's EFFECTIVE editorial-note classification — the index value with
    /// any user override applied (#279 / W-4). Injected by the hosting view (it holds the
    /// pipeline); `nil` leaves the TEI's own shape untouched.
    public var effectiveClassificationLookup:
        ((_ volumeId: String, _ documentId: String) async -> Bool?)?

    /// The TEI parse's own classification of this document — what FRUS printed. Set by `load`.
    public private(set) var parsedIsEditorialNote: Bool?

    /// The classification the document renders under — the override when one exists, else
    /// the parse. The header badge reads THIS, not the in-flight entry flag (which defaults
    /// `false` at many construction sites). Set by `load`, and by ``redrawAsClassified()``.
    public private(set) var effectiveIsEditorialNote: Bool?
    /// Person mention store for "Find all mentions" feature. Optional — `nil` if the
    /// database could not be opened at boot or in test contexts that don't need it.
    private let personMentionStore: PersonMentionStore?
    /// Shared AST window cache. When supplied, `load(volumeURL:)` serves the
    /// document from memory if a previous parse already produced it (adjacent
    /// page-turns, re-opens) and warms the cache with the parse window otherwise.
    /// `nil` (tests, previews) falls back to plain single-document parsing.
    private let astCache: DocumentASTCache?

    // MARK: - Init

    public init(
        entry: DocumentBrowserEntry,
        volumeEntry: VolumeManifestEntry?,
        parser: FRUSDocumentParser,
        personMentionStore: PersonMentionStore? = nil,
        astCache: DocumentASTCache? = nil
    ) {
        self.entry = entry
        self.volumeEntry = volumeEntry
        self.parser = parser
        self.personMentionStore = personMentionStore
        self.astCache = astCache
    }

    // MARK: - Loading

    /// Parses the document, populates lookup tables, converts to a render model,
    /// and fetches subject tags. Idempotent if already loaded.
    ///
    /// - Parameters:
    ///   - volumeURL: The volume's file.
    ///   - chaptersMissing: The chapters that are out and that the file lacks (`VolumeChapterState.missingIds`), so that a document
    ///     of one says that the copy is older than it, and not that it will be published (row L211).
    public func load(volumeURL: URL, chaptersMissing: Set<String> = []) async {
        guard renderModel == nil else { return }
        isLoading = true
        loadError = nil
        copyOutcome = .readAsUsual
        do {
            // Resolve the document AST concurrently with the SQLite glossary lookup.
            // Cache first: a previous parse window (adjacent document, re-open) makes
            // this instant. On a miss, parse a window — the target plus everything
            // before it that the SAX pass produces anyway, plus one trailing document
            // — and warm the cache with the window's tail so Read-mode page-turns in
            // either direction skip the XML entirely.
            async let astResult: FRUSDocumentAST? = { [parser, astCache, entry] in
                if let cached = await astCache?.ast(volumeId: entry.volumeId,
                                                    documentId: entry.documentId) {
                    return cached
                }
                guard let astCache else {
                    return try await parser.parseDocument(documentId: entry.documentId,
                                                          volumeURL: volumeURL)
                }
                let window = try await parser.parseDocumentWindow(
                    documentId: entry.documentId,
                    volumeURL: volumeURL,
                    trailingDocuments: 1
                )
                // Cache the tail of the window (a few documents before the target,
                // the target, and the trailing document) — not the entire prefix.
                await astCache.store(Array(window.suffix(8)), volumeId: entry.volumeId)
                return window.first { $0.documentId == entry.documentId }
            }()

            // SQLite-first persons lookup
            let persons: [PersonEntry]
            let sqlPersons = await FailureWords.passingOver("Reading a volume’s people") { try await personMentionStore?.allPersons(forVolumeId: entry.volumeId) } ?? []
            if sqlPersons.isEmpty {
                persons = (try? await parser.parsePersons(volumeURL: volumeURL)) ?? []
            } else {
                persons = sqlPersons
            }

            // SQLite-first terms lookup
            let terms: [GlossEntry]
            let sqlTerms = await FailureWords.passingOver("Reading a volume’s abbreviations") { try await personMentionStore?.allTerms(forVolumeId: entry.volumeId) } ?? []
            if sqlTerms.isEmpty {
                terms = (try? await parser.parseTerms(volumeURL: volumeURL)) ?? []
            } else {
                terms = sqlTerms
            }

            guard let ast = try await astResult else {
                // L133: the copy has no such document. The Office may have published it since the copy was downloaded.
                copyOutcome = await DocumentCopyCheck.outcome(
                    documentId: entry.documentId, volumeId: entry.volumeId, inCopy: .absent,
                    catalogueSize: volumeEntry?.sizeBytes, fileURL: volumeURL, chaptersMissing: chaptersMissing)
                loadError = DocumentLoadError.documentNotFound(entry.documentId)
                isLoading = false
                return
            }
            // L133: the Office's placeholder for a document it hadn't published when the copy was downloaded parses as a
            // division with no printed number, as a prose section does. Only those are checked, so a document opens as
            // fast as it did; and the check reads nothing more unless the copy differs from the catalogue's file.
            if ast.printedNumber == nil {
                let outcome = await DocumentCopyCheck.outcome(
                    documentId: entry.documentId, volumeId: entry.volumeId, inCopy: nil,
                    catalogueSize: volumeEntry?.sizeBytes, fileURL: volumeURL, chaptersMissing: chaptersMissing)
                if outcome == .notInYourCopy {
                    copyOutcome = outcome
                    isLoading = false
                    return
                }
            }
            // #2071: the year read from the parse as the index stores it, before an override reshapes the AST.
            sourceExplorerYear = SourceExplorerDocumentContext.year(of: ast, volumeId: entry.volumeId)
            // L165: the dateline as the index stores it, for the same reason.
            printedDateline = IndexingPipeline.extractDateline(from: ast.nodes)

            // Build lookup tables (FRUSCoreKit's `ReaderLookups`, which the web edition's reader
            // builds them with too)
            let lookups = ReaderLookups(persons: persons, terms: terms)
            personsByRef = lookups.personsByRef
            termsByRef   = lookups.termsByRef

            // L173: kept, so that a correction of the document's type can draw it again without reading it again.
            parsed = (ast, lookups)
            await draw(ast, with: lookups)

            #if DEBUG
            print("[DocumentView] Loaded \(entry.volumeId)/\(entry.documentId) " +
                  "bodyNodes=\(renderModel?.bodyNodes.count ?? 0)")
            #endif
        } catch {
            FailureWords.note(error, "Opening a document")
            loadError = error
            #if DEBUG
            print("[DocumentView] Load failed for \(entry.documentId): \(error)")
            #endif
        }
        isLoading = false
    }

    /// Draws the document again under the type it has now, once the reader has corrected it or taken the correction back
    /// (#279 / W-4, L173): the body's shape, the page's badge, and the title and citations that name a note as one.
    ///
    /// From the parse that `load` kept, so the page stays up while it's done, nothing is read again and nothing can
    /// fail. Until L173 both pages called `load` for this, which returns at once for a document already drawn. The
    /// Research rail and the index had the new type, and the page kept the old one until the document was opened again.
    ///
    /// Does nothing before the document is drawn: the load under way asks for its type itself.
    public func redrawAsClassified() async {
        guard renderModel != nil, let parsed else { return }
        await draw(parsed.ast, with: parsed.lookups)
    }

    /// Draws `parse` under the document's type, and sets what the page and its citations read from it. `load` draws
    /// what it has parsed through this, and ``redrawAsClassified()`` draws the same parse again.
    private func draw(_ parse: FRUSDocumentAST, with lookups: ReaderLookups) async {
        var ast = parse

        // #279 / W-4 (owner decision: the override restyles the body, not only the
        // metadata). The parse's own shape is recorded first — it is the restore value
        // and the "FRUS tags this as…" line — then the EFFECTIVE classification (the
        // index column, which the override replay keeps current) reshapes the AST:
        // unwrap the editorial-note container for an overridden-to-document, wrap the
        // body for an overridden-to-note. Idempotent when nothing is overridden.
        parsedIsEditorialNote = ast.isShapedAsEditorialNote
        if let lookup = effectiveClassificationLookup,
           let effective = await lookup(entry.volumeId, entry.documentId) {
            effectiveIsEditorialNote = effective
            ast = ast.applyingClassificationOverride(isEditorialNote: effective)
        } else {
            effectiveIsEditorialNote = ast.isShapedAsEditorialNote
        }

        // Extract document title from the first <head> element — through the INDEX's own
        // extractor, not a second walk (#888). This derivation used `plainText`, which
        // includes head-nested notes, so every 1955+ document's navigation title ran
        // straight on into its archival source note ("…Embassy in the Soviet Union
        // Source: Department of State, Central Foreign Policy File…") while the stored
        // header — measured over all 316,839 rows of the live index — was already clean.
        // One definition: `extractHeader` excludes footnote subtrees at any depth, and a
        // title here is now the same string the index would store.
        //
        // Resolve the canonical document number from the parsed document (the div's
        // `@n` — the history.state.gov number — with the head-text heuristic as
        // fallback) so the citation carries it regardless of how this document was
        // opened (a cross-reference tap, say, builds the entry without it). A chapter opened
        // as a page of its own has none, whatever number opens its heading (row L171).
        resolvedDocumentNumber = IndexingPipeline.documentNumber(of: ast)
        // Named by the same rule as every list (#1372): an editorial note whose printed head
        // only says *Editorial Note* — 2,560 of them — is titled *Editorial Note 2*, so the
        // title agrees with the row the reader tapped. Anything else keeps its printed head,
        // and a document with no head keeps the title it was opened with.
        let extracted = IndexingPipeline.extractHeader(from: ast.nodes)
        printedHeading = extracted.isEmpty ? nil : extracted
        let isEditorialNote: Bool = {
            if case .editorialNote? = ast.nodes.first { return true }
            return false
        }()
        if !extracted.isEmpty || isEditorialNote {
            documentTitle = DocumentDisplayTitle.text(
                .init(header: extracted.isEmpty ? nil : extracted,
                      documentNumber: resolvedDocumentNumber,
                      isEditorialNote: isEditorialNote),
                documentId: entry.documentId)
        }

        // Store plain text for summarization before converting to render model
        documentPlainText = SummarizationService.documentText(from: ast.nodes)

        // The note Source Explorer reads, where it says where the document is kept (the owner's answer 795).
        sourceNote = SourceNoteParser.sourceNote(extractSourceNote(from: ast.nodes), inVolume: entry.volumeId)

        // Convert AST → render model with the reader's lookups (FRUSCoreKit's
        // `ASTToRenderNodeConverter.init(readerOf:lookups:brokenRefs:)`): persons and terms by
        // ref, `<abbr>` text against the glossary by term name, and dead cross-references
        // degraded (issue #240) through the bundled broken-refs index.
        var converter = ASTToRenderNodeConverter(readerOf: entry.volumeId, lookups: lookups,
                                                 brokenRefs: BrokenRefsIndexStore.shared)
        renderModel = converter.convert(ast)
    }

    // MARK: - The Document as Read

    /// The document this model opened, under its own heading, number and dateline once it's read (L165, the owner's
    /// answers 732 and 742). The Mac draws it, and every citation and export cites it (``citedDocument``).
    ///
    /// A route in passes what it has. A cross-reference knows only its target's id and passes that as the heading,
    /// Citation Lookup passes the volume's id and the document's, a `frusexplorer://` link its volume's title. About
    /// half of the routes pass no number, and more pass no dateline. The parse has them all, as the index stores them,
    /// so a document reads the same whichever way it was opened. Until L165 the Mac went on drawing what was passed:
    /// `d34` in the middle of the toolbar, for *34. Letter From President Kennedy to Chairman Khrushchev*.
    ///
    /// It's the entry as passed until the document is read, and after a load that failed, when nothing better is
    /// known. Seven documents print no heading, each of them numbered, and their entry has none, whatever was passed:
    /// History can hold a stand-in 1.1 stored for one, *Exact match* among them. A section of the volume that prints
    /// none, which has no number, keeps the heading passed, unless it names the volume or only the section's ids
    /// (``readingHistoryTitle``'s rule, and the bare id). Each place that draws a heading falls back to the id in its
    /// own way.
    var entryAsRead: DocumentBrowserEntry {
        guard renderModel != nil else { return entry }
        // The parse's number alone: a window that 1.1 left open on a chapter still passes the chapter's (row L171).
        let number = resolvedDocumentNumber
        let passed = number != nil ? nil
            : ReadingHistoryTitle.documentTitle(stored: entry.header, volumeTitle: volumeEntry?.title,
                                                volumeId: entry.volumeId, documentId: entry.documentId)
        return DocumentBrowserEntry(
            documentId: entry.documentId,
            volumeId: entry.volumeId,
            documentNumber: number,
            header: printedHeading ?? (passed == entry.documentId ? nil : passed) ?? "",
            dateline: printedDateline ?? entry.dateline,
            sourceNote: entry.sourceNote,
            isEditorialNote: effectiveIsEditorialNote ?? entry.isEditorialNote,
            footnoteAnchor: entry.footnoteAnchor)
    }

    // MARK: - Reading History

    /// The title a visit to this document is recorded under: the parsed `documentTitle` when the
    /// load produced one, else the opener's `entry.header`, else `nil` — the order iOS's navigation
    /// bar uses (`DocumentView.displayTitle`), so the trail calls a document what its reader did.
    ///
    /// **Why not the header first (#1361).** The header is whatever the opener put in the entry,
    /// and openers pass labels of their own: a `frusexplorer://` link passes its VOLUME's title,
    /// the only one it has before the volume is downloaded, so every visit opened that way was
    /// recorded under the volume's name — 17 of 17 rows on the four #1081 capture simulators —
    /// while the bar showed the document's heading. History, Project Home and Continue Reading
    /// reopen a visit with its stored title as the header, so a wrong title recorded itself again
    /// on every reopen. The parsed title is known by the time this runs, and is right whichever
    /// opener was used, including ones not yet written. An editorial note has one too: since #1372
    /// a note whose printed head only says *Editorial Note* is titled *Editorial Note N*.
    ///
    /// The header remains the fallback for a document the parse gives no title — seven in the
    /// corpus have neither a head nor the note flag — and for a load that failed or never ran.
    ///
    /// **The fallback passes through the display rule** (``ReadingHistoryTitle``), so a header
    /// that only names the volume (`volumeEntry`'s manifest title) or only the visit's own
    /// `volumeId · documentId` pair is not stored, and the visit reads by its identifiers. Both
    /// reach this line for a document with no head: a `frusexplorer://` link opens it with the
    /// volume's title as its header, and the History list reopens an untitled visit with the
    /// identifier pair it drew, which would otherwise be stored as a title that the row then draws
    /// twice. Until L173 the Mac recorded a visit whatever the load's outcome, so a link, a Handoff
    /// or a History reopen into a volume that wasn't on the Mac brought them here too.
    var readingHistoryTitle: String? {
        if let documentTitle, !documentTitle.isEmpty { return documentTitle }
        return ReadingHistoryTitle.documentTitle(stored: entry.header,
                                                 volumeTitle: volumeEntry?.title,
                                                 volumeId: entry.volumeId,
                                                 documentId: entry.documentId)
    }

    /// Inserts a `ReadingHistoryEntry` into the SwiftData context.
    /// Call this once, after a load that read the document, passing the active project ID. Both
    /// platforms do: until L173 the Mac called it after every attempt. The entry's `displayTitle` is
    /// ``readingHistoryTitle`` — the parsed title, not the opener's header (#1361), and never a
    /// header that only names the volume or the identifier pair.
    ///
    /// **Honours the research-logging preference.** Until Wave R-1 this writer had no gate of
    /// any kind, so "Log Research Sessions" stopped the `SessionEvent` recorder that only the
    /// session log reads while this one — which feeds the History window, Project Home's
    /// recents, Project Leads' engaged documents, the search checklist and the storage hub's
    /// last-opened dates — kept running. A user who turned the switch off had not stopped the
    /// app remembering what they read. It now returns without inserting when logging is off.
    ///
    /// - Parameters:
    ///   - projectId: The active project, stamped onto the entry; `nil` when none is active.
    ///   - context: The context the entry is inserted into.
    ///   - defaults: The store the research-logging gate is read from. Defaults to
    ///     `.standard`; overridden only by tests.
    public func recordReadingHistory(projectId: UUID?,
                                     in context: ModelContext,
                                     defaults: UserDefaults = .standard) {
        guard AppState.isResearchLoggingEnabled(in: defaults) else {
            #if DEBUG
            print("[DocumentView] ReadingHistoryEntry suppressed (research logging off): " +
                  "\(entry.volumeId)/\(entry.documentId)")
            #endif
            return
        }
        let record = ReadingHistoryEntry(
            documentId: entry.documentId,
            volumeId: entry.volumeId,
            displayTitle: readingHistoryTitle,
            projectId: projectId
        )
        context.insert(record)
        #if DEBUG
        print("[DocumentView] ReadingHistoryEntry recorded: \(entry.volumeId)/\(entry.documentId)")
        #endif
    }

    // MARK: - Cross-Project Notes

    /// Refreshes `crossProjectNoteCount` from SwiftData.
    ///
    /// A note is "cross-project" if it is attached to this document and does NOT
    /// include the current active project in its `projectIds` list.
    public func refreshCrossProjectNoteCount(activeProjectId: UUID?, context: ModelContext) {
        let docId = entry.documentId
        let volId = entry.volumeId
        let descriptor = FetchDescriptor<ResearchNote>(
            predicate: #Predicate { note in
                note.documentId == docId && note.volumeId == volId
            }
        )
        // One copy of each note, so a note stored twice is counted and listed once (#1791).
        let all = ResearchNote.oneCopyEach((try? context.fetch(descriptor)) ?? [])
        if let pid = activeProjectId {
            let foreign = all.filter { !$0.projectIds.contains(pid) }
            crossProjectNoteCount = foreign.count
            crossProjectNotes = foreign
        } else {
            crossProjectNoteCount = 0
            crossProjectNotes = []
        }
    }

    // MARK: - Volume Navigation

    /// Looks up this document's neighbors within its volume's document order and
    /// populates `previousEntry`/`nextEntry`.
    ///
    /// Mirrors `MacDocumentView.loadDocument()`'s `prevEntry`/`nextEntry` population
    /// (queries `IndexingPipeline.readingSequence(forVolume:)`, which returns the whole
    /// volume — front matter, body, and back matter — in source order, and locates this
    /// document's index). Both platforms then navigate by appending the adjacent entry
    /// to their respective navigation stacks — macOS via bordered chevron buttons, iOS
    /// additionally via the edge-tap "page-turn" gesture in Read mode
    /// (`DocumentView.documentEdgeNavigationOverlay`).
    ///
    /// No-op if `pipeline` is `nil` or the volume has not been indexed — `previousEntry`
    /// and `nextEntry` simply remain `nil`, and dependent UI hides itself accordingly.
    ///
    /// Version history:
    ///   1.0 — Session 2026-06-07: introduced alongside DocumentView's edge-tap
    ///         previous/next document navigation (iOS Read-mode "page-turn" gesture)
    public func loadAdjacentEntries(pipeline: IndexingPipeline?) async {
        guard let pipeline else { return }
        if let docs = await FailureWords.passingOver("Reading a volume’s order", { try await pipeline.readingSequence(forVolume: entry.volumeId) }),
           let idx = docs.firstIndex(where: { $0.documentId == entry.documentId }) {
            previousEntry = idx > 0 ? docs[idx - 1] : nil
            nextEntry = idx + 1 < docs.count ? docs[idx + 1] : nil
        }
    }

    // MARK: - Summaries

    /// Loads summaries for this document from SwiftData, ordered newest-first.
    ///
    /// **The descriptor decides WHICH twenty; `ranksAbove` decides the order shown.** Before R-5
    /// P3b-6 the descriptor carried a `fetchLimit` and NO `sortBy`, so which twenty came back was
    /// undefined — this repo treats SwiftData fetch order as nondeterministic in four other places,
    /// and these rows arrive by CloudKit sync as well as local insert — and a freshly generated
    /// summary could simply be absent from the carousel. That defect had no consequence while
    /// nothing minted a second summary in one sitting; the Regenerate controls this phase adds are
    /// exactly that gesture, which is why the fix ships with them.
    ///
    /// Ordered on `createdAt`, NOT `lastModified`. The latter is a save stamp:
    /// `ModelModificationStamper` bumps it on every changed model, and two bulk paths rewrite
    /// summaries for reasons that have nothing to do with recency. Sharing
    /// `GeneratedSummary.ranksAbove` also removes a second source of truth — the carousel and the
    /// FTS summary column could otherwise name different summaries as the newest for one document.
    ///
    /// The in-memory sort is kept on purpose: SwiftData does not specify where NULLs land under a
    /// descriptor sort, and both date fields are optional, so the shown order is decided by a rule
    /// that coerces nil deterministically rather than by the store.
    ///
    /// Residue, disclosed: past twenty summaries on one document an older one is still unreachable
    /// from the carousel, and the review sheet's unlimited query will report a larger count than the
    /// carousel can step through.
    public func loadSummaries(context: ModelContext) {
        let docId = entry.documentId
        let volId = entry.volumeId
        var descriptor = FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate { s in
                // Dedicated headnote drafts (Composer redesign) belong to a collection entry's
                // headnote, not the document's summary carousel.
                s.documentId == docId && s.volumeId == volId && !s.isHeadnoteDraft
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse),
                     SortDescriptor(\.lastModified, order: .reverse)]
        )
        descriptor.fetchLimit = 20
        summaries = ((try? context.fetch(descriptor)) ?? []).sorted(by: GeneratedSummary.ranksAbove)
        activeSummaryIndex = 0
    }

    /// Reloads the carousel while keeping the reader where they were, unless a summary arrived.
    ///
    /// `loadSummaries` resets `activeSummaryIndex` to 0, which is right after a generation — the
    /// newest sorts first, so 0 IS the new summary. It is wrong for every other reason the review
    /// sheet bumps `revisionReviewToken`: marking a change reviewed, moving a highlight, editing a
    /// note. Those write nothing to the carousel, and R-5 P3b-7's first cut still sent the reader
    /// back to the first of a dozen summaries on each one.
    ///
    /// The rule is the count: if it grew, something was inserted and index 0 shows it; otherwise
    /// the previously-active summary is found again by id, so a row inserted or removed elsewhere
    /// in the array cannot silently shift the selection onto a different summary.
    public func reloadSummariesPreservingSelection(context: ModelContext) {
        let previousId = activeSummary?.id
        let previousCount = summaries.count
        loadSummaries(context: context)
        guard summaries.count <= previousCount,
              let previousId,
              let index = summaries.firstIndex(where: { $0.id == previousId }) else { return }
        activeSummaryIndex = index
    }

    /// Generates a summary for the current document using the given prompt and provider.
    ///
    /// Creates a `SummarizationPromptSnapshot` on the main actor before crossing into
    /// the `SummarizationService` actor, satisfying Swift 6 Sendable requirements.
    /// Reloads `summaries` and resets `activeSummaryIndex` to 0 on completion.
    ///
    /// The work is a ``SummaryRun``, which the reader can stop (L197, #2422), and ``follow(_:context:)`` takes what it comes
    /// to.
    func generateSummary(
        prompt: SummarizationPrompt,
        provider: any SummarizationProvider,
        service: SummarizationService,
        activeProjectId: UUID?,
        context: ModelContext
    ) async {
        guard !documentPlainText.isEmpty, !isSummarizing else { return }
        summarizationError = nil

        let run = SummaryRuns.shared.start(
            volumeId: entry.volumeId,
            documentId: entry.documentId,
            documentText: documentPlainText,
            // Build snapshot on main actor before crossing actor boundary
            prompt: SummarizationPromptSnapshot(from: prompt),
            provider: provider,
            service: service,
            activeProjectId: activeProjectId)
        await follow(run, context: context)
    }

    /// Follows the summary of this document that's being made, if there is one: ``follow(_:context:)``, for a reader that
    /// opened during it (``summaryToFollow``).
    ///
    /// - Parameter context: The context to read the summaries from.
    func followSummary(context: ModelContext) {
        guard let run = summaryRun else { return }
        Task { await follow(run, context: context) }
    }

    /// Waits for a summary of this document that's being made, and takes what it comes to: the new summary, which is then
    /// the one shown, or the reason that there is none (L197, #2422).
    ///
    /// Any page or sheet may have started it. So a page that's opened again meanwhile ends as the page that started it
    /// does. A run that was stopped changes nothing here: no error is shown, and the summary on the screen stays.
    ///
    /// - Parameters:
    ///   - run: The run (``summaryRun``). It may have ended already.
    ///   - context: The context to read the summaries from.
    func follow(_ run: SummaryRun, context: ModelContext) async {
        guard run !== followedRun else { return }
        followedRun = run
        let end = await run.ended { end in
            switch end {
            case .finished:
                self.loadSummaries(context: context)
            case .stopped:
                break
            case .failed(let reason):
                // Surface the failure to the UI — a guardrail rejection, model-busy
                // condition, or oversized document previously looked like "the spinner
                // stopped and nothing happened". A guardrail stop or refusal arrives as
                // `SummarizationError.contentRefused`, whose description is the plain
                // sentence (#1765).
                self.summarizationError = reason
            }
        }
        #if DEBUG
        print("[SummarizationUI] Summary of \(entry.volumeId)/\(entry.documentId): \(end)")
        #endif
    }

    // MARK: - Person Mention Count

    /// Fetches and stores the number of indexed documents that mention `person`, along with
    /// the person's resolved rollup id (`selectedPersonRollupId`) for rollup-scoped search.
    /// Resets to 0 / `nil` if `personMentionStore` is nil (e.g. during testing).
    public func loadPersonMentionCount(for person: PersonEntry) async {
        selectedPersonIsUnread = nil
        guard let store = personMentionStore else {
            selectedPersonMentionCount = 0
            selectedPersonRollupId = nil
            return
        }
        // Cross-corpus count via the person's rollup (resolved from this document's volume + ref).
        // The per-volume TEI `ref` collides across volumes, so an unscoped count would conflate
        // unrelated people; fall back to the correct same-volume count if the rollup isn't built yet.
        do {
            if let rollup = try await store.rollupEntry(forVolumeId: entry.volumeId, ref: person.ref) {
                selectedPersonMentionCount = rollup.mentionCount
                selectedPersonRollupId = rollup.rollupId
            } else {
                selectedPersonMentionCount = try await store.documentCount(volumeId: entry.volumeId, ref: person.ref)
                selectedPersonRollupId = nil
            }
        } catch {
            (selectedPersonMentionCount, selectedPersonRollupId) = (0, nil)
            selectedPersonIsUnread = FailureWords.peopleNotRead(error, "Counting the documents that mention a person")
        }
    }
}

// MARK: - Source Note Extraction

/// Searches `nodes` for a FRUS provenance note.
///
/// Delegates to `IndexingPipeline.extractSourceNote(from:)` — the canonical
/// implementation of the frus-sources locator chain (Source Explorer Phase 1) — so
/// the note displayed in the document Source sheet is byte-identical to the note the
/// indexing pipeline stores in `document_cache.source_note` and parses into
/// `document_sources`. See that method's documentation for the priority order and
/// the `[Source: …]` wrapper normalisation.
func extractSourceNote(from nodes: [FRUSASTNode]) -> String? {
    IndexingPipeline.extractSourceNote(from: nodes)
}

// MARK: - DocumentLoadError

/// Why the reader couldn't load a document.
public enum DocumentLoadError: ReadableError {
    /// The copy of the volume on this device holds no document with this identifier. Both readers say so in
    /// their own words, and offer the update where the copy is older (`DocumentNotInCopyView`, L133).
    case documentNotFound(String)

    /// Whether this is `documentNotFound`.
    public var isDocumentNotFound: Bool {
        if case .documentNotFound = self { return true }
        return false
    }

    public var errorDescription: String? {
        switch self {
        case .documentNotFound:
            return String(localized: "document.error.notFound",
                          defaultValue: "This document isn’t in the copy of its volume on this device.")
        }
    }

    /// What a reader says of a document that didn't open: the error's own sentence, and that the volume's file couldn't be
    /// opened for any other. The load reads nothing else that can fail (row L198, issue 2403; the owner's answer 977).
    static func text(of error: any Error) -> String {
        (error as? any ReadableError)?.errorDescription ?? FailureWords.volumeFileNotOpened
    }
}
