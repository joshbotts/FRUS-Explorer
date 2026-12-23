// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - PersonTrajectoryNormalization

/// How the multi-person trajectory chart expresses its y-values (CA-5).
///
/// - `raw`: how many dated documents name each person.
/// - `percentOfDocuments`: that count in a year or a decade as a share of **all dated
///   documents** in it. Both numerator and denominator are drawn from the dated-only join
///   (`PersonMentionStore.mentioningDocumentTrajectories` / `datedDocumentTotalsByYear`), so
///   a share can never exceed 100%.
///
/// Version history:
///   1.0 — CA-5 (analytics CA-track): initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): out of `PersonAnalyticsView.swift`, a SwiftUI file, into
///          FRUSCoreKit, public and `Sendable`
public enum PersonTrajectoryNormalization: String, CaseIterable, Sendable {
    case raw
    case percentOfDocuments

    /// `UserDefaults`/`@AppStorage` key for the persisted per-user choice.
    public static let storageKey = "frus.personAnalytics.normalizationMode"

    /// Short label for the segmented picker.
    public var pickerLabel: String {
        switch self {
        case .raw:
            return String(localized: "personAnalytics.normalize.raw", defaultValue: "Raw count")
        case .percentOfDocuments:
            return String(localized: "personAnalytics.normalize.percent", defaultValue: "% of documents")
        }
    }
}

// MARK: - PersonTrajectoryPoint

/// One plotted point in the multi-person trajectory chart: a person series, a year or a
/// decade, and its value (how many documents name the person, or a document share in `0...1`).
///
/// Version history:
///   1.0 — CA-5 (analytics CA-track): initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): out of `PersonAnalyticsView.swift`, a SwiftUI file, into
///          FRUSCoreKit, public and `Sendable`
public struct PersonTrajectoryPoint: Identifiable, Equatable, Sendable {
    /// The rollup id, keying the color series.
    public let rollupId: Int
    /// The person's canonical display name (the chart series label).
    public let name: String
    /// The year, or the decade's first year where the chart is by decade.
    public let year: Int
    /// The plotted value — a count of documents, or a `0...1` document share.
    public let value: Double

    public var id: String { "\(rollupId)/\(year)" }
}

// MARK: - PersonAnalyticsMath

/// Pure, view-independent transforms behind `PersonAnalyticsView`, factored out so the
/// bucketing / ranking / normalization rules can be unit-tested without a SwiftUI host
/// or a live SQLite connection.
///
/// Version history:
///   1.0 — CA-5 (analytics CA-track): initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): out of `PersonAnalyticsView.swift`, a SwiftUI file, into
///          FRUSCoreKit, public
///   1.2 — 2026-12-23 (L176, the owner's answer 838): one function makes the chart's points,
///          ``points(documents:datedTotals:names:range:byDecade:isShare:)``, and a decade's share is its own. A decade
///          counts whole (`WholeDecades`), as Corpus Analytics counts it, where it counted the years chosen; and
///          ``line(through:taggedYears:range:byDecade:)`` brings a line to zero, or breaks it, between a person's years
public enum PersonAnalyticsMath {

    /// The points the trajectory chart draws: for each person, each period that names them, with the documents that do or
    /// their share of the period's dated documents.
    ///
    /// By decade, both sides of a share are the decade's: its documents that name the person over its dated documents. Until
    /// row L176 (the owner's answer 838) it was the average of the yearly shares over the years that named the person, so
    /// one named in a single year of a decade drew that year's share for the whole of it: Gorbachev stood at 23.8% of the
    /// 1980s, where 762 of the decade's 6,212 dated documents name him, 12.3%.
    ///
    /// Years outside `range` are dropped on both sides, so the chart matches the year-range bar without a re-query; by
    /// decade, the range is every decade it touches (`WholeDecades`). A period with no dated document has no share, and no
    /// point. Both sides come from the dated population, so a share never passes 1.
    ///
    /// - Parameters:
    ///   - documents: The dated documents that name each person, by rollup id and year
    ///     (`PersonMentionStore.mentioningDocumentTrajectories`).
    ///   - datedTotals: All dated documents, by year (`PersonMentionStore.datedDocumentTotalsByYear`).
    ///   - names: Each person's display name, by rollup id.
    ///   - range: The chart's years.
    ///   - byDecade: Whether a point stands for a decade, by its first year.
    ///   - isShare: Whether a point is a share of the period's dated documents.
    /// - Returns: The points, by person and then by period.
    public static func points(documents: [Int: [Int: Int]], datedTotals: [Int: Int], names: [Int: String],
                              range: ClosedRange<Int>, byDecade: Bool, isShare: Bool) -> [PersonTrajectoryPoint] {
        let years = byDecade ? WholeDecades.covering(range) : range
        let totals = isShare ? summed(datedTotals, in: years, byDecade: byDecade) : [:]
        return documents.flatMap { rollupId, byYear in
            summed(byYear, in: years, byDecade: byDecade).compactMap { period, count -> PersonTrajectoryPoint? in
                var value = Double(count)
                if isShare {
                    guard let total = totals[period], total > 0 else { return nil }
                    value = min(1, value / Double(total))
                }
                return PersonTrajectoryPoint(rollupId: rollupId, name: names[rollupId] ?? "", year: period, value: value)
            }
        }
        .sorted { $0.rollupId != $1.rollupId ? $0.rollupId < $1.rollupId : $0.year < $1.year }
    }

    /// Yearly counts inside `range`, summed by the period a chart draws: the year itself, or its decade's first year.
    private static func summed(_ byYear: [Int: Int], in range: ClosedRange<Int>, byDecade: Bool) -> [Int: Int] {
        byYear.reduce(into: [:]) { periods, entry in
            guard range.contains(entry.key) else { return }
            periods[byDecade ? entry.key / 10 * 10 : entry.key, default: 0] += entry.value
        }
    }

    /// The line through one person's points: at zero in a year when a volume that tags people has a dated document and
    /// none names the person, and broken where no such volume has one (`ChartLine`).
    ///
    /// - Parameters:
    ///   - points: The person's points, from ``points(documents:datedTotals:names:range:byDecade:isShare:)``.
    ///   - taggedYears: The years with a dated document in a volume that tags people
    ///     (`PersonMentionStore.datedYearsInTaggedVolumes`).
    ///   - range: The chart's years.
    ///   - byDecade: Whether a point stands for a decade.
    /// - Returns: The line, whose counted points are `points`.
    public static func line(through points: [PersonTrajectoryPoint], taggedYears: Set<Int>, range: ClosedRange<Int>,
                            byDecade: Bool) -> [ChartLinePoint<Double>] {
        let years = byDecade ? WholeDecades.covering(range) : range
        return ChartLine.points(
            counted: Dictionary(points.map { ($0.year, $0.value) }, uniquingKeysWith: { first, _ in first }),
            held: taggedYears.filter(years.contains).map { byDecade ? $0 / 10 * 10 : $0 },
            step: byDecade ? 10 : 1)
    }

    /// The source years a plotted trajectory period aggregates: the year itself, or all ten of its decade.
    ///
    /// In **By Decade** mode ``points(documents:datedTotals:names:range:byDecade:isShare:)`` keys a point by the
    /// decade's start, while the per-person dictionaries stay keyed by single year. An exporter that looks those up by the
    /// decade start alone prints the first year's numbers beside a whole-decade plotted value — a
    /// file whose own columns contradict each other.
    ///
    /// - Parameters:
    ///   - period: The plotted point's period key (a year, or a decade's start year).
    ///   - byDecade: Whether the chart is bucketing by decade.
    /// - Returns: Every source year that period aggregates, ascending.
    public static func sourceYears(forPeriod period: Int, byDecade: Bool) -> [Int] {
        byDecade ? Array(period...(period + 9)) : [period]
    }
}

// MARK: - The volumes that tag people

/// When FRUS's editors came to tag the people a volume names, which is all that Person Analytics can count.
///
/// Measured on 2026-12-22 with an index of the whole series, by the years each volume covers: 246 of the 251 volumes from
/// 1952 on tag people, and 42 of the 302 before. So a person of the years before is missing from these charts or
/// undercounted: Cordell Hull, Secretary of State for nearly twelve years, ranks 285th over the whole series.
///
/// Version history:
///   1.0 — 2026-12-23 (L176, the owner's answer 838): initial implementation
public enum PersonTagging {

    /// The first year from which nearly every volume tags the people it names.
    public static let commonFrom = 1952

    /// Whether `years` reach back to volumes few of which tag people, which every chart of people then says.
    public static func isSparse(in years: ClosedRange<Int>) -> Bool { years.lowerBound < commonFrom }
}

// MARK: - PersonRelationshipPoint

/// One plotted point in the two-person relationship-dynamics chart (CA-8): a year and the
/// number of documents co-mentioning both selected people.
///
/// Version history:
///   1.0 — CA-8 (analytics CA-track): initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): out of `PersonAnalyticsView.swift`, a SwiftUI file, into
///          FRUSCoreKit, public and `Sendable`
public struct PersonRelationshipPoint: Identifiable, Equatable, Sendable {
    /// The coverage year (or decade, when bucketed).
    public let year: Int
    /// Distinct dated documents co-mentioning both people in `year`.
    public let coMentions: Int

    public var id: Int { year }
}

/// Pure transforms for the two-person relationship-dynamics chart, factored out for unit
/// testing without a SwiftUI host or a live database (CA-8).
///
/// Version history:
///   1.0 — CA-8 (analytics CA-track): initial implementation
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24b): out of `PersonAnalyticsView.swift`, a SwiftUI file, into
///          FRUSCoreKit, public
///   1.2 — 2026-12-23 (L176, the owner's answer 838): ``points(timeline:range:byDecade:)`` sums a decade whole, as the
///          lines above the chart do; `bucketByDecade(_:)`, which summed points already cut to the years chosen, is gone
public enum PersonRelationshipMath {

    /// Flattens a `year → co-mention count` map into chart points inside `range`, sorted by
    /// year. Years outside `range` are dropped so the chart matches the year-range bar.
    ///
    /// By decade, a point is every decade that `range` touches, counted whole (`WholeDecades`): the counts of its ten
    /// years added up, which is right for counts, unlike a share.
    public static func points(timeline: [Int: Int], range: ClosedRange<Int>,
                              byDecade: Bool = false) -> [PersonRelationshipPoint] {
        let years = byDecade ? WholeDecades.covering(range) : range
        return timeline.reduce(into: [Int: Int]()) { periods, entry in
            guard years.contains(entry.key) else { return }
            periods[byDecade ? entry.key / 10 * 10 : entry.key, default: 0] += entry.value
        }
        .map { PersonRelationshipPoint(year: $0.key, coMentions: $0.value) }
        .sorted { $0.year < $1.year }
    }
}
