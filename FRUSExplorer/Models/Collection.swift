// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - Collection

/// A user-curated ordered list of FRUS documents.
///
/// Collections are used for export (PDF/HTML, Session 22), citation management,
/// and sharing related documents across a research project. Like research notes,
/// collections can carry multiple project tags and follow the same cross-project
/// visibility rules.
///
/// `documentEntries` is a relationship to `CollectionEntry` records. Entries are
/// ordered by `CollectionEntry.sortOrder`. Deleting a `Collection` cascades to
/// delete all its entries.
///
/// ## `lastModified`
/// Stamped at **save time** by `ModelModificationStamper`, and used by CloudKit last-write-wins
/// conflict resolution. The `didSet` observers below do **not** fire — the `@Model` macro discards
/// property observers — and are left pending a mechanical sweep. Editing an entry updates the
/// entry's own `lastModified`; the collection is not touched in that case.
@Model final class Collection {

    // MARK: - Identity

    var id: UUID = UUID()

    // MARK: - Content

    var name: String = "" {
        didSet { lastModified = .now }
    }

    var note: String? {
        didSet { lastModified = .now }
    }

    // MARK: - Front Matter (Authoring Phase 4)

    /// Optional subtitle rendered under the collection title on exported title pages.
    /// `nil` (the default) renders nothing, so pre-Phase-4 exports are byte-identical.
    var subtitle: String? {
        didSet { lastModified = .now }
    }

    /// Optional author/byline rendered on exported title pages (e.g. the researcher's name;
    /// the editor defaults it from the active `Project` name, but it is freely editable).
    /// `nil` (the default) renders nothing.
    var authorLine: String? {
        didSet { lastModified = .now }
    }

    /// Optional introduction rendered as the first prose flow of an export, before the
    /// table of contents' documents. Always the plain-text projection of the introduction —
    /// the fallback for plain contexts and the source when no rich formatting exists
    /// (the same plain-projection pattern as `CollectionEntry.text`/`richText`).
    var introductionText: String? {
        didSet { lastModified = .now }
    }

    /// Rich-text form of the introduction, stored as **RTF** `Data` (the
    /// `CollectionEntry.richText` pattern). `nil` when the introduction has no rich
    /// formatting; `introductionText` is kept in sync as the plain-text projection.
    var introductionRichText: Data? {
        didSet { lastModified = .now }
    }

    /// When `true`, exports append a colophon page (how/when the artifact was produced).
    /// Defaults to `false` so collections that never opt in export exactly as today.
    var includeColophon: Bool = false {
        didSet { lastModified = .now }
    }

    /// When `true`, exports stamp the **active project**'s name (and research question, if any) onto
    /// the title page (#377 Phase 4). Off by default so the project — and especially the research
    /// question — is never disclosed on a shared/published artifact unless the researcher opts in.
    /// The toggle is persisted per-collection, but the *value* stamped is the project active at
    /// export time (like the `authorLine` placeholder), not a value stored here.
    var includeProjectProvenance: Bool = false {
        didSet { lastModified = .now }
    }

    /// When `true`, exports append the **method appendix** — the queries run under the active
    /// project, with the scope each ran under and how its count must be read (M-2).
    ///
    /// Off by default, and for a stronger reason than its two siblings: the appendix carries the
    /// *text of every search* the researcher ran on this project. That is the point of it — Wave R
    /// decision D5 keeps the trail precisely so a claim of absence can be checked — but it is also
    /// exactly the kind of thing that must never appear on a shared artifact by accident.
    ///
    /// Narrowed to the active project at export time, never the whole trail. See
    /// ``QueryMethodAppendix/scoped(toProject:)``.
    var includeMethodAppendix: Bool = false {
        didSet { lastModified = .now }
    }

    // MARK: - Project Tags

    /// IDs of `Project` records this collection is visible in.
    var projectIds: [UUID] = [] {
        didSet { lastModified = .now }
    }

    // MARK: - Smart Collection

    /// When non-nil, this collection is a "smart collection" — its documents are resolved
    /// dynamically at export time by executing the `SavedSearch` with this ID.
    /// Static `documentEntries` are ignored during export when this is set.
    var savedSearchId: UUID? {
        didSet { lastModified = .now }
    }

    // MARK: - Composition (persisted export-content settings)

    /// These describe *what the exported product contains* — the editorial decisions that
    /// used to be re-chosen ephemerally in the export sheet (before Session-… Phase 1a).
    /// They are edited in the collection manager and read by
    /// `CollectionExportOptions.init(composing:)` at export time, so a collection's composition is
    /// stable and re-exportable to any format.
    /// Enum-backed fields store the `rawValue` for CloudKit compatibility.

    /// Default document-body depth for exports — a `CollectionBodyDepth` raw value
    /// (`"full"`, `"summaryOnly"`, `"index"`). Per-entry overrides may refine it (Phase 1b).
    var defaultBodyDepth: String = "full" {
        didSet { lastModified = .now }
    }

    /// Footnote inclusion style for exports — a `CollectionFootnoteStyle` raw value
    /// (`"none"`, `"sourceNoteOnly"`, `"all"`).
    ///
    /// **Legacy field (Authoring Phase 5).** Superseded as the read surface by the
    /// `includeFootnotes`/`includeSourceNote` Bool pair, but it is a synced field on
    /// fielded builds, so it is never deleted or re-purposed: the effective setters keep
    /// writing a best-fit raw value here so old readers and old devices behave sensibly.
    var footnoteStyle: String = "all" {
        didSet { lastModified = .now }
    }

    /// Whether exported documents include their footnotes (Authoring Phase 5).
    /// `nil` (every pre-Phase-5 collection) means "derive from the legacy
    /// `footnoteStyle`" — see `effectiveIncludeFootnotes`, the read surface.
    /// Prefer the effective accessors; write through them so `footnoteStyle` stays
    /// consistent for old readers.
    var includeFootnotes: Bool? {
        didSet { lastModified = .now }
    }

    /// Whether exported documents append their archival source note (Authoring Phase 5).
    /// `nil` (every pre-Phase-5 collection) means "derive from the legacy
    /// `footnoteStyle`" — see `effectiveIncludeSourceNote`, the read surface.
    /// Prefer the effective accessors; write through them so `footnoteStyle` stays
    /// consistent for old readers.
    var includeSourceNote: Bool? {
        didSet { lastModified = .now }
    }

    /// The effective "include footnotes" flag: the stored Bool when set, else the value
    /// derived from the legacy `footnoteStyle` (`all` → `true`; `sourceNoteOnly`/`none` →
    /// `false`) — so an untouched collection composes exactly as it always has.
    ///
    /// Setting writes **both** stored Bools (freezing the currently-derived pair so a
    /// later `footnoteStyle` rewrite cannot shift the other flag) **and** a best-fit
    /// `footnoteStyle` raw value for old readers — see `bestFitFootnoteStyleRawValue`.
    var effectiveIncludeFootnotes: Bool {
        get { includeFootnotes ?? Self.derivedFootnoteFlags(fromStyleRawValue: footnoteStyle).footnotes }
        set { writeFootnoteFlags(footnotes: newValue, sourceNote: effectiveIncludeSourceNote) }
    }

    /// The effective "include archival source note" flag: the stored Bool when set, else
    /// the value derived from the legacy `footnoteStyle` (`sourceNoteOnly` → `true`;
    /// `all`/`none` → `false`). Setting mirrors `effectiveIncludeFootnotes`.
    var effectiveIncludeSourceNote: Bool {
        get { includeSourceNote ?? Self.derivedFootnoteFlags(fromStyleRawValue: footnoteStyle).sourceNote }
        set { writeFootnoteFlags(footnotes: effectiveIncludeFootnotes, sourceNote: newValue) }
    }

    /// Maps a legacy `footnoteStyle` raw value to the Bool pair it always meant: FRUSCoreKit's
    /// `CollectionFootnoteStyle.derivedFlags(fromStyleRawValue:)` since FRUS Explorer Light's S18b, which a
    /// collection's values read too.
    static func derivedFootnoteFlags(fromStyleRawValue raw: String) -> (footnotes: Bool, sourceNote: Bool) {
        CollectionFootnoteStyle.derivedFlags(fromStyleRawValue: raw)
    }

    /// The best-fit legacy `footnoteStyle` raw value for a Bool pair: FRUSCoreKit's
    /// `CollectionFootnoteStyle.bestFitRawValue(footnotes:sourceNote:)` since FRUS Explorer Light's S18b.
    static func bestFitFootnoteStyleRawValue(footnotes: Bool, sourceNote: Bool) -> String {
        CollectionFootnoteStyle.bestFitRawValue(footnotes: footnotes, sourceNote: sourceNote)
    }

    /// Writes the Bool pair and the best-fit legacy `footnoteStyle` in one step — the
    /// single write path used by both effective setters.
    private func writeFootnoteFlags(footnotes: Bool, sourceNote: Bool) {
        includeFootnotes = footnotes
        includeSourceNote = sourceNote
        footnoteStyle = Self.bestFitFootnoteStyleRawValue(footnotes: footnotes, sourceNote: sourceNote)
    }

    /// Table-of-contents label style for exports — a `CollectionToCStyle` raw value
    /// (`"citation"`, `"headerAndDateline"`).
    var tocStyle: String = "citation" {
        didSet { lastModified = .now }
    }

    /// When `true`, user highlights are annotated inline in exported document bodies.
    var applyHighlights: Bool = false {
        didSet { lastModified = .now }
    }

    /// When `true`, attached research notes appear below each document in exports.
    var includeNotes: Bool = true {
        didSet { lastModified = .now }
    }

    /// When `true`, a word-cloud overview is prepended to PDF, HTML and Word exports
    /// (`ExportFormat.drawsWordCloud`).
    var includeWordCloud: Bool = false {
        didSet { lastModified = .now }
    }

    /// The collection-level default for per-document headnotes (Composer redesign): a document
    /// entry whose `includeHeadnote` is `nil` (Default) inherits this. `false` by default, so
    /// existing collections render exactly as before. Set from the composition "Headnotes" control.
    var defaultIncludeHeadnote: Bool = false {
        didSet { lastModified = .now }
    }

    /// The `SummarizationPrompt.id` used when the body depth is `"summaryOnly"`.
    var summaryPromptId: UUID? {
        didSet { lastModified = .now }
    }

    // MARK: - The collection's own facts (L43)

    /// The style every citation in the collection's exports prints in, a `CitationStyle` raw value (`"historyAtState"`,
    /// `"chicago"`, `"turabian"`): at a document's head, in a contents row, in a passage's source line, on the *See also*
    /// line and in the apparatus blocks (L43; the Collections design's §6). `nil`, which every collection made before
    /// L43 holds, and a value this build does not know, read as History at State, so such a collection prints as it
    /// did. A new collection takes the style chosen in Settings ▸ Display (decision 160; ``applyNewCollectionDefaults(citationStyle:)``).
    ///
    /// A build that knows this field sends it with every save of the record, a `nil` included, and a `nil` erases the
    /// value another device set (L43's prep run, 2026-11-27). A device updated from 1.0 holds `nil` until iCloud
    /// re-sends the record, which it did at the first launch both times it was tried online; R12 tries the update
    /// opened offline (decision 231).
    var citationStyle: String? {
        didSet { lastModified = .now }
    }

    /// Which line leads a document that has no title of the author's, a `CollectionDocumentPlan.Opening` raw value:
    /// `"citation"`, as 1.0 opens every document, or `"volumeHeading"`, the volume's heading with the citation a small
    /// line above it (L43; the design's §3.3). `nil`, which every collection made before L43 holds, reads as the citation
    /// leading, so such a collection prints as it did. A new collection opens on the volume's heading (decision 159).
    var opening: String? {
        didSet { lastModified = .now }
    }

    /// The collection's own words for the labels its exports print over the author's material and the apparatus, as
    /// one JSON object from a label's name to its text (`CollectionWording`): *Contents*, *Headnote*, *Summary*,
    /// *Research Note*, *See also* and the eight blocks' titles (L43; the design's §5.2 and §7.3). `nil` reads as the
    /// app's words. It is read and written as a plain map, so a build that does not know a label's name carries it
    /// through an edit of another (`CollectionWording.updating(_:with:)`).
    var labelsJSON: String? {
        didSet { lastModified = .now }
    }

    /// Whether a document's *See also* line, which lists the documents it cites that are also in the collection, prints
    /// for documents that do not set it and whose section does not (L43; decision 164's sixth candidate, "See also for
    /// the collection"). `false`, 1.0's behaviour for every collection, by default.
    var defaultIncludeRelatedDocuments: Bool = false {
        didSet { lastModified = .now }
    }

    // MARK: - The page (L48)

    /// Where the collection's exports break the page between documents, a `CollectionDocumentBreak` raw value:
    /// `"newPage"`, each document on a new page, or `"runOn"` (L48; the Collections design's §8.1, candidate 7). `nil`,
    /// which every collection made before L48 holds, reads as each format's own: the PDF a new page for
    /// each document, the printed web page a new page after each document (L112), Word none (J28). A value this build
    /// does not know, a later build's, reads as `nil` too.
    ///
    /// The collection's, not the device's (the owner's answer of 2026-11-27, "Split by who it follows"), so it syncs and
    /// travels in the collection's file. The page's third choice, its paper, is the device's
    /// (`CollectionPaperSizeMemory`). Like L43's facts, a build that knows the field sends it with every save.
    var documentBreak: String? {
        didSet { lastModified = .now }
    }

    /// Whether the collection's Word file numbers its pages, at the foot of each (L48). `false`, 1.0's, by default. The
    /// PDF numbers every page whatever this says, and a printed web page's page numbers are the browser's.
    var pageNumbersInWord: Bool = false {
        didSet { lastModified = .now }
    }

    /// Whether the collection's exports number its documents themselves, *Item 1*, *Item 2* and so on, over each document and
    /// in every list that names one (L193; the owner's answer 764; `CollectionDocumentNumbering`). `false`, 1.1's, by default.
    ///
    /// Like L43's facts, a build that knows the field sends it with every save. An older build does not know it and leaves it
    /// alone, so a collection edited on a device that hasn't been updated keeps it. A device updated while it is offline holds
    /// `false` until iCloud re-sends the record, and an edit made there first sends that `false`. In Production since 2027-01-01.
    var numbersDocuments: Bool = false {
        didSet { lastModified = .now }
    }

    /// A plain-language sentence of what this collection's settings export (Composer redesign 5), e.g. "Exports an AI
    /// summary of each document, with headnotes, your notes, and footnotes.": the *collection defaults*, which a document's
    /// override can differ from. It captions the iPhone editor's Collection settings row where no template matches; until
    /// L35 the export sheet showed it, whose sentence is now written from what the export prints (`CollectionExportSentence`).
    var compositionSummarySentence: String {
        let lead: String
        switch CollectionBodyDepth(rawValue: defaultBodyDepth) ?? .full {
        case .full:
            lead = String(localized: "collection.export.summary.lead.full",
                          defaultValue: "Exports the full text of each document")
        case .summaryOnly:
            lead = String(localized: "collection.export.summary.lead.summary",
                          defaultValue: "Exports an AI summary of each document")
        case .index:
            lead = String(localized: "collection.export.summary.lead.index",
                          defaultValue: "Exports a citation-only index")
        case .selectedPassages:
            lead = String(localized: "collection.export.summary.lead.passages",
                          defaultValue: "Exports the passages chosen from each document")
        }
        var included: [String] = []
        if defaultIncludeHeadnote {
            included.append(String(localized: "collection.export.summary.headnotes", defaultValue: "headnotes"))
        }
        if includeNotes {
            included.append(String(localized: "collection.export.summary.notes", defaultValue: "your notes"))
        }
        if effectiveIncludeFootnotes {
            included.append(String(localized: "collection.export.summary.footnotes", defaultValue: "footnotes"))
        }
        if effectiveIncludeSourceNote {
            included.append(String(localized: "collection.export.summary.sourceNotes", defaultValue: "source notes"))
        }
        if applyHighlights {
            included.append(String(localized: "collection.export.summary.highlights", defaultValue: "highlights"))
        }
        if includeWordCloud {
            included.append(String(localized: "collection.export.summary.wordCloud", defaultValue: "a word-cloud overview"))
        }
        guard !included.isEmpty else { return lead + "." }
        let list = ListFormatter.localizedString(byJoining: included)
        return String(format: String(localized: "collection.export.summary.with %1$@ %2$@",
                                     defaultValue: "%1$@, with %2$@."), lead, list)
    }

    // MARK: - Entries

    /// Ordered document entries. Sorted by `CollectionEntry.sortOrder` at display time.
    ///
    /// Optional for CloudKit schema compatibility — always non-nil in practice.
    /// Use `documentEntries ?? []` when iterating.
    ///
    /// `deleteRule: .nullify` is required for CloudKit sync compatibility — cascade delete
    /// rules are not supported by CloudKit. Callers must delete associated `CollectionEntry`
    /// records explicitly before deleting the parent `Collection`.
    @Relationship(deleteRule: .nullify, inverse: \CollectionEntry.collection)
    var documentEntries: [CollectionEntry]? {
        didSet { lastModified = .now }
    }

    // MARK: - Timestamps

    /// Optional for CloudKit schema compatibility — always non-nil in practice.
    var createdAt: Date?
    /// Optional for CloudKit schema compatibility — always non-nil in practice.
    var lastModified: Date?

    // MARK: - Initializer

    init(
        name: String,
        note: String? = nil,
        projectIds: [UUID] = []
    ) {
        self.id = UUID()
        self.name = name
        self.note = note
        self.projectIds = projectIds
        let now = Date.now
        createdAt = now
        lastModified = now

        #if DEBUG
        print("[SwiftData] Collection created: \(id) '\(name)'")
        #endif
    }
}

// MARK: - CollectionEntryKind

// `CollectionEntryKind` moved to FRUSCoreKit for FRUS Explorer Light (S17b), unchanged but public, with
// the rules that read an entry's kind there: `FRUSCoreKit/Models/CollectionEntryKind.swift`.

// MARK: - CollectionEntry

/// A single item in a `Collection` — a document, a section heading, or a prose block — with
/// an explicit sort order.
///
/// `collectionId` carries the parent collection's `id` for reference without
/// requiring the full `Collection` object to be in memory. The relationship
/// to the parent collection is managed by `Collection.documentEntries`.
///
/// `researchNoteId` optionally links a specific `ResearchNote` to this entry,
/// used in export to include the note alongside the document.
///
/// Version history:
///   1.0 — Session 04: initial implementation
///   1.1 — Session 128: added `selectedNoteIds` for multi-note per-entry selection;
///          `researchNoteId` retained for backward compatibility
///   1.2 — Session 153: removed `includeDocumentBody` (moved to export-level `CollectionBodyDepth`)
///   1.3 — Collections rework Phase 1b: added `bodyDepthOverride` (per-entry body depth)
///   1.4 — Collections rework Phase 3a: added `kind` + `text` (heterogeneous entries:
///          document / section heading / editorial prose block)
///   1.5 — Collections rework Phase 3b: added `richText` (rich-text prose body, an encoded
///          `AttributedString`; `text` retained as the plain-text projection)
///   1.6 — Authoring Phase 1: unknown `kind` raw values read as `.unrecognized` instead of
///          `.document` (mixed-build CloudKit sync guard); the setter never persists it
///   1.7 — Authoring Phase 4: added `level` (heading nesting depth, default 1) — the tree is
///          level-encoded on the flat list; `sortOrder` semantics are untouched
///   1.8 — Authoring Phase 5: added `includeHeadnote` (default `false`) + `headnoteSummaryId`
///          — an opt-in italic abstract (a chosen `GeneratedSummary`) rendered above the
///          document body in exports/preview; defaults reproduce pre-Phase-5 output exactly
///   1.9 — Authoring Phase 5 (excerpts): added the `.excerpt` kind and its anchoring
///          fields `excerptStart`/`excerptEnd`/`excerptRenderingVersion`/`excerptColorTag`
///          — all additive and optional (nil on every existing entry), copied from the
///          source highlight/selection at creation. Per decision A9 the frozen `text`
///          is the rendering source of truth today; the anchors make precision slicing
///          a later rendering-only flip
///   1.10 — Authoring Phase 5 (overrides): per-entry composition overrides —
///          `applyHighlightsOverride`, `includeNotesOverride`, `includeSourceNoteOverride`,
///          `includeFootnotesOverride`, `summaryPromptIdOverride`, `selectedHighlightIds`
///          (A8), and `includeRelatedDocuments` (A10). All optional-or-defaulted;
///          `nil`/empty on every existing entry, reproducing pre-override behavior
///          exactly. On a `.heading` entry the same fields act as **section-level
///          defaults** for the documents it owns. Resolution happens in exactly one
///          place — `CollectionContentResolver`, via the `CollectionOutline` ancestor
///          cascade (entry override → nearest ancestor heading → collection default)
///   1.11 — Authoring Phase 6 (generated apparatus): added the `.generated` kind +
///          `generatedBlockType` (a `CollectionGeneratedBlockType` raw value) — a
///          placeable apparatus block (bibliography / chronology / sources & archives /
///          persons index / thematic index, decision A11). Additive and optional (`nil`
///          on every existing entry); generated entries use no other content fields, and
///          block rows are re-resolved from the collection's documents at every resolve,
///          never stored. Old builds see the kind as `.unrecognized` (inert)
///   1.12 — Collections Manager M2 (D5): `selectedNoteIds` empty now means **all** of the
///          document's notes (mirroring `selectedHighlightIds`), not none — so enabling
///          notes on an untouched entry exports them and future notes auto-flow in. No
///          schema/format change; the ids are still never serialized into
///          `.fruscollection`. Resolution lives in `CollectionContentResolver` and the
///          native-export closure; both honor empty = all
///   1.13 — Collections Manager M3 (D4): added `titleOverride` (document entries only) — a
///          shared plain-text override driving **both** the ToC label and the export
///          heading. Additive/optional (`nil` on every existing entry, unchanged output).
///          Unlike the id-set overrides it **is** portable content, so it travels in
///          `.fruscollection`; a non-empty value promotes the file to `formatVersion 2`
///          while untouched entries stay byte-identical. No `minimumReaderVersion` bump —
///          a v1 reader ignoring the key degrades to the derived title
///   1.14 — L43: `dateLine`, the author's date line under a title (decision 163), and `headnoteDefault`, a section's
///          headnote default, read on headings only (decision 164; the third review's J24). Both optional and `nil`
///          on every existing entry, which prints as before
@Model final class CollectionEntry {

    // MARK: - Identity

    var id: UUID = UUID()

    // MARK: - Parent Relationship

    /// Back-reference to the owning `Collection`. Required by CloudKit sync (all relationships must have inverses).
    /// Managed by `Collection.documentEntries`; do not set directly.
    var collection: Collection?

    /// The parent `Collection.id`. Carried explicitly for fast lookups that don't need the full collection graph.
    var collectionId: UUID = UUID() {
        didSet { lastModified = .now }
    }

    // MARK: - Document Reference

    var documentId: String = "" {
        didSet { lastModified = .now }
    }

    var volumeId: String = "" {
        didSet { lastModified = .now }
    }

    // MARK: - Title Override (Collections Manager M3)

    /// Per-entry title override (decision D4) — plain text that replaces the *derived*
    /// document title in **both** the collection table-of-contents label **and** the
    /// top-of-document export heading. `nil`/empty (every existing entry) uses the derived
    /// default (the source note header, else the citation, else `"{volumeTitle} — {documentId}"`),
    /// so untouched entries render exactly as before.
    ///
    /// **Document entries only.** Section headings edit their own title inline via
    /// `CollectionHeadingRow`; the heading inspector variant does not expose this field.
    ///
    /// One shared field (not separate ToC/heading overrides): the name is deliberately
    /// generic so a future ToC-vs-heading split is a *purely additive* field, not a
    /// migration. Unlike `selectedHighlightIds`/`selectedNoteIds` this **is** portable
    /// content (plain text, no device-local UUIDs), so it **travels in `.fruscollection`
    /// files** — a non-empty value makes an entry a v2 feature (the serializer emits
    /// `formatVersion 2`); an entry without one keeps the file byte-identical to pre-M3.
    var titleOverride: String? {
        didSet { lastModified = .now }
    }

    /// The author's date line for a document they have given a title (L43; decision 163): "Moscow, 22 February 1946",
    /// printed under the title, above the citation and the words *As published:*. It is the author's, beside the
    /// volume's own dateline, which still prints. It prints only under a title that prints (J41): a document whose
    /// title is cleared keeps its date line, which the inspector shows, and no export prints it until a title is given
    /// again. `nil` (every existing entry) prints none. Document entries only.
    var dateLine: String? {
        didSet { lastModified = .now }
    }

    // MARK: - Ordering

    /// Position within the parent collection. Lower values appear first.
    var sortOrder: Int = 0 {
        didSet { lastModified = .now }
    }

    // MARK: - Outline Level (Authoring Phase 4)

    /// Heading nesting depth, meaningful on `.heading` entries only (documents/prose
    /// ignore it). Defaults to `1`, so every pre-Phase-4 heading — and every heading a
    /// user never indents — renders exactly as today.
    ///
    /// **Level-encoding rationale.** The section tree is *derived*, never stored: the
    /// entry list stays flat with global `sortOrder` retained, and `CollectionOutline`
    /// (the single linearizer) computes the tree from heading levels. This is explicitly
    /// *not* a parent-pointer scheme, because fielded builds reindex `sortOrder` globally
    /// `0..<n` on every move — re-scoping that synced field's semantics to sibling order
    /// would corrupt structure across mixed-build iCloud accounts. Nesting is UI-capped
    /// at `CollectionOutline.maxLevel` (3); a synced value outside `1...3` (from a future
    /// build or a merge) is clamped at read time by `CollectionOutline`, never migrated —
    /// degradation is a flattened heading, never corruption.
    var level: Int = 1 {
        didSet { lastModified = .now }
    }

    // MARK: - Optional Note Link

    /// An optional `ResearchNote.id` included with this entry in exports.
    /// Retained for backward compatibility. When `selectedNoteIds` is non-empty,
    /// it takes precedence over this field during export resolution.
    var researchNoteId: UUID? {
        didSet { lastModified = .now }
    }

    /// IDs of `ResearchNote` records to include with this entry in exports (decision D5,
    /// mirroring `selectedHighlightIds`). **Empty means all of the document's research
    /// notes** — the write-on-first-deselect convention: an untouched entry keeps the
    /// empty set, so future notes on the document auto-flow into exports, and the set is
    /// only populated once the user deselects a specific note in the inspector. The
    /// legacy single-note `researchNoteId` link is honored only while `selectedNoteIds`
    /// is empty *and* `researchNoteId` is set (an un-migrated entry). CloudKit-compatible
    /// (same pattern as `Collection.projectIds`); like `selectedHighlightIds`, note ids
    /// are meaningful across the author's own synced devices but are **never serialized
    /// into `.fruscollection` files** (a recipient lacks the referenced notes).
    ///
    /// > **D5 behavior change (2026-07-04).** Empty previously meant "no notes." It now
    /// > means "all notes," matching `selectedHighlightIds`. Existing untouched-note
    /// > entries therefore gain their notes on the next export when notes are enabled —
    /// > the one intentional export-default change of the Collections Manager M2 program,
    /// > applied with no data migration (empty is never written until the first deselect).
    var selectedNoteIds: [UUID] = [] {
        didSet { lastModified = .now }
    }

    // MARK: - Composition Override

    /// Per-entry document-body depth — a `CollectionBodyDepth` raw value that overrides the
    /// collection's `defaultBodyDepth` for this one document. `nil` means "use the collection
    /// default", letting a single collection mix full documents, summaries, and citation-only
    /// entries into one product (Collections rework Phase 1b).
    var bodyDepthOverride: String? {
        didSet { lastModified = .now }
    }

    // MARK: - Composition Overrides (Authoring Phase 5)

    /// Per-entry override of the collection's `applyHighlights` composition flag.
    /// `nil` (every existing entry) inherits — the nearest ancestor heading's override
    /// when one is set, else the collection default. On a `.heading` entry this is the
    /// section-level default for the documents it owns. Resolved only by
    /// `CollectionContentResolver` via the `CollectionOutline` cascade.
    var applyHighlightsOverride: Bool? {
        didSet { lastModified = .now }
    }

    /// Per-entry override of the collection's `includeNotes` composition flag
    /// (`nil` = inherit; section default on headings — see `applyHighlightsOverride`).
    var includeNotesOverride: Bool? {
        didSet { lastModified = .now }
    }

    /// Per-entry override of the collection's effective include-source-note flag
    /// (`nil` = inherit; section default on headings — see `applyHighlightsOverride`).
    var includeSourceNoteOverride: Bool? {
        didSet { lastModified = .now }
    }

    /// Per-entry override of the collection's effective include-footnotes flag
    /// (`nil` = inherit; section default on headings — see `applyHighlightsOverride`).
    /// Like the collection-level flag, footnote gating applies where footnote rendering
    /// is gated — the shared HTML renderer and the live preview (the PDF/DOCX footnote
    /// gap predates this field and is deliberately unchanged).
    var includeFootnotesOverride: Bool? {
        didSet { lastModified = .now }
    }

    /// Per-entry override of the collection's `summaryPromptId` — which summarization
    /// prompt supplies this document's `.summaryOnly` body and headnote-fallback pick.
    /// `nil` = inherit (section default on headings — see `applyHighlightsOverride`).
    var summaryPromptIdOverride: UUID? {
        didSet { lastModified = .now }
    }

    /// IDs of the `DocumentHighlight` records to include when highlights apply to this
    /// entry (decision A8, mirroring `selectedNoteIds`). **Empty means all highlights**
    /// — the pre-override behavior — so every existing entry is unchanged. Highlight ids
    /// are meaningful across the author's own CloudKit-synced devices; they are
    /// deliberately **never serialized into `.fruscollection` files** (the referenced
    /// highlights don't travel, so a recipient's export falls back to all-their-highlights
    /// semantics).
    var selectedHighlightIds: [UUID] = [] {
        didSet { lastModified = .now }
    }

    /// Per-entry opt-in for the related-documents line (decision A10): when it resolves
    /// `true`, exports append a "See also:" citation line listing the documents this one
    /// cross-references **that are also in the collection** (in-collection targets only —
    /// bounded and meaningful, never the full cross-reference fan-out). `nil` (every
    /// existing entry) inherits the nearest ancestor heading's value, else **off** — the
    /// collection has no related-documents default, so untouched collections are
    /// unchanged. Section default on headings — see `applyHighlightsOverride`.
    var includeRelatedDocuments: Bool? {
        didSet { lastModified = .now }
    }

    // MARK: - Headnote (Authoring Phase 5)

    /// Per-document headnote opt-in (Composer redesign: `nil` = Default = inherit the collection's
    /// `defaultIncludeHeadnote`; `true` = on; `false` = off). When effectively on, exports and the
    /// live preview render an italic abstract (a `GeneratedSummary`) **above** the document body —
    /// a headnote, versus the body-depth `summaryOnly` summary-*instead-of*-body. Was a non-optional
    /// `Bool` (default `false`) through Authoring Phase 5; widened to optional so a collection-level
    /// default can cascade like the other overrides. Existing entries migrate to their stored value
    /// (explicit on/off), so nothing renders differently.
    var includeHeadnote: Bool? {
        didSet { lastModified = .now }
    }

    /// The specific `GeneratedSummary.id` to render as this entry's headnote. `nil` with
    /// `includeHeadnote == true` falls back to a stored summary for the document
    /// (preferring one generated with the collection's `summaryPromptId`).
    var headnoteSummaryId: UUID? {
        didSet { lastModified = .now }
    }

    /// A section's headnote default (L43; decision 164; the third review's J24), **read on headings only**: the value a
    /// document in the section whose `includeHeadnote` is `nil` (Default) takes, before the collection's
    /// `defaultIncludeHeadnote`. `nil` follows the enclosing section, else the collection.
    ///
    /// It is a field of its own, and not `includeHeadnote` read on a heading, because headings made under the builds of
    /// 2026-07-01 to 07-11, and their copies, hold an explicit `includeHeadnote == false` that no screen ever showed, and
    /// no pass can tell it from a value set on purpose: read as a section's default it would switch headnotes off under
    /// a collection that has them on.
    var headnoteDefault: Bool? {
        didSet { lastModified = .now }
    }

    // MARK: - Excerpt Anchors (Authoring Phase 5)

    /// UTF-16 start offset of the excerpted passage within the source document's
    /// flat text (the `DocumentHighlight.startOffset` coordinate space), copied from the
    /// source highlight/selection when the excerpt was created. `nil` when the creation
    /// path had no offsets (e.g. a footnote selection reported text only).
    ///
    /// **Decision A9.** The frozen `text` is the excerpt's rendering source of truth
    /// today; these anchors are stored at creation — they are free to capture — so a
    /// precision styled slice of the render model stays a later rendering-only decision.
    var excerptStart: Int? {
        didSet { lastModified = .now }
    }

    /// UTF-16 end offset (exclusive) of the excerpted passage — see
    /// `excerptStart` for the coordinate space and the A9 rationale. `nil` when the
    /// creation path had no offsets.
    var excerptEnd: Int? {
        didSet { lastModified = .now }
    }

    /// The source document's `renderingVersion` at excerpt creation (the
    /// `DocumentHighlight.renderingVersion` scheme: a 16-char SHA-256 prefix over the
    /// render model's flat text + converter version). A future precision-rendering flip (A9) compares it
    /// against the current document version to decide whether the offsets still align.
    ///
    /// **Read since R-5 P3b-4** (design Q-7 f), though still never at render time: the volume-update
    /// review sheet compares it against the document's current version through
    /// `ExcerptReview.capture`, so a quotation can say it was taken from an earlier version of the
    /// text. That is a statement about provenance and not about the rendering — the frozen `text`
    /// remains the excerpt's rendering source of truth, per decision A9, so nothing on screen
    /// changes when this value goes stale.
    ///
    /// `nil` when unavailable at creation, which is COMMON rather than exceptional: both selection
    /// paths write it only when the selection reported offsets, and a footnote selection reports
    /// text alone. So absence means *this is how the quotation was taken*, never *the text moved*.
    var excerptRenderingVersion: String? {
        didSet { lastModified = .now }
    }

    /// The source highlight's `colorTag`, one of `HighlightColor`'s words, when
    /// the excerpt was created from a `DocumentHighlight` — renderers use it as the
    /// quote block's accent. `nil` for excerpts created from a plain text selection.
    var excerptColorTag: String? {
        didSet { lastModified = .now }
    }

    // MARK: - Entry Kind (Phase 3a)

    /// What this entry contributes to the composed collection — a `CollectionEntryKind` raw
    /// value. Defaults to `"document"` so every existing entry stays a document. A `"heading"`
    /// starts a section; a `"prose"` is an editorial note block; an `"excerpt"` is a frozen
    /// quotation (Phase 5); a `"generated"` is a placeable apparatus block (Phase 6).
    /// Heading/prose entries use `text` and ignore `documentId`/`volumeId`; excerpt
    /// entries use `text` (the passage) AND `documentId`/`volumeId` (provenance);
    /// generated entries use only `generatedBlockType`. Stored raw for CloudKit
    /// compatibility.
    var kind: String = "document" {
        didSet { lastModified = .now }
    }

    // MARK: - Generated Block (Authoring Phase 6)

    /// Which apparatus block a `.generated` entry produces — a
    /// `CollectionGeneratedBlockType` raw value (`"bibliography"` / `"chronology"` /
    /// `"archivalSources"` / `"personsIndex"` / `"thematicIndex"`). `nil` on every other
    /// kind (and on every pre-Phase-6 entry). Only the TYPE is ever stored: the block's
    /// rows are computed from the collection's resolved document set at resolve time, so
    /// they always reflect the current documents and the current device's data. A raw
    /// value this build doesn't know (written by a newer version) leaves the entry inert
    /// — shown as an unsupported block and skipped by resolve/export, never misread.
    var generatedBlockType: String? {
        didSet { lastModified = .now }
    }

    /// The section title (for a `heading` entry), the editorial body (for a `prose` entry),
    /// or the frozen verbatim passage (for an `excerpt` entry, Phase 5).
    /// `nil` for document entries. Always the plain-text form — a fallback for plain contexts
    /// and the source for a `prose` entry with no rich formatting.
    var text: String? {
        didSet { lastModified = .now }
    }

    /// Rich-text form of a `prose` entry's body, stored as **RTF** `Data`. `nil` for
    /// headings/documents and for plain prose; `text` is kept in sync as the plain-text
    /// projection so search and plain renderers keep working. Entries written by a Phase 3b
    /// build (or synced from one) instead hold that era's JSON-encoded `AttributedString` —
    /// readers go through `ProseRichText`/`CollectionProse`, which decode both formats and
    /// migrate legacy blobs to RTF (`ProseRichText.migrateLegacyJSONIfNeeded`).
    var richText: Data? {
        didSet { lastModified = .now }
    }

    /// Typed accessor for `kind` (not persisted; `kind` is the stored raw value).
    /// An unknown raw value — written by a newer app version — reads as `.unrecognized`
    /// rather than silently becoming a junk `.document`.
    var entryKind: CollectionEntryKind {
        get { CollectionEntryKind(rawValue: kind) ?? .unrecognized }
        set {
            // `.unrecognized` is a decode fallback; persisting its raw value would
            // round-trip as an unknown kind on every other device. Never write it.
            guard newValue != .unrecognized else { return }
            kind = newValue.rawValue
        }
    }

    // MARK: - Timestamps

    /// Optional for CloudKit schema compatibility — always non-nil in practice.
    var createdAt: Date?
    /// Optional for CloudKit schema compatibility — always non-nil in practice.
    var lastModified: Date?

    // MARK: - Initializer

    init(
        collectionId: UUID,
        documentId: String,
        volumeId: String,
        sortOrder: Int,
        researchNoteId: UUID? = nil,
        selectedNoteIds: [UUID] = []
    ) {
        self.id = UUID()
        self.collectionId = collectionId
        self.documentId = documentId
        self.volumeId = volumeId
        self.sortOrder = sortOrder
        self.researchNoteId = researchNoteId
        self.selectedNoteIds = selectedNoteIds
        let now = Date.now
        createdAt = now
        lastModified = now

        #if DEBUG
        print("[SwiftData] CollectionEntry created: \(id) doc=\(volumeId)/\(documentId)")
        #endif
    }
}

// MARK: - Collection Manager scope filter

extension Collection {
    /// The Collection Manager's default scope (issue #213): both the iOS `CollectionListView`
    /// and the macOS `MacCollectionManagerView` open showing collections from *every* project.
    /// Kept here (rather than inline in each view's `@State`) so a single test can pin the
    /// default and catch a silent revert to project-scoped.
    static let managerDefaultShowAllCollections = true

    /// Applies the Collection Manager's project-scope filter shared by the iOS
    /// `CollectionListView` and the macOS `MacCollectionManagerView`, so both surfaces
    /// agree on which collections are visible for a given scope.
    ///
    /// - Parameters:
    ///   - all: every collection (typically the `@Query` result, newest-first).
    ///   - activeProjectId: the currently active project, or `nil` in Global Context.
    ///   - showAll: the user's scope override. When `true` (the default in both managers as
    ///     of issue #213) every collection is shown regardless of project association.
    /// - Returns: `all` when `showAll` is set or there is no active project; otherwise only
    ///   collections tagged to `activeProjectId`.
    static func visibleCollections(_ all: [Collection],
                                   activeProjectId: UUID?,
                                   showAll: Bool) -> [Collection] {
        guard let projectId = activeProjectId, !showAll else { return all }
        return all.filter { $0.projectIds.contains(projectId) }
    }
}

// MARK: - Document count (#1358)

extension Collection {
    /// How many documents this collection contains: its `.document` entries.
    ///
    /// `documentEntries` holds every entry of every kind — document, section heading, prose
    /// block, excerpt, generated apparatus block and a newer build's unrecognised kind — so its
    /// `count` is not a document count. The Collections list read it as one, and a collection of
    /// six documents under two headings with one prose block was listed as "9 documents" (#1358);
    /// the macOS manager's picker, picker label and Manage Collections rows printed the same
    /// number. The Collections list row, the Add to Collection picker and those three macOS sites
    /// read this instead (so did `GlobalContextView`, deleted unpresented by lane HYG), and
    /// `CodingStandardsAuditTests.collectionCountsReadDocumentCount` refuses a raw entry count
    /// under `Collections/` and `ProjectContext/`.
    ///
    /// It counts ENTRIES, so a document added twice counts twice — the composition as authored.
    /// The iOS editor's caption, the macOS detail pane's caption (`MacCollectionManagerView`), the
    /// export sheet and the preview count `.document` entries the same way, inline; a filtered
    /// count is not what the audit refuses, so nothing keeps those copies
    /// in line with this one. Two surfaces deliberately answer a different question and keep a
    /// rule of their own:
    ///  - the Research sidebar's per-collection number counts the DISTINCT documents its row
    ///    opens, excerpts included (`ResearchDocumentAggregation.distinctDocumentKeys`);
    ///  - Project Home's collections sheet (`ProjectCollectionsEditor.collectionInfo`, in
    ///    `ProjectHomeView.swift`) counts DISTINCT `.document` keys with non-empty ids, because
    ///    those are what seed the project's leads (`ProjectLeadsService.collectionSeedKeys`).
    ///
    /// So a collection holding one document twice reads one more on the Collections tab than in
    /// either of those.
    var documentCount: Int {
        (documentEntries ?? []).count { $0.entryKind == .document }
    }
}

// MARK: - A new collection's facts (L43)

extension Collection {
    /// Gives a collection the reader has just made what a new collection starts with (L43): the volume's heading leading
    /// each document (decision 159), and the citation style chosen in Settings ▸ Display (decision 160). 1.0's other
    /// settings stay as the model's defaults give them. A collection that arrives any other way, by Duplicate, from a
    /// collection file, from a research export or as a smart collection's snapshot, keeps what it carries; one made
    /// before L43, or by 1.0, carries neither, and reads as the citation leading in History at State.
    ///
    /// Both values are written, so CloudKit makes both fields from the first collection a reader makes.
    ///
    /// - Parameter citationStyle: The style chosen in Settings ▸ Display (`CitationStyle.current`).
    func applyNewCollectionDefaults(citationStyle: CitationStyle) {
        opening = CollectionDocumentPlan.Opening.volumeHeading.rawValue
        self.citationStyle = citationStyle.rawValue
    }
}

// MARK: - Duplication (#300)

extension Collection {
    /// Creates an independent, fully-editable deep copy of this collection and inserts it — with a
    /// copy of every entry and each entry's own headnote draft — into `context`. Every setting is
    /// copied: the composition, the front matter, the title page's colophon, project stamp and query
    /// log (the last two since #1996), the headnote default and the smart-collection link. Ids are new
    /// throughout, so the original is untouched and the two share no state (#300). Returns the new
    /// collection; the caller saves the context.
    @discardableResult
    func duplicate(in context: ModelContext) -> Collection {
        let base = name.isEmpty
            ? String(localized: "collection.untitled.name", defaultValue: "Untitled Collection")
            : name
        let copy = Collection(
            name: String(format: String(localized: "collection.duplicate.name %@",
                                        defaultValue: "%@ copy"), base),
            note: note,
            projectIds: projectIds)

        // Front matter (Authoring Phase 4)
        copy.subtitle = subtitle
        copy.authorLine = authorLine
        copy.introductionText = introductionText
        copy.introductionRichText = introductionRichText
        copy.includeColophon = includeColophon
        // The title page's project stamp and the query log (#1996), which the copy dropped.
        copy.includeProjectProvenance = includeProjectProvenance
        copy.includeMethodAppendix = includeMethodAppendix

        // Smart-collection link
        copy.savedSearchId = savedSearchId

        // Composition (persisted export-content settings)
        copy.defaultBodyDepth = defaultBodyDepth
        copy.footnoteStyle = footnoteStyle
        copy.includeFootnotes = includeFootnotes
        copy.includeSourceNote = includeSourceNote
        copy.tocStyle = tocStyle
        copy.applyHighlights = applyHighlights
        copy.includeNotes = includeNotes
        copy.includeWordCloud = includeWordCloud
        copy.defaultIncludeHeadnote = defaultIncludeHeadnote
        copy.summaryPromptId = summaryPromptId

        // The collection's own facts (L43)
        copy.citationStyle = citationStyle
        copy.opening = opening
        copy.labelsJSON = labelsJSON
        copy.defaultIncludeRelatedDocuments = defaultIncludeRelatedDocuments

        // The page's two choices the collection keeps (L48)
        copy.documentBreak = documentBreak
        copy.pageNumbersInWord = pageNumbersInWord

        // The collection's own numbers for its documents (L193)
        copy.numbersDocuments = numbersDocuments

        context.insert(copy)

        // Deep-copy every entry in order, preserving all per-entry overrides.
        for entry in (documentEntries ?? []).sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let e = CollectionEntry(
                collectionId: copy.id,
                documentId: entry.documentId,
                volumeId: entry.volumeId,
                sortOrder: entry.sortOrder,
                researchNoteId: entry.researchNoteId,
                selectedNoteIds: entry.selectedNoteIds)
            e.collection = copy
            e.titleOverride = entry.titleOverride
            e.dateLine = entry.dateLine
            e.headnoteDefault = entry.headnoteDefault
            e.level = entry.level
            e.kind = entry.kind
            e.text = entry.text
            e.richText = entry.richText
            e.bodyDepthOverride = entry.bodyDepthOverride
            e.applyHighlightsOverride = entry.applyHighlightsOverride
            e.includeNotesOverride = entry.includeNotesOverride
            e.includeSourceNoteOverride = entry.includeSourceNoteOverride
            e.includeFootnotesOverride = entry.includeFootnotesOverride
            e.summaryPromptIdOverride = entry.summaryPromptIdOverride
            e.selectedHighlightIds = entry.selectedHighlightIds
            e.includeRelatedDocuments = entry.includeRelatedDocuments
            e.includeHeadnote = entry.includeHeadnote
            e.headnoteSummaryId = entry.headnoteSummaryId
            e.generatedBlockType = entry.generatedBlockType
            e.excerptStart = entry.excerptStart
            e.excerptEnd = entry.excerptEnd
            e.excerptRenderingVersion = entry.excerptRenderingVersion
            e.excerptColorTag = entry.excerptColorTag
            context.insert(e)
            // Give the copy its own headnote draft (remaps headnoteSummaryId when the source's is a
            // draft; a real document summary stays shared). #300 full-independence.
            GeneratedSummary.duplicateHeadnoteDraft(from: entry, to: e, in: context)
        }

        #if DEBUG
        print("[Collection] Duplicated \(id) → \(copy.id) with \(documentEntries?.count ?? 0) entries")
        #endif
        return copy
    }
}

// MARK: - Deletion (#1823)

extension Collection {
    /// Deletes this collection from `context` with what belongs to it alone: every entry — documents, section headings,
    /// note blocks, passages and apparatus blocks — and each entry's own headnote draft. The caller saves.
    ///
    /// `documentEntries` is `.nullify` for CloudKit, so a bare `context.delete(self)` would leave every entry behind,
    /// pointing at no collection. The documents an entry names, and the reader's notes, highlights and document summaries,
    /// are not the collection's and stay (`GeneratedSummary.deleteHeadnoteDraft(for:in:)` deletes only a draft).
    func deleteWithChildren(in context: ModelContext) {
        GeneratedSummary.deleteHeadnoteDrafts(for: self, in: context)
        for entry in documentEntries ?? [] { context.delete(entry) }
        context.delete(self)
    }
}

// MARK: - CollectionDeletion

/// What deleting a collection asks first, on every surface that deletes one (#1823): the iPhone and iPad Collections list
/// (swipe, the row's menu, and Edit's Delete), and the Mac Collections window's Manage Collections sheet and Collection
/// menu.
///
/// A delete takes the collection's section headings, note blocks and headnotes with it, which are the reader's own
/// writing, and reaches the reader's other devices once they sync, so it asks, as deleting an Archives Visit does. Before
/// #1823 the iOS list's swipe deleted at once, and the Mac's only delete was the same swipe on a trackpad.
///
/// Version history:
///   1.0 — #1823: initial implementation
enum CollectionDeletion {

    /// The dialog's title: "Delete “Cold War Readers”?" for one collection, "Delete 3 collections?" for more, and
    /// "Delete Collection?" for none.
    ///
    /// - Parameters:
    ///   - collections: The collections the dialog deletes.
    ///   - locale: The locale that groups the number; the user's own unless a test passes one.
    static func title(for collections: [Collection], locale: Locale = .autoupdatingCurrent) -> String {
        // A dialog redraws once more as it closes, after the caller has emptied what it was deleting.
        if collections.isEmpty {
            return String(localized: "collection.delete.confirm.title.none", defaultValue: "Delete Collection?")
        }
        if collections.count == 1, let only = collections.first {
            let name = CollectionEditorNaming.listName(savedName: only.name)
            return String(localized: "collection.delete.confirm.title.named",
                          defaultValue: "Delete “\(name)”?")
        }
        return CountCopy.phrase(
            collections.count,
            one: String(localized: "collection.delete.confirm.title.one", defaultValue: "Delete %@ collection?"),
            many: String(localized: "collection.delete.confirm.title.many", defaultValue: "Delete %@ collections?"),
            locale: locale)
    }

    /// The dialog's message: what goes with the collection, and what stays.
    ///
    /// - Parameter count: How many collections the dialog deletes.
    static func message(count: Int) -> String {
        count == 1
            ? String(localized: "collection.delete.confirm.message.one",
                     defaultValue: "Its section headings, note blocks and headnotes go with it, on your other devices too once they sync. The documents in it, and your notes and highlights on them, stay.")
            : String(localized: "collection.delete.confirm.message.many",
                     defaultValue: "Their section headings, note blocks and headnotes go with them, on your other devices too once they sync. The documents in them, and your notes and highlights on them, stay.")
    }

    /// The dialog's destructive button, and the menu items and swipe action that open the dialog.
    static var action: String {
        String(localized: "common.delete", defaultValue: "Delete")
    }

    /// Deletes `collections` with their children (`Collection.deleteWithChildren(in:)`) and saves `context`.
    static func delete(_ collections: [Collection], in context: ModelContext) {
        for collection in collections { collection.deleteWithChildren(in: context) }
        try? context.save()
    }
}

// MARK: - CollectionEditorNaming

/// The collection editor's naming rules are FRUSCoreKit's (`FRUSCoreKit/Collections/CollectionEditorNaming.swift`);
/// the sort of SwiftData collections by the names their rows print stays here, beside the model it sorts.
extension CollectionEditorNaming {

    /// `collections` in the order a list of them reads: by `listOrder`, then by id, so two collections that print the
    /// same name keep one order from render to render.
    static func sortedByListName(_ collections: [Collection]) -> [Collection] {
        collections.sorted {
            let order = listOrder($0.name, $1.name)
            return order != .orderedSame ? order == .orderedAscending : $0.id.uuidString < $1.id.uuidString
        }
    }
}

// MARK: - SmartCollectionRule

/// What a collection linked to a saved search takes by hand, and what the app prints of one where it would print a
/// count (#1619).
///
/// A smart collection's preview, every export, its Archives Visit list and its static snapshot come from its saved
/// search (`CollectionContentResolver.smartRefs(for:)`), which never reads the documents, section headings, note blocks
/// and highlighted passages a reader adds by hand. The Add to Collection picker stopped taking them in #1593, with
/// `sentence` under the collection's name. The two editors went on taking them, listing and counting them and leaving
/// them out of everything the collection produced, and both Collections lists printed a smart collection's count of
/// them: "0 documents" for a search that returns hundreds. The owner's decision of 2026-10-11 (decision 4 of that day's
/// plan of record): the editors refuse them with the picker's sentence, and the lists mark the collection as smart.
///
/// - **What is refused:** Add Documents, Add Section Heading, Add Note Block, Add Highlighted Passages and an entry
///   inspector's Insert as Excerpt, in the iOS editor (`CollectionEditorView`, whose `macBody` is also the Mac's New
///   Collection sheet) and the Mac's Collections window (`CollectionDetailPane`, and its Collection menu through
///   `CollectionDetailCommandActions`). Each control is disabled or left out, and the three appends the editors share
///   (`CollectionDocumentDiscovery.appendEntries`, `CollectionEntryOrdering.appendBlock`, `CollectionExcerpts.append`)
///   write nothing to a smart collection.
/// - **What is not:** a generated apparatus block. The resolver builds a smart collection's bibliography, chronology,
///   sources, persons and thematic index from its own `.generated` entries, over the search's documents.
/// - **What stays until the reader removes it:** entries a collection held before it was linked. Everything it produces
///   leaves them out (`leavesOut`), and they count again once the search is unlinked. Since decision 22 of the
///   2026-10-14 plan of record both editors list them apart, under a dimmed heading that says why they are not part of
///   the smart collection (`entriesFromBeforeLinkHeading`), with a button that removes them once the reader confirms
///   (`CollectionEntryOrdering.removeEntriesFromBeforeLink`). Nothing removes them otherwise.
///
/// Pure, and beside the model as `CollectionEditorNaming` is, so `SmartCollectionRuleTests` calls what the views call.
///
/// Version history:
///   1.0 — #1619: initial implementation; `sentence` moved here from `CollectionPickerRow` (#1593)
///   1.1 — #1619, decision 22: `leavesOut` and `entriesFromBeforeLink`, and the words of the editors' group of entries
///         from before the link
enum SmartCollectionRule {

    /// Whether a collection whose saved-search link is `savedSearchId` takes documents, section headings, note blocks
    /// and highlighted passages added by hand: only when it has no link.
    static func takesHandAddedEntries(savedSearchId: UUID?) -> Bool {
        savedSearchId == nil
    }

    /// Whether a collection whose saved-search link is `savedSearchId` leaves an entry of `kind` out of everything it
    /// produces: a document, section heading, note block or passage in a collection linked to a saved search, which the
    /// resolver never reads (`CollectionContentResolver.resolveSmartItems`). A smart collection takes none of those by
    /// hand, so such an entry is one it held before it was linked.
    ///
    /// Its generated apparatus is part of it, and so is an entry of a kind this build does not know, which a newer build
    /// wrote and may count; neither is left out. A collection with no link leaves out nothing.
    static func leavesOut(_ kind: CollectionEntryKind, savedSearchId: UUID?) -> Bool {
        guard savedSearchId != nil else { return false }
        switch kind {
        case .document, .heading, .prose, .excerpt: return true
        case .generated, .unrecognized: return false
        }
    }

    /// The entries of `outline` that a collection linked by `savedSearchId` leaves out (`leavesOut`), in the outline's
    /// order: a smart collection's entries from before its link. Empty for a collection with no link.
    static func entriesFromBeforeLink(in outline: [CollectionEntry], savedSearchId: UUID?) -> [CollectionEntry] {
        outline.filter { leavesOut($0.entryKind, savedSearchId: savedSearchId) }
    }

    /// The dimmed heading both editors print over a smart collection's entries from before its link
    /// (`SmartCollectionEntriesFromBeforeLink`).
    static var entriesFromBeforeLinkHeading: String {
        String(localized: "collection.smart.earlier.heading",
               defaultValue: "Not part of the smart collection: added before it was linked to its saved search.")
    }

    /// The button under those entries, and the destructive action of the dialog it opens.
    static var removeEntriesFromBeforeLink: String {
        String(localized: "collection.smart.earlier.remove", defaultValue: "Remove These Entries")
    }

    /// The title of the dialog that asks before those entries are removed.
    static var removeEntriesFromBeforeLinkTitle: String {
        String(localized: "collection.smart.earlier.remove.confirm.title", defaultValue: "Remove These Entries?")
    }

    /// The dialog's message, which says how many entries go: "Removes the 3 entries added before…".
    ///
    /// - Parameters:
    ///   - count: How many entries the button removes.
    ///   - locale: The locale that groups the number; the user's own unless a test passes one.
    static func removeEntriesFromBeforeLinkMessage(count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "collection.smart.earlier.remove.confirm.message.one",
                        defaultValue: "Removes the entry added before this collection was linked to its saved search."),
            many: String(localized: "collection.smart.earlier.remove.confirm.message.many",
                         defaultValue: "Removes the %@ entries added before this collection was linked to its saved search."),
            locale: locale)
    }

    /// What the group prints for a note block from before the link that holds no text.
    static var emptyNoteBlock: String {
        String(localized: "collection.smart.earlier.emptyNote", defaultValue: "Empty note block")
    }

    /// What a smart collection is, in one sentence: the line under its name in the Add to Collection picker
    /// (`CollectionPickerRow.caption`) and the first row of its Contents in both editors.
    static var sentence: String {
        String(localized: "collection.picker.smart",
               defaultValue: "Smart collection. Its documents come from its saved search.")
    }

    /// What the Collections list, the Mac window's collection picker and its Manage Collections rows print for a smart
    /// collection where they print an ordinary collection's document count, and since #1687 Project Home's Collections
    /// sheet, on every platform.
    static var listLabel: String {
        String(localized: "collection.smart.listLabel", defaultValue: "Smart collection")
    }
}

// MARK: - The values a collection maps to (FRUS Explorer Light, S18b)

extension CollectionEntryExport {

    /// The entry's values, every stored field as stored: what the research data export writes
    /// (`ResearchDataExporter.makeEnvelope`) and what FRUSCoreKit resolves a collection from
    /// (`CollectionContentAssembly`), writes a `.fruscollection` file from and snapshots a smart
    /// collection into. `kind` is the stored raw value, so a kind a newer build wrote travels as written
    /// rather than as `.unrecognized`.
    init(_ entry: CollectionEntry) {
        self.init(
            id: entry.id,
            documentId: entry.documentId,
            volumeId: entry.volumeId,
            sortOrder: entry.sortOrder,
            researchNoteId: entry.researchNoteId,
            selectedNoteIds: entry.selectedNoteIds,
            createdAt: entry.createdAt,
            lastModified: entry.lastModified,
            kind: entry.kind,
            level: entry.level,
            text: entry.text,
            richText: entry.richText,
            excerptStart: entry.excerptStart,
            excerptEnd: entry.excerptEnd,
            excerptRenderingVersion: entry.excerptRenderingVersion,
            excerptColorTag: entry.excerptColorTag,
            generatedBlockType: entry.generatedBlockType,
            titleOverride: entry.titleOverride,
            bodyDepthOverride: entry.bodyDepthOverride,
            applyHighlightsOverride: entry.applyHighlightsOverride,
            includeNotesOverride: entry.includeNotesOverride,
            includeSourceNoteOverride: entry.includeSourceNoteOverride,
            includeFootnotesOverride: entry.includeFootnotesOverride,
            summaryPromptIdOverride: entry.summaryPromptIdOverride,
            selectedHighlightIds: entry.selectedHighlightIds,
            includeRelatedDocuments: entry.includeRelatedDocuments,
            includeHeadnote: entry.includeHeadnote,
            headnoteSummaryId: entry.headnoteSummaryId,
            dateLine: entry.dateLine,
            headnoteDefault: entry.headnoteDefault
        )
    }
}

extension CollectionExport {

    /// The collection's values with `entries`, its front matter, composition and settings each as
    /// stored, the two footnote flags `nil` where the collection has not set them: what the research data
    /// export writes and FRUSCoreKit reads a collection from.
    ///
    /// - Parameters:
    ///   - collection: The collection.
    ///   - entries: Its entries' values, or none where only its settings are asked for.
    ///   - typedTexts: Whether to read what the reader types in the collection's settings: its name, note, subtitle, author line
    ///     and introduction. `false` leaves them empty, for what a view works out from the other settings (L192). Whatever a view
    ///     reads draws it again when it changes, so a copy with the name in it was made again at each letter of the name (#2409).
    init(_ collection: Collection, entries: [CollectionEntryExport], typedTexts: Bool = true) {
        self.init(
            id: collection.id,
            name: typedTexts ? collection.name : "",
            note: typedTexts ? collection.note : nil,
            projectIds: collection.projectIds,
            savedSearchId: collection.savedSearchId,
            entries: entries,
            createdAt: collection.createdAt,
            lastModified: collection.lastModified,
            subtitle: typedTexts ? collection.subtitle : nil,
            authorLine: typedTexts ? collection.authorLine : nil,
            introductionText: typedTexts ? collection.introductionText : nil,
            introductionRichText: typedTexts ? collection.introductionRichText : nil,
            includeColophon: collection.includeColophon,
            includeProjectProvenance: collection.includeProjectProvenance,
            includeMethodAppendix: collection.includeMethodAppendix,
            defaultBodyDepth: collection.defaultBodyDepth,
            footnoteStyle: collection.footnoteStyle,
            includeFootnotes: collection.includeFootnotes,
            includeSourceNote: collection.includeSourceNote,
            tocStyle: collection.tocStyle,
            applyHighlights: collection.applyHighlights,
            includeNotes: collection.includeNotes,
            includeWordCloud: collection.includeWordCloud,
            defaultIncludeHeadnote: collection.defaultIncludeHeadnote,
            summaryPromptId: collection.summaryPromptId,
            citationStyle: collection.citationStyle,
            opening: collection.opening,
            labelsJSON: collection.labelsJSON,
            defaultIncludeRelatedDocuments: collection.defaultIncludeRelatedDocuments,
            documentBreak: collection.documentBreak,
            pageNumbersInWord: collection.pageNumbersInWord,
            numbersDocuments: collection.numbersDocuments
        )
    }

    /// The collection's values with its own entries, in `sortOrder`.
    init(_ collection: Collection) {
        self.init(collection, entries: (collection.documentEntries ?? [])
            .sorted { $0.sortOrder < $1.sortOrder }
            .map(CollectionEntryExport.init))
    }
}
