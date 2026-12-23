// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SeriesChartKind

/// Which kind of x-axis a Series-analytics time-series chart carries, and hence
/// which fixed default x-domain and upper clamp it should use.
///
/// The three "About the Series" dashboards plot two different x semantics:
///
///   - **`.coverage`** — the x value is a document *coverage* year or decade (the
///     year a volume documents, not the year it was printed). Coverage data stops
///     around 1990 because the series has not yet declassified past it, so a
///     coverage axis should never extend past 1993 no matter how wide the user's
///     range is: default domain `1861...1993`.
///   - **`.production`** — the x value is a *print/publication* year, which runs
///     right up to the present as new volumes ship: default domain `1861...2026`.
///
/// The shared `1861` floor is the series' start year; it deliberately excludes the
/// pre-1861 retrospective-compilation outliers (e.g. a stray 1740s coverage decade)
/// that would otherwise cram the real data into a sliver of the plot width.
///
/// Version history:
///   1.0 — Analytics SA (series x-axis bounds): initial implementation
///   1.1 — Session 3 / #236: shared `yearAxisFormat` (grouping-free integer years),
///          consolidated here from the four dashboards' per-file copies
///   1.2 — 2026-11-12 (FRUS Explorer Light, S24b): moved into FRUSCoreKit with
///          `effectiveDomain(userStart:userEnd:kind:)`, public
public enum SeriesChartKind: Sendable {
    /// The x value is a document coverage year/decade (clamps at 1993).
    case coverage
    /// The x value is a print/publication year (runs to 2026).
    case production

    /// The lower bound shared by both kinds — the FRUS series' start year.
    public static let floorYear = 1861

    /// The upper bound a coverage axis is clamped to: there is no coverage data
    /// past roughly 1990, so the axis stops at 1993 even when the user range runs
    /// to the present.
    public static let coverageCeilingYear = 1993

    /// The upper bound a production axis extends to — effectively "the present"
    /// for publication years.
    public static let productionCeilingYear = 2026

    /// This kind's fixed default x-domain (before any user range is applied):
    /// `1861...1993` for coverage, `1861...2026` for production.
    public var defaultDomain: ClosedRange<Int> {
        switch self {
        case .coverage:   return Self.floorYear...Self.coverageCeilingYear
        case .production: return Self.floorYear...Self.productionCeilingYear
        }
    }

    /// Format style for integer year/decade axis labels that suppresses comma
    /// grouping — years should display as `1950`, not `1,950`. Shared by all four
    /// "About the Series" dashboards (previously a `private static let` in each).
    public static let yearAxisFormat = IntegerFormatStyle<Int>.number.grouping(.never)
}

// MARK: - Effective domain

/// The x-axis domain a chart should actually use, given the user's editable
/// start/end year range and the chart's kind.
///
/// - For `.production`, the user range passes through unchanged
///   (`userStart...userEnd`).
/// - For `.coverage`, the end is clamped to `SeriesChartKind.coverageCeilingYear`
///   (1993) so a coverage chart never wastes width on the empty 1994–2026 tail even
///   when the user's range (e.g. SA-1's default `1861...2026`) runs past it.
///
/// The bounds are guarded so a caller that somehow supplies `userStart > userEnd`
/// still gets a valid non-empty single-year range rather than a crash.
///
/// - Parameters:
///   - userStart: The user's chosen start year.
///   - userEnd: The user's chosen end year.
///   - kind: Whether the chart's x-axis is coverage- or production-valued.
/// - Returns: The `ClosedRange<Int>` to feed to `.chartXScale(domain:)` and to
///   filter the plotted data against.
public func effectiveDomain(
    userStart: Int,
    userEnd: Int,
    kind: SeriesChartKind
) -> ClosedRange<Int> {
    // Guard against an inverted range: collapse to a single valid year.
    let lower = min(userStart, userEnd)
    var upper = max(userStart, userEnd)
    if kind == .coverage {
        upper = min(upper, SeriesChartKind.coverageCeilingYear)
    }
    // After clamping the coverage ceiling, `upper` could fall below `lower`
    // (e.g. userStart 2000, kind .coverage → upper 1993 < 2000). Keep it valid.
    return min(lower, upper)...max(lower, upper)
}

// MARK: - SeriesDecades

/// The decades that a chart draws for the years chosen, and the x-axis they stand on.
///
/// A decade stands at its first year, and these charts drew one only where that year was among those chosen. *Regional
/// emphasis over time* opens on 1861–1993, so the 1860s' 19 volumes were in neither the chart, its table nor its files;
/// 1933–1945 drew the 1940s alone, and 1961–1963 drew nothing. Every decade that the years touch is drawn now, and whole, as
/// in Corpus and Person Analytics (``WholeDecades``).
///
/// **One decade is drawn as a bar.** An area is as wide as the distance between its first point and its last, so a chart of
/// one decade was blank: an axis and a legend, under 97 of the 107 subseries in the chart of regions.
///
/// Version history:
///   1.0 — 2026-12-23: row L176 (the owner's answer 866)
public struct SeriesDecades: Equatable, Sendable {

    /// The years chosen.
    public let years: ClosedRange<Int>
    /// The first year of each decade drawn, in order.
    public let drawn: [Int]

    /// - Parameters:
    ///   - drawn: The decades of the chart's rows, in any order and as often as they come.
    ///   - years: The years chosen.
    public init(_ drawn: some Sequence<Int>, for years: ClosedRange<Int>) {
        self.years = years
        self.drawn = Set(drawn).sorted()
    }

    /// Whether the chart has one decade alone, which it draws as a bar.
    public var isOne: Bool { drawn.count == 1 }

    /// The x-axis of an area: the years chosen, begun early enough for the first decade's mark. For the one bar, the decade
    /// with half of one on each side of its first year, where the bar stands.
    public var axis: ClosedRange<Int> {
        guard let first = drawn.first, let last = drawn.last else { return years }
        return isOne ? WholeDecades.axis(for: first...first) : min(years.lowerBound, first)...max(years.upperBound, last)
    }

    /// The x-axis of a chart whose every decade is a bar, with room for half of one at each end.
    public var barAxis: ClosedRange<Int> { isOne ? axis : WholeDecades.axis(for: axis) }

    /// Whether a decade drawn holds years outside those chosen, of the years that the series covers. The 1860s hold 1860, and
    /// the 1990s 1994 to 1999, and no volume covers those.
    public var holdYearsOutside: Bool {
        guard let first = drawn.first, let last = drawn.last else { return false }
        return max(first, SeriesChartKind.floorYear) < years.lowerBound
            || min(last + 9, SeriesChartKind.coverageCeilingYear) > years.upperBound
    }
}

// MARK: - LastDecade

/// The last decade that a chart of shares draws, and how many volumes it rests on.
///
/// Every decade of such a chart totals 100%, so a decade with one volume looks as sure as one with a hundred. The 1990s have
/// one, *START I, 1989–1991*, since a volume counts by the years in its title (row L176), and *Regional emphasis over time*
/// climbs there from a third to 100% Europe. So a line under the chart, and in what it saves, gives the number until the
/// decade has five (the owner's answer 865).
///
/// **"So far" is true of the series' newest decade alone,** which the Office of the Historian is still publishing. A scope
/// can end in the 1870s: 69 of the 107 subseries end in a decade with fewer than five volumes, and one of the 69 in the
/// 1990s. "The 1870s have one volume so far" would be false of a series with 19 of them, so under a scope the line says
/// whose volumes it counts and leaves "so far" out. And a year range that ends the whole series' chart in an older decade
/// brings no line: the source notes' chart, cut at 1909, ends in a decade of 15 volumes, 4 of which have source notes.
///
/// Version history:
///   1.0 — 2026-12-23: row L176 (the owner's answer 865)
public struct LastDecade: Equatable, Sendable {

    /// Which volumes a chart counts.
    public enum Counting: Sendable {
        /// Every volume of the decade.
        case volumes
        /// The volumes with source notes. Those for 1906 and earlier print none.
        case volumesWithSourceNotes
    }

    /// The decade's first year.
    public let decade: Int
    /// How many volumes count in it, in the scope where there is one.
    public let volumes: Int
    /// Which volumes those are.
    public let counting: Counting
    /// Whether the data end here too. Where they go on, the years chosen are why the chart doesn't.
    public let isNewest: Bool

    /// How many volumes a decade has when its shares need no line.
    public static let enoughVolumes = 5

    /// - Parameters:
    ///   - decade: The decade's first year.
    ///   - volumes: How many volumes count in it.
    ///   - counting: Which volumes those are.
    ///   - isNewest: Whether the data have no later decade.
    public init(decade: Int, volumes: Int, counting: Counting, isNewest: Bool) {
        self.decade = decade
        self.volumes = volumes
        self.counting = counting
        self.isNewest = isNewest
    }

    /// The line, or `nil` where the decade has enough volumes, or where none would be true.
    ///
    /// - Parameters:
    ///   - isScoped: Whether the chart counts a scope's volumes, not the whole series'.
    ///   - locale: The locale that writes the number, the reader's own unless a host passes one.
    public func note(isScoped: Bool, locale: Locale = .autoupdatingCurrent) -> String? {
        guard volumes < Self.enoughVolumes else { return nil }
        guard isScoped else {
            guard isNewest else { return nil }
            return sentence(
                one: String(localized: "series.lastDecade.one %@", defaultValue: "The %@s have one volume so far."),
                many: String(localized: "series.lastDecade.many %@ %@", defaultValue: "The %2$@s have %1$@ volumes so far."),
                locale: locale)
        }
        switch counting {
        case .volumes:
            return sentence(
                one: String(localized: "series.lastDecade.scoped.one %@", defaultValue: "In this scope, the %@s have one volume."),
                many: String(localized: "series.lastDecade.scoped.many %@ %@", defaultValue: "In this scope, the %2$@s have %1$@ volumes."),
                locale: locale)
        case .volumesWithSourceNotes:
            return sentence(
                one: String(localized: "series.lastDecade.scoped.notes.one %@",
                            defaultValue: "In this scope, the %@s have one volume with source notes."),
                many: String(localized: "series.lastDecade.scoped.notes.many %@ %@",
                             defaultValue: "In this scope, the %2$@s have %1$@ volumes with source notes."),
                locale: locale)
        }
    }

    /// The form for the count. `one` takes the decade alone, and `many` the count and then the decade.
    private func sentence(one: String, many: String, locale: Locale) -> String {
        volumes == 1 ? String(format: one, String(decade))
            : CountCopy.phrase(volumes, one: many, many: many, then: [String(decade)], locale: locale)
    }
}
