// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - SavedSearch

/// A persisted snapshot of a `SearchParameters` state that can be recalled later.
///
/// ## Storage layout
/// All compound values are encoded as flat scalars for CloudKit compatibility.
/// Specifically:
/// - Boolean scope toggles (includeDocumentText, includeSummaries, includeNotes)
///   are packed into `scopeFlags` as bit 0, 1, and 2 respectively (all on = 7).
/// - `booleanModeRaw` is `"and"` or `"or"`.
/// - `documentTypeFilterRaw` is `"all"`, `"documentsOnly"`, or `"editorialNotesOnly"`.
/// - Repeated string values (subject tag IDs, excluded terms) are stored as
///   comma-separated strings. An empty string means no values.
/// - Date range endpoints are stored as optional `Date` fields.
///
/// ## CloudKit compatibility
/// All properties have default values or are optional so that CloudKit schema
/// migrations (adding new columns) work without breaking existing records.
///
/// ## Round-trip
/// Call `searchParameters` to reconstruct a `SearchParameters` value from a
/// stored record. Call `init(name:parameters:)` to create a record from live state.
///
/// Version history:
///   1.0 — Session 96: initial implementation
///   Session 09: `subjectTagIdsCSV` is retained-but-inert (document-level subject
///         tags retired); round-trip stays lossless for CloudKit stability.
///   1.1 — W-5 (#266): `freshnessData` (the run watermark behind "new results since you last
///         ran this") + `lastModified` (the record joins `LastModifiedStamping`, so a
///         CloudKit merge finally has a tiebreaker newer than `createdAt`). Two new CloudKit
///         identifiers — deploy per R-7.
///   1.2 — #1791: `oneCopyEach(_:)`, `copies(of:in:)`, `deleteEveryCopy(of:in:)` and
///         `rename(_:to:in:)`, for copies stored under one id
///   1.3 — Session 2026-10-25 (FRUS Explorer Light, S17b): the watermark, `SavedSearchFreshness`, is
///         FRUSCoreKit's, and `freshness` and `recordRun` read and write it through the kit. No stored
///         property changed.
///   1.4 — #1915 (L24): `storeParameters(_:)`, the one writer of a search's columns, which the
///         initialiser and Import from JSON share; it clears a date range the search no longer has.
///         No stored property changed.
///   1.5 — 2026-12-12: L124 (#2210) — `setPerson(_:of:in:)`, for a search saved with an id that several people have,
///         once the reader has said whom they meant; and a run's mark says whether its count is of a person. No stored
///         property changed.
///   1.6 — 2026-12-17: L145 (#2264) — a run's mark keeps the count of the device that ran it, and `setPerson` clears
///         every device's. No stored property changed.
///   1.7 — 2026-12-31 (row L195, the owner's answer 1037): `gates(in:indexedVolumeIds:)`, the set a search was saved in, from the
///         list of documents it already holds. No stored property changed.
@Model final class SavedSearch {

    // MARK: - Identity

    var id: UUID = UUID()

    // MARK: - Display

    /// User-visible label shown in the Saved Searches list.
    var name: String = ""

    // MARK: - Full-text fields

    /// Keywords — maps to `SearchParameters.keywords`.
    var queryText: String = ""
    /// Exact phrase — maps to `SearchParameters.phrase`.
    var phraseText: String = ""
    /// Prefix wildcard — maps to `SearchParameters.prefixWildcard`.
    var prefixWildcard: String = ""
    /// Boolean mode: `"and"` or `"or"` — maps to `SearchParameters.booleanMode`.
    var booleanModeRaw: String = "and"
    /// Comma-separated excluded terms — maps to `SearchParameters.excludedTerms`.
    var excludedTermsCSV: String = ""

    // MARK: - Content scope

    /// Bitmask: bit 0 = includeDocumentText, bit 1 = includeSummaries, bit 2 = includeNotes.
    /// Default 7 (all three enabled).
    var scopeFlags: Int = 7

    // MARK: - Date range

    /// Earliest date bound. `nil` means no date-range filter.
    var dateRangeStart: Date?
    /// Latest date bound. `nil` means no date-range filter.
    var dateRangeEnd: Date?

    // MARK: - Filters

    /// Comma-separated subject tag IDs — maps to `SearchParameters.subjectTagIds`.
    ///
    /// Retained for schema/CloudKit stability only. Document-level subject-tag
    /// filtering was retired in Session 09 (the subject taxonomy was dropped for low
    /// signal-to-noise); this field round-trips losslessly but no longer constrains a
    /// search — see the neutralized filter in `IndexingPipeline.searchDocuments`.
    var subjectTagIdsCSV: String = ""
    /// Document type filter: `"all"`, `"documentsOnly"`, or `"editorialNotesOnly"`.
    var documentTypeFilterRaw: String = "all"
    /// Person `@ref` filter — maps to `SearchParameters.personRef`. Empty = no filter.
    var personRef: String = ""

    // MARK: - Sort

    /// Sort order identifier. Currently always `"relevance"`.
    var sortOrder: String = "relevance"

    // MARK: - Timestamp

    /// When this saved search was created. Optional for CloudKit schema compatibility.
    var createdAt: Date?

    /// When this record last changed — the CloudKit merge tiebreaker (W-5 / #266).
    ///
    /// `SavedSearch` predates `ModelModificationStamper` and never carried one, so a stale
    /// copy on a second device could win every merge. Kept current by the save-time stamper
    /// (the model joins `LastModifiedStamping`); `nil` on rows written before this build.
    var lastModified: Date?

    // MARK: - Initializer

    /// Creates a `SavedSearch` from live `SearchParameters` state.
    init(name: String, parameters: SearchParameters) {
        self.id = UUID()
        self.name = name
        storeParameters(parameters)
        self.createdAt = .now
        self.lastModified = .now
    }

    /// Writes `parameters` into the record: the scalar columns an older build reads, and the
    /// complete snapshot (``parametersData``) this one reads first. The one writer of a search's
    /// columns, for a new record and for Import from JSON's write of a file's copy (#1915), so the
    /// two cannot store a search differently.
    ///
    /// - Parameter parameters: The search to store.
    func storeParameters(_ parameters: SearchParameters) {
        self.queryText = parameters.keywords ?? ""
        self.phraseText = parameters.phrase ?? ""
        self.prefixWildcard = parameters.prefixWildcard ?? ""
        self.booleanModeRaw = parameters.booleanMode == .or ? "or" : "and"
        self.excludedTermsCSV = parameters.excludedTerms.joined(separator: ",")
        var flags = 0
        if parameters.includeDocumentText { flags |= 1 }
        if parameters.includeSummaries    { flags |= 2 }
        if parameters.includeNotes        { flags |= 4 }
        self.scopeFlags = flags
        if let range = parameters.dateRange {
            let fmt = ISO8601DateFormatter()
            fmt.formatOptions = [.withFullDate]
            self.dateRangeStart = range.earliest.flatMap { fmt.date(from: $0) }
            self.dateRangeEnd   = range.latest.flatMap   { fmt.date(from: $0) }
        } else {
            // Written over a record that had a range, none is left behind; a new record has none.
            self.dateRangeStart = nil
            self.dateRangeEnd = nil
        }
        self.subjectTagIdsCSV = parameters.subjectTagIds.joined(separator: ",")
        switch parameters.documentTypeFilter {
        case .documentsOnly:      self.documentTypeFilterRaw = "documentsOnly"
        case .editorialNotesOnly: self.documentTypeFilterRaw = "editorialNotesOnly"
        case .all:                self.documentTypeFilterRaw = "all"
        }
        self.personRef = parameters.personRef ?? ""
        self.sortOrder = "relevance"
        // The complete snapshot (#756). Encoding cannot realistically fail for this value type, and
        // a nil here degrades to exactly the old behaviour rather than losing the record.
        self.parametersData = try? JSONEncoder().encode(parameters)
    }

    // MARK: - Complete snapshot (#756)

    /// The whole `SearchParameters` value, JSON-archived.
    ///
    /// ## Why one blob and not eight more columns
    /// The scalar columns below persist 12 of `SearchParameters`' 20 fields. The other **eight** —
    /// `userTagIds`, `volumeIds`, `documentIds`, `excludeDocumentIds`, `projectId`,
    /// `personRollupId`, `personLabel`, `includeFrontMatter` — were dropped on save and returned as
    /// defaults on recall, so a saved search ran **broader than the one the user named**, silently
    /// (audit M-26). Worse, the facet panel writes `personRollupId` and clears `personRef`, so a
    /// facet-narrowed person filter could not survive a save at all — while the legacy single-volume
    /// `personRef` round-tripped fine.
    ///
    /// Adding eight columns would fix today's list and leave the same trap for field nineteen.
    /// Archiving the value itself means **the drop class cannot recur**: a new field on
    /// `SearchParameters` is persisted by construction. It is also one CloudKit identifier instead
    /// of eight, which matters because every one of them is a schema deploy (R-7).
    ///
    /// ## Compatibility
    /// `nil` on every record written before this build, so ``searchParameters`` falls back to the
    /// scalar columns. Those columns are still WRITTEN too — they are what the CloudKit schema and
    /// any older build on another device can read, so a record saved here still recalls (partially,
    /// as before) on a device that has not updated.
    var parametersData: Data?

    // MARK: - Freshness watermark (W-5 / #266)

    /// The last-run watermark, JSON-archived — when this search was last recalled, how many
    /// results it matched then, and how many volumes were indexed on the device that ran it.
    ///
    /// One blob rather than three columns for the same reason as ``parametersData``: a future
    /// field costs nothing here, while every scalar column is its own CloudKit identifier and
    /// deploy (R-7). SYNCED deliberately (the owner's W-5 watermark decision): the badge means
    /// "new since you last ran this search *anywhere*", so running a search on the Mac clears
    /// the phone's badge too. `nil` = never recorded (records written before this build, and
    /// searches saved but not yet re-run) — surfaces show no badge rather than a fake zero.
    ///
    /// Each device counts what it holds, so the mark keeps each device's own count beside the run's, and each device's
    /// badge compares with its own (#2264). A run keeps only its own device's count, which is how it clears the others.
    var freshnessData: Data?

    /// The decoded watermark, or `nil` when none was ever recorded or the blob does not parse.
    var freshness: SavedSearchFreshness? {
        SavedSearchFreshness.decoded(from: freshnessData)
    }

    /// Records a run of this search: stamps the watermark with now, the run's match count,
    /// and the device's indexed-volume count. Pass `matchCount: nil` from a hand-off site
    /// that never learns the count (the sidebar shortcuts) — `lastRunAt` still advances and
    /// the baseline is CLEARED, not kept: the user just saw the current results, so the old
    /// baseline would keep claiming "+N" about results already seen. The freshness evaluator
    /// backfills a nil baseline with the current count (showing no badge for that cycle).
    /// `byPerson` says that the count is of a person found among the index's people (#2210). `device` is the name of the
    /// device that ran it, whose own count the mark keeps in place of every device's (#2264); `nil` keeps none.
    func recordRun(matchCount: Int?, indexedVolumeCount: Int?, byPerson: Bool = false, device: String? = nil) {
        freshnessData = SavedSearchFreshness.run(at: .now, matchCount: matchCount,
                                                 indexedVolumeCount: indexedVolumeCount, byPerson: byPerson,
                                                 device: device).encoded
    }

    // MARK: - Round-trip

    /// Reconstructs the `SearchParameters` snapshot stored in this record.
    var searchParameters: SearchParameters {
        // The complete snapshot wins when present (#756). The scalar reconstruction below remains
        // for records written before this build — and for anything that fails to decode, which is
        // better than handing back an empty search.
        if let parametersData,
           let decoded = try? JSONDecoder().decode(SearchParameters.self, from: parametersData) {
            return decoded
        }
        let kw  = queryText.isEmpty ? nil : queryText
        let ph  = phraseText.isEmpty ? nil : phraseText
        let pw  = prefixWildcard.isEmpty ? nil : prefixWildcard
        let excluded: [String] = excludedTermsCSV.isEmpty
            ? []
            : excludedTermsCSV.split(separator: ",").map(String.init)
        let boolMode: FTS5Query.BooleanMode = booleanModeRaw == "or" ? .or : .and
        let tagIds: [String] = subjectTagIdsCSV.isEmpty
            ? []
            : subjectTagIdsCSV.split(separator: ",").map(String.init)
        let docType: DocumentTypeFilter
        switch documentTypeFilterRaw {
        case "documentsOnly":      docType = .documentsOnly
        case "editorialNotesOnly": docType = .editorialNotesOnly
        default:                   docType = .all
        }
        let dateRange: DateRange?
        if let start = dateRangeStart, let end = dateRangeEnd {
            let fmt = ISO8601DateFormatter()
            fmt.formatOptions = [.withFullDate]
            dateRange = DateRange(earliest: fmt.string(from: start),
                                  latest: fmt.string(from: end))
        } else {
            dateRange = nil
        }
        return SearchParameters(
            keywords: kw,
            phrase: ph,
            booleanMode: boolMode,
            excludedTerms: excluded,
            prefixWildcard: pw,
            dateRange: dateRange,
            subjectTagIds: tagIds,
            includeDocumentText: scopeFlags & 1 != 0,
            includeSummaries:    scopeFlags & 2 != 0,
            includeNotes:        scopeFlags & 4 != 0,
            documentTypeFilter:  docType,
            personRef: personRef.isEmpty ? nil : personRef
        )
    }
}

// MARK: - The set a search is saved in (row L195, the owner's answer 1037)

extension SearchParameters {

    /// These parameters as *Save this search* keeps them: where the search runs inside a working corpus, with every document of
    /// the corpus, and not only the ones in volumes indexed here.
    ///
    /// The list is what says which corpus the search was saved in (`SavedSearchGates`), so it has to be the corpus's own. And a
    /// volume indexed later is then searched too, on every device. A document that isn't indexed finds nothing, so it costs
    /// nothing to keep.
    ///
    /// Inside a project's *History* too, the search keeps what the whole corpus and the *History* both hold. Every document of
    /// the corpus that is indexed can be in the *History* while one that isn't indexed is not, and that one was never asked for.
    ///
    /// - Parameters:
    ///   - set: The set the search runs inside, or `nil`.
    ///   - projectGate: The documents that the project's scope limits the search to, or `nil` where it sets no such limit
    ///     (`SearchViewModel.projectDocumentGate`).
    ///   - context: The store that holds the corpus.
    /// - Returns: The parameters to save: these, where the set is no corpus, where the corpus has gone, and where something else
    ///   leaves less of the two, as a list that the reader searches within does.
    @MainActor
    func savedInsideAll(of set: NamedDocumentSet?, projectGate: [String]?, in context: ModelContext) -> SearchParameters {
        guard let set, let corpusId = set.workingCorpusId,
              documentIds == DocumentScopeGate.combine(corpus: set.documentKeys, projectGate: projectGate) else { return self }
        var descriptor = FetchDescriptor<WorkingCorpus>(predicate: #Predicate { $0.id == corpusId })
        descriptor.fetchLimit = 1
        do {
            guard let corpus = try context.fetch(descriptor).first else { return self }
            var saved = self
            saved.documentIds = DocumentScopeGate.combine(corpus: corpus.documentKeys, projectGate: projectGate)
            return saved
        } catch {
            FailureWords.note(error, "Reading the working corpus that a search is saved in")
            return self
        }
    }
}

extension SavedSearch {

    /// What kept the search to certain documents when it was saved, which Search takes up again as it opens it: the working corpus
    /// it was saved in, or the documents alone, and the ones it left out (`SavedSearchGates`).
    ///
    /// - Parameters:
    ///   - context: The store that holds the reader's corpora.
    ///   - indexedVolumeIds: The volumes this device has indexed.
    /// - Returns: The gates; none for a search saved outside any set.
    @MainActor
    func gates(in context: ModelContext, indexedVolumeIds: Set<String>) -> SavedSearchGates {
        let parameters = searchParameters
        var corpora: [WorkingCorpus] = []
        if parameters.documentIds != nil {
            do {
                corpora = try context.fetch(FetchDescriptor<WorkingCorpus>(sortBy: [SortDescriptor(\.capturedAt, order: .reverse)]))
            } catch {
                // It opens inside its documents then, which is as true, and doesn't say which corpus they were.
                FailureWords.note(error, "Reading the working corpora for a saved search")
            }
        }
        return SavedSearchGates(of: parameters, savedOn: createdAt ?? lastModified, corpora: corpora.map(WorkingCorpusSource.init),
                                indexedVolumeIds: indexedVolumeIds)
    }
}

// MARK: - Copies under one id (#1791)

extension SavedSearch {

    /// `searches` with one copy of each saved search, the one last modified, in the order the
    /// searches first appear. What a list or a picker of saved searches reads (`DuplicateCopies`
    /// says why the copies are kept rather than collapsed).
    ///
    /// - Parameter searches: The saved searches, copies included.
    /// - Returns: One saved search per id.
    static func oneCopyEach(_ searches: [SavedSearch]) -> [SavedSearch] {
        DuplicateCopies.oneEach(searches, id: \.id, lastModified: \.lastModified)
    }

    /// Every stored copy of the saved search `id`, the one last modified first, and copies
    /// modified at the same moment in the order the store returns them. Almost always one.
    ///
    /// A rename is written to each, so the copies keep one name, and so is a person the reader chooses,
    /// with the run that choice makes (``SavedSearchFreshnessEvaluator``'s `keepPerson`). A delete removes
    /// each, so a deleted search does not come back from a copy. Any other run marks one copy alone, the one
    /// it was opened from, which that makes the one last modified and so the one a list goes on showing.
    ///
    /// - Parameters:
    ///   - id: The saved search's id.
    ///   - context: The context to read.
    /// - Returns: The copies; none when the search is gone or the store cannot be read.
    static func copies(of id: UUID, in context: ModelContext) -> [SavedSearch] {
        let descriptor = FetchDescriptor<SavedSearch>(predicate: #Predicate { $0.id == id })
        let found = (try? context.fetch(descriptor)) ?? []
        return found.enumerated().sorted { lhs, rhs in
            let l = lhs.element.lastModified ?? .distantPast
            let r = rhs.element.lastModified ?? .distantPast
            return l != r ? l > r : lhs.offset < rhs.offset
        }.map(\.element)
    }

    /// Deletes `search` and every other copy stored under its id, so it does not come back from one
    /// that remains. The caller saves.
    ///
    /// - Parameters:
    ///   - search: The saved search to delete.
    ///   - context: The context `search` belongs to.
    static func deleteEveryCopy(of search: SavedSearch, in context: ModelContext) {
        for copy in copies(of: search.id, in: context)
        where copy.persistentModelID != search.persistentModelID {
            context.delete(copy)
        }
        context.delete(search)
    }

    /// Renames `search` and every other copy stored under its id, so the copies keep one name and a
    /// run recorded on another device's copy, which makes that copy the one last modified, cannot
    /// bring the old name back. The caller saves.
    ///
    /// - Parameters:
    ///   - search: The saved search to rename.
    ///   - name: The new name.
    ///   - context: The context `search` belongs to.
    static func rename(_ search: SavedSearch, to name: String, in context: ModelContext) {
        for copy in copies(of: search.id, in: context) { copy.name = name }
        search.name = name
    }

    /// Makes `person` the one the saved search `id` is for, in every copy stored under that id, in place of the person or
    /// the volume's id it held (#2210). Nothing else of the search changes, though the reader may have changed its words
    /// or its dates on screen since they opened it. The caller saves.
    ///
    /// The count its last run left goes as well, and every device's own (#2264). They are of whoever the search was for
    /// then, so against them this person's documents would read as new ones. The next count is the one to go by.
    ///
    /// A copy that is no longer filtered to anyone, as a file imported meanwhile can leave it, is not narrowed.
    ///
    /// - Parameters:
    ///   - person: The person the reader chose.
    ///   - id: The saved search's id.
    ///   - context: The context to read and write.
    /// - Returns: The copies written; none when the search has been deleted.
    static func setPerson(_ person: PersonFilterBinding, of id: UUID, in context: ModelContext) -> [SavedSearch] {
        let filtered = copies(of: id, in: context)
            .filter { $0.searchParameters.personBinding != PersonFilterBinding() }
        for copy in filtered {
            var parameters = copy.searchParameters
            parameters.personBinding = person
            copy.storeParameters(parameters)
            // Written with the person, and not after the new count: the app can be closed in between, and another device
            // can be sent the one before the other.
            if var mark = copy.freshness {
                mark.matchCountAtLastRun = nil
                mark.countedByPerson = nil
                mark.deviceCounts = nil
                copy.freshnessData = mark.encoded
            }
        }
        return filtered
    }

    /// Makes every saved search that filters by the tag `source` filter by `target`, for a merge of the one into the other
    /// (L174, the owner's answer 787). Every stored copy of each is written, as ``setPerson(_:of:in:)`` writes them.
    /// The caller saves.
    ///
    /// A search holds its tags' ids, and the index filters by the id. So a merge that moved the notes, the documents and
    /// the projects' focus, and left the searches, left each of these finding nothing. The ids are compared as `UUID`s,
    /// since a search stores them as text. Tags combine with "and", so a search by both tags becomes a search by the one
    /// that's left, once.
    ///
    /// The count its last run left goes as well, and every device's own (#2264). They are of the merged tag's documents,
    /// so against them the surviving tag's would read as new ones.
    ///
    /// - Parameters:
    ///   - source: The tag that is merged away.
    ///   - target: The tag that survives.
    ///   - context: The context to read and write.
    /// - Returns: The records written, every copy counted.
    @discardableResult
    static func repointTag(from source: UUID, to target: UUID, in context: ModelContext) -> [SavedSearch] {
        let searches = (try? context.fetch(FetchDescriptor<SavedSearch>())) ?? []
        var written: [SavedSearch] = []
        for search in searches {
            var parameters = search.searchParameters
            guard parameters.userTagIds.contains(where: { UUID(uuidString: $0) == source }) else { continue }
            var seen: Set<UUID> = []
            parameters.userTagIds = parameters.userTagIds.compactMap { stored in
                guard let id = UUID(uuidString: stored) else { return stored }
                let kept = id == source ? target : id
                return seen.insert(kept).inserted ? (id == source ? target.uuidString : stored) : nil
            }
            search.storeParameters(parameters)
            if var mark = search.freshness {
                mark.matchCountAtLastRun = nil
                mark.countedByPerson = nil
                mark.deviceCounts = nil
                search.freshnessData = mark.encoded
            }
            written.append(search)
        }
        return written
    }
}

// MARK: - SavedSearchFreshness

// The watermark, `SavedSearchFreshness`, and the rules of "+N since last run" moved to FRUSCoreKit
// for FRUS Explorer Light: `FRUSCoreKit/Search/SavedSearchFreshness.swift`.
