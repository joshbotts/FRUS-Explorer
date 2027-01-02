// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// The groups a cross-reference graph draws where its canvas has no room for every document (row L190, #2427; the owner's answer
/// 1014): how far it groups, what each group holds and is called, what opening one shows, and the timeline's groups by date.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
@Suite("A cross-reference graph in groups (#2427)")
struct CrossReferenceGraphGroupsTests {

    // MARK: The fixture

    private static let central = "frus1950v01/d85"

    /// A volume's name as the app gives one.
    private static func name(_ volumeId: String) -> String {
        FRUSShortCitation.name(readFrom: volumeId) ?? volumeId
    }

    private static func node(_ key: String, _ kind: DisplayNode.Kind, date: String? = nil) -> DisplayNode {
        let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
        return DisplayNode(id: key, kind: kind,
                           metadata: CrossReferenceNodeMetadata(documentId: parts[1], volumeId: parts[0], documentNumber: nil,
                                                                header: "Head", dateline: nil, dateISO: date),
                           isDownloaded: true, degree: 1, volumeName: name(parts[0]))
    }

    private static func edge(_ source: String, _ target: String, count: Int = 1, text: String? = nil) -> DisplayEdge {
        DisplayEdge(source: source, target: target, referenceType: .footnote, contexts: text.map { [$0] } ?? [], referenceCount: count,
                    degree: source == central || target == central ? 1 : 2)
    }

    /// A graph with every case the groups have to tell apart:
    /// - three documents of 1950, vol. I and one of 1951, vol. I that cite the center, and two of 1950, vol. I that it cites;
    /// - farther out, three documents and a page of 1951, vol. I, two of 1951, vol. II, one of 1951, vol. III, two of 1948,
    ///   vol. I, pt. 2, and one of 1961–1963, vol. V;
    /// - an archival node for one of the farther documents, and one for a document that stands by itself.
    private static func graph() -> (nodes: [DisplayNode], edges: [DisplayEdge]) {
        let citing = ["frus1950v01/d1", "frus1950v01/d2", "frus1950v01/d3", "frus1951v01/d9"]
        let cited = ["frus1950v01/d4", "frus1950v01/d5"]
        let farther = ["frus1951v01/d10", "frus1951v01/d11", "frus1951v01/d12", "frus1951v01/pg_40", "frus1951v02/d1", "frus1951v02/d2",
                       "frus1951v03/d1", "frus1948v01p2/d1", "frus1948v01p2/d2", "frus1961-63v05/d3"]
        var nodes = [node(central, .central)] + citing.map { node($0, .inbound) } + cited.map { node($0, .outbound) }
            + farther.map { node($0, .extended) }
        var edges = citing.map { edge($0, central) } + cited.map { edge(central, $0) }
        // Each farther document cites the document of 1951, vol. I that cites the center, d10 three times over, and d10 cites d11.
        edges += farther.map { edge($0, "frus1951v01/d9", count: $0 == "frus1951v01/d10" ? 3 : 1, text: "See Document 9.") }
        edges.append(edge("frus1951v01/d10", "frus1951v01/d11"))
        edges.append(edge("frus1951v02/d1", "frus1950v01/d1"))
        for document in ["frus1951v01/d11", "frus1951v01/d9"] {
            let unit = DisplayNode(id: "unit/\(document)/lot:A", kind: .unit(collectionId: "lot:A", name: "A"), metadata: nil, isDownloaded: true)
            nodes.append(unit)
            edges.append(edge(document, unit.id))
        }
        return (nodes, edges)
    }

    private static func display(_ grouping: GraphGrouping, open: Set<String> = []) -> CrossReferenceGraphDisplay.GroupedDisplay {
        let (nodes, edges) = graph()
        return CrossReferenceGraphDisplay.groupedDisplay(nodes: nodes, edges: edges, grouping: grouping, openKeys: open)
    }

    /// Each group of a display, with how many documents and pages it stands for.
    private static func groups(_ display: CrossReferenceGraphDisplay.GroupedDisplay) -> [String: Int] {
        Dictionary(uniqueKeysWithValues: display.nodes.compactMap { node in node.group.map { (node.id, $0.count) } })
    }

    // MARK: What each grouping holds

    @Test("Farther documents are grouped by volume first, each volume with more than one of them, and everything else stands")
    func fartherByVolume() {
        let display = Self.display(.fartherByVolume)
        #expect(Self.groups(display) == ["volume/extended/frus1951v01": 4, "volume/extended/frus1951v02": 2,
                                         "volume/extended/frus1948v01p2": 2])
        let alone = Set(display.nodes.filter { $0.group == nil }.map(\.id))
        // The center, its six references, the two farther documents that are their volume's only ones, and the archival node of
        // the one document that stands by itself. The other archival node went with its document.
        #expect(alone == [Self.central, "frus1950v01/d1", "frus1950v01/d2", "frus1950v01/d3", "frus1951v01/d9", "frus1950v01/d4",
                          "frus1950v01/d5", "frus1951v03/d1", "frus1961-63v05/d3", "unit/frus1951v01/d9/lot:A"], "\(alone.sorted())")
        #expect(display.isInGroups && display.openGroups.isEmpty)
    }

    @Test("Direct references are grouped next, those that cite apart from those that are cited, and never with farther ones")
    func directByVolume() {
        let display = Self.display(.byVolume)
        #expect(Self.groups(display) == ["volume/inbound/frus1950v01": 3, "volume/outbound/frus1950v01": 2, "volume/extended/frus1951v01": 4,
                                         "volume/extended/frus1951v02": 2, "volume/extended/frus1948v01p2": 2])
        // In one order every time, on which the layout depends: the documents that stand alone, the groups, and then the archival nodes.
        #expect(display.nodes.map(\.id) == [
            Self.central, "frus1951v01/d9", "frus1951v03/d1", "frus1961-63v05/d3", "volume/inbound/frus1950v01", "volume/outbound/frus1950v01",
            "volume/extended/frus1948v01p2", "volume/extended/frus1951v01", "volume/extended/frus1951v02", "unit/frus1951v01/d9/lot:A"])
    }

    @Test("Then the volumes' years, where a group of years whose documents are all of one volume is that volume's")
    func byYears() {
        let farther = Self.display(.fartherByYears)
        #expect(Self.groups(farther) == ["volume/inbound/frus1950v01": 3, "volume/outbound/frus1950v01": 2, "years/extended/1951": 7,
                                         "volume/extended/frus1948v01p2": 2])
        #expect(farther.nodes.contains { $0.id == "frus1961-63v05/d3" }, "a document that's the only one of its years stands by itself")
        // At the last grouping the direct references go by years too: here each way's are all of one volume or stand alone.
        #expect(Self.groups(Self.display(.byYears)) == Self.groups(farther))
    }

    @Test("A graph drawn whole is the graph as built")
    func none() {
        let (nodes, edges) = Self.graph()
        let display = Self.display(.none)
        #expect(display.nodes.map(\.id) == nodes.map(\.id) && display.edges.map(\.id) == edges.map(\.id))
        #expect(!display.isInGroups)
    }

    @Test("A group's edges stand for every reference its documents make or take, and an edge between two of them isn't drawn")
    func edgesAreJoined() throws {
        let display = Self.display(.fartherByVolume)
        #expect(Set(display.edges.map(\.id)).count == display.edges.count, "an edge is drawn twice")
        let ids = Set(display.nodes.map(\.id))
        #expect(display.edges.allSatisfy { ids.contains($0.source) && ids.contains($0.target) }, "an edge leads to no circle")
        // d10's three references, d11's, d12's and the page's, and not d10's to d11.
        let joined = try #require(display.edges.first { $0.source == "volume/extended/frus1951v01" })
        #expect(joined.target == "frus1951v01/d9" && joined.referenceCount == 6 && joined.degree == 2)
        #expect(joined.contexts.isEmpty, "a group's line has no one footnote to show")
        #expect(!display.edges.contains { $0.source == $0.target })
        // One that stands between two documents drawn by themselves is as it was.
        #expect(display.edges.contains { $0.id == "frus1951v03/d1->frus1951v01/d9" && $0.contexts == ["See Document 9."] })
        // Every reference is there but the one inside a group and the one to the archival node that went with it.
        let whole = Self.graph().edges.reduce(0) { $0 + $1.referenceCount }
        #expect(display.edges.reduce(0) { $0 + $1.referenceCount } == whole - 2)
    }

    @Test("Opening a group of years shows its volumes, and opening a volume its documents, with their archival nodes")
    func openingShowsWhatsInside() {
        let years = "years/extended/1951", volume = "volume/extended/frus1951v01"
        let opened = Self.display(.fartherByYears, open: [years])
        #expect(Self.groups(opened) == ["volume/inbound/frus1950v01": 3, "volume/outbound/frus1950v01": 2, volume: 4,
                                        "volume/extended/frus1951v02": 2, "volume/extended/frus1948v01p2": 2])
        #expect(opened.nodes.contains { $0.id == "frus1951v03/d1" }, "a volume with one document there is that document")
        #expect(opened.openGroups == [years])
        let both = Self.display(.fartherByYears, open: [years, volume])
        #expect(both.openGroups == [years, volume])
        #expect(["frus1951v01/d10", "frus1951v01/d11", "frus1951v01/d12", "frus1951v01/pg_40", "unit/frus1951v01/d11/lot:A"]
            .allSatisfy { key in both.nodes.contains { $0.id == key } })
        // A key of another grouping's, or of a graph that's gone, opens nothing and counts as nothing open.
        let stale = Self.display(.fartherByVolume, open: [years, "volume/extended/frus1999v01"])
        #expect(stale.openGroups.isEmpty && Self.groups(stale) == Self.groups(Self.display(.fartherByVolume)))
    }

    @Test("A document's groups are found from the outside in, past those already open")
    func groupsHoldingADocument() {
        let (nodes, _) = Self.graph()
        func keys(_ key: String, _ grouping: GraphGrouping, open: Set<String> = []) -> [String] {
            CrossReferenceGraphDisplay.groupKeys(holding: key, nodes: nodes, grouping: grouping, openKeys: open)
        }
        #expect(keys("frus1951v01/d11", .fartherByYears) == ["years/extended/1951", "volume/extended/frus1951v01"])
        #expect(keys("frus1951v01/d11", .fartherByYears, open: ["years/extended/1951"]) == ["volume/extended/frus1951v01"])
        #expect(keys("frus1951v01/d11", .fartherByVolume) == ["volume/extended/frus1951v01"])
        #expect(keys("frus1951v03/d1", .fartherByYears) == ["years/extended/1951"], "it's the only one of its volume, once the years open")
        #expect(keys("frus1961-63v05/d3", .fartherByYears).isEmpty && keys("frus1951v01/d11", .none).isEmpty)
    }

    @Test("A group is drawn as on this device only where all of its documents' volumes are")
    func aGroupIsDownloadedWhenAllOfItIs() {
        let (built, edges) = Self.graph()
        let nodes = built.map {
            DisplayNode(id: $0.id, kind: $0.kind, metadata: $0.metadata, isDownloaded: $0.volumeId != "frus1951v02", degree: $0.degree)
        }
        func downloaded(_ grouping: GraphGrouping) -> [String: Bool] {
            let display = CrossReferenceGraphDisplay.groupedDisplay(nodes: nodes, edges: edges, grouping: grouping)
            return Dictionary(uniqueKeysWithValues: display.nodes.filter { $0.group?.relation == .extended }.map { ($0.id, $0.isDownloaded) })
        }
        #expect(downloaded(.byVolume) == ["volume/extended/frus1951v01": true, "volume/extended/frus1951v02": false,
                                          "volume/extended/frus1948v01p2": true])
        #expect(downloaded(.fartherByYears) == ["years/extended/1951": false, "volume/extended/frus1948v01p2": true],
                "two of the seven documents of 1951 are of a volume that isn't here")
    }

    // MARK: How far it groups

    /// A graph of 40 direct references, and 400 farther documents, ten each of 40 volumes of ten years.
    private static func large() -> (nodes: [DisplayNode], edges: [DisplayEdge]) {
        let direct = (0..<40).map { "frus1950v0\($0 % 4 + 1)/d\($0 + 100)" }
        let farther = (0..<40).flatMap { volume in (0..<10).map { "frus\(1941 + volume / 4)v0\(volume % 4 + 1)/d\($0)" } }
        return ([node(central, .central)] + direct.map { node($0, .inbound) } + farther.map { node($0, .extended) },
                direct.map { edge($0, central) } + farther.enumerated().map { edge($0.element, direct[$0.offset % 40]) })
    }

    @Test("The network is grouped only as far as the canvas needs: whole where each circle has 60 points a side, and then the finest that gives each 70",
          arguments: [(1_700.0, 1_100.0, GraphGrouping.none, 441), (1_500, 1_000, .fartherByVolume, 81), (1_000, 600, .fartherByVolume, 81),
                      (800, 530, .byVolume, 45), (700, 500, .byVolume, 45), (500, 400, .fartherByYears, 15), (300, 300, .byYears, 12)])
    func groupsAsFarAsItNeeds(width: Double, height: Double, expected: GraphGrouping, circles: Int) {
        let (nodes, edges) = Self.large()
        let grouping = CrossReferenceGraphDisplay.grouping(nodes: nodes, edges: edges, canvasWidth: width, canvasHeight: height)
        #expect(grouping == expected, "\(grouping)")
        let drawn = CrossReferenceGraphDisplay.groupedDisplay(nodes: nodes, edges: edges, grouping: grouping).nodes.count
        #expect(drawn == circles)
        // The rule's own two sizes. At 1,500 by 1,000 each of the 441 has 55 points, and at 800 by 530 each of 81 has 65.
        let side = CrossReferenceGraphDisplay.room(for: drawn, canvasWidth: width, canvasHeight: height)
        if grouping == .none { #expect(side >= 60) } else if grouping != .byYears { #expect(side >= 70) }
        if grouping > .fartherByVolume {
            let finer = GraphGrouping(rawValue: grouping.rawValue - 1)!
            let before = CrossReferenceGraphDisplay.groupedDisplay(nodes: nodes, edges: edges, grouping: finer).nodes.count
            #expect(CrossReferenceGraphDisplay.room(for: before, canvasWidth: width, canvasHeight: height) < 70, "a finer grouping had the room")
        }
    }

    /// Each circle counts, archival ones too: 336 of the 1,278 of NSC 68's graph.
    @Test("How far a graph is grouped counts the archival circles that stay, and not those that go with their documents")
    func archivalCirclesCount() {
        var (nodes, edges) = Self.large()
        let whole = CrossReferenceGraphDisplay.grouping(nodes: nodes, edges: edges, canvasWidth: 1_000, canvasHeight: 600)
        #expect(whole == .fartherByVolume, "precondition")
        // One for each farther document goes with it; one for each direct reference stays, and there's no more room.
        func adding(to documents: [DisplayNode]) -> GraphGrouping {
            var (n, e) = (nodes, edges)
            for document in documents {
                let unit = DisplayNode(id: "unit/\(document.id)/lot", kind: .unit(collectionId: "lot", name: "L"), metadata: nil, isDownloaded: true)
                n.append(unit)
                e.append(Self.edge(document.id, unit.id))
            }
            return CrossReferenceGraphDisplay.grouping(nodes: n, edges: e, canvasWidth: 1_000, canvasHeight: 600)
        }
        #expect(adding(to: nodes.filter { if case .extended = $0.kind { true } else { false } }) == .fartherByVolume)
        #expect(adding(to: nodes.filter { if case .inbound = $0.kind { true } else { false } }) == .byVolume)
        nodes.removeAll(); edges.removeAll()
    }

    // MARK: Words

    @Test("A group says what it holds: its documents and pages, and their volume, their volumes' years or their dates")
    func titles() {
        func group(_ basis: DisplayGroup.Basis, documents: Int, pages: Int) -> DisplayGroup {
            DisplayGroup(relation: .extended, basis: basis, members: (0..<documents).map { Self.node("frus1951v01/d\($0)", .extended) }
                + (0..<pages).map { Self.node("frus1951v01/pg_\($0)", .extended) })
        }
        #expect(group(.volume("FRUS, 1951, vol. I"), documents: 115, pages: 4).title() == "115 documents and 4 pages from FRUS, 1951, vol. I")
        #expect(group(.years("1952–1954"), documents: 306, pages: 20).title() == "306 documents and 20 pages from the volumes of 1952–1954")
        #expect(group(.dates("1949–1950"), documents: 150, pages: 22).title() == "150 documents and 22 pages, 1949–1950")
        #expect(group(.dates("Jun 1967"), documents: 5, pages: 0).title() == "5 documents, Jun 1967")
        // At one end of a line, where two names share a row, it goes by its name alone.
        #expect(group(.volume("FRUS, 1951, vol. I"), documents: 115, pages: 4).name == "FRUS, 1951, vol. I")
        #expect(DisplayNode(id: "dates/inbound/a", kind: .group(group(.dates("Jun 1967"), documents: 5, pages: 0)), metadata: nil,
                            isDownloaded: true).nameAtLineEnd == "Jun 1967")
        // On the canvas: its years, its volume and its count, the pages with it.
        #expect(group(.volume("FRUS, 1951, vol. I"), documents: 115, pages: 4).labelLines() == ["1951", "vol. I", "119 docs"])
        #expect(group(.volume("FRUS, 1952–1954, vol. II, pt. 1"), documents: 3, pages: 0).labelLines() == ["1952–1954", "vol. II, pt. 1", "3 docs"])
        #expect(group(.volume("FRUS, The Paris Peace Conference, 1919, vol. IV"), documents: 2, pages: 0).labelLines()
                == ["The Paris Peace Conference,", "1919, vol. IV", "2 docs"])
        #expect(group(.years("1951"), documents: 228, pages: 0).labelLines() == ["1951", "228 docs"])
    }

    @Test("The line over the graph counts the documents and pages it draws, alone or in a group")
    func note() {
        #expect(DisplayGroup.note(documents: 844, pages: 98) == "844 documents and 98 pages, in groups. Select one to open it.")
        #expect(DisplayGroup.note(documents: 1_509, pages: 0) == "\(1_509.formatted()) documents, in groups. Select one to open it.")
    }

    // MARK: Names (#2439)

    @Test("A volume the catalog doesn't list goes by the name in its id, and every other by its citation")
    func volumeNames() {
        #expect(CrossReferenceGraphDisplay.volumeName("frus1981-88v12", entry: nil) == "FRUS, 1981–1988, vol. XII")
        #expect(CrossReferenceGraphDisplay.volumeName("my-own-volume", entry: nil) == "my-own-volume")
        let listed = VolumeManifestEntry(
            volumeId: "frus1961-63v05", filename: "frus1961-63v05.xml", subseries: "1961-63",
            title: "Foreign Relations of the United States, 1961–1963, Volume V, Soviet Union",
            dateRange: DateRange(earliest: nil, latest: nil), publicationDate: "1998", status: .published,
            editors: [], generalEditor: nil, sizeBytes: 0, tags: [])
        #expect(CrossReferenceGraphDisplay.volumeName("frus1961-63v05", entry: listed) == "FRUS, 1961–1963, vol. V")
    }

    // MARK: Dates

    private static func dated(_ documents: [(key: String, kind: DisplayNode.Kind, date: String)])
        -> (nodes: [DisplayNode], edges: [DisplayEdge], values: [String: TimeInterval]) {
        let nodes = [node(central, .central, date: "1950-04-14")] + documents.map { node($0.key, $0.kind, date: $0.date) }
        let edges = documents.map { edge($0.key, central) }
        return (nodes, edges, CrossReferenceGraphDisplay.buildDateValues(for: nodes))
    }

    /// Until row L190 one group could hold direct references with farther documents, and took a color of its own.
    @Test("On the timeline, documents that cite the center, those it cites and farther ones of the same days are in groups of their own")
    func datesOfOneRelation() throws {
        let days = ["1950-02-01", "1950-02-03", "1950-02-05", "1950-02-07"]
        let (nodes, edges, values) = Self.dated(
            days.enumerated().map { ("frus1950v01/d\($0.offset)", .inbound, $0.element) }
                + days.enumerated().map { ("frus1950v02/d\($0.offset)", .outbound, $0.element) }
                + days.enumerated().map { ("frus1950v03/d\($0.offset)", .extended, $0.element) }
                + days.prefix(3).enumerated().map { ("frus1950v04/d\($0.offset)", .inbound, "1957-0\($0.offset + 1)-01") })
        let (display, dates) = CrossReferenceGraphDisplay.dateGroupedDisplay(
            nodes: nodes, edges: edges, dateValues: values, canvasWidth: 800, canvasHeight: 600, openKeys: [])
        let groups = display.nodes.compactMap(\.group)
        #expect(groups.map(\.relation) == [.inbound, .outbound, .extended])
        #expect(groups.allSatisfy { $0.count == 4 && $0.basis == .dates("Feb 1950") }, "\(groups.map(\.basis))")
        // Each stands on the axis at the mean of its documents' dates, February 4.
        let middle = try #require(CrossReferenceGraphDisplay.date(fromISO: "1950-02-04", calendar: Calendar(identifier: .gregorian)))
        #expect(dates.count == 3 && dates.values.allSatisfy { abs($0 - middle.timeIntervalSinceReferenceDate) < 1 })
        // Three within one window are too few, and the center is never in a group.
        #expect(display.nodes.filter { $0.group == nil }.map(\.id) == [Self.central, "frus1950v04/d0", "frus1950v04/d1", "frus1950v04/d2"])
    }

    @Test("A group of dates that the reader opened is drawn as its documents, and the others stay as they are")
    func openingAGroupOfDates() {
        let days = ["1950-02-01", "1950-02-03", "1950-02-05", "1950-02-07"]
        let (nodes, edges, values) = Self.dated(
            days.enumerated().map { ("frus1950v01/d\($0.offset)", .inbound, $0.element) }
                + days.enumerated().map { ("frus1950v02/d\($0.offset)", .outbound, $0.element) } + [("frus1957v04/d1", .inbound, "1957-01-01")])
        func display(_ open: Set<String>) -> CrossReferenceGraphDisplay.GroupedDisplay {
            CrossReferenceGraphDisplay.dateGroupedDisplay(nodes: nodes, edges: edges, dateValues: values, canvasWidth: 800, canvasHeight: 600,
                                                          openKeys: open).display
        }
        let key = "dates/inbound/frus1950v01/d0", other = "dates/outbound/frus1950v02/d0"
        #expect(Set(display([]).nodes.map(\.id)) == [Self.central, "frus1957v04/d1", key, other], "precondition")
        let opened = display([key, "dates/inbound/frus1999v01/d1"])
        #expect(Set(opened.nodes.map(\.id)) == Set((0..<4).map { "frus1950v01/d\($0)" } + [Self.central, "frus1957v04/d1", other]))
        #expect(opened.openGroups == [key] && opened.isInGroups)
        // With all of them open, there's still something to close.
        let all = display([key, other])
        #expect(all.nodes.count == nodes.count && all.openGroups == [key, other] && all.isInGroups)
        #expect(all.edges.map(\.id) == edges.map(\.id))
    }

    /// The archives of an opened group's documents stand in the Undated column, which takes its width from the dates. Swept again over
    /// what was left, the documents gathered into other groups, and the one that a tap had opened was closed again: NSC 68's 801 at
    /// three hops in the Mac's window.
    @Test("A group of dates stays open, and every other stays as it was, however many archives its documents bring to the Undated column")
    func anOpenedGroupMovesNoOther() {
        let (documents, references, values) = Self.dated((0..<72).map { ("frus1950v01/d\($0)", .inbound, String(format: "%d-%02d-10", 1946 + $0 / 12, $0 % 12 + 1)) })
        var nodes = documents, edges = references
        for index in 0..<72 {
            for unit in ["a", "b"] {
                let id = "unit/frus1950v01/d\(index)/\(unit)"
                nodes.append(DisplayNode(id: id, kind: .unit(collectionId: id, name: id), metadata: nil, isDownloaded: true))
                edges.append(Self.edge("frus1950v01/d\(index)", id))
            }
        }
        func display(_ open: Set<String>) -> CrossReferenceGraphDisplay.GroupedDisplay {
            CrossReferenceGraphDisplay.dateGroupedDisplay(nodes: nodes, edges: edges, dateValues: values, canvasWidth: 579, canvasHeight: 513,
                                                          openKeys: open).display
        }
        func groups(_ display: CrossReferenceGraphDisplay.GroupedDisplay) -> [String: DisplayGroup] {
            Dictionary(uniqueKeysWithValues: display.nodes.compactMap { node in node.group.map { (node.id, $0) } })
        }
        let closed = groups(display([]))
        #expect(closed.count >= 5, "precondition: \(closed.keys.sorted())")
        for (key, group) in closed {
            let opened = display([key])
            #expect(opened.openGroups == [key] && opened.openedDocuments == Set(group.memberKeys), "\(key) closed again")
            #expect(groups(opened) == closed.filter { $0.key != key }, "opening \(key) changed another group")
            #expect(Set(group.memberKeys).isSubset(of: opened.nodes.map(\.id)))
        }
    }

    @Test("A group of dates is named for their span: one month, months of one year, or years")
    func spans() throws {
        let calendar = Calendar(identifier: .gregorian), names = CrossReferenceGraphDisplay.SpanNames()
        func name(_ first: String, _ last: String) throws -> String {
            let a = try #require(CrossReferenceGraphDisplay.date(fromISO: first, calendar: calendar))
            let b = try #require(CrossReferenceGraphDisplay.date(fromISO: last, calendar: calendar))
            return names.name(from: a.timeIntervalSinceReferenceDate, to: b.timeIntervalSinceReferenceDate)
        }
        #expect(try name("1950-02-01", "1950-02-28") == "Feb 1950")
        #expect(try name("1950-01-01", "1950-08-31") == "Jan–Aug 1950")
        #expect(try name("1949-11-06", "1950-12-30") == "1949–1950")
    }

    @Test("A brushed range regroups what's inside it on its own scale, and a document outside it is in no group")
    func aBrushedRange() throws {
        // Twelve documents, one a month through 1950, and four in one week of 1957.
        let year = (1...12).map { ("frus1950v01/d\($0)", DisplayNode.Kind.inbound, String(format: "1950-%02d-15", $0)) }
        let week = (1...4).map { ("frus1955-57v01/d\($0)", DisplayNode.Kind.inbound, "1957-03-0\($0)") }
        let (nodes, edges, values) = Self.dated(year.map { (key: $0.0, kind: $0.1, date: $0.2) } + week.map { (key: $0.0, kind: $0.1, date: $0.2) })
        func groups(_ domain: ClosedRange<TimeInterval>?) -> [Int] {
            CrossReferenceGraphDisplay.dateGroupedDisplay(nodes: nodes, edges: edges, dateValues: values, canvasWidth: 900, canvasHeight: 600,
                                                          openKeys: [], domain: domain).display.nodes.compactMap(\.group?.count)
        }
        #expect(groups(nil).contains(4) && groups(nil).reduce(0, +) > 4, "precondition: over seven years the months of 1950 gather too")
        let calendar = Calendar(identifier: .gregorian)
        let from = try #require(CrossReferenceGraphDisplay.date(fromISO: "1950-01-01", calendar: calendar))
        let to = try #require(CrossReferenceGraphDisplay.date(fromISO: "1950-12-31", calendar: calendar))
        #expect(groups(from.timeIntervalSinceReferenceDate...to.timeIntervalSinceReferenceDate).isEmpty,
                "each month has 60 points of its own here, and the week of 1957 is off the axis")
    }

    // MARK: The way back to the center

    @Test("Each circle leads to one a step nearer: by a strong tie, by one that few lead to yet, and those with one way back choose first")
    func leads() {
        let c = Self.central
        let nodes = [Self.node(c, .central)] + ["a/1", "a/2", "b/0", "b/1", "b/2", "b/3", "b/4", "c/1"].map { Self.node($0, .extended) }
        let edges = [Self.edge("a/1", c), Self.edge(c, "a/2"), Self.edge("b/0", "a/1"), Self.edge("b/0", "a/2"), Self.edge("b/1", "a/1"),
                     Self.edge("b/2", "a/1"), Self.edge("a/2", "b/2", count: 3), Self.edge("b/3", "a/1"), Self.edge("b/3", "a/2"),
                     Self.edge("b/4", "a/1"), Self.edge("b/4", "a/2"), Self.edge("c/1", "b/3")]
        // b/1 has one way back, so it takes it before the rest choose. b/0 is tied alike to both, and goes where none leads yet. b/2 has
        // three references with a/2, which has one leading to it by then, as a/1 has. b/3 goes to a/1, with one to a/2's two, and b/4 to
        // the first of two alike.
        let leads = CrossReferenceGraphDisplay.leads(nodes: nodes, edges: edges, centralKey: c)
        #expect(leads == ["a/1": c, "a/2": c, "b/0": "a/2", "b/1": "a/1", "b/2": "a/2", "b/3": "a/1", "b/4": "a/1", "c/1": "b/3"], "\(leads)")
        // References either way count together: with one from a/2 to it, b/4 has two there.
        let stronger = CrossReferenceGraphDisplay.leads(nodes: nodes, edges: edges + [Self.edge("a/2", "b/4")], centralKey: c)
        #expect(stronger["b/4"] == "a/2" && stronger["b/3"] == "a/1", "\(stronger)")
        // A circle with no way back leads nowhere.
        let loose = CrossReferenceGraphDisplay.leads(nodes: nodes + [Self.node("z/1", .extended)], edges: edges, centralKey: c)
        #expect(loose["z/1"] == nil && loose.count == 8)
    }

    @Test("In groups, every circle still leads back to the center", arguments: GraphGrouping.allCases)
    func groupsLeadBack(_ grouping: GraphGrouping) {
        for (nodes, edges) in [Self.graph(), Self.large()] {
            let display = CrossReferenceGraphDisplay.groupedDisplay(nodes: nodes, edges: edges, grouping: grouping)
            let leads = CrossReferenceGraphDisplay.leads(nodes: display.nodes, edges: display.edges, centralKey: Self.central)
            #expect(leads.count == display.nodes.count - 1, "\(display.nodes.map(\.id).filter { leads[$0] == nil })")
        }
    }
}

// MARK: - CrossReferenceGraphDatesTests

/// The timeline of a document's cross-references by days (row L217, the owner's answer 1127): the stretch of it that two days take, the days
/// a drag's stretch holds, and what *Dates* says.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
@Suite("Dates holds a document's timeline to the documents of its days (L217)")
struct CrossReferenceGraphDatesTests {

    private static let english = Locale(identifier: "en_US")

    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Int32 { SeriesMapArtifacts.day(year: year, month: month, day: day) }

    /// The first moment of a day, as the timeline dates a document of it.
    private static func moment(_ iso: String) throws -> TimeInterval {
        try #require(CrossReferenceGraphDisplay.date(fromISO: iso, calendar: Calendar(identifier: .gregorian))).timeIntervalSinceReferenceDate
    }

    @Test("Two days take the timeline from the first one's start to the last one's end, and come back as the same two days",
          arguments: [("1962-10-16", "1962-11-20"), ("1962-10-27", "1962-10-27"), ("1861-03-10", "1991-11-03")])
    func daysAndMoments(_ first: String, _ last: String) throws {
        func number(_ iso: String) throws -> Int32 { try #require(SeriesSelection.dayNumber(fromISO: iso)) }
        let range = SemanticMapDateRange(try number(first), try number(last)), window = CrossReferenceGraphDisplay.window(of: range)
        let start = try Self.moment(first), end = try Self.moment(last), before = try Self.moment(SeriesMapArtifacts.isoDay(range.firstDay - 1))
        let after = try Self.moment(SeriesMapArtifacts.isoDay(range.lastDay + 1))
        #expect(window.contains(start) && window.contains(end), "the two days are in it")
        #expect(!window.contains(before) && !window.contains(after), "a day beside them is in it too")
        #expect(CrossReferenceGraphDisplay.days(within: window) == range, "the pickers would move by themselves")
    }

    @Test("A drag's stretch is the days whose documents it shows, which stand at each day's start")
    func aDragInDays() throws {
        let noon = try Self.moment("1962-10-16") + 43_200, later = try Self.moment("1962-11-20") + 43_200
        #expect(CrossReferenceGraphDisplay.days(within: noon...later) == SemanticMapDateRange(Self.day(1962, 10, 17), Self.day(1962, 11, 20)))
        #expect(CrossReferenceGraphDisplay.days(within: noon...(noon + 3_600)) == SemanticMapDateRange(Self.day(1962, 10, 16), Self.day(1962, 10, 16)),
                "an hour of a day is that day")
    }

    @Test("Dates offers the graph's own days, and counts its documents, not its pages or what a footnote cites")
    func whatDatesCounts() throws {
        func node(_ key: String, _ kind: DisplayNode.Kind, _ date: String?) -> DisplayNode {
            let parts = key.split(separator: "/").map(String.init)
            return DisplayNode(id: key, kind: kind, metadata: CrossReferenceNodeMetadata(documentId: parts[1], volumeId: parts[0], documentNumber: nil,
                                                                                         header: "Head", dateline: nil, dateISO: date),
                               isDownloaded: true)
        }
        let nodes = [node("frus1961-63v11/d95", .central, "1962-10-27"), node("frus1961-63v11/d84", .inbound, "1962-10-26"),
                     node("frus1961-63v11/pg_257", .outbound, "1962-10-26"), node("frus1961-63v11/d300", .outbound, "1963-02-01"),
                     node("frus1950v01/d3", .extended, "1950-01-20"), node("frus1950v01/ch1", .extended, nil),
                     DisplayNode(id: "unit/frus1950v01/d3/lot", kind: .unit(collectionId: "lot", name: "Lot"), metadata: nil, isDownloaded: true)]
        let values = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        let october = SemanticMapDateRange(Self.day(1962, 10, 1), Self.day(1962, 10, 31))
        #expect(CrossReferenceGraphDisplay.days(of: values) == Self.day(1950, 1, 20)...Self.day(1963, 2, 1))
        #expect(CrossReferenceGraphDisplay.days(of: [:]) == nil)
        let counts = CrossReferenceGraphDisplay.documentCounts(nodes: nodes, dateValues: values, in: CrossReferenceGraphDisplay.window(of: october))
        #expect(counts.dated == 2 && counts.all == 5, "\(counts)")
    }

    /// The first two are the owner's, as approved (answer 1127).
    @Test("What Dates says before a choice, and after one that holds many documents, one or none")
    func whatDatesSays() {
        #expect(CrossReferenceGraphDisplay.datesRule == "The timeline will show only the documents dated from the first day to the last.")
        let crisis = SemanticMapDateRange(Self.day(1962, 10, 16), Self.day(1962, 11, 20)), one = SemanticMapDateRange(Self.day(1962, 10, 22), Self.day(1962, 10, 22))
        func said(_ dated: Int, of all: Int, in range: SemanticMapDateRange) -> String {
            CrossReferenceGraphDisplay.datesSentence(dated: dated, of: all, in: range, locale: Self.english)
        }
        #expect(said(79, of: 260, in: crisis) == "The timeline shows the 79 of its 260 documents dated from October 16 to November 20, 1962.")
        #expect(said(1, of: 1_285, in: one) == "The timeline shows the one of its 1,285 documents dated October 22, 1962.")
        #expect(said(0, of: 260, in: crisis) == "None of the timeline’s 260 documents is dated from October 16 to November 20, 1962.")
    }
}
