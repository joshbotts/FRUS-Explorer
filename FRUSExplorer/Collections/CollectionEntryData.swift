// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - CollectionDateSortScope

/// The two scopes the "Sort by Date" control offers, surfaced identically on the macOS
/// manager ribbon and the iPad/iOS toolbar.
///
/// - ``wholeCollection`` — the original (and default) behavior: documents flow through the
///   fixed structural anchors in ONE global chronology, so a document can cross a heading
///   boundary into a neighboring section.
/// - ``withinSections`` — documents sort by date *within* their heading-delimited section
///   only, and never cross a heading. When the collection has no headings, this is
///   identical to ``wholeCollection``.
enum CollectionDateSortScope: CaseIterable, Sendable {
    /// Sort every document into one global chronology (documents may cross headings).
    case wholeCollection
    /// Sort documents chronologically within each heading-delimited section only.
    case withinSections

    /// The localized menu-item title for this scope.
    var displayLabel: String {
        switch self {
        case .wholeCollection:
            return String(localized: "collection.sort.date.scope.whole",
                          defaultValue: "Across the Whole Collection")
        case .withinSections:
            return String(localized: "collection.sort.date.scope.sections",
                          defaultValue: "Within Each Section")
        }
    }

    /// A one-line help/tooltip clarifying the scope's effect.
    var helpText: String {
        switch self {
        case .wholeCollection:
            return String(localized: "collection.sort.date.scope.whole.help",
                          defaultValue: "Order every document into one chronology — a document may move past a section heading")
        case .withinSections:
            return String(localized: "collection.sort.date.scope.sections.help",
                          defaultValue: "Order documents chronologically within each section — documents stay under their heading")
        }
    }

    /// The SF Symbol paired with this scope's menu item.
    var systemImage: String {
        switch self {
        case .wholeCollection: return "arrow.up.arrow.down"
        case .withinSections:  return "list.bullet.indent"
        }
    }
}

// MARK: - CollectionEntryData

/// Shared data plumbing for the two collection managers (iOS `CollectionEditorView` and
/// macOS `MacCollectionManagerView`): bulk-loads per-document display data (headers and
/// ISO dates) and provides the canonical date sort, so both platforms render identical
/// entry rows and sort identically.
///
/// Version history:
///   1.0 — Authoring Phase 1 (Session 2026-07-02): extracted from the macOS pane-level
///          loader and `sortByDate`; iOS previously showed bare ids and sorted by volume
///          dates only
///   1.1 — Sort modes (Collections): `sortedByDate` gains a `withinSections` scope. When
///          false (the default) the global path is byte-identical to 1.0; when true the
///          flat entry list is partitioned into heading-delimited runs and the global
///          sort is applied to each run independently, so documents never cross a heading.
///          A shared `CollectionDateSortScope` enum drives the two UI surfaces.
///   1.2 — #1406: `documentNumbers(for:appState:)` loads the printed numbers the macOS rows
///          label documents with
///   1.3 — L89 (#2136): `readerEntry(for:headers:numbers:)`, the reader's entry both collection views open a
///          document with: its heading as its row shows it, where it carried the title override, else the id
enum CollectionEntryData {

    /// Bulk-loads document headers (from `document_cache` via `CrossReferenceStore`) and
    /// per-document ISO dates (from `document_dates`) for the given entries, keyed by
    /// `"volumeId/documentId"`. Documents from unindexed volumes are simply absent from
    /// the returned maps; callers fall back to ids / volume dates.
    @MainActor
    static func load(
        for entries: [CollectionEntry],
        appState: AppState
    ) async -> (headers: [String: String], dates: [String: String]) {
        let keys = entries.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        var headers: [String: String] = [:]
        var dates: [String: String] = [:]
        if let store = appState.crossReferenceStore,
           let h = try? await store.documentHeaders(for: keys) {
            headers = h
        }
        if let pipeline = appState.indexingPipeline,
           let d = try? await pipeline.datesByDocumentKey(keys) {
            dates = d
        }
        return (headers, dates)
    }

    /// The reader's entry for a collection entry's document, as both collection views open it: the iOS editor's reading
    /// chain and its iPhone drill-in, and the Mac manager's window (#755). It carries the document's heading as the index
    /// stores it, the heading the view's row shows, and the printed number the Mac's row shows, so the reader, the Mac
    /// window's centre (`MacDocumentPrincipalTitle`) among them, names the document as Browse and Search open it (L89;
    /// #2136). Until L89 it carried the entry's title override, else the document's id, so the centre read the
    /// collection's title for the document, or its bare id.
    ///
    /// The title override is the collection's name for the document, which its export prints, never its heading. A
    /// document whose heading the view does not hold, its volume not indexed or the rows' headings not yet loaded, opens
    /// with none, which every reader names by the document's id, as it names a cross-reference's target opened with none.
    ///
    /// - Parameters:
    ///   - entry: The collection entry whose document opens.
    ///   - headers: The headings the view's rows show, keyed `"volumeId/documentId"` (``load(for:appState:)``).
    ///   - numbers: The printed numbers the Mac's rows show, keyed the same way (``documentNumbers(for:appState:)``);
    ///     the iOS editor loads none, and the reader then takes the number its id spells.
    @MainActor
    static func readerEntry(for entry: CollectionEntry, headers: [String: String],
                            numbers: [String: String] = [:]) -> DocumentBrowserEntry {
        let key = "\(entry.volumeId)/\(entry.documentId)"
        let heading = headers[key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let number = numbers[key].flatMap { $0.isEmpty ? nil : $0 }
        return DocumentBrowserEntry(documentId: entry.documentId, volumeId: entry.volumeId,
                                    documentNumber: number, header: heading)
    }

    /// The printed document numbers the index stores for the entries' documents
    /// (`IndexingPipeline.documentNumbersByKey`), keyed `"volumeId/documentId"` — what the macOS
    /// manager's row labels read through `CitableDocumentNumber.rowLabel` (#1406). A separate
    /// load from ``load(for:appState:)`` rather than a third element of its tuple, so the two
    /// managers' existing callers are untouched. Empty without an index; unindexed documents
    /// are absent.
    @MainActor
    static func documentNumbers(
        for entries: [CollectionEntry],
        appState: AppState
    ) async -> [String: String] {
        // Every entry, as `load` does: a heading or prose entry's empty ids match no row.
        let keys = entries.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        return (try? await appState.indexingPipeline?.documentNumbersByKey(keys)) ?? [:]
    }

    /// Returns `entries` with the DOCUMENT entries reordered by date while heading/prose
    /// entries keep their positions, so the authored structure survives the sort (dateless
    /// structural entries would otherwise all clump at the sentinel).
    ///
    /// Date precedence per document (the canonical three tiers):
    /// 1. Per-document `date_iso` from `documentDates` — individual-document precision
    ///    within a volume.
    /// 2. The volume's `dateRange.earliest` from the manifest — keeps documents from
    ///    unindexed volumes in the right volume-level neighborhood.
    /// 3. A `"9999"` sentinel — documents with no date information sort to the end.
    ///
    /// - Parameter withinSections: when `false` (the default) the sort is GLOBAL — every
    ///   document flows through the fixed non-document anchors in one chronology, so a
    ///   document can cross a heading into a neighboring section. When `true` the sort is
    ///   SECTION-AWARE — the flat list is partitioned into heading-delimited runs and the
    ///   global sort is applied to each run independently, so documents sort by date within
    ///   their section and never cross a heading. With no headings the two scopes are
    ///   identical (one run = the whole collection).
    static func sortedByDate(
        _ entries: [CollectionEntry],
        documentDates: [String: String],
        manifest: [VolumeManifestEntry],
        withinSections: Bool = false
    ) -> [CollectionEntry] {
        // Built with a loop (not `uniqueKeysWithValues`) so a duplicate manifest row can
        // never crash the sort.
        var volumeDateMap: [String: String] = [:]
        for entry in manifest {
            if let d = entry.dateRange.earliest {
                volumeDateMap[entry.volumeId] = d
            }
        }

        guard withinSections else {
            return globalSortedByDate(entries, documentDates: documentDates,
                                      volumeDateMap: volumeDateMap)
        }

        // Section-aware: split the flat list into consecutive runs, beginning a new run
        // BEFORE each heading (of ANY depth). The leading run is everything before the
        // first heading; each subsequent run is [heading, …up to the next heading]. Apply
        // the global sort to each run independently, then concatenate in original order.
        // A sub-heading therefore starts its own run, so documents sort within their
        // immediate (deepest) section. With no headings there is a single run — the whole
        // collection — so this reduces exactly to the global path.
        var result: [CollectionEntry] = []
        result.reserveCapacity(entries.count)
        var run: [CollectionEntry] = []
        for entry in entries {
            if entry.entryKind == .heading, !run.isEmpty {
                result.append(contentsOf: globalSortedByDate(
                    run, documentDates: documentDates, volumeDateMap: volumeDateMap))
                run = []
            }
            run.append(entry)
        }
        if !run.isEmpty {
            result.append(contentsOf: globalSortedByDate(
                run, documentDates: documentDates, volumeDateMap: volumeDateMap))
        }
        return result
    }

    /// The canonical global sort over one entry list: reorders DOCUMENT entries by date
    /// into the doc-slots they already occupy while every non-document entry stays put as a
    /// fixed anchor. Shared by the whole-collection scope and by each run of the
    /// section-aware scope so the two paths cannot diverge.
    private static func globalSortedByDate(
        _ entries: [CollectionEntry],
        documentDates: [String: String],
        volumeDateMap: [String: String]
    ) -> [CollectionEntry] {
        let sortedDocs = entries
            .filter { $0.entryKind == .document }
            .sorted { a, b in
                let aDate = documentDates["\(a.volumeId)/\(a.documentId)"] ?? volumeDateMap[a.volumeId] ?? "9999"
                let bDate = documentDates["\(b.volumeId)/\(b.documentId)"] ?? volumeDateMap[b.volumeId] ?? "9999"
                return aDate < bDate
            }
        var docs = sortedDocs.makeIterator()
        return entries.map { $0.entryKind == .document ? (docs.next() ?? $0) : $0 }
    }
}

// MARK: - CollectionEntryOrdering

/// Where a collection's entries sit, for every writer at once (#1416): the position a new entry takes, how an open
/// editor's outline follows the entries the MODEL holds, and how an editor numbers them after it changes the outline.
///
/// **Why a shared rule.** Both collection editors — iOS `CollectionEditorView` and the Mac manager's
/// `CollectionDetailPane` — load the collection's entries once into their own outline (`sortedEntries`), and the
/// outline is what their rows, the live preview and the export sheet read. Other writers add to the same collection
/// while an editor is open: a document's Add to Collection picker on another tab
/// (`CollectionDocumentDiscovery.appendToCollection`), a highlight's Add to Collection
/// (`CollectionExcerpts.appendToCollection`), another iPad window, iCloud. Before #1416:
/// - the outline never heard of such an entry, so the editor did not show it and an export made from the editor left
///   it out, until the collection was reopened;
/// - the editor's own next append took `sortedEntries.count` as its position — the number the picker had just given
///   the other entry as `max + 1` — so the two shared a position, and a reader that orders entries by position (the
///   export resolver, the trip packet, the research-data export, a reopened editor) could put either first;
/// - the editor renumbered only the entries it held, `0..<n`, which could hand one of them the other entry's position
///   again.
///
/// So every append takes ``nextSortOrder(in:outline:count:)``, the open editors seed their outline from
/// ``modelOrder(of:outline:)`` and follow the model through `CollectionEntriesModelSync` and ``reconciled(_:with:)``,
/// and every other change they make — a reorder, a delete, Sort by Date, an added heading, note or apparatus block —
/// numbers through ``renumber(_:in:)``. An appended document or excerpt renumbers nothing.
///
/// **Ahead of the back matter (#1995).** A new entry goes after everything in the collection but its back matter, the
/// run of apparatus blocks it ends with (``backMatter(of:)``), such as the Bibliography a template puts at the end:
/// before #1995 every append took one past the highest position, so a document, passage, heading or note block added
/// to such a collection was listed and printed after its Bibliography. Where the back matter leaves no room, the append
/// moves it up, ``backMatterRoom`` positions past what it adds, and an append that finds room moves nothing. An editor's
/// own appends put the new entry into its outline at the same place (``insertAppended(_:into:)``).
///
/// **What it cannot promise.** ``nextSortOrder(in:outline:count:)`` reads one context's view of the model, so it keeps
/// apart the appends one device sees. Two devices that append to the same collection before either has synced both take
/// the same first position; after the import the follow shows the pair by id at their shared position, and nothing
/// renumbers them until an editor's next reorder, delete, sort or block insert. So do positions already shared in stored
/// data. Each device that moves the back matter up writes it past its own entries by ``backMatterRoom``, so whichever
/// write a sync keeps, the blocks stay after both devices' entries while neither adds more than that many at once.
///
/// Version history:
///   1.0 — #1416: initial implementation
///   1.1 — #1619: `appendBlock` adds no heading or note block to a smart collection
///   1.2 — #1619, decision 22: `removeEntriesFromBeforeLink`, both editors' Remove These Entries
///   1.3 — L29 (#1995): an append lands ahead of the collection's back matter (`backMatter(of:)`,
///          `nextSortOrder(in:outline:count:)`, `backMatterRoom`), and an editor's append goes into its outline there
///          (`insertAppended(_:into:)`)
enum CollectionEntryOrdering {

    /// The entries `collection` holds that its context has not deleted, in no particular order. An entry deleted from
    /// the context is still listed by `documentEntries` straight after the delete (measured for #1359) — until the
    /// context processes the deletion, which a save does, and which hosting an editor did with nothing saved (#1416
    /// review) — and it is not content.
    @MainActor
    static func liveEntries(of collection: Collection) -> [CollectionEntry] {
        (collection.documentEntries ?? []).filter { !$0.isDeleted }
    }

    /// The positions an append moves the back matter past what it adds, when it has to move it (#1995): the most
    /// entries one append adds, the bulk add's limit, so that a device which has not seen another's append still writes
    /// the back matter above both. A position is only an order, so the gap prints nothing.
    static let backMatterRoom = CollectionDocumentDiscovery.bulkDocumentLimit

    /// The entries `ordered` (a collection's entries in position order) ends with that an append goes ahead of: its back
    /// matter (#1995). That is the run of apparatus blocks after its last entry of any other kind. In a collection that
    /// holds nothing but blocks it is the blocks after those that open it as front matter: a Chronology, which a template
    /// puts at the head, stays ahead of the documents to come. Empty when the collection ends in another kind of entry.
    static func backMatter(of ordered: [CollectionEntry]) -> ArraySlice<CollectionEntry> {
        if let last = ordered.lastIndex(where: { $0.entryKind != .generated }) {
            return ordered[(last + 1)...]
        }
        let leads = ordered.prefix { entry in
            CollectionGeneratedBlockType(rawValue: entry.generatedBlockType ?? "")?.defaultPosition == .frontMatter
        }
        return ordered[leads.endIndex...]
    }

    /// The position the first of `count` entries appended to `collection` takes, the others following it: one past the
    /// highest position held by an entry in the model or in `outline` ahead of the collection's back matter
    /// (``backMatter(of:)``), or `0` when there is none. Never a count — a count collides with an entry another writer
    /// appended while the outline was not looking, and with every gap a deletion left.
    ///
    /// **It makes the room it hands out** (#1995). Where the back matter's first position is not past the `count`
    /// positions the append takes, the back matter moves up, in its order, to ``backMatterRoom`` positions past them.
    /// Where there is room it moves nothing. So call it once for an append, with the number of entries the append adds.
    ///
    /// - Parameters:
    ///   - collection: The collection the entries join.
    ///   - outline: The appending editor's outline, when there is one; its entries are normally in the model too.
    ///   - count: How many entries the append adds, in order from the position returned.
    @MainActor
    static func nextSortOrder(in collection: Collection, outline: [CollectionEntry] = [], count: Int = 1) -> Int {
        let ordered = positionOrder(of: collection, outline: outline)
        let back = backMatter(of: ordered)
        let next = (ordered[..<back.startIndex].map(\.sortOrder).max() ?? -1) + 1
        if let first = back.first, first.sortOrder < next + count {
            for (offset, block) in back.enumerated() {
                block.sortOrder = next + count + backMatterRoom + offset
            }
        }
        return next
    }

    /// `collection`'s live entries and those of `outline` the model does not hold, in position order as
    /// ``modelOrder(of:outline:)`` orders the live ones.
    @MainActor
    private static func positionOrder(of collection: Collection, outline: [CollectionEntry]) -> [CollectionEntry] {
        let live = modelOrder(of: collection, outline: outline)
        let held = Set(live.map { ObjectIdentifier($0) })
        let unheld = outline.filter { !held.contains(ObjectIdentifier($0)) && !$0.isDeleted }
        guard !unheld.isEmpty else { return live }
        let listed = Dictionary(outline.enumerated().map { (ObjectIdentifier($1), $0) },
                                uniquingKeysWith: { first, _ in first })
        return (live + unheld).sorted { a, b in
            if a.sortOrder != b.sortOrder { return a.sortOrder < b.sortOrder }
            switch (listed[ObjectIdentifier(a)], listed[ObjectIdentifier(b)]) {
            case let (x?, y?): return x < y
            case (.some, nil): return true
            case (nil, .some): return false
            case (nil, nil): return a.id.uuidString < b.id.uuidString
            }
        }
    }

    /// Puts `entry`, just appended, into `outline` where the collection holds it: before the first entry that sits after
    /// it, which is the back matter when the collection has any (#1995), else at the end.
    static func insertAppended(_ entry: CollectionEntry, into outline: inout [CollectionEntry]) {
        outline.insert(entry, at: outline.firstIndex { $0.sortOrder > entry.sortOrder } ?? outline.endIndex)
    }

    /// `collection`'s live entries in the order they sit: by position; at a shared position, in the order `outline`
    /// lists them, and after them, by id, the ones it does not list. Both editors seed their outline from it (with no
    /// outline yet), and `CollectionEntriesModelSync` watches it, so the two agree from the first frame.
    @MainActor
    static func modelOrder(of collection: Collection, outline: [CollectionEntry] = []) -> [CollectionEntry] {
        let listed = Dictionary(outline.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        return liveEntries(of: collection).sorted { a, b in
            if a.sortOrder != b.sortOrder { return a.sortOrder < b.sortOrder }
            switch (listed[a.id], listed[b.id]) {
            case let (x?, y?): return x < y
            case (.some, nil): return true
            case (nil, .some): return false
            case (nil, nil): return a.id.uuidString < b.id.uuidString
            }
        }
    }

    /// `outline` brought into step with the entries `collection` holds, or `nil` when it already is — so following
    /// writes nothing and re-renders nothing when nothing moved.
    ///
    /// The result is ``modelOrder(of:outline:)``: every live entry exactly once, in position order. An entry another
    /// writer added joins at its position; one another writer deleted, or moved to another collection, leaves; one
    /// another window moved takes its new place. At a shared position the outline's own order is kept and an entry it
    /// did not hold goes after, so data that already carries #1416's collision reads the way the editor showed it.
    @MainActor
    static func reconciled(_ outline: [CollectionEntry], with collection: Collection) -> [CollectionEntry]? {
        let followed = modelOrder(of: collection, outline: outline)
        return followed.map(\.id) == outline.map(\.id) ? nil : followed
    }

    /// Numbers `outline` `0..<n` in its order — the tail of every change an editor makes to its outline — and then
    /// numbers `n…`, in model order, every live entry of `collection` the outline does not hold yet. The follow runs on
    /// the view's next update, so an entry another writer added in the same turn as the editor's change is not in the
    /// outline yet; numbering the outline alone would give one of its entries that entry's position.
    @MainActor
    static func renumber(_ outline: [CollectionEntry], in collection: Collection) {
        let held = Set(outline.map(\.id))
        let unfollowed = modelOrder(of: collection, outline: outline).filter { !held.contains($0.id) }
        for (index, entry) in outline.enumerated() { entry.sortOrder = index }
        for (offset, entry) in unfollowed.enumerated() { entry.sortOrder = outline.count + offset }
    }

    /// Appends an empty section heading or note block (`kind`) to `collection` at ``nextSortOrder(in:outline:count:)``,
    /// inserting it into `modelContext` and into `outline` there, ahead of any back matter — the structural sibling of
    /// `CollectionDocumentDiscovery.appendEntries` and `CollectionExcerpts.append`, called by both editors' Add Section
    /// Heading and Add Note Block. Structural entries carry empty document identifiers and use `text`.
    ///
    /// A smart collection takes neither (`SmartCollectionRule`, #1619): every export of one is built from its saved
    /// search and leaves out the sections and notes a reader writes into it. Both editors disable the two items for one.
    ///
    /// - Returns: The inserted entry, or `nil` for a smart collection, which takes none.
    @MainActor
    @discardableResult
    static func appendBlock(kind: CollectionEntryKind, to collection: Collection,
                            outline: inout [CollectionEntry], modelContext: ModelContext) -> CollectionEntry? {
        guard SmartCollectionRule.takesHandAddedEntries(savedSearchId: collection.savedSearchId) else { return nil }
        let entry = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "",
                                    sortOrder: nextSortOrder(in: collection, outline: outline))
        entry.entryKind = kind
        entry.text = ""
        entry.collection = collection
        modelContext.insert(entry)
        insertAppended(entry, into: &outline)
        return entry
    }

    /// Deletes from `modelContext`, and takes out of `outline`, the entries of `outline` that `collection` leaves out
    /// because it is linked to a saved search (`SmartCollectionRule.entriesFromBeforeLink`): its entries from before the
    /// link. Both editors' Remove These Entries call it, from the dialog that asks first (#1619; decision 22 of the
    /// 2026-10-14 plan of record), and then number what is left through ``renumber(_:in:)`` and save, as after any
    /// delete. A heading's headnote draft goes with it, as when an editor deletes the heading itself.
    ///
    /// It reads the link when it runs, not when the button was drawn: in a collection unlinked meanwhile, on this device
    /// or another, those entries count again, and nothing is removed. Only what the outline lists goes, which is what
    /// the reader was shown.
    ///
    /// - Returns: The ids of the entries removed, so an editor can drop any view state that names them; empty when
    ///   nothing was removed.
    @MainActor
    @discardableResult
    static func removeEntriesFromBeforeLink(of collection: Collection, outline: inout [CollectionEntry],
                                            modelContext: ModelContext) -> [UUID] {
        let removed = SmartCollectionRule.entriesFromBeforeLink(in: outline, savedSearchId: collection.savedSearchId)
        guard !removed.isEmpty else { return [] }
        for entry in removed {
            GeneratedSummary.deleteHeadnoteDraft(for: entry, in: modelContext)
            modelContext.delete(entry)
        }
        let ids = removed.map(\.id)
        let gone = Set(ids)
        outline.removeAll { gone.contains($0.id) }
        return ids
    }
}
