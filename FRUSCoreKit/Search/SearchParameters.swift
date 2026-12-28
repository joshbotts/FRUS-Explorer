// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - DocumentTypeFilter

/// Controls which document types are included in search results.
///
/// Applied as a post-processing filter in `SearchService.search`.
///
/// Version history:
///   1.0 — Session 38: initial implementation
///   Session 09: `SearchParameters.subjectTagIds` is retained-but-inert (the
///         document-level subject taxonomy was retired; the SQL filter is gone).
///   1.1 — A18 (index version 70): `SearchResult.dateISOMax`, `datePrecision` and `drawnDate`, with
///         `SearchResultDate`, the words a row with no dateline draws for the day or span the index
///         dates it by.
/// `Codable` so a whole `SearchParameters` can be archived (#756) — see `SavedSearch`.
///
/// Raw-value backed on purpose: a synthesised enum encoding is positional, so reordering the cases
/// would silently re-interpret every archived search. The strings are the contract.
public enum DocumentTypeFilter: String, Codable, Sendable, Equatable {
    /// Return all documents regardless of type (default).
    case all
    /// Leave out editorial notes, and the front matter that a volume's editors wrote, such as its preface. A historical text
    /// that a volume prints in front stays.
    case documentsOnly
    /// Return only editorial notes.
    case editorialNotesOnly
}

// MARK: - SearchParameters

/// Full set of parameters for a `SearchService` query.
///
/// Translated by `SearchService` into an `FTS5Query` for the FTS5 index, with
/// additional post-processing for date range, volume, and multi-tag filters.
///
/// `keywords`, `phrase`, and `prefixWildcard` are mutually exclusive in practice
/// but may be combined; each non-nil value adds to the FTS5 MATCH expression.
///
/// Version history:
///   1.0 — Session 09: initial implementation
///   1.1 — Session 38: `documentTypeFilter` added
///   1.2 — Session 39: `personRef` filter added
///   1.3 — Session 75: `includeDocumentText` added so document body columns can be excluded
///          to enable "summaries only" or "notes only" search scope
///   1.4 — Session 2026-06-08: `includeFrontMatter` added for Phase 4 front-matter scope toggle
///   1.5 — #1297 join: `structuredQueryParts`, the phrase, prefix and excluded terms as the one
///          value the inline parser takes beside `keywords`
// MARK: - PersonRollupAnchor

/// A durable handle on a person rollup: one of its members, keyed the way the TEI keys it (#747).
///
/// Rollup ids are regenerated on every consolidation; `(volumeId, ref)` is not. Carrying a member
/// lets a live filter, a saved scope signature, or an open dashboard re-find the same *person*
/// after a renumber instead of holding an integer that now names someone else.
///
/// The member is the person's main entry (``PersonNameMatch/anchor``). A search saved before #2429 keeps the first in order of
/// volume, and one opened from a document whose volume's people weren't gathered yet keeps that volume's. Each stays meaningful
/// for a merged cluster: merging two identities keeps both members, and either one re-resolves to the surviving rollup.
public struct PersonRollupAnchor: Sendable, Equatable, Hashable, Codable {

    /// The volume the anchoring person entry lives in.
    public let volumeId: String

    /// The TEI `xml:id` of that per-volume person entry.
    public let ref: String

    public init(volumeId: String, ref: String) {
        self.volumeId = volumeId
        self.ref = ref
    }

    /// A stable, printable key — used by the research trail's scope signature, where the old
    /// `rollup:1234` form meant two rows filtered to the same person could carry different
    /// signatures after a renumber (and two rows filtered to different people, the same one).
    public var signatureKey: String { "\(volumeId)/\(ref)" }
}

public struct SearchParameters: Codable, Sendable, Equatable {

    // MARK: - Full-text fields

    /// Space-separated keywords combined via `booleanMode`.
    public var keywords: String?

    /// Exact phrase (order-sensitive, case-insensitive).
    public var phrase: String?

    /// How keyword terms are combined. Default `.and`.
    public var booleanMode: FTS5Query.BooleanMode

    /// Terms that must NOT appear in matching documents.
    public var excludedTerms: [String]

    /// Prefix for a wildcard search (e.g. `"negoti"` matches `"negotiate"`,
    /// `"negotiated"`, etc.). The `*` is appended automatically.
    public var prefixWildcard: String?

    /// The structured full-text fields — `phrase`, `prefixWildcard` and `excludedTerms` — as the
    /// inline parser takes them beside the typed `keywords` (#1297).
    ///
    /// `SearchService.parsedQuery(for:columnPrefix:)` parses the two into one query, so a typed
    /// exclusion beside a restored phrase or prefix is applied rather than discarded. Computed,
    /// never stored: `Codable` and every archived `SavedSearch` are untouched.
    public var structuredQueryParts: StructuredQueryParts {
        StructuredQueryParts(phrase: phrase, prefixWildcard: prefixWildcard, excludedTerms: excludedTerms)
    }

    // MARK: - Filters

    /// Restrict results to documents whose date falls within this range.
    /// Dates are compared as ISO 8601 strings (`yyyy-MM-dd`).
    /// Documents without a parseable date are excluded when this is non-nil.
    public var dateRange: DateRange?

    /// Restrict results to documents whose **start year** is one of these (#775).
    ///
    /// `nil` = no year-set filter. An **empty array matches nothing**, deliberately: it is what
    /// "include these three years, then exclude all three" resolves to, and silently widening that
    /// to the whole corpus would be the opposite of what the user asked for. (`volumeIds` takes
    /// the other convention — empty means no filter — because it is reached from scopes that
    /// legitimately resolve to nothing; the two are documented apart for that reason.)
    ///
    /// ## Why a set and not a wider `dateRange`
    /// `DateRange` is one contiguous interval, so `{1951, 1953}` has no representation in it. This
    /// is the field #775 needs and the reason the issue cannot be satisfied by widening anything.
    ///
    /// ## Why include *and* exclude resolve to one set before they get here
    /// The facet panel offers both, and both are resolved in Swift over a finite domain (203
    /// distinct years on the shipped index) into the single set stored here. So
    /// `include{1950…1953} − {1950,1952}` and `include{1951,1953}` are literally the same value,
    /// and #775's equivalence requirement holds by construction rather than by two code paths
    /// agreeing. It also keeps negation out of SQL entirely — `substr(NULL,1,4) NOT IN ('1950')`
    /// is NULL, which SQLite drops, so a `NOT IN` spelling would silently delete every undated
    /// document while the panel went on reporting them.
    ///
    /// ## Start year, not interval overlap — and this is a repair
    /// The predicate is `substr(date_iso, 1, 4) IN (…)`, which is **the same rule the Years facet
    /// buckets on**. `dateRange` uses interval overlap, and the mismatch was visible: on the
    /// shipped index the 1948 row reads 7,392 documents and the filter a 1948 tap applied returned
    /// **7,892** — 7,562 dated rows span a year boundary. A facet row that does not deliver its
    /// own count is a wrong answer wearing a number. `dateRange` is untouched and still ANDs
    /// alongside this, because "documents touching this period" is a different question that the
    /// filter sheet is entitled to ask.
    public var yearKeys: [String]?

    /// Formerly restricted results to documents carrying the given subject tag IDs.
    ///
    /// Retained for API/persistence stability (`SavedSearch`, `Project` defaults) but
    /// **inert since Session 09**: document-level subject-tag filtering was retired
    /// (the subject taxonomy was dropped for low signal-to-noise), so this value no
    /// longer contributes a WHERE condition — see `IndexingPipeline.searchDocuments`.
    public var subjectTagIds: [String]

    /// Restrict results to documents that carry ALL of the given user tag IDs.
    /// Empty array = no user-tag filter.
    public var userTagIds: [String]

    /// Restrict results to documents within these volumes.
    /// `nil` = search all indexed volumes.
    public var volumeIds: [String]?

    /// Restrict results to this explicit set of documents, each keyed `"volumeId/documentId"`.
    /// `nil` = no document-set restriction. Powers the **Project History** search scope (#377
    /// Phase 2): the caller supplies the project's engaged documents (collections + noted +
    /// visited + tagged). Applied as an SQL `IN (…)`, so keep the set to a sane size.
    public var documentIds: [String]?

    /// Restrict results to documents carrying this subject bucket — a position in
    /// ``SubjectBucketVocabulary`` (#308 subject results facet).
    ///
    /// ## Why this is a filter field and not a `documentIds` list
    /// Every other facet narrows through a field that already existed, and this one deliberately
    /// does not. `documentIds` binds one SQL parameter per id, and the largest bucket holds 65,958
    /// documents. The app's systems take 500,000 in a statement (`SQLITE_LIMIT_VARIABLE_NUMBER`, asked of
    /// macOS 27.3 and of iOS 26.3.1 to 27.2), but SQLite's own default, which a server may have, is
    /// 32,766, and there a broad search over a big bucket would fail — the exact case the facet is
    /// for. As a predicate it is one integer, whatever the bucket's size.
    public var subjectBucket: Int?

    /// The DURABLE identity of ``subjectBucket`` — the `category`/`subcategory` pair — carried so a
    /// filter survives a data drop that renumbers the buckets (#308).
    ///
    /// `subjectBucket` is a position in the vocabulary, which is the right shape for SQL and the
    /// wrong shape for anything archived: `SavedSearch` JSON-archives the whole parameters value to
    /// disk and iCloud, so a regenerated artifact with one extra subcategory would leave every
    /// saved search pointing at a different subject, silently and permanently. When this is
    /// present it WINS — `SearchService.makeFilters` re-resolves it against the live vocabulary,
    /// which repairs the filter rather than merely detecting the drift. A key whose pair no longer
    /// exists matches nothing, rather than widening the search under a name that promises the
    /// opposite.
    public var subjectBucketKey: String?

    /// Restrict results to documents carrying this SUBJECT — the durable identity, re-resolved to a
    /// vocabulary position on every query (#1022).
    ///
    /// The subject-grain counterpart of ``subjectBucketKey``, and durable for the same reason: a
    /// position is right for SQL and wrong for anything archived, because `SavedSearch` JSON-archives
    /// the whole parameters value to disk and iCloud. A regenerated artifact reorders the vocabulary
    /// and every stored position would silently point at a different subject.
    ///
    /// A ref is *mostly* durable, and the vocabulary has **three shapes, measured**: 470 opaque
    /// upstream record ids (`rec00812a40defabcb`), which are stable; 19 name-derived slugs
    /// (`collective-security`); and **2 name-derived slugs wearing a `rec_` prefix**
    /// (`rec_korean_war`, `rec_world_war_ii`). 491 in total.
    ///
    /// That middle pair is why `subjectName` is not optional. A name-derived ref IS its display
    /// name reduced to alphanumerics — exactly, for all 21 — so renaming a subject re-mints its
    /// ref, and the fallback is what carries a saved search across that.
    ///
    /// An earlier version of this comment said "472 `rec`-style … roughly 95 synthetic". Both
    /// numbers were wrong. 472 comes from a `hasPrefix("rec")` test, which counts the two `rec_`
    /// slugs as stable ids; ~95 is how many refs the upstream generator re-mints per export, a
    /// different quantity carried across from a note about that generator. `SubjectRefShapeTests`
    /// now checks all of this against the artifact, so the next person does not have to trust it.
    public var subjectRef: String?

    /// The display name of ``subjectRef``, carried as the fallback half of the durable key.
    ///
    /// Resolution is ref-first: the ref is exact, and the name catches a re-mint that moved it.
    /// Stored rather than looked up because after a re-mint the ref no longer resolves to anything
    /// whose name could be read — the whole point is to survive that.
    public var subjectName: String?


    /// **Exclude** this explicit set of documents, each keyed `"volumeId/documentId"`.
    /// `nil` or empty = exclude nothing. Powers the **Project Focus** search scope's "only
    /// new to this project" option (#377 Phase 2b): the caller supplies the engaged set, and
    /// results drop anything already engaged. Applied as an SQL `NOT IN (…)`.
    public var excludeDocumentIds: [String]?

    // MARK: - Content scope

    /// Whether document body text (header, dateline, source note, body) should be searched.
    ///
    /// Default `true`. When `false`, document content columns are excluded from the FTS5
    /// column set, allowing searches scoped exclusively to summaries and/or notes.
    /// At least one of `includeDocumentText`, `includeSummaries`, or `includeNotes` must
    /// be `true`; `SearchService` will throw `FTS5Error.emptyQuery` if the active column
    /// set is empty.
    public var includeDocumentText: Bool

    /// Whether summary text should be searched. Default `true`.
    public var includeSummaries: Bool

    /// Whether research note text should be searched. Default `true`.
    public var includeNotes: Bool

    // MARK: - Project scope

    /// Restrict user-tag filtering to tags belonging to this project.
    /// `nil` = global context (all user tags visible).
    public var projectId: UUID?

    // MARK: - Document type

    /// Restricts results to a specific document type. Default `.all`.
    public var documentTypeFilter: DocumentTypeFilter

    // MARK: - Person ref filter

    /// If non-nil, restrict results to documents whose text names a person by this id, in any volume.
    ///
    /// Applied inside the search SQL as an `EXISTS` sub-query over `person_mentions`
    /// (`IndexingPipeline.searchDocuments`), not as a post-processing filter. An id is only meaningful
    /// within one volume, and the sub-query asks for it in every volume, so this also finds whoever else
    /// has it: 4,309 of the series' 16,421 ids stand for more than one person (#2210). Filter to a person
    /// with `personRollupId`.
    public var personRef: String?

    /// Restrict results to documents mentioning any member of a person rollup (the cross-corpus
    /// identity from `person_rollup`). Set by Search's Person filter, its People facet and the People
    /// browser's "Find all mentions"; spans all of a person's per-volume TEI refs, unlike `personRef`
    /// (a single per-volume id). A number no one holds, such as −1, finds nothing.
    public var personRollupId: Int?

    /// Optional display name for the active person filter (`personRollupId`/`personRef`), shown as a
    /// removable chip in the search filter UI. No filter itself, but a filter's person is found again by it
    /// (`PersonMentionStore.person(rollupId:name:anchor:)`).
    public var personLabel: String?

    /// A **renumber-proof** handle on the person `personRollupId` names (#747).
    ///
    /// `rollup_id` is positional — `consolidatePersonRollup` writes `clusterIndex + 1` after
    /// clearing the table — so any reconsolidation renumbers essentially every cluster after the
    /// first membership change. A live "Mentions: Kissinger" chip that holds only the integer
    /// therefore keeps pointing at *slot 1,234*, which after one merge in the People browser is a
    /// different human: the chip's label does not change, the SQL still resolves, and the results
    /// quietly belong to someone else. Reconsolidation happens on every user correction, on the
    /// launch that follows a `currentPersonRollupVersion` bump, and (since #747) whenever volumes
    /// are added or removed.
    ///
    /// `person_rollup_member` is keyed on `(volume_id, ref)`, which comes from the TEI and does
    /// not move, so one member is a durable name for the cluster. `PersonRollupAnchor` carries
    /// that member; `PersonMentionStore.person(rollupId:name:anchor:)` trades it, with the name, for the
    /// current `rollupId`, as each search starts and after each rebuild. Where no volume names the person
    /// any more, a search finds nothing, and a filter on screen at the rebuild is dropped with an alert
    /// that says so. Neither goes on to find a different person.
    ///
    /// Presentation and re-resolution only: never itself a filter. Setting it alongside
    /// `personRef` would not AND a second predicate, which is the hazard `FacetNarrowing` documents
    /// for `personRef`/`personRollupId`.
    public var personAnchor: PersonRollupAnchor?

    // MARK: - Front matter scope

    /// Whether front-matter prose sections (preface, introduction, prefatoryNote, terms, etc.)
    /// should be included in search results. Default `true`.
    ///
    /// When `false`, rows whose `document_cache.is_front_matter` is not 0 are excluded
    /// inside the search SQL (`IndexingPipeline.searchDocuments`). For volumes
    /// indexed before this field was added (front matter rows have
    /// `is_front_matter = 0` by default), this filter is a no-op until the user reindexes.
    public var includeFrontMatter: Bool

    // MARK: - Initialiser

    public init(
        keywords: String? = nil,
        phrase: String? = nil,
        booleanMode: FTS5Query.BooleanMode = .and,
        excludedTerms: [String] = [],
        prefixWildcard: String? = nil,
        dateRange: DateRange? = nil,
        yearKeys: [String]? = nil,
        subjectTagIds: [String] = [],
        userTagIds: [String] = [],
        volumeIds: [String]? = nil,
        documentIds: [String]? = nil,
        excludeDocumentIds: [String]? = nil,
        includeDocumentText: Bool = true,
        includeSummaries: Bool = true,
        includeNotes: Bool = true,
        projectId: UUID? = nil,
        documentTypeFilter: DocumentTypeFilter = .all,
        personRef: String? = nil,
        personRollupId: Int? = nil,
        personLabel: String? = nil,
        personAnchor: PersonRollupAnchor? = nil,
        includeFrontMatter: Bool = true,
        subjectBucket: Int? = nil,
        subjectBucketKey: String? = nil,
        subjectRef: String? = nil,
        subjectName: String? = nil
    ) {
        self.keywords = keywords
        self.phrase = phrase
        self.booleanMode = booleanMode
        self.excludedTerms = excludedTerms
        self.prefixWildcard = prefixWildcard
        self.dateRange = dateRange
        self.yearKeys = yearKeys
        self.subjectTagIds = subjectTagIds
        self.userTagIds = userTagIds
        self.volumeIds = volumeIds
        self.documentIds = documentIds
        self.subjectBucket = subjectBucket
        self.subjectBucketKey = subjectBucketKey
        self.subjectRef = subjectRef
        self.subjectName = subjectName
        self.excludeDocumentIds = excludeDocumentIds
        self.includeDocumentText = includeDocumentText
        self.includeSummaries = includeSummaries
        self.includeNotes = includeNotes
        self.projectId = projectId
        self.documentTypeFilter = documentTypeFilter
        self.personRef = personRef
        self.personRollupId = personRollupId
        self.personLabel = personLabel
        self.personAnchor = personAnchor
        self.includeFrontMatter = includeFrontMatter
    }
}

/// The one rule for whether a parameter set can run with **no FTS5 MATCH expression at all**.
///
/// ## Why this is one property and not four `if` statements
/// It used to be four. A filter-only search has to be admitted independently by
/// `SearchViewModel.search()`, `MacSearchViewModel.performSearch(service:)`,
/// `SearchService.makeMatchExpressions(from:)` and `QueryInspection.isFilterOnly` — three
/// execution guards on two platforms plus the Query Inspector's explanation — and each one
/// enumerated the admissible filters itself. Adding a second filter kind therefore meant finding
/// all four, and the app's own history says that does not happen: the iOS and macOS view models
/// are hand-maintained twins, and the fourth site is in a different file from the three that
/// actually run the query, so a change that widened the guards correctly would still leave the
/// inspector saying a subject-only query has no terms and no filters.
///
/// ## What qualifies
/// A filter that the SQL side can apply on its own and that NARROWS rather than widens:
/// - a **person** filter, in either form — a single `personRef`, or a `personRollupId` from the
///   People browser's "Find all mentions" (Session 162);
/// - a **subject-area** filter — a durable `subjectBucketKey` or a resolved `subjectBucket`
///   position (#1022);
/// - a **subject** filter — a durable `subjectRef` (with `subjectName` as its fallback), the
///   finer grain (#1022-A).
///
///   Both re-resolve through `SearchService.makeFilters` against the live vocabulary, which
///   substitutes a matches-nothing sentinel when the subject or pair has gone — so a stale saved
///   search returns nothing rather than everything.
///
/// Scope flags (`includeDocumentText` and friends) are deliberately NOT part of this: they select
/// which columns a MATCH searches, and a filter-only query has no MATCH to scope. The keyword case
/// is guarded separately — see ``SearchParameters/hasTextTerms``, which is what stops a query with
/// text in it from silently falling down the filter-only path when every scope flag is off.
///
/// Every site that asks whether a query RUNS filter-only reads ``SearchParameters/runsAsFilterOnly``,
/// the Query Inspector's `QueryInspection.isFilterOnly` included. Until #1297 round 1 the inspector read
/// `supportsFilterOnlySearch`, so a refused text query beside a person filter was explained as filters
/// only while `makeMatchExpressions` threw `FTS5Error.emptyQuery` for it.
///
/// Version history:
///   1.0 — Session 2026-08-21: #1022, extracted from four independent enumerations and widened
///         to admit subject filters
///   1.1 — #1297 round 1 (docs only): `QueryInspection.isFilterOnly` reads `runsAsFilterOnly`, as the
///         service does
public extension SearchParameters {

    /// `true` when this parameter set can run as a filter-only query — no keyword, phrase, or
    /// prefix required — because at least one SQL-side filter constrains it on its own.
    var supportsFilterOnlySearch: Bool {
        personRef != nil
            || personRollupId != nil
            || subjectBucketKey != nil
            || subjectBucket != nil
            || subjectRef != nil
    }

    /// `true` when this query will execute with **no FTS5 MATCH at all** — the browse shape.
    ///
    /// One definition, because the last time this rule was spelled out per site it was spelled out
    /// five times and three of them disagreed (#1022). `SearchService` uses it to decide whether to
    /// run without a MATCH; both view models use it to ask for no first page, which only a search with words has
    /// (`SearchListFetch`); and the Query
    /// Inspector uses it to say a query is filters only, so it never says so of a search that throws.
    var runsAsFilterOnly: Bool { supportsFilterOnlySearch && !hasTextTerms }

    /// `true` when the reader supplied text that an FTS5 MATCH would carry — a keyword, a phrase,
    /// a prefix, or an exclusion.
    ///
    /// ## Why the filter-only path has to ask
    /// `makeMatchExpressions` renders no `corpus` expression unless `includeDocumentText`, and no
    /// `userContent` unless summaries or notes are in scope. So "both expressions are nil" is NOT
    /// the same question as "the reader typed nothing": turn every content scope off and a real
    /// keyword renders nothing at all. Admitting that to the filter-only path would run the bare
    /// filter and **discard the text in silence** — the reader searching *berlin* inside one topic
    /// would get the whole topic back and no indication their word was dropped. Exclusions have the
    /// same shape and are worse, because an exclusion silently dropped WIDENS the result set.
    ///
    /// So a query with text and no scope is a scope error, not a filter-only search, and the
    /// service says so rather than quietly answering a different question.
    var hasTextTerms: Bool {
        !(keywords ?? "").trimmingCharacters(in: .whitespaces).isEmpty
            || !(phrase ?? "").trimmingCharacters(in: .whitespaces).isEmpty
            || !(prefixWildcard ?? "").trimmingCharacters(in: .whitespaces).isEmpty
            || !excludedTerms.isEmpty
    }
}


// MARK: - SearchResult

/// A single full-text search result from `SearchService.search`.
///
/// Results are ordered by BM25 relevance score. Lower (more negative) = more relevant.
/// The `snippet` field contains the output of SQLite's `snippet()` function with
/// `<b>` / `</b>` delimiters around the first matching run.
///
/// Version history:
///   1.0 — Session 09: initial implementation
///   1.1 — Session 38: `isEditorialNote` field added
///   1.2 — Session 122: `dateISO` field added. Populated from
///          `document_dates.date_iso` (e.g. `"1969-02-15"`). Used by the macOS
///          search window's date-asc / date-desc sort so results are ordered
///          chronologically rather than by the free-text `dateline` string,
///          which begins with the place of authorship and a textual month name
///          and therefore cannot be sorted as a date.
///   1.3 — Session 2026-06-08: `isFrontMatter` field added. Populated from
///          `document_cache.is_front_matter`. Used by search result rows to show a
///          teal "Front Matter" badge distinct from the purple editorial-note badge.
///   1.4 — index version 72: `indexedClassification`, the marking the index stores for the
///          document (`document_sources.classification`), and `classificationMarking`, the one a
///          row shows, which is the stored value where the source note prints none: the marking
///          the volumes covering 1932–1954 print in the opener
///   1.5 — row L178: `awaitsSnippet`, for a row of a long list, whose lines are cut when a page shows it
public struct SearchResult: Sendable, Identifiable {

    /// Document identifier (e.g. `"d1"`), unique within its volume.
    public let documentId: String

    /// Volume this document belongs to (e.g. `"frus1969-76v01"`).
    public let volumeId: String

    /// Printed document number, if present.
    public let documentNumber: String?

    /// Document header / title line.
    public let header: String

    /// Dateline string (place and date of authorship), if present.
    /// This is a free-text TEI value like `"Washington, March 5, 1969"` and is
    /// intended for **display only**. Do not sort on it — use `dateISO` instead.
    public let dateline: String?

    /// Canonical ISO 8601 date string from `document_dates.date_iso`, e.g.
    /// `"1969-02-15"` or (for partial-precision dates) `"1969"`. Sorts correctly
    /// as a string. `nil` for genuinely undated documents.
    public let dateISO: String?

    /// The latest day of the row's date, `document_dates.date_iso_max`, when the index holds
    /// one (index version 70): the same day as `dateISO` for a document dated to a day, the end
    /// of the span for a section's row, which is dated by the documents it holds.
    public let dateISOMax: String?

    /// How precisely the index dates the row — a day, a month or a year — when it says.
    public let datePrecision: DatePrecision?

    /// Source note describing archival provenance, if present.
    public let sourceNote: String?

    /// Context snippet with matching terms wrapped in `<b>…</b>`; empty while ``awaitsSnippet``.
    public let snippet: String

    /// Whether the row's lines are still to be cut (row L178): `SearchService.searchRows(parameters:limit:offset:)`
    /// lists a search's rows without reading their documents' text, and `SearchService.snippets(for:parameters:)`
    /// cuts the lines of the rows a page shows. A row that awaits its lines has some, so nothing says it has none.
    public let awaitsSnippet: Bool

    /// BM25 relevance score. Lower (more negative) = more relevant.
    ///
    /// For a SEMANTIC row (`semanticScore != nil`) this carries the NEGATED cosine, so the
    /// lower-is-better convention every consumer assumes — the date sorts' tie-break, the
    /// undated-tail ordering — holds without a mode branch. The cosine itself is never shown
    /// from this field; display reads `semanticScore`.
    public let bm25Score: Double

    /// The exact int8 cosine in the pinned semantic space, present only on rows produced by
    /// the Meaning search mode (V-5 hybrid page). Display-only — ordering rides `bm25Score`.
    public let semanticScore: Double?

    /// Subject tag IDs associated with this document.
    public let subjectTagIds: [String]

    /// User tag IDs associated with this document.
    public let userTagIds: [String]

    /// Whether this document is a FRUS editorial note rather than a primary-source document.
    public let isEditorialNote: Bool

    /// Whether this document was promoted from a prose-only front-matter structural div
    /// (preface, introduction, prefatoryNote, terms, etc.).
    ///
    /// Populated from `document_cache.is_front_matter` by the combined search
    /// query. Defaults to `false` for volumes indexed before the
    /// `is_front_matter` column was added (those volumes must be re-indexed for this
    /// field to carry correct values).
    public let isFrontMatter: Bool

    /// The classification marking the index stores for the document (`document_sources.classification`),
    /// or `nil`: the source note's, or since index version 72 the one the document prints in its opener
    /// where the note prints none. A row shows ``classificationMarking``, not this.
    public let indexedClassification: String?

    public var id: String { "\(volumeId)/\(documentId)" }

    /// The classification marking the row shows ("Secret; Nodis"), or `nil`: the source note's, read
    /// from ``sourceNote``, else ``indexedClassification``, which holds the marking the volumes
    /// covering 1932–1954 print in the opener (`IndexingPipeline.classificationMarking(sourceNote:stored:)`).
    public var classificationMarking: String? {
        IndexingPipeline.classificationMarking(sourceNote: sourceNote, stored: indexedClassification)
    }

    public init(
        documentId: String,
        volumeId: String,
        documentNumber: String? = nil,
        header: String,
        dateline: String? = nil,
        dateISO: String? = nil,
        dateISOMax: String? = nil,
        datePrecision: DatePrecision? = nil,
        sourceNote: String? = nil,
        snippet: String,
        bm25Score: Double,
        semanticScore: Double? = nil,
        subjectTagIds: [String] = [],
        userTagIds: [String] = [],
        isEditorialNote: Bool = false,
        isFrontMatter: Bool = false,
        indexedClassification: String? = nil,
        awaitsSnippet: Bool = false
    ) {
        self.documentId = documentId
        self.volumeId = volumeId
        self.documentNumber = documentNumber
        self.header = header
        self.dateline = dateline
        self.dateISO = dateISO
        self.dateISOMax = dateISOMax
        self.datePrecision = datePrecision
        self.sourceNote = sourceNote
        self.snippet = snippet
        self.bm25Score = bm25Score
        self.semanticScore = semanticScore
        self.subjectTagIds = subjectTagIds
        self.userTagIds = userTagIds
        self.isEditorialNote = isEditorialNote
        self.isFrontMatter = isFrontMatter
        self.indexedClassification = indexedClassification
        self.awaitsSnippet = awaitsSnippet
    }

    /// The day or span the index dates the row by, for a row whose text prints no dateline
    /// (index version 70, the owner's answer of 2026-10-20): "July 16, 1945",
    /// "August 21, 1945 – January 22, 1946", "July 1945", "1862"; `nil` for a row with no date.
    /// A section's row prints no dateline and is dated by the span of the documents it holds, so
    /// without this a search row for a meeting's list of those present said no day.
    public var drawnDate: String? {
        SearchResultDate.text(dateISO: dateISO, dateISOMax: dateISOMax, precision: datePrecision)
    }
}

// MARK: - SearchResultDate

/// The words for a stored date, at its stored precision (index version 70).
///
/// Foundation only, for the web edition: a `DateFormatter` with a localised template, as the
/// collection exporter's method appendix uses. Dates are read as `yyyy-MM-dd` in UTC and never
/// shifted: a stored day is a calendar day, not an instant (#1326).
public enum SearchResultDate {

    /// The text of `dateISO`, or of the span `dateISO`…`dateISOMax` where the two differ at
    /// `precision`, joined by an en dash; `nil` when `dateISO` is `nil` or not a date.
    ///
    /// - Parameters:
    ///   - dateISO: The first day, `yyyy-MM-dd`.
    ///   - dateISOMax: The last day, or `nil` for the first alone.
    ///   - precision: The stored precision; `nil` reads as a day, as the Chronology does.
    ///   - locale: The locale the words are formed in.
    public static func text(dateISO: String?, dateISOMax: String?, precision: DatePrecision?,
                            locale: Locale = .current) -> String? {
        guard let dateISO, let first = day(dateISO) else { return nil }
        let shown = precision ?? .day
        let firstText = format(first, precision: shown, locale: locale)
        guard let dateISOMax, dateISOMax != dateISO, let last = day(dateISOMax) else { return firstText }
        let lastText = format(last, precision: shown, locale: locale)
        return lastText == firstText ? firstText : "\(firstText) – \(lastText)"
    }

    /// `iso`'s first ten characters as a day at noon UTC, or `nil`.
    private static func day(_ iso: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd"
        guard let date = formatter.date(from: String(iso.prefix(10))) else { return nil }
        return date.addingTimeInterval(12 * 60 * 60)
    }

    /// `date` in the words its precision allows: the day, the month and year, or the year.
    private static func format(_ date: Date, precision: DatePrecision, locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = TimeZone(identifier: "UTC")
        switch precision {
        case .day: formatter.setLocalizedDateFormatFromTemplate("MMMMdyyyy")
        case .month: formatter.setLocalizedDateFormatFromTemplate("MMMMyyyy")
        case .year: formatter.setLocalizedDateFormatFromTemplate("yyyy")
        }
        return formatter.string(from: date)
    }
}

// MARK: - IndexingStage

/// The current phase of a single-volume indexing pass.
///
/// Emitted as part of `IndexingProgressUpdate` on the `IndexingPipeline.progressStream`.
///
/// ## Design note
/// The previous four-case sequence (parsing / extractingDates / indexingPersons /
/// buildingFTS5) implied four sequential passes. In practice the pipeline performs
/// a single XML parse that extracts documents, dates, persons, and cross-references
/// simultaneously, followed by batched SQLite writes. The two-phase model here
/// reflects the actual work: one parse pass, then N storage batches.
///
/// Version history:
///   1.0 — Session 51: initial implementation
///   2.0 — Session 112: replace four-stage sequence with .reading / .storingBatch / .complete
///   2.1 — Session 123: `.optimizing` case added so the UI can show progress during
///          the post-batch FTS5 `optimize()` phase (30–60 s on a full corpus rebuild).
///          Without this case the bulk-reindex UI appeared to stall on the last
///          volume's final `.storingBatch` until `optimize()` returned.
///   2.2 — #1695: `.failed` case added. A pass that threw reported nothing at all, so the
///          app's indexing banner and its Live Activity went on showing the volume as under way
///          for as long as the app ran.
public enum IndexingStage: Sendable, Equatable {
    /// Single-pass XML parse: document text, dates, persons, and cross-references
    /// are all extracted simultaneously. `totalDocuments` is 0 until the parse
    /// completes and the count is known.
    case reading
    /// Batched SQLite writes: FTS5 rows, document cache, and auxiliary tables.
    /// `current` is the 1-based batch number; `total` is the total batch count.
    case storingBatch(current: Int, total: Int)
    /// FTS5 `optimize()` is merging b-tree segments. Emitted once by
    /// `indexAllVolumes` after every volume has finished storing and before the
    /// final `.complete`. No sub-progress is available — the UI should show an
    /// indeterminate spinner. Carries `volumeId == ""` because it is a
    /// batch-wide phase, not per-volume.
    case optimizing
    /// All stages are complete for this volume (single-volume path) or for the
    /// whole batch (bulk path). `volumeId == ""` in the bulk-completion case.
    case complete
    /// The pass threw before it finished (#1695), and no `.complete` follows for it.
    /// `indexVolume(_:)` sends it once its first update has gone out, and
    /// `rebuildSearchIndexFromCache()` once its `.optimizing` has (`volumeId == ""` there). The
    /// counts are as far as the pass got. A whole-index pass never sends it: it reports each
    /// volume that fails on the volume-level stream and goes on.
    case failed
}

// MARK: - IndexingProgressUpdate

/// A fine-grained per-document progress event emitted by `IndexingPipeline.progressStream`.
///
/// Unlike `IndexingProgress` (the volume-level stream, whose consumer `ReindexView` was folded
/// into `StorageManagementView` in Session 118 and which now has no app-side subscriber), this
/// type carries per-document detail and throughput metrics for the inline `IndexingCapsule`
/// shown in `VolumeRowLabel` on iOS.
///
/// Version history:
///   1.0 — Session 51: initial implementation
public struct IndexingProgressUpdate: Sendable, Equatable {
    /// The volume currently being indexed.
    public let volumeId: String
    /// The current pipeline stage.
    public let stage: IndexingStage
    /// Number of documents fully processed so far in this volume.
    public let completedDocuments: Int
    /// Total documents in the volume (0 if not yet known).
    public let totalDocuments: Int
    /// Rolling throughput estimate in documents per second (≥ 0).
    public let docsPerSecond: Double

    public init(
        volumeId: String,
        stage: IndexingStage,
        completedDocuments: Int,
        totalDocuments: Int,
        docsPerSecond: Double
    ) {
        self.volumeId = volumeId
        self.stage = stage
        self.completedDocuments = completedDocuments
        self.totalDocuments = totalDocuments
        self.docsPerSecond = docsPerSecond
    }
}

// MARK: - VolumeMetadataDiscovered

/// Aggregate metrics emitted by `IndexingPipeline.metadataStream` once per volume,
/// immediately after the XML parse phase completes and before storage begins.
///
/// All integer counts are zero-safe — callers can compare against 0 without
/// optional handling. `dateRangeMin`/`dateRangeMax` are `nil` when no document
/// in the volume carries a parseable date.
///
/// Version history:
///   1.0 — Session 113: initial implementation
///   1.1 — Session 116: glossaryPersonNames added for IndexingContextCard key-persons chips
public struct VolumeMetadataDiscovered: Sendable {
    /// The volume that was just parsed.
    public let volumeId: String
    /// Total number of documents in the volume.
    public let totalDocuments: Int
    /// Number of documents classified as editorial notes.
    public let editorialNoteCount: Int
    /// Number of unique person refs mentioned across all documents.
    public let uniquePersonCount: Int
    /// Number of cross-reference edges originating from this volume.
    public let crossReferenceCount: Int
    /// Number of documents that carry a parseable date.
    public let datedDocumentCount: Int
    /// ISO-8601 earliest document date found, or `nil` if no dates are present.
    public let dateRangeMin: String?
    /// ISO-8601 latest document date found, or `nil` if no dates are present.
    public let dateRangeMax: String?
    /// Number of persons listed in the volume's biographical glossary.
    public let glossaryPersonCount: Int
    /// Number of terms listed in the volume's subject glossary.
    public let glossaryTermCount: Int
    /// Up to 12 person names from the volume's biographical glossary, sorted alphabetically.
    ///
    /// Populated from the first 12 entries (by name) in the parsed glossary. Empty when the
    /// volume carries no biographical glossary. Used by `IndexingContextCard` to render
    /// key-person chips while the write phase is in progress.
    public let glossaryPersonNames: [String]

    public init(
        volumeId: String,
        totalDocuments: Int,
        editorialNoteCount: Int,
        uniquePersonCount: Int,
        crossReferenceCount: Int,
        datedDocumentCount: Int,
        dateRangeMin: String?,
        dateRangeMax: String?,
        glossaryPersonCount: Int,
        glossaryTermCount: Int,
        glossaryPersonNames: [String] = []
    ) {
        self.volumeId = volumeId
        self.totalDocuments = totalDocuments
        self.editorialNoteCount = editorialNoteCount
        self.uniquePersonCount = uniquePersonCount
        self.crossReferenceCount = crossReferenceCount
        self.datedDocumentCount = datedDocumentCount
        self.dateRangeMin = dateRangeMin
        self.dateRangeMax = dateRangeMax
        self.glossaryPersonCount = glossaryPersonCount
        self.glossaryTermCount = glossaryTermCount
        self.glossaryPersonNames = glossaryPersonNames
    }
}

// MARK: - IndexingProgress

/// A progress event emitted by `IndexingPipeline.progress`.
///
/// Consumed by the Search view to display indexing status and completion state.
///
/// Version history:
///   1.0 — Session 09: initial implementation
public struct IndexingProgress: Sendable {

    /// Current indexing state.
    public enum State: Sendable {
        /// No indexing is in progress.
        case idle
        /// A volume is actively being indexed.
        case indexing(volumeId: String, current: Int, total: Int)
        /// All queued volumes have been indexed successfully.
        case completed(volumeCount: Int, documentCount: Int)
        /// A volume failed to index (indexing of other volumes continues).
        case failed(volumeId: String, error: String)
    }

    public let state: State
    public let timestamp: Date

    public init(state: State, timestamp: Date = .now) {
        self.state = state
        self.timestamp = timestamp
    }
}
