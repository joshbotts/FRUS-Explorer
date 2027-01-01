// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - SemanticMapHostTests

/// The map's rules as a host outside the app calls them: over the bundled map and vectors, a catalogue's
/// coverage, a set of volumes it serves and the bundled provenance aggregate, each loaded by URL, and in
/// the map's own coordinates where the app works in a view's points. No model, no renderer, no bundle.
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S28a — the map's rules moved into FRUSCoreKit
///   1.1 — 2026-11-27: row L32 of the plan of record from 2026-11-25 (#1986) — a slice with no dated
///          volume, which trapped on the unchanged kit, and a slice with one
///   1.2 — 2026-12-21 (row L169, the owner's answer 728): a zoomed figure's line in the method says which part of the
///         map it shows, and no longer that its numbers restore the view; a zoomed slice's plate counts its documents
///   1.3 — 2026-12-21 (row L169, the owner's answer 738): a capture's description names its scope by its kind, one line
///         for each
///   1.4 — 2026-12-25 (row L179, the owner's answer 758): a slice puts each document at its own date, with those of
///         before 1860 in the strip, and says so on screen and in its figure
@Suite("Semantic map — the rules over a host's values")
struct SemanticMapHostTests {

    /// A catalogue's entries by volume, as a host keys the bundled manifest.
    private static func catalogue() throws -> [String: VolumeManifestEntry] {
        Dictionary(try testManifestEntries().map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
    }

    @Test("Every lens gives each point a slot from a host's facts, and names every slot it gives")
    func lensesColourFromAHostsFacts() throws {
        let loaded = try SemanticMapFixture.load()
        let catalogue = try Self.catalogue()
        let served = Set(loaded.index.volumes.prefix(4).map(\.volumeID))
        let dominant = SemanticMapVolumes.dominantProvenance(byVolume: try SemanticMapFixture.provenanceByVolume())
        for lens in SemanticMapLens.allCases {
            let slots = SemanticMapColouring.indices(
                for: lens, map: loaded.map, index: loaded.index,
                eraForVolume: { SemanticMapVolumes.era(of: catalogue[$0]) },
                isDownloaded: { served.contains($0) },
                provenanceForVolume: { dominant[$0] })
            #expect(slots.count == loaded.map.documentCount, "\(lens.rawValue)")
            #expect(slots.allSatisfy { Int($0) < SemanticMapColouring.paletteSize }, "\(lens.rawValue)")
            if lens.namesEveryColour {
                #expect(slots.allSatisfy { Int($0) < lens.legend.count }, "\(lens.rawValue) paints an unnamed slot")
            }
        }
        // The era lens bands each volume by the middle year it covers, row for row.
        let eras = SemanticMapColouring.indices(
            for: .era, map: loaded.map, index: loaded.index,
            eraForVolume: { SemanticMapVolumes.era(of: catalogue[$0]) }, isDownloaded: { _ in false })
        for volume in loaded.index.volumes.prefix(20) {
            let rows = try #require(loaded.index.rows(forVolume: volume.volumeID))
            let expected = UInt8((SemanticMapVolumes.era(of: catalogue[volume.volumeID])?.rawValue ?? 0)
                                 % SemanticMapColouring.paletteSize)
            #expect(rows.allSatisfy { eras[$0] == expected }, "\(volume.volumeID)")
        }
    }

    /// The era and the slice's year are the middle of the years in a volume's title, whatever days its documents have
    /// (the owner's answer 793). *FRUS*, 1945, Volume I, has documents of 1943 to 1946, so by their middle it stood in
    /// the era before its own.
    @Test("A volume's era and its year on a slice go by the years in its title, not by its documents' days")
    func eraAndYearReadTheTitle() throws {
        let entry = try #require(try testManifestEntries().first { $0.volumeId == "frus1945v01" })
        #expect(SemanticMapVolumes.coverageYear(of: entry) == 1945)
        #expect(SemanticMapVolumes.era(of: entry) == CoverageEra.bucket(year: 1945))
        let earliest = try #require(entry.dateRange.earliest.flatMap { Int($0.prefix(4)) })
        let latest = try #require(entry.dateRange.latest.flatMap { Int($0.prefix(4)) })
        #expect(CoverageEra.bucket(year: (earliest + latest) / 2) != CoverageEra.bucket(year: 1945),
                "the volume no longer shows the difference: pick another")
        #expect(SemanticMapVolumes.era(of: nil) == nil && SemanticMapVolumes.coverageYear(of: nil) == nil)

        // Other days, or none, leave a volume with a year in its title where it is.
        for days in [("1600-01-01", "1960-12-31"), (nil, nil)] as [(String?, String?)] {
            let other = try Self.entry(entry, earliest: days.0, latest: days.1)
            #expect(SemanticMapVolumes.coverageYear(of: other) == 1945)
        }
    }

    /// `entry` with another coverage range, through its own coding.
    private static func entry(_ entry: VolumeManifestEntry, earliest: String?, latest: String?) throws
        -> VolumeManifestEntry {
        var object = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(entry)) as? [String: Any])
        let key = try #require(object.first { ($0.value as? [String: Any])?.keys.contains("earliest") == true }?.key)
        var range: [String: Any] = [:]
        if let earliest { range["earliest"] = earliest }
        if let latest { range["latest"] = latest }
        object[key] = range
        return try JSONDecoder().decode(VolumeManifestEntry.self,
                                        from: JSONSerialization.data(withJSONObject: object))
    }

    @Test("The plane's positions are the artifact's placements, row for row")
    func planePositionsAreThePlacements() throws {
        let loaded = try SemanticMapFixture.load()
        let positions = SemanticMapPicking.positions(of: loaded.map)
        #expect(positions.count == loaded.map.documentCount)
        for row in stride(from: 0, to: positions.count, by: 997) {
            let placement = try #require(loaded.map.placement(at: row))
            #expect(positions[row] == SIMD2(placement.x, placement.y), "row \(row)")
        }
    }

    @Test("A pick in the map's coordinates finds the point there, refuses empty map and honours the scope")
    func picksInGridCoordinates() throws {
        let loaded = try SemanticMapFixture.load()
        let positions = SemanticMapPicking.positions(of: loaded.map)
        let row = 123_456
        let grid = SIMD2<Float>(Float(positions[row].x), Float(positions[row].y))
        let hit = try #require(SemanticMapPicking.hit(nearGrid: grid, tolerance: 1, positions: positions))
        #expect(hit.position == grid)
        let far = SIMD2<Float>(Float(loaded.map.gridExtent) * 4, Float(loaded.map.gridExtent) * 4)
        #expect(SemanticMapPicking.hit(nearGrid: far, tolerance: 100, positions: positions) == nil)

        // The view-point form is this one over the unprojected tap.
        let camera = SemanticMapCamera(centre: .zero, halfExtent: Float(loaded.map.gridExtent))
        let size = CGSize(width: 600, height: 600)
        let tap = SemanticMapLabelLayout.project(grid, camera: camera, size: size)
        #expect(SemanticMapPicking.hit(at: tap, positions: positions, camera: camera, size: size)?.position == grid)

        // A scope that leaves the point's volume out makes it unpickable.
        let document = try #require(loaded.index.document(at: row))
        let other = try #require(loaded.index.volumes.first { $0.volumeID != document.volumeID }?.volumeID)
        let mask = try #require(SemanticMapColouring.scopeMask(volumeIDs: [other], map: loaded.map,
                                                               index: loaded.index, eraForVolume: { _ in nil }))
        let scoped = SemanticMapPicking.hit(nearGrid: grid, tolerance: 1, positions: positions,
                                            scopeMask: mask.flags)
        #expect(scoped.map { mask.flags[$0.row] == 0 } ?? true, "a ghost was pickable")
    }

    @Test("A lasso in the map's coordinates catches what it encloses, capped, under the scope")
    func lassoesInGridCoordinates() throws {
        let loaded = try SemanticMapFixture.load()
        let positions = SemanticMapPicking.positions(of: loaded.map)
        let extent = Float(loaded.map.gridExtent) + 1
        let everything = [SIMD2<Float>(-extent, -extent), SIMD2(extent, -extent),
                          SIMD2(extent, extent), SIMD2(-extent, extent)]
        let all = SemanticMapPicking.rows(insideGrid: everything, positions: positions,
                                          limit: SemanticMapPicking.corpusCaptureLimit)
        #expect(all.total == loaded.map.documentCount)
        #expect(all.rows == Array(0..<SemanticMapPicking.corpusCaptureLimit), "the first rows, ascending")

        let row = 200_000
        let at = SIMD2<Float>(Float(positions[row].x), Float(positions[row].y))
        let tight = [at + SIMD2(-3, -3), at + SIMD2(3, -3), at + SIMD2(3, 3), at + SIMD2(-3, 3)]
        #expect(SemanticMapPicking.rows(insideGrid: tight, positions: positions, limit: 100).rows.contains(row))
        #expect(SemanticMapPicking.rows(insideGrid: Array(tight.prefix(2)), positions: positions,
                                        limit: 100).total == 0, "two points enclose nothing")

        let volume = try #require(loaded.index.volumes.first?.volumeID)
        let mask = try #require(SemanticMapColouring.scopeMask(volumeIDs: [volume], map: loaded.map,
                                                               index: loaded.index, eraForVolume: { _ in nil }))
        let scoped = SemanticMapPicking.rows(insideGrid: everything, positions: positions,
                                             limit: SemanticMapPicking.corpusCaptureLimit, scopeMask: mask.flags)
        #expect(scoped.total == mask.documentCount)
        #expect(scoped.rows.allSatisfy { mask.flags[$0] == 0 })
    }

    @Test("A region's capture is its members, capped, named for it, and gated by the scope")
    func regionCaptureTakesItsMembers() throws {
        let loaded = try SemanticMapFixture.load()
        let region = try #require(ClustersAxis.ordered(loaded.mapIndex.clusters).first)
        let capture = SemanticMapCapture.region(region, map: loaded.map, index: loaded.index, scopeMask: nil)
        #expect(capture.total == region.documentCount)
        #expect(capture.documentKeys.count == min(region.documentCount, SemanticMapPicking.corpusCaptureLimit))
        #expect(capture.isTruncated == (region.documentCount > SemanticMapPicking.corpusCaptureLimit))
        #expect(capture.regionNames == [region.terms.prefix(3).joined(separator: " ")])
        let member = try #require(capture.documentKeys.first.flatMap(SemanticMapReveal.documentKey))
        let memberRow = try #require(loaded.index.row(documentID: member.documentID, volumeID: member.volumeID))
        #expect(loaded.map.placement(at: memberRow)?.cluster == UInt16(region.id))

        let volume = try #require(loaded.index.volumes.first { volume in
            loaded.index.rows(forVolume: volume.volumeID).map { rows in
                rows.contains { loaded.map.placement(at: $0)?.cluster == UInt16(region.id) }
            } ?? false
        }?.volumeID, "no volume holds the largest region")
        let mask = try #require(SemanticMapColouring.scopeMask(volumeIDs: [volume], map: loaded.map,
                                                               index: loaded.index, eraForVolume: { _ in nil }))
        let scoped = SemanticMapCapture.region(region, map: loaded.map, index: loaded.index, scopeMask: mask.flags)
        #expect(scoped.total == mask.regionCounts[UInt16(region.id)])
        #expect(scoped.documentKeys.allSatisfy { $0.hasPrefix("\(volume)/") })
    }

    @Test("A lasso's capture is named by the regions it caught most of; an empty one says so only under a scope")
    func lassoCaptureNamesItsRegions() throws {
        let loaded = try SemanticMapFixture.load()
        let ordered = ClustersAxis.ordered(loaded.mapIndex.clusters)
        let first = try #require(ordered.first), second = try #require(ordered.dropFirst().first)
        func rows(of region: SemanticMapArtifacts.Cluster, _ count: Int) -> [Int] {
            Array((0..<loaded.map.documentCount).lazy
                .filter { loaded.map.placement(at: $0)?.cluster == UInt16(region.id) }.prefix(count))
        }
        let between = Array((0..<loaded.map.documentCount).lazy
            .filter { loaded.map.placement(at: $0)?.cluster == SemanticMapArtifacts.unclustered }.prefix(3))
        let caught = (rows(of: second, 4) + rows(of: first, 9) + between).sorted()
        let capture = try #require(SemanticMapCapture.lasso(
            rows: caught, total: caught.count + 40, isScoped: false, map: loaded.map, index: loaded.index,
            clusters: loaded.mapIndex.clusters))
        #expect(capture.documentKeys.count == caught.count)
        #expect(capture.total == caught.count + 40)
        #expect(capture.regionNames == [first, second].map { $0.terms.prefix(2).joined(separator: " ") })

        #expect(SemanticMapCapture.lasso(rows: [], total: 0, isScoped: false, map: loaded.map,
                                         index: loaded.index, clusters: loaded.mapIndex.clusters) == nil)
        #expect(SemanticMapCapture.lasso(rows: [], total: 0, isScoped: true, map: loaded.map,
                                         index: loaded.index, clusters: loaded.mapIndex.clusters)
                == SemanticMapPicking.LassoResult(documentKeys: [], total: 0, regionNames: []))
    }

    @Test("A capture's name joins its regions and its stamp, and an unscoped one is described as a selection alone")
    func captureNameAndDescription() {
        #expect(SemanticMapCapture.corpusName(regionNames: ["soviet polish", "iran shah"], stamp: "S")
                == "soviet polish, iran shah — S")
        #expect(SemanticMapCapture.corpusName(regionNames: [], stamp: "S") == "Map selection — S")
        #expect(SemanticMapCapture.sourceDescription(scope: nil) == "Semantic map selection")
        let day = Date(timeIntervalSince1970: 1_795_000_000)   // November 2026
        let stamp = SemanticMapCapture.stamp(for: day, locale: Locale(identifier: "en_US"),
                                             timeZone: TimeZone(identifier: "UTC")!)
        #expect(stamp.contains("2026") && stamp.contains("Nov"), "\(stamp)")
    }

    /// Row L169 (the owner's answer 738): the approved lines, one for each kind of scope the map can show.
    @Test("A capture's description says what the map was showing, by its kind and its name")
    func captureDescribesItsScope() {
        func line(_ scope: SemanticMapPlateScope) -> String {
            SemanticMapCapture.sourceDescription(scope: scope, locale: Locale(identifier: "en_US"))
        }
        let from = "Semantic map selection from the documents "
        #expect(line(.set(.workingCorpus, name: "Berlin crisis")) == from + "in the working corpus “Berlin crisis”")
        #expect(line(.set(.collection, name: "Berlin crisis")) == from + "in the collection “Berlin crisis”")
        #expect(line(.set(.tag, name: "Berlin crisis")) == from + "tagged “Berlin crisis”")
        #expect(line(.set(.savedSearch, name: "Berlin crisis")) == from + "found by the saved search “Berlin crisis”")
        #expect(line(.volumes(name: "1961-63", volumeCount: 27)) == from + "in the 27 volumes of “1961-63”")
        #expect(line(.volumes(name: "1865", volumeCount: 1)) == from + "in “1865”")

        // A term gives its days, in the words `phrase(locale:)` gives a figure's plate: the days are written there alone.
        let kennedy = SemanticMapPlateScope.term(
            SemanticMapTerm(administrationID: "kennedy", president: "John F. Kennedy",
                            firstDay: SeriesMapArtifacts.day(year: 1961, month: 1, day: 20),
                            endDay: SeriesMapArtifacts.day(year: 1963, month: 11, day: 22)),
            successor: "Lyndon B. Johnson")
        #expect(line(kennedy) == from + "dated in the Kennedy administration, from January 20, 1961, to November 22, 1963, the day Johnson took office")
        #expect(line(kennedy) == from + kennedy.phrase(locale: Locale(identifier: "en_US")))

        // Where the series' dates can't be read, a president's scope is the volumes of the administration.
        #expect(line(.volumes(name: "John F. Kennedy", volumeCount: 26)) == from + "in the 26 volumes of “John F. Kennedy”")
        // A scope the bar has no name for.
        #expect(line(.volumes(name: nil, volumeCount: 27)) == from + "in 27 volumes")
        #expect(line(.volumes(name: nil, volumeCount: nil)) == from + "in its volumes")
    }

    #if !SWIFT_PACKAGE // reads the app's view
    /// Row L169 (the owner's answer 738): a corpus drawn on a scoped map was saved with the scope's name alone, so a tag, a
    /// collection, a saved search and a working corpus of one name gave one line, and a president's term gave no days.
    @Test("The map saves what a corpus was drawn from as its figures say it, not by the scope's name alone")
    func captureNamesTheKindOfScope() throws {
        let view = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift"), encoding: .utf8)
        #expect(view.contains("sourceDescription: SemanticMapCapture.sourceDescription(scope: plateScope),"))
        #expect(!view.contains("sourceDescription(scopeLabel:"))
    }
    #endif

    // MARK: A slice by each document's own date (row L179, the owner's answer 758)

    /// The bundled dates, in the map's rows.
    private static func bundledDates() throws -> SeriesDates {
        try SeriesDates(contentsOf: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"))
    }

    /// The defect, on the code before L179: 72,466 of the 303,476 documents dated to one day stood in a year that wasn't
    /// theirs, all of them on 123 lines, one for each year the volumes' middles fall in. *Japan, 1931–1941*, volume I, had
    /// its 679 documents at 1936.
    @Test("A slice puts each document at its own date: a day on its day, a span at its middle, the early in the strip")
    func sliceByDate() throws {
        let loaded = try SemanticMapFixture.load()
        let dates = try Self.bundledDates()
        let layout = try SemanticMapFixture.slice(loaded, dates: dates)
        let first = SeriesMapArtifacts.day(year: 1860, month: 1, day: 1)
        let last = SeriesMapArtifacts.day(year: 1991, month: 11, day: 20)
        // Counted apart, in Python over the file: 455 documents all of whose days are before 1860, and none undated.
        #expect(layout.scale == SemanticMapSlice.Scale(days: first...last, hasDatedYears: true, earlyCount: 455, undatedCount: 0))
        #expect(layout.scale.height == .documentDates(first...last))
        #expect(layout.scale.minYear == 1860 && layout.scale.maxYear == 1991)

        let extent = Float(SemanticAxis.sliceExtent)
        let strip = Int16(clamping: Int(SemanticMapSlice.gutterY * extent))
        // Every row stands where its own date falls between the axis's two days: worked out here, not read from the kit.
        var strays = 0, early = 0, atTheFoot = 0, years = Set<Int>()
        dates.forEachRange { row, days in
            let y = layout.positions[row].y
            guard days.last >= first else {
                early += 1
                if y != strip { strays += 1 }
                return
            }
            var middle = (Double(days.first) + Double(days.last)) / 2
            // Dated from before the axis to after its start, as May 2, 1669, to December 31, 1868, whose middle is 1769.
            if middle < Double(first) { middle = Double(first); atTheFoot += 1 }
            let share = (middle - Double(first)) / Double(last - first)
            if abs(Double(y) - (-0.82 + share * 1.82) * Double(extent)) > 1.5 { strays += 1 }
            years.insert(SeriesMapArtifacts.civil(Int32(middle)).year)
        }
        #expect(strays == 0, "\(strays) documents stand somewhere other than their own date")
        #expect(early == 455 && atTheFoot == 5 && years.count == 132)
        // One rule for a span, and one number: a range of the days before the axis holds what the strip does. Until its
        // review the strip went by a span's middle and said 460, where the range said 455.
        let before = SemanticMapColouring.scopeMask(range: SemanticMapDateRange(SeriesMapArtifacts.day(year: 1620, month: 1, day: 1), first - 1),
                                                    dates: dates, map: loaded.map, index: loaded.index, eraForVolume: { _ in nil })
        #expect(before.documentCount == layout.scale.earlyCount && before.leftOutDocumentCount == 7)
        // The volume that stood on one line stands across its eleven years.
        let japan = try #require(loaded.index.rows(forVolume: "frus1931-41v01"))
        let heights = japan.map { layout.positions[$0].y }
        let place = { (year: Int) in Int16(clamping: Int(SemanticMapSlice.y(forYear: year, scale: layout.scale) * extent)) }
        #expect(try #require(heights.min()) < place(1932) && #require(heights.max()) > place(1941))
        // Left to right is as it was: the change moves no document along the axis.
        let byVolume = try SemanticMapFixture.slice(loaded, yearForVolume: { _ in nil })
        #expect(layout.positions.map(\.x) == byVolume.positions.map(\.x))
    }

    @Test("A slice's strip holds what has no place on its axis, and says what that is; a slice with no date has no ticks")
    func sliceStrip() throws {
        let loaded = try SemanticMapFixture.load()
        let english = Locale(identifier: "en_US")
        let single = { (year: Int) -> SeriesMapArtifacts.DayRange in
            let day = SeriesMapArtifacts.day(year: year, month: 7, day: 1)
            return SeriesMapArtifacts.DayRange(first: day, last: day)
        }
        let dates = { (ranges: [SeriesMapArtifacts.DayRange]) in
            try SeriesDates(data: SeriesMapArtifacts.datesBinary(ranges: ranges, rowKeysDigest: Data(repeating: 1, count: 32)))
        }
        // Six rows: one of 1950; two spans that start before 1860 and end after it, the middle of the second before it too;
        // one of 1846; two undated. A host's dates may stop short of the map's rows, and those have none either.
        let across = { (first: Int, last: Int) in
            SeriesMapArtifacts.DayRange(first: SeriesMapArtifacts.day(year: first, month: 1, day: 1),
                                        last: SeriesMapArtifacts.day(year: last, month: 1, day: 1))
        }
        let layout = try SemanticMapFixture.slice(
            loaded, dates: try dates([single(1950), across(1859, 1863), across(1817, 1866), single(1846), .undated, .undated]))
        let extent = Float(SemanticAxis.sliceExtent)
        let strip = Int16(clamping: Int(SemanticMapSlice.gutterY * extent)), foot = Int16(clamping: Int(-0.82 * extent))
        #expect(layout.positions[3...5].allSatisfy { $0.y == strip })
        #expect(layout.positions[0].y > layout.positions[1].y && layout.positions[1].y > foot)
        #expect(layout.positions[2].y == foot, "a span that reaches the axis stands on it, and not among the early in the strip")
        #expect(layout.scale.earlyCount == 1 && layout.scale.undatedCount == loaded.map.documentCount - 4)
        #expect(SemanticMapSlice.stripContents(layout.scale, locale: english)
                == "1 dated before 1860 and \((loaded.map.documentCount - 4).formatted(.number.locale(english))) with no date")
        // The bundled series' strip, on its label and in its sentence.
        let scale = SemanticMapSlice.Scale(days: 0...10, hasDatedYears: true, earlyCount: 455, undatedCount: 0)
        #expect(SemanticMapSlice.stripContents(scale, locale: english) == "455 dated before 1970")
        // The sentence says "the", at one document and with undated ones too, as the owner has it on the page of December 25.
        let says = { (early: Int, undated: Int) in
            SemanticMapExport.sliceStrip(SemanticMapSlice.Scale(days: 0...10, hasDatedYears: true, earlyCount: early,
                                                                undatedCount: undated), locale: english)
        }
        #expect(says(455, 0) == "The strip at the bottom holds the 455 dated before 1970.")
        #expect(says(1, 0) == "The strip at the bottom holds the one dated before 1970.")
        #expect(says(1_455, 3) == "The strip at the bottom holds the 1,455 dated before 1970 and 3 with no date.")
        #expect(says(0, 1) == "The strip at the bottom holds the one with no date.")
        #expect(says(0, 0) == nil && SemanticMapExport.sliceStrip(.init(minYear: 1861, maxYear: 1990, undatedCount: 3)) == nil)
        // An empty strip has no label and no sentence, and a slice by the volumes' years keeps its own.
        #expect(SemanticMapSlice.stripContents(.init(days: 0...10, hasDatedYears: true, earlyCount: 0, undatedCount: 0)) == nil)
        #expect(SemanticMapSlice.stripContents(.init(minYear: 1861, maxYear: 1990, undatedCount: 3)) == nil)
        // Nothing dated at all: no axis to tick, as with the volumes' years (#1986).
        let undated = try SemanticMapFixture.slice(loaded, dates: try dates([.undated]))
        #expect(!undated.scale.hasDatedYears && SemanticMapSlice.tickYears(for: undated.scale).isEmpty)
        #expect(undated.positions.allSatisfy { $0.y == strip })
    }

    @Test("A slice's ticks are the first days of round years, five at most, where the documents of those years begin")
    func sliceTicksByDate() {
        let day = { (year: Int, month: Int, day: Int) in SeriesMapArtifacts.day(year: year, month: month, day: day) }
        let ticks = { (first: Int32, last: Int32) in
            SemanticMapSlice.tickYears(for: SemanticMapSlice.Scale(days: first...last, hasDatedYears: true, earlyCount: 0,
                                                                  undatedCount: 0))
        }
        #expect(ticks(day(1860, 1, 1), day(1991, 11, 20)) == [1875, 1900, 1925, 1950, 1975])
        #expect(ticks(day(1961, 1, 20), day(1963, 11, 22)) == [1962, 1963], "a year whose January 1 is off the axis has no tick")
        #expect(ticks(day(1960, 1, 1), day(1964, 12, 31)) == [1960, 1961, 1962, 1963, 1964])
        #expect(ticks(day(1962, 10, 16), day(1962, 10, 28)) == [])
        #expect(ticks(day(1620, 11, 3), day(1991, 11, 20)).count <= 5)
        // A tick stands on its January 1, by the arithmetic that places the documents.
        let days = day(1860, 1, 1)...day(1991, 11, 20)
        let scale = SemanticMapSlice.Scale(days: days, hasDatedYears: true, earlyCount: 455, undatedCount: 0)
        #expect(SemanticMapSlice.y(forYear: 1950, scale: scale) == SemanticMapSlice.y(forDay: Double(day(1950, 1, 1)), in: days))
        #expect(abs(SemanticMapSlice.y(forYear: 1860, scale: scale) - -0.82) < 1e-6)
        #expect(abs(SemanticMapSlice.y(forDay: Double(days.upperBound), in: days) - 1) < 1e-6)
    }

    /// The words follow the layout drawn: a build whose dates can't be read lays a slice out by the volumes' years, and must
    /// not say that a document stands at its own date (the row's brief).
    @Test("A slice says what up and down is by the layout it drew, on screen, on its plate and in its method")
    func sliceSaysWhatItsHeightIs() throws {
        let english = Locale(identifier: "en_US")
        let index = try SemanticMapFixture.load().mapIndex
        let from = "FRUS, 1961–1963, vol. V", to = "vol. XIV"
        let across = "Left to right is how far each document leans in meaning from FRUS, 1961–1963, vol. V, toward vol. XIV. "
        let days = SeriesMapArtifacts.day(year: 1860, month: 1, day: 1)...SeriesMapArtifacts.day(year: 1991, month: 11, day: 20)
        let byDate = SemanticMapSlice.Scale(days: days, hasDatedYears: true, earlyCount: 455, undatedCount: 0)
        let byVolume = SemanticMapSlice.Scale(minYear: 1861, maxYear: 1990, undatedCount: 0)

        #expect(SemanticMapSlice.caveat(from: from, to: to, height: byDate.height)
                == across + "That distance is approximate, so a small gap means little. Up and down is each document’s date, with "
                + "later dates higher. One dated to a span sits at the middle of its span.")
        let old = "Up and down is the middle year each document’s volume covers, with later years higher, not the document’s own date."
        #expect(SemanticMapSlice.caveat(from: from, to: to, height: byVolume.height)
                == across + "Positions are approximate, so a small gap means little. " + old)
        #expect(SemanticMapSlice.caveat(from: from, to: to).hasSuffix(old), "a host that gives no scale lays it out by the volumes")

        func statement(_ scale: SemanticMapSlice.Scale?, centre: SIMD2<Float> = .zero,
                       halfExtent: Float = 30_000) -> AnalyticsProvenance {
            SemanticMapExport.provenance(
                index: index, scopeLabel: nil, scopedDocumentCount: nil, lens: .cluster, indexedVolumeCount: 4,
                figureTitle: "Semantic map", slice: (from: from, to: to), sliceScale: scale,
                frame: SemanticMapExport.FigureFrame(camera: SemanticMapCamera(centre: centre, halfExtent: halfExtent),
                                                     size: CGSize(width: 1_144, height: 900), positions: [.zero], scopeFlags: nil),
                locale: english)
        }
        let height = "That distance is approximate, so a small gap means little. Up and down is each document’s date, from 1860 "
            + "to 1991, with later dates higher. A document dated to a span sits at the middle of its span."
        let strip = " The strip at the bottom holds the 455 dated before 1860."
        let whole = try #require(statement(byDate).plate?.paragraphs.first)
        #expect(whole.hasSuffix(across + height + strip))
        // A figure that leaves the strip out has nothing to say of it.
        let zoomed = try #require(statement(byDate, centre: SIMD2(0, 9_000), halfExtent: 2_000).plate?.paragraphs.first)
        #expect(zoomed.hasSuffix(across + height))
        #expect(statement(byDate).extraCaveats.first
                == "Slice: in place of the map, this figure lays the documents out between two volumes. " + across
                + "Up and down is the date its editors gave it, from January 1, 1860, to November 20, 1991, with later dates higher. "
                + "A document dated to a span sits at the middle of its span." + strip + " The map’s region names are left out, because a "
                + "region’s place is on the map and not on the slice.")
        // A reader's region that writes no comma before a year puts none after it.
        #expect(SemanticMapExport.sliceCaveat(from: from, to: to, scale: byDate, locale: Locale(identifier: "en_GB"))
            .contains("Up and down is the date its editors gave it, from 1 January 1860 to 20 November 1991, with later dates higher."))
        for scale in [byVolume, nil] {
            let plate = try #require(statement(scale).plate?.paragraphs.first)
            #expect(plate.contains("Up and down is the middle year its volume covers") && !plate.contains("strip"))
            #expect(statement(scale).extraCaveats.first?.contains("Up and down is the middle year its volume covers") == true)
        }
    }

    // MARK: A slice by the volumes' years, for a host whose dates can't be read

    @Test("A slice lays every row along the axis and up its volume's year, the undated in the gutter")
    func sliceLaysTheCorpusOut() throws {
        let loaded = try SemanticMapFixture.load()
        let catalogue = try Self.catalogue()
        let low = try #require(loaded.index.volumes.first?.volumeID)
        let high = try #require(loaded.index.volumes.last?.volumeID)
        let centroid = { SemanticAxis.centroid(forVolume: $0, index: loaded.index, corpus: loaded.corpus) }
        #expect(centroid(low)?.count == loaded.corpus.dims)
        #expect(centroid("frus-no-such-volume") == nil)
        guard case .axis(let axis) = SemanticMapPoles.resolve(negative: low, positive: high, isReady: true,
                                                              centroid: centroid) else {
            Issue.record("the series' first and last volumes made no axis"); return
        }
        let layout = SemanticMapSlice.layout(
            along: axis, map: loaded.map, index: loaded.index, corpus: loaded.corpus,
            yearForVolume: { SemanticMapVolumes.coverageYear(of: catalogue[$0]) })
        let extent = Int16(SemanticAxis.sliceExtent)
        #expect(layout.positions.count == loaded.map.documentCount)
        #expect(layout.positions.map(\.x).min() == -extent && layout.positions.map(\.x).max() == extent,
                "the projection is scaled to fill the slice's width")
        #expect(layout.scale.minYear < layout.scale.maxYear)

        var undated = 0
        for volume in loaded.index.volumes {
            let rows = try #require(loaded.index.rows(forVolume: volume.volumeID))
            let y: Int16
            if let year = SemanticMapVolumes.coverageYear(of: catalogue[volume.volumeID]) {
                y = Int16(clamping: Int(SemanticMapSlice.y(forYear: year, scale: layout.scale)
                                        * Float(SemanticAxis.sliceExtent)))
            } else {
                undated += rows.count
                y = Int16(clamping: Int(SemanticMapSlice.gutterY * Float(SemanticAxis.sliceExtent)))
            }
            #expect(rows.allSatisfy { abs(Int(layout.positions[$0].y) - Int(y)) <= 1 }, "\(volume.volumeID)")
        }
        #expect(layout.scale.undatedCount == undated)
    }

    @Test("A slice with no dated volume lays every row in the gutter, along the axis, with no year to tick")
    func undatedSliceLaysOutInTheGutter() throws {
        // #1986: with no volume dated, the year span's sentinels were still Int.max and Int.min, and
        // their difference trapped. The app never meets it while the manifest dates all 553 volumes;
        // a host whose catalogue gives no coverage year ended its process here.
        let loaded = try SemanticMapFixture.load()
        let layout = try SemanticMapFixture.slice(loaded, yearForVolume: { _ in nil })
        let extent = Int16(SemanticAxis.sliceExtent)
        let gutter = Int16(clamping: Int(SemanticMapSlice.gutterY * Float(SemanticAxis.sliceExtent)))
        #expect(layout.positions.count == loaded.map.documentCount)
        #expect(layout.positions.allSatisfy { $0.y == gutter }, "an undated row sits off the gutter")
        let xs = layout.positions.map { $0.x }
        #expect(xs.min() == -extent && xs.max() == extent,
                "the order along the axis, which is the slice's content, went with the years")
        #expect(layout.scale == SemanticMapSlice.Scale(minYear: 0, maxYear: 0,
                                                       undatedCount: loaded.map.documentCount,
                                                       hasDatedYears: false))
        #expect(SemanticMapSlice.tickYears(for: layout.scale).isEmpty,
                "a slice with no dated volume would label its edge with a year 0")
    }

    @Test("One dated volume sits on the dated band's lowest line, at the span's floor of a year")
    func oneDatedVolumeSitsOnTheBandsFloor() throws {
        let loaded = try SemanticMapFixture.load()
        let dated = try #require(loaded.index.volumes.dropFirst(5).first?.volumeID)
        let rows = try #require(loaded.index.rows(forVolume: dated))
        try #require(!rows.isEmpty)
        let layout = try SemanticMapFixture.slice(loaded, yearForVolume: { $0 == dated ? 1950 : nil })
        #expect(layout.scale == SemanticMapSlice.Scale(minYear: 1950, maxYear: 1950,
                                                       undatedCount: loaded.map.documentCount - rows.count))
        #expect(layout.scale.hasDatedYears)
        let floorY = SemanticMapSlice.y(forYear: 1950, scale: layout.scale)
        #expect(abs(floorY - -0.82) < 1e-6, "one year spans nothing, so the span's floor of 1 applies")
        let floor = Int16(clamping: Int(floorY * Float(SemanticAxis.sliceExtent)))
        let gutter = Int16(clamping: Int(SemanticMapSlice.gutterY * Float(SemanticAxis.sliceExtent)))
        #expect(rows.allSatisfy { layout.positions[$0].y == floor }, "the dated volume left the band's floor")
        #expect(layout.positions.indices.allSatisfy { rows.contains($0) || layout.positions[$0].y == gutter },
                "an undated row sits off the gutter")
        #expect(SemanticMapSlice.tickYears(for: layout.scale) == [1950])
    }

    @Test("The scope's sentence counts its volumes' documents on the map, and says when a scope holds none")
    func scopeSummaryNamesWholeVolumes() {
        #expect(SemanticMapColouring.scopeSummary(documents: 0, volumes: 0, ofVolumes: 553)
                == "No mapped documents in this scope.")
        #expect(SemanticMapColouring.scopeSummary(documents: 120, volumes: 2, ofVolumes: 553)
                == "In scope: all 120 documents on the map from 2 of the series’ 553 volumes.")
        #expect(SemanticMapColouring.scopeSummary(documents: 10_476, volumes: 27, ofVolumes: 553, locale: Locale(identifier: "en_US"))
                == "In scope: all 10,476 documents on the map from 27 of the series’ 553 volumes.")
        #expect(SemanticMapColouring.scopeSummary(documents: 1, volumes: 1, ofVolumes: 553)
                == "In scope: the 1 document on the map from 1 of the series’ 553 volumes.")
    }

    @Test("A region's name in a tap is its first three terms; between regions it has none")
    func regionNamesByRow() throws {
        let loaded = try SemanticMapFixture.load()
        let clusters = loaded.mapIndex.clusters
        let clustered = try #require((0..<10_000).first {
            loaded.map.placement(at: $0)?.cluster != SemanticMapArtifacts.unclustered
        })
        let between = try #require((0..<10_000).first {
            loaded.map.placement(at: $0)?.cluster == SemanticMapArtifacts.unclustered
        })
        let region = try #require(clusters.first { $0.id == Int(loaded.map.placement(at: clustered)!.cluster) })
        #expect(SemanticMapPicking.regionName(ofRow: clustered, map: loaded.map, clusters: clusters)
                == region.terms.prefix(3).joined(separator: " "))
        #expect(SemanticMapPicking.regionName(ofRow: between, map: loaded.map, clusters: clusters) == nil)
    }
}

// MARK: - SemanticMapScopeRegionsTests (L126)

/// A scope's regions as the regions table and VoiceOver's list name them (row L126): every region that holds one of the
/// scope's documents, its documents and their eras both counted in the scope, and the opening line's two counts.
///
/// Until L126 a region's documents were the scope's and its eras the whole series'. Measured on that code on
/// 2026-12-13, with the regions of five or more it listed: over the 107 subseries, 244 of 1,736 regions were said to be
/// "mostly" of an era that most of their documents in scope are not from, and 104 of 704 over the 26 presidents' terms
/// with a document on the map.
///
/// Version history:
///   1.0 — 2026-12-13: row L126 — initial implementation
@Suite("Semantic map — a scope's regions, counted in the scope (L126)")
struct SemanticMapScopeRegionsTests {

    /// The bundled manifest's entries by volume.
    private static func catalogue() throws -> [String: VolumeManifestEntry] {
        Dictionary(try testManifestEntries().map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Each region's documents in scope by era, counted again from the placements a document at a time rather than read
    /// back from the mask, with the scope's documents between regions.
    private static func recount(_ mask: SemanticMapColouring.ScopeMask, in loaded: SemanticMapFixture.Loaded,
                                eraForVolume: (String) -> CoverageEra?) throws
        -> (regions: [Int: [String: Int]], between: Int) {
        var regions: [Int: [String: Int]] = [:]
        var between = 0
        for volume in loaded.index.volumes {
            let era = eraForVolume(volume.volumeID).map { "\($0.rawValue)" } ?? "unknown"
            for row in try #require(loaded.index.rows(forVolume: volume.volumeID)) where mask.flags[row] == 0 {
                let region = try #require(loaded.map.placement(at: row)).cluster
                if region == SemanticMapArtifacts.unclustered {
                    between += 1
                } else {
                    regions[Int(region), default: [:]][era, default: 0] += 1
                }
            }
        }
        return (regions, between)
    }

    /// A subseries' scope and a president's: volumes of one era, whose regions are mostly of another in the series, and
    /// documents by their dates, from volumes of two eras.
    private static func scopes(_ loaded: SemanticMapFixture.Loaded, eraForVolume: (String) -> CoverageEra?) throws
        -> [(name: String, mask: SemanticMapColouring.ScopeMask)] {
        let subseries = Set(loaded.index.volumes.map(\.volumeID).filter { $0.hasPrefix("frus1946v") })
        try #require(!subseries.isEmpty)
        let maps = try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: loaded.mapIndex)
        let term = SemanticMapTerm(administrationID: "truman", president: "Harry S. Truman",
                                   firstDay: SeriesMapArtifacts.day(year: 1945, month: 4, day: 12),
                                   endDay: SeriesMapArtifacts.day(year: 1953, month: 1, day: 20))
        // Outside the macro: a closure that may not escape can't be passed on inside `#require`.
        let volumes = SemanticMapColouring.scopeMask(volumeIDs: subseries, map: loaded.map, index: loaded.index,
                                                     eraForVolume: eraForVolume)
        return [
            ("1946", try #require(volumes)),
            ("Truman", SemanticMapColouring.scopeMask(term: term, dates: maps.dates, map: loaded.map,
                                                      index: loaded.index,
                                                      handovers: try PresidentialHandoversTests.bundled(),
                                                      eraForVolume: eraForVolume)),
        ]
    }

    /// The control: by the eras a host gives, the whole series as a scope counts every region as the artifact does. The
    /// file's own eras are its packer's, by the same rule for a volume's years (`VolumeYears`, row L176); by the middle
    /// of each volume's documents, 93 of the 140 regions counted otherwise.
    @Test("A scope of every volume gives each region the artifact's own documents and eras")
    func everyVolumeIsTheArtifactsCount() throws {
        let loaded = try SemanticMapFixture.load()
        let catalogue = try Self.catalogue()
        let mask = try #require(SemanticMapColouring.scopeMask(
            volumeIDs: Set(loaded.index.volumes.map(\.volumeID)), map: loaded.map, index: loaded.index,
            eraForVolume: { SemanticMapVolumes.era(of: catalogue[$0]) }))
        let listed = SemanticMapLabelLayout.listedClusters(loaded.mapIndex.clusters, scope: mask)
        #expect(listed.map(\.id) == loaded.mapIndex.clusters.map(\.id))
        for (scoped, whole) in zip(listed, loaded.mapIndex.clusters) {
            #expect(scoped.documentCount == whole.documentCount, "region \(whole.id)")
            #expect(scoped.eraCounts == whole.eraCounts, "region \(whole.id)")
        }
    }

    @Test("Under a scope, the table lists every region that holds one of its documents, and counts their eras in it")
    func theTableCountsTheScope() throws {
        let loaded = try SemanticMapFixture.load()
        let catalogue = try Self.catalogue()
        let era: (String) -> CoverageEra? = { SemanticMapVolumes.era(of: catalogue[$0]) }
        let eras = CoverageEra.allCases.map(\.label)
        for (name, mask) in try Self.scopes(loaded, eraForVolume: era) {
            let expected = try Self.recount(mask, in: loaded, eraForVolume: era).regions
            let table = SemanticMapExport.regionsTable(
                clusters: SemanticMapLabelLayout.listedClusters(loaded.mapIndex.clusters, scope: mask))
            #expect(Array(table.columns.suffix(eras.count)) == eras)
            let rows = table.rows.map(\.cells)
            #expect(Set(rows.compactMap { Int($0[0]) }) == Set(expected.keys),
                    "\(name): the table's regions are not those that hold the scope's documents")
            for row in rows {
                let region = try #require(Int(row[0]))
                let counts = expected[region] ?? [:]
                let byEra = CoverageEra.allCases.map { String(counts[String($0.rawValue)] ?? 0) }
                #expect(row[2] == String(counts.values.reduce(0, +)), "\(name), region \(region): its documents")
                #expect(Array(row.suffix(eras.count)) == byEra,
                        "\(name), region \(region): its eras are not its documents' in the scope")
            }
        }
    }

    /// The table counts each region's documents in four eras, and until row L176 it said nowhere how a document gets its
    /// era: from its volume, and not from its own date (the owner's answer 831).
    @Test("The regions table says how a document gets its era, and a figure, which counts none, doesn't")
    func theTableSaysHowErasCount() throws {
        let index = try SemanticMapFixture.load().mapIndex
        let line = "Eras: a document counts in the era its volume covers, by the years in the volume’s title, not by its own "
            + "date."
        func method(frame: SemanticMapExport.FigureFrame? = nil, slice: (from: String, to: String)? = nil) -> [String] {
            SemanticMapExport.provenance(index: index, scopeLabel: nil, scopedDocumentCount: nil, lens: .era,
                                         indexedVolumeCount: 4, slice: slice, frame: frame).extraCaveats
        }
        let frame = SemanticMapExport.FigureFrame(camera: SemanticMapCamera(centre: .zero, halfExtent: 30_000),
                                                  size: CGSize(width: 1_144, height: 900), positions: [.zero],
                                                  scopeFlags: nil)
        #expect(method().filter { $0 == line }.count == 1)
        #expect(!method(frame: frame).contains(line))
        #expect(!method(frame: frame, slice: (from: "frus1861", to: "frus1969-76v01")).contains(line))
    }

    @Test("The map still names only the regions that hold enough of the scope, counted as the table counts them")
    func theMapNamesTheListsLargerRegions() throws {
        let loaded = try SemanticMapFixture.load()
        for (name, mask) in try Self.scopes(loaded, eraForVolume: { _ in nil }) {
            let listed = SemanticMapLabelLayout.listedClusters(loaded.mapIndex.clusters, scope: mask)
            let named = SemanticMapLabelLayout.labelledClusters(loaded.mapIndex.clusters, scope: mask)
            #expect(named.map(\.id) == listed.filter { $0.documentCount >= 5 }.map(\.id), "\(name)")
            #expect(named.allSatisfy { mask.regionCounts[UInt16($0.id)] == $0.documentCount }, "\(name)")
            #expect(named.count < listed.count, "\(name): no region holds fewer than five of its documents")
        }
        // Unscoped, both are the artifact's own.
        let whole = loaded.mapIndex.clusters.map(\.id)
        #expect(SemanticMapLabelLayout.listedClusters(loaded.mapIndex.clusters, scope: nil).map(\.id) == whole)
        #expect(SemanticMapLabelLayout.labelledClusters(loaded.mapIndex.clusters, scope: nil).map(\.id) == whole)
    }

    /// A tag of a few documents: the map names none of their regions, and until L126 the table had no row for them.
    @Test("A set of a few documents has its regions in the table, though the map names none of them")
    func aSmallSetHasItsRows() throws {
        let loaded = try SemanticMapFixture.load()
        let catalogue = try Self.catalogue()
        // The first document of each of three regions, and the first that sits between regions.
        var rows: [UInt16: Int] = [:]
        var between: Int?
        for row in 0..<loaded.map.documentCount where rows.count < 3 || between == nil {
            let region = try #require(loaded.map.placement(at: row)).cluster
            if region == SemanticMapArtifacts.unclustered {
                between = between ?? row
            } else if rows.count < 3, rows[region] == nil {
                rows[region] = row
            }
        }
        let keys = try ([try #require(between)] + rows.values).map { row in
            let document = try #require(loaded.index.document(at: row))
            return "\(document.volumeID)/\(document.documentID)"
        }
        let mask = SemanticMapColouring.scopeMask(documentKeys: keys, map: loaded.map, index: loaded.index,
                                                  eraForVolume: { SemanticMapVolumes.era(of: catalogue[$0]) })
        let listed = SemanticMapLabelLayout.listedClusters(loaded.mapIndex.clusters, scope: mask)
        #expect(Set(listed.map(\.id)) == Set(rows.keys.map(Int.init)))
        for region in listed {
            let row = try #require(rows[UInt16(region.id)])
            let volumeID = try #require(loaded.index.document(at: row)).volumeID
            let era = try #require(SemanticMapVolumes.era(of: catalogue[volumeID]))
            #expect(region.documentCount == 1)
            #expect(region.eraCounts == ["\(era.rawValue)": 1], "region \(region.id): one document, of one era")
        }
        #expect(SemanticMapLabelLayout.labelledClusters(loaded.mapIndex.clusters, scope: mask).isEmpty)
        let counts = SemanticMapLabelLayout.coverage(of: listed, documentCount: mask.documentCount)
        #expect(counts.inRegions == 3 && counts.between == 1)
    }

    @Test("VoiceOver's two counts are the documents in the regions it lists and those between regions, in the scope")
    func theOpeningLinesCounts() throws {
        let loaded = try SemanticMapFixture.load()
        let whole = SemanticMapLabelLayout.coverage(of: loaded.mapIndex.clusters,
                                                    documentCount: loaded.mapIndex.documentCount)
        #expect(whole.between == loaded.mapIndex.layout.unclusteredCount)
        #expect(whole.inRegions == loaded.mapIndex.documentCount - loaded.mapIndex.layout.unclusteredCount)
        for (name, mask) in try Self.scopes(loaded, eraForVolume: { _ in nil }) {
            let expected = try Self.recount(mask, in: loaded, eraForVolume: { _ in nil })
            let listed = SemanticMapLabelLayout.listedClusters(loaded.mapIndex.clusters, scope: mask)
            let counts = SemanticMapLabelLayout.coverage(of: listed, documentCount: mask.documentCount)
            #expect(counts.between == expected.between, "\(name)")
            #expect(counts.inRegions == expected.regions.values.reduce(0) { $0 + $1.values.reduce(0, +) }, "\(name)")
            #expect(counts.inRegions + counts.between == mask.documentCount, "\(name)")
        }
    }

    /// A region with the counts given, by `CoverageEra`'s raw values.
    private static func region(_ eraCounts: [String: Int]) -> SemanticMapArtifacts.Cluster {
        SemanticMapArtifacts.Cluster(id: 1, terms: [], documentCount: eraCounts.values.reduce(0, +),
                                     centreX: 0, centreY: 0, eraCounts: eraCounts)
    }

    @Test("A region is mostly of an era that holds more than half its documents, and of none otherwise")
    func mostlyIsMoreThanHalf() throws {
        #expect(SemanticMapRegionRows.eraOfMost(Self.region(["1": 2, "2": 3])) == .coldWar)
        #expect(SemanticMapRegionRows.eraOfMost(Self.region(["2": 2])) == .coldWar)
        #expect(SemanticMapRegionRows.eraOfMost(Self.region(["1": 2, "2": 2])) == nil, "two of four is half")
        #expect(SemanticMapRegionRows.eraOfMost(Self.region(["0": 2, "1": 2, "2": 1])) == nil)
        #expect(SemanticMapRegionRows.eraOfMost(Self.region(["2": 1])) == nil, "one document is not mostly anything")
        #expect(SemanticMapRegionRows.eraOfMost(Self.region(["unknown": 3, "2": 1])) == nil)
        #expect(SemanticMapRegionRows.eraOfMost(Self.region([:])) == nil)
        // Over the whole series every region has one, so VoiceOver's list of it says what it said.
        for region in try SemanticMapFixture.load().mapIndex.clusters {
            let largest = try #require(region.eraCounts.max { $0.value < $1.value }?.key)
            #expect(SemanticMapRegionRows.eraOfMost(region).map { "\($0.rawValue)" } == largest, "region \(region.id)")
        }
    }
}

// MARK: - SemanticMapScopeRecordGapTests (L77, shown first)

/// A map scoped to one of the reader's own sets keeps that set in its request (row L77 of the plan of record from
/// 2026-11-25, #2120): the gap, shown first (decision 183).
///
/// The request is Handoff's payload and the identity of the map's window on iPad (`WindowGroup(for:)`), so a scope
/// that is not in it does not travel: a tag's map handed to another device, or restored with its window, comes back
/// as the whole series. Both tests read the request's two encodings alone, its JSON and Handoff's `userInfo`, so they
/// compile on the code before L77, where each fails at the set it drops; and two maps scoped to two tags were one
/// window there, since the two requests were equal.
///
/// Version history:
///   1.0 — 2026-11-30: L77 — initial implementation, committed before the change
@Suite("Semantic map — a reader's set travels in the map's request (L77, shown first)")
struct SemanticMapScopeRecordGapTests {

    /// A tag's id, as `UUID.uuidString` writes it.
    private static let tagID = "6F1C2B9E-4A7D-4E2B-9C1F-0D3A5B7E8C21"
    /// Another tag's id.
    private static let otherTagID = "0B9D4E2A-71C3-4F8E-A6D5-2C4E6F8A0B13"

    /// A map scoped to a tag, in the request's JSON, as a window's restoration stores it.
    private static func payload(tagID: String) -> Data {
        Data("""
        {"lensRawValue":"cluster","scopeLabel":"Berlin crisis","scopeRecord":{"kind":"tag","id":"\(tagID)"}}
        """.utf8)
    }

    @Test("The request's JSON keeps the tag it is scoped to, and two tags' maps are two requests")
    func theJSONKeepsTheSet() throws {
        let request = try JSONDecoder().decode(SemanticMapRequest.self, from: Self.payload(tagID: Self.tagID))
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(request)) as? [String: Any]
        let record = try #require(encoded?["scopeRecord"] as? [String: Any],
                                  "the request dropped the tag its map is scoped to")
        #expect(record["kind"] as? String == "tag")
        #expect(record["id"] as? String == Self.tagID)
        let other = try JSONDecoder().decode(SemanticMapRequest.self, from: Self.payload(tagID: Self.otherTagID))
        #expect(request != other, "two maps scoped to two tags are one window")
    }

    @Test("Handoff's payload keeps the tag the map is scoped to")
    func theHandoffPayloadKeepsTheSet() throws {
        let sent: [AnyHashable: Any] = ["lens": "cluster", "scopeLabel": "Berlin crisis",
                                        "scopeRecordKind": "tag", "scopeRecordId": Self.tagID]
        let request = try #require(SemanticMapRequest.from(userInfo: sent))
        #expect(request.userInfo["scopeRecordKind"] as? String == "tag",
                "the continued map lost the kind of set it was scoped to")
        #expect(request.userInfo["scopeRecordId"] as? String == Self.tagID,
                "the continued map lost the set it was scoped to")
    }
}

// MARK: - SemanticMapReaderSetTests (L77)

/// A scope of the reader's own documents (row L77 of the plan of record from 2026-11-25, #2120): the kit's mask from
/// documents' keys, the scope's sentence for each kind of set, the request that carries the set, and the exports.
///
/// Version history:
///   1.0 — 2026-11-30: L77 — initial implementation
///   1.1 — 2026-12-07: row Copy-3 — the corpus statement says the scope's count once, where a set's sentence counts it
///          too, and a map figure's short plate (`mapFigurePrintsTheShortPlate`)
///   1.2 — 2026-12-07: row Copy-3, the owner's answer 287 — the short plate is the owner's text, and a scope adds its
///         own paragraph
@Suite("Semantic map — a scope of the reader's own documents (L77)")
struct SemanticMapReaderSetTests {

    /// The locale the sentences are pinned in.
    private static let locale = Locale(identifier: "en_US")

    /// A document's key, by its volume and its place among the volume's documents.
    private static func key(_ loaded: SemanticMapFixture.Loaded, volume: Int, document: Int) throws -> String {
        let volumeID = loaded.index.volumes[volume].volumeID
        let ids = try #require(loaded.index.documentIDs(forVolume: volumeID))
        return "\(volumeID)/\(ids[document])"
    }

    /// A key's row, through the index as a reveal reads it.
    private static func row(_ loaded: SemanticMapFixture.Loaded, _ key: String) throws -> Int {
        let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
        return try #require(loaded.index.row(documentID: parts[1], volumeID: parts[0]), "\(key) has no row")
    }

    // MARK: The mask

    @Test("A mask from keys lights exactly their rows, not their volumes, and counts from its flags")
    func maskLightsExactlyItsDocuments() throws {
        let loaded = try SemanticMapFixture.load()
        let keys = [try Self.key(loaded, volume: 3, document: 0), try Self.key(loaded, volume: 3, document: 2),
                    try Self.key(loaded, volume: 40, document: 1)]
        let rows = try keys.map { try Self.row(loaded, $0) }
        let mask = SemanticMapColouring.scopeMask(documentKeys: keys, map: loaded.map, index: loaded.index,
                                                  eraForVolume: { _ in nil })
        #expect(mask.flags.count == loaded.map.documentCount)
        #expect(mask.flags.indices.filter { mask.flags[$0] == 0 } == rows.sorted(),
                "the rows in scope are not exactly the keys' rows")
        #expect(mask.documentCount == 3)
        #expect(mask.volumeCount == 2)
        #expect(mask.unplacedDocumentCount == 0)
        #expect(mask.documentsByVolume == [loaded.index.volumes[3].volumeID: 2, loaded.index.volumes[40].volumeID: 1])

        // The grain is the document: the rest of each volume stays out, where a scope of its volume lights it all.
        let firstVolume = try #require(loaded.index.rows(forVolume: loaded.index.volumes[3].volumeID))
        #expect(firstVolume.filter { mask.flags[$0] == 0 }.count == 2)
        let wholeVolume = try #require(SemanticMapColouring.scopeMask(
            volumeIDs: [loaded.index.volumes[3].volumeID], map: loaded.map, index: loaded.index,
            eraForVolume: { _ in nil }))
        #expect(wholeVolume.documentCount == firstVolume.count)
        #expect(wholeVolume.documentsByVolume.isEmpty, "a scope of volumes keeps no count by volume")

        // The regions' counts, rebuilt from the placements by hand rather than read back from the mask.
        var expected: [UInt16: Int] = [:]
        for row in rows {
            let cluster = try #require(loaded.map.placement(at: row)).cluster
            if cluster != SemanticMapArtifacts.unclustered { expected[cluster, default: 0] += 1 }
        }
        #expect(mask.regionCounts == expected)
    }

    @Test("A key with no row is counted, never dropped and never widening the scope; a key twice counts once")
    func keysWithNoRowAreCounted() throws {
        let loaded = try SemanticMapFixture.load()
        let placed = try Self.key(loaded, volume: 7, document: 0)
        let volumeID = loaded.index.volumes[7].volumeID
        let keys = [placed, placed,
                    "frus-no-such-volume/d1",   // a volume the artifact does not place
                    "\(volumeID)/d999999",      // a document past the volume's rows
                    "no-slash",                 // names no document
                    ""]
        let mask = SemanticMapColouring.scopeMask(documentKeys: keys, map: loaded.map, index: loaded.index,
                                                  eraForVolume: { _ in nil })
        #expect(mask.documentCount == 1)
        #expect(mask.volumeCount == 1)
        #expect(mask.unplacedDocumentCount == 4)
        #expect(mask.flags.filter { $0 == 0 }.count == 1)
        #expect(mask.documentsByVolume == [volumeID: 1], "a key given twice counted twice in its volume")
    }

    @Test("No documents is a scope of nothing, never the whole series")
    func noDocumentsIsAScope() throws {
        let loaded = try SemanticMapFixture.load()
        for keys in [[], ["frus-no-such-volume/d1"]] {
            let mask = SemanticMapColouring.scopeMask(documentKeys: keys, map: loaded.map, index: loaded.index,
                                                      eraForVolume: { _ in nil })
            #expect(mask.flags.count == loaded.map.documentCount)
            #expect(mask.flags.allSatisfy { $0 == 1 }, "\(keys): a set with nothing on the map lit a row")
            #expect(mask.documentCount == 0 && mask.volumeCount == 0 && mask.regionCounts.isEmpty)
            #expect(mask.unplacedDocumentCount == keys.count)
        }
        // A scope of volumes names no document, so none is unplaced.
        let volumes = try #require(SemanticMapColouring.scopeMask(
            volumeIDs: [loaded.index.volumes[0].volumeID, "frus-no-such-volume"], map: loaded.map, index: loaded.index,
            eraForVolume: { _ in nil }))
        #expect(volumes.unplacedDocumentCount == 0)
    }

    // MARK: The sentence

    /// A mask of `documents` in `volumes`, `unplaced` of the set's documents having no point, `byVolume` its documents
    /// on the map by volume.
    private static func mask(_ documents: Int, in volumes: Int, unplaced: Int = 0,
                             byVolume: [String: Int] = [:]) -> SemanticMapColouring.ScopeMask {
        SemanticMapColouring.ScopeMask(flags: [], documentCount: documents, volumeCount: volumes,
                                       regionEraCounts: [:], unplacedDocumentCount: unplaced,
                                       documentsByVolume: byVolume)
    }

    /// The sentence for `kind` read from `source`, over `mask`, on a device that has indexed `indexed`.
    private static func sentence(_ kind: SemanticMapScopeRecord.Kind, _ source: SemanticMapScopeReading.Source,
                                 _ mask: SemanticMapColouring.ScopeMask, indexed: Set<String>? = nil) -> String {
        SemanticMapColouring.scopeSummary(reading: SemanticMapScopeReading(kind: kind, documentKeys: [], source: source),
                                          mask: mask, indexedVolumeIDs: indexed, locale: locale)
    }

    @Test("Each kind of set names its own documents, never whole volumes, and says what has no point")
    func eachKindsSentence() {
        #expect(Self.sentence(.tag, .record, Self.mask(12, in: 3))
                == "In scope: the tag’s 12 documents on the map, in 3 volumes.")
        #expect(Self.sentence(.collection, .record, Self.mask(1, in: 1))
                == "In scope: the collection’s 1 document on the map, in 1 volume.")
        #expect(Self.sentence(.workingCorpus, .record, Self.mask(1_234, in: 40, unplaced: 2))
                == "In scope: the working corpus’s 1,234 documents on the map, in 40 volumes. "
                + "Of its documents, 2 have no point on the map.")
        #expect(Self.sentence(.tag, .record, Self.mask(3, in: 2, unplaced: 1))
                == "In scope: the tag’s 3 documents on the map, in 2 volumes. One of its documents has no point on the map.")
        #expect(Self.sentence(.tag, .record, Self.mask(0, in: 0, unplaced: 2))
                == "No mapped documents in this scope. Of its documents, 2 have no point on the map.")
        #expect(Self.sentence(.collection, .record, Self.mask(0, in: 0)) == "No mapped documents in this scope.")
        for kind in SemanticMapScopeRecord.Kind.allCases {
            #expect(!Self.sentence(kind, .record, Self.mask(5, in: 2)).contains("whole volumes"), "\(kind)")
        }
    }

    @Test("A search says how many volumes it ran over, and that only its first results are in scope where it stopped")
    func aSearchsSentence() {
        #expect(Self.sentence(.savedSearch, .search(searchedVolumes: 40, keptFirst: nil), Self.mask(5, in: 2))
                == "In scope: the saved search’s 5 documents on the map, in 2 volumes. "
                + "The search ran over the 40 volumes indexed on this device.")
        #expect(Self.sentence(.savedSearch, .search(searchedVolumes: 1, keptFirst: 1_000), Self.mask(1_000, in: 1))
                == "In scope: the saved search’s 1,000 documents on the map, in 1 volume. "
                + "The search ran over the 1 volume indexed on this device. Only its first 1,000 results are in scope.")
        #expect(Self.sentence(.savedSearch, .search(searchedVolumes: 0, keptFirst: nil), Self.mask(0, in: 0))
                == "No mapped documents in this scope. No volume is indexed on this device, so the search found nothing.")
        // A collection linked to a saved search is read by its search, and named as a collection.
        #expect(Self.sentence(.collection, .search(searchedVolumes: 2, keptFirst: nil), Self.mask(3, in: 1))
                == "In scope: the collection’s 3 documents on the map, in 1 volume. "
                + "The search ran over the 2 volumes indexed on this device.")
    }

    @Test("Where some of a set's documents on the map are in volumes not indexed here, the line says a word cloud does not count them")
    func theLineSaysWhyAWordCloudCountsFewer() {
        // Two of the tag's documents on the map are in vA, indexed here, and one in vB, which is not: a word cloud of
        // the tag counts two where the map draws three (decision 355).
        let mask = Self.mask(3, in: 2, byVolume: ["vA": 2, "vB": 1])
        #expect(Self.sentence(.tag, .record, mask, indexed: ["vA"])
                == "In scope: the tag’s 3 documents on the map, in 2 volumes. "
                + "One of them is in a volume not indexed on this device, so a word cloud does not count it.")
        #expect(Self.sentence(.tag, .record, mask, indexed: [])
                == "In scope: the tag’s 3 documents on the map, in 2 volumes. "
                + "Of them, 3 are in volumes not indexed on this device, so a word cloud does not count them.")
        // Every volume indexed, or a host that counts no word cloud: nothing to say.
        #expect(Self.sentence(.tag, .record, mask, indexed: ["vA", "vB"])
                == "In scope: the tag’s 3 documents on the map, in 2 volumes.")
        #expect(Self.sentence(.tag, .record, mask) == "In scope: the tag’s 3 documents on the map, in 2 volumes.")
        // After the first sentence and before the documents with no point, and grouped for the locale.
        #expect(Self.sentence(.workingCorpus, .record,
                              Self.mask(2_000, in: 9, unplaced: 1, byVolume: ["vA": 766, "vB": 1_234]), indexed: ["vA"])
                == "In scope: the working corpus’s 2,000 documents on the map, in 9 volumes. "
                + "Of them, 1,234 are in volumes not indexed on this device, so a word cloud does not count them. "
                + "One of its documents has no point on the map.")
    }

    @Test("A set that has gone, or whose search could not run, says so, and gives no count")
    func goneAndFailedSentences() {
        let none = Self.mask(0, in: 0)
        #expect(Self.sentence(.tag, .gone, none)
                == "This tag has been deleted, here or on another device, so nothing is in scope.")
        #expect(Self.sentence(.collection, .gone, none)
                == "This collection has been deleted, here or on another device, so nothing is in scope.")
        #expect(Self.sentence(.workingCorpus, .gone, none)
                == "This working corpus has been deleted, here or on another device, so nothing is in scope.")
        #expect(Self.sentence(.savedSearch, .gone, none)
                == "This saved search has been deleted, here or on another device, so nothing is in scope.")
        #expect(Self.sentence(.collection, .linkedSearchGone, none)
                == "The saved search this collection follows has been deleted, so nothing is in scope.")
        #expect(Self.sentence(.savedSearch, .searchFailed, none)
                == "The saved search could not run on this device, so nothing is in scope.")
    }

    // MARK: The request

    @Test("The request carries the set by its record in both encodings, and an older payload reads without it")
    func theRequestCarriesTheRecord() throws {
        let record = SemanticMapScopeRecord(kind: .workingCorpus, id: UUID())
        let request = SemanticMapRequest(volumeIDs: nil, scopeLabel: "Berlin, 1961", lensRawValue: "era",
                                         scopeRecord: record)
        let decoded = try JSONDecoder().decode(SemanticMapRequest.self, from: JSONEncoder().encode(request))
        #expect(decoded == request)
        #expect(decoded.scopeRecord?.kind == .workingCorpus)
        let continued = try #require(SemanticMapRequest.from(userInfo: request.userInfo))
        #expect(continued == request)
        #expect(request.userInfo["scopeRecordKind"] as? String == "workingCorpus")

        // A payload written before L77 decodes with no record, and opens the map it opened.
        let older = try JSONDecoder().decode(SemanticMapRequest.self, from: Data(
            #"{"lensRawValue":"cluster","volumeIDs":["frus1861"],"scopeLabel":"One volume"}"#.utf8))
        #expect(older.scopeRecord == nil)
        #expect(older == SemanticMapRequest(volumeIDs: ["frus1861"], scopeLabel: "One volume", lensRawValue: "cluster"))
        let olderInfo = try #require(SemanticMapRequest.from(userInfo: ["lens": "cluster", "volumeIds": ["frus1861"]]))
        #expect(olderInfo.scopeRecord == nil)

        // The record is part of the window's identity: another set, or another kind, is another map.
        #expect(request != SemanticMapRequest(volumeIDs: nil, scopeLabel: "Berlin, 1961", lensRawValue: "era",
                                              scopeRecord: SemanticMapScopeRecord(kind: .workingCorpus, id: UUID())))
        #expect(request != SemanticMapRequest(volumeIDs: nil, scopeLabel: "Berlin, 1961", lensRawValue: "era",
                                              scopeRecord: SemanticMapScopeRecord(kind: .tag, id: record.id)))
    }

    @Test("A kind this build does not have still decodes, and a record with a broken id is not read")
    func unknownKindsAndBrokenIDs() throws {
        let id = UUID().uuidString
        let newer = try JSONDecoder().decode(SemanticMapRequest.self, from: Data(
            #"{"lensRawValue":"cluster","scopeRecord":{"kind":"subjectSet","id":"\#(id)"}}"#.utf8))
        let record = try #require(newer.scopeRecord)
        #expect(record.kind == nil)
        #expect(record.kindRawValue == "subjectSet")
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(newer)) as? [String: Any]
        #expect((encoded?["scopeRecord"] as? [String: Any])?["kind"] as? String == "subjectSet",
                "the kind was not written back as it was read")
        let continued = try #require(SemanticMapRequest.from(userInfo: [
            "lens": "cluster", "scopeRecordKind": "subjectSet", "scopeRecordId": id]))
        #expect(continued.scopeRecord?.kindRawValue == "subjectSet")

        for broken: [AnyHashable: Any] in [["lens": "cluster", "scopeRecordKind": "tag", "scopeRecordId": "not-a-uuid"],
                                            ["lens": "cluster", "scopeRecordKind": "tag"],
                                            ["lens": "cluster", "scopeRecordId": id]] {
            #expect(SemanticMapRequest.from(userInfo: broken)?.scopeRecord == nil, "\(broken)")
        }
    }

    // MARK: The exports

    /// Re-taken at row Copy-3 (decision 9): a set's sentence counts the scope's documents, "the tag’s 3 documents", so
    /// the statement before it no longer says "The current scope covers 3 of those documents" as well (rule 18). A
    /// scope of volumes has no sentence of its own, and its statement keeps the count.
    ///
    /// Re-taken at row L126: the statement said that every count in the export was taken inside the scope, above a line
    /// that counts the whole map's regions. The table says what it counts, and a figure, of the map or a slice, gives
    /// the scope's count or its sentence and claims nothing of its counts.
    @Test("Both exports carry a set's sentence, which counts the scope; the table says what it counts, and a figure claims nothing")
    func exportsCarryTheSentence() throws {
        let loaded = try SemanticMapFixture.load()
        let sentence = "In scope: the tag’s 3 documents on the map, in 2 volumes."
        let frame = SemanticMapExport.FigureFrame(
            camera: SemanticMapCamera(centre: .zero, halfExtent: Float(loaded.mapIndex.gridExtent)),
            size: CGSize(width: 1_144, height: 900), positions: [], scopeFlags: nil)
        let statement = { (description: String?, count: Int?, frame: SemanticMapExport.FigureFrame?,
                           slice: (from: String, to: String)?) in
            SemanticMapExport.provenance(
                index: loaded.mapIndex, scopeLabel: "Berlin crisis", scopedDocumentCount: count, lens: .cluster,
                indexedVolumeCount: 4, slice: slice, frame: frame, scopeDescription: description,
                locale: Locale(identifier: "en_US"))
        }
        // The map supplies its own corpus statement, which the caveat prints in place of the device-limited default.
        let whole = try #require(statement(nil, nil, nil, nil).corpusStatement)
        #expect(whole.hasSuffix("Only the 4 volumes indexed on this device can be opened from it."))
        let table = statement(sentence, 3, nil, nil)
        #expect(table.corpusStatement
                == whole + " This table counts only documents inside the current scope. " + sentence)
        #expect(table.scopeLabel == "Berlin crisis")
        #expect(statement(nil, 3, nil, nil).corpusStatement
                == whole + " The current scope covers 3 of those documents, and this table counts only documents inside it.")
        for slice in [nil, (from: "FRUS, 1946, vol. VI", to: "FRUS, 1961–1963, vol. XIV")] {
            #expect(statement(nil, nil, frame, slice).corpusStatement == whole)
            #expect(statement(sentence, 3, frame, slice).corpusStatement == whole + " " + sentence)
            #expect(statement(nil, 3, frame, slice).corpusStatement
                    == whole + " The current scope covers 3 of those documents.")
        }
    }

    // MARK: The short plate (row Copy-3)

    /// D1 and the owner's answer 287: a figure's plate is the owner's two paragraphs, what the figure covers on the
    /// day the map counted its documents and how to read position, then who placed the documents in regions and who
    /// named them; a scope adds a paragraph that says what the figure colors of it and which regions it names; the
    /// facts line names the lens; the sources are one line (answer 288); and the CSV keeps the whole method. A
    /// slice keeps the method block, because the plate's map has no axis and a slice has two.
    @Test("A map figure prints the short plate, its coverage on the day the map counted it, and the CSV the method")
    func mapFigurePrintsTheShortPlate() throws {
        let index = try SemanticMapFixture.load().mapIndex
        let english = Locale(identifier: "en_US")
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: index.generated, locale: english))
        let documents = index.documentCount.formatted(.number.locale(english))
        let inRegions = (index.documentCount - index.layout.unclusteredCount).formatted(.number.locale(english))
        let whole = SemanticMapExport.provenance(index: index, scopeLabel: nil, scopedDocumentCount: nil,
                                                 lens: .cluster, indexedVolumeCount: 4, figureTitle: "Semantic map",
                                                 locale: english)
        let plate = try #require(whole.plate)
        #expect(plate.paragraphs == [
            "The figure covers all \(documents) documents FRUS Explorer counted in the series on \(day). The map has no "
                + "axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart "
                + "regions means nothing.",
            "An AI model and a clustering algorithm measured the entire FRUS corpus and placed \(inRegions) documents in "
                + "similarity clusters, represented on the map as colored regions. These clusters reflect a computational "
                + "measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most "
                + "distinctive words in a sample of its documents.",
        ])
        #expect(plate.scope.isEmpty)
        #expect(plate.coloring == SemanticMapLens.cluster.plateColoring)
        let lines = whole.plateLines
        #expect(lines.map(\.role) == [.title, .facts, .caveat, .caveat, .attribution, .dataPointer])
        #expect(lines[1].text.contains("Colored by semantic-map region"))
        #expect(lines[4].text == ProvenanceStatement.plateSourceLine(for: whole.sources))
        #expect(lines[4].text == "Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).")
        #expect(lines[5].text == AnalyticsProvenance.plateMethodPointer)
        #expect(AnalyticsProvenance.plateMethodPointer
            == "The full method is in the CSV export and the exported image’s metadata.")
        let onPlate = lines.map(\.text).joined(separator: " ")
        for kept in ["experimental", "Method:", "Frame:", "Map data:"] {
            #expect(!onPlate.contains(kept), "the plate prints \(kept), which the CSV keeps")
        }
        // The CSV keeps the whole method, its counts grouped and the day the map counted them named. Since row 1.1's copy
        // pass it names the day the map's data was made, and no digest (the owner's answer 387), and states the method
        // in sentences read from the index's notes (answer 386), which the bundled index must stay in the form of.
        let csv = whole.csvPreambleLines.joined(separator: "\n")
        #expect(csv.contains("The semantic map is experimental."))
        #expect(csv.contains("Map data: made on \(day), from a fixed random seed, so the same data always draws the same map."))
        #expect(!csv.contains(index.provenanceDigest), "a digest is machine detail (rule 14)")
        #expect(SemanticMapExport.MethodSteps(index.layout) != nil,
                "the bundled index's notes are no longer in the form the method's sentences read: \(index.layout)")
        #expect(csv.contains("Method: each document’s \(index.layout.sourceDims.formatted(.number.locale(english)))-dimension embedding"))
        #expect(csv.contains("the map covers all \(documents) documents FRUS Explorer counted in the published series on \(day)"))
        #expect(csv.contains("regions cover \(inRegions) documents."))
        // Under a scope: the series' paragraphs, then the scope's own, after the body and before the source line;
        // under any lens but the regions', the regions are named rather than colored.
        let corpus = SemanticMapPlateScope.set(.workingCorpus, name: "Berlin")
        let scoped = try #require(SemanticMapExport.provenance(
            index: index, scopeLabel: "Berlin", scopedDocumentCount: 963, lens: .era, indexedVolumeCount: 4,
            figureTitle: "Semantic map", plateScope: corpus, locale: english).plate)
        #expect(scoped.paragraphs[0] == plate.paragraphs[0])
        #expect(scoped.paragraphs[1].contains("similarity clusters, represented on the map as named regions."))
        #expect(scoped.scope == ["This figure only colors the 963 documents in the working corpus “Berlin.”",
                                 "It names only their regions."])
        #expect(scoped.coloring == "Colored by era")
        let scopedLines = SemanticMapExport.provenance(
            index: index, scopeLabel: "Berlin", scopedDocumentCount: 963, lens: .era, indexedVolumeCount: 4,
            figureTitle: "Semantic map", plateScope: corpus, locale: english).plateLines
        #expect(scopedLines.map(\.role) == [.title, .facts, .caveat, .caveat, .caveat, .attribution, .dataPointer])
        #expect(scopedLines[4].text == scoped.scope.joined(separator: " "))
        // A scope too small to name a region says nothing of names; an empty one colors none; a host that passes no
        // scope of its own is stated by its label.
        func scope(_ count: Int, _ plateScope: SemanticMapPlateScope?) throws -> [String] {
            try #require(SemanticMapExport.provenance(
                index: index, scopeLabel: "Berlin", scopedDocumentCount: count, lens: .cluster, indexedVolumeCount: 4,
                figureTitle: "Semantic map", plateScope: plateScope, locale: english).plate).scope
        }
        #expect(try scope(4, corpus) == ["This figure only colors the 4 documents in the working corpus “Berlin.”"])
        #expect(try scope(0, corpus) == ["None of the documents is in the working corpus “Berlin,” so this figure colors none."])
        #expect(try scope(12, nil).first == "This figure only colors the 12 documents in “Berlin.”")
        #expect(try scope(12, .volumes(name: "1961–1963", volumeCount: 27)).first
            == "This figure only colors the 12 documents in the 27 volumes of “1961–1963.”")
        #expect(try scope(12, .set(.tag, name: "Cuba")).first == "This figure only colors the 12 documents tagged “Cuba.”")
        // A term, by L168's days: it ends on the day its successor took office, named by surname. Until L168 it ended the
        // day before.
        let kennedy = SemanticMapTerm(administrationID: "kennedy", president: "John F. Kennedy",
                                      firstDay: SeriesMapArtifacts.day(year: 1961, month: 1, day: 20),
                                      endDay: SeriesMapArtifacts.day(year: 1963, month: 11, day: 22))
        #expect(try scope(10_376, .term(kennedy, successor: "Lyndon B. Johnson")).first
            == "This figure only colors the 10,376 documents dated in the Kennedy administration, from January 20, 1961, "
            + "to November 22, 1963, the day Johnson took office.")
        #expect(SemanticMapPlateScope.surname("Joseph R. Biden Jr.") == "Biden")
        #expect(SemanticMapPlateScope.surname("George H. W. Bush") == "Bush")
        // Row Copy-5 (decision 632): a slice prints a plate of its own. Until then it printed the method block, since
        // the map's sentence that it has no axis is false of a slice.
        func slice(_ lens: SemanticMapLens, count: Int? = nil) -> AnalyticsProvenance {
            SemanticMapExport.provenance(
                index: index, scopeLabel: count == nil ? nil : "Berlin", scopedDocumentCount: count, lens: lens,
                indexedVolumeCount: 4, figureTitle: "Semantic map",
                slice: (from: "frus1961-63v05", to: "frus1961-63v14"),
                frame: SemanticMapExport.FigureFrame(camera: SemanticMapCamera(centre: .zero, halfExtent: 30_000),
                                                     size: CGSize(width: 1_144, height: 900),
                                                     positions: [.zero], scopeFlags: nil),
                plateScope: count == nil ? nil : corpus, locale: english)
        }
        let sliced = try #require(slice(.cluster).plate)
        #expect(sliced.paragraphs.count == 2)
        #expect(sliced.paragraphs[0].hasPrefix("The figure covers all \(documents) documents FRUS Explorer counted"))
        #expect(sliced.paragraphs[0].contains("leans in meaning from frus1961-63v05 toward frus1961-63v14."))
        #expect(sliced.paragraphs[0].contains("Up and down is the middle year its volume covers"))
        #expect(!sliced.paragraphs.joined().contains("no axis"))
        #expect(sliced.paragraphs[1].contains("similarity clusters"))
        // Under another lens the facts line names the colors, and the plate says nothing of regions.
        let byEra = try #require(slice(.era).plate)
        #expect(!byEra.paragraphs[1].contains("similarity clusters"))
        // Under a scope it says what the figure colors, and not which regions it names: a slice names none.
        let scopedSlice = try #require(slice(.cluster, count: 963).plate)
        #expect(scopedSlice.scope == ["This figure only colors the 963 documents in the working corpus “Berlin.”"])
        // Its method opens on the slice's sentence, and leaves out the map's position and frame, false of a slice.
        let method = slice(.cluster).extraCaveats
        #expect(method.first?.hasPrefix("Slice: in place of the map, this figure lays the documents out") == true)
        #expect(method.first?.contains("from frus1961-63v05 toward frus1961-63v14") == true)
        #expect(!method.contains { $0.hasPrefix("How to read position") || $0.hasPrefix("Frame:") })
        #expect(method.contains { $0.hasPrefix("The semantic map is experimental.") })
    }

    /// Five documents of a layout, for the figures below: three within 1,000 units of the middle, and two far from it.
    private static let places: [SIMD2<Int16>] = [SIMD2(0, 0), SIMD2(1_000, 500), SIMD2(-1_000, -500),
                                                 SIMD2(20_000, 0), SIMD2(-20_000, 10_000)]

    /// A figure's frame over ``places`` on the app's plate: at 2,000 units of half-extent around the middle it shows
    /// three of the five, at 30,000 all of them.
    ///
    /// - Parameters:
    ///   - centre: Where the camera looks.
    ///   - halfExtent: The camera's half-extent.
    ///   - regions: How many regions the figure names.
    ///   - inScope: The rows in scope, or `nil` for no scope.
    /// - Returns: The frame.
    private static func frame(at centre: SIMD2<Float> = .zero, halfExtent: Float, regions: Int = 3,
                              inScope: Set<Int>? = nil) -> SemanticMapExport.FigureFrame {
        SemanticMapExport.FigureFrame(
            camera: SemanticMapCamera(centre: centre, halfExtent: halfExtent), size: CGSize(width: 1_144, height: 900),
            labelledRegionCount: regions, positions: places,
            scopeFlags: inScope.map { rows in places.indices.map { rows.contains($0) ? 0 : 1 } })
    }

    /// A figure follows the zoom (decision 381), and its caption opened "The figure covers all 314,616 documents"
    /// whatever the zoom (#2213). The words are the owner's (answer 567).
    @Test("A zoomed figure of the map says that it shows a part, and how many of the documents")
    func zoomedMapFigureSaysItIsAPart() throws {
        let english = Locale(identifier: "en_US")
        let index = try SemanticMapFixture.load().mapIndex
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: index.generated, locale: english))
        let documents = "\(index.documentCount.formatted(.number.locale(english))) documents"
        func statement(_ frame: SemanticMapExport.FigureFrame?, slice: Bool = false) -> AnalyticsProvenance {
            SemanticMapExport.provenance(
                index: index, scopeLabel: nil, scopedDocumentCount: nil, lens: .cluster, indexedVolumeCount: 4,
                figureTitle: "Semantic map", slice: slice ? (from: "frus1961-63v05", to: "frus1961-63v14") : nil,
                frame: frame, locale: english)
        }
        func opening(_ frame: SemanticMapExport.FigureFrame?, slice: Bool = false) throws -> String {
            try #require(statement(frame, slice: slice).plate?.paragraphs.first)
        }
        let whole = "The figure covers all \(documents) FRUS Explorer counted in the series on \(day). "
        let part = { (count: String, what: String) in
            "The figure shows part of the \(what), with \(count) of the \(documents) FRUS Explorer counted in the series "
                + "on \(day). "
        }
        let position = "The map has no axis, scale, or origin. Documents near each other are alike in meaning, but "
            + "distance between far-apart regions means nothing."
        #expect(try opening(Self.frame(halfExtent: 30_000)) == whole + position)
        #expect(try opening(Self.frame(halfExtent: 2_000)) == part("3", "map") + position)
        // Moved off every document.
        #expect(try opening(Self.frame(at: SIMD2(-29_000, -21_000), halfExtent: 900)) == part("none", "map") + position)
        // A table, or a host that gives no frame.
        #expect(try opening(nil) == whole + position)
        // A slice is a layout of its own, whose sides and scatter a zoom crops as readily as its documents, so its caption
        // counts the documents and names no layout (row L169; the owner's answer 728).
        let across = "Left to right is how far each document leans in meaning from frus1961-63v05 toward frus1961-63v14."
        #expect(try opening(Self.frame(halfExtent: 30_000), slice: true).hasPrefix(whole + across))
        // The approved forms are three: several documents in view, one, and none.
        let views: [(count: String, centre: SIMD2<Float>, halfExtent: Float)] = [
            ("3", .zero, 2_000), ("1", SIMD2(20_000, 0), 900), ("none", SIMD2(-29_000, -21_000), 900),
        ]
        for view in views {
            #expect(try opening(Self.frame(at: view.centre, halfExtent: view.halfExtent), slice: true).hasPrefix(
                "The figure shows \(view.count) of the \(documents) FRUS Explorer counted in the series on \(day). " + across))
        }

        // The method, which an image's metadata holds in place of the plate. 2,000 units of half-extent are 5,084 by
        // 4,000 on a plate of 1,144 by 900. The words are the cross-references' own (row L169; the owner's answer 728).
        func frameLine(_ frame: SemanticMapExport.FigureFrame) -> String? {
            statement(frame).extraCaveats.first { $0.hasPrefix("Frame:") }
        }
        func partLine(_ count: String, at place: String, _ size: String) -> String {
            "Frame: the figure shows part of the map, with \(count) of its \(documents). The figure is centered at \(place) on "
                + "the map’s own grid, which runs from -30,000 to 30,000 each way. It is \(size) high. These numbers only "
                + "record which part of the map is shown."
        }
        #expect(frameLine(Self.frame(halfExtent: 2_000)) == partLine("3", at: "0 across and 0 up", "5,084 units wide and 4,000"))
        // The camera's own center, with its sign.
        #expect(frameLine(Self.frame(at: SIMD2(-500, 250), halfExtent: 2_000))
            == partLine("3", at: "-500 across and 250 up", "5,084 units wide and 4,000"))
        // One document in view, and then the camera moved off every one.
        #expect(frameLine(Self.frame(at: SIMD2(20_000, 0), halfExtent: 900))
            == partLine("1", at: "20,000 across and 0 up", "2,288 units wide and 1,800"))
        #expect(frameLine(Self.frame(at: SIMD2(-29_000, -21_000), halfExtent: 900))
            == partLine("none", at: "-29,000 across and -21,000 up", "2,288 units wide and 1,800"))
        // At 30,000, the app's own frame for the whole map, which the sentence missed while it asked for 32,768.
        #expect(frameLine(Self.frame(halfExtent: 30_000)) == "Frame: the figure shows the whole map.")
    }

    /// Under a scope, a zoomed figure can leave some or all of the scope outside (#2213): its plate says how many of the
    /// scope's documents it shows, or that it shows none, and it says which regions it names only where it names one.
    @Test("A zoomed figure of the map says how much of its scope it shows")
    func zoomedMapFigureCountsItsScope() throws {
        let index = try SemanticMapFixture.load().mapIndex
        func scope(_ count: Int, _ frame: SemanticMapExport.FigureFrame,
                   _ plateScope: SemanticMapPlateScope = .set(.workingCorpus, name: "Berlin"),
                   slice: Bool = false) throws -> [String] {
            try #require(SemanticMapExport.provenance(
                index: index, scopeLabel: "Berlin", scopedDocumentCount: count, lens: .cluster, indexedVolumeCount: 4,
                figureTitle: "Semantic map", slice: slice ? (from: "frus1961-63v05", to: "frus1961-63v14") : nil,
                frame: frame, plateScope: plateScope, locale: Locale(identifier: "en_US")).plate).scope
        }
        // Rows 0 to 2 are in view at 2,000 units, rows 3 and 4 are not.
        #expect(try scope(2, Self.frame(halfExtent: 2_000, inScope: [0, 1]))
            == ["This figure only colors the 2 documents in the working corpus “Berlin.”"])
        #expect(try scope(2, Self.frame(halfExtent: 2_000, inScope: [0, 3]))
            == ["This figure only colors the 2 documents in the working corpus “Berlin,” and shows 1 of them."])
        #expect(try scope(2, Self.frame(halfExtent: 2_000, inScope: [3, 4]))
            == ["This figure does not show the 2 documents in the working corpus “Berlin,” so it colors none."])
        // A name that ends in a question mark takes no comma after it, and a term's own commas stand.
        #expect(try scope(2, Self.frame(halfExtent: 2_000, inScope: [0, 3]), .set(.tag, name: "Who Lost China?"))
            == ["This figure only colors the 2 documents tagged “Who Lost China?” and shows 1 of them."])
        let kennedy = SemanticMapTerm(administrationID: "kennedy", president: "John F. Kennedy",
                                      firstDay: SeriesMapArtifacts.day(year: 1961, month: 1, day: 20),
                                      endDay: SeriesMapArtifacts.day(year: 1963, month: 11, day: 22))
        #expect(try scope(2, Self.frame(halfExtent: 2_000, inScope: [0, 3]),
                          .term(kennedy, successor: "Lyndon B. Johnson"))
            == ["This figure only colors the 2 documents dated in the Kennedy administration, from January 20, 1961, to "
                + "November 22, 1963, the day Johnson took office, and shows 1 of them."])
        // A scope large enough to name regions: the second sentence only where the figure names one.
        let colors = "This figure only colors the 963 documents in the working corpus “Berlin,” and shows 1 of them."
        #expect(try scope(963, Self.frame(halfExtent: 2_000, regions: 2, inScope: [0, 3]))
            == [colors, "It names only their regions."])
        #expect(try scope(963, Self.frame(halfExtent: 2_000, regions: 0, inScope: [0, 3])) == [colors])
        #expect(try scope(963, Self.frame(halfExtent: 2_000, regions: 0, inScope: [0, 3]), slice: true) == [colors])
        // None of the scope's documents on the map at all reads the same at any zoom.
        #expect(try scope(0, Self.frame(halfExtent: 2_000, inScope: []))
            == ["None of the documents is in the working corpus “Berlin,” so this figure colors none."])
    }

    /// A figure zoomed in to a part that holds none of a small scope's documents draws no marker, so it explains none.
    @Test("A figure that shows none of its scope explains no marker")
    func zoomedFigureExplainsOnlyTheMarkersItDraws() {
        #expect(SemanticMapMarkers.explainedCount(2, in: Self.frame(halfExtent: 2_000, inScope: [0, 3])) == 2)
        #expect(SemanticMapMarkers.explainedCount(2, in: Self.frame(halfExtent: 2_000, inScope: [3, 4])) == 0)
        #expect(SemanticMapMarkers.explainedCount(0, in: Self.frame(halfExtent: 2_000)) == 0)
    }
}

// MARK: - SemanticMapKindTests

/// One kind of volume shown alone on the maps (row L217, the owner's answer 1126): which kinds a lens offers, the mask of one, and
/// what the key, the exports and a saved corpus say of it.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
@Suite("Semantic map — one kind of volume shown alone (L217)")
struct SemanticMapKindTests {

    private static let english = Locale(identifier: "en_US")

    /// The bundled map colored by archival category, and each volume's category by the kit's rule.
    private static func byCategory() throws -> (map: SemanticMapFixture.Loaded, colours: [UInt8], category: [String: SourceProvenanceCategory]) {
        let loaded = try SemanticMapFixture.load()
        let category = SemanticMapVolumes.dominantProvenance(byVolume: try SemanticMapFixture.provenanceByVolume())
        let colours = SemanticMapColouring.indices(for: .provenance, map: loaded.map, index: loaded.index, eraForVolume: { _ in nil },
                                                   isDownloaded: { _ in false }, provenanceForVolume: { category[$0] })
        return (loaded, colours, category)
    }

    @Test("The menu offers each kind that a lens's key names, by its own name, and the regions' lens none")
    func eachLensOffersItsKey() {
        for lens in SemanticMapLens.allCases {
            let slots = lens.kinds.map { Int($0.slot) }
            #expect(lens.kinds.allSatisfy { $0.lens == lens } && Set(slots).count == slots.count, "\(lens.displayName)")
            for place in LibraryPlace.allCases { #expect(lens.kinds.map { $0.name(for: place) } == slots.map { lens.legend(for: place)[$0] }) }
            #expect(lens.kinds.map(\.shortName) == slots.map { lens.keyNames[$0] })
            #expect(lens.kinds.isEmpty == lens.allKindsName.isEmpty && lens.kinds.isEmpty == lens.kindsName.isEmpty)
        }
        #expect(SemanticMapLens.cluster.kinds.isEmpty, "a region's name is on the map")
        #expect(SemanticMapLens.provenance.kinds.map(\.slot) == Array(1...11), "a volume with too few source notes is no kind of source")
        #expect(SemanticMapLens.allCases.map(\.allKindsName) == ["", "All Eras", "All Volumes", "All Sources"])
    }

    @Test("A kind goes into a request by a name of its own, and an unknown name is no kind")
    func namesInARequest() throws {
        let kinds = SemanticMapLens.allCases.flatMap(\.kinds)
        #expect(Set(kinds.map(\.rawValue)).count == kinds.count)
        for kind in kinds { #expect(SemanticMapKind(rawValue: kind.rawValue) == kind) }
        #expect(SemanticMapKind(rawValue: "source.presidentialLibrary") == .source(.presidentialLibrary))
        #expect(SemanticMapKind(rawValue: "source.moonBase") == nil && SemanticMapKind(rawValue: "") == nil)

        let request = SemanticMapRequest(volumeIDs: nil, scopeLabel: nil, lensRawValue: SemanticMapLens.provenance.rawValue,
                                         kindRawValue: "source.lotFile")
        #expect(SemanticMapRequest.from(userInfo: request.userInfo) == request)
        #expect(try JSONDecoder().decode(SemanticMapRequest.self, from: JSONEncoder().encode(request)) == request)
        // What a build before L217 sends has no kind, and the maps then show all of them.
        let old = SemanticMapRequest(volumeIDs: ["frus1961-63v05"], scopeLabel: "Berlin", lensRawValue: "era")
        #expect(old.userInfo["kind"] == nil && SemanticMapRequest.from(userInfo: old.userInfo)?.kindRawValue == nil)
        #expect(!String(decoding: try JSONEncoder().encode(old), as: UTF8.self).contains("kindRawValue"))
    }

    @Test("A kind alone is the documents of the volumes of that kind, and every document is in one")
    func aKindOfTheWholeSeries() throws {
        let (loaded, colours, category) = try Self.byCategory()
        let counts = SemanticMapColouring.kindCounts(colours: colours, within: nil)
        #expect(counts.reduce(0, +) == loaded.map.documentCount)
        for kind in SemanticMapLens.provenance.kinds {
            guard case .source(let its) = kind else { Issue.record("\(kind)"); continue }
            // Counted from the volumes, where the mask goes by the colors.
            let volumes = loaded.index.volumes.filter { category[$0.volumeID] == its }.compactMap { loaded.index.rows(forVolume: $0.volumeID)?.count }
            let mask = SemanticMapColouring.scopeMask(showing: kind, colours: colours, within: nil, map: loaded.map, index: loaded.index,
                                                      eraForVolume: { _ in .coldWar })
            #expect(mask.documentCount == volumes.reduce(0, +) && mask.volumeCount == volumes.count, "\(its)")
            #expect(mask.documentCount == counts[Int(kind.slot)] && mask.flags.count { $0 == 0 } == mask.documentCount, "\(its)")
        }
    }

    @Test("In a scope a kind is what both hold, and one that the scope has nothing of is a scope of none")
    func aKindOfAScope() throws {
        let (loaded, colours, category) = try Self.byCategory()
        let libraries = Set(category.filter { $0.value == .presidentialLibrary }.keys), files = Set(category.filter { $0.value == .centralDecimalFile }.keys)
        let some = Set(libraries.sorted().prefix(3)).union(files.sorted().prefix(4))
        let scope = try #require(SemanticMapColouring.scopeMask(volumeIDs: some, map: loaded.map, index: loaded.index, eraForVolume: { _ in .coldWar }))
        func alone(_ category: SourceProvenanceCategory) -> SemanticMapColouring.ScopeMask {
            SemanticMapColouring.scopeMask(showing: .source(category), colours: colours, within: scope, map: loaded.map, index: loaded.index,
                                           eraForVolume: { _ in .coldWar })
        }
        let both = alone(.presidentialLibrary)
        #expect(Set(both.documentsByVolume.keys) == some.intersection(libraries) && both.volumeCount == 3)
        #expect(both.documentCount + alone(.centralDecimalFile).documentCount == scope.documentCount)
        #expect(zip(both.flags, scope.flags).allSatisfy { $0 == 1 || $1 == 0 }, "a document outside the scope is lit")
        #expect(both.regionCounts.values.reduce(0, +) <= both.documentCount && !both.regionCounts.isEmpty)
        #expect(SemanticMapColouring.kindCounts(colours: colours, within: scope).count { $0 > 0 } == 2, "the menu would offer another kind")

        let none = alone(.lotFile)
        #expect(none.documentCount == 0 && none.flags.allSatisfy { $0 == 1 }, "an empty kind draws the map as ground, never the whole series")
        #expect(SemanticMapColouring.kindCount(none, locale: Self.english) == "No mapped documents in this scope.")
    }

    /// The first sentence is the owner's, as approved (answer 1126), and so is the one for a scope of volumes (answer 1135).
    @Test("A figure, a table and a saved corpus say which kind is shown, in the scope's own words where there is one")
    func whatIsSaidOfIt() throws {
        let index = try SemanticMapFixture.load().mapIndex
        func plate(_ scope: SemanticMapPlateScope, _ count: Int) throws -> String? {
            try #require(SemanticMapExport.provenance(index: index, scopeLabel: nil, scopedDocumentCount: count, lens: .provenance, indexedVolumeCount: 4,
                                                      figureTitle: "Semantic map", plateScope: scope, locale: Self.english).plate).scope.first
        }
        let libraries = SemanticMapKind.source(.presidentialLibrary)
        #expect(try plate(.kind(libraries, within: nil), 35_737)
                == "This figure only colors the 35,737 documents in volumes whose source notes name presidential and other libraries most often.")
        let crisis = SemanticMapDateRange(SeriesMapArtifacts.day(year: 1962, month: 10, day: 16), SeriesMapArtifacts.day(year: 1962, month: 10, day: 28))
        #expect(try plate(.kind(.source(.lotFile), within: .range(crisis)), 12)
                == "This figure only colors the 12 documents dated from October 16 to 28, 1962, in volumes whose source notes name lot files most often.")
        // The comma goes inside the name's closing mark.
        #expect(try plate(.kind(.era(.coldWar), within: .set(.collection, name: "Berlin")), 9)
                == "This figure only colors the 9 documents in the collection “Berlin,” in volumes of the era 1945 to 1990.")
        // Of a scope of volumes the kind is some of them, and "in volumes" is said once.
        let subseries = SemanticMapPlateScope.volumes(name: "1961-63", volumeCount: 27)
        #expect(try plate(.kind(libraries, within: subseries), 3_951)
                == "This figure only colors the 3,951 documents in those of the 27 volumes of “1961-63” whose source notes name presidential and other "
                + "libraries most often.")
        #expect(try plate(.kind(.era(.coldWar), within: .volumes(name: "Vietnam", volumeCount: 12)), 9)
                == "This figure only colors the 9 documents in those of the 12 volumes of “Vietnam” of the era 1945 to 1990.")
        #expect(try plate(.kind(.downloaded(true), within: subseries), 9)
                == "This figure only colors the 9 documents in those of the 27 volumes of “1961-63” downloaded on this device.")
        #expect(try plate(.kind(.source(.lotFile), within: subseries), 0)
                == "None of the documents is in those of the 27 volumes of “1961-63” whose source notes name lot files most often, so this figure colors none.")
        // One volume has no "those of", and a sentence that called it a volume of the kind would be false where it isn't.
        #expect(try plate(.kind(.source(.lotFile), within: .volumes(name: "1865", volumeCount: 1)), 0)
                == "None of the documents is in “1865,” in volumes whose source notes name lot files most often, so this figure colors none.")
        #expect(try plate(.kind(libraries, within: nil), 0)
                == "None of the documents is in volumes whose source notes name presidential and other libraries most often, so this figure colors none.")
        // The scope's line over it names the kind too, where it would say *Whole corpus*.
        let figure = SemanticMapExport.provenance(index: index, scopeLabel: libraries.label(within: nil), scopedDocumentCount: 35_737, lens: .provenance,
                                                  indexedVolumeCount: 4, plateScope: .kind(libraries, within: nil), locale: Self.english)
        #expect(figure.scopeDescription == "Presidential and Other Libraries")
        #expect(libraries.label(within: "1961–1963") == "1961–1963, Presidential and Other Libraries")
        #expect(SemanticMapCapture.sourceDescription(scope: .kind(.source(.lotFile), within: nil), locale: Self.english)
                == "Semantic map selection from the documents in volumes whose source notes name lot files most often")

        var mask = SemanticMapColouring.ScopeMask(flags: [], documentCount: 35_737, volumeCount: 109, regionEraCounts: [:], unplacedDocumentCount: 0,
                                                  documentsByVolume: [:])
        #expect(SemanticMapColouring.kindCount(mask, locale: Self.english) == "35,737 documents in 109 volumes")
        #expect(SemanticMapColouring.kindSentence(libraries, mask: mask, locale: Self.english)
                == "Shown alone: the 35,737 documents in volumes whose source notes name presidential and other libraries most often.")
        mask = SemanticMapColouring.ScopeMask(flags: [], documentCount: 0, volumeCount: 0, regionEraCounts: [:], unplacedDocumentCount: 0, documentsByVolume: [:])
        #expect(SemanticMapColouring.kindSentence(.source(.lotFile), mask: mask, locale: Self.english)
                == "Shown alone: the documents in volumes whose source notes name lot files most often, of which there are none.")

        for place in LibraryPlace.allCases {
            let phrases = SemanticMapLens.allCases.flatMap(\.kinds).map { $0.phrase(for: place) }
            #expect(Set(phrases).count == phrases.count && phrases.allSatisfy { $0.hasPrefix("in volumes ") && !$0.hasSuffix(".") }, "\(phrases)")
            for name in ["1961-63", nil] {
                let within = SemanticMapLens.allCases.flatMap(\.kinds).map {
                    SemanticMapPlateScope.kind($0, within: .volumes(name: name, volumeCount: 27), place: place).phrase(locale: Self.english)
                }
                let opening = "in those of the 27 volumes " + (name.map { "of “\($0)” " } ?? "")
                #expect(zip(within, phrases).allSatisfy { $0 == opening + $1.dropFirst("in volumes ".count) }, "\(within)")
            }
        }
    }
}
