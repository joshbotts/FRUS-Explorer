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
/// - `percentOfDocuments`: that count in a year or a decade as a share of its dated documents in the
///   volumes whose editors tagged people, which are the ones that could name anyone (row L206, the
///   owner's answer 954). Both sides count documents with a date of their own
///   (`PersonMentionStore.mentioningDocumentTrajectories` / `datedDocumentsInTaggedVolumesByYear`), so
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
///          `line(through:taggedYears:range:byDecade:)` brings a line to zero, or breaks it, between a person's years
///   1.3 — 2026-12-29 (row L206, the owner's answers 954 and 960): a share is of the dated documents in volumes whose
///          editors tagged people, and a year or a decade with fewer than 15 of them has none
///          (``PersonTagging/leastForAShare``). ``periods(documents:datedTotals:range:byDecade:isShare:)`` works out both
///          sides once, for the chart and for the saved table, whose rows took `sourceYears(forPeriod:byDecade:)`.
///          ``line(through:datedTotals:range:byDecade:isShare:)`` takes those documents by year in place of the years
///          alone, so that a line breaks where a share is left out; and ``leavesOutShares(documents:datedTotals:range:byDecade:)``
///   1.4 — 2026-12-30 (row L194): ``rankingLabels(_:volumes:)``
public enum PersonAnalyticsMath {

    /// The names on the ranking's axis, by each person's number as a string, which is what its bars are keyed by. Two people
    /// of one name are told apart by the volume that most documents name each by (row L194, the owner's answer 1022): *Fish,
    /// Hamilton · 1977–1980, vol. XI, pt. 1*. It was their numbers, which mean nothing outside the app.
    ///
    /// - Parameters:
    ///   - ranking: The people ranked.
    ///   - volumes: The volume of each of those who share a name, by number, as the axis names it. Until it's read, their
    ///     numbers stand in for it.
    /// - Returns: The names, no two alike.
    public static func rankingLabels(_ ranking: [PersonMentionRanking], volumes: [Int: String]) -> [String: String] {
        disambiguatedRankingLabels(ranking.map {
            (id: String($0.rollupId), name: $0.canonicalName, shortSuffix: volumes[$0.rollupId] ?? String($0.rollupId))
        })
    }

    /// One person's periods, in order of time: each year or decade that names them, with both sides of its share and what
    /// the chart draws. A row of the saved table, and a point of the chart where there is something to draw.
    ///
    /// By decade, both sides of a share are the decade's: its documents that name the person over its dated documents in
    /// volumes that tag people. Until row L176 (the owner's answer 838) it was the average of the yearly shares over the
    /// years that named the person, so one named in a single year of a decade drew that year's share for the whole of it:
    /// Gorbachev stood at 23.8% of the 1980s, where 762 of the decade's 6,212 dated documents name him, 12.3%.
    ///
    /// **A period with too few documents for a share keeps its row and draws nothing** (``PersonTagging/hasShare(of:)``).
    /// A share never passes 1, since every document that names someone is in a volume that tags people.
    ///
    /// Years outside `range` are dropped on both sides, so the chart matches the year-range bar without a re-query; by
    /// decade, the range is every decade it touches (`WholeDecades`). A document has one date, so it is in one year alone,
    /// and a decade's years add up without counting one twice.
    ///
    /// - Parameters:
    ///   - documents: The dated documents that name the person, by year.
    ///   - datedTotals: The dated documents in volumes whose editors tagged people, by year
    ///     (`PersonMentionStore.datedDocumentsInTaggedVolumesByYear`).
    ///   - range: The chart's years.
    ///   - byDecade: Whether a period is a decade, known by its first year.
    ///   - isShare: Whether the chart draws shares.
    /// - Returns: The periods. `datedTotal` is `nil` for one with no such document, and `plotted` for one with no share.
    public static func periods(documents: [Int: Int], datedTotals: [Int: Int], range: ClosedRange<Int>, byDecade: Bool,
                               isShare: Bool) -> [(period: Int, documents: Int, datedTotal: Int?, plotted: Double?)] {
        let years = byDecade ? WholeDecades.covering(range) : range
        let totals = summed(datedTotals, in: years, byDecade: byDecade)
        return summed(documents, in: years, byDecade: byDecade).sorted { $0.key < $1.key }.map { period, count in
            let total = totals[period]
            let share = total.flatMap { PersonTagging.hasShare(of: $0) ? min(1, Double(count) / Double($0)) : nil }
            return (period, count, total, isShare ? share : Double(count))
        }
    }

    /// The points the trajectory chart draws: for each person, each period that names them, with the documents that do or
    /// their share (``periods(documents:datedTotals:range:byDecade:isShare:)``). A period with no share has no point.
    ///
    /// - Parameters:
    ///   - documents: The dated documents that name each person, by rollup id and year
    ///     (`PersonMentionStore.mentioningDocumentTrajectories`).
    ///   - datedTotals: The dated documents in volumes whose editors tagged people, by year
    ///     (`PersonMentionStore.datedDocumentsInTaggedVolumesByYear`).
    ///   - names: Each person's display name, by rollup id.
    ///   - range: The chart's years.
    ///   - byDecade: Whether a point stands for a decade, by its first year.
    ///   - isShare: Whether a point is a share rather than a count.
    /// - Returns: The points, by person and then by period.
    public static func points(documents: [Int: [Int: Int]], datedTotals: [Int: Int], names: [Int: String],
                              range: ClosedRange<Int>, byDecade: Bool, isShare: Bool) -> [PersonTrajectoryPoint] {
        documents.sorted { $0.key < $1.key }.flatMap { rollupId, byYear in
            periods(documents: byYear, datedTotals: datedTotals, range: range, byDecade: byDecade, isShare: isShare)
                .compactMap { entry in
                    entry.plotted.map {
                        PersonTrajectoryPoint(rollupId: rollupId, name: names[rollupId] ?? "", year: entry.period, value: $0)
                    }
                }
        }
    }

    /// Whether anyone in the chart is named in a year, or a decade, with too few documents for a share. The chart then says
    /// that it has none, and where no one has any share at all it says so in the chart's place.
    ///
    /// - Parameters: As ``points(documents:datedTotals:names:range:byDecade:isShare:)``' own.
    public static func leavesOutShares(documents: [Int: [Int: Int]], datedTotals: [Int: Int], range: ClosedRange<Int>,
                                       byDecade: Bool) -> Bool {
        documents.values.contains {
            periods(documents: $0, datedTotals: datedTotals, range: range, byDecade: byDecade, isShare: true)
                .contains { $0.plotted == nil }
        }
    }

    /// What a chart of people comes to over some of its years taken together, for VoiceOver's stop there (``ChartStop``): the
    /// dated documents that name the person, or their share of those years' dated documents in volumes that tag people.
    ///
    /// - Parameters:
    ///   - documents: The dated documents that name the person, by year.
    ///   - datedTotals: The dated documents in volumes whose editors tagged people, by year.
    ///   - years: The years to take together.
    ///   - isShare: Whether to give the share, from 0 to 1, and not the count.
    /// - Returns: The count or the share, or `nil` where no document names the person, or too few are there for a share
    ///   (``PersonTagging/hasShare(of:)``).
    public static func together(documents: [Int: Int], datedTotals: [Int: Int], years: ClosedRange<Int>, isShare: Bool) -> Double? {
        func sum(_ byYear: [Int: Int]) -> Int { byYear.filter { years.contains($0.key) }.values.reduce(0, +) }
        let named = sum(documents)
        guard named > 0 else { return nil }
        guard isShare else { return Double(named) }
        let dated = sum(datedTotals)
        return PersonTagging.hasShare(of: dated) ? min(1, Double(named) / Double(dated)) : nil
    }

    /// Yearly counts inside `range`, summed by the period a chart draws: the year itself, or its decade's first year.
    private static func summed(_ byYear: [Int: Int], in range: ClosedRange<Int>, byDecade: Bool) -> [Int: Int] {
        byYear.reduce(into: [:]) { periods, entry in
            guard range.contains(entry.key) else { return }
            periods[byDecade ? entry.key / 10 * 10 : entry.key, default: 0] += entry.value
        }
    }

    /// The line through one person's points: at zero in a period when volumes that tag people have dated documents and none
    /// names the person, and broken where they have none, or, in a chart of shares, too few for one (`ChartLine`).
    ///
    /// - Parameters:
    ///   - points: The person's points, from ``points(documents:datedTotals:names:range:byDecade:isShare:)``.
    ///   - datedTotals: The documents those points were worked out with, by year. The line's periods come from them too, so
    ///     a line breaks wherever a share is left out.
    ///   - range: The chart's years.
    ///   - byDecade: Whether a point stands for a decade.
    ///   - isShare: Whether a point is a share rather than a count.
    /// - Returns: The line, whose counted points are `points`.
    public static func line(through points: [PersonTrajectoryPoint], datedTotals: [Int: Int], range: ClosedRange<Int>,
                            byDecade: Bool, isShare: Bool) -> [ChartLinePoint<Double>] {
        let years = byDecade ? WholeDecades.covering(range) : range
        let held = summed(datedTotals, in: years, byDecade: byDecade)
            .filter { isShare ? PersonTagging.hasShare(of: $0.value) : $0.value > 0 }
        return ChartLine.points(
            counted: Dictionary(points.map { ($0.year, $0.value) }, uniquingKeysWith: { first, _ in first }),
            held: held.keys, step: byDecade ? 10 : 1)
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
///   1.1 — 2026-12-29 (row L206, the owner's answer 960): ``leastForAShare``
public enum PersonTagging {

    /// The first year from which nearly every volume tags the people it names.
    public static let commonFrom = 1952

    /// Whether `years` reach back to volumes few of which tag people, which every chart of people then says.
    public static func isSparse(in years: ClosedRange<Int>) -> Bool { years.lowerBound < commonFrom }

    /// The fewest dated documents, in volumes whose editors tagged people, that a year's or a decade's share is worked out
    /// from (row L206, the owner's answer 960). The app says this number in six sentences, each with the number written
    /// in it, and `PersonTaggingTests` holds them to it.
    ///
    /// Eleven years before 1952 have only two to seven of them. Robert Lansing, whom more documents from before 1952 name
    /// than anyone else, would have his highest share in 1920, at 42.9%: 3 of that year's 7 documents. Any number from 14 to
    /// 42 leaves out the same years and decades of the whole series, measured on 2026-12-28: 50 of 51,154 shares by year,
    /// and the 1920s, with 13 documents. A low one is kinder to a scope of one small volume.
    public static let leastForAShare = 15

    /// Whether a period with `documents` of them has a share.
    public static func hasShare(of documents: Int) -> Bool { documents >= leastForAShare }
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
