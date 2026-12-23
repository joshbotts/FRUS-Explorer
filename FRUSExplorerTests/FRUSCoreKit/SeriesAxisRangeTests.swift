// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - SeriesAxisRangeTests

/// Tests for the Series-dashboard x-axis bounds fix (Analytics SA, x-axis
/// bounds): the shared `SeriesChartKind` default domains and `effectiveDomain`
/// coverage-clamp rule, plus the per-model year-range data filters on
/// `SeriesProductionData`, `SeriesGeographyData`, and `SourceProvenanceData`.
///
/// These assert pure values only — no SwiftUI view is instantiated.
///
/// Version history:
///   1.0 — Analytics SA (x-axis bounds): initial implementation
struct SeriesAxisRangeTests {

    // MARK: - Default domains

    @Test("Coverage default domain is 1861…1993; production is 1861…2026")
    func defaultDomains() {
        #expect(SeriesChartKind.coverage.defaultDomain == 1861...1993)
        #expect(SeriesChartKind.production.defaultDomain == 1861...2026)
        #expect(SeriesChartKind.floorYear == 1861)
        #expect(SeriesChartKind.coverageCeilingYear == 1993)
        #expect(SeriesChartKind.productionCeilingYear == 2026)
    }

    // MARK: - effectiveDomain

    @Test("effectiveDomain: production passes the user range through unchanged")
    func productionPassThrough() {
        #expect(effectiveDomain(userStart: 1861, userEnd: 2026, kind: .production) == 1861...2026)
        #expect(effectiveDomain(userStart: 1900, userEnd: 1980, kind: .production) == 1900...1980)
    }

    @Test("effectiveDomain: coverage clamps the end to 1993 even when the user range runs to 2026")
    func coverageClampsEnd() {
        // The core rule: a coverage chart never extends past 1993, so SA-1's
        // 1861…2026 default collapses to 1861…1993 for its coverage charts.
        #expect(effectiveDomain(userStart: 1861, userEnd: 2026, kind: .coverage) == 1861...1993)
        // A user end already below the ceiling is untouched.
        #expect(effectiveDomain(userStart: 1900, userEnd: 1950, kind: .coverage) == 1900...1950)
        // A user end exactly at the ceiling is untouched.
        #expect(effectiveDomain(userStart: 1861, userEnd: 1993, kind: .coverage) == 1861...1993)
    }

    @Test("effectiveDomain: coverage start above the ceiling still yields a valid non-empty range")
    func coverageStartAboveCeiling() {
        // userStart 2000, coverage → the end clamps to 1993 below the start; the
        // guard must reorder into a valid non-empty range rather than crash.
        let domain = effectiveDomain(userStart: 2000, userEnd: 2026, kind: .coverage)
        #expect(domain.lowerBound <= domain.upperBound)
        #expect(domain == 1993...2000)
    }

    @Test("effectiveDomain: an inverted user range is guarded into a valid range")
    func invertedRangeGuarded() {
        let domain = effectiveDomain(userStart: 1990, userEnd: 1900, kind: .production)
        #expect(domain == 1900...1990)
    }

    // MARK: - SeriesProductionData filters

    /// A production-data fixture spanning coverage 1850…1980 and print 1900…2020.
    private func productionData() -> SeriesProductionData {
        SeriesProductionData(entries: [
            // Coverage-end 1850 (below 1861 floor), print 1900.
            prodEntry(id: "a", earliest: "1840", latest: "1850", pub: "1900"),
            // Coverage-end 1900, print 1930.
            prodEntry(id: "b", earliest: "1890", latest: "1900", pub: "1930"),
            // Coverage-end 1970, print 1995.
            prodEntry(id: "c", earliest: "1960", latest: "1970", pub: "1995"),
            // Coverage-end 1980, print 2020 (past coverage ceiling on print).
            prodEntry(id: "d", earliest: "1975", latest: "1980", pub: "2020"),
        ])
    }

    private func prodEntry(id: String, earliest: String?, latest: String?, pub: String?) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: id, filename: "\(id).xml", subseries: "s", title: "T\(id)",
            dateRange: DateRange(earliest: earliest, latest: latest),
            publicationDate: pub, status: .published, editors: [], generalEditor: nil,
            sizeBytes: 0, tags: []
        )
    }

    @Test("SeriesProductionData.lagPoints(in:) keeps only publication (print) years in range")
    func lagPointsFilter() {
        let data = productionData()
        // The lag chart now uses the production domain and filters by print year.
        // Print years are a→1900, b→1930, c→1995, d→2020.
        // 1861…1993 keeps only the volumes printed in-range (a, b); c (1995) and
        // d (2020) print past the ceiling.
        let clipped = data.lagPoints(in: 1861...1993)
        #expect(Set(clipped.map(\.volumeId)) == ["a", "b"])
        // The full production default keeps every print year (1900…2020).
        let full = data.lagPoints(in: 1861...2026)
        #expect(Set(full.map(\.volumeId)) == ["a", "b", "c", "d"])
        // Narrowed to 1861…1920: only the 1900 print-year point (a).
        let narrow = data.lagPoints(in: 1861...1920)
        #expect(narrow.map(\.volumeId) == ["a"])
    }

    @Test("SeriesProductionData print-year filters key off the print year, not coverage")
    func printYearFilters() {
        let data = productionData()
        // Production default 1861…2026 keeps every print year (1900..2020).
        let byEra = data.volumesPerPrintYearByEra(in: 1861...2026)
        #expect(byEra.map(\.printYear).sorted() == [1900, 1930, 1995, 2020])
        // Narrowed to 1861…1993 drops the 1995 and 2020 print years.
        let narrow = data.volumesPerPrintYearByEra(in: 1861...1993)
        #expect(narrow.map(\.printYear).sorted() == [1900, 1930])
        // Cumulative filter behaves the same on print year.
        let cumNarrow = data.cumulativeByPrintYear(in: 1861...1993)
        #expect(cumNarrow.map(\.printYear).sorted() == [1900, 1930])
    }

    // MARK: - SeriesGeographyData decade filter

    @Test("SeriesGeographyData.regionShareByDecade(in:) drops out-of-range decades (incl. pre-1861 outlier)")
    func geographyDecadeFilter() {
        // Two volumes: one covering the 1740s (a retrospective outlier), one the
        // 1940s. Both carry a single europe place tag.
        let regions = ["fr": GeographicRegion.europe]
        let entries = [
            geoEntry(id: "old", earliest: "1740", latest: "1749", tags: ["fr"]),
            geoEntry(id: "mid", earliest: "1940", latest: "1949", tags: ["fr"]),
        ]
        let data = SeriesGeographyData(entries: entries, placeRegions: regions)
        // Unfiltered, the raw derivation includes the stray 1740 decade.
        #expect(Set(data.regionShareByDecade.map(\.decade)).contains(1740))
        // Filtered to the coverage default, the 1740 outlier is gone.
        let filtered = data.regionShareByDecade(in: 1861...1993)
        #expect(!filtered.map(\.decade).contains(1740))
        #expect(filtered.map(\.decade).contains(1940))
    }

    private func geoEntry(id: String, earliest: String?, latest: String?, tags: [String]) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: id, filename: "\(id).xml", subseries: "s", title: "T\(id)",
            dateRange: DateRange(earliest: earliest, latest: latest),
            publicationDate: "2000", status: .published, editors: [], generalEditor: nil,
            sizeBytes: 0, tags: tags
        )
    }

    // MARK: - SourceProvenanceData decade filters

    @Test("SourceProvenanceData decade filters keep only decades within the range")
    func provenanceDecadeFilters() {
        let index = SourceProvenanceIndex(
            schemaVersion: 1, generated: "2026-07-04",
            totalSourceNotes: 320, volumesCovered: 9,
            categories: SourceProvenanceCategory.ordered.map(\.rawValue),
            byDecade: [
                DecadeProvenance(decade: 1910, totalNotes: 200, volumeCount: 4,
                                 counts: ["centralDecimalFile": 200]),
                DecadeProvenance(decade: 1950, totalNotes: 80, volumeCount: 3,
                                 counts: ["lotFile": 80]),
                DecadeProvenance(decade: 1970, totalNotes: 40, volumeCount: 2,
                                 counts: ["presidentialLibrary": 40]),
            ]
        )
        let data = SourceProvenanceData(index: index)
        // Full coverage default keeps all three decades.
        #expect(Set(data.notesByDecade(in: 1861...1993).map(\.decade)) == [1910, 1950, 1970])
        #expect(Set(data.shareByDecade(in: 1861...1993).map(\.decade)) == [1910, 1950, 1970])
        // Narrowed to 1900…1955 keeps only 1910 and 1950.
        #expect(Set(data.notesByDecade(in: 1900...1955).map(\.decade)) == [1910, 1950])
        #expect(Set(data.shareByDecade(in: 1900...1955).map(\.decade)) == [1910, 1950])
    }
}

// MARK: - SeriesDecadesTests

/// The decades that three charts of *About the Series* draw for the years chosen (row L176, the owner's answer 866).
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("SeriesDecades")
struct SeriesDecadesTests {

    /// What the charts drew was decided by a decade's first year alone, so a page that opened on 1861–1993 had no 1860s.
    @Test("bundled volumes: the page's opening years draw every decade the series has, the 1860s' 19 volumes among them")
    func theOpeningYears() throws {
        let (geography, provenance) = try shippedSeriesByDecade()
        let years = SeriesChartKind.floorYear...SeriesChartKind.coverageCeilingYear
        let drawn = SeriesDecades(geography.regionShareByDecade(in: years).map(\.decade), for: years)
        #expect(drawn.drawn == geography.volumesByDecade.keys.sorted() && drawn.drawn.first == 1860)
        #expect(geography.volumesByDecade[1860] == 19)
        #expect(!drawn.holdYearsOutside, "no volume covers 1860, or a year after 1993, so the page opens with no line")
        #expect(drawn.axis == 1860...1993)
        #expect(provenance.shareByDecade(in: years).first?.decade == 1900)
        #expect(!SeriesDecades(provenance.notesByDecade(in: years).map(\.decade), for: years).holdYearsOutside)
    }

    @Test("bundled volumes: a reader's own years draw each decade they touch, whole, in all three charts",
          arguments: [(1933...1945, [1930, 1940]), (1961...1963, [1960]), (1953...1961, [1950, 1960]), (1940...1949, [1940]),
                      (1985...1993, [1980, 1990])])
    func aReadersYears(_ years: ClosedRange<Int>, _ decades: [Int]) throws {
        let (geography, provenance) = try shippedSeriesByDecade()
        let regions = geography.regionShareByDecade(in: years), notes = provenance.notesByDecade(in: years)
        #expect(Set(regions.map(\.decade)).sorted() == decades)
        #expect(Set(provenance.shareByDecade(in: years).map(\.decade)).sorted() == decades)
        #expect(Set(provenance.shareByDecade(in: years, excluding: [.lotFile]).map(\.decade)).sorted() == decades)
        #expect(notes.map(\.decade) == decades)
        // Whole: the rows are those the whole series' chart has for the decade.
        #expect(regions == geography.regionShareByDecade.filter { decades.contains($0.decade) })
        #expect(SeriesDecades(regions.map(\.decade), for: years).holdYearsOutside == (years != 1940...1949))
    }

    @Test("The line on whole decades is for years that a volume could cover: not 1860, and not 1994 to 1999")
    func yearsOutside() {
        #expect(SeriesDecades([1930, 1940], for: 1933...1949).holdYearsOutside)
        #expect(SeriesDecades([1930, 1940], for: 1930...1945).holdYearsOutside)
        #expect(!SeriesDecades([1930, 1940], for: 1930...1949).holdYearsOutside)
        #expect(!SeriesDecades([1860, 1870], for: 1861...1879).holdYearsOutside)
        #expect(!SeriesDecades([1980, 1990], for: 1980...1993).holdYearsOutside)
        // The source notes' chart begins in 1900, so years that begin in the 1890s cut nothing it draws.
        #expect(!SeriesDecades([1900, 1910], for: 1895...1919).holdYearsOutside)
        #expect(!SeriesDecades([Int](), for: 1861...1993).holdYearsOutside)
    }

    @Test("The axis begins early enough for the first decade's mark, and otherwise keeps to the years chosen")
    func axis() {
        #expect(SeriesDecades([1940, 1930], for: 1933...1945).axis == 1930...1945)
        #expect(SeriesDecades([1900, 1990], for: 1861...1993).axis == 1861...1993)
        #expect(SeriesDecades([Int](), for: 1861...1993).axis == 1861...1993)
    }

    @Test("One decade is a bar, on an axis of its own, and a chart of bars has room for half of one at each end")
    func oneDecade() {
        let one = SeriesDecades([1950, 1950], for: 1861...1993), two = SeriesDecades([1950, 1960], for: 1861...1993)
        #expect(one.isOne && one.axis == 1945...1955 && one.barAxis == 1945...1955)
        #expect(!two.isOne && two.axis == 1861...1993 && two.barAxis == 1855...1995)
        #expect(!SeriesDecades([Int](), for: 1861...1993).isOne)
    }

    /// An area of one decade is blank, and so was the chart of regions under all but two of the subseries.
    @Test("bundled volumes: under every subseries, a chart by decade has a decade to draw, and for most of them it's one")
    func everySubseriesDraws() throws {
        let entries = Dictionary(grouping: try testManifestEntries(), by: \.subseries)
        let (geography, _) = try shippedSeriesByDecade()
        var ones = 0
        for (name, volumes) in entries {
            let drawn = Set(volumes.compactMap(SeriesGeographyData.coverageDecade(for:)))
            let decades = SeriesDecades(drawn.filter { WholeDecades.covering(1861...1993).contains($0) }, for: 1861...1993)
            #expect(!decades.drawn.isEmpty && Set(decades.drawn).isSubset(of: geography.volumesByDecade.keys), "\(name)")
            ones += decades.isOne ? 1 : 0
        }
        #expect(ones > entries.count / 2, "\(ones) of \(entries.count)")
    }

    @Test("A stray decade before 1861 is still left out")
    func aStrayDecade() {
        #expect(!WholeDecades.covering(SeriesChartKind.floorYear...SeriesChartKind.coverageCeilingYear).contains(1740))
    }
}

/// The shipped volumes by decade: their regions, by the tags that ship, and their source notes.
private func shippedSeriesByDecade() throws -> (SeriesGeographyData, SourceProvenanceData) {
    let tags = try JSONDecoder().decode([TagTaxonomyEntry].self, from: Data(contentsOf: try #require(
        appBundledURL(forResource: "volume-tag-taxonomy", withExtension: "json"))))
    let regions = Dictionary(tags.filter { $0.category == "places" }
        .map { ($0.slug, GeographicRegion.from(subcategory: $0.subcategory)) }, uniquingKeysWith: { first, _ in first })
    let notes = try SourceProvenanceIndex(contentsOf: try #require(
        appBundledURL(forResource: "source-provenance-index", withExtension: "json")))
    return (SeriesGeographyData(entries: try testManifestEntries(), placeRegions: regions), SourceProvenanceData(index: notes))
}

// MARK: - LastDecadeTests

/// The line under a chart of shares whose last decade has fewer than five volumes (row L176, the owner's answer 865).
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("LastDecade")
struct LastDecadeTests {

    private static let english = Locale(identifier: "en_US")

    private static func line(_ volumes: Int, in decade: Int = 1990, counting: LastDecade.Counting = .volumes,
                             isNewest: Bool = true, isScoped: Bool = false) -> String? {
        LastDecade(decade: decade, volumes: volumes, counting: counting, isNewest: isNewest)
            .note(isScoped: isScoped, locale: english)
    }

    @Test("The whole series: a line at one volume and at four, and none at five", arguments: [LastDecade.Counting.volumes,
                                                                                            .volumesWithSourceNotes])
    func wholeSeries(_ counting: LastDecade.Counting) {
        #expect(Self.line(1, counting: counting) == "The 1990s have one volume so far.")
        #expect(Self.line(2, counting: counting) == "The 1990s have 2 volumes so far.")
        #expect(Self.line(4, counting: counting) == "The 1990s have 4 volumes so far.")
        #expect(Self.line(5, counting: counting) == nil)
        #expect(Self.line(1_200, counting: counting) == nil)
    }

    /// More volumes are to come for the series' newest decade. Those of the 1870s are all published, and there are 19.
    @Test("Under a scope the line says whose volumes it counts, and leaves “so far” out")
    func aScope() {
        #expect(Self.line(1, in: 1870, isScoped: true) == "In this scope, the 1870s have one volume.")
        #expect(Self.line(4, in: 1870, isScoped: true) == "In this scope, the 1870s have 4 volumes.")
        #expect(Self.line(5, in: 1870, isScoped: true) == nil)
        #expect(Self.line(1, in: 1910, counting: .volumesWithSourceNotes, isScoped: true)
                == "In this scope, the 1910s have one volume with source notes.")
        #expect(Self.line(4, in: 1900, counting: .volumesWithSourceNotes, isScoped: true)
                == "In this scope, the 1900s have 4 volumes with source notes.")
        #expect(Self.line(5, in: 1900, counting: .volumesWithSourceNotes, isScoped: true) == nil)
        // The years chosen can end a scope's chart too, and the line is as true of the decade they end it in.
        #expect(Self.line(1, in: 1870, isNewest: false, isScoped: true) == "In this scope, the 1870s have one volume.")
    }

    @Test("The whole series' chart has no line where the years chosen end it before the newest decade")
    func yearsThatEndTheChart() {
        #expect(Self.line(4, in: 1900, isNewest: false) == nil)
    }

    // MARK: The shipped volumes

    /// The volumes that ship, and the regions of the tags that ship.
    private static func shipped() throws -> (entries: [VolumeManifestEntry], regions: [String: GeographicRegion],
                                             notes: SourceProvenanceIndex) {
        let tags = try JSONDecoder().decode([TagTaxonomyEntry].self, from: Data(contentsOf: try #require(
            appBundledURL(forResource: "volume-tag-taxonomy", withExtension: "json"))))
        return (try testManifestEntries(),
                Dictionary(tags.filter { $0.category == "places" }
                    .map { ($0.slug, GeographicRegion.from(subcategory: $0.subcategory)) }, uniquingKeysWith: { first, _ in first }),
                try SourceProvenanceIndex(contentsOf: try #require(
                    appBundledURL(forResource: "source-provenance-index", withExtension: "json"))))
    }

    @Test("bundled volumes: the whole series' two charts end on the 1990s, and say that they have one volume so far")
    func theWholeSeries() throws {
        let (entries, regions, notes) = try Self.shipped()
        let geography = SeriesGeographyData(entries: entries, placeRegions: regions)
        let provenance = SourceProvenanceData(index: notes)
        #expect(geography.volumesByDecade.values.reduce(0, +) == entries.count, "every volume has a decade")

        // Whatever years are chosen, a line that says "so far" is about the newest decade, and gives its volumes.
        for end in 1861...SeriesChartKind.coverageCeilingYear {
            for last in [geography.lastDecade(in: 1861...end), provenance.lastDecade(in: 1861...end)] {
                guard let last, let line = last.note(isScoped: false, locale: Self.english) else { continue }
                #expect(end >= 1990 && last.decade == 1990 && last.volumes == geography.volumesByDecade[1990], "\(end): \(line)")
            }
        }
        // As the pages open. When a second volume of the 1990s ships, this reads "2 volumes".
        #expect(geography.lastDecade(in: 1861...1993)?.note(isScoped: false, locale: Self.english)
                == "The 1990s have one volume so far.")
        #expect(provenance.lastDecade(in: 1861...1993)?.note(isScoped: false, locale: Self.english)
                == "The 1990s have one volume so far.")
        // Cut at 1909, the source notes' chart ends in the 1900s, where 4 of the 15 volumes have source notes.
        let cut = try #require(provenance.lastDecade(in: 1861...1909))
        #expect(cut.volumes < LastDecade.enoughVolumes && cut.volumes < geography.volumesByDecade[1900] ?? 0)
        #expect(cut.note(isScoped: false, locale: Self.english) == nil)
    }

    /// Every subseries, each number counted here from the volumes themselves.
    @Test("bundled volumes: under every subseries, both charts name their last decade and its volumes in the subseries")
    func everySubseries() throws {
        let (entries, regions, notes) = try Self.shipped()
        let withNotes = Set(try #require(notes.byVolume).filter { $0.totalNotes > 0 }.map(\.volumeId))
        var lines = (regions: 0, notes: 0)
        for (name, volumes) in Dictionary(grouping: entries, by: \.subseries) {
            func expected(_ last: LastDecade?, of counted: [VolumeManifestEntry], with source: String) -> String? {
                guard let last else { return nil }
                let inDecade = counted.count { SeriesGeographyData.coverageDecade(for: $0) == last.decade }
                #expect(last.volumes == inDecade, "\(name), the \(last.decade)s")
                guard inDecade < 5 else { return nil }
                return "In this scope, the \(last.decade)s have \(inDecade == 1 ? "one volume" : "\(inDecade) volumes")\(source)."
            }
            let region = SeriesGeographyData(entries: volumes, placeRegions: regions).lastDecade(in: 1861...1993)
            let regionLine = region?.note(isScoped: true, locale: Self.english)
            #expect(regionLine == expected(region, of: volumes, with: ""), "\(name)")
            let note = SourceProvenanceData(index: notes, scopeVolumeIds: Set(volumes.map(\.volumeId)))
                .lastDecade(in: 1861...1993)
            let noteLine = note?.note(isScoped: true, locale: Self.english)
            #expect(noteLine == expected(note, of: volumes.filter { withNotes.contains($0.volumeId) }, with: " with source notes"),
                    "\(name)")
            lines.regions += regionLine == nil ? 0 : 1
            lines.notes += noteLine == nil ? 0 : 1
        }
        #expect(lines.regions > 20 && lines.notes > 10, "\(lines)")
    }
}
