// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SourceProvenanceIndex

/// The bundled `source-provenance-index.json` aggregate (Series Analytics SA-3a),
/// mirroring the artifact the `SourceProvenanceIndexGenerator` writes.
///
/// The generator parses every volume's per-document source notes (each TEI
/// `type="source"` element) with the shared `SourceNoteParser` grammar, maps each
/// parse to a stable provenance category, and aggregates the counts by coverage
/// decade (that of the middle year each volume covers, by TEIHeaderKit's `VolumeYears`,
/// the rule this app reads too). Zero-count categories are *omitted*
/// from a decade's `counts` for size, so a missing key reads as `0`.
///
/// This is a pure `Codable`/`Sendable` value with no SwiftUI dependency; the view
/// derives its chart-ready `SourceProvenanceData` from it.
///
/// Version history:
///   1.0 — Analytics SA-3b: initial implementation
///   2.0 — Session 2026-08-08 (#267): mirrors artifact schema 2's `byVolume`
///   2.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public, with
///          `init(contentsOf:)`, which decodes the aggregate at a URL as `SourceProvenanceStore`
///          decodes the copy bundled with the app, for a host that keeps it elsewhere
public struct SourceProvenanceIndex: Codable, Sendable {
    /// The artifact schema version (`2` since #267; `1` files still decode).
    public let schemaVersion: Int
    /// The generation date (`yyyy-MM-dd`), for provenance display.
    public let generated: String
    /// Total parsed document source notes across every covered volume.
    public let totalSourceNotes: Int
    /// How many volumes contributed source notes.
    public let volumesCovered: Int
    /// The ordered raw category keys the generator emits (the
    /// `SourceProvenanceCategory` raw values, in artifact order).
    public let categories: [String]
    /// Per-decade aggregates, ascending by decade.
    public let byDecade: [DecadeProvenance]
    /// Per-volume aggregates, ascending by volume id (schema 2, #267). **Optional on purpose:**
    /// a schema-1 artifact still decodes, and the dashboard withholds its scope control rather
    /// than scoping against data it does not have — which is the Session-3 decision, preserved as
    /// the fallback rather than replaced by an approximation.
    public let byVolume: [VolumeProvenance]?

    /// Memberwise initializer with `byVolume` defaulted, so a schema-1 fixture stays a one-line
    /// construction. Written out rather than synthesized because the synthesized one would make
    /// the new field required at every existing call site.
    public init(schemaVersion: Int, generated: String, totalSourceNotes: Int, volumesCovered: Int,
         categories: [String], byDecade: [DecadeProvenance],
         byVolume: [VolumeProvenance]? = nil) {
        self.schemaVersion = schemaVersion
        self.generated = generated
        self.totalSourceNotes = totalSourceNotes
        self.volumesCovered = volumesCovered
        self.categories = categories
        self.byDecade = byDecade
        self.byVolume = byVolume
    }
}

// MARK: - VolumeProvenance

/// One volume's provenance aggregate (schema 2, #267).
///
/// Every volume belongs to exactly one coverage decade, so a decade bucket is the sum of its
/// volumes — which means any subset of volumes rolls up to an *exact* decade table rather than an
/// approximated one. That is the whole reason this exists.
///
/// Version history:
///   1.0 — Session 2026-08-08 (#267)
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
public struct VolumeProvenance: Codable, Sendable {
    /// The manifest volume id.
    public let volumeId: String
    /// The volume's coverage decade.
    public let decade: Int
    /// Total source notes parsed in this volume.
    public let totalNotes: Int
    /// Category-raw-key → note count. Zero-count categories are omitted.
    public let counts: [String: Int]

    /// The note count for a category, treating an omitted key as `0`.
    public func count(for category: SourceProvenanceCategory) -> Int {
        counts[category.rawValue] ?? 0
    }
}

// MARK: - DecadeProvenance

/// One coverage decade's provenance aggregate.
///
/// `counts` is keyed by the raw category string; a category absent from the map
/// contributed `0` notes in this decade (the generator omits zero counts for
/// size). Read counts through `count(for:)` so the omission stays invisible.
///
/// Version history:
///   1.0 — Analytics SA-3b: initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
public struct DecadeProvenance: Codable, Sendable {
    /// The coverage decade (e.g. `1940` for the 1940s).
    public let decade: Int
    /// Total source notes attributed to this decade (sum of all category counts,
    /// including categories omitted from `counts`).
    public let totalNotes: Int
    /// How many volumes contributed to this decade.
    public let volumeCount: Int
    /// Category-raw-key → note count. Zero-count categories are omitted.
    public let counts: [String: Int]

    /// The note count for a category, treating an omitted key as `0`.
    ///
    /// - Parameter category: The provenance category to look up.
    /// - Returns: The number of notes in this decade for that category (`0` if
    ///   the key is absent).
    public func count(for category: SourceProvenanceCategory) -> Int {
        counts[category.rawValue] ?? 0
    }
}

// MARK: - SourceProvenanceCategory

/// A stable classification of where a FRUS document's archival original was found,
/// derived from parsing its source note.
///
/// The raw values are the exact category strings the generator writes, in the
/// artifact's order (`ordered` preserves that order). An unknown future raw string
/// is ignored gracefully by `init?(rawValue:)` — decoders that iterate the index's
/// `categories` array skip unrecognised keys rather than trapping.
///
/// Three of the cases are the State Department's central filing systems, in the order they
/// replaced one another, and a central-files citation is placed among them by what it gives
/// (#1543). The declaration order is the display order, and the semantic map's provenance lens
/// colours by position in `allCases`, so a case is added in place and the lens's palette with it.
///
/// Version history:
///   1.0 — Analytics SA-3b: initial implementation
///   1.1 — 2026-10-02 (#1543): `subjectNumericFile`, the eleventh category and the stored form
///          `subject_numeric`
///   1.2 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
///   1.3 — 2026-12-31 (row L217): ``nameInSentence``, for a map's figure that shows one category alone
public enum SourceProvenanceCategory: String, CaseIterable, Sendable, Hashable {
    /// State Department central filing through January 1963: the decimal file from 1910 and,
    /// before it, the Numerical File of 1906–1910. Cited by a decimal file number.
    case centralDecimalFile
    /// The Subject-Numeric File, February 1963–1973. Cited by a file designation
    /// (`POL 27 VIET S`) or its block of years, through the Department or the National Archives.
    case subjectNumericFile
    /// The Central Foreign Policy File, from July 1973. Cited by name or by a film number.
    case centralForeignPolicyFile
    /// Bureau/office "lot" files.
    case lotFile
    /// Presidential library holdings.
    case presidentialLibrary
    /// Other NARA record-group collections.
    case naraCollection
    /// Intelligence-community records.
    case intelligence
    /// Named State Department file series (e.g. conference or country files).
    case namedFileSeries
    /// Records held in a foreign archive.
    case foreignArchive
    /// Documents drawn from a previously published source.
    case previouslyPublished
    /// A citation form the parser could not classify — *not* the absence of a
    /// source note.
    case unrecognized

    /// The categories in stable display order (matches the artifact's
    /// `categories` array order).
    public static var ordered: [SourceProvenanceCategory] {
        [
            .centralDecimalFile, .subjectNumericFile, .centralForeignPolicyFile,
            .lotFile, .presidentialLibrary, .naraCollection, .intelligence,
            .namedFileSeries, .foreignArchive, .previouslyPublished,
            .unrecognized,
        ]
    }

    /// Localised label for charts, legends, and the caveat glossary.
    public var displayName: String {
        switch self {
        case .centralDecimalFile:
            return String(localized: "series.provenance.cat.centralDecimalFile",
                          defaultValue: "Central Decimal File")
        case .subjectNumericFile:
            return String(localized: "series.provenance.cat.subjectNumericFile",
                          defaultValue: "Subject-Numeric File")
        case .centralForeignPolicyFile:
            return String(localized: "series.provenance.cat.centralForeignPolicyFile",
                          defaultValue: "Central Foreign Policy File")
        case .lotFile:
            return String(localized: "series.provenance.cat.lotFile",
                          defaultValue: "Lot Files")
        case .presidentialLibrary:
            return String(localized: "series.provenance.cat.presidentialLibrary",
                          defaultValue: "Presidential and Other Libraries")
        case .naraCollection:
            return String(localized: "series.provenance.cat.naraCollection",
                          defaultValue: "Other NARA Collections")
        case .intelligence:
            return String(localized: "series.provenance.cat.intelligence",
                          defaultValue: "Intelligence Records")
        case .namedFileSeries:
            return String(localized: "series.provenance.cat.namedFileSeries",
                          defaultValue: "Named File Series")
        case .foreignArchive:
            return String(localized: "series.provenance.cat.foreignArchive",
                          defaultValue: "Foreign Archives")
        case .previouslyPublished:
            return String(localized: "series.provenance.cat.previouslyPublished",
                          defaultValue: "Previously Published")
        case .unrecognized:
            return String(localized: "series.provenance.cat.unrecognized",
                          defaultValue: "Other Sources")
        }
    }

    /// The name as a sentence has it, after "source notes name": "presidential and other libraries" (row L217).
    var nameInSentence: String {
        switch self {
        case .centralDecimalFile:
            return String(localized: "series.provenance.sentence.centralDecimalFile", defaultValue: "the Central Decimal File")
        case .subjectNumericFile:
            return String(localized: "series.provenance.sentence.subjectNumericFile", defaultValue: "the Subject-Numeric File")
        case .centralForeignPolicyFile:
            return String(localized: "series.provenance.sentence.centralForeignPolicyFile", defaultValue: "the Central Foreign Policy File")
        case .lotFile:
            return String(localized: "series.provenance.sentence.lotFile", defaultValue: "lot files")
        case .presidentialLibrary:
            return String(localized: "series.provenance.sentence.presidentialLibrary", defaultValue: "presidential and other libraries")
        case .naraCollection:
            return String(localized: "series.provenance.sentence.naraCollection", defaultValue: "other NARA collections")
        case .intelligence:
            return String(localized: "series.provenance.sentence.intelligence", defaultValue: "intelligence records")
        case .namedFileSeries:
            return String(localized: "series.provenance.sentence.namedFileSeries", defaultValue: "named file series")
        case .foreignArchive:
            return String(localized: "series.provenance.sentence.foreignArchive", defaultValue: "foreign archives")
        case .previouslyPublished:
            return String(localized: "series.provenance.sentence.previouslyPublished", defaultValue: "earlier publications")
        case .unrecognized:
            return String(localized: "series.provenance.sentence.unrecognized", defaultValue: "other sources")
        }
    }

    /// The category a stored `document_sources` row belongs to (#765 rider E).
    ///
    /// The bundled aggregate arrives pre-categorised; the user's own index does not. Its
    /// `citation_era` column is the citation **form**, and three of these categories share
    /// the single form `structured` — a NARA record-group citation, a presidential-library
    /// citation, and a CIA job citation are all written that way. The repository keyword is what
    /// separates them, and it is written in the same statement, so the pair is a faithful
    /// inverse of the writer rather than a guess. See `IndexingPipeline.baseDocumentSourceRow`.
    ///
    /// The three central-file forms need no repository (#1543): `decimal`, `subject_numeric` and
    /// `cfpf` each name their category whoever holds the record, so a Subject-Numeric citation
    /// worded through the National Archives, and a decimal number worded that way, land with the
    /// same citations worded through the Department.
    ///
    /// An unknown form yields ``unrecognized`` — never `nil`. Every row in the table is a real
    /// source note the user's index holds, so dropping one would understate a total the Your
    /// Library card presents as complete.
    public static func from(citationEra: String, repository: String?) -> SourceProvenanceCategory {
        switch citationEra {
        case "decimal": return .centralDecimalFile
        case "subject_numeric": return .subjectNumericFile
        case "cfpf": return .centralForeignPolicyFile
        case "lot_file": return .lotFile
        case "foreign": return .foreignArchive
        case "published": return .previouslyPublished
        case "named_series": return .namedFileSeries
        case "structured":
            switch repository {
            case "National Archives": return .naraCollection
            case "Central Intelligence Agency": return .intelligence
            default: return .presidentialLibrary
            }
        default: return .unrecognized
        }
    }

    /// The name where there is little room for the whole one: the semantic map's color key, a row of Search's facet at the largest
    /// text sizes, and under a bar on About the Series (row L175, the owner's answer 820). One category has a short name, since
    /// one doesn't fit there. VoiceOver says ``displayName`` everywhere.
    public var shortName: String {
        self == .presidentialLibrary
            ? String(localized: "series.provenance.short.presidentialLibrary", defaultValue: "Libraries")
            : displayName
    }
}

// MARK: - SourceProvenanceData

/// Pure, deterministic derivation of the FRUS series' archival-sourcing evolution
/// from the bundled `SourceProvenanceIndex`.
///
/// This carries no SwiftUI and depends only on the decoded aggregate, so it is
/// fully unit-testable. Everything it derives concerns *where FRUS editors drew
/// documents from* — an editorial/archival signal parsed out of document source
/// notes, not a census of the archives.
///
/// ## The pre-1900 floor
///
/// The volumes for 1906 and earlier print no source notes. Until index version 81 the artifact counted the marks they
/// print in their place ("[Translation.]", "No. 23.") as notes it could not classify, in seven tiny decades before 1900,
/// which would have been misleading noise in a trend. So every derived collection here is floored to decades `>= 1900`.
/// The artifact has no such decade since then (the owner's answer 795), and `prewarExcludedNoteCount` is 0 over it; the
/// floor stays for a host with an older one.
///
/// Version history:
///   1.0 — Analytics SA-3b: initial implementation
///   1.1 — Analytics SA (x-axis bounds): `shareByDecade(in:)` / `notesByDecade(in:)`
///          year-range filters for the editable dashboard year range
///   1.2 — Session 3 / #236: retains raw per-decade counts and adds
///          `shareByDecade(in:excluding:)` / `overallComposition(excluding:)` — the
///          category include/exclude filter, renormalizing shares exactly over the
///          shown categories
///   1.3 — Session 3 review: a filtered decade whose shown categories sum to zero
///          emits explicit zero-share rows instead of being dropped (an interior
///          x-gap made the stacked `AreaMark` interpolate fabricated shares)
///   1.4 — 2026-10-02 (#1543, landing round 3): the share rows are dense — a row for every
///          shown category in every decade, zero where the category has no notes — so a band
///          of the stacked area starts and ends at zero instead of leaving a hole;
///          `listed(_:)` gives the rows a table and an export list, which are the rows as
///          they were
///   1.5 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
///   1.6 — 2026-12-06 (row L118, the owner's answer 261): ``seriesCount``, the artifact's own count and day, unscoped,
///          which an export's corpus line names
///   1.7 — 2026-12-23 (row L176, the owner's answers 865 and 866): ``lastDecade(in:)``, and every decade that the years
///         chosen touch, where one was left out unless its first year was among them
public struct SourceProvenanceData: Sendable {

    /// The decade at which the over-time trend begins; earlier decades are the
    /// retrospective-compilation floor and are excluded from every derivation.
    public static let trendStartDecade = 1900

    // MARK: Point types

    /// One category's fractional share within one shown decade — a stacked-area
    /// datum. Shares within a decade sum to `1.0` across the categories. A category with no
    /// notes in the decade has a row too, with a share of `0` (see ``shareByDecade``).
    public struct CategoryDecadeShare: Identifiable, Sendable, Hashable {
        /// The coverage decade (e.g. `1940` for the 1940s).
        public let decade: Int
        /// The provenance category this share is for.
        public let category: SourceProvenanceCategory
        /// The category's fractional share of the decade's notes, in `0.0...1.0`.
        public let share: Double

        public var id: String { "\(decade)-\(category.rawValue)" }
    }

    /// One category's overall composition across all shown decades — a bar datum.
    public struct CategoryComposition: Identifiable, Sendable, Hashable {
        /// The provenance category.
        public let category: SourceProvenanceCategory
        /// Total notes in this category across all shown decades.
        public let noteCount: Int
        /// The category's share of all shown notes, in `0.0...1.0`.
        public let share: Double

        public var id: Int { SourceProvenanceCategory.ordered.firstIndex(of: category) ?? -1 }
    }

    /// One decade's documentary density — a bar datum for the base-by-decade
    /// context chart.
    public struct DecadeDensity: Identifiable, Sendable, Hashable {
        /// The coverage decade (e.g. `1940`).
        public let decade: Int
        /// Total source notes attributed to the decade.
        public let totalNotes: Int
        /// How many volumes contributed to the decade.
        public let volumeCount: Int

        public var id: Int { decade }
    }

    // MARK: Derived collections

    /// Per-decade, per-category fractional shares for the stacked-area trend.
    /// Sorted ascending by decade, then by category display order. Within each
    /// decade the shares sum to `1.0` (subject to floating-point rounding). Only decades
    /// `>= trendStartDecade` that have notes appear.
    ///
    /// **Every category has a row in every such decade**, with a share of `0` where it has no
    /// notes (#1543, landing round 3). The bundled counts omit zeros, and until then so did
    /// these rows: a category had no point in the decade before its first notes or after its
    /// last. A stacked `AreaMark` draws each band only between its own points, while the
    /// bands above it are stacked on what is present at each decade, so a band that began in
    /// the 1960s began there as a vertical edge and the stack was left open, as a white wedge,
    /// back to the 1950s. The Subject-Numeric File's wedge was 27% of the plot's height just
    /// before 1960, and the Central Foreign Policy File's had been there since the chart
    /// shipped. With a zero row the band's edge runs from zero and the stack is closed.
    ///
    /// A table lists ``listed(_:)`` of these rows, not the rows themselves.
    public let shareByDecade: [CategoryDecadeShare]

    /// Overall composition — total notes and share per category across all shown
    /// decades — in stable category display order (categories with zero notes are
    /// included so the legend stays stable).
    public let overallComposition: [CategoryComposition]

    /// Per-decade documentary density (total notes + volume count) for shown
    /// decades, ascending by decade.
    public let notesByDecade: [DecadeDensity]

    // MARK: Stats

    /// The artifact's headline total (all decades, including the pre-1900 floor).
    public let totalSourceNotes: Int
    /// The artifact's covered-volume count, or the scope's: the volumes in it whose documents carry source notes.
    public let volumesCovered: Int
    /// The artifact's own count and day, which an export's corpus line names (row L118, the owner's answer 261): the
    /// volumes it found source notes in, of the series as published when it was counted, and its `generated` day.
    ///
    /// Unscoped, unlike ``volumesCovered``: the export called a scope's volumes with source notes "all 27 cataloged
    /// volumes of the series", and the artifact's own 523 "all 523" (Copy-1's finding 2). `nil` with no artifact, or
    /// with one whose stamp is not a calendar day (`AnalyticsProvenance.SeriesCount`).
    public let seriesCount: AnalyticsProvenance.SeriesCount?
    /// The bundled artifact's generation date (`yyyy-MM-dd`), empty when no artifact loaded.
    ///
    /// Carried so an exported figure can name the artifact it was drawn from. Every number on this
    /// dashboard comes from one bundled aggregate; two plates made from different generations are
    /// different figures, and without this they would carry identical captions.
    public let generated: String
    /// The earliest and latest shown decades, or `nil` when none is present.
    public let decadeRangeShown: ClosedRange<Int>?
    /// Total notes floored out below `trendStartDecade` (the pre-1900 buckets).
    public let prewarExcludedNoteCount: Int
    /// Total notes across the shown decades (the denominator for `overallComposition`).
    public let shownNoteCount: Int

    /// Retained raw per-decade, per-category note counts for the shown decades (zero
    /// counts omitted), so the category include/exclude filter can renormalize shares
    /// *exactly* from counts rather than rescaling the pre-divided shares (#236).
    public let shownDecadeCategoryCounts: [Int: [SourceProvenanceCategory: Int]]

    /// Whether the artifact carries the per-volume table a real subseries scope needs (#267).
    /// `false` for a schema-1 artifact, and the dashboard then shows no scope control at all —
    /// the Session-3 position, which was that an approximated scope is worse than none.
    public let supportsVolumeScope: Bool

    // MARK: Init

    /// Computes every derived collection and statistic from the decoded index.
    ///
    /// A `nil` index (resource missing/malformed) yields empty collections and
    /// zeroed stats — never a crash or divide-by-zero. Decades below
    /// `trendStartDecade` are floored out and their notes counted into
    /// `prewarExcludedNoteCount`.
    ///
    /// - Parameters:
    ///   - index: The decoded `source-provenance-index.json`, or `nil`.
    ///   - scopeVolumeIds: Volume ids to restrict every figure to, or `nil` for the whole series
    ///     (#267). Honoured only when the artifact carries `byVolume`; a narrowing scope against a
    ///     schema-1 artifact would have to be approximated, so it is ignored and
    ///     ``supportsVolumeScope`` reports `false` so the caller can withhold the control.
    public init(index: SourceProvenanceIndex?, scopeVolumeIds: Set<String>? = nil) {
        guard let index else {
            shareByDecade = []
            overallComposition = []
            notesByDecade = []
            totalSourceNotes = 0
            volumesCovered = 0
            seriesCount = nil
            generated = ""
            decadeRangeShown = nil
            prewarExcludedNoteCount = 0
            shownNoteCount = 0
            shownDecadeCategoryCounts = [:]
            supportsVolumeScope = false
            return
        }

        supportsVolumeScope = index.byVolume != nil

        // A narrowing scope re-derives the decade table from the volumes in it. Unscoped, the
        // artifact's own `byDecade` is used verbatim rather than re-summed from `byVolume`: the
        // two agree (an artifact test pins that), and using the stated aggregate keeps the
        // whole-series dashboard byte-identical to what shipped before this change.
        let scopedVolumes = index.byVolume.flatMap { volumes -> [VolumeProvenance]? in
            guard let scopeVolumeIds else { return nil }
            return volumes.filter { scopeVolumeIds.contains($0.volumeId) }
        }
        let decades = scopedVolumes.map(Self.rollUp) ?? index.byDecade

        totalSourceNotes = scopedVolumes.map { $0.reduce(0) { $0 + $1.totalNotes } }
            ?? index.totalSourceNotes
        volumesCovered = scopedVolumes.map { $0.count } ?? index.volumesCovered
        seriesCount = AnalyticsProvenance.SeriesCount(generated: index.generated, volumes: index.volumesCovered)
        generated = index.generated

        // Partition decades at the trend-start floor.
        let shownDecades = decades
            .filter { $0.decade >= Self.trendStartDecade }
            .sorted { $0.decade < $1.decade }
        let excludedDecades = decades
            .filter { $0.decade < Self.trendStartDecade }

        prewarExcludedNoteCount = excludedDecades.reduce(0) { $0 + $1.totalNotes }

        // ── Raw per-decade counts (retained for exact category-filter renormalization) ──
        var decadeCounts: [Int: [SourceProvenanceCategory: Int]] = [:]
        for decade in shownDecades {
            var perCategory: [SourceProvenanceCategory: Int] = [:]
            for category in SourceProvenanceCategory.ordered {
                let count = decade.count(for: category)
                if count > 0 { perCategory[category] = count }
            }
            decadeCounts[decade.decade] = perCategory
        }
        shownDecadeCategoryCounts = decadeCounts

        // ── Share by decade (stacked area) ──────────────────────────────────
        var shares: [CategoryDecadeShare] = []
        for decade in shownDecades {
            guard decade.totalNotes > 0 else { continue }
            let divisor = Double(decade.totalNotes)
            // Every category, a zero share where it has no notes: the row is what gives the
            // category's band a point in this decade (see `shareByDecade`).
            for category in SourceProvenanceCategory.ordered {
                let count = decade.count(for: category)
                shares.append(
                    CategoryDecadeShare(
                        decade: decade.decade,
                        category: category,
                        share: Double(count) / divisor
                    )
                )
            }
        }
        shareByDecade = shares

        // ── Overall composition ─────────────────────────────────────────────
        var totalByCategory: [SourceProvenanceCategory: Int] = [:]
        for decade in shownDecades {
            for category in SourceProvenanceCategory.ordered {
                let count = decade.count(for: category)
                guard count > 0 else { continue }
                totalByCategory[category, default: 0] += count
            }
        }
        let shownTotal = totalByCategory.values.reduce(0, +)
        shownNoteCount = shownTotal
        overallComposition = SourceProvenanceCategory.ordered.map { category in
            let count = totalByCategory[category] ?? 0
            let share = shownTotal > 0 ? Double(count) / Double(shownTotal) : 0
            return CategoryComposition(category: category, noteCount: count, share: share)
        }

        // ── Notes by decade (density context) ───────────────────────────────
        notesByDecade = shownDecades.map {
            DecadeDensity(decade: $0.decade, totalNotes: $0.totalNotes, volumeCount: $0.volumeCount)
        }

        // ── Decade range ────────────────────────────────────────────────────
        if let first = shownDecades.first?.decade, let last = shownDecades.last?.decade {
            decadeRangeShown = first...last
        } else {
            decadeRangeShown = nil
        }
    }

    /// Sums a set of volumes into the decade table their counts imply.
    ///
    /// Exact, not approximate: a volume contributes to exactly one decade, so no note is split or
    /// double-counted, and `volumeCount` is the number of in-scope volumes rather than a
    /// proportion of the whole-series figure.
    ///
    /// - Parameter volumes: The in-scope volume aggregates.
    /// - Returns: Decade aggregates, ascending by decade. Empty when `volumes` is empty.
    public static func rollUp(_ volumes: [VolumeProvenance]) -> [DecadeProvenance] {
        var totals: [Int: (notes: Int, volumes: Int, counts: [String: Int])] = [:]
        for volume in volumes {
            var bucket = totals[volume.decade] ?? (0, 0, [:])
            bucket.notes += volume.totalNotes
            bucket.volumes += 1
            for (category, count) in volume.counts {
                bucket.counts[category, default: 0] += count
            }
            totals[volume.decade] = bucket
        }
        return totals
            .map { DecadeProvenance(decade: $0.key, totalNotes: $0.value.notes,
                                    volumeCount: $0.value.volumes, counts: $0.value.counts) }
            .sorted { $0.decade < $1.decade }
    }

    // MARK: Year-range filtering

    /// `shareByDecade`'s rows for every decade that the years chosen touch, each decade whole
    /// (``SeriesDecades``).
    ///
    /// - Parameter domain: The years chosen.
    /// - Returns: The decades' shares, order preserved: a row for every category in every decade.
    public func shareByDecade(in domain: ClosedRange<Int>) -> [CategoryDecadeShare] {
        let decades = WholeDecades.covering(domain)
        return shareByDecade.filter { decades.contains($0.decade) }
    }

    /// The rows a table, an export or a screen reader lists, from the rows the chart draws.
    ///
    /// The chart needs a row for every category in every decade (``shareByDecade``). A reader
    /// does not: "Subject-Numeric File, 1950s, 0.0%" says nothing the missing line did not, and
    /// the provenance table has never printed one. So a zero share is left out — unless every
    /// share of its decade is zero, which happens only under the category filter, when the
    /// shown categories have no notes there; those rows are what says the decade is empty, and
    /// the filtered table has printed them since Session 3's review.
    ///
    /// That is what `shareByDecade(in:)` and `shareByDecade(in:excluding:)` returned before the
    /// rows were dense, so the table, its CSV and the chart's VoiceOver elements are what they
    /// were. (One case differs, and no artifact has it: a decade whose notes are all in
    /// categories this build does not know had no rows unfiltered, and now has its zero rows.)
    ///
    /// - Parameter shares: Rows from `shareByDecade(in:)` or `shareByDecade(in:excluding:)`.
    /// - Returns: The rows to list, order preserved.
    public static func listed(_ shares: [CategoryDecadeShare]) -> [CategoryDecadeShare] {
        let decadesWithNotes = Set(shares.lazy.filter { $0.share > 0 }.map(\.decade))
        return shares.filter { $0.share > 0 || !decadesWithNotes.contains($0.decade) }
    }

    /// `notesByDecade`'s points for every decade that the years chosen touch, each decade whole
    /// (``SeriesDecades``).
    ///
    /// - Parameter domain: The years chosen.
    /// - Returns: The decades' counts, order preserved.
    public func notesByDecade(in domain: ClosedRange<Int>) -> [DecadeDensity] {
        let decades = WholeDecades.covering(domain)
        return notesByDecade.filter { decades.contains($0.decade) }
    }

    /// The last decade that the chart of source notes draws for `domain`, with the volumes whose notes it counts, or `nil`
    /// where it draws none (``LastDecade``). Hiding a kind of collection changes a decade's shares, and not its volumes.
    ///
    /// - Parameter domain: The years the chart draws, as ``shareByDecade(in:)`` takes them.
    public func lastDecade(in domain: ClosedRange<Int>) -> LastDecade? {
        guard let decade = shareByDecade(in: domain).last?.decade,
              let last = notesByDecade.last(where: { $0.decade == decade }) else { return nil }
        return LastDecade(decade: decade, volumes: last.volumeCount, counting: .volumesWithSourceNotes,
                          isNewest: decade == shareByDecade.last?.decade)
    }

    // MARK: Category filtering

    /// `shareByDecade(in:)` with `hidden` categories removed and each decade's shares
    /// **renormalized** over the remaining categories, so a stacked decade still sums to
    /// `1.0` and reads as "share of the shown categories" (#236). Computed exactly from
    /// the retained raw counts, not by rescaling the pre-divided shares. Identity (the
    /// plain `shareByDecade(in:)`) when `hidden` is empty.
    ///
    /// A decade whose shown categories sum to zero emits explicit **zero-share rows**
    /// (summing to 0, not 1) rather than being dropped — an interior x-gap would be
    /// linearly interpolated by the stacked `AreaMark`, fabricating shares the data
    /// does not contain.
    ///
    /// Like the unfiltered rows, these are dense: every shown category has a row in every
    /// decade, zero where it has no notes, so no band leaves a hole in the stack
    /// (``shareByDecade``). Until #1543's third landing round only the all-zero decade had its
    /// zero rows, and a category hidden or not, the Central Foreign Policy File's band began as
    /// a vertical edge.
    ///
    /// - Parameters:
    ///   - domain: The years chosen, every decade of which is kept whole.
    ///   - hidden: The categories to exclude.
    /// - Returns: The renormalized decade shares in decade then display order: a row for every
    ///   shown category in every decade.
    public func shareByDecade(
        in domain: ClosedRange<Int>,
        excluding hidden: Set<SourceProvenanceCategory>
    ) -> [CategoryDecadeShare] {
        guard !hidden.isEmpty else { return shareByDecade(in: domain) }
        var out: [CategoryDecadeShare] = []
        let decades = WholeDecades.covering(domain)
        for decade in shownDecadeCategoryCounts.keys.sorted() where decades.contains(decade) {
            let counts = shownDecadeCategoryCounts[decade] ?? [:]
            let shownTotal = counts.reduce(0) { $0 + (hidden.contains($1.key) ? 0 : $1.value) }
            for category in SourceProvenanceCategory.ordered where !hidden.contains(category) {
                let count = counts[category] ?? 0
                // Every shown category has a row, zero where it has no notes. A decade
                // whose shown categories sum to zero is all zero rows: dropping the decade
                // would leave an interior x-gap that the stacked `AreaMark` linearly
                // interpolates across, rendering a fabricated band between its neighbours
                // (e.g. presidential-library notes are zero in the 1920s–30s between
                // non-zero 1910s and 1940s). Zero rows collapse the band honestly to zero.
                let share = shownTotal > 0 ? Double(count) / Double(shownTotal) : 0
                out.append(CategoryDecadeShare(decade: decade, category: category, share: share))
            }
        }
        return out
    }

    /// `overallComposition` with `hidden` categories removed and shares renormalized over
    /// the remaining categories across all shown decades (#236). The returned rows keep
    /// the stable display order (hidden categories simply drop out, so the chart's colour
    /// domain stays consistent). Identity when `hidden` is empty.
    ///
    /// - Parameter hidden: The categories to exclude.
    /// - Returns: The renormalized composition rows for the shown categories.
    public func overallComposition(
        excluding hidden: Set<SourceProvenanceCategory>
    ) -> [CategoryComposition] {
        guard !hidden.isEmpty else { return overallComposition }
        var totalByCategory: [SourceProvenanceCategory: Int] = [:]
        for counts in shownDecadeCategoryCounts.values {
            for (category, count) in counts where !hidden.contains(category) {
                totalByCategory[category, default: 0] += count
            }
        }
        let shownTotal = totalByCategory.values.reduce(0, +)
        return SourceProvenanceCategory.ordered
            .filter { !hidden.contains($0) }
            .map { category in
                let count = totalByCategory[category] ?? 0
                let share = shownTotal > 0 ? Double(count) / Double(shownTotal) : 0
                return CategoryComposition(category: category, noteCount: count, share: share)
            }
    }
}

// MARK: - Loading

extension SourceProvenanceIndex {

    /// The aggregate in the `source-provenance-index.json` at `url`, decoded as `SourceProvenanceStore` decodes
    /// the copy bundled with the app, for a host that keeps the file elsewhere.
    ///
    /// - Parameter url: The file's location.
    /// - Throws: The read's or the decode's error; the app's store answers `nil` for either.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(SourceProvenanceIndex.self, from: Data(contentsOf: url))
    }
}
