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

// MARK: - SeriesGeographyDataTests

/// Pure derivation tests for `SeriesGeographyData` (Analytics SA-2): the
/// subcategory → region mapping, per-decade fractional attribution (a k-region
/// volume contributes 1/k to each; shares sum to ~1.0 per decade), region
/// overlap totals, top-country ranking with tie handling, zero-region exclusion,
/// and empty-input safety. No SwiftUI is instantiated.
///
/// Version history:
///   1.0 — Analytics SA-2: initial implementation
///   1.1 — 2026-12-23 (row L176, the owner's answer 839): what the page's introduction claims, over the shipped volumes
struct SeriesGeographyDataTests {

    // MARK: - Fixtures

    /// Builds a manifest entry with just the fields `SeriesGeographyData`
    /// reads (tags, and a date range that gives the volume its years, since its
    /// title and its subseries give none); all others are neutral.
    private func entry(
        id: String,
        earliest: String?,
        latest: String?,
        tags: [String]
    ) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: id,
            filename: "\(id).xml",
            subseries: "sideloaded",
            title: "Title \(id)",
            dateRange: DateRange(earliest: earliest, latest: latest),
            publicationDate: nil,
            status: .published,
            editors: [],
            generalEditor: nil,
            sizeBytes: 0,
            tags: tags
        )
    }

    /// A place-region map covering the fixtures' slugs.
    private let regions: [String: GeographicRegion] = [
        "france": .europe,
        "germany": .europe,
        "japan": .eastAsiaPacific,
        "china": .eastAsiaPacific,
        "iran": .nearEast,
        "brazil": .westernHemisphere,
        "kenya": .subSaharanAfrica,
        "india": .southCentralAsia,
        "greenland": .other,
    ]

    // MARK: - Region mapping

    @Test("GeographicRegion.from maps the six bureau slugs plus the .other fallback")
    func regionMapping() {
        #expect(GeographicRegion.from(subcategory: "europe") == .europe)
        #expect(GeographicRegion.from(subcategory: "near-east") == .nearEast)
        #expect(GeographicRegion.from(subcategory: "south-and-central-asia") == .southCentralAsia)
        #expect(GeographicRegion.from(subcategory: "east-asia-and-pacific") == .eastAsiaPacific)
        #expect(GeographicRegion.from(subcategory: "sub-saharan-africa") == .subSaharanAfrica)
        #expect(GeographicRegion.from(subcategory: "western-hemisphere") == .westernHemisphere)
        // Unknown / dependency / "other" all fall back.
        #expect(GeographicRegion.from(subcategory: "other") == .other)
        #expect(GeographicRegion.from(subcategory: "bermuda") == .other)
        #expect(GeographicRegion.from(subcategory: "") == .other)
        // Ordered + labelled.
        #expect(GeographicRegion.ordered == [
            .europe, .nearEast, .southCentralAsia, .eastAsiaPacific,
            .subSaharanAfrica, .westernHemisphere, .other,
        ])
        #expect(GeographicRegion.ordered.allSatisfy { !$0.displayName.isEmpty })
    }

    // MARK: - Coverage decade bucketing

    @Test("coverageDecade floors the middle year a volume covers to a decade")
    func decadeBucketing() {
        // 1946–1952 → midpoint 1949 → 1940s.
        #expect(SeriesGeographyData.coverageDecade(
            for: entry(id: "x", earliest: "1946", latest: "1952", tags: [])) == 1940)
        // 1950–1959 → midpoint 1954 → 1950s.
        #expect(SeriesGeographyData.coverageDecade(
            for: entry(id: "y", earliest: "1950", latest: "1959", tags: [])) == 1950)
        // Only one endpoint parses → stands in for both.
        #expect(SeriesGeographyData.coverageDecade(
            for: entry(id: "z", earliest: nil, latest: "1963", tags: [])) == 1960)
        // Neither parses → nil.
        #expect(SeriesGeographyData.coverageDecade(
            for: entry(id: "w", earliest: "n.d.", latest: "unknown", tags: [])) == nil)
    }

    // MARK: - Fractional attribution

    @Test("A two-region volume contributes 0.5 to each region")
    func twoRegionVolumeSplitsEvenly() {
        // One volume, 1946–1952 (1940s), touching Europe + East Asia.
        let data = SeriesGeographyData(
            entries: [entry(id: "a", earliest: "1946", latest: "1952", tags: ["france", "japan"])],
            placeRegions: regions
        )
        let byRegion = Dictionary(
            uniqueKeysWithValues: data.regionShareByDecade
                .filter { $0.decade == 1940 }
                .map { ($0.region, $0.share) }
        )
        #expect(byRegion[.europe] == 0.5)
        #expect(byRegion[.eastAsiaPacific] == 0.5)
        // Shares within the decade sum to ~1.0.
        let sum = data.regionShareByDecade.filter { $0.decade == 1940 }.reduce(0.0) { $0 + $1.share }
        #expect(abs(sum - 1.0) < 1e-9)
    }

    @Test("A single-region decade yields that region a 1.0 share")
    func singleRegionDecade() {
        let data = SeriesGeographyData(
            entries: [
                entry(id: "a", earliest: "1950", latest: "1955", tags: ["france"]),
                entry(id: "b", earliest: "1951", latest: "1956", tags: ["germany"]),
            ],
            placeRegions: regions
        )
        // Both volumes are Europe-only, in the 1950s → Europe share == 1.0.
        let europe = data.regionShareByDecade.first { $0.decade == 1950 && $0.region == .europe }
        #expect(europe?.share == 1.0)
        // No other region appears in that decade.
        #expect(data.regionShareByDecade.filter { $0.decade == 1950 }.count == 1)
    }

    @Test("Per-decade shares sum to ~1.0 across a mixed corpus")
    func perDecadeSharesSumToOne() {
        let data = SeriesGeographyData(
            entries: [
                entry(id: "a", earliest: "1946", latest: "1952", tags: ["france", "japan"]),   // 1940s
                entry(id: "b", earliest: "1947", latest: "1951", tags: ["iran"]),               // 1940s
                entry(id: "c", earliest: "1948", latest: "1950", tags: ["brazil", "kenya", "india"]), // 1940s, 3 regions
            ],
            placeRegions: regions
        )
        let sum = data.regionShareByDecade.filter { $0.decade == 1940 }.reduce(0.0) { $0 + $1.share }
        #expect(abs(sum - 1.0) < 1e-9)
        // The 3-region volume contributes 1/3 each; combined with the divisor of 3.
        let byRegion = Dictionary(
            uniqueKeysWithValues: data.regionShareByDecade
                .filter { $0.decade == 1940 }
                .map { ($0.region, $0.share) }
        )
        // Europe: (0.5) / 3.
        #expect(abs((byRegion[.europe] ?? 0) - (0.5 / 3.0)) < 1e-9)
        // Near East: (1.0) / 3.
        #expect(abs((byRegion[.nearEast] ?? 0) - (1.0 / 3.0)) < 1e-9)
        // Western Hemisphere: (1/3) / 3.
        #expect(abs((byRegion[.westernHemisphere] ?? 0) - ((1.0 / 3.0) / 3.0)) < 1e-9)
    }

    // MARK: - Region overlap totals

    @Test("regionTotals count a multi-region volume in each region it touches")
    func regionTotalsOverlap() {
        let data = SeriesGeographyData(
            entries: [
                entry(id: "a", earliest: "1950", latest: "1955", tags: ["france", "japan"]), // Europe + East Asia
                entry(id: "b", earliest: "1951", latest: "1956", tags: ["germany"]),          // Europe
            ],
            placeRegions: regions
        )
        let byRegion = Dictionary(uniqueKeysWithValues: data.regionTotals.map { ($0.region, $0.volumeCount) })
        #expect(byRegion[.europe] == 2)          // both volumes
        #expect(byRegion[.eastAsiaPacific] == 1) // volume a only
        // Regions with zero volumes are absent.
        #expect(byRegion[.nearEast] == nil)
        // In stable region order.
        #expect(data.regionTotals.map(\.region) == [.europe, .eastAsiaPacific])
    }

    // MARK: - Top countries

    @Test("topCountries ranks by volume count, ties broken by slug")
    func topCountriesRankingAndTies() {
        let data = SeriesGeographyData(
            entries: [
                entry(id: "a", earliest: "1950", latest: "1951", tags: ["france", "japan"]),
                entry(id: "b", earliest: "1952", latest: "1953", tags: ["france", "china"]),
                entry(id: "c", earliest: "1954", latest: "1955", tags: ["france"]),
                // china and japan each appear once; germany once.
                entry(id: "d", earliest: "1956", latest: "1957", tags: ["germany"]),
            ],
            placeRegions: regions
        )
        // france: 3, then a four-way tie at 1 → broken alphabetically by slug.
        #expect(data.topCountries.first?.slug == "france")
        #expect(data.topCountries.first?.volumeCount == 3)
        let tail = data.topCountries.dropFirst().map(\.slug)
        #expect(tail == ["china", "germany", "japan"])
    }

    @Test("topCountries is capped at the limit")
    func topCountriesCapped() {
        // 20 distinct slugs, each mapped to Europe, one volume each.
        var map: [String: GeographicRegion] = [:]
        var entries: [VolumeManifestEntry] = []
        for i in 0..<20 {
            let slug = String(format: "c%02d", i)
            map[slug] = .europe
            entries.append(entry(id: "v\(i)", earliest: "1950", latest: "1950", tags: [slug]))
        }
        let data = SeriesGeographyData(entries: entries, placeRegions: map)
        #expect(data.topCountries.count == SeriesGeographyData.topCountryLimit)
    }

    // MARK: - Zero-region exclusion

    @Test("A zero-region volume is excluded from shares but counted in volumesWithoutRegion")
    func zeroRegionVolumeExcluded() {
        let data = SeriesGeographyData(
            entries: [
                entry(id: "a", earliest: "1950", latest: "1955", tags: ["france"]),   // Europe
                entry(id: "none", earliest: "1950", latest: "1955", tags: []),        // no tags
                entry(id: "unmapped", earliest: "1950", latest: "1955", tags: ["atlantis"]), // slug absent from map
            ],
            placeRegions: regions
        )
        #expect(data.totalVolumes == 3)
        #expect(data.volumesWithAnyRegion == 1)
        #expect(data.volumesWithoutRegion == 2)
        // The 1950s decade divisor is 1 (only the Europe volume) → Europe 1.0.
        let europe = data.regionShareByDecade.first { $0.decade == 1950 && $0.region == .europe }
        #expect(europe?.share == 1.0)
        #expect(data.regionShareByDecade.filter { $0.decade == 1950 }.count == 1)
    }

    @Test("An .other-mapped volume is region-bearing and shares as Other")
    func otherRegionIsBearing() {
        let data = SeriesGeographyData(
            entries: [entry(id: "g", earliest: "1950", latest: "1955", tags: ["greenland"])],
            placeRegions: regions
        )
        #expect(data.volumesWithAnyRegion == 1)
        #expect(data.volumesWithoutRegion == 0)
        let other = data.regionShareByDecade.first { $0.region == .other }
        #expect(other?.share == 1.0)
    }

    // MARK: - Decade bounds

    @Test("earliestDecade and latestDecade bracket the region-bearing decades")
    func decadeBounds() {
        let data = SeriesGeographyData(
            entries: [
                entry(id: "a", earliest: "1861", latest: "1865", tags: ["france"]), // 1860s
                entry(id: "b", earliest: "1990", latest: "1992", tags: ["japan"]),  // 1990s
            ],
            placeRegions: regions
        )
        #expect(data.earliestDecade == 1860)
        #expect(data.latestDecade == 1990)
    }

    // MARK: - Empty-input safety

    @Test("Empty input yields empty collections and nil bounds, no crash")
    func emptyInputSafe() {
        let data = SeriesGeographyData(entries: [], placeRegions: [:])
        #expect(data.totalVolumes == 0)
        #expect(data.regionShareByDecade.isEmpty)
        #expect(data.regionTotals.isEmpty)
        #expect(data.topCountries.isEmpty)
        #expect(data.volumesWithAnyRegion == 0)
        #expect(data.volumesWithoutRegion == 0)
        #expect(data.earliestDecade == nil)
        #expect(data.latestDecade == nil)
    }

    @Test("Entries with an empty place-region map contribute no regions")
    func emptyMapSafe() {
        let data = SeriesGeographyData(
            entries: [entry(id: "a", earliest: "1950", latest: "1955", tags: ["france"])],
            placeRegions: [:]
        )
        #expect(data.totalVolumes == 1)
        #expect(data.volumesWithAnyRegion == 0)
        #expect(data.volumesWithoutRegion == 1)
        #expect(data.regionShareByDecade.isEmpty)
        #expect(data.regionTotals.isEmpty)
        #expect(data.topCountries.isEmpty)
    }

    // MARK: - The shipped volumes

    /// The regions of the volumes that ship, by the tags that ship.
    private static func shipped() throws -> SeriesGeographyData {
        let url = try #require(appBundledURL(forResource: "volume-tag-taxonomy", withExtension: "json"))
        let tags = try JSONDecoder().decode([TagTaxonomyEntry].self, from: Data(contentsOf: url))
        let places = Dictionary(tags.filter { $0.category == "places" }
            .map { ($0.slug, GeographicRegion.from(subcategory: $0.subcategory)) }, uniquingKeysWith: { first, _ in first })
        return SeriesGeographyData(entries: try testManifestEntries(), placeRegions: places)
    }

    /// Row L176. A band with no point in a decade left a white hole in the chart: every region but Europe in the 1990s, whose
    /// one volume is START I's, and South and Central Asia before the 1910s.
    @Test("bundled manifest: the stacked chart has a row for every region in every decade, and only the zeros are added")
    func theStackHasNoHole() throws {
        let listed = try Self.shipped().regionShareByDecade(in: 1861...1993)
        let bands = SeriesGeographyData.stacked(listed)
        let decades = Dictionary(grouping: bands, by: \.decade)
        #expect(Set(decades.keys) == Set(listed.map(\.decade)) && decades.count >= 13)
        for (decade, rows) in decades {
            #expect(rows.map(\.region) == GeographicRegion.ordered, "\(decade)")
            #expect(abs(rows.reduce(0) { $0 + $1.share } - 1) < 1e-9, "\(decade)")
        }
        #expect(bands.map(\.decade) == bands.map(\.decade).sorted())
        #expect(bands.filter { $0.share > 0 } == listed, "the rows with a volume are those the tables list, in their order")
        #expect(bands.contains { $0.decade == 1990 && $0.region == .nearEast && $0.share == 0 })
        #expect(bands.contains { $0.decade == 1900 && $0.region == .southCentralAsia && $0.share == 0 })
    }

    // MARK: - The introduction's claims

    /// The page said that early volumes concentrate on Europe and the Western Hemisphere and that postwar ones "widen into
    /// Asia", where East Asia has about a quarter of the 1910s and 17% of the 1950s (row L176, the owner's answer 839). What
    /// it says now is read here from the volumes and the tags that ship, so a new volume that makes it false fails this.
    @Test("bundled manifest: the introduction's claims on how the regions' shares moved hold of the shipped volumes")
    func introductionHoldsOfTheShippedVolumes() throws {
        let data = try Self.shipped()
        let shares = Dictionary(grouping: data.regionShareByDecade, by: \.decade)
            .mapValues { Dictionary($0.map { ($0.region, $0.share) }, uniquingKeysWith: +) }
        let decades = shares.keys.sorted()
        #expect(decades.first == 1860 && decades.count >= 13, "\(decades)")
        func share(_ region: GeographicRegion, _ decade: Int) -> Double { shares[decade]?[region] ?? 0 }
        let table = decades.map { decade in
            "\(decade)s: " + GeographicRegion.ordered.map { "\($0.displayName) \(Int((share($0, decade) * 100).rounded()))" }
                .joined(separator: ", ")
        }.joined(separator: "\n")

        // "Europe has the largest share in most decades." The bureaus' regions, since "Other" isn't a place.
        let bureaus = GeographicRegion.ordered.filter { $0 != .other }
        let europes = decades.count { decade in bureaus.allSatisfy { share($0, decade) <= share(.europe, decade) } }
        #expect(europes * 2 > decades.count, "Europe leads \(europes) of \(decades.count) decades\n\(table)")
        // "East Asia’s is highest in the 1910s."
        #expect(decades.allSatisfy { share(.eastAsiaPacific, $0) <= share(.eastAsiaPacific, 1910) }, "\(table)")
        // "After World War II, the shares of the Near East, South and Central Asia, and Africa grow."
        for region in [GeographicRegion.nearEast, .southCentralAsia, .subSaharanAfrica] {
            func mean(_ years: [Int]) -> Double { years.reduce(0) { $0 + share(region, $1) } / Double(years.count) }
            #expect(mean([1950, 1960, 1970, 1980]) > mean([1910, 1920, 1930]) * 1.2, "\(region.displayName)\n\(table)")
        }
    }
}
