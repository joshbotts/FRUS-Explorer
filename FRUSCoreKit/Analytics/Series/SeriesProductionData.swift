// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CoverageEra

/// A coarse historical era used to colour production analytics without
/// exploding into the manifest's 107 distinct subseries.
///
/// Four buckets span the whole series and carry a stable display order and a
/// localised label. Bucketing is by a single year (a volume's coverage-end
/// year for lag scatter, or its publication year for the per-year bar chart),
/// so the same helper serves both axes.
///
/// Version history:
///   1.0 — Analytics SA-1b: initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
public enum CoverageEra: Int, CaseIterable, Sendable, Hashable {
    /// Everything before 1900.
    case pre1900 = 0
    /// 1900 through 1944 (professionalization + the world wars).
    case earlyTwentieth = 1
    /// 1945 through 1990 (the Cold War / national-security turn).
    case coldWar = 2
    /// 1991 to the present (the statutory / contemporary series).
    case contemporary = 3

    /// The era a single year falls into.
    ///
    /// - Parameter year: A four-digit calendar year.
    /// - Returns: The matching era bucket.
    public static func bucket(year: Int) -> CoverageEra {
        switch year {
        case ..<1900:        return .pre1900
        case 1900...1944:    return .earlyTwentieth
        case 1945...1990:    return .coldWar
        default:             return .contemporary
        }
    }

    /// Localised label for charts and legends.
    public var label: String {
        switch self {
        case .pre1900:
            return String(localized: "series.era.pre1900", defaultValue: "Before 1900")
        case .earlyTwentieth:
            return String(localized: "series.era.earlyTwentieth", defaultValue: "1900–1944")
        case .coldWar:
            return String(localized: "series.era.coldWar", defaultValue: "1945–1990")
        case .contemporary:
            return String(localized: "series.era.contemporary", defaultValue: "1991–present")
        }
    }

    /// The eras in stable display order (matches the raw-value ordering).
    public static var ordered: [CoverageEra] { allCases.sorted { $0.rawValue < $1.rawValue } }
}

// MARK: - SeriesProductionData

/// Pure, deterministic derivation of FRUS production-and-timeliness figures
/// from the bundled volume manifest.
///
/// This carries no SwiftUI and depends only on `VolumeManifestEntry`, so it is
/// fully unit-testable and renders offline with zero index. A print year is read
/// by `FRUSVolumeMetadata.firstYear(in:)`, which extracts the first four-digit
/// run and therefore handles a bare year (`"1861"`) and the one full ISO
/// publication date in the corpus (`"2010-11-05"`) identically. The years a volume
/// covers are `VolumeManifestEntry.coveredYears`, the rule every surface reads.
///
/// The manifest catalogs only *published* volumes, so a pipeline-by-status
/// chart would be trivially uniform; `cumulativeByPrintYear` substitutes the
/// series growth curve instead.
///
/// Version history:
///   1.0 — Analytics SA-1b: initial implementation
///   1.1 — Analytics SA (x-axis bounds): year-range filter helpers
///          (`lagPoints(in:)`, `coverageSpans(in:)`, `volumesPerPrintYearByEra(in:)`,
///          `cumulativeByPrintYear(in:)`) for the editable dashboard year range
///   1.2 — Analytics SA (series chart refinements): removed the coverage-span
///          Gantt chart and its supporting `CoverageSpan` / `coverageSpans` /
///          `coverageSpans(in:)` / `LagBucket` code
///   1.3 — Analytics SA (series chart refinements): `lagPoints(in:)` now filters
///          by publication (print) year, matching the lag chart's new x-axis
///   1.4 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit, public
///   1.5 — 2026-12-23 (L176, the owner's answers 793 and 839): the lag runs from the last year a volume covers
///          (`VolumeYears.last`), and no longer from its latest document's year
public struct SeriesProductionData: Sendable {

    // MARK: Point types

    /// One volume's publication-lag observation, present only when a print year
    /// could be parsed and something gives the volume the years it covers.
    public struct LagPoint: Identifiable, Sendable, Hashable {
        /// The volume's stable id (also the `Identifiable` id).
        public let volumeId: String
        /// The volume's subseries identifier.
        public let subseries: String
        /// The last year the volume covers, by the one rule for a volume's years (`VolumeYears.last`): the last in its
        /// title, or its latest document's year where that is earlier. It was the latest document's year alone until
        /// row L176, so the volume on Guatemala, 1952–1954, published in 2003, stood 28 years late and not 49, since
        /// its last document is from 1975.
        public let coverageEndYear: Int
        /// The TEI print year (`publicationDate`).
        public let printYear: Int
        /// `printYear − coverageEndYear`: close to zero for the early volumes, printed within a year or two, and below
        /// zero for no volume in the manifest.
        public let lagYears: Int
        /// Era bucket of `coverageEndYear`, used to colour the scatter.
        public let coverageEra: CoverageEra

        public var id: String { volumeId }
    }

    /// A count of volumes printed in a given year, optionally split by the era
    /// bucket of that print year (for the stacked bar chart).
    public struct PrintYearCount: Identifiable, Sendable, Hashable {
        /// The print year.
        public let printYear: Int
        /// The era bucket of `printYear`.
        public let pubEra: CoverageEra
        /// How many volumes were printed in this (year, era) pair.
        public let count: Int

        public var id: String { "\(printYear)-\(pubEra.rawValue)" }
    }

    /// A running total of volumes published up to and including a print year.
    public struct CumulativePoint: Identifiable, Sendable, Hashable {
        /// The print year.
        public let printYear: Int
        /// Total volumes published through this year (inclusive).
        public let cumulativeCount: Int

        public var id: Int { printYear }
    }

    // MARK: Derived collections

    /// Per-volume lag observations (all kept, including small/negative lags).
    public let lagPoints: [LagPoint]

    /// Volumes printed per year, keyed by year in ascending order (summed
    /// across eras — the simple total for a single-colour bar chart).
    public let volumesPerPrintYear: [(printYear: Int, count: Int)]

    /// Volumes printed per (year, era) pair, ascending by year then era —
    /// the breakdown for an era-coloured bar chart.
    public let volumesPerPrintYearByEra: [PrintYearCount]

    /// Cumulative published-volume totals by print year, ascending.
    public let cumulativeByPrintYear: [CumulativePoint]

    // MARK: Coverage stats

    /// Total number of manifest entries considered.
    public let total: Int
    /// How many entries had a parseable print year.
    public let countWithPrintYear: Int
    /// How many entries give the years they cover (`VolumeManifestEntry.coveredYears`).
    public let countWithCoverage: Int
    /// How many entries had both a print year and years they cover (lag).
    public let countLagComputable: Int
    /// Minimum lag across `lagPoints`, or `nil` when none exist.
    public let lagMin: Int?
    /// Maximum lag across `lagPoints`, or `nil` when none exist.
    public let lagMax: Int?
    /// Median lag across `lagPoints`, or `nil` when none exist.
    public let lagMedian: Int?

    // MARK: Init

    /// Computes every derived collection and statistic from manifest entries.
    ///
    /// Empty or all-unparseable input yields empty collections and `nil`
    /// statistics — never a crash or a divide-by-zero.
    ///
    /// - Parameter entries: The volume manifest entries to summarise.
    public init(entries: [VolumeManifestEntry]) {
        total = entries.count

        // ── Lag points + coverage counts in one pass ───────────────────────
        var lag: [LagPoint] = []
        var withPrintYear = 0
        var withCoverage = 0

        for entry in entries {
            let printYear = FRUSVolumeMetadata.firstYear(in: entry.publicationDate)
            let endYear = entry.coveredYears?.last

            if printYear != nil { withPrintYear += 1 }
            if endYear != nil { withCoverage += 1 }

            // Lag needs a print year AND the last year the volume covers.
            if let printYear, let endYear {
                let lagYears = printYear - endYear
                lag.append(
                    LagPoint(
                        volumeId: entry.volumeId,
                        subseries: entry.subseries,
                        coverageEndYear: endYear,
                        printYear: printYear,
                        lagYears: lagYears,
                        coverageEra: CoverageEra.bucket(year: endYear)
                    )
                )
            }
        }

        lagPoints = lag
        countWithPrintYear = withPrintYear
        countWithCoverage = withCoverage
        countLagComputable = lag.count

        // ── Volumes per print year (total + by era) ────────────────────────
        var totalByYear: [Int: Int] = [:]
        var byYearEra: [PrintYearCount.ID: PrintYearCount] = [:]
        for entry in entries {
            guard let printYear = FRUSVolumeMetadata.firstYear(in: entry.publicationDate) else { continue }
            totalByYear[printYear, default: 0] += 1
            let era = CoverageEra.bucket(year: printYear)
            let key = "\(printYear)-\(era.rawValue)"
            if let existing = byYearEra[key] {
                byYearEra[key] = PrintYearCount(printYear: printYear, pubEra: era, count: existing.count + 1)
            } else {
                byYearEra[key] = PrintYearCount(printYear: printYear, pubEra: era, count: 1)
            }
        }
        let sortedYears = totalByYear.keys.sorted()
        volumesPerPrintYear = sortedYears.map { (printYear: $0, count: totalByYear[$0] ?? 0) }
        volumesPerPrintYearByEra = byYearEra.values.sorted {
            $0.printYear != $1.printYear ? $0.printYear < $1.printYear : $0.pubEra.rawValue < $1.pubEra.rawValue
        }

        // ── Cumulative published-by-print-year ─────────────────────────────
        var running = 0
        cumulativeByPrintYear = sortedYears.map { year in
            running += totalByYear[year] ?? 0
            return CumulativePoint(printYear: year, cumulativeCount: running)
        }

        // ── Lag stats ──────────────────────────────────────────────────────
        let lagValues = lag.map(\.lagYears).sorted()
        lagMin = lagValues.first
        lagMax = lagValues.last
        lagMedian = Self.median(of: lagValues)
    }

    // MARK: Year-range filtering

    /// `lagPoints` restricted to those whose *publication* (print) year falls
    /// within `domain` — the range filter for the (publication-valued) lag scatter.
    ///
    /// - Parameter domain: The inclusive publication-year range to keep.
    /// - Returns: The in-range lag points, order preserved.
    public func lagPoints(in domain: ClosedRange<Int>) -> [LagPoint] {
        lagPoints.filter { domain.contains($0.printYear) }
    }

    /// `volumesPerPrintYearByEra` restricted to buckets whose *print* year falls
    /// within `domain` — the range filter for the (production-valued) per-year bars.
    ///
    /// - Parameter domain: The inclusive print-year range to keep.
    /// - Returns: The in-range buckets, order preserved.
    public func volumesPerPrintYearByEra(in domain: ClosedRange<Int>) -> [PrintYearCount] {
        volumesPerPrintYearByEra.filter { domain.contains($0.printYear) }
    }

    /// `cumulativeByPrintYear` restricted to points whose *print* year falls
    /// within `domain` — the range filter for the (production-valued) growth curve.
    ///
    /// - Parameter domain: The inclusive print-year range to keep.
    /// - Returns: The in-range cumulative points, order preserved.
    public func cumulativeByPrintYear(in domain: ClosedRange<Int>) -> [CumulativePoint] {
        cumulativeByPrintYear.filter { domain.contains($0.printYear) }
    }

    /// The median of a *pre-sorted* ascending integer array, or `nil` when
    /// empty. For an even count returns the lower-of-two-middle integer
    /// average (rounded toward zero) — deterministic and crash-safe.
    ///
    /// - Parameter sorted: An ascending-sorted array of values.
    /// - Returns: The median, or `nil` for an empty array.
    public static func median(of sorted: [Int]) -> Int? {
        guard !sorted.isEmpty else { return nil }
        let mid = sorted.count / 2
        if sorted.count % 2 == 1 {
            return sorted[mid]
        }
        return (sorted[mid - 1] + sorted[mid]) / 2
    }
}
