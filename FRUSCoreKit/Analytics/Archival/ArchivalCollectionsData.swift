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
#if canImport(TEIHeaderKit)
import TEIHeaderKit
#endif

// MARK: - ArchivalVolumeCoverage

/// One volume's coverage span, as the archival-analytics joins need it: the years it covers by the one rule
/// (`VolumeYears`), and no longer its documents' first and last.
///
/// Carried as a value rather than read back off the manifest inside the derivation, so the
/// whole Collections computation is a pure function of its inputs and the tests can drive it
/// with a synthetic corpus.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
///   1.2 — 2026-12-23 (L176, the owner's answer 793): ``map(from:limitedTo:)`` reads `VolumeManifestEntry.coveredYears`
public struct ArchivalVolumeCoverage: Sendable, Equatable {
    /// Earliest coverage year.
    public let firstYear: Int
    /// Latest coverage year.
    public let lastYear: Int

    /// The year the volume counts under, as on every surface that groups volumes by years (`VolumeYears.middle`).
    public var midpointYear: Int { VolumeYears(firstYear, lastYear).middle }

    /// Creates a coverage span, ordering the endpoints.
    public init(firstYear: Int, lastYear: Int) {
        self.firstYear = min(firstYear, lastYear)
        self.lastYear = max(firstYear, lastYear)
    }
}

extension ArchivalVolumeCoverage {

    /// The coverage map both archival surfaces bucket by, built from manifest entries (#835).
    ///
    /// Shared rather than duplicated because the coverage map **is** the volume set: every scope
    /// on both surfaces is expressed by restricting it, so two builders would be two definitions
    /// of what a scope means. It is also the input the parity test needs to drive directly, which
    /// a `@MainActor` view method could not offer.
    ///
    /// A volume that gives no year, in its title, its subseries or its documents' dates, is **skipped**, not
    /// defaulted — an invented year would place it in a band on no evidence.
    ///
    /// - Parameters:
    ///   - entries: The manifest entries to read spans from.
    ///   - allowed: The scope's volume ids, or `nil` for every entry.
    /// - Returns: `volumeId -> span`, carrying only the in-scope, year-bearing volumes.
    public static func map(from entries: [VolumeManifestEntry],
                           limitedTo allowed: Set<String>? = nil) -> [String: ArchivalVolumeCoverage] {
        var result: [String: ArchivalVolumeCoverage] = [:]
        result.reserveCapacity(allowed?.count ?? entries.count)
        for entry in entries {
            if let allowed, !allowed.contains(entry.volumeId) { continue }
            guard let years = entry.coveredYears else { continue }
            result[entry.volumeId] = ArchivalVolumeCoverage(firstYear: years.first, lastYear: years.last)
        }
        return result
    }
}

// MARK: - ArchivalRankingRow

/// One bar in a Collections-mode ranking.
public struct ArchivalRankingRow: Identifiable, Sendable, Equatable {
    /// The unit's stable key — an authority collection id, or a class key, with the years of its meaning where the number had two
    /// (``CentralFileID``).
    public let id: String
    /// The label drawn on the axis. Unique within a ranking of collections; see
    /// ``ArchivalCollectionsData/disambiguate(_:)``. A central file's is its number, which two files can share (``axisValue``).
    public let label: String
    /// The row's own name before disambiguation, for detail copy and accessibility. A central file's is its number.
    public let name: String
    /// The custodian bucket the bar is coloured by.
    public let category: ArchivalRepositoryCategory
    /// Documents or volumes, per the ranking's weight.
    public let value: Int
    /// On the class lens, the files folded into this row that have a value under the weight ranked, the largest first —
    /// `POL 27 VIET S` and its siblings under `POL 27`. Empty on the collections lens. A decimal file number holds
    /// itself alone, since it is already the grain a reader writes on a pull slip.
    ///
    /// A row is a *family* when this holds anything other than the row's own key: the leaf is
    /// what NARA is asked for, so folding it out of sight without a way back would trade a
    /// rankable chart for an unusable one.
    public var leaves: [ArchivalClassLeaf] = []
    /// The OTHER places this row's country code also names, or empty (#1257).
    ///
    /// Carried beside the gloss and computed at the same call, because they answer one question:
    /// the gloss says what the code is called and this says that the name stands for several
    /// places. Measured, a quarter of the documents a schedule can gloss sit on such a code, so a
    /// surface showing the name alone asserts more than the table knows.
    public var glossAlternates: [String] = []
    /// The country's number that ``glossAlternates`` are filed under, as the file's prints it (`61`, `11F`), or `nil` where there are
    /// none (row L214, the owner's answer 1102).
    public var countryNumber: String? = nil
    /// The years a central file's number had this meaning, where it had another too, or `nil` (row L215, the owner's answer 1122):
    /// `868.00` is Greece's until 1949, and Yugoslavia's from 1950. ``gloss`` says them where the ranking has both.
    public var years: ClosedRange<Int>? = nil

    /// Whether this row folds names a reader would need to see to act on it.
    public var isFamily: Bool {
        leaves.count > 1 || (leaves.count == 1 && leaves[0].key != name)
    }
    /// What a chart keys the row's bar by, since Swift Charts draws two bars of one value as one: its label, and the years after a number
    /// that two files share.
    public var axisValue: String { years.map { DecimalClassLabelTable.dated(label, $0) } ?? label }
    /// The class key's reading in plain words, or `nil` (#828).
    ///
    /// Declared LAST so the memberwise initialiser takes it last and no existing call site has to
    /// move. Only the class lens carries one, and only where the bundled schedule covers the era
    /// and knows the country. Kept BESIDE the key rather than replacing it: the key is what a pull
    /// slip needs, so every surface shows both.
    public var gloss: String?

}

// MARK: - ArchivalClassLeaf

/// One file inside a group the class lens ranks as one bar (`POL 27 VIET S` under `POL 27`).
///
/// Version history:
///   1.0 — #826: documents and volumes
///   1.1 — 2026-12-23 (row L176, the owner's answer 834): ``pointers``. Under a bar of 1,548 citations the lines still
///          counted volumes, so `POL 27 VIET S`, which footnotes cite 481 times, read 17
public struct ArchivalClassLeaf: Identifiable, Sendable, Equatable {
    /// The full class key, as a source note wrote it and as a pull slip needs it.
    public let key: String
    /// The leaf's reading in words, composed in NARA's filing order — country then subject —
    /// or `nil` when no table can say (#1254).
    ///
    /// Carried at the LEAF and not at the row above it because the country element belongs to the
    /// leaf: a row is `POL 27` and its leaves are `POL 27 VIET S`, `POL 27 CYP` and the rest, which
    /// are different countries' files under one subject. This is also the grain a researcher writes
    /// on a pull slip.
    public let gloss: String?
    /// Documents this leaf supplies in the band.
    public let documents: Int
    /// Volumes citing this leaf in the band.
    ///
    /// Carried beside `documents` so an expanded family can be read in the **same unit as the
    /// bar above it**. Without it a row measured in volumes — say 36 — expands to leaves summing
    /// to several hundred, and the arithmetic a reader does in their head is wrong in a way the
    /// screen never explains.
    public let volumes: Int
    /// Citations of this file's unprinted material in the band's footnotes.
    public let pointers: Int

    public var id: String { key }

    /// This leaf's value under one weight, so the expansion always counts what its bar counts.
    public func value(weight: ArchivalWeight) -> Int {
        switch weight {
        case .documents: documents
        case .volumes: volumes
        case .unprintedPointers: pointers
        }
    }
}

// MARK: - ArchivalRanking

/// A ranked list plus everything a caller must disclose about it.
public struct ArchivalRanking: Sendable, Equatable {
    /// The bars, heaviest first.
    public let rows: [ArchivalRankingRow]
    /// The umbrella record's own value in this band, when it was hidden and had one.
    ///
    /// `nil` means nothing was hidden — either the filter is off, or the umbrella contributes
    /// nothing to this band. The two are different and the disclosure line says which: the
    /// umbrella supplies 12,067 documents to the 1948–1960 band and **none at all** before
    /// 1948, so a fixed "157 volumes hidden" sentence would be wrong in three bands of five.
    public let hiddenUmbrellaValue: Int?
    /// Units with a non-zero value in this band, before the row cap and less a withheld umbrella.
    public let unitsReached: Int
    /// Volumes whose coverage midpoint falls in this band.
    public let bandVolumeCount: Int
    /// Source notes scanned across the band's volumes — the denominator for every share below.
    /// Zero when the usage index is absent, in which case no share may be stated.
    public var bandNoteCount: Int = 0
    /// What the **drawn** rows account for, in the weight's own unit.
    public var shownValue: Int = 0
    /// How many volumes the file this ranking was read from counted, and the day it counted them, or `nil` when that
    /// file names neither (row L118, the owner's answer 260).
    ///
    /// The file follows the lens and the weight (``ArchivalCollectionsData/seriesCount(lens:weight:)``), and an
    /// export's corpus line names it (`ArchivalAnalyticsExport.corpusStatement(counted:locale:)`).
    public var seriesCount: AnalyticsProvenance.SeriesCount? = nil

    /// The drawn rows' share of the band's source notes, or `nil` when it cannot be stated.
    ///
    /// Only meaningful under the documents weight: a share needs a numerator and denominator
    /// counting the same thing, and the volumes weight counts volumes against a note total.
    /// `nil` rather than a wrong number is the whole point of the field.
    /// **Documents only, and that now excludes two weights rather than one.** The denominator is
    /// the band's source-note count, which is the population documents are drawn from; a volume
    /// count is not a share of it, and neither is a footnote-pointer count — pointers are read from
    /// editorial footnotes, not from source notes at all, so the ratio would divide two unrelated
    /// populations and print a plausible percentage. Leave this gated on `.documents`.
    public func shownShare(weight: ArchivalWeight) -> Double? {
        guard weight == .documents, bandNoteCount > 0, shownValue > 0 else { return nil }
        return Double(shownValue) / Double(bandNoteCount)
    }

    /// Whether the withheld Central Files' bar would flatten the ones drawn: whether it would be at least twice the longest
    /// (row L176, the owner's answer 834).
    ///
    /// In one era of the five it would, under Documents: 12,017 documents in the 1948–1960 volumes, against 1,640. In
    /// 1969–1976 it would be 43 against 7,398, and the screen gave the same reason. `false` where nothing is withheld or
    /// drawn.
    public var hiddenUmbrellaFlattensScale: Bool {
        guard let hiddenUmbrellaValue, let longest = rows.map(\.value).max() else { return false }
        return hiddenUmbrellaValue >= longest * 2
    }
}

// MARK: - ArchivalCollectionsData

/// The corpus-wide Collections-mode derivation: era band × archival unit, under either weight
/// and either unit lens.
///
/// ## Where the numbers come from
/// - **Documents** come from `collection-usage-index.json` (#763) — per-(unit, volume) counts
///   over document source notes.
/// - **Volumes** come from `collection-authority.json` — a volume counts when its front matter
///   *or* a document source note names the collection.
///
/// Those two populations are not the same, and the difference is the point rather than a
/// defect: 2,599 of the authority's 4,432 records are named in a volume's front matter and
/// never resolved from a document note, so they rank under Volumes and vanish under Documents.
/// The mode's footnote block says so. The class lens has no such split — a class key only ever
/// comes from a parsed document note — so both weights there are computed from the usage index.
///
/// ## Cost
/// ``make(authority:usage:coverage:external:labels:subjectNumericLabels:authorityCount:)`` walks every record's
/// volume list and every usage row once: roughly 12,000 memberships and 12,000 usage rows on the
/// shipped artifacts. It is built once per visit off the main actor and every ranking after that
/// is a dictionary read and a sort.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
///   1.1 — Session 2026-08-10: #832(c) — the lifecycle span type and its derivation removed;
///          the authority loop stays because it is the Volumes weight's only writer
///   1.2 — Session 2026-08-10: #826 — the class lens folds to one grain with its leaves kept,
///          and the per-band source-note denominator is read from the usage index at last
///   1.3 — Session 2026-08-10: #825 — `record(forId:)`, so a drawn row can find its authority
///          record without the view reaching into the derivation's tables
///   1.4 — Session 2026-08-11: #835 — `ranking(bands:…)` merges several era bands before
///         disambiguating (the merge cannot happen in a caller: 279 shipped names are
///         carried by more than one record), and `ArchivalVolumeCoverage.map(from:limitedTo:)`
///         becomes the one definition of what a scope means
///   1.5 — Session 2026-08-11: #828 — class rows carry a `gloss`, attached where the row is
///         BUILT so every surface reading a ranking gets it: chart, uncapped list, CSV, card
///   1.6 — Session 2026-08-11: #828 — a class label is decided by the coverage of the volumes
///         citing THAT KEY (`classSpans`, `gloss(forKey:bands:)`) rather than by the era band's
///         own years, which straddle the 1950 renumbering in every band after the first
///   1.7 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public; `make` takes the external-citation index and the
///          decimal-class table it defaulted to the app's stores, and the subject-numeric table it read
///          from the app's store at each reading, which a non-public form still reads there; the app's
///          `make(authority:usage:coverage:external:labels:)` passes its stores to that form
///          (`ArchivalCollectionsData+App.swift`)
///   1.8 — 2026-11-26 (L26, decision 191): the class lens's pointer weight folds a subject-numeric key to
///          its category and number, as the documents and volumes weights do
///   1.9 — 2026-12-06 (row L118, the owner's answer 260): `make` takes the authority's count and day, the usage and
///          external indexes give theirs, and a ranking carries the one its lens and weight were read from
///          (`seriesCount(lens:weight:)`)
///   2.0 — 2026-12-23 (row L176, the owner's answer 834): the files inside a group carry their citations under the
///          pointer weight, the ones only footnotes cite among them; and ``reach(band:lens:)`` leaves the Central Files
///          out of the collections
///   2.1 — 2026-12-29 (row L188, the owner's answer 970): a class whose volumes' years reach two of the Department's manuals reads
///          what the two agree on, as Flows names a file (`DecimalClassLabelTable.agreedGloss(for:coveringYears:)`), where it was a
///          bare number: 702 of the 1948–1960 era's, six of its first twelve among them
///   2.2 — 2026-12-30 (row L208, the owner's answer 1071): a repeated name gains its repository's name, and not the keyword the
///          authority is built on: "NSC Institutional Files · Nixon Library"
///   2.3 — 2026-12-31 (row L214, the owner's answers 1100 and 1102): a file that only footnotes cite is named by the years of their
///          volumes (`coverageSpan(forKey:bands:)`), and a row says which number its other places are filed under
///   2.4 — 2026-12-31 (row L215, the owner's answer 1113): each file's years keep its documents in each volume's (``FileYears``), and
///          one call names a row with what else its number is (``name(forKey:bands:)``), where three asked by the span
///   2.5 — 2026-12-31 (row L215, the owner's answer 1122): a number that the Department gave two meanings is two files, each with the
///          volumes of its own years (`make`'s `renumbered`)
public struct ArchivalCollectionsData: Sendable {

    /// The authority id of the `Central Files` umbrella — the record the design hides by
    /// default.
    ///
    /// Measured on the artifacts regenerated for index version 81: 157 citing volumes and 18,846
    /// documents, against 7,403 for the next-largest collection in the series (158 and 18,689 at
    /// version 69, and 157 and 17,613 before it, when a Department-worded citation that prints no
    /// subject number, or one the class grammar refused, had no collection). Hiding it is a scale
    /// decision, not a claim that it is uninteresting, which is why the filter is a visible chip and
    /// the hidden value is always stated.
    ///
    /// The era-specific `Central Files 1970–73` / `1967–69` / `1964–66` records are separate
    /// authority records and are **not** hidden: they are the era's real central-file bar, and
    /// suppressing them would remove the State Department from the very charts that show it
    /// losing ground to the White House.
    public static let umbrellaCollectionId = "txt:department of state|central file"

    /// Whether an authority id is one of the Central Files' records: the umbrella, cited without years, or one of a block
    /// of years, such as `Central Files 1964–66` (`txt:department of state|central files 1964-66`).
    static func isCentralFiles(_ id: String) -> Bool { id.hasPrefix(umbrellaCollectionId) }

    /// Rows shown per ranking before "Show more".
    public static let rowCap = 12

    /// Per-band document counts by authority collection id.
    private let collectionDocuments: [[String: Int]]
    /// Per-band citing-volume counts by authority collection id.
    private let collectionVolumes: [[String: Int]]
    /// Per-band document counts by **folded** class key.
    private let classDocuments: [[String: Int]]
    /// Per-band citing-volume counts by folded class key.
    private let classVolumes: [[String: Int]]
    /// Per-band leaves inside each folded class key, heaviest first.
    private let classLeaves: [[String: [ArchivalClassLeaf]]]
    /// Per-band citations of each file inside a folded class key: folded key → file → citations (row L176).
    private let classPointerLeaves: [[String: [String: Int]]]
    /// The label table class rows are read against.
    ///
    /// Injected rather than reached for, so a test can drive the derivation against a table with
    /// TWO schedules. The shipped artifact carries one, which makes the whole renumbering rule —
    /// and in particular the lower bound of a key's coverage span — unobservable through any
    /// output: with a single schedule the clamp handles every lower bound that could matter. The
    /// rule this parameter exists to test is the one the next schedule will land on.
    private let labels: DecimalClassLabelTable?
    /// The subject-numeric label table class rows and leaves are read against, asked for at each
    /// reading, as the app's lazily decoded store was read there.
    private let subjectNumericLabels: @Sendable () -> SubjectNumericLabelTable?
    /// Per-band years of the volumes citing each folded class key, with its documents in each.
    ///
    /// The evidence a class label rests on. See ``name(forKey:bands:)``: a decimal key means
    /// different things either side of the 1950 renumbering, and the years that decide which
    /// manual may speak belong to the volumes citing the key, not to the era band the chart
    /// happens to be grouping by.
    private let classYears: [[String: FileYears]]
    /// Per-band years of the volumes whose footnotes cite each folded class key, for a file that no document of the band is
    /// from (row L214).
    private let classPointerYears: [[String: FileYears]]
    /// Volumes per band.
    private let bandVolumeCounts: [Int]
    /// Source notes scanned per band — the denominator every share on this surface needs.
    ///
    /// Shipped in `collection-usage-index.json` as `volumeNoteCounts` since #763 and read by
    /// nothing until now, which is why the mode could open on a band where its twelve bars
    /// account for 9.4% of the sourced documents and say nothing about it.
    private let bandNoteCounts: [Int]
    /// Authority records by id, for labels and categories.
    private let records: [String: AuthorityCollectionRecord]

    /// Whether document weights are available at all — `false` when the usage index is missing,
    /// in which case the Documents weight must be disabled rather than shown as zeroes.
    public let supportsDocumentWeight: Bool

    /// Footnote references pointing at each collection, per band.
    ///
    /// **A different body of evidence from the two beside it**, and the reason the weight is a swap
    /// rather than a third column: `collectionDocuments` and `collectionVolumes` both count where
    /// FRUS *drew documents from*; this counts what its footnotes *pointed at* and FRUS did not
    /// print. The two are never added — that addition is the defect #783 removed.
    public let collectionPointers: [[String: Int]]

    /// Per-band references naming each central-file CLASS, by its ``CentralFileID`` — the class lens's pointer vocabulary
    /// (#834). Empty before schema 2, which is why the weight was withheld on this lens.
    public let classPointers: [[String: Int]]

    /// Whether the pointer weight can be drawn — `false` when the external-citation index is
    /// missing, in which case the weight is disabled rather than ranking an empty table.
    public let supportsPointerWeight: Bool

    /// Volumes the derivation could place in a band (i.e. whose coverage parsed).
    public let volumesPlaced: Int

    /// The usage index's count and day (`CollectionUsageIndex.seriesCount`), or `nil` when it is missing or names
    /// neither.
    private let usageCount: AnalyticsProvenance.SeriesCount?
    /// The authority's count and day, as the host read it (`CollectionAuthorityIndex.seriesCount(countedWith:)`).
    private let authorityCount: AnalyticsProvenance.SeriesCount?
    /// The external-citation index's count and day (`ExternalCitationIndex.seriesCount`).
    private let externalCount: AnalyticsProvenance.SeriesCount?

    /// How many volumes the file a ranking under `lens` and `weight` is read from counted, and the day, or `nil`
    /// (row L118, the owner's answer 260).
    ///
    /// The file follows the table ``ranking(bands:lens:weight:hidingUmbrella:limit:)`` reads: the named collections'
    /// Volumes weight counts the authority's volume lists, and the class lens's Volumes weight the usage index's
    /// notes (the type's note), so the two Volumes weights name different files. The pointer weights read the
    /// external-citation index, whose count and day are its own.
    public func seriesCount(lens: ArchivalUnitLens, weight: ArchivalWeight) -> AnalyticsProvenance.SeriesCount? {
        switch (lens, weight) {
        case (.namedCollections, .volumes): authorityCount
        case (_, .unprintedPointers): externalCount
        case (.namedCollections, .documents), (.centralFileClasses, .documents),
             (.centralFileClasses, .volumes): usageCount
        }
    }

    // MARK: - Building

    /// Builds the whole derivation in one pass over the two artifacts.
    ///
    /// - Parameters:
    ///   - authority: Every authority record.
    ///   - usage: The bundled usage index, or `nil` when it failed to load.
    ///   - coverage: Coverage spans by volume id. Volumes absent here are skipped entirely —
    ///     they cannot be attributed to a band without a coverage year.
    ///   - external: The external-citation index, the pointer weight's source, or `nil`, which
    ///     withholds that weight.
    ///   - labels: The decimal-class label table, or `nil`, which leaves decimal keys bare.
    ///   - subjectNumericLabels: The subject-numeric label table, or `nil`, which leaves those keys
    ///     bare.
    ///
    ///   - authorityCount: The authority's count and day (`CollectionAuthorityIndex.seriesCount(countedWith:)`),
    ///     which an export of the named collections' Volumes weight names; `nil` names none (row L118).
    ///   - renumbered: The central files' numbers that had two meanings, with the years of each (``ProvenanceFlowIndex/renumbered``), so that
    ///     each counts as two files (row L215). With none, a number is one file, named by most of its documents.
    ///
    /// A host passes the tables it loaded by URL. The app's `make(authority:usage:coverage:external:labels:)`
    /// passes its stores (`ArchivalCollectionsData+App.swift`), through the form below.
    public static func make(authority: [AuthorityCollectionRecord],
                            usage: CollectionUsageIndex?,
                            coverage: [String: ArchivalVolumeCoverage],
                            external: ExternalCitationIndex?,
                            labels: DecimalClassLabelTable?,
                            subjectNumericLabels: SubjectNumericLabelTable?,
                            authorityCount: AnalyticsProvenance.SeriesCount? = nil,
                            renumbered: [String: [ClosedRange<Int>]] = [:])
        -> ArchivalCollectionsData {
        make(authority: authority, usage: usage, coverage: coverage, external: external,
             labels: labels, readingSubjectNumericLabels: { subjectNumericLabels },
             authorityCount: authorityCount, renumbered: renumbered)
    }

    /// The same derivation, with the subject-numeric table asked of `subjectNumericLabels` at each
    /// class row's and leaf's reading, never here: a store that decodes on first use, as the app's
    /// does, decodes where a class ranking first asks for a reading. The app's
    /// `make(authority:usage:coverage:external:labels:)` passes its store's read.
    static func make(authority: [AuthorityCollectionRecord],
                     usage: CollectionUsageIndex?,
                     coverage: [String: ArchivalVolumeCoverage],
                     external: ExternalCitationIndex?,
                     labels: DecimalClassLabelTable?,
                     readingSubjectNumericLabels subjectNumericLabels: @escaping @Sendable ()
                         -> SubjectNumericLabelTable?,
                     authorityCount: AnalyticsProvenance.SeriesCount? = nil,
                     renumbered: [String: [ClosedRange<Int>]] = [:])
        -> ArchivalCollectionsData {
        let bandCount = ArchivalEraBand.all.count
        var bandByVolume: [String: Int] = [:]
        bandByVolume.reserveCapacity(coverage.count)
        var bandVolumeCounts = [Int](repeating: 0, count: bandCount)
        for (volumeId, span) in coverage {
            let band = ArchivalEraBand.band(forMidpointYear: span.midpointYear).index
            bandByVolume[volumeId] = band
            bandVolumeCounts[band] += 1
        }

        var records: [String: AuthorityCollectionRecord] = [:]
        records.reserveCapacity(authority.count)
        var collectionVolumes = [[String: Int]](repeating: [:], count: bandCount)
        // This loop is the ranking's only source for two things: `records`, which supplies every
        // row's label and custodian, and `collectionVolumes`, the **sole** writer of the named-
        // collection lens's Volumes weight. It is not bookkeeping for a chart — deleting it would
        // leave the ranking rendering an empty Volumes weight rather than failing.
        for record in authority {
            records[record.id] = record
            for volumeId in record.volumeIds {
                // `bandByVolume` is populated from `coverage` above, so membership here already
                // implies a coverage span; the band is all this pass needs from it.
                guard let band = bandByVolume[volumeId] else { continue }
                collectionVolumes[band][record.id, default: 0] += 1
            }
        }

        var collectionDocuments = [[String: Int]](repeating: [:], count: bandCount)
        var classDocuments = [[String: Int]](repeating: [:], count: bandCount)
        var classVolumes = [[String: Int]](repeating: [:], count: bandCount)
        var classLeaves = [[String: [ArchivalClassLeaf]]](repeating: [:], count: bandCount)
        var classYears = [[String: FileYears]](repeating: [:], count: bandCount)
        var bandNoteCounts = [Int](repeating: 0, count: bandCount)
        // A number that the Department gave two meanings is two files, whatever the ranking counts.
        let periods = Self.periods(renumbered, usage: usage, coverage: coverage)
        if let usage {
            // The collection lens takes its volume weight from the authority instead (see the
            // type's note), so the counts this pass produces for it are deliberately dropped.
            _ = tally(usage.collections, keys: usage.collectionIds, volumes: usage.volumes,
                      bandByVolume: bandByVolume, into: &collectionDocuments)
            (classVolumes, classLeaves) = tallyClasses(
                usage.classes, keys: usage.classKeys, volumes: usage.volumes,
                bandByVolume: bandByVolume, coverage: coverage, periods: periods,
                into: &classDocuments, years: &classYears)
            for (index, volumeId) in usage.volumes.enumerated() {
                guard let band = bandByVolume[volumeId],
                      usage.volumeNoteCounts.indices.contains(index) else { continue }
                bandNoteCounts[band] += usage.volumeNoteCounts[index]
            }
        }

        // The pointer weight, banded by the CITING volume's coverage — the same rule the other two
        // use, so the bands still partition the corpus and a multi-band ranking can add them.
        var collectionPointers = [[String: Int]](repeating: [:], count: bandCount)
        var classPointers = [[String: Int]](repeating: [:], count: bandCount)
        var classPointerLeaves = [[String: [String: Int]]](repeating: [:], count: bandCount)
        var classPointerYears = [[String: FileYears]](repeating: [:], count: bandCount)
        if let external {
            external.forEachReference { targetId, volumeId, count in
                guard let band = bandByVolume[volumeId] else { return }
                collectionPointers[band][targetId, default: 0] += count
            }
            // #834: the class lens gains the same weight, banded by the same rule, so a reader can
            // switch lenses without the axis meaning something different. Folded to the grain the
            // other two weights rank (`tallyClasses`), since the artifact built for index version 76
            // holds subject-numeric targets too (decision 191): raw, `POL 27 VIET S` would rank
            // beside `POL 27` and take neither its gloss nor its leaves. A decimal key folds to itself.
            external.forEachClassReference { classKey, volumeId, count in
                guard let band = bandByVolume[volumeId] else { return }
                let folded = CollectionKeying.subjectNumericGroup(classKey) ?? classKey
                let group = file(folded, citedIn: coverage[volumeId], periods: periods[folded])
                classPointers[band][group, default: 0] += count
                classPointerLeaves[band][group, default: [:]][classKey, default: 0] += count
                if let years = coverage[volumeId] {
                    classPointerYears[band][group, default: FileYears()].add(count, in: years.firstYear...years.lastYear)
                }
            }
        }

        return ArchivalCollectionsData(
            collectionDocuments: collectionDocuments,
            collectionVolumes: collectionVolumes,
            classDocuments: classDocuments,
            classVolumes: classVolumes,
            classLeaves: classLeaves,
            classPointerLeaves: classPointerLeaves,
            labels: labels,
            subjectNumericLabels: subjectNumericLabels,
            classYears: classYears,
            classPointerYears: classPointerYears,
            bandVolumeCounts: bandVolumeCounts,
            bandNoteCounts: bandNoteCounts,
            records: records,
            supportsDocumentWeight: usage != nil,
            collectionPointers: collectionPointers,
            classPointers: classPointers,
            supportsPointerWeight: external != nil,
            volumesPlaced: bandByVolume.count,
            usageCount: usage?.seriesCount,
            authorityCount: authorityCount,
            externalCount: external?.seriesCount)
    }

    /// The numbers that the Department gave two meanings, each ready to say which of them a volume's years are in (row L215, the owner's
    /// answer 1122).
    ///
    /// Which numbers they are comes from the flow index, whose generator reads the year each document was filed in
    /// (``ProvenanceFlowIndex/renumbered``), so the ranking and Flows count the same files. The ranking has each volume's years and not each
    /// document's, which puts five documents of 22,359 under the other file, by their own. In the volumes of 1948 to 1960, the one era that
    /// has both, 53 numbers are two files there, with 4,492 documents.
    private static func periods(_ renumbered: [String: [ClosedRange<Int>]], usage: CollectionUsageIndex?,
                                coverage: [String: ArchivalVolumeCoverage]) -> [String: CentralFilePeriods] {
        renumbered.reduce(into: [:]) { periods, number in
            guard number.value.count > 1 else { return }
            var years: [ClosedRange<Int>: Int] = [:]
            for (volumeId, documents) in usage?.documentsByVolume(forClassKey: number.key) ?? [:] {
                if let span = coverage[volumeId] { years[span.firstYear...span.lastYear, default: 0] += documents }
            }
            periods[number.key] = CentralFilePeriods(number.value, citedIn: years)
        }
    }

    /// The file that a number is in one volume (``CentralFileID``): the number, or the number with the years of its meaning there.
    private static func file(_ key: String, citedIn volume: ArchivalVolumeCoverage?, periods: CentralFilePeriods?) -> String {
        guard let periods, let volume else { return key }
        return CentralFileID(number: key, years: periods.period(of: volume.firstYear...volume.lastYear)).text
    }

    /// The class vocabulary's per-band totals, **folded to one grain**, with the leaves kept.
    ///
    /// ## Why the fold happens here and not at display time
    /// The artifact's class vocabulary holds two filing systems (#763): decimal file numbers
    /// (`763.72`) and subject-numeric designators (`POL 27 VIET S`). Ranking them raw put two
    /// grains in one chart — a decimal row is a whole class, a subject-numeric row one country's
    /// slice of one — and it split the heaviest unit in the corpus: raw, 1961–1968 leads with
    /// `POL 27 VIET S` at 463; folded, `POL 27` is 1,090. Owner decision **D-3** admits the
    /// subject-numeric lens at category+number, and the Network already folds there through the
    /// same `CollectionKeying.subjectNumericGroup`.
    ///
    /// ## The volumes weight cannot be folded by addition
    /// A volume citing `POL 27 VIET S` **and** `POL 27 ARAB-ISR` is one citing volume of
    /// `POL 27`, not two. The raw tally counts one `(key, volume)` pair per stored pair, which is
    /// exactly right at leaf grain and double-counts the moment leaves merge — so this pass
    /// accumulates a *set* of volume ids per folded key and counts it at the end. `ArchivalNetworkData`
    /// carries the same warning for the same reason on its own axis.
    ///
    /// - Returns: Per-band volume counts, and per-band leaves by folded key (heaviest first).
    private static func tallyClasses(_ rows: [CollectionUsageIndex.UsageRow], keys: [String],
                                     volumes: [String], bandByVolume: [String: Int],
                                     coverage: [String: ArchivalVolumeCoverage],
                                     periods: [String: CentralFilePeriods],
                                     into documents: inout [[String: Int]],
                                     years: inout [[String: FileYears]])
        -> ([[String: Int]], [[String: [ArchivalClassLeaf]]]) {
        let bandCount = documents.count
        var volumeSets = [[String: Set<String>]](repeating: [:], count: bandCount)
        var leafDocuments = [[String: [String: Int]]](repeating: [:], count: bandCount)
        var leafVolumes = [[String: [String: Set<String>]]](repeating: [:], count: bandCount)
        for row in rows where keys.indices.contains(row.key) {
            let leaf = keys[row.key]
            // A decimal file number folds to itself: it is already the unit a pull slip names.
            let folded = CollectionKeying.subjectNumericGroup(leaf) ?? leaf
            for (position, volumeIndex) in row.volumes.enumerated()
            where volumes.indices.contains(volumeIndex) {
                let volumeId = volumes[volumeIndex]
                guard let band = bandByVolume[volumeId] else { continue }
                let group = file(folded, citedIn: coverage[volumeId], periods: periods[folded])
                documents[band][group, default: 0] += row.counts[position]
                volumeSets[band][group, default: []].insert(volumeId)
                // Every contributor's years are kept, with its documents: a key cited from both sides
                // of the 1950 renumbering is named by most of them (row L215), and a rule that
                // tracked the last volume seen would label it from whichever one the row happened
                // to end on.
                //
                // Keyed by the FOLDED key, matching `documents` on the line above and the grain
                // the label is looked up at. Only subject-numeric keys fold, and none of those
                // resolves against a decimal schedule, so today this is a choice about what the
                // structure MEANS rather than one any output can distinguish.
                if let span = coverage[volumeId] {
                    years[band][group, default: FileYears()].add(row.counts[position], in: span.firstYear...span.lastYear)
                }
                leafDocuments[band][group, default: [:]][leaf, default: 0] += row.counts[position]
                leafVolumes[band][group, default: [:]][leaf, default: []].insert(volumeId)
            }
        }

        var volumeCounts = [[String: Int]](repeating: [:], count: bandCount)
        var leaves = [[String: [ArchivalClassLeaf]]](repeating: [:], count: bandCount)
        for band in 0..<bandCount {
            volumeCounts[band] = volumeSets[band].mapValues(\.count)
            let volumesByLeaf = leafVolumes[band]
            leaves[band] = leafDocuments[band].map { group, byLeaf in
                var built: [ArchivalClassLeaf] = []
                built.reserveCapacity(byLeaf.count)
                for (leafKey, leafDocuments) in byLeaf {
                    let leafVolumeCount = volumesByLeaf[group]?[leafKey]?.count ?? 0
                    // The reading is attached in `mergedLeaves`, which is where the coverage span
                    // that chooses a schedule is known.
                    built.append(ArchivalClassLeaf(key: leafKey, gloss: nil,
                                                   documents: leafDocuments,
                                                   volumes: leafVolumeCount, pointers: 0))
                }
                // Heaviest first, then by key: a total order, so the expansion a reader sees is
                // the same on every launch.
                built.sort { $0.documents != $1.documents ? $0.documents > $1.documents
                                                          : $0.key < $1.key }
                return (group, built)
            }.reduce(into: [String: [ArchivalClassLeaf]]()) { $0[$1.0] = $1.1 }
        }
        return (volumeCounts, leaves)
    }

    /// Folds one usage vocabulary's rows into per-band document totals, returning the matching
    /// per-band count of *volumes* each key appears in.
    ///
    /// A key's volume count is the number of `(key, volume)` pairs the artifact stores for it in
    /// the band — every stored pair carries a non-zero count by construction, so a pair is
    /// exactly one citing volume.
    private static func tally(_ rows: [CollectionUsageIndex.UsageRow], keys: [String],
                              volumes: [String], bandByVolume: [String: Int],
                              into documents: inout [[String: Int]]) -> [[String: Int]] {
        var volumeCounts = [[String: Int]](repeating: [:], count: documents.count)
        for row in rows where keys.indices.contains(row.key) {
            let key = keys[row.key]
            for (position, volumeIndex) in row.volumes.enumerated()
            where volumes.indices.contains(volumeIndex) {
                guard let band = bandByVolume[volumes[volumeIndex]] else { continue }
                documents[band][key, default: 0] += row.counts[position]
                volumeCounts[band][key, default: 0] += 1
            }
        }
        return volumeCounts
    }

    // MARK: - Rankings

    /// The ranked units in one band.
    ///
    /// - Parameters:
    ///   - band: The era band.
    ///   - lens: Named collections or central-file classes.
    ///   - weight: Documents or volumes.
    ///   - hidingUmbrella: Whether to drop the `Central Files` umbrella record. Ignored on the
    ///     class lens, which has no umbrella — a class key is already a leaf.
    ///   - limit: Rows returned.
    public func ranking(band: ArchivalEraBand, lens: ArchivalUnitLens, weight: ArchivalWeight,
                        hidingUmbrella: Bool, limit: Int = rowCap) -> ArchivalRanking {
        ranking(bands: [band], lens: lens, weight: weight,
                hidingUmbrella: hidingUmbrella, limit: limit)
    }

    /// The same ranking over SEVERAL era bands at once — what a whole-scope card asks for (#835).
    ///
    /// ## The summation is exact, for both weights
    /// `make` writes `bandByVolume[volumeId]` exactly once per volume, so **the bands partition
    /// the corpus**. A unit's citing volumes in band *i* and band *j* are therefore disjoint sets,
    /// and adding the per-band tables double-counts nothing — under Documents *or* under Volumes.
    /// That is not the case for the class lens's *leaves within one band*, which is why
    /// ``tallyClasses`` accumulates volume-id sets there; the two situations look alike and are
    /// not, so the distinction is stated here rather than left to be rediscovered.
    ///
    /// ## Why the merge is here and not in a view
    /// ``disambiguate(_:records:)`` runs per ranking, and 279 shipped authority names are carried
    /// by more than one record. Rows unique inside their own band can collide the moment the bands
    /// are merged — and Swift Charts silently draws two bars sharing a label as one. A caller that
    /// merged five rankings itself would produce exactly that, so the merge happens before
    /// disambiguation, inside the type that owns it.
    ///
    /// Per #763 no era rollup is stored: this sums the per-band rows at render time.
    ///
    /// - Parameters:
    ///   - bands: The bands to combine. Order is irrelevant; duplicates would double-count, so
    ///     they are dropped.
    ///   - lens: Named collections or central-file classes.
    ///   - weight: Documents or volumes.
    ///   - hidingUmbrella: Whether to drop the `Central Files` umbrella record.
    ///   - limit: Rows returned.
    /// - Returns: The merged ranking. Its `bandVolumeCount` and `bandNoteCount` are the totals
    ///   over the requested bands, so a share computed from them describes the same population.
    public func ranking(bands: [ArchivalEraBand], lens: ArchivalUnitLens, weight: ArchivalWeight,
                        hidingUmbrella: Bool, limit: Int = rowCap) -> ArchivalRanking {
        // Deduplicated so a caller passing the same band twice cannot silently double every
        // figure in the card that draws it.
        var seen = Set<Int>()
        let indices = bands.map(\.index).filter { seen.insert($0).inserted }

        var table: [String: Int] = [:]
        for index in indices {
            let source: [String: Int]
            switch (lens, weight) {
            case (.namedCollections, .documents): source = collectionDocuments[index]
            case (.namedCollections, .volumes): source = collectionVolumes[index]
            case (.namedCollections, .unprintedPointers): source = collectionPointers[index]
            case (.centralFileClasses, .documents): source = classDocuments[index]
            case (.centralFileClasses, .volumes): source = classVolumes[index]
            // #834 filled this. #784's harvest read lot files and presidential libraries only, so
            // the class lens had no pointer vocabulary and the weight was withheld; schema 2 adds
            // the decimal channel and this ranks it. **62% of those references are a document
            // citing its own file** — the caveat says so, because the count alone reads as
            // outward pointers and is roughly 3x the outward figure.
            case (.centralFileClasses, .unprintedPointers): source = classPointers[index]
            }
            if table.isEmpty {
                table = source
            } else {
                table.merge(source, uniquingKeysWith: +)
            }
        }

        let hidesUmbrella = hidingUmbrella && lens == .namedCollections
        let hiddenValue = hidesUmbrella ? table[Self.umbrellaCollectionId] : nil
        let ranked = table
            .filter { $0.value > 0 && !(hidesUmbrella && $0.key == Self.umbrellaCollectionId) }
            .sorted { a, b in
                if a.value != b.value { return a.value > b.value }
                return a.key < b.key
            }

        // A number's years are said where these eras have two files of it, under any weight: in the volumes through 1947 `868.00` is
        // Greece's alone.
        let shared = lens == .centralFileClasses ? sharedNumbers(bands: indices) : []
        let rows = ranked.prefix(limit).map { key, value -> ArchivalRankingRow in
            switch lens {
            case .namedCollections:
                let record = records[key]
                return ArchivalRankingRow(
                    id: key, label: record?.name ?? key, name: record?.name ?? key,
                    category: record.map(ArchivalRepositoryCategory.from) ?? .otherInstitution,
                    value: value)
            case .centralFileClasses:
                // Every class key is a heading inside the State Department's own central
                // filing system, so the whole lens is one colour. It is not "other".
                // The single injection point: every surface that draws a class row — the
                // ranking, the uncapped list, the exports, the guide card — reaches it through
                // this call, which is what #828's "one label source" means in practice.
                let named = name(forKey: key, bands: indices), file = CentralFileID(key)
                let years = shared.contains(file.number) ? file.years : nil
                return ArchivalRankingRow(id: key, label: file.number, name: file.number,
                                          category: .stateDepartment, value: value,
                                          leaves: mergedLeaves(forKey: key, bands: indices, weight: weight),
                                          glossAlternates: named.otherNames, countryNumber: named.countryNumber, years: file.years,
                                          gloss: named.name.map { name in years.map { DecimalClassLabelTable.dated(name, $0) } ?? name })
            }
        }

        // Two files of one number are told apart by their years, and no two other files have one number.
        let labelled = lens == .namedCollections ? Self.disambiguate(Array(rows), records: records) : Array(rows)
        return ArchivalRanking(rows: labelled,
                               hiddenUmbrellaValue: (hiddenValue ?? 0) > 0 ? hiddenValue : nil,
                               unitsReached: ranked.count,
                               bandVolumeCount: indices.reduce(0) { $0 + bandVolumeCounts[$1] },
                               bandNoteCount: indices.reduce(0) { $0 + bandNoteCounts[$1] },
                               shownValue: labelled.reduce(0) { $0 + $1.value },
                               seriesCount: seriesCount(lens: lens, weight: weight))
    }

    /// The numbers that `bands` have two files of.
    private func sharedNumbers(bands: [Int]) -> Set<String> {
        let files = Set(bands.flatMap { Array(classDocuments[$0].keys) + classPointers[$0].keys })
        var years: [String: Int] = [:]
        for file in files.lazy.map(CentralFileID.init) where file.years != nil { years[file.number, default: 0] += 1 }
        return Set(years.filter { $0.value > 1 }.keys)
    }

    /// One class key's reading in plain words, from the coverage of the volumes citing IT (#828).
    ///
    /// ## The band is a display grouping; the key's own volumes are the evidence
    /// The classification was renumbered in 1950, so a label is only safe when one schedule covers
    /// the documents behind the key. Asking that of the *era band* asks the wrong question: band 1
    /// runs 1948–1960 and spans three schedules, so no schedule can ever speak for it however many
    /// are parsed — while the keys inside it are cited by volumes that mostly sit squarely in one.
    /// `862.00` is cited only by volumes covering 1948–1949, and the 1910–49 schedule says exactly
    /// what it means.
    ///
    /// This is a **prerequisite, not a refinement**, and #1210 is what proved it. With the band's
    /// span the two later schedules label nothing at all: band 1's 1960 falls outside 1950–59 and
    /// band 2's 1968 outside 1960–63, so every key in the eras those schedules exist for would
    /// still render bare — the tables would have shipped and changed nothing on screen.
    ///
    /// Measured against the one-schedule artifact this rule was written for: band 0 is unchanged
    /// key for key, band 1 gains 310 keys and **966 documents**, bands 2–4 gain nothing. Measured
    /// again with all three decimal schedules and both subject-numeric ones shipped: **band 2
    /// labels 599 of 804 rows** (484 decimal, 115 subject-numeric) and band 3 labels 69 of 181,
    /// all subject-numeric. Only band 4 stays at zero — it opens in 1977, after the decimal file
    /// closed in 1963 and after the subject-numeric schedules end in 1973 — and that zero is the
    /// standing guard that no label ever comes from proximity. A merged-band selection — which no
    /// class-lens surface makes today, though the entry point exists — goes from labelling
    /// **nothing** to 67,213 documents, because the union of two bands' years is covered by no
    /// schedule at all.
    ///
    /// ## More than one manual can cover the years
    /// A key cited by volumes running 1930–1940 and 1955–1960 has no one manual. It reads what the manuals of those years agree on,
    /// or what most of its documents' own manuals say (`DecimalClassLabelTable.file(_:citedIn:)`, rows L188 and L215). Until row L188
    /// it stayed bare, which left `795.00`, 1,445 documents of the 1948–1960 era, without the word Korea, and until row L215 it was
    /// "Korea" alone.
    ///
    /// ## A number that two manuals name is two files (row L215, the owner's answer 1122)
    /// Its key has the years of one meaning, and the name is what the manuals of those years give.
    ///
    /// - Parameters:
    ///   - key: A folded class key, with its years where the number had two meanings.
    ///   - bands: The band indices being ranked.
    /// - Returns: The name, with the other places its country's number names. It has none when no manual covers the key's years
    ///   (``years(forKey:bands:)``).
    private func name(forKey key: String, bands: [Int]) -> DecimalClassLabelTable.FileName {
        let file = CentralFileID(key)
        if let own = file.years { return labels?.file(file.number, in: own) ?? .init() }
        guard let years = years(forKey: key, bands: bands), let span = years.span else { return .init() }
        // TWO FILING SYSTEMS REACH THIS ONE CALL. The class vocabulary holds decimal file numbers
        // and subject-numeric designators, and no decimal rule can read the latter, which is why they
        // rendered bare rather than wrongly. The branch is on the shared `CollectionKeying` test, so the
        // two tables divide the vocabulary exactly as the usage index does. A subject-numeric key has no
        // other places: its table refuses an ambiguous country outright.
        if CollectionKeying.isSubjectNumericClass(key) {
            return .init(name: subjectNumericLabels()?.gloss(for: key, coveringYears: span))
        }
        return labels?.file(key, citedIn: years) ?? .init()
    }

    /// The years a class key's meaning is read by: those of the volumes whose documents are from the file, or, where no document is, of
    /// those whose footnotes cite it.
    ///
    /// The second came with row L214. Counted by *Unprinted pointers*, 1,503 decimal files that only footnotes cite had no name, though the
    /// manual of those volumes' years gives one. Nine footnotes on Thailand cite `792.54` (`frus1955-57v21`), and no document of
    /// 1948–1960 is from it. A file's documents decide first, so it has one name whatever the ranking counts.
    ///
    /// - Parameters:
    ///   - key: A folded class key.
    ///   - bands: The band indices being ranked.
    /// - Returns: The years, or `nil` when no band records any.
    private func years(forKey key: String, bands: [Int]) -> FileYears? {
        for years in [classYears, classPointerYears] {
            let cited = bands.compactMap { years[$0][key] }
            if !cited.isEmpty { return cited.reduce(into: FileYears()) { $0.add($1) } }
        }
        return nil
    }

    /// One leaf's reading, for the subject-numeric system only.
    ///
    /// The decimal table has nothing to add at this grain: a decimal leaf IS its key, with no
    /// further element beneath the one the row already glosses.
    ///
    /// - Parameters:
    ///   - key: The full leaf key.
    ///   - span: The citing volumes' coverage span.
    /// - Returns: The reading, or `nil`.
    private func leafGloss(_ key: String, span: ClosedRange<Int>?) -> String? {
        guard let span, CollectionKeying.isSubjectNumericClass(key) else { return nil }
        return subjectNumericLabels()?.leafGloss(for: key, coveringYears: span)
    }

    /// The files inside one class key, across one band or several, under the weight ranked.
    ///
    /// Each figure adds across bands for the reason the ranking's own note gives — the bands
    /// partition the volumes — so a file's documents, its citing volumes and its citations are each a plain sum.
    ///
    /// A file with none of what the weight counts is left out: one that only footnotes cite has a line under Unprinted
    /// pointers and no other, and one that no footnote cites has none there (row L176).
    ///
    /// - Parameters:
    ///   - key: The folded class key whose leaves are wanted.
    ///   - bands: The band indices to combine.
    ///   - weight: The weight the row is ranked by.
    /// - Returns: The files, the largest first by that weight, then by key: a total order, so the list a reader opens is the
    ///   same on every launch.
    private func mergedLeaves(forKey key: String, bands: [Int], weight: ArchivalWeight) -> [ArchivalClassLeaf] {
        var documents: [String: Int] = [:]
        var volumes: [String: Int] = [:]
        var pointers: [String: Int] = [:]
        for index in bands {
            for leaf in classLeaves[index][key] ?? [] {
                documents[leaf.key, default: 0] += leaf.documents
                volumes[leaf.key, default: 0] += leaf.volumes
            }
            pointers.merge(classPointerLeaves[index][key] ?? [:], uniquingKeysWith: +)
        }
        let counted = switch weight {
        case .documents: documents
        case .volumes: volumes
        case .unprintedPointers: pointers
        }
        // The leaf reading is attached HERE rather than where the leaves are accumulated, because
        // it needs the coverage span of the key's citing volumes — the same span the row's own
        // gloss is chosen by — and that is only known once the bands are combined.
        let span = years(forKey: key, bands: bands)?.span
        return counted.filter { $0.value > 0 }
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .map { leaf, _ in
                ArchivalClassLeaf(key: leaf, gloss: leafGloss(leaf, span: span), documents: documents[leaf] ?? 0,
                                  volumes: volumes[leaf] ?? 0, pointers: pointers[leaf] ?? 0)
            }
    }

    /// Documents one lens reaches in a band, across every unit — the numerator behind "how much
    /// of this era's sourcing does this lens even see".
    ///
    /// Not a share on its own: a source note can name a collection *and* a central-file number,
    /// so the two lenses' reaches overlap and must never be added or subtracted. It is used only
    /// to decide whether the *other* lens would show a reader materially more of the same band,
    /// which is the one comparison the overlap does not spoil.
    ///
    /// **The Central Files count for the classes alone** (row L176, the owner's answer 834). Nearly every note that names
    /// them gives a file number too, so counting them as a collection as well said that far more of the 1961–1968 notes
    /// name a collection: 20,674 against 10,063, where 11,149 name one other than the Central Files.
    public func reach(band: ArchivalEraBand, lens: ArchivalUnitLens) -> Int {
        switch lens {
        case .namedCollections:
            collectionDocuments[band.index].reduce(0) { Self.isCentralFiles($1.key) ? $0 : $0 + $1.value }
        case .centralFileClasses:
            classDocuments[band.index].values.reduce(0, +)
        }
    }

    /// The authority record behind a ranking row, or `nil` when the row has none.
    ///
    /// Not every drawn row has one. A collection row's id comes from whichever table the weight
    /// selected, and the documents table is keyed by the **usage index**, which can name an id the
    /// authority does not carry; the ranking already falls back to the raw id for such a row's
    /// label. Callers that navigate must therefore treat `nil` as "this row does not open"
    /// rather than as an error — a row with no record has no detail screen to show.
    public func record(forId id: String) -> AuthorityCollectionRecord? {
        records[id]
    }

    /// Source notes scanned across a band's volumes, or `nil` when the usage index is absent.
    public func noteCount(band: ArchivalEraBand) -> Int? {
        let count = bandNoteCounts[band.index]
        return count > 0 ? count : nil
    }

    // MARK: - Label disambiguation

    /// Makes every label in a set unique, because a Swift Charts categorical axis keys on the
    /// label string and **silently merges two bars that share one**.
    ///
    /// This is not hypothetical tidying. 279 of the shipped authority's names are carried by
    /// more than one record — `White House Central Files` by nine — and two of the five era
    /// bands hit a collision inside their visible top twelve: `NSC Institutional Files` in
    /// 1969–1976, `National Security Council` in 1977–1992, where a Ford Library record and a
    /// NARA record would otherwise have been drawn as one bar carrying the sum of both.
    ///
    /// Repeated names gain their repository; a name repeated *within* one repository gains the
    /// authority id, which is unique by construction. Unique names are left alone, so the
    /// common case reads clean.
    private static func disambiguate(_ rows: [ArchivalRankingRow],
                                     records: [String: AuthorityCollectionRecord])
        -> [ArchivalRankingRow] {
        let repeated = repeatedNames(rows.map(\.name))
        guard !repeated.isEmpty else { return rows }
        var used = Set<String>()
        return rows.map { row in
            guard repeated.contains(row.name) else {
                used.insert(row.label)
                return row
            }
            var label = row.name
            if let repository = records[row.id]?.repositoryName {
                label = "\(row.name) · \(repository)"
            }
            if used.contains(label) { label = "\(row.name) · \(row.id)" }
            used.insert(label)
            return ArchivalRankingRow(id: row.id, label: label, name: row.name,
                                      category: row.category, value: row.value,
                                      leaves: row.leaves)
        }
    }

    /// Names carried by more than one row.
    ///
    /// Still shared-looking after the lifecycle card's removal left one caller: it is the whole
    /// reason the ranking's labels are unique, and Swift Charts silently merges two bars that
    /// share a label, so a regression here loses rows rather than mislabelling them.
    private static func repeatedNames(_ names: [String]) -> Set<String> {
        var seen = Set<String>()
        var repeated = Set<String>()
        for name in names where !seen.insert(name).inserted { repeated.insert(name) }
        return repeated
    }
}
