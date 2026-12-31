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
///   1.2 — 2026-12-03 (row L93): the graph's statement in its own words and naming the ranks its figure draws, the
///          headers' lines, and where the graph's names go
///   1.3 — 2026-12-04 (row L97, #2157): a president's scope held to the documents dated in the term
///   1.4 — 2026-12-05 (row L100): a graph's name kept clear of a box the host draws over the frame, its key
///   1.5 — 2026-12-07 (row Copy-3): the two figures' short plates, and their statements' day and scope count; on the
///          owner's answer 287, the owner's text and a scope's sentences
///   1.6 — 2026-12-08 (row Copy-4, the owner's answers 304, 306 and 307): the labels sentence under a scope, the era
///          and archival lenses' color sentences, and a scope's name that ends in punctuation
///   1.7 — 2026-12-17 (row L137, #2265): a graph's name kept off the marker drawn around a small scope's documents
///   1.8 — 2026-12-21 (row L169, the owner's answer 728): under a scope, the plate of a graph that shows no label says
///         that it only colors
///   1.9 — 2026-12-22 (row L168): every administration's scope held to its profile, with the documents of the days it
///         shares with another by the bundled list
///   1.10 — 2026-12-25 (row L179, the owner's answer 757): a range of dates held to the bundled days, its line in every
///         case, its name in other regions, its plates, and the request that carries it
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
                == "The timeline draws 7 documents, each on the day it is dated. It leaves out 1 dated before 1860, 1 dated to a span of days, months, or years, and 1 with no date.")
        var scope = [UInt8](repeating: 1, count: 10)
        scope[3] = 0
        let scoped = SeriesChronology(dates: try Self.dates(), colours: nil, scope: scope)
        #expect(SeriesMapsExport.chronologySummary(scoped, isScoped: true, locale: Self.english)
                == "In scope: the timeline draws 1 document, on the day it is dated.")
        // Row 4 alone, which has a span: a scope with no document to draw (row L176).
        var span = [UInt8](repeating: 1, count: 10)
        span[4] = 0
        #expect(SeriesMapsExport.chronologySummary(SeriesChronology(dates: try Self.dates(), colours: nil, scope: span),
                                                   isScoped: true, locale: Self.english)
                == "The timeline draws no document in this scope. It leaves out 1 dated to a span of days, months, or years.")
    }

    @Test("The line under the graph: its links and footnotes, and under a scope those inside, leaving and entering")
    func graphLine() throws {
        let links = try Self.links()
        #expect(SeriesMapsExport.graphSummary(links: links, linkedDocuments: 8, mask: nil, locale: Self.english)
                == "The graph draws 6 links between 8 documents. Of these links, 4 are in footnotes.")
        let mask = try #require(SeriesGraph.linkMask(links: links, scope: Self.scope))
        #expect(SeriesMapsExport.graphSummary(links: links, linkedDocuments: 8, mask: mask, locale: Self.english)
                == "In scope: 1 link between its documents, in a footnote. The dimmer lines are 2 links that leave the scope and 2 that enter it.")
    }

    /// The links inside a scope (row L176): a tag with a few documents often has one or none, for which "0 links between
    /// its documents, 0 in footnotes" was said.
    @Test("The links inside a scope: none, one, and several, with how many are in footnotes")
    func insideAgrees() throws {
        let links = try Self.links()
        func line(_ inside: Int, footnotes: Int) -> String {
            SeriesMapsExport.graphSummary(
                links: links, linkedDocuments: 8,
                mask: SeriesGraph.LinkMask(states: [], inScope: inside, footnotesInScope: footnotes, leaving: 0, entering: 0,
                                           outOfScope: 0),
                locale: Self.english)
        }
        #expect(line(0, footnotes: 0) == "In scope: no links between its documents.")
        #expect(line(1, footnotes: 1) == "In scope: 1 link between its documents, in a footnote.")
        #expect(line(1, footnotes: 0) == "In scope: 1 link between its documents, not in a footnote.")
        #expect(line(569, footnotes: 508) == "In scope: 569 links between its documents, 508 of them in footnotes.")
        #expect(line(1_204, footnotes: 1) == "In scope: 1,204 links between its documents, 1 of them in a footnote.")
        #expect(line(3, footnotes: 0) == "In scope: 3 links between its documents, none of them in footnotes.")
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
                == "In scope: no links between its documents. The dimmer lines are 1 link that leaves the scope and 1 that enters it.")
        // Row 1 cites row 2, and is cited by rows 0 and 5.
        #expect(try crossing([1]).hasSuffix(" The dimmer lines are 1 link that leaves the scope and 2 that enter it."))
        // Rows 0 and 3 cite rows 1 and 4, and row 0 is cited by row 2.
        #expect(try crossing([0, 3]).hasSuffix(" The dimmer lines are 2 links that leave the scope and 1 that enters it."))
        // Row 4 is cited by row 3 and cites nothing.
        #expect(try crossing([4]).hasSuffix(" The dimmer line is 1 link that enters the scope."))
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

    /// The sentence describes the layout in words of its own, so the bundled index's note for the tool's maintainers is
    /// what keeps it true: each step the sentence names is a step the note names. A new layout in the tool fails here,
    /// and the sentence is written again with it. Since L95 the sentence says each step in plain words, the owner's
    /// choice in the EditableContent review of 2026-12-03 ("C as shown", over the algorithms named in brackets): the
    /// note alone names DrL, Fruchterman-Reingold and the circular mean, and the sentence is held to its clock, its
    /// central web, its groups' average dates, its rim and its first year (decision 9).
    @Test("The position sentence names the steps of the bundled layout")
    func positionSentenceDescribesTheBundledLayout() throws {
        let (_, maps) = try Self.bundledMaps()
        let method = maps.index.layout.method
        for step in ["DrL", "clockwise", "Fruchterman-Reingold", "circular mean", "rim", "from 1860"] {
            #expect(method.contains(step), "the bundled layout no longer names \(step): \(method)")
        }
        let statement = SeriesMapsExport.graphProvenance(
            index: maps.index, mask: nil, linkedDocuments: maps.index.links.linkedDocuments, links: maps.links,
            scopeLabel: nil, scopedDocumentCount: nil, lens: "Regions", locale: Locale(identifier: "en_US"))
        let position = try #require(statement.extraCaveats.first { $0.hasPrefix("How to read position") })
        for words in ["clockwise", "central web", "average date", "rim", "from 1860"] {
            #expect(position.contains(words), "the sentence leaves out \(words): \(position)")
        }
    }

    // MARK: A quoted name's punctuation (row Copy-4)

    /// A scope's name that ends in punctuation (the owner's answer 307). Until Copy-4 the rule rewrote every `”.` and
    /// `”,` in the finished sentence, so these gave “Who Lost China?.”, “Who Lost China?,” and “Relations with the
    /// U.S.S.R..”, as a copy of the rule run in Python showed, and no test gave a name that ends in punctuation.
    @Test("A period or a comma after a quoted name goes inside it, unless the name's own mark ends it", arguments: [
        ("in “Berlin”.", "in “Berlin.”"),
        ("in “Berlin”, so", "in “Berlin,” so"),
        ("in “Who Lost China?”.", "in “Who Lost China?”"),
        ("in “Who Lost China?”, so", "in “Who Lost China?” so"),
        ("tagged “Now!”.", "tagged “Now!”"),
        ("in “Relations with the U.S.S.R.”.", "in “Relations with the U.S.S.R.”"),
        ("in “Relations with the U.S.S.R.”, so", "in “Relations with the U.S.S.R.,” so"),
        ("in “The “Long Telegram”, revisited”.", "in “The “Long Telegram”, revisited.”"),
        ("dated in the Kennedy administration.", "dated in the Kennedy administration."),
    ])
    func quotedNamesPunctuation(_ sentence: String, _ expected: String) {
        #expect(SemanticMapPlateScope.insideQuotes(sentence) == expected)
    }

    /// The rule as a plate composes it: the scope's sentence over a name that asks a question.
    @Test("A plate's scope sentence over a name that ends in a question mark adds no period")
    func scopeSentenceOverAQuestion() throws {
        let english = Locale(identifier: "en_US")
        let scope = SemanticMapPlateScope.set(.workingCorpus, name: "Who Lost China?")
        let sentence = SemanticMapPlateScope.insideQuotes(String(format: String(
            localized: "seriesMaps.graph.plate.scope %@", defaultValue: "This figure only colors and labels the %@."),
            scope.documents(12, locale: english)))
        #expect(sentence == "This figure only colors and labels the 12 documents in the working corpus “Who Lost China?”")
    }

    // MARK: A figure's labels (row L93)

    @Test("A figure's labels are named by count where they are the first ranks, and by rank where they skip some")
    func labelsSentenceNamesTheRanksDrawn() throws {
        let locale = Locale(identifier: "en_US")
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9).
        #expect(SeriesMapsExport.labelsSentence(ranks: Array(1...10), isScoped: true, locale: locale)
            == "Labels name the 10 documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.")
        #expect(SeriesMapsExport.labelsSentence(ranks: [1], isScoped: true, locale: locale)
            .hasPrefix("A label names the document in the scope most cited from anywhere in the series"))
        #expect(SeriesMapsExport.labelsSentence(ranks: [5, 1, 2], isScoped: true, locale: locale)
            .hasPrefix("Labels name 3 of the scope’s documents: those ranked 1, 2, and 5 among them "))
        #expect(SeriesMapsExport.labelsSentence(ranks: [4], isScoped: true, locale: locale)
            .hasPrefix("A label names one of the scope’s documents: the one ranked 4 among them "))
        // Of the whole series there is no scope to name (row L176, the owner's answer 831).
        #expect(SeriesMapsExport.labelsSentence(ranks: Array(1...10), isScoped: false, locale: locale)
            == "Labels name the 10 documents most cited in the series, each by the name historians use or by its short form volume and id.")
        #expect(SeriesMapsExport.labelsSentence(ranks: [1], isScoped: false, locale: locale)
            == "A label names the document most cited in the series, by the name historians use or by its short form volume and id.")
        #expect(SeriesMapsExport.labelsSentence(ranks: [3], isScoped: false, locale: locale)
            .hasPrefix("A label names one of the 10 documents most cited in the series: the one ranked 3. The others are left out"))
        // The sitting's figure: three labels, ranks 1, 2 and 5, which it called "the 3 most cited".
        let skipping = SeriesMapsExport.labelsSentence(ranks: [5, 1, 2], isScoped: false, locale: locale)
        #expect(skipping.hasPrefix("Labels name 3 of the 10 documents most cited in the series: those ranked 1, 2, and 5. The others"),
                "\(skipping)")
        let (_, maps) = try Self.bundledMaps()
        let statement = SeriesMapsExport.graphProvenance(
            index: maps.index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: nil,
            scopedDocumentCount: nil, lens: "Regions", figureTitle: "Figure", labelledRanks: [1, 2, 5], locale: locale)
        #expect(statement.extraCaveats.contains(skipping))
        #expect(statement.extraCaveats.contains { $0.hasPrefix("A label sits above its document") })
        // A host that names its labels by count, from the first, is described as before, and no line is claimed.
        let counted = SeriesMapsExport.graphProvenance(
            index: maps.index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: nil,
            scopedDocumentCount: nil, lens: "Regions", labelledDocumentCount: 3, locale: locale)
        #expect(counted.extraCaveats.contains { $0.hasPrefix("Labels name the 3 documents most cited in the series") })
        #expect(!counted.extraCaveats.contains { $0.hasPrefix("A label sits above its document") })
        let table = SeriesMapsExport.graphProvenance(
            index: maps.index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: nil,
            scopedDocumentCount: nil, lens: "Regions", locale: locale)
        #expect(!table.extraCaveats.contains { $0.contains("Labels name") || $0.contains("A label") })
    }

    // MARK: The short plates (row Copy-3)

    /// D1 and the owner's answer 287: the cross-references' plate is the owner's two paragraphs, what the figure covers
    /// on the day the semantic map counted the documents and what its lines show, then how documents are placed and
    /// what the labels name; under a scope the labels' sentence follows the scope's own, since the labels name the
    /// scope's most cited; the facts line names the lens; and the CSV keeps the whole method.
    @Test("The cross-references' figure prints the short plate, with its labels and the day the map counted it")
    func graphFigurePrintsTheShortPlate() throws {
        let english = Locale(identifier: "en_US")
        let (map, maps) = try Self.bundledMaps()
        let index = maps.index
        // The map's day, not the files' own: the series maps draw the rows the semantic map counted.
        #expect(SeriesMapsExport.countedOn(index) == map.mapIndex.generated)
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: SeriesMapsExport.countedOn(index), locale: english))
        let rows = index.rowCount.formatted(.number.locale(english))
        let whole = SeriesMapsExport.graphProvenance(
            index: index, mask: nil, linkedDocuments: index.links.linkedDocuments, links: maps.links, scopeLabel: nil,
            scopedDocumentCount: nil, lens: "Regions", figureTitle: "The series’ cross-references",
            labelledRanks: Array(1...10), coloringLens: .cluster, locale: english)
        let plate = try #require(whole.plate)
        let placement = "Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by "
            + "citation density, so that linked documents pull each other together."
        #expect(plate.paragraphs == [
            "The figure covers all \(rows) documents FRUS Explorer counted in the series on \(day), and draws lines to "
                + "show the cross-references between them that are established in editorial annotation. Blue-gray lines "
                + "show footnote references, while amber show in-text references (for example, those in editorial notes).",
            placement + " Text labels identify the 10 documents most cited across the series. The colors come from "
                + "similarity clusters measured by an AI model.",
        ])
        #expect(plate.scope.isEmpty)
        // Under another lens it is that lens's sentence, and with no lens passed there is none (row L176, answer 831).
        let byEra = SeriesMapsExport.graphProvenance(
            index: index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: nil, scopedDocumentCount: nil,
            lens: "Era", labelledRanks: [1], coloringLens: .era, locale: english)
        #expect(byEra.plate?.paragraphs.last?.hasSuffix(SemanticMapLens.era.plateColorSentence) == true)
        let lines = whole.plateLines
        #expect(lines.map(\.role) == [.title, .facts, .caveat, .caveat, .attribution, .dataPointer])
        #expect(lines[1].text.contains("Colored by semantic-map region"))
        let onPlate = lines.map(\.text).joined(separator: " ")
        #expect(!onPlate.contains(index.mapLayoutIdentity) && !onPlate.contains(String(index.layout.seed)))
        let csv = whole.csvPreambleLines.joined(separator: "\n")
        #expect(csv.contains("How to read position"))
        // The files' line names their day, month first, and no commit or map identity (row 1.1's copy pass, answer 387).
        let made = try #require(AnalyticsProvenance.dayText(ofStamp: index.generated, locale: english))
        #expect(csv.contains("Files: made on \(made), from the FRUS volumes as published that day, with the documents in "
                             + "the semantic map’s order."))
        #expect(!csv.contains(index.mapLayoutIdentity) && !csv.contains(String(index.corpusCommit.prefix(8))))
        #expect(csv.contains("cover the \(rows) documents FRUS Explorer counted in the published series on \(day)"))
        // Under a scope, labels that skip ranks, and no lens passed: the series' paragraphs, the labels' sentence moved
        // after the scope's own.
        let scoped = try #require(SeriesMapsExport.graphProvenance(
            index: index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: "Berlin",
            scopedDocumentCount: 963, lens: "Regions", figureTitle: "F", labelledRanks: [5, 1, 2],
            plateScope: .set(.workingCorpus, name: "Berlin"), locale: english).plate)
        #expect(scoped.paragraphs == [plate.paragraphs[0], placement])
        #expect(scoped.scope == [
            "This figure only colors and labels the 963 documents in the working corpus “Berlin.”",
            "Text labels identify the most cited of these documents whose labels fit: those ranked 1, 2, and 5. Their citations are counted from the whole series, not only from these documents.",
        ])
        #expect(scoped.coloring == nil)
        let empty = try #require(SeriesMapsExport.graphProvenance(
            index: index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: "Berlin",
            scopedDocumentCount: 0, lens: "Regions", figureTitle: "F", labelledRanks: [],
            plateScope: .set(.collection, name: "Berlin"), locale: english).plate)
        #expect(empty.scope == ["None of the documents is in the collection “Berlin,” so this figure colors and labels none."])
        // A table names no label.
        let table = try #require(SeriesMapsExport.graphProvenance(
            index: index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: nil, scopedDocumentCount: nil,
            lens: "Regions", locale: english).plate)
        #expect(table.paragraphs == [plate.paragraphs[0], placement])
        #expect(SeriesMapsExport.plateLabelsSentence(ranks: [1], isScoped: true, locale: english)
            == "A text label identifies the most cited of these documents. Its citations are counted from the whole series, not only from these documents.")
        #expect(SeriesMapsExport.plateLabelsSentence(ranks: [4], isScoped: false, locale: english)
            == "A text label identifies the most cited document that fits, ranked 4 by citations across the series.")
    }

    /// A figure of the graph follows the zoom (decision 381), and its statement took no frame, so its caption opened "The
    /// figure covers all 314,616 documents" over 444 of them and its method never said that it was a part (#2213). The
    /// caption's words are the owner's (answer 567).
    @Test("A zoomed figure of the cross-references says that it shows a part, and how many of the documents")
    func zoomedGraphFigureSaysItIsAPart() throws {
        let english = Locale(identifier: "en_US")
        let (_, maps) = try Self.bundledMaps()
        let index = maps.index
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: SeriesMapsExport.countedOn(index), locale: english))
        let documents = "\(index.rowCount.formatted(.number.locale(english))) documents"
        // Three documents within 1,000 units of the middle, and two far from it.
        let places: [SIMD2<Int16>] = [SIMD2(0, 0), SIMD2(1_000, 500), SIMD2(-1_000, -500), SIMD2(20_000, 0),
                                      SIMD2(-20_000, 10_000)]
        func statement(at centre: SIMD2<Float> = .zero, halfExtent: Float?, scope: (count: Int, rows: Set<Int>)? = nil,
                       ranks: [Int] = [2, 3, 7]) -> AnalyticsProvenance {
            SeriesMapsExport.graphProvenance(
                index: index, mask: nil, linkedDocuments: index.links.linkedDocuments, links: maps.links,
                scopeLabel: scope == nil ? nil : "Berlin", scopedDocumentCount: scope?.count, lens: "Regions",
                figureTitle: "The series’ cross-references", labelledRanks: ranks, coloringLens: .cluster,
                plateScope: scope == nil ? nil : .set(.workingCorpus, name: "Berlin"),
                frame: halfExtent.map { extent in
                    SemanticMapExport.FigureFrame(
                        camera: SemanticMapCamera(centre: centre, halfExtent: extent),
                        size: CGSize(width: 1_144, height: 900), positions: places,
                        scopeFlags: scope.map { scope in places.indices.map { scope.rows.contains($0) ? 0 : 1 } })
                },
                locale: english)
        }
        let lines = "Blue-gray lines show footnote references, while amber show in-text references (for example, those "
            + "in editorial notes)."
        let whole = "The figure covers all \(documents) FRUS Explorer counted in the series on \(day), and draws lines to "
            + "show the cross-references between them that are established in editorial annotation. " + lines
        func part(_ count: String) -> String {
            "The figure shows part of the graph, with \(count) of the \(documents) FRUS Explorer counted in the series on "
                + "\(day). It draws lines to show the cross-references that are established in editorial annotation. " + lines
        }
        #expect(statement(halfExtent: 30_000).plate?.paragraphs.first == whole)
        #expect(statement(halfExtent: nil).plate?.paragraphs.first == whole)
        let zoomed = try #require(statement(halfExtent: 2_000).plate)
        #expect(zoomed.paragraphs == [
            part("3"),
            "Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, "
                + "so that linked documents pull each other together. Text labels identify the most cited documents that "
                + "fit, ranked 2, 3, and 7 by citations across the series. The colors come from similarity clusters measured "
                + "by an AI model.",
        ])
        #expect(statement(at: SIMD2(-29_000, -21_000), halfExtent: 900, ranks: []).plate?.paragraphs.first == part("none"))

        // The scope's sentence: all of it in view, some of it, none of it.
        func scope(_ rows: Set<Int>, ranks: [Int] = []) -> [String]? {
            statement(halfExtent: 2_000, scope: (2, rows), ranks: ranks).plate?.scope
        }
        #expect(scope([0, 1], ranks: [2])?.first
            == "This figure only colors and labels the 2 documents in the working corpus “Berlin.”")
        #expect(scope([0, 3], ranks: [2]) == [
            "This figure only colors and labels the 2 documents in the working corpus “Berlin,” and shows 1 of them.",
            "A text label identifies the most cited of these documents whose label fits: the one ranked 2. Its citations are counted from the whole series, not only from these documents.",
        ])
        // A figure that names no label says that it colors and no more, as the semantic map's says it (row L169; the
        // owner's answer 728): where nothing in it was cited, or no label fits.
        #expect(scope([0, 1]) == ["This figure only colors the 2 documents in the working corpus “Berlin.”"])
        #expect(scope([0, 3]) == ["This figure only colors the 2 documents in the working corpus “Berlin,” and shows 1 of them."])
        #expect(scope([3, 4])
            == ["This figure does not show the 2 documents in the working corpus “Berlin,” so it colors and labels none."])

        // The method, which an image's metadata holds in place of the plate; a table draws no part of the graph.
        func frameLine(_ statement: AnalyticsProvenance) -> String? {
            statement.extraCaveats.first { $0.hasPrefix("Frame:") }
        }
        #expect(frameLine(statement(halfExtent: 30_000)) == "Frame: the figure shows the whole graph.")
        #expect(frameLine(statement(at: SIMD2(-500, 250), halfExtent: 2_000))
            == "Frame: the figure shows part of the graph, with 3 of its \(documents). The figure is centered at -500 across "
            + "and 250 up on the graph’s own grid, which runs from -30,000 to 30,000 each way. It is 5,084 units wide and "
            + "4,000 high. These numbers only record which part of the graph is shown.")
        #expect(frameLine(statement(halfExtent: nil)) == nil)
    }

    /// The chronology's plate, the owner's one paragraph: what the figure draws of the documents counted, those dated
    /// to a single day from 1860, then how a row and a column read, what the colors show under the lens, and what each
    /// row marks. Over a scope the chronology draws the scope alone, so the scope's sentence opens the paragraph in the
    /// series' place. The dating rule's attribute names stay in the CSV.
    @Test("The chronology's figure prints the short plate, and its coverage counts what it draws")
    func chronologyFigurePrintsTheShortPlate() throws {
        let english = Locale(identifier: "en_US")
        let (_, maps) = try Self.bundledMaps()
        let index = maps.index
        let chronology = SeriesChronology(dates: maps.dates, colours: nil, scope: nil)
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: SeriesMapsExport.countedOn(index), locale: english))
        let whole = SeriesMapsExport.chronologyProvenance(
            index: index, chronology: chronology, scopeLabel: nil, scopedDocumentCount: nil, lens: "Era",
            figureTitle: "The series’ chronology", coloringLens: .era, locale: english)
        let plate = try #require(whole.plate)
        #expect(plate.paragraphs == ["Of the \(index.rowCount.formatted(.number.locale(english))) documents FRUS "
            + "Explorer counted in the series on \(day), the figure draws the "
            + "\(chronology.placed.formatted(.number.locale(english))) dated to a single day from 1860 on. Each decade "
            + "has its own row, with columns for every day. Those columns show a scaled count of the documents that "
            + "were dated to that day. Each document takes the color of the era its volume covers: before 1900, 1900 to 1944, 1945 to 1990, or from 1991. Each row marks its densest month and "
            + "busiest day."])
        #expect(plate.scope.isEmpty)
        #expect(SemanticMapLens.cluster.plateColorSentence == "The colors come from similarity clusters measured by an AI model.")
        // The era and archival lenses color by volume (row Copy-4, the owner's answer 306): until then their sentences
        // said "each document’s era" and "each document’s archival category".
        #expect(SemanticMapLens.provenance.plateColorSentence
            == "Each document takes the color of the archival category its volume’s source notes name most often.")
        let lines = whole.plateLines
        #expect(lines.map(\.role) == [.title, .facts, .caveat, .attribution, .dataPointer])
        #expect(lines[1].text.contains("Colored by era"))
        #expect(!lines.map(\.text).joined().contains("frus:"))
        // Since row 1.1's copy pass the method names no attribute either (the owner's answer 388).
        #expect(!whole.csvPreambleLines.joined().contains("frus:"))
        #expect(whole.csvPreambleLines.joined().contains("Dating: each document is drawn on the day its editors dated it, "
                                                         + "and only when that date is a single day on or after January 1, 1860."))
        // A scope's documents: the fixture's scope of five rows places two, one or none on a day.
        let corpus = SemanticMapPlateScope.set(.workingCorpus, name: "Berlin")
        func scoped(_ rows: [Int]) throws -> SeriesChronology {
            var scope = [UInt8](repeating: 1, count: 10)
            for row in rows { scope[row] = 0 }
            return SeriesChronology(dates: try Self.dates(), colours: Self.colours, scope: scope)
        }
        func opening(scoping rows: [Int], as plateScope: SemanticMapPlateScope = corpus) throws -> String {
            SeriesMapsExport.chronologyPlateOpening(index: index, chronology: try scoped(rows),
                                                    scope: (plateScope, rows.count), locale: english)
        }
        #expect(try opening(scoping: [1, 3, 4, 5, 6])
            == "Of the 5 documents in the working corpus “Berlin,” the figure draws the 2 dated to a single day from 1860 on.")
        #expect(try opening(scoping: [1, 4])
            == "Of the 2 documents in the working corpus “Berlin,” the figure draws the one dated to a single day from 1860 on.")
        #expect(try opening(scoping: [4, 5, 6])
            == "Of the 3 documents in the working corpus “Berlin,” none is dated to a single day from 1860 on, so the figure draws none.")
        #expect(try opening(scoping: [])
            == "No document FRUS Explorer counted in the series on \(day), is in the working corpus “Berlin,” so the figure draws none.")
        let kennedy = SemanticMapTerm(administrationID: "kennedy", president: "John F. Kennedy",
                                      firstDay: SeriesMapArtifacts.day(year: 1961, month: 1, day: 20),
                                      endDay: SeriesMapArtifacts.day(year: 1963, month: 11, day: 22))
        #expect(try opening(scoping: [1, 3, 4, 5, 6], as: .term(kennedy, successor: "Lyndon B. Johnson"))
            == "Of the 5 documents dated in the Kennedy administration, from January 20, 1961, to November 22, 1963, the "
            + "day Johnson took office, the figure draws the 2 dated to a single day.")
        // Row L217: one kind of volume shown alone, of the whole series and of a term, whose days all follow the first decade.
        let files = SemanticMapKind.source(.lotFile)
        #expect(try opening(scoping: [1, 3, 4, 5, 6], as: .kind(files, within: nil))
            == "Of the 5 documents in volumes whose source notes name lot files most often, the figure draws the 2 dated to a single day from 1860 on.")
        #expect(try opening(scoping: [1, 3, 4, 5, 6], as: .kind(files, within: .term(kennedy, successor: "Lyndon B. Johnson")))
            == "Of the 5 documents dated in the Kennedy administration, from January 20, 1961, to November 22, 1963, the day Johnson took "
            + "office, in volumes whose source notes name lot files most often, the figure draws the 2 dated to a single day.")
        // Under a scope the plate's paragraph opens with the scope's sentence, and no paragraph follows it.
        let inScope = try #require(SeriesMapsExport.chronologyProvenance(
            index: index, chronology: try scoped([1, 3, 4, 5, 6]), scopeLabel: "Berlin", scopedDocumentCount: 5,
            lens: "Era", figureTitle: "T", coloringLens: .era, plateScope: corpus, locale: english).plate)
        #expect(inScope.paragraphs.count == 1 && inScope.scope.isEmpty)
        #expect(inScope.paragraphs[0].hasPrefix("Of the 5 documents in the working corpus “Berlin,” the figure draws the 2"))
    }

    /// The two statements' corpus sentence names the day the semantic map counted the documents (decision 566), and
    /// says a scope's count once: a set's sentence or a term's counts it, so the statement before it does not.
    ///
    /// Since row L126 the chronology's alone says that every count is taken inside the scope. The graph's table says
    /// where its citations come from, and a figure of it, whose labels' lines say that, gives the scope's count alone.
    @Test("The series maps' corpus sentence names the day the map counted the series, and a scope's count once")
    func corpusSentenceNamesTheDay() throws {
        let english = Locale(identifier: "en_US")
        let (_, maps) = try Self.bundledMaps()
        let index = maps.index
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: SeriesMapsExport.countedOn(index), locale: english))
        let sentence = "In scope: the tag’s 3 documents on the map, in 2 volumes."
        let corpus = "Corpus: the series maps cover the \(index.rowCount.formatted(.number.locale(english))) documents FRUS "
            + "Explorer counted in the published series on \(day), as the semantic map does. They are drawn whether or not "
            + "a volume has been downloaded."
        let chronology = { (description: String?) in
            SeriesMapsExport.chronologyProvenance(
                index: index, chronology: SeriesChronology(dates: maps.dates, colours: nil, scope: nil),
                scopeLabel: "Berlin", scopedDocumentCount: 3, lens: "Regions", scopeDescription: description,
                locale: english).corpusStatement
        }
        #expect(chronology(sentence) == corpus + " Every count in this export is taken inside the current scope. " + sentence)
        #expect(chronology(nil)
                == corpus + " The current scope covers 3 of them; every count in this export is taken inside that scope.")
        let graph = { (description: String?, count: Int?, ranks: [Int]?) in
            SeriesMapsExport.graphProvenance(
                index: index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: "Berlin",
                scopedDocumentCount: count, lens: "Regions", scopeDescription: description, labelledRanks: ranks,
                locale: english).corpusStatement
        }
        // The table, which names no rank.
        let citations = "Their citations are counted from the whole series, not only from these documents."
        #expect(graph(sentence, 3, nil)
                == corpus + " This table lists the most cited documents in the current scope. \(citations) " + sentence)
        #expect(graph(nil, 3, nil)
                == corpus + " The current scope covers 3 of them, and this table lists the most cited of those. " + citations)
        #expect(graph(nil, nil, nil) == corpus)
        // A figure, whether or not it has room for a label.
        for ranks in [[1, 2], []] {
            #expect(graph(sentence, 3, ranks) == corpus + " " + sentence)
            #expect(graph(nil, 3, ranks) == corpus + " The current scope covers 3 of them.")
            #expect(graph(nil, nil, ranks) == corpus)
        }
    }

    /// Why the graph's table may not say that its counts are taken inside the scope: *Cited by* counts a document's
    /// citations from anywhere in the series (``SeriesGraph/mostCited(citedBy:scope:limit:)``), and John F. Kennedy's
    /// most cited documents are cited from outside his term as well.
    @Test("A scoped table's Cited by counts citations from outside the scope")
    func citedByCountsTheWholeSeries() throws {
        let (map, maps) = try Self.bundledMaps()
        let mask = SemanticMapColouring.scopeMask(term: Self.kennedy, dates: maps.dates, map: map.map, index: map.index,
                                                  handovers: try PresidentialHandoversTests.bundled(),
                                                  eraForVolume: { _ in nil })
        var inside = [Int: Int]()
        maps.links.forEachLink { _, source, target, _ in
            if mask.flags[source] == 0 { inside[target, default: 0] += 1 }
        }
        let citedBy = SeriesGraph.citedBy(links: maps.links)
        let table = SeriesMapsExport.mostCitedTable(
            rows: SeriesGraph.mostCited(citedBy: citedBy, scope: mask.flags, limit: 100), citedBy: citedBy,
            document: { row in map.index.document(at: row).map { (volumeID: $0.volumeID, documentID: $0.documentID) } },
            volumeTitle: { _ in nil })
        var fromOutside = 0
        for row in table.rows.map(\.cells) {
            let last = try #require(row.last)
            let printed = try #require(Int(last))
            let document = try #require(map.index.row(documentID: row[2], volumeID: row[1]), "\(row)")
            #expect(printed >= inside[document, default: 0], "\(row)")
            if printed > inside[document, default: 0] { fromOutside += 1 }
        }
        #expect(fromOutside > 0, "no row of the table is cited from outside the scope, so this term shows nothing")
    }

    /// The name a label gives leaves out the volume and the id, so the table has both (row L189, the owner's answer 760).
    @Test("The most-cited table gives a document's volume, its id and the name historians use, or no name")
    func theTableGivesTheNameHistoriansUse() throws {
        let table = SeriesMapsExport.mostCitedTable(
            rows: [0, 1], citedBy: [161, 4],
            document: { $0 == 0 ? (volumeID: "frus1941v01", documentID: "d372") : (volumeID: "frus1961-63v02", documentID: "d309") },
            volumeTitle: { _ in nil })
        #expect(table.columns == ["Rank", "Volume", "Document", "Name", "Known as", "Cited by"])
        #expect(table.rows.map(\.cells) == [
            ["1", "frus1941v01", "d372", "frus1941v01 · d372", "Atlantic Charter, 1941", "161"],
            ["2", "frus1961-63v02", "d309", "frus1961-63v02 · d309", "", "4"]])
    }

    // MARK: The headers (row L93)

    /// The two lines said that every document was drawn, and every citation (row L176, the owner's answer 831): 420 have a
    /// date before 1860, and a citation printed with no link has no line. The counts are in the lines under the maps.
    @Test("The chronology's and the cross-references' header lines say what is drawn, with no count and no \"every\"")
    func headerLinesSayWhatIsDrawn() throws {
        #expect(SeriesMapsExport.chronologySource
                == "Each document is on the day the editors dated it, if that’s a single day from 1860 on.")
        #expect(SeriesMapsExport.graphSource
                == "Each line joins a document to another that it cites, where the citation is a link in the published "
                + "volume. A citation printed without a link isn’t drawn.")
        #expect(SeriesChronology.firstDecade == 1860)
        let (_, maps) = try Self.bundledMaps()
        let index = maps.index
        // The counts the owner's answer quoted, read from the bundled index rather than written as literals. It quoted
        // 11,166 spans: #2256 dated `frus1981-88v13` d322 to one day, as the app's index has since version 78, and
        // L144 (#2257, index version 79) 25 more, whose first day its bound gives: 11,165 → 11,140.
        #expect(index.dates.span == 11_140 && index.links.footnotes == 139_285 && index.links.total == 146_699)
        // And the lines under the two maps, over the bundled series, as the paper gave them.
        let english = Locale(identifier: "en_US")
        #expect(SeriesMapsExport.chronologySummary(SeriesChronology(dates: maps.dates, colours: nil, scope: nil), isScoped: false,
                                                   locale: english)
                == "The timeline draws 303,056 documents, each on the day it is dated. It leaves out 420 dated before 1860 and "
                + "11,140 dated to a span of days, months, or years.")
        #expect(SeriesMapsExport.graphSummary(links: maps.links, linkedDocuments: index.links.linkedDocuments, mask: nil,
                                              locale: english)
                == "The graph draws 146,699 links between 122,545 documents. Of these links, 139,285 are in footnotes.")
        // The method says the same of an unlinked citation, with no contraction (the guide's rule for a file).
        let method = SeriesMapsExport.graphProvenance(
            index: index, mask: nil, linkedDocuments: 0, links: maps.links, scopeLabel: nil, scopedDocumentCount: nil,
            lens: "Regions", locale: english).extraCaveats
        #expect(method.contains { $0.hasSuffix(" A citation printed without a link in the published volume is not drawn.") })
    }

    // MARK: Where the graph's names go (row L93)

    /// A label's size in these fixtures: a name of 150 points over a count, 28 points tall.
    private static let labelSize = CGSize(width: 150, height: 28)

    /// Whether two boxes come nearer than `gap`, by their edges, which every Foundation's geometry has.
    private static func overlap(_ a: CGRect, _ b: CGRect, by gap: CGFloat) -> Bool {
        a.minX - gap < b.maxX && b.minX < a.maxX + gap && a.minY - gap < b.maxY && b.minY < a.maxY + gap
    }

    /// Whether a box comes within `margin` of a point.
    private static func covers(_ box: CGRect, _ point: CGPoint, by margin: CGFloat) -> Bool {
        point.x >= box.minX - margin && point.x <= box.maxX + margin
            && point.y >= box.minY - margin && point.y <= box.maxY + margin
    }

    /// Candidates in rank order at the given anchors.
    private static func candidates(_ anchors: [CGPoint]) -> [SeriesGraph.LabelLayout.Candidate] {
        anchors.enumerated().map { .init(rank: $0.offset + 1, anchor: $0.element, size: labelSize) }
    }

    @Test("A document alone is named above it, with no line, as before")
    func aLoneDocumentIsNamedAboveIt() {
        let placed = SeriesGraph.LabelLayout.place(Self.candidates([CGPoint(x: 300, y: 200)]),
                                                    in: CGSize(width: 600, height: 400))
        #expect(placed.count == 1)
        let label = placed[0]
        #expect(label.ranks == [1] && label.leaderEnd == nil)
        #expect(label.frame.midX == 300 && label.frame.maxY == 200 - SeriesGraph.LabelLayout.lift)
    }

    @Test("Documents drawn on top of one another share a label, the most cited first")
    func documentsOnTopOfOneAnotherShareALabel() {
        let placed = SeriesGraph.LabelLayout.place(
            Self.candidates([CGPoint(x: 300, y: 200), CGPoint(x: 304, y: 203), CGPoint(x: 302, y: 190)]),
            in: CGSize(width: 600, height: 400))
        #expect(placed.count == 1)
        #expect(placed.first?.ranks == [1, 2, 3])
        #expect(placed.first?.frame.height == 3 * Self.labelSize.height + 2 * SeriesGraph.LabelLayout.entrySpacing)
    }

    @Test("Crowded documents are named beside them, joined by a line, every label clear of the others")
    func crowdedDocumentsAreNamedBesideThem() {
        // Ten documents in a patch 60 points across, as the series' most cited are at a window's width.
        let anchors = (0..<10).map { CGPoint(x: 280 + CGFloat($0 % 4) * 20, y: 180 + CGFloat($0 / 4) * 20) }
        let size = CGSize(width: 1_000, height: 600)
        let placed = SeriesGraph.LabelLayout.place(Self.candidates(anchors), in: size)
        #expect(SeriesGraph.LabelLayout.ranks(placed) == Array(1...10))
        #expect(placed.contains { $0.leaderEnd != nil })
        for label in placed {
            #expect(label.frame.minX >= SeriesGraph.LabelLayout.inset && label.frame.minY >= SeriesGraph.LabelLayout.inset)
            #expect(label.frame.maxX <= size.width - SeriesGraph.LabelLayout.inset
                    && label.frame.maxY <= size.height - SeriesGraph.LabelLayout.inset)
            for other in placed where other.ranks != label.ranks {
                #expect(!Self.overlap(label.frame, other.frame, by: SeriesGraph.LabelLayout.padding),
                        "\(label.frame) lies on \(other.frame)")
            }
            for anchor in anchors {
                #expect(!Self.covers(label.frame, anchor, by: SeriesGraph.LabelLayout.clearance),
                        "\(label.frame) covers \(anchor)")
            }
        }
    }

    @Test("A document outside the frame is not named, and a label with nowhere to go is left out")
    func whatCannotBeNamedIsLeftOut() {
        // Rank 1 drawn outside the frame; ranks 2 to 6 in a row at its middle, each 14 points from the next, in a
        // frame 100 points tall: the first above them, the next two below them on either side, and no room for more.
        let anchors = [CGPoint(x: -10, y: 50)] + (0..<5).map { CGPoint(x: 172 + CGFloat($0) * 14, y: 50) }
        let placed = SeriesGraph.LabelLayout.place(Self.candidates(anchors), in: CGSize(width: 400, height: 100))
        #expect(SeriesGraph.LabelLayout.ranks(placed) == [2, 3, 4])
        #expect(placed.first?.ranks == [2] && placed.first?.leaderEnd == nil)
        #expect(SeriesGraph.LabelLayout.place(Self.candidates(anchors), in: .zero).isEmpty)
    }

    @Test("A label keeps clear of a box drawn over the frame, as the graph's key, and its document is still named")
    func aLabelKeepsClearOfTheKey() {
        // The key in the frame's top leading corner, as the graph draws it (row L100), over a document whose label
        // above it would lie on the key: the label is set beside the document, the labels' padding from the key.
        let key = CGRect(x: 12, y: 12, width: 206, height: 48)
        let anchor = CGPoint(x: 100, y: 70)
        let size = CGSize(width: 600, height: 400)
        let unreserved = SeriesGraph.LabelLayout.place(Self.candidates([anchor]), in: size)
        #expect(unreserved.first.map { Self.overlap($0.frame, key, by: 0) } == true,
                "the fixture's label lies clear of the key without it: \(unreserved.map(\.frame))")
        let placed = SeriesGraph.LabelLayout.place(Self.candidates([anchor]), in: size, avoiding: [key])
        #expect(SeriesGraph.LabelLayout.ranks(placed) == [1])
        #expect(placed.first?.leaderEnd != nil, "the label is not set beside its document")
        for label in placed {
            #expect(!Self.overlap(label.frame, key, by: SeriesGraph.LabelLayout.padding),
                    "\(label.frame) lies on \(key)")
        }
    }

    /// How far a box's nearest point lies from a point.
    private static func distance(_ box: CGRect, _ point: CGPoint) -> CGFloat {
        let dx = max(box.minX - point.x, 0, point.x - box.maxX)
        let dy = max(box.minY - point.y, 0, point.y - box.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }

    @Test("A label above a document keeps clear of the marker around it, and the screen's marker moves nothing (#2265)")
    func aLabelKeepsClearOfItsMarker() {
        let anchor = CGPoint(x: 300, y: 200)
        let size = CGSize(width: 600, height: 400)
        // The screen's 12-point marker, as the app's graph draws a small scope's documents, and none: as before.
        for diameter in [0, CGFloat(SemanticMapMarkers.diameter)] {
            let label = SeriesGraph.LabelLayout.place(Self.candidates([anchor]), in: size,
                                                       markerDiameter: diameter).first
            #expect(label?.frame.maxY == 200 - SeriesGraph.LabelLayout.lift, "at \(diameter): \(label?.frame as Any)")
        }
        // The same marker on a figure made at an iPhone 17's graph, 28.6 points across: the label above it keeps the
        // marker's gap from its edge, where at the screen's spacing it lay 4.3 points inside it.
        let figure = SeriesGraph.LabelLayout.place(Self.candidates([anchor]), in: size, markerDiameter: 28.6)
        #expect(figure.count == 1 && figure.first?.leaderEnd == nil)
        let bottom = figure.first?.frame.maxY ?? 0
        #expect(abs(bottom - (200 - 14.3 - SeriesGraph.LabelLayout.markerGap)) < 0.001, "\(bottom)")
    }

    @Test("Every label keeps out of every named document's marker as a figure draws it, which clearance alone did not")
    func everyLabelKeepsOutOfTheMarkers() {
        // Two documents, the second 85 points right of the first and 15 above it: the first's label above it, at the
        // screen's spacing, ends 10 points from the second, inside a marker 28.6 points across.
        let anchors = [CGPoint(x: 300, y: 200), CGPoint(x: 385, y: 185)]
        let size = CGSize(width: 600, height: 400)
        let radius: CGFloat = 14.3
        let unmarked = SeriesGraph.LabelLayout.place(Self.candidates(anchors), in: size)
        #expect(unmarked.contains { label in anchors.contains { Self.distance(label.frame, $0) < radius } },
                "the fixture's labels keep out of the markers without them: \(unmarked.map(\.frame))")
        let placed = SeriesGraph.LabelLayout.place(Self.candidates(anchors), in: size, markerDiameter: 2 * radius)
        #expect(SeriesGraph.LabelLayout.ranks(placed) == [1, 2])
        for label in placed {
            for anchor in anchors {
                #expect(Self.distance(label.frame, anchor) >= radius, "\(label.frame) lies in the marker at \(anchor)")
            }
        }
    }

    // MARK: A president's scope (row L97, #2157)

    /// A profile's ISO day (`yyyy-MM-dd`) as the series' day number.
    private static func day(iso: String) throws -> Int32 {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        try #require(parts.count == 3, "\(iso)")
        return day(parts[0], parts[1], parts[2])
    }

    /// The scope the map's Scope menu sets for a president since row L97: the kit's mask of the documents the series'
    /// days put in the term (`SemanticMapColouring.scopeMask(term:dates:map:index:handovers:eraForVolume:)`), from the
    /// term the map's view makes of the same profile (`SemanticMapTerm(profile:)`), with the bundled list of the days two
    /// presidents share (row L168). Until L97 it was the volumes the profile names, each whole
    /// (`SemanticMapSpikeView.administrationMenu` at `v2` `4b30135c`), which this test failed on: Theodore Roosevelt's
    /// held 18,347 documents, 10,780 of them from outside the term, and John F. Kennedy's 12,009, 1,635 from outside.
    private static func presidentsScope(_ profile: AdministrationProfile, map: SemanticMapFixture.Loaded,
                                        dates: SeriesDates) throws -> SemanticMapColouring.ScopeMask {
        let term = try #require(SemanticMapTerm(profile: profile), "\(profile.id)")
        return SemanticMapColouring.scopeMask(term: term, dates: dates, map: map.map, index: map.index,
                                              handovers: try PresidentialHandoversTests.bundled(),
                                              eraForVolume: { _ in nil })
    }

    /// A president's scope is the term's documents (#2157): each document dated in the term by the rule the
    /// administrations' profiles count with, a day from the term's first up to the successor's first and a span
    /// reaching into the term, and no other, whatever its volume holds besides. A document dated on a day the term shares
    /// is in it only where the list gives it to this president (row L168), and the profiles count the same ones, so every
    /// administration's scope is its profile, whichever way its shared days fell.
    ///
    /// Theodore Roosevelt's volumes run from the 1890s into the 1910s, and some of John F. Kennedy's into Lyndon B.
    /// Johnson's term; each scope is held to its profile's own count, its documents dated to a day and its spans.
    @Test("A scope named for a president holds the documents dated in the term, and no others")
    func aPresidentsScopeIsTheTerm() throws {
        let (map, maps) = try Self.bundledMaps()
        let url = try #require(appBundledURL(forResource: "administration-profiles-index", withExtension: "json"))
        let profiles = try AdministrationProfilesIndex(contentsOf: url)
        // The documents the list gives each administration, by their rows.
        var listed: [Int: String] = [:]
        for document in try PresidentialHandoversTests.bundled().documents where document.dating == .day {
            if let row = map.index.row(documentID: document.documentId, volumeID: document.volumeId) {
                listed[row] = document.administrationID
            }
        }
        #expect(listed.count == 134, "every listed document of a day, but for the chapter of 1901")
        // Every administration's documents, counted here in one pass, are its profile's.
        let terms = try profiles.administrations.map { profile in
            (id: profile.id, first: try Self.day(iso: profile.start), end: try profile.end.map(Self.day(iso:)) ?? .max)
        }
        var counted: [String: Int] = [:]
        maps.dates.forEachRange { row, range in
            guard range.isDated else { return }
            if let id = listed[row] {
                counted[id, default: 0] += 1
                return
            }
            for term in terms where range.last >= term.first && range.first < term.end { counted[term.id, default: 0] += 1 }
        }
        for profile in profiles.administrations {
            #expect(counted[profile.id, default: 0] == profile.pointDocCount + profile.rangeDocCount, "\(profile.president)")
        }
        // And the map's scope holds those very documents, for a term that gains by the list, one that loses, and one it
        // leaves as it was.
        for id in ["t-roosevelt", "kennedy", "f-roosevelt", "truman"] {
            let profile = try #require(profiles.administrations.first { $0.id == id })
            let days = try #require(terms.first { $0.id == id })
            let mask = try Self.presidentsScope(profile, map: map, dates: maps.dates)
            var outside = 0
            maps.dates.forEachRange { row, range in
                guard row < mask.flags.count else { return }
                let holds = listed[row].map { $0 == id } ?? (range.isDated && range.last >= days.first && range.first < days.end)
                if holds != (mask.flags[row] == 0) { outside += 1 }
            }
            let term = profile.pointDocCount + profile.rangeDocCount
            #expect(outside == 0, "\(profile.president): \(outside) documents in or out of scope against the term")
            #expect(mask.documentCount == term,
                    "\(profile.president): \(mask.documentCount) documents in scope, \(term) in the term")
            // The spans the line counts are the profile's own, and so are the volumes the term's documents fall in.
            #expect(mask.spanDocumentCount == profile.rangeDocCount,
                    "\(profile.president): \(mask.spanDocumentCount) spans in scope, \(profile.rangeDocCount) in the term")
            #expect(mask.documentsByVolume.values.reduce(0, +) == mask.documentCount)
            #expect(mask.volumeCount == mask.documentsByVolume.count && mask.unplacedDocumentCount == 0)
            #expect(mask.volumeCount == profile.volumeCount,
                    "\(profile.president): \(mask.volumeCount) volumes in scope, \(profile.volumeCount) in the profile")
        }
    }

    /// Lyndon B. Johnson's first day, 22 November 1963, as the series counts days.
    private static let succession = day(1963, 11, 22)

    /// John F. Kennedy's term, which ends where Lyndon B. Johnson's begins.
    private static let kennedy = SemanticMapTerm(administrationID: "kennedy", president: "John F. Kennedy",
                                                 firstDay: day(1961, 1, 20), endDay: succession)

    /// A document dated to one day.
    private static func on(_ year: Int, _ month: Int, _ day: Int) -> SeriesMapArtifacts.DayRange {
        let number = Self.day(year, month, day)
        return SeriesMapArtifacts.DayRange(first: number, last: number)
    }

    /// A document the list places on `day`.
    private static func listed(_ day: String, _ administration: String,
                               dating: PresidentialHandovers.Listing.Dating = .day) -> PresidentialHandovers.Listing {
        PresidentialHandovers.Listing(volumeId: "v1", documentId: "d1", day: day, dating: dating,
                                      administrationID: administration, basis: .evidence)
    }

    /// Kennedy's term shares its first day with Eisenhower and its last with Johnson (row L168). Until L168 the first was
    /// wholly his and the last wholly Johnson's, so the scope held Eisenhower's telegram of 9 a.m. in Elisabethville on
    /// 20 January 1961 and left out one of 8 a.m. in Washington on 22 November 1963.
    @Test("Of a day two presidents share, a term holds the documents the list gives it")
    func aTermHoldsItsPartOfASharedDay() throws {
        let term = Self.kennedy
        #expect(term.holds(Self.on(1963, 11, 22), listed: Self.listed("1963-11-22", "kennedy")))
        #expect(!term.holds(Self.on(1963, 11, 22), listed: Self.listed("1963-11-22", "l-johnson")))
        #expect(!term.holds(Self.on(1961, 1, 20), listed: Self.listed("1961-01-20", "eisenhower")))
        #expect(term.holds(Self.on(1961, 1, 20), listed: Self.listed("1961-01-20", "kennedy")))
        // The list speaks for the day it was read for, and never for a span, which counts in every term it meets.
        #expect(!term.holds(Self.on(1963, 11, 23), listed: Self.listed("1963-11-22", "kennedy")))
        let january = SeriesMapArtifacts.DayRange(first: Self.day(1961, 1, 1), last: Self.day(1961, 1, 31))
        #expect(term.holds(january, listed: Self.listed("1961-01-20", "eisenhower", dating: .span)))
        // The same over the bundled map: his last morning's telegram is in, and Eisenhower's of his first day is out.
        let (map, maps) = try Self.bundledMaps()
        func scope(_ handovers: PresidentialHandovers?) -> SemanticMapColouring.ScopeMask {
            SemanticMapColouring.scopeMask(term: term, dates: maps.dates, map: map.map, index: map.index,
                                           handovers: handovers, eraForVolume: { _ in nil })
        }
        let mask = scope(try PresidentialHandoversTests.bundled())
        func inScope(_ mask: SemanticMapColouring.ScopeMask, _ volume: String, _ document: String) throws -> Bool {
            mask.flags[try #require(map.index.row(documentID: document, volumeID: volume))] == 0
        }
        #expect(try inScope(mask, "frus1961-63v04", "d322") && inScope(mask, "frus1961-63v06", "d3"))
        #expect(try !inScope(mask, "frus1961-63v20", "d8") && !inScope(mask, "frus1961-63v16", "d30"))
        #expect(mask.documentCount == 10_376 && mask.volumeCount == 31, "\(mask.documentCount) in \(mask.volumeCount)")
        // With no list a host's map goes by the days alone, as before L168.
        let byDay = scope(nil)
        #expect(try !inScope(byDay, "frus1961-63v04", "d322") && inScope(byDay, "frus1961-63v20", "d8"))
        #expect(byDay.documentCount == 10_374)
    }

    @Test("A term holds its first day and not its successor's, a span that meets it, and no undated document")
    func aTermHoldsItsDays() {
        let term = Self.kennedy
        #expect(term.holds(Self.on(1961, 1, 20)) && term.holds(Self.on(1963, 11, 21)))
        #expect(!term.holds(Self.on(1961, 1, 19)))
        // The day of a succession is the successor's, for a document the list doesn't place.
        #expect(!term.holds(Self.on(1963, 11, 22)), "the day of the succession is Lyndon B. Johnson's")
        // A span is in the term where it meets it, whichever end it leaves by.
        #expect(term.holds(SeriesMapArtifacts.DayRange(first: Self.day(1960, 11, 9), last: Self.day(1961, 1, 20))))
        #expect(!term.holds(SeriesMapArtifacts.DayRange(first: Self.day(1960, 11, 9), last: Self.day(1961, 1, 19))))
        #expect(term.holds(SeriesMapArtifacts.DayRange(first: Self.day(1963, 11, 21), last: Self.day(1964, 3, 1))))
        #expect(!term.holds(SeriesMapArtifacts.DayRange(first: Self.succession, last: Self.day(1964, 3, 1))))
        #expect(term.holds(SeriesMapArtifacts.DayRange(first: Self.day(1960, 1, 1), last: Self.day(1965, 1, 1))))
        #expect(!term.holds(.undated))
        // A sitting administration's term has no end.
        let sitting = SemanticMapTerm(administrationID: "trump-2", president: "Donald J. Trump",
                                      firstDay: Self.day(2025, 1, 20), endDay: nil)
        #expect(sitting.holds(Self.on(2026, 12, 4)) && !sitting.holds(Self.on(2025, 1, 19)))
    }

    /// A profile for the term's tests, whose counts and volumes they do not read.
    private static func profile(_ id: String, start: String, end: String?) -> AdministrationProfile {
        AdministrationProfile(id: id, number: 35, president: "John F. Kennedy", party: "Democratic", start: start,
                              end: end, pointDocCount: 0, rangeDocCount: 0, volumeCount: 0, volumeCountPointOnly: 0,
                              coverageEarliest: nil, coverageLatest: nil, volumes: [])
    }

    @Test("A profile's term runs from its first day to its successor's, and a profile whose days cannot be read has none")
    func aProfilesTerm() throws {
        let term = try #require(SemanticMapTerm(profile: Self.profile("kennedy", start: "1961-01-20", end: "1963-11-22")))
        #expect(term == Self.kennedy)
        let sitting = try #require(SemanticMapTerm(profile: Self.profile("trump-2", start: "2025-01-20", end: nil)))
        #expect(sitting.endDay == nil && sitting.firstDay == Self.day(2025, 1, 20))
        // Not a day, or a term that ends before it begins: the map scopes such a profile by its volumes, as before L97.
        for (start, end) in [("1961", "1963-11-22"), ("1961-01-20", "1963-11"), ("1961-13-20", "1963-11-22"),
                             ("", nil), ("1963-11-22", "1961-01-20"), ("1961-01-20", "1961-01-20")] as [(String, String?)] {
            #expect(SemanticMapTerm(profile: Self.profile("x", start: start, end: end)) == nil, "\(start) to \(end ?? "now")")
        }
        // Every administration the bundled profiles name has a term.
        let url = try #require(appBundledURL(forResource: "administration-profiles-index", withExtension: "json"))
        let profiles = try AdministrationProfilesIndex(contentsOf: url).administrations
        #expect(!profiles.isEmpty)
        #expect(profiles.filter { SemanticMapTerm(profile: $0) == nil }.map(\.id).isEmpty)
    }

    /// A mask of `documents` in `volumes`, `spans` of them dated to a span.
    private static func termMask(_ documents: Int, in volumes: Int, spans: Int) -> SemanticMapColouring.ScopeMask {
        var mask = SemanticMapColouring.ScopeMask(flags: [], documentCount: documents, volumeCount: volumes,
                                                  regionEraCounts: [:], unplacedDocumentCount: 0,
                                                  documentsByVolume: [:])
        mask.spanDocumentCount = spans
        return mask
    }

    @Test("A term's line names its documents, the days it holds and their volumes, never whole volumes, and its spans")
    func aTermsLine() {
        let line = { (mask: SemanticMapColouring.ScopeMask, term: SemanticMapTerm) in
            SemanticMapColouring.scopeSummary(term: term, mask: mask, locale: Self.english)
        }
        // Kennedy's line as the map draws it, which the manuals quote: his profile's 10,376 documents in 31 volumes,
        // 946 of them dated to a span. The last day named is the day his successor took office, which the two share.
        #expect(line(Self.termMask(10_376, in: 31, spans: 946), Self.kennedy)
                == "In scope: the 10,376 documents on the map dated in the term, January 20, 1961, to November 22, 1963, in 31 volumes. "
                + "Of them, 946 are dated to a span rather than a day, and are in scope because the span overlaps the term.")
        #expect(line(Self.termMask(2, in: 1, spans: 1), Self.kennedy)
                == "In scope: the 2 documents on the map dated in the term, January 20, 1961, to November 22, 1963, in 1 volume. "
                + "One of them is dated to a span rather than a day, and is in scope because the span overlaps the term.")
        #expect(line(Self.termMask(1_200, in: 3, spans: 1_025), Self.kennedy).hasSuffix(
            "Of them, 1,025 are dated to a span rather than a day, and are in scope because the span overlaps the term."))
        let sitting = SemanticMapTerm(administrationID: "trump-2", president: "Donald J. Trump",
                                      firstDay: Self.day(2025, 1, 20), endDay: nil)
        #expect(line(Self.termMask(1, in: 1, spans: 0), sitting)
                == "In scope: the 1 document on the map dated in the term, from January 20, 2025, in 1 volume.")
        #expect(line(Self.termMask(0, in: 0, spans: 0), Self.kennedy) == "No mapped documents in this scope.")
        #expect(!line(Self.termMask(10_376, in: 31, spans: 946), Self.kennedy).contains("whole"))
        // The first day takes a comma after its year only where the reader's form of a date puts one before it (row
        // 1.1's copy pass, answer 399): a British reader's line has none.
        #expect(SemanticMapColouring.scopeSummary(term: Self.kennedy, mask: Self.termMask(2, in: 1, spans: 0),
                                                  locale: Locale(identifier: "en_GB"))
                == "In scope: the 2 documents on the map dated in the term, 20 January 1961 to 22 November 1963, in 1 volume.")
    }

    @Test("The request carries a president's term beside its volumes in both encodings; an older payload reads without it")
    func theRequestCarriesTheTerm() throws {
        let volumes = ["frus1961-63v05", "frus1961-63v10"]
        let request = SemanticMapRequest(volumeIDs: volumes, scopeLabel: "John F. Kennedy", lensRawValue: "era",
                                         administrationID: "kennedy")
        let decoded = try JSONDecoder().decode(SemanticMapRequest.self, from: JSONEncoder().encode(request))
        #expect(decoded == request && decoded.administrationID == "kennedy")
        let continued = try #require(SemanticMapRequest.from(userInfo: request.userInfo))
        #expect(continued == request)
        #expect(request.userInfo["administration"] as? String == "kennedy")
        // The volumes travel beside the term, so a build before L97 opens the map it opened before.
        #expect(continued.volumeIDs == volumes)

        let older = try JSONDecoder().decode(SemanticMapRequest.self, from: Data(
            #"{"lensRawValue":"era","volumeIDs":["frus1961-63v05"],"scopeLabel":"John F. Kennedy"}"#.utf8))
        #expect(older.administrationID == nil)
        let olderInfo = try #require(SemanticMapRequest.from(userInfo: ["lens": "era", "volumeIds": ["frus1961-63v05"]]))
        #expect(olderInfo.administrationID == nil)
        // Part of the window's identity: the term and its volumes, whole, are two maps.
        #expect(request != SemanticMapRequest(volumeIDs: volumes, scopeLabel: "John F. Kennedy", lensRawValue: "era"))
    }

    // MARK: A range of dates (row L179, the owner's answer 757)

    /// The range between two days.
    private static func range(_ first: (Int, Int, Int), _ last: (Int, Int, Int)) -> SemanticMapDateRange {
        SemanticMapDateRange(day(first.0, first.1, first.2), day(last.0, last.1, last.2))
    }

    /// The Cuban missile crisis: October 16 to 28, 1962.
    private static let crisis = range((1962, 10, 16), (1962, 10, 28))

    @Test("A range holds a document whose days all lie inside it, and leaves out a span that runs past it")
    func aRangeHoldsWhatIsDatedInsideIt() throws {
        let range = Self.crisis
        // Its own first and last days, and none beside them.
        #expect(range.holds(Self.on(1962, 10, 16)) && range.holds(Self.on(1962, 10, 28)))
        #expect(!range.holds(Self.on(1962, 10, 15)) && !range.holds(Self.on(1962, 10, 29)))
        // A span is in it whole, or it is left out; one that never meets it is neither.
        let span = { (first: Int32, last: Int32) in SeriesMapArtifacts.DayRange(first: first, last: last) }
        let inside = span(Self.day(1962, 10, 16), Self.day(1962, 10, 28))
        #expect(range.holds(inside) && !range.leavesOut(inside))
        for past in [span(Self.day(1962, 10, 15), Self.day(1962, 10, 20)), span(Self.day(1962, 10, 28), Self.day(1962, 10, 29)),
                     span(Self.day(1962, 1, 1), Self.day(1963, 12, 31))] {
            #expect(!range.holds(past) && range.leavesOut(past), "\(past)")
        }
        let before = span(Self.day(1961, 1, 1), Self.day(1962, 10, 15))
        #expect(!range.holds(before) && !range.leavesOut(before))
        #expect(!range.leavesOut(Self.on(1962, 10, 15)), "a day outside the range is not left out of it")
        #expect(!range.holds(.undated) && !range.leavesOut(.undated))
        // The two days in either order are one range, and one day is a range.
        #expect(SemanticMapDateRange(range.lastDay, range.firstDay) == range && !range.isOneDay)
        #expect(Self.range((1962, 10, 22), (1962, 10, 22)).isOneDay)
    }

    /// Counted apart from the kit, in Python over `series-dates.bin`: the documents dated to one day of the range and to a
    /// span inside it, the volumes they fall in, and the spans that run past it.
    ///
    /// By a term's rule the crisis would hold 998 documents, 694 of them notes dated to a year and more (the question the
    /// owner answered): the first figures here are why a range has a rule of its own.
    @Test("Over the bundled dates a range counts the documents dated inside it, and those it leaves out", arguments: [
        (crisis, 302, 2, 21, 694),
        (range((1950, 6, 25), (1950, 6, 30)), 160, 0, 9, 759),
        (range((1945, 1, 1), (1945, 12, 31)), 11_307, 107, 31, 191),
        (range((1962, 10, 22), (1962, 10, 22)), 27, 0, 9, 695),
        (range((1941, 12, 7), (1941, 12, 7)), 27, 0, 6, 1),
        // January 4, 1903: no document is dated to it, and no span covers it.
        (range((1903, 1, 4), (1903, 1, 4)), 0, 0, 0, 0),
        // The whole series, from its first day to its last.
        (range((1620, 11, 3), (1991, 11, 20)), 303_476, 11_140, 553, 0),
    ] as [(SemanticMapDateRange, Int, Int, Int, Int)])
    func aRangeOverTheBundledDates(range: SemanticMapDateRange, days: Int, spans: Int, volumes: Int, leftOut: Int) throws {
        let (map, maps) = try Self.bundledMaps()
        let mask = SemanticMapColouring.scopeMask(range: range, dates: maps.dates, map: map.map, index: map.index,
                                                  eraForVolume: { _ in nil })
        #expect(mask.documentCount == days + spans && mask.spanDocumentCount == spans, "\(mask.documentCount)")
        #expect(mask.volumeCount == volumes && mask.leftOutDocumentCount == leftOut)
        // Everything that reads the scope reads these flags, so they are the rule's, row for row.
        #expect(mask.flags.count == map.map.documentCount)
        #expect(mask.flags.reduce(0) { $0 + ($1 == 0 ? 1 : 0) } == mask.documentCount)
        var wrong = 0
        maps.dates.forEachRange { row, dated in if range.holds(dated) != (mask.flags[row] == 0) { wrong += 1 } }
        #expect(wrong == 0)
        #expect(mask.documentsByVolume.values.reduce(0, +) == mask.documentCount && mask.unplacedDocumentCount == 0)
        // The regions' counts are the scope's, by the same flags.
        #expect(mask.regionCounts.values.reduce(0, +) <= mask.documentCount)
        // The timeline over it draws the documents of one day, but for those of before 1860.
        let chronology = SeriesChronology(dates: maps.dates, colours: nil, scope: mask.flags)
        #expect(chronology.placed + chronology.beforeFirstDecade == days && chronology.span == spans)
    }

    /// A mask of `documents` in `volumes`, with `leftOut` documents whose spans run past the range.
    private static func rangeMask(_ documents: Int, in volumes: Int, leavingOut leftOut: Int) -> SemanticMapColouring.ScopeMask {
        var mask = termMask(documents, in: volumes, spans: 0)
        mask.leftOutDocumentCount = leftOut
        return mask
    }

    @Test("A range's line names its days, counts what is dated inside them, and says what it leaves out")
    func aRangesLine() {
        let line = { (range: SemanticMapDateRange, documents: Int, volumes: Int, leftOut: Int) in
            SemanticMapColouring.scopeSummary(range: range, mask: Self.rangeMask(documents, in: volumes, leavingOut: leftOut),
                                              locale: Self.english)
        }
        let day = Self.range((1962, 10, 22), (1962, 10, 22))
        #expect(line(Self.crisis, 304, 21, 694)
                == "In scope: the 304 documents on the map dated from October 16 to 28, 1962, in 21 volumes. "
                + "The 694 dated to spans that run past those days are left out.")
        #expect(line(day, 27, 9, 695)
                == "In scope: the 27 documents on the map dated October 22, 1962, in 9 volumes. "
                + "The 695 dated to spans that run past that day are left out.")
        // One document, with one left out and with none.
        #expect(line(Self.crisis, 1, 1, 1)
                == "In scope: the one document on the map dated from October 16 to 28, 1962. "
                + "The one dated to a span that runs past those days is left out.")
        #expect(line(day, 1, 1, 1)
                == "In scope: the one document on the map dated October 22, 1962. "
                + "The one dated to a span that runs past that day is left out.")
        #expect(line(day, 1, 1, 0) == "In scope: the one document on the map dated October 22, 1962.")
        // None, with some left out and with none.
        #expect(line(Self.crisis, 0, 0, 1_204)
                == "No document on the map is dated from October 16 to 28, 1962. "
                + "The 1,204 dated to spans that run past those days are left out.")
        #expect(line(day, 0, 0, 0) == "No document on the map is dated October 22, 1962.")
        // The exports print it too, so it takes no contraction.
        #expect(!line(Self.crisis, 304, 21, 694).contains("’"))
    }

    @Test("A range is named by the parts its days don't share, in the reader's region")
    func aRangesName() {
        let name = { (range: SemanticMapDateRange, locale: String) in range.name(locale: Locale(identifier: locale)) }
        #expect(name(Self.crisis, "en_US") == "October 16 to 28, 1962")
        #expect(name(Self.range((1962, 10, 16), (1962, 11, 3)), "en_US") == "October 16 to November 3, 1962")
        // Across years the first keeps its year, and the comma American usage puts after it.
        #expect(name(Self.range((1962, 10, 16), (1963, 3, 3)), "en_US") == "October 16, 1962, to March 3, 1963")
        #expect(name(Self.range((1962, 10, 22), (1962, 10, 22)), "en_US") == "October 22, 1962")
        #expect(name(Self.crisis, "en_GB") == "16 to 28 October 1962")
        #expect(name(Self.range((1962, 10, 16), (1963, 3, 3)), "en_GB") == "16 October 1962 to 3 March 1963")
        // A region that joins two days with a mark of its own keeps it.
        #expect(name(Self.crisis, "ja_JP") == "1962年10月16日～28日")
        #expect(Self.crisis.phrase(locale: Self.english) == "dated from October 16 to 28, 1962")
        #expect(Self.range((1962, 10, 22), (1962, 10, 22)).phrase(locale: Self.english) == "dated October 22, 1962")
    }

    /// A picker sets the month, then the year, then the day, and each is a choice (measured on iOS 27.2's wheels and on the
    /// Mac's field as it is typed). Until its review *Dates* kept the day the other picker had been dragged to: over October
    /// 16 to 28, 1962, a last day turned to February 1, 1963, left the first at February 28, 1962.
    @Test("A day moved past the other takes it along, and gives it back the day the reader chose")
    func aDayOnItsWayPastTheOther() {
        var chosen = SemanticMapDateChoice(Self.crisis)
        for day in [Self.day(1962, 2, 28), Self.day(1963, 2, 28), Self.day(1963, 2, 1)] { chosen.setLast(day) }
        #expect(chosen.range == Self.range((1962, 10, 16), (1963, 2, 1)))
        chosen = SemanticMapDateChoice(Self.crisis)
        chosen.setLast(Self.day(1962, 2, 28))
        #expect(chosen.range == Self.range((1962, 2, 28), (1962, 2, 28)), "a range never ends before it starts")
        // And the first day, on its way to November 1961 by way of November 1962.
        chosen = SemanticMapDateChoice(Self.crisis)
        for day in [Self.day(1962, 11, 16), Self.day(1961, 11, 16), Self.day(1961, 11, 1)] { chosen.setFirst(day) }
        #expect(chosen.range == Self.range((1961, 11, 1), (1962, 10, 28)))
        // A day left past the other keeps it along, and the next day chosen there is the reader's own.
        chosen.setLast(Self.day(1950, 6, 30))
        #expect(chosen.range == Self.range((1950, 6, 30), (1950, 6, 30)))
        chosen.setFirst(Self.day(1950, 6, 25))
        #expect(chosen.range == Self.range((1950, 6, 25), (1950, 6, 30)))
        chosen.setLast(Self.day(1950, 7, 1))
        #expect(chosen.range == Self.range((1950, 6, 25), (1950, 7, 1)))
    }

    @Test("A figure under a range names it as the line does, on each map's plate, and so does a capture")
    func aRangesPlates() throws {
        let (map, maps) = try Self.bundledMaps()
        let scope = SemanticMapPlateScope.range(Self.crisis)
        let mask = SemanticMapColouring.scopeMask(range: Self.crisis, dates: maps.dates, map: map.map, index: map.index,
                                                  eraForVolume: { _ in nil })
        let sentence = SemanticMapColouring.scopeSummary(range: Self.crisis, mask: mask, locale: Self.english)
        func meaning(_ scope: SemanticMapPlateScope, _ count: Int) throws -> [String] {
            try #require(SemanticMapExport.provenance(
                index: map.mapIndex, scopeLabel: "x", scopedDocumentCount: count, lens: .cluster, indexedVolumeCount: 4,
                figureTitle: "Semantic map", plateScope: scope, locale: Self.english).plate).scope
        }
        #expect(try meaning(scope, 304) == ["This figure only colors the 304 documents dated from October 16 to 28, 1962.",
                                            "It names only their regions."])
        #expect(try meaning(.range(Self.range((1903, 1, 4), (1903, 1, 4))), 0)
                == ["None of the documents is dated January 4, 1903, so this figure colors none."])
        // The timeline: a range that starts in the timeline's first decade or later names no first year, as a term doesn't.
        func opening(_ range: SemanticMapDateRange) -> String {
            let mask = SemanticMapColouring.scopeMask(range: range, dates: maps.dates, map: map.map, index: map.index,
                                                      eraForVolume: { _ in nil })
            return SeriesMapsExport.chronologyPlateOpening(
                index: maps.index, chronology: SeriesChronology(dates: maps.dates, colours: nil, scope: mask.flags),
                scope: (.range(range), mask.documentCount), locale: Self.english)
        }
        #expect(opening(Self.crisis)
                == "Of the 304 documents dated from October 16 to 28, 1962, the figure draws the 302 dated to a single day.")
        #expect(opening(Self.range((1849, 1, 1), (1861, 12, 31))).hasSuffix("dated to a single day from 1860 on."))
        // The table's statement carries the line as the screen says it.
        let statement = SemanticMapExport.provenance(
            index: map.mapIndex, scopeLabel: "x", scopedDocumentCount: 304, lens: .cluster, indexedVolumeCount: 4,
            scopeDescription: sentence, locale: Self.english).corpusStatement
        #expect(statement?.hasSuffix("This table counts only documents inside the current scope. " + sentence) == true)
        #expect(SemanticMapCapture.sourceDescription(scope: scope, locale: Self.english)
                == "Semantic map selection from the documents dated from October 16 to 28, 1962")
    }

    @Test("The request carries a range in both encodings, beside the volumes an older build draws under a name of their own")
    func theRequestCarriesTheRange() throws {
        let volumes = ["frus1961-63v10", "frus1961-63v11"]
        func mask(_ documentsByVolume: [String: Int]) -> SemanticMapColouring.ScopeMask {
            SemanticMapColouring.ScopeMask(flags: [], documentCount: documentsByVolume.values.reduce(0, +),
                                           volumeCount: documentsByVolume.count, regionEraCounts: [:],
                                           unplacedDocumentCount: 0, documentsByVolume: documentsByVolume)
        }
        let sent = Self.crisis.volumesInItsPlace(mask: mask([volumes[1]: 110, volumes[0]: 2]), locale: Self.english)
        let request = SemanticMapRequest(volumeIDs: sent.ids, scopeLabel: sent.name, lensRawValue: "era", dateRange: Self.crisis)
        let decoded = try JSONDecoder().decode(SemanticMapRequest.self, from: JSONEncoder().encode(request))
        #expect(decoded == request && decoded.dateRange == Self.crisis)
        let continued = try #require(SemanticMapRequest.from(userInfo: request.userInfo))
        #expect(continued == request)
        // What Handoff takes: a property list's own types.
        #expect(PropertyListSerialization.propertyList(request.userInfo, isValidFor: .binary))

        // A build before L179 reads neither key, and these two instead: whole volumes, under a name that says so.
        #expect(continued.volumeIDs == volumes)
        #expect(continued.scopeLabel == "Volumes with documents dated from October 16 to 28, 1962")
        // Neither for a range that holds nothing, nor before the map is read: such a build takes an empty list for the whole
        // series, and would draw it all under the range's name.
        for nothing in [mask([:]), nil] {
            let sent = Self.crisis.volumesInItsPlace(mask: nothing)
            #expect(sent.ids == nil && sent.name == nil)
        }

        // And this build reads a payload from before L179 without a range, and half a range as none.
        let older = try JSONDecoder().decode(SemanticMapRequest.self, from: Data(#"{"lensRawValue":"era"}"#.utf8))
        #expect(older.dateRange == nil)
        #expect(try #require(SemanticMapRequest.from(userInfo: ["lens": "era", "rangeFirstDay": 5])).dateRange == nil)
        // Days in the wrong order are the range between them.
        let turned = try JSONDecoder().decode(SemanticMapDateRange.self, from: Data(#"{"firstDay":9,"lastDay":2}"#.utf8))
        #expect(turned == SemanticMapDateRange(2, 9) && turned.firstDay == 2)
        // Part of the window's identity: two ranges are two windows.
        #expect(request != SemanticMapRequest(volumeIDs: volumes, scopeLabel: request.scopeLabel, lensRawValue: "era"))
    }
}
