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
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// The series maps' rules over values (#2119, row L76): the chronology's count under a scope, and
/// the graph's mask over documents and links, against fixtures; and the bundled files' counts held to
/// the tool's.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L81): the links crossing a scope, their verbs agreeing with their counts (`crossingAgrees`)
@Suite("Series maps — the chronology and the graph under a scope")
struct SeriesMapsRulesTests {

    /// A rows' keys digest for fixtures.
    private static let digest = Data(repeating: 1, count: 32)

    /// A day's number.
    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Int32 {
        SeriesMapArtifacts.day(year: year, month: month, day: day)
    }

    /// Ten rows: four on Potsdam's days, one in October 1962, one in 1991, one in August 1945; a
    /// span, an undated row and a row from 1846.
    private static func dates() throws -> SeriesDates {
        let single = { (year: Int, month: Int, day: Int) -> SeriesMapArtifacts.DayRange in
            let number = Self.day(year, month, day)
            return SeriesMapArtifacts.DayRange(first: number, last: number)
        }
        let ranges: [SeriesMapArtifacts.DayRange] = [
            single(1945, 7, 21), single(1945, 7, 21), single(1945, 7, 25), single(1962, 10, 22),
            SeriesMapArtifacts.DayRange(first: day(1945, 1, 1), last: day(1945, 12, 31)),
            .undated, single(1846, 3, 4), single(1991, 11, 20), single(1945, 8, 2), single(1945, 7, 21),
        ]
        return try SeriesDates(data: SeriesMapArtifacts.datesBinary(ranges: ranges, rowKeysDigest: digest))
    }

    /// Each row's slot under a lens.
    private static let colours: [UInt8] = [1, 2, 1, 3, 0, 0, 0, 4, 5, 1]

    @Test("The whole series: every single day placed on its day, by slot, and the rest counted")
    func wholeSeries() throws {
        let chronology = SeriesChronology(dates: try Self.dates(), colours: Self.colours, scope: nil)
        #expect(chronology.placed == 7)
        #expect(chronology.span == 1 && chronology.undated == 1 && chronology.beforeFirstDecade == 1)
        // 1860 to the decade of the last day, 1991.
        #expect(chronology.rows.map(\.decade) == Array(stride(from: 1860, through: 1990, by: 10)))
        let forties = try #require(chronology.rows.first { $0.decade == 1940 })
        #expect(forties.documents == 5)
        #expect(forties.densestMonth == SeriesChronology.Month(year: 1945, month: 7, documents: 4))
        #expect(forties.busiestDays == [Self.day(1945, 7, 21)] && forties.busiestDayDocuments == 3)
        let potsdam = Int(Self.day(1945, 7, 21) - forties.firstDay)
        #expect(forties.documents(onDay: potsdam) == 3)
        // Rows 0 and 9 are in slot 1, row 1 in slot 2.
        #expect(forties.counts[potsdam * SeriesChronology.slots + 1] == 2)
        #expect(forties.counts[potsdam * SeriesChronology.slots + 2] == 1)
        #expect(forties.dayCount == 3_653)
        #expect(chronology.peakDayDocuments == 3)
        #expect(chronology.busiestDays.days == [Self.day(1945, 7, 21)])
        let fifties = try #require(chronology.rows.first { $0.decade == 1950 })
        #expect(fifties.documents == 0 && fifties.densestMonth == nil && fifties.busiestDays.isEmpty)
    }

    /// The scope holds rows 1, 3, 4, 5 and 6: one Potsdam document, the 1962 one, the span, the
    /// undated row and the 1846 row. It counts again, and keeps the series' decades.
    @Test("A scope counts the days again, and keeps the series' frame")
    func scopeCountsAgain() throws {
        var scope = [UInt8](repeating: 1, count: 10)
        for row in [1, 3, 4, 5, 6] { scope[row] = 0 }
        let chronology = SeriesChronology(dates: try Self.dates(), colours: Self.colours, scope: scope)
        #expect(chronology.placed == 2)
        #expect(chronology.span == 1 && chronology.undated == 1 && chronology.beforeFirstDecade == 1)
        #expect(chronology.rows.count == 14)
        let forties = try #require(chronology.rows.first { $0.decade == 1940 })
        #expect(forties.documents == 1)
        let potsdam = Int(Self.day(1945, 7, 21) - forties.firstDay)
        #expect(forties.counts[potsdam * SeriesChronology.slots + 2] == 1)
        #expect(forties.counts[potsdam * SeriesChronology.slots + 1] == 0)
        #expect(chronology.peakDayDocuments == 1)
        #expect(chronology.rows.first { $0.decade == 1990 }?.documents == 0)
    }

    @Test("Of two months that tie the later is densest, and every busiest day is named, earliest first")
    func tiesAreTheTools() throws {
        let ranges = [Self.day(1950, 1, 5), Self.day(1950, 3, 7)].map {
            SeriesMapArtifacts.DayRange(first: $0, last: $0)
        }
        let dates = try SeriesDates(data: SeriesMapArtifacts.datesBinary(ranges: ranges, rowKeysDigest: Self.digest))
        let fifties = try #require(SeriesChronology(dates: dates, colours: nil, scope: nil).rows.last)
        #expect(fifties.densestMonth == SeriesChronology.Month(year: 1950, month: 3, documents: 1))
        #expect(fifties.busiestDays == [Self.day(1950, 1, 5), Self.day(1950, 3, 7)])
    }

    // MARK: The graph

    /// Nine rows, two volumes (rows 0–4 and 5–8), six links and one unlinked row.
    private static func links() throws -> SeriesLinks {
        let links: [SeriesMapArtifacts.Link] = [
            .init(source: 0, target: 1, kind: .footnote), .init(source: 1, target: 2, kind: .footnote),
            .init(source: 3, target: 4, kind: .footnote), .init(source: 5, target: 1, kind: .footnote),
            .init(source: 2, target: 0, kind: .text), .init(source: 6, target: 7, kind: .text),
        ]
        return try SeriesLinks(data: SeriesMapArtifacts.linksBinary(
            links: links, rowCount: 9, rowKeysDigest: digest))
    }

    /// Rows 0, 1 and 3 in scope.
    private static let scope: [UInt8] = [0, 0, 1, 0, 1, 1, 1, 1, 1]

    @Test("A scope's links: both ends in, leaving, entering and out, one state per link")
    func linkMask() throws {
        let links = try Self.links()
        #expect(SeriesGraph.linkMask(links: links, scope: nil) == nil)
        let mask = try #require(SeriesGraph.linkMask(links: links, scope: Self.scope))
        // In the file's order: 0→1, 1→2, 3→4, 5→1, then the text's 2→0 and 6→7.
        #expect(mask.states == [0, 1, 1, 2, 2, 3])
        #expect(mask.inScope == 1 && mask.footnotesInScope == 1)
        #expect(mask.leaving == 2 && mask.entering == 2 && mask.outOfScope == 1)
    }

    @Test("The most cited: by the documents citing them anywhere, then by row, a scope's own among them")
    func mostCited() throws {
        let citedBy = SeriesGraph.citedBy(links: try Self.links())
        #expect(citedBy == [1, 2, 1, 0, 1, 0, 0, 1, 0])
        #expect(SeriesGraph.mostCited(citedBy: citedBy, scope: nil, limit: 3) == [1, 0, 2])
        #expect(SeriesGraph.mostCited(citedBy: citedBy, scope: Self.scope, limit: 5) == [1, 0])
    }

    @Test("The groups: the central web, the smaller groups by their first row, and the unlinked")
    func groups() throws {
        let groups = SeriesGraph.groups(links: try Self.links())
        #expect(groups.linkedDocuments == 8 && groups.unlinked == 1)
        #expect(groups.centralWeb == 4 && groups.smallerGroups == 2 && groups.smallerGroupDocuments == 4)
        #expect(groups.groupOfRow == [0, 0, 0, 1, 1, 0, 2, 2, -1])
    }

    @Test("Links within a volume and between volumes, by the index's rows")
    func volumeSplit() throws {
        let volumes = [("volA", ["d1", "d2", "d3", "d4", "d5"]), ("volB", ["d1", "d2", "d3", "d4"])]
        var offset = 0
        var entries: [SemanticVectorsArtifacts.VolumeEntry] = []
        for (id, documents) in volumes {
            entries.append(.init(volumeID: id, rowOffset: offset, documentCount: documents.count,
                                 idSegments: DocumentIDSegments.encode(documents)))
            offset += documents.count
        }
        let index = SemanticVectorIndex(file: SemanticVectorsArtifacts.Index(
            schema: 1, generated: "2026-12-01", provenance: SemanticSetFixture.provenance,
            harvestGenerated: "2026-12-01", harvestScriptSHA256: "00", documentCount: offset,
            volumes: entries, subseries: [],
            retrieval: .init(rerankPool: 8, measuredRecallAt10: 0, measuredBy: "not measured")))
        let split = SeriesGraph.volumeSplit(links: try Self.links(), index: index)
        #expect(split.within == 5 && split.between == 1)
    }

    // MARK: The words

    /// The locale the words are pinned in.
    private static let english = Locale(identifier: "en_US")

    @Test("A day and a month are named on the corpus's own calendar, whatever the device's zone")
    func daysAreTheCorpusDays() {
        #expect(SeriesMapsExport.dayName(Self.day(1962, 10, 22), locale: Self.english) == "October 22, 1962")
        // Before 1970, and at a year's first and last days, where a zone west of UTC would name the day before.
        #expect(SeriesMapsExport.dayName(Self.day(1861, 1, 1), locale: Self.english) == "January 1, 1861")
        #expect(SeriesMapsExport.dayName(Self.day(1991, 12, 31), locale: Self.english) == "December 31, 1991")
        #expect(SeriesMapsExport.monthName(year: 1945, month: 7, locale: Self.english) == "July 1945")
        #expect(SeriesMapsExport.decadeName(1860) == "1860s")
    }

    @Test("A row's labels: its densest month and its busiest day or days, and none for an empty decade")
    func labels() {
        #expect(SeriesMapsExport.densestMonthLabel(.init(year: 1962, month: 10, documents: 3_180), locale: Self.english)
                == "Densest month: October 1962, 3,180 documents")
        #expect(SeriesMapsExport.busiestDayLabel(days: [Self.day(1962, 10, 22)], documents: 81, locale: Self.english)
                == "Busiest day: October 22, 1962, 81 documents")
        #expect(SeriesMapsExport.busiestDayLabel(days: [Self.day(1950, 1, 5), Self.day(1950, 3, 7)], documents: 1,
                                                 locale: Self.english)
                == "Busiest days: January 5, 1950 and March 7, 1950, each with 1 document")
        #expect(SeriesMapsExport.busiestDayLabel(days: [], documents: 0, locale: Self.english) == nil)
        #expect(SeriesChronology.barFraction(documents: 81, peak: 81) == 1)
        #expect(SeriesChronology.barFraction(documents: 9, peak: 81) == 1.0 / 3.0)
        #expect(SeriesChronology.barFraction(documents: 0, peak: 81) == 0)
    }

    @Test("The line under the chronology says what it places and what it counts and does not draw")
    func chronologyLine() throws {
        let whole = SeriesChronology(dates: try Self.dates(), colours: nil, scope: nil)
        #expect(SeriesMapsExport.chronologySummary(whole, isScoped: false, locale: Self.english)
                == "7 documents placed on the day each is dated. Not drawn: 1 dated to a span of days, months or years, 1 dated before 1860, and 1 with no date.")
        var scope = [UInt8](repeating: 1, count: 10)
        scope[3] = 0
        let scoped = SeriesChronology(dates: try Self.dates(), colours: nil, scope: scope)
        #expect(SeriesMapsExport.chronologySummary(scoped, isScoped: true, locale: Self.english)
                == "In scope: 1 document placed on the day each is dated.")
    }

    @Test("The line under the graph: its links and footnotes, and under a scope those inside, leaving and entering")
    func graphLine() throws {
        let links = try Self.links()
        #expect(SeriesMapsExport.graphSummary(links: links, linkedDocuments: 8, mask: nil, locale: Self.english)
                == "6 links between 8 documents; 4 of the links stand in footnotes.")
        let mask = try #require(SeriesGraph.linkMask(links: links, scope: Self.scope))
        #expect(SeriesMapsExport.graphSummary(links: links, linkedDocuments: 8, mask: mask, locale: Self.english)
                == "In scope: 1 link between its documents, 1 in footnotes. 2 links leave the scope and 2 enter it, drawn dimmer.")
    }

    /// The links crossing a scope, their verbs agreeing with their counts (row L81): L76's one sentence said *1 link
    /// leave the scope and 1 enter it* on the graph of L77's tag (§5, *Found by L80*). Each scope here is a row or two
    /// of the fixture, chosen for the counts it gives.
    @Test("The links crossing a scope: one leaves, one enters, and many leave and enter")
    func crossingAgrees() throws {
        let links = try Self.links()
        func crossing(_ rows: [Int]) throws -> String {
            var scope = [UInt8](repeating: 1, count: 9)
            for row in rows { scope[row] = 0 }
            let mask = try #require(SeriesGraph.linkMask(links: links, scope: scope))
            return SeriesMapsExport.graphSummary(links: links, linkedDocuments: 8, mask: mask, locale: Self.english)
        }
        // Row 0 cites row 1 and is cited by row 2: one each way.
        #expect(try crossing([0])
                == "In scope: 0 links between its documents, 0 in footnotes. 1 link leaves the scope and 1 enters it, drawn dimmer.")
        // Row 1 cites row 2, and is cited by rows 0 and 5.
        #expect(try crossing([1]).hasSuffix(" 1 link leaves the scope and 2 enter it, drawn dimmer."))
        // Rows 0 and 3 cite rows 1 and 4, and row 0 is cited by row 2.
        #expect(try crossing([0, 3]).hasSuffix(" 2 links leave the scope and 1 enters it, drawn dimmer."))
        // Row 4 is cited by row 3 and cites nothing.
        #expect(try crossing([4]).hasSuffix(" 0 links leave the scope and 1 enters it, drawn dimmer."))
    }

    @Test("A document is named by its volume's title and its id, or its volume's id")
    func documentNames() {
        #expect(SeriesMapsExport.documentName(volumeTitle: "Cuba, 1961–1962", volumeID: "frus1961-63v10",
                                              documentID: "d45") == "Cuba, 1961–1962 · d45")
        #expect(SeriesMapsExport.documentName(volumeTitle: nil, volumeID: "frus1961-63v10", documentID: "d45")
                == "frus1961-63v10 · d45")
    }

    // MARK: The bundled files

    /// The bundled set, held to the bundled map: the app's own counts over it are the tool's.
    ///
    /// The tool counted the days, the links and the groups when it drew the website's images
    /// (`series-maps-index.json`, copied from its data, and `Planning/series-maps/figures.json`);
    /// these are the same counts made again by the rules the views draw with.
    @Test("The bundled files' counts, made by the app's rules, are the tool's")
    func bundledCountsAreTheTools() throws {
        let (map, maps) = try Self.bundledMaps()
        let index = maps.index

        let chronology = SeriesChronology(dates: maps.dates, colours: nil, scope: nil)
        #expect(chronology.placed + chronology.beforeFirstDecade == index.dates.singleDay)
        #expect(chronology.span == index.dates.span && chronology.undated == index.dates.undated)
        #expect(chronology.rows.first?.decade == SeriesChronology.firstDecade)

        let groups = SeriesGraph.groups(links: maps.links)
        #expect(maps.links.linkCount == index.links.total)
        #expect(maps.links.footnoteCount == index.links.footnotes && maps.links.textCount == index.links.text)
        #expect(groups.linkedDocuments == index.links.linkedDocuments)
        #expect(groups.centralWeb == index.layout.centralWeb)
        #expect(groups.smallerGroups == index.layout.smallerGroups)
        #expect(groups.smallerGroupDocuments == index.layout.smallerGroupDocuments)
        #expect(groups.unlinked == index.layout.unlinked)
        let split = SeriesGraph.volumeSplit(links: maps.links, index: map.index)
        #expect(split.within == index.links.withinVolumes && split.between == index.links.betweenVolumes)
        #expect(index.rowCount == map.index.documentCount)
        // Every document has a place inside the rim.
        var outside = 0
        for row in 0..<maps.layout.rowCount {
            guard let place = maps.layout.position(at: row) else { outside += 1; continue }
            let radius = (Double(place.x) * Double(place.x) + Double(place.y) * Double(place.y)).squareRoot()
            if radius > Double(maps.layout.gridExtent) + 1 { outside += 1 }
        }
        #expect(outside == 0)
    }

    /// The bundled map and the bundled series maps held to it.
    private static func bundledMaps() throws -> (map: SemanticMapFixture.Loaded, maps: SeriesBundledMaps) {
        let map = try SemanticMapFixture.load()
        let maps = try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: map.mapIndex)
        return (map, maps)
    }

    // MARK: The graph's statement (row L93)

    /// The sitting of 2026-12-03 read the index's `layout.method` pasted into the statement: "are laid out by The
    /// largest connected web laid out by igraph's DrL … (tools/series-maps/maps_graph.py) with seed 18610810", its
    /// capital mid-sentence, the layout described twice, and a path in the repository.
    @Test("The graph's statement says how a position is read in a sentence of its own, with no repository path")
    func positionSentenceIsItsOwn() throws {
        let (_, maps) = try Self.bundledMaps()
        let statement = SeriesMapsExport.graphProvenance(
            index: maps.index, mask: nil, linkedDocuments: maps.index.links.linkedDocuments, links: maps.links,
            scopeLabel: nil, scopedDocumentCount: nil, lens: "Regions", locale: Locale(identifier: "en_US"))
        let position = try #require(statement.extraCaveats.first { $0.hasPrefix("How to read position") })
        #expect(!position.contains(maps.index.layout.method), "\(position)")
        #expect(!position.contains("tools/") && !position.contains(".py"), "\(position)")
        #expect(!position.contains("by The "), "\(position)")
        #expect(position.contains(String(maps.index.layout.seed)), "\(position)")
    }
}
