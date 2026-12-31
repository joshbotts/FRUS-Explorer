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

// MARK: - Result Types

/// Document frequency broken down by year of origin.
///
/// `year` is the year of the documents' own dates, and for a page with none the
/// first year its volume covers (``CorpusAnalyticsService``, *Year bucketing*).
///
/// Version history:
///   1.0 — Session 98: initial implementation
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
public struct YearFrequency: Sendable, Identifiable {
    public let year: Int
    public let count: Int
    public var id: Int { year }
}

/// Document frequency for a single `(year, volumeId)` pair — the per-source breakdown
/// behind the By-Year / By-Decade charts, used to color-code each period by the
/// volumes contributing the matches (the analytics analogue of the Chronology
/// distribution chart).
///
/// Version history:
///   1.0 — Session 165: source color-coding for the time-series analytics charts
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
public struct YearVolumeFrequency: Sendable, Identifiable {
    public let year: Int
    public let volumeId: String
    public let count: Int
    public var id: String { "\(year)/\(volumeId)" }
}

/// Document frequency broken down by FRUS subseries.
///
/// The subseries is the volume ID's leading year (or year range) — the same
/// publication-era bucket the Corpus Browser groups on (e.g. `frus1969-76v01` →
/// `1969-76`, `frus1945Berlinv01` → `1945`); see `subseries(fromVolumeId:)`.
/// Documents whose volume IDs cannot be parsed are omitted.
///
/// Version history:
///   1.0 — Session 98: initial implementation
///   1.1 — #208: subseries derived by the leading-year algorithm (Corpus Browser parity)
///   1.2 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
public struct SubseriesFrequency: Sendable, Identifiable {
    public let subseries: String
    public let count: Int
    public var id: String { subseries }
}

/// Document frequency broken down by individual FRUS volume.
///
/// `volumeId` is the full volume identifier (e.g. `frus1969-76v01`). The display
/// label (the human-readable volume title) is resolved by the view from the
/// manifest — only the ID and count are computed here. Volumes in which the query
/// term does not appear are omitted entirely, mirroring `SubseriesFrequency`.
///
/// Version history:
///   1.0 — Session 163: initial implementation (By-Volume analytics axis)
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
public struct VolumeFrequency: Sendable, Identifiable {
    public let volumeId: String
    public let count: Int
    public var id: String { volumeId }
}

// `TermCount` moved to `WordCloudKit` in O-1 — the generator emits the same type.

/// Document frequency aggregated into ten-year buckets (1860s, 1870s, …).
///
/// The decade is the year floored to the nearest ten: a document dated 1973
/// is counted under `decadeStart = 1970`. Documents whose date cannot be
/// resolved to a year are excluded.
///
/// Version history:
///   1.0 — Session 121: initial implementation
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
///   1.2 — 2026-11-22 (FRUS Explorer Light, #1928): a public initialiser, the memberwise one spelt out,
///          so a host that sums a series into decades, as the analytics view does, makes the kit's type
public struct DecadeFrequency: Sendable, Identifiable {
    /// The first calendar year of the ten-year bucket (e.g. `1960` for the 1960s).
    public let decadeStart: Int
    /// The documents (or, for an occurrence series summed into decades, the occurrences) in the decade.
    public let count: Int
    /// The decade's first year, which no two buckets of one series share.
    public var id: Int { decadeStart }

    /// Creates a decade's bucket.
    ///
    /// - Parameters:
    ///   - decadeStart: The decade's first year, a multiple of ten: `1970` for the 1970s, where a year 1973 falls.
    ///   - count: What the decade holds.
    public init(decadeStart: Int, count: Int) {
        self.decadeStart = decadeStart
        self.count = count
    }
}

/// Document frequency aggregated per calendar month.
///
/// Documents whose `date_iso` lacks a month component (e.g. only `"1969"`) are
/// excluded — they cannot be placed in a specific month bucket.
///
/// Version history:
///   1.0 — Session 121: initial implementation
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
public struct MonthFrequency: Sendable, Identifiable {
    /// First day of the month, used for Swift Charts date-axis positioning.
    public let date: Date
    /// Display label in `yyyy-MM` form (e.g. `"1969-02"`).
    public let label: String
    public let count: Int
    public var id: String { label }
}

/// Document frequency aggregated per calendar day.
///
/// Documents whose `date_iso` lacks a day component (e.g. only `"1969-02"` or
/// only `"1969"`) are excluded — they cannot be placed on a specific day.
///
/// Version history:
///   1.0 — Session 121: initial implementation
///   1.1 — #1327: carries `label`, the stored calendar day, and is identified by it.
///         `date` is now ONLY a plotting coordinate. Every consumer that wants to know
///         which day — or which year — a row belongs to reads the label, so no time zone
///         is consulted and none can disagree with another.
///   1.2 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
public struct DayFrequency: Sendable, Identifiable {
    /// The day, used for Swift Charts date-axis positioning. Built in the device's
    /// calendar so that it matches the chart domain, which is built the same way.
    ///
    /// **Do not read a year or a day back out of this.** It is an instant, and which
    /// calendar day an instant falls on depends on the zone reading it. Use `label`.
    public let date: Date
    /// Display label in `yyyy-MM-dd` form (e.g. `"1944-06-06"`): the day as `date_iso`
    /// stores it, carried through verbatim.
    public let label: String
    public let count: Int
    public var id: String { label }

    /// The calendar year this row belongs to, read off the stored day.
    ///
    /// The year-range filter reads this rather than `date` (#1327). A year taken from an instant
    /// is the year in whichever zone does the reading, which is how 793 corpus documents dated
    /// 1 January came to be filtered as the previous year's.
    public var year: Int? { Int(label.prefix(4)) }
}

/// Snapshot of an `AnalyticsView` query, used to hand a term and date window
/// off between Corpus Analytics and Search.
///
/// ## Cross-view handoff
/// This struct mirrors the role `SearchParameters` plays for `pendingSearch`:
/// a lightweight, `Sendable`/`Equatable` value placed on `AppState.pendingAnalytics`
/// that the destination view observes, applies, and clears.
///
/// - `Search → Analytics` (Direction B): when a search hits `SearchViewModel
///   .searchHardLimit`, `SearchView` offers to open Analytics seeded with the
///   submitted keywords (and the active date filter, if any) so the user can
///   visualize the result distribution over time and pick a narrower range.
/// - `Analytics → Search` (Direction A): `AnalyticsView` offers to jump to
///   Search pre-filled with `committedTerm` and the current year-range filter
///   (via `SearchParameters`, not this type) so the user can see the matching
///   documents directly.
///
/// `yearRangeStart`/`yearRangeEnd` are plain integer years — `AnalyticsView`
/// stores its range that way — and are converted to `DateRange`'s ISO strings
/// only when building `SearchParameters` for the reverse handoff.
///
/// ## The scope
/// At most one of ``scopeVolumeIds``, ``scopeRecord`` and ``scopeSearch`` says what the chart counts, and none of them is
/// every indexed volume. `scopeLabel` names it. A word cloud of volumes hands over its volumes, and one of the reader's own
/// sets hands over the set; a search hands over its volumes or its set, or, narrowed in any other way, itself
/// (``AnalyticsSearchHandoff/chart(of:inside:tagName:volumesName:)``). Until row L194 a chart took volumes alone, so a
/// cloud of a tag and a search inside a working corpus both opened the whole series' chart.
///
/// Version history:
///   1.0 — Session 2026-06-07: introduced for Search ↔ Analytics integration
///   1.1 — Session 164: `scopeVolumeIds` / `scopeLabel` for the Word Cloud → Analytics
///          handoff (volume / subseries scope, with whole-corpus fallback)
///   1.2 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
///   1.3 — 2026-12-30 (row L194, the owner's answers 748, 749 and 1019): `scopeRecord` and `scopeSearch`
/// `Codable & Hashable` since CW-9b, so the same value can key the iOS
/// `corpusAnalyticsScene` window: `openWindow(value:)` and `AppState.openAuxWindow` both require
/// it. Every field is optional but the term, so a window kept by an earlier version opens again.
public struct AnalyticsParameters: Sendable, Equatable, Codable, Hashable {
    /// The keyword term to chart. Required — `AnalyticsView.runSearch()` is a
    /// no-op for an empty term.
    public var term: String

    /// Optional lower bound for the chart's year-range filter. When `nil`,
    /// `AnalyticsView` keeps its default (1861).
    public var yearRangeStart: Int?

    /// Optional upper bound for the chart's year-range filter. When `nil`,
    /// `AnalyticsView` keeps its default (current calendar year).
    public var yearRangeEnd: Int?

    /// Optional volume-ID scope. When non-empty, Corpus Analytics restricts every
    /// count to documents in these volumes. `nil` or empty is no choice of volumes.
    public var scopeVolumeIds: [String]?

    /// Human-readable label for the active scope (e.g. a volume or subseries title),
    /// surfaced in the Analytics UI so the user knows the counts are scoped. `nil`
    /// for a corpus-wide query.
    public var scopeLabel: String?

    /// One of the reader's own sets, by its record, whose documents alone the chart counts. The set is read when the chart
    /// is drawn, so a record deleted since is a scope of nothing, and never everything.
    public var scopeRecord: ReaderSetRecord?

    /// The search whose documents the chart counts, where more narrowed it than volumes or one set.
    public var scopeSearch: AnalyticsSearchScope?

    /// Creates a parameter snapshot to seed `AnalyticsView`.
    public init(term: String, yearRangeStart: Int? = nil, yearRangeEnd: Int? = nil,
         scopeVolumeIds: [String]? = nil, scopeLabel: String? = nil,
         scopeRecord: ReaderSetRecord? = nil, scopeSearch: AnalyticsSearchScope? = nil) {
        self.term = term
        self.yearRangeStart = yearRangeStart
        self.yearRangeEnd = yearRangeEnd
        self.scopeVolumeIds = scopeVolumeIds
        self.scopeLabel = scopeLabel
        self.scopeRecord = scopeRecord
        self.scopeSearch = scopeSearch
    }
}

// MARK: - CorpusAnalyticsService

/// Provides corpus-level frequency analytics over the FTS5 search index.
///
/// All query methods run on the actor's executor (off the main thread),
/// so callers on `@MainActor` automatically get background execution via
/// `await` without needing `Task.detached`.
///
/// ## Caching
/// Results are cached in memory using the query term as key, bounded at
/// 50 entries per cache dictionary. The full `document_dates` table is
/// fetched once from `IndexingPipeline` and cached in `documentDateCache`;
/// it is cleared alongside the other caches when `invalidateCache()` is
/// called (e.g. after a volume is indexed or deleted).
///
/// ## Year bucketing
/// `termFrequencyByYear(term:)` groups results by the **actual date** of
/// each matching document, taken from the `date_iso` column of the
/// `document_dates` auxiliary table (e.g. `"1969-02-15"` → year 1969).
/// A page with no stored date counts in the first year its volume covers, by the
/// one rule for a volume's years (`VolumeManifestEntry.coveredYears`), which the
/// host's catalogue gives (``init(fts5Store:pipeline:firstYears:)``).
///
/// ## Volume ID Parsing
/// FRUS volume IDs follow the pattern `frus{subseries}{area?}v{number}[suffix]`,
/// for example `frus1969-76v01`. The first four digits after "frus" date a page with
/// no date of its own where no catalogue names its volume. The subseries is the **leading year (or year range)** only — the same
/// value `ManifestGeneratorCore.VolumeIDParser` bakes into `manifest.json` and the
/// Corpus Browser groups on (`subseries(fromVolumeId:)`, #208).
///
/// ## Analytics Coverage
/// - `termFrequencyByYear(term:)` — matching docs per year (actual document date)
/// - `termFrequencyBySubseries(term:)` — matching docs per subseries (volume ID)
/// - `termFrequencyByVolume(term:)` — matching docs per individual volume (volume ID)
///
/// Version history:
///   1.0 — Session 98: initial implementation
///   1.1 — Session 119: `termFrequencyByYear` now uses per-document `date_iso`
///          from `IndexingPipeline.allDocumentDates()` instead of bucketing by
///          volume start year; `pipeline` dependency added; `documentDateCache`
///          lazy-populated and cleared with other caches on `invalidateCache()`
///   1.2 — Session 121: add `termFrequencyByDecade`, `termFrequencyByMonth`, and
///          `termFrequencyByDay`; new `DecadeFrequency`/`MonthFrequency`/`DayFrequency`
///          result types; multi-word queries are now split on whitespace and ANDed
///          (each word individually Porter-stemmed) rather than treated as a single
///          opaque keyword
///   1.3 — Session 163: add `termFrequencyByVolume` (and `VolumeFrequency`) for the
///          By-Volume analytics axis; mirrors `termFrequencyBySubseries` but buckets
///          by full volume ID. New `volumeFrequencyCache` cleared in `invalidateCache()`.
///   1.4 — Session 163: queries now parse the term with `FTS5InlineQueryParser` (the same
///          parser the main Search box uses) instead of a naive whitespace split, so
///          quoted phrases, `OR`/`NOT`, and wildcards behave identically in Analytics and
///          Search. Fixes analytics over-reporting hits for quoted phrase queries (it had
///          been silently downgrading `"a b"` to a loose `a AND b`).
///   1.5 — Prep-B (analytics CA-track): add `documentTotalsByYear`/`documentTotalsByDecade`
///          — the per-period count of ALL indexed documents (the normalization
///          denominator CA-4 consumes), derived from the cached `resolvedDocumentDates()`
///          and cached in `documentTotalsByYearCache` (cleared on `invalidateCache()`).
///   1.6 — CA-4 review fix: `documentTotalsByYear` now counts the SAME document
///          population as the numerator (`termFrequencyByYear`) — every indexed document
///          via `IndexingPipeline.allDocumentKeysWithDates()`, dated docs by `date_iso`
///          year and undated docs by volume start year — instead of only the dated
///          subset. Fixes normalized shares exceeding 100% when a volume's start year
///          received undated matched documents the dated-only denominator lacked.
///          New `allDocumentKeysWithDatesCache` cleared in `invalidateCache()`.
///   1.7 — CA-5 (analytics CA-track): removed the dead `topTermsByYear(year:limit:)`
///          stub (it returned `[]` and was wired to no UI). Per-era person analytics
///          in `PersonAnalyticsView` are the honest replacement, computed over
///          `person_mentions × document_dates` in `PersonMentionStore` (CA-5).
///   1.8 — #1297 round 1 (docs only): `makeQuery(from:)` names the parser's refusals and the exact-word
///          refusal instead of "no positive search content", and `unsupportedExactTerms(in:)` says it lists
///          only the marks parser 6.3 applies — a mark in one OR alternative is ignored and charted by stem
///   1.9 — #1297 round 2 (docs only): `unsupportedExactTerms(in:)` states the `=` rule by requirement and per operand
///          (`ParsedOperand.isExactApplied`, parser 6.4), which `ParsedQuery.exactTerms` and so both refusals already read
///   1.10 — #1297 round 3 (docs only): `unsupportedExactTerms(in:)` states parser 6.5's D4, under which
///          `=containment OR =containment alliance`, marked in every alternative, is refused where 6.4 charted it
///   1.11 — #1297 round 4 (docs only): `unsupportedExactTerms(in:)` lists words, not operands — parser 6.6 names a word
///          once however its marks are spelled, so `=Soviet =soviet` lists `Soviet`, and
///          `=Containment. OR =containment alliance`, one word marked in every alternative, is refused where 6.5 charted it
///   1.12 — #1299 (docs only): `makeQuery(from:)` names the Multiple words help text's current key,
///          `analytics.info.multiword.body.v3`
///   1.13 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
///   1.14 — 2026-11-22 (FRUS Explorer Light, #1913): `termOccurrencesByYearAndVolume` caches in a
///          dictionary of its own, `yearVolumeOccurrenceCache`, keyed as the documents series is, where it
///          shared `yearVolumeFrequencyCache` under an `occ:` prefix that a documents query for a term spelt
///          with that prefix could meet; cleared with the others by `invalidateCache()`
///   1.15 — 2026-12-22 (row L170, #2321): the documents a term matches come from the pipeline's
///          `documentKeysMatching`, which lists a search's whole match, where they came from `FTS5Store`'s bare
///          `MATCH`. So a phrase stops at the ends of a document's heading here as it does in Search. `makeQuery(from:)`
///          is `makeExpression(from:)`
///   1.16 — 2026-12-23 (L176, the owner's answers 793 and 836): a page with no date counts in the first year its volume
///          covers, which the host's catalogue gives (`init(fts5Store:pipeline:firstYears:)`), and no longer in the first
///          year of the volume's file name: `frus1969-76v37`, Energy Crisis, covers 1974–1980. And `datedPeriods(volumeIds:)`,
///          the months and the days that hold documents, where a line by month or by day may stand at zero
///   1.17 — 2026-12-30 (row L194, the owner's answers 748, 749 and 1028): every method takes a ``CorpusAnalyticsScope``, which
///          can be a set of documents, where it took volumes alone and read an empty set of them as every volume. And
///          ``documentYears(scope:within:)``, the years a chart of a scope opens on
public actor CorpusAnalyticsService {

    // MARK: - Dependencies

    private let fts5Store: FTS5Store
    private let pipeline: IndexingPipeline
    /// The host's catalogue, as ``firstYears(of:)`` reads it: the first year each volume covers, by id. Asked for once
    /// between two calls of ``invalidateCache()``, so a volume added since the launch has its own.
    private let firstYears: @Sendable () async -> [String: Int]

    // MARK: - Caches

    private var yearFrequencyCache: [String: [YearFrequency]] = [:]
    /// What ``firstYears`` last gave.
    private var firstYearsCache: [String: Int]? = nil
    /// The documents series by (year, volume), `termFrequencyByYearAndVolume`'s.
    private var yearVolumeFrequencyCache: [String: [YearVolumeFrequency]] = [:]
    /// The occurrence series by (year, volume), `termOccurrencesByYearAndVolume`'s, from which
    /// `termOccurrencesByYear` sums its years: a dictionary apart from the documents series', so that no
    /// term can be keyed into the other series (#1913), with the same keys, `scopedCacheKey(term:scope:)`.
    private var yearVolumeOccurrenceCache: [String: [YearVolumeFrequency]] = [:]
    private var subseriesFrequencyCache: [String: [SubseriesFrequency]] = [:]
    private var volumeFrequencyCache: [String: [VolumeFrequency]] = [:]
    private var decadeFrequencyCache: [String: [DecadeFrequency]] = [:]
    private var monthFrequencyCache: [String: [MonthFrequency]] = [:]
    private var dayFrequencyCache: [String: [DayFrequency]] = [:]
    /// Lazily populated on the first `termFrequencyByYear` call; maps
    /// `"volumeId/documentId"` → `date_iso` string (e.g. `"1969-02-15"`).
    private var documentDateCache: [String: String]? = nil
    /// Lazily populated on the first `documentTotalsByYear` call: **every** indexed
    /// document (including undated ones), each with its optional `date_iso`. This is
    /// the population the normalization denominator counts — the same population the
    /// term-frequency numerator draws from (dated docs by `date_iso`, undated docs by
    /// their volume's first year), so a normalized share never exceeds 100%.
    private var allDocumentKeysWithDatesCache: [IndexedDocumentDate]? = nil
    /// Cache for `documentTotalsByYear` keyed by the scope
    /// (`scopedCacheKey(term:scope:)` with an empty term is the whole-corpus key).
    /// Reused by `documentTotalsByDecade`, which buckets from the per-year totals.
    private var documentTotalsByYearCache: [String: [Int: Int]] = [:]
    /// Cache for ``datedPeriods(scope:)``, keyed by the scope as the totals are.
    private var datedPeriodsCache: [String: DatedPeriods] = [:]
    /// Cache for the `rowid → (volumeId, documentId)` map behind the occurrence numerator (PR-D).
    /// One entry for the whole index; cleared with everything else by `invalidateCache()`.
    private var rowidKeyCache: [Int64: (volumeId: String, documentId: String)]? = nil
    private let cacheLimit = 50

    // MARK: - Initialiser

    /// - Parameters:
    ///   - fts5Store: The index the terms are counted in.
    ///   - pipeline: The pipeline over the same index, which dates its documents.
    ///   - firstYears: The first year each volume of the host's catalogue covers, by id (``firstYears(of:)``), for the pages
    ///     that carry no date. A volume it doesn't name, or every one with a host that passes nothing, counts by the first
    ///     year in its id (``startYear(fromVolumeId:)``).
    public init(fts5Store: FTS5Store, pipeline: IndexingPipeline,
                firstYears: @escaping @Sendable () async -> [String: Int] = { [:] }) {
        self.fts5Store = fts5Store
        self.pipeline = pipeline
        self.firstYears = firstYears
    }

    /// The first year each of `entries` covers, by volume id, by the one rule for a volume's years
    /// (`VolumeManifestEntry.coveredYears`).
    public nonisolated static func firstYears(of entries: [VolumeManifestEntry]) -> [String: Int] {
        entries.reduce(into: [:]) { years, entry in years[entry.volumeId] = entry.coveredYears?.first }
    }

    // MARK: - Cache Management

    /// Flushes all in-memory caches, including the document-date lookup table.
    ///
    /// Call after the FTS5 index has been modified (e.g. a volume was indexed
    /// or deleted) so stale analytics results are not served.
    public func invalidateCache() {
        yearFrequencyCache.removeAll()
        yearVolumeFrequencyCache.removeAll()
        yearVolumeOccurrenceCache.removeAll()
        subseriesFrequencyCache.removeAll()
        volumeFrequencyCache.removeAll()
        decadeFrequencyCache.removeAll()
        monthFrequencyCache.removeAll()
        dayFrequencyCache.removeAll()
        documentTotalsByYearCache.removeAll()
        datedPeriodsCache.removeAll()
        firstYearsCache = nil
        documentDateCache = nil
        allDocumentKeysWithDatesCache = nil
        rowidKeyCache = nil
    }

    // MARK: - Private Helpers

    /// Returns the cached document-date dictionary, fetching it from the
    /// pipeline on first call.
    ///
    /// The dictionary maps `"volumeId/documentId"` → ISO 8601 date string.
    /// Populated once per cache lifetime; cleared by `invalidateCache()`.
    private func resolvedDocumentDates() async throws -> [String: String] {
        if let cached = documentDateCache { return cached }
        let dates = try await pipeline.allDocumentDates()
        documentDateCache = dates
        return dates
    }

    /// The year a document counts in, on By Year and By Decade and in both sides of a share: its own, by the first four
    /// characters of its stored day ("yyyy-MM-dd", or occasionally "yyyy"), or, for a page with no date, the first year its
    /// volume covers. `nil` leaves it out: nothing gives its volume a year.
    ///
    /// - Parameters:
    ///   - dateISO: The document's stored day, or `nil`.
    ///   - volumeId: Its volume.
    ///   - firstYears: ``resolvedFirstYears()``.
    private nonisolated static func year(ofDocumentDated dateISO: String?, in volumeId: String,
                                         firstYears: [String: Int]) -> Int? {
        if let dateISO { return Int(dateISO.prefix(4)) }
        return firstYears[volumeId] ?? startYear(fromVolumeId: volumeId)
    }

    /// The host's first years, asked for once between two calls of ``invalidateCache()``.
    private func resolvedFirstYears() async -> [String: Int] {
        if let cached = firstYearsCache { return cached }
        let years = await firstYears()
        firstYearsCache = years
        return years
    }

    /// Returns the cached "every indexed document with its optional date" list,
    /// fetching it from the pipeline on first call.
    ///
    /// Undated documents carry a `nil` `dateISO`. This is the population the
    /// normalization denominator counts. Populated once per cache lifetime; cleared
    /// by `invalidateCache()`.
    private func allDocumentKeysWithDates() async throws -> [IndexedDocumentDate] {
        if let cached = allDocumentKeysWithDatesCache { return cached }
        let keys = try await pipeline.allDocumentKeysWithDates()
        allDocumentKeysWithDatesCache = keys
        return keys
    }

    /// The indexed documents of `scope`, each with its date.
    private func documents(in scope: CorpusAnalyticsScope) async throws -> [IndexedDocumentDate] {
        guard !scope.isEmpty else { return [] }
        let all = try await allDocumentKeysWithDates()
        guard scope != .everything else { return all }
        return all.filter { scope.contains(volumeId: $0.volumeId, documentId: $0.documentId) }
    }

    /// Renders the MATCH expression for an analytics term using the **same** inline-syntax
    /// parser as the main Search box (`FTS5InlineQueryParser`).
    ///
    /// This is what keeps Corpus Analytics and Search in agreement: a quoted
    /// `"defense materials"` becomes an ordered **phrase** match (not a loose AND of
    /// the two words), and `OR` / `NOT` / `term*` / `(grouping)` all behave exactly as
    /// they do in Search. Previously analytics split on whitespace and let
    /// `FTS5Query.sanitizeTerm` strip the quotes, silently downgrading every phrase to
    /// an AND — so analytics over-reported hits relative to Search for any quoted query.
    ///
    /// Returns `nil` when the parser refuses `term` — nothing typed, nothing positive once its
    /// negations apply, an approximation proved to match nothing, or groups nested past
    /// `FTS5InlineQueryParser.maximumGroupDepth` — which are the queries `SearchService` throws
    /// `FTS5Error.emptyQuery` for; and when `term` carries an exact-word filter, which this service
    /// refuses (below) where Search applies it. It used to say "no positive search content ...
    /// mirroring SearchService", which missed both the refusals that have content and the exact-word
    /// case, where the two services deliberately differ.
    ///
    /// A query the parser approximates is charted as its expression, as Search runs it: `cold OR -korea`
    /// charts `cold`. Search's Query Inspector reports what was left out and this service has no such
    /// surface, which is why the Multiple words help text (`analytics.info.multiword.body.v3`) says so.
    nonisolated private static func makeExpression(from term: String) -> String? {
        let parsed = FTS5InlineQueryParser.parseDetailed(term)
        guard let expression = parsed.expression else { return nil }
        // Refuse exact-word queries rather than answer a different question.
        //
        // `=word` is a POST-filter: the MATCH expression is the stem, and Search narrows the
        // matched rows afterwards with the `frus_exact_word` SQL function
        // (`IndexingPipeline.swift`). This service asks for the expression's documents with no
        // filter (`matchedKeys(_:in:)`), so charting the expression would count every document
        // containing the STEM. `=containment` would plot "containment", "contains"
        // and "container" together, while the chart's own "View N documents" hand-off sends the
        // researcher to Search, which filters, and shows fewer. Two numbers for one query, both
        // presented as authoritative, differing by an amount nobody could predict.
        //
        // Q-3b shipped exact-word mode specifically so a count could not lie; silently widening the
        // query here would undo that in the surface where a wrong count becomes a chart, and a
        // chart becomes an argument. `nil` propagates to an explicit, explained empty state in
        // `AnalyticsView` — see `unsupportedExactTerms`.
        guard parsed.exactTerms.isEmpty else { return nil }
        return expression
    }

    /// The documents whose text `expression` matches, as Search finds them (#2321).
    ///
    /// They come from the statement that lists a search's whole match (`IndexingPipeline.documentKeysMatching`), asked
    /// of the documents' text with no filter. So a phrase counts here where it counts in Search, and stops at the ends of
    /// a document's heading in both. `FTS5Store.matchedDocumentKeys` answered this until then: a `MATCH` alone, which
    /// can't know a document's heading, and which looked each document up in the index's largest table. For *government*
    /// that took 0.75 s, and this takes 0.07.
    ///
    /// - Parameters:
    ///   - expression: A MATCH expression (``makeExpression(from:)``).
    ///   - scope: The documents to keep.
    /// - Returns: The documents, each once.
    private func matchedKeys(_ expression: String, in scope: CorpusAnalyticsScope) async throws
        -> [(documentId: String, volumeId: String)] {
        guard !scope.isEmpty else { return [] }
        let keys = try await pipeline.documentKeysMatching(corpusMatch: expression, userContentMatch: nil,
                                                           filters: SearchSQLFilters())
        return keys.compactMap { key in
            guard let slash = key.firstIndex(of: "/") else { return nil }
            let volumeId = String(key[..<slash]), documentId = String(key[key.index(after: slash)...])
            guard scope.contains(volumeId: volumeId, documentId: documentId) else { return nil }
            return (documentId: documentId, volumeId: volumeId)
        }
    }

    /// The words in `term` that Search would filter to the literal word, which this service cannot honour —
    /// one per word, in the spelling of its first applied mark.
    ///
    /// Only the marks that apply, as the parser decides them (`ParsedOperand.isExactApplied`, parser 6.5;
    /// `ParsedQuery.exactTerms` names the words of exactly those operands, and ``makeExpression(from:)`` refuses on
    /// the same list): a mark applies where every match must contain the word through a marked operand — a
    /// required mark, or a mark in every `OR` alternative, as in `=containment OR =containment alliance` —
    /// and then on every positive mark on that word (D4). Wherever a match need not contain it — when only
    /// one `OR` alternative marks it, on a word an excluded group leaves optional, even beside the same word
    /// unmarked, as in `(=containment OR alliance) containment` — Search ignores it and runs the word by its
    /// stem, and so does this service, which names nothing and charts the stem. A mark on a prefix, or on a
    /// word the index splits into several terms (`=U.S.S.R.`), is always ignored. Before parser 6.3
    /// `=containment OR alliance` was refused here, with a reason naming a filter Search no longer applies.
    ///
    /// A word is what the exact-word filter reads (parser 6.6): capitalisation, the accents the filter folds (never
    /// letters such as `ø` or `ł`) and punctuation at either end of a mark do not make another one. `=Soviet =soviet`
    /// lists `Soviet` once, and `=Containment. OR =containment alliance` marks one word in every alternative, so it is
    /// refused and lists `Containment.`. The view prefixes each with `=`.
    ///
    /// Non-empty means every frequency function will return no data for `term`, by the deliberate
    /// refusal in ``makeExpression(from:)``. Callers use this to explain the empty result instead of
    /// showing a bare "No Results", which would read as "this word never appears" — the opposite of
    /// what an exact-word query with matches actually means.
    ///
    /// `nonisolated` and cheap: a parse, no I/O. Safe to call from a view body.
    public nonisolated static func unsupportedExactTerms(in term: String) -> [String] {
        FTS5InlineQueryParser.parseDetailed(term).exactTerms
    }

    /// Helper for the four date-bucketed methods. Returns the matched
    /// `(documentId, volumeId)` keys for the given term along with the cached
    /// document-date dictionary. Returns nil if `term` contains no searchable
    /// keywords.
    ///
    /// - Parameters:
    ///   - term: The keyword term, parsed with `FTS5InlineQueryParser`.
    ///   - scope: The documents to count.
    private func matchedDocsAndDates(term: String, scope: CorpusAnalyticsScope = .everything) async throws
        -> (keys: [(documentId: String, volumeId: String)], dates: [String: String])?
    {
        guard let expression = Self.makeExpression(from: term) else { return nil }
        let keys = try await matchedKeys(expression, in: scope)
        let dates = try await resolvedDocumentDates()
        return (keys, dates)
    }

    /// Builds the in-memory cache key for a query, folding in the scope so that scoped and corpus-wide results never
    /// collide (``CorpusAnalyticsScope/cacheKey``). A corpus-wide query keys on the bare term.
    ///
    /// The key names the term and the scope, not what was counted: each series keeps a cache of its
    /// own, so a key is read only in the series it was written in. The occurrence series by (year,
    /// volume) shared the documents series' cache until #1913, under the key of `"occ:"` and its term,
    /// which a documents query for a term spelt with that prefix met, so either could be served the
    /// other's numbers; it has a cache of its own now (`yearVolumeOccurrenceCache`), under this key.
    ///
    /// - Parameters:
    ///   - term: The query term.
    ///   - scope: What is counted.
    /// - Returns: A stable cache key unique to the `(term, scope)` pair, within one series' cache.
    private func scopedCacheKey(term: String, scope: CorpusAnalyticsScope) -> String {
        guard let key = scope.cacheKey else { return term }
        return term + "\u{1}" + key
    }

    // MARK: - Frequency Queries

    /// Returns the count of documents matching `term`, grouped by year.
    ///
    /// The year for each document is taken from the `date_iso` value stored
    /// in the `document_dates` auxiliary table (the actual document date, e.g.
    /// `"1969-02-15"` → 1969). A page with no stored date counts in the first year
    /// its volume covers. Documents for which neither source yields a valid year
    /// are silently omitted.
    ///
    /// Results are sorted by year ascending.
    ///
    /// - Parameters:
    ///   - term: A single keyword to search (no FTS5 operators).
    ///   - scope: The documents to count.
    /// - Returns: Array of `YearFrequency` sorted by `year` ascending.
    public func termFrequencyByYear(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [YearFrequency] {
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = yearFrequencyCache[cacheKey] { return cached }

        guard let (keys, dates) = try await matchedDocsAndDates(term: term, scope: scope) else { return [] }
        let firstYears = await resolvedFirstYears()

        var counts: [Int: Int] = [:]
        for key in keys {
            guard let y = Self.year(ofDocumentDated: dates["\(key.volumeId)/\(key.documentId)"], in: key.volumeId,
                                    firstYears: firstYears) else { continue }
            counts[y, default: 0] += 1
        }

        let result = counts
            .map { YearFrequency(year: $0.key, count: $0.value) }
            .sorted { $0.year < $1.year }

        insertIntoCache(&yearFrequencyCache, key: cacheKey, value: result)
        return result
    }

    /// Returns the count of documents matching `term`, broken down by
    /// `(year, volumeId)` — the per-source data behind the color-coded By-Year /
    /// By-Decade charts.
    ///
    /// Uses the same per-document year derivation as `termFrequencyByYear`
    /// (``year(ofDocumentDated:in:firstYears:)``), so summing the
    /// per-volume counts for a year reproduces that year's `termFrequencyByYear`
    /// total exactly. Results are sorted by year, then volume ID.
    ///
    /// - Parameters:
    ///   - term: A keyword query (same inline syntax as the other axes).
    ///   - scope: The documents to count.
    /// - Returns: Array of `YearVolumeFrequency`.
    public func termFrequencyByYearAndVolume(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [YearVolumeFrequency] {
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = yearVolumeFrequencyCache[cacheKey] { return cached }

        guard let (keys, dates) = try await matchedDocsAndDates(term: term, scope: scope) else { return [] }

        let firstYears = await resolvedFirstYears()

        // Key the counts by "year\u{1}volumeId" to avoid allocating a struct per hit.
        var counts: [String: Int] = [:]
        for key in keys {
            guard let y = Self.year(ofDocumentDated: dates["\(key.volumeId)/\(key.documentId)"], in: key.volumeId,
                                    firstYears: firstYears) else { continue }
            counts["\(y)\u{1}\(key.volumeId)", default: 0] += 1
        }

        let result: [YearVolumeFrequency] = counts.compactMap { pair, count in
            let parts = pair.split(separator: "\u{1}", maxSplits: 1)
            guard parts.count == 2, let y = Int(parts[0]) else { return nil }
            return YearVolumeFrequency(year: y, volumeId: String(parts[1]), count: count)
        }
        .sorted { $0.year != $1.year ? $0.year < $1.year : $0.volumeId < $1.volumeId }

        insertIntoCache(&yearVolumeFrequencyCache, key: cacheKey, value: result)
        return result
    }

    /// Returns the count of documents matching `term`, grouped into ten-year
    /// decade buckets.
    ///
    /// Each year is floored to the nearest ten — 1973 → 1970 — and counts are
    /// summed within the resulting bucket. Documents with no parseable year
    /// (neither in `date_iso` nor in the volume ID) are silently omitted.
    ///
    /// - Parameters:
    ///   - term: One or more whitespace-separated keywords. Multiple keywords are
    ///     AND-combined and individually Porter-stemmed (matching the main search
    ///     behaviour).
    ///   - scope: The documents to count.
    /// - Returns: Array of `DecadeFrequency` sorted by `decadeStart` ascending.
    public func termFrequencyByDecade(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [DecadeFrequency] {
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = decadeFrequencyCache[cacheKey] { return cached }

        // Reuse the per-year computation rather than re-walking the FTS5 result set.
        let yearData = try await termFrequencyByYear(term: term, scope: scope)
        var bucket: [Int: Int] = [:]
        for entry in yearData {
            let decade = (entry.year / 10) * 10
            bucket[decade, default: 0] += entry.count
        }
        let result = bucket
            .map { DecadeFrequency(decadeStart: $0.key, count: $0.value) }
            .sorted { $0.decadeStart < $1.decadeStart }

        insertIntoCache(&decadeFrequencyCache, key: cacheKey, value: result)
        return result
    }

    /// Returns the count of documents matching `term`, grouped per calendar month.
    ///
    /// Documents whose `date_iso` lacks a month component (e.g. `"1969"`) are
    /// excluded — they cannot be placed in a specific month. A page with no date is
    /// left out too: the years its volume covers say nothing of a month.
    ///
    /// Results are sorted by date ascending.
    ///
    /// - Parameters:
    ///   - term: One or more keywords (parsed identically to the other axes).
    ///   - scope: The documents to count.
    public func termFrequencyByMonth(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [MonthFrequency] {
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = monthFrequencyCache[cacheKey] { return cached }

        guard let (keys, dates) = try await matchedDocsAndDates(term: term, scope: scope) else { return [] }

        var counts: [String: Int] = [:]
        for key in keys {
            let compositeKey = "\(key.volumeId)/\(key.documentId)"
            guard let iso = dates[compositeKey], iso.count >= 7 else { continue }
            // Require a literal "yyyy-MM" prefix with a parseable two-digit month.
            let parts = iso.split(separator: "-")
            guard parts.count >= 2,
                  let year  = Int(parts[0]),
                  let month = Int(parts[1]),
                  (1...12).contains(month),
                  year > 0
            else { continue }
            let label = String(format: "%04d-%02d", year, month)
            counts[label, default: 0] += 1
        }

        let calendar = Calendar(identifier: .gregorian)
        let result: [MonthFrequency] = counts.compactMap { (label, count) in
            let parts = label.split(separator: "-")
            guard parts.count == 2,
                  let year = Int(parts[0]),
                  let month = Int(parts[1])
            else { return nil }
            var comps = DateComponents()
            comps.year = year
            comps.month = month
            comps.day = 1
            guard let date = calendar.date(from: comps) else { return nil }
            return MonthFrequency(date: date, label: label, count: count)
        }.sorted { $0.date < $1.date }

        insertIntoCache(&monthFrequencyCache, key: cacheKey, value: result)
        return result
    }

    /// Returns the count of documents matching `term`, grouped per calendar day.
    ///
    /// Documents whose `date_iso` is not a full `yyyy-MM-dd` are excluded.
    /// Results are sorted by date ascending. Note: for high-frequency terms
    /// spanning many decades this returns a very large number of points; callers
    /// should restrict the displayed range via the year-range filter.
    ///
    /// - Parameters:
    ///   - term: One or more keywords (parsed identically to the other axes).
    ///   - scope: The documents to count.
    public func termFrequencyByDay(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [DayFrequency] {
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = dayFrequencyCache[cacheKey] { return cached }

        guard let (keys, dates) = try await matchedDocsAndDates(term: term, scope: scope) else { return [] }

        // #1327: counted BY THE STORED DAY, and the plotting instant built afterwards in the
        // DEVICE's calendar — exactly as the By-Month series above builds its own dates.
        //
        // `date_iso` is a calendar day with no time and no zone. This used to turn it into an
        // instant at UTC midnight, and every consumer then read that instant back through
        // `Calendar(identifier: .gregorian)`, which uses the current time zone. The two disagreed
        // across a day boundary: west of UTC every 1 January point reported the PREVIOUS year to
        // the year-range filter, the totals footnote and the "View N documents" hand-off, while
        // the table beside them printed the true day from a UTC formatter of its own. Measured,
        // 793 documents in the corpus sit on a 1 January. East of UTC the same mismatch dropped
        // the last day of a selected range outside the chart's domain instead.
        //
        // Carrying the day as a label leaves nothing for a zone to move: the filter and every
        // label now read it directly. `date` survives only as a plotting coordinate, and is built
        // in the device's calendar because the chart domain is built in the device's calendar.
        let calendar = Calendar(identifier: .gregorian)

        var counts: [String: Int] = [:]
        for key in keys {
            let compositeKey = "\(key.volumeId)/\(key.documentId)"
            guard let iso = dates[compositeKey], iso.count == 10 else { continue }
            counts[iso, default: 0] += 1
        }

        let result: [DayFrequency] = counts
            .sorted { $0.key < $1.key }
            .compactMap { iso, count in
                let parts = iso.split(separator: "-")
                guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]),
                      let day = Int(parts[2]),
                      let date = calendar.date(from: DateComponents(year: year, month: month, day: day))
                else { return nil }
                return DayFrequency(date: date, label: iso, count: count)
            }

        insertIntoCache(&dayFrequencyCache, key: cacheKey, value: result)
        return result
    }

    /// Returns the count of documents matching `term`, grouped by subseries.
    ///
    /// Results are sorted by subseries string ascending. Documents in volumes
    /// whose IDs cannot be parsed are silently omitted.
    ///
    /// - Parameters:
    ///   - term: One or more whitespace-separated keywords (AND-combined).
    ///   - scope: The documents to count.
    /// - Returns: Array of `SubseriesFrequency` sorted by `subseries` ascending.
    public func termFrequencyBySubseries(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [SubseriesFrequency] {
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = subseriesFrequencyCache[cacheKey] { return cached }

        guard let expression = Self.makeExpression(from: term) else { return [] }
        let keys = try await matchedKeys(expression, in: scope)

        var counts: [String: Int] = [:]
        for key in keys {
            guard let sub = Self.subseries(fromVolumeId: key.volumeId) else { continue }
            counts[sub, default: 0] += 1
        }

        let result = counts
            .map { SubseriesFrequency(subseries: $0.key, count: $0.value) }
            .sorted { $0.subseries < $1.subseries }

        insertIntoCache(&subseriesFrequencyCache, key: cacheKey, value: result)
        return result
    }

    /// Returns the count of documents matching `term`, grouped by individual volume.
    ///
    /// Results are sorted by volume ID ascending. Volumes in which the term never
    /// appears are omitted (the same zero-omission behaviour as
    /// `termFrequencyBySubseries`). The caller resolves each `volumeId` to a display
    /// title via the manifest.
    ///
    /// - Parameters:
    ///   - term: One or more whitespace-separated keywords (AND-combined,
    ///     individually Porter-stemmed — identical handling to the other axes).
    ///   - scope: The documents to count.
    /// - Returns: Array of `VolumeFrequency` sorted by `volumeId` ascending.
    public func termFrequencyByVolume(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [VolumeFrequency] {
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = volumeFrequencyCache[cacheKey] { return cached }

        guard let expression = Self.makeExpression(from: term) else { return [] }
        let keys = try await matchedKeys(expression, in: scope)

        var counts: [String: Int] = [:]
        for key in keys {
            counts[key.volumeId, default: 0] += 1
        }

        let result = counts
            .map { VolumeFrequency(volumeId: $0.key, count: $0.value) }
            .sorted { $0.volumeId < $1.volumeId }

        insertIntoCache(&volumeFrequencyCache, key: cacheKey, value: result)
        return result
    }

    // MARK: - Corpus Document Totals (normalization denominator)

    /// Returns the count of **all** indexed documents per year — the denominator for
    /// the "% of documents" normalization mode (CA-4), independent of any search term.
    ///
    /// This counts exactly the same document population, and derives each document's
    /// year with exactly the same logic, as the term-frequency numerator
    /// (`termFrequencyByYear`): a document's year comes from the first four characters
    /// of its stored `date_iso` (e.g. `"1969-02-15"` → 1969) when present, else it
    /// is the first year its volume covers. **Undated** documents
    /// are therefore counted here (in that year), not dropped —
    /// which is what keeps the normalized share `matches / total ≤ 100%`. Enumerating
    /// only the dated subset (as an earlier version did) undercounted the denominator
    /// while the numerator still counted undated matches, so a share could exceed 100%.
    /// Documents whose year cannot be resolved from either source are omitted from both.
    ///
    /// - Parameter scope: The documents to count, so that the denominator covers what a scoped numerator does.
    /// - Returns: A `[year: totalDocuments]` dictionary. Empty when the index is empty.
    public func documentTotalsByYear(scope: CorpusAnalyticsScope = .everything) async throws -> [Int: Int] {
        let cacheKey = scopedCacheKey(term: "", scope: scope)
        if let cached = documentTotalsByYearCache[cacheKey] { return cached }

        let firstYears = await resolvedFirstYears()

        var totals: [Int: Int] = [:]
        for entry in try await documents(in: scope) {
            // The numerator's own rule, a page with no date included, so both sides count the same population.
            guard let y = Self.year(ofDocumentDated: entry.dateISO, in: entry.volumeId,
                                    firstYears: firstYears) else { continue }
            totals[y, default: 0] += 1
        }

        insertIntoCache(&documentTotalsByYearCache, key: cacheKey, value: totals)
        return totals
    }

    /// Returns the count of **all** indexed documents per ten-year decade bucket — the
    /// By-Decade denominator for the "% of documents" normalization mode (CA-4).
    ///
    /// Buckets the per-year totals from `documentTotalsByYear(scope:)` by flooring
    /// each year to the nearest ten (1973 → 1970), so numerator and denominator share
    /// the exact same bucketing the By-Decade chart uses.
    ///
    /// - Parameter scope: The documents to count, as for `documentTotalsByYear`.
    /// - Returns: A `[decadeStart: totalDocuments]` dictionary.
    public func documentTotalsByDecade(scope: CorpusAnalyticsScope = .everything) async throws -> [Int: Int] {
        let byYear = try await documentTotalsByYear(scope: scope)
        var totals: [Int: Int] = [:]
        for (year, count) in byYear {
            let decade = (year / 10) * 10
            totals[decade, default: 0] += count
        }
        return totals
    }

    /// The first year and the last of the documents that `scope` counts: the years its chart opens on (the owner's answer
    /// 1028). *Berlin airlift*'s run from 1946 to 1988, and over 1861–1992 its bars stood in the last third of the chart.
    ///
    /// They're the years of what the chart looks in, and not of what a term matches, so that terms compared share them and a
    /// year without the term is still on the axis. **A preface or a list of sources doesn't stretch them**
    /// (``IndexedDocumentDate/isEditorsFrontMatter``): it's dated the year the volume's editors wrote it, 1971 for 1946,
    /// volume I, whose documents are of 1945 and 1946. A scope of nothing else goes by those pages.
    ///
    /// - Parameters:
    ///   - scope: What the chart counts.
    ///   - bounds: The years a chart can show. A document outside them is on no chart, and isn't read.
    /// - Returns: The years, or `nil` where the scope has no document in them.
    public func documentYears(scope: CorpusAnalyticsScope, within bounds: ClosedRange<Int>) async throws -> ClosedRange<Int>? {
        let firstYears = await resolvedFirstYears()
        var written: ClosedRange<Int>?, edited: ClosedRange<Int>?
        for entry in try await documents(in: scope) {
            guard let year = Self.year(ofDocumentDated: entry.dateISO, in: entry.volumeId, firstYears: firstYears),
                  bounds.contains(year) else { continue }
            if entry.isEditorsFrontMatter {
                edited = min(edited?.lowerBound ?? year, year)...max(edited?.upperBound ?? year, year)
            } else {
                written = min(written?.lowerBound ?? year, year)...max(written?.upperBound ?? year, year)
            }
        }
        return written ?? edited
    }

    /// The months and the days that some indexed document is dated in: where a line by month or by day stands at zero
    /// when none of those documents matches, and breaks when there are none (``ChartLine``).
    ///
    /// The population is the two charts' own, documents with a stored day; a page with no date is in neither. By year and
    /// by decade the totals say the same (``documentTotalsByYear(scope:)``).
    public struct DatedPeriods: Equatable, Sendable {
        /// The months, as numbers (``PeriodNumber/month(of:)``), in order.
        public let months: [Int]
        /// The days, as numbers (``PeriodNumber/day(of:)``), in order.
        public let days: [Int]

        /// Creates the periods, or none.
        public init(months: [Int] = [], days: [Int] = []) {
            self.months = months
            self.days = days
        }
    }

    /// The months and the days the indexed documents are dated in (``DatedPeriods``), whatever a query matches.
    ///
    /// - Parameter scope: The documents whose days are read, as only they can match.
    /// - Returns: The periods, empty when the index is.
    public func datedPeriods(scope: CorpusAnalyticsScope = .everything) async throws -> DatedPeriods {
        let cacheKey = scopedCacheKey(term: "", scope: scope)
        if let cached = datedPeriodsCache[cacheKey] { return cached }
        // Each stored day once before it is read: 321,749 documents have 41,055 of them.
        let stored = Set(try await documents(in: scope).compactMap(\.dateISO))
        let days = Set(stored.compactMap { PeriodNumber.day(of: $0) })
        let periods = DatedPeriods(months: Set(stored.compactMap { PeriodNumber.month(of: $0) }).sorted(), days: days.sorted())
        insertIntoCache(&datedPeriodsCache, key: cacheKey, value: periods)
        return periods
    }

    // MARK: - Cache Helpers

    private func insertIntoCache<V>(_ cache: inout [String: V], key: String, value: V) {
        if cache.count >= cacheLimit {
            cache.removeValue(forKey: cache.keys.first ?? "")
        }
        cache[key] = value
    }

    // MARK: - Occurrences (R-2 PR-D)

    /// Whether `term` can be counted by occurrence, resolved through SQLite's own tokenizer.
    ///
    /// Cheap: a parse plus one tokenizer probe, no index scan.
    public func occurrenceAvailability(for term: String) async -> OccurrenceAvailability {
        var resolved: [String: String?] = [:]
        // `classify` is synchronous, so the stem is pre-resolved for the one word it can ask about.
        let parsed = FTS5InlineQueryParser.parseDetailed(term)
        for operand in parsed.operands where operand.kind == .word {
            resolved[operand.text] = try? await fts5Store.indexStem(of: operand.text)
        }
        return OccurrenceAvailability.classify(term: term) { resolved[$0] ?? nil }
    }

    /// Total occurrences of `term`'s stem per year, over the same document population as
    /// ``termFrequencyByYear(term:scope:)``.
    ///
    /// ## The population trap this is written around
    /// The document numerator dates a matched document by `date_iso`'s first four characters and, for
    /// an undated one, by its volume's first year (`year(ofDocumentDated:in:firstYears:)`). If this method bucketed
    /// with a SQL `GROUP BY` on `date_iso`, every undated document's occurrences would silently vanish
    /// while its *document* stayed in the other series — producing an "occurrences per document fell"
    /// trend out of nothing, and the exact mirror image of the bug CA-4's review fixed on the
    /// normalisation denominator. So the bucketing happens **here, in Swift, against the same rule**.
    ///
    /// ## Why it does not join in SQL
    /// `FTS5Store.termOccurrencesByDocument(stem:)` returns rowids, and this resolves them against a
    /// cached rowid → key map. Joining in SQL costs 40–90× more on the real index: one page fault per
    /// matched document, on a table whose rows average 5.7 KB. Measured — `state` is 0.233 s this way
    /// and 12.91 s joined.
    ///
    /// - Parameters:
    ///   - term: the analytics term. Must be occurrence-countable; see ``occurrenceAvailability(for:)``.
    ///   - scope: The documents to count, the same for this as for the document numerator.
    /// - Returns: one entry per year with occurrences, ascending. Empty when the term is not
    ///   occurrence-countable or the index has never seen its stem — callers must distinguish those
    ///   two with `occurrenceAvailability(for:)` rather than reading emptiness as zero.
    public func termOccurrencesByYear(term: String, scope: CorpusAnalyticsScope = .everything) async throws -> [YearFrequency] {
        // DERIVED from the per-(year, volume) series rather than counted separately (#1305). The
        // chart's bar heights come from the segments and its footnote total from this series; two
        // accumulators could disagree, and one cannot.
        let segments = try await termOccurrencesByYearAndVolume(term: term, scope: scope)
        var byYear: [Int: Int] = [:]
        for segment in segments { byYear[segment.year, default: 0] += segment.count }
        return byYear.map { YearFrequency(year: $0.key, count: $0.value) }
            .sorted { $0.year < $1.year }
    }

    /// Total occurrences of `term`'s stem per (year, volume) — the occurrence twin of
    /// ``termFrequencyByYearAndVolume(term:scope:)``, and the source of the By-Year and
    /// By-Decade bar SEGMENTS when the Measure picker is on Occurrences (#1305).
    ///
    /// ## Why this exists
    /// The segments were always document counts. Under Occurrences the chart therefore drew
    /// document counts beneath an axis titled *Occurrences*, with an occurrence fit line over them,
    /// an occurrence total beneath, and an occurrence CSV beside — and VoiceOver announced each
    /// segment as "N occurrences". Every surface followed the Measure picker except the bars.
    ///
    /// ## The population, which is the part that was wrong twice
    /// Occurrences are counted **only in the documents the query matches**, which is what the help
    /// row has always claimed ("in those same documents"). Counting every document holding the stem
    /// ignored the query's own exclusions: `cold -war` counted every occurrence of *cold* in the
    /// war documents it had just excluded. The scoped cache key carries the FULL TERM for the same
    /// reason — keyed by stem alone, `cold -war` and `cold` shared an entry and returned each
    /// other's numbers.
    ///
    /// The year rule is the document numerator's, one function: `date_iso`'s first four characters,
    /// or the volume's first year for an undated document. Bucketing in SQL instead would silently
    /// drop every undated document's occurrences while its *document* stayed in the other series.
    public func termOccurrencesByYearAndVolume(term: String, scope: CorpusAnalyticsScope = .everything) async throws
        -> [YearVolumeFrequency] {
        guard let stem = await occurrenceAvailability(for: term).stem else { return [] }
        // A cache of the occurrence series' own, so no documents query can be keyed into it (#1913).
        let cacheKey = scopedCacheKey(term: term, scope: scope)
        if let cached = yearVolumeOccurrenceCache[cacheKey] { return cached }

        let perDocument = try await fts5Store.termOccurrencesByDocument(stem: stem)
        guard !perDocument.isEmpty else { return [] }

        // The matched population — the same keys the document series counts, so an exclusion,
        // a volume scope or any other narrowing applies to both.
        guard let (matchedKeys, dates) = try await matchedDocsAndDates(term: term, scope: scope)
        else { return [] }
        let matched = Set(matchedKeys.map { "\($0.volumeId)/\($0.documentId)" })

        let keysByRowid = try await resolvedRowidKeys()
        let firstYears = await resolvedFirstYears()
        var counts: [String: Int] = [:]
        for entry in perDocument {
            guard let key = keysByRowid[entry.documentRowid] else { continue }
            let compositeKey = "\(key.volumeId)/\(key.documentId)"
            guard matched.contains(compositeKey),
                  let y = Self.year(ofDocumentDated: dates[compositeKey], in: key.volumeId, firstYears: firstYears)
            else { continue }
            counts["\(y)\u{1}\(key.volumeId)", default: 0] += entry.occurrences
        }

        let result: [YearVolumeFrequency] = counts.compactMap { pair, count in
            let parts = pair.split(separator: "\u{1}", maxSplits: 1)
            guard parts.count == 2, let y = Int(parts[0]) else { return nil }
            return YearVolumeFrequency(year: y, volumeId: String(parts[1]), count: count)
        }
        .sorted { $0.year != $1.year ? $0.year < $1.year : $0.volumeId < $1.volumeId }

        insertIntoCache(&yearVolumeOccurrenceCache, key: cacheKey, value: result)
        return result
    }

    /// Cached `rowid → (volumeId, documentId)` map for the whole index.
    ///
    /// One sequential pass served by a covering index — 0.114 s for 316,839 rows. Cleared by
    /// ``invalidateCache()`` with the rest.
    private func resolvedRowidKeys() async throws -> [Int64: (volumeId: String, documentId: String)] {
        if let cached = rowidKeyCache { return cached }
        var map: [Int64: (volumeId: String, documentId: String)] = [:]
        for row in try await pipeline.allDocumentRowidKeys() {
            map[row.rowid] = (volumeId: row.volumeId, documentId: row.documentId)
        }
        rowidKeyCache = map
        return map
    }

    // MARK: - Volume ID Parsing

    /// The first year in a volume's id, for a volume the host's catalogue doesn't name: `1969` for `frus1969-76v01`, and
    /// `nil` for an id that doesn't begin with "frus" and four digits. It isn't always the first year the volume covers,
    /// which the catalogue gives (``firstYears(of:)``).
    public nonisolated static func startYear(fromVolumeId volumeId: String) -> Int? {
        guard volumeId.hasPrefix("frus") else { return nil }
        let afterFrus = volumeId.dropFirst(4)
        let digits = afterFrus.prefix(while: { $0.isNumber })
        guard digits.count == 4, let year = Int(digits) else { return nil }
        return year
    }

    /// Extracts the subseries string from a FRUS volume ID, using the **leading-year** algorithm —
    /// the single source of truth the Corpus Browser groups on (#208).
    ///
    /// This matches `ManifestGeneratorCore.VolumeIDParser.subseries`, whose output is baked into
    /// `manifest.json`'s `subseries` field. It takes the 4-digit year (plus an optional `-YY`/`-YYYY`
    /// range) immediately after `"frus"` and ignores everything after it — volume markers, part
    /// numbers, and conference/area/supplement tokens. So `frus1945Berlinv01` → `"1945"` (not
    /// `"1945Berlin"`), `frus1863p2` → `"1863"`, `frus1969-76ve01` → `"1969-76"`. It is the
    /// manifest-free fallback; consumers that have a `ManifestStore` prefer its precomputed
    /// `VolumeManifestEntry.subseries` field, which this exactly mirrors.
    ///
    /// The previous trailing-`v\d+`-strip algorithm diverged from the browser for ~158 of the 553
    /// bundled volumes: it returned `nil` for any id without a `vNN` marker (all pre-1918 annuals,
    /// Vietnam extras, conference-only ids) and kept the area token for the rest.
    ///
    /// Returns `nil` only when the id does not begin with `"frus"` followed by a 4-digit year.
    public nonisolated static func subseries(fromVolumeId volumeId: String) -> String? {
        guard volumeId.hasPrefix("frus") else { return nil }
        let afterFrus = volumeId.dropFirst(4)
        guard let range = afterFrus.range(of: #"^\d{4}(-\d{2,4})?"#, options: .regularExpression) else {
            return nil
        }
        return String(afterFrus[range])
    }
}
