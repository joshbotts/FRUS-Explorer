// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
#if os(iOS)
import SwiftUI
import UIKit
#endif
@testable import FRUSExplorer

// MARK: - VolumeConnectionLayoutTests

/// Volume Connections on the canvases the app gives it (#2436 to #2438; row L190, the owner's answers 1005 and 1007): every volume
/// where it can be seen and chosen, and what VoiceOver says of each.
///
/// The fixture is *FRUS*, 1907, pt. II, with the 97 volumes that cite it or that it cites and their counts, read from a full index
/// at version 81 on 2026-12-29. Until row L190, 89 of the 97 lay wholly under others on an iPhone's sheet as it opens, 71 with it
/// pulled up, and 39 in the Mac's window.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
@MainActor
@Suite("Volume Connections draws every volume where it can be seen and chosen (#2436)")
struct VolumeConnectionLayoutTests {

    private static let central = "frus1907p2"
    private static let citing =
        "1907p1:3 1908:9 1909:2 1910:1 1911:2 1912:1 1913:1 1916:5 1918Russiav01:1 1919Parisv03:1 1919Parisv04:1 " +
        "1919Parisv05:2 1919Parisv06:3 1919Parisv07:2 1919Parisv08:2 1919Parisv09:4 1920v01:2 1921v01:2 1921v02:3 " +
        "1922v01:8 1922v02:2 1923v01:2 1923v02:1 1924v01:2 1925v02:2 1926v01:1 1926v02:5 1927v01:4 1927v03:1 " +
        "1928v01:4 1928v02:4 1928v03:12 1929v01:2 1929v02:2 1929v03:4 1930v01:1 1930v02:2 1930v03:5 1931v01:1 " +
        "1931v02:2 1931v03:3 1932v01:3 1932v05:3 1933-39:3 1933v01:2 1933v03:1 1933v04:4 1934v01:2 1934v04:1 " +
        "1935v01:3 1935v04:1 1936v03:2 1937v02:1 1937v04:1 1938v02:1 1938v04:3 1938v05:4 1939v01:4 1939v02:3 " +
        "1939v03:1 1939v05:1 1940v01:3 1940v02:1 1940v03:2 1940v04:1 1940v05:4 1941v01:3 1941v02:1 1941v04:1 " +
        "1941v06:2 1942v01:1 1942v02:2 1942v03:5 1943v01:1 1943v02:2 1943v03:7 1944v01:4 1944v03:1 1944v04:3 " +
        "1944v05:11 1945Berlinv02:1 1945v01:1 1945v03:1 1945v05:1 1945v06:15 1945v07:1 1946v08:3"
    private static let cited = "1876:2 1878:1 1879:1 1892:1 1899:2 1902:1 1904:2 1905:5 1906p1:3 1906p2:14 1907p1:6 1908:1"

    private static func counts(_ text: String) -> [(volumeId: String, count: Int)] {
        text.split(separator: " ").map { item in
            let parts = item.split(separator: ":")
            return ("frus\(parts[0])", Int(parts[1]) ?? 0)
        }
    }

    /// The fixture's graph, not laid out yet.
    private static func graph() -> VolumeConnectionGraphViewModel {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: central)
        vm.inboundEdges = counts(citing).map { VolumeConnectionEdge(sourceVolumeId: $0.volumeId, targetVolumeId: central, count: $0.count) }
        vm.outboundEdges = counts(cited).map { VolumeConnectionEdge(sourceVolumeId: central, targetVolumeId: $0.volumeId, count: $0.count) }
        vm.nameVolumes(from: { _ in nil })
        return vm
    }

    /// The canvases: an iPhone 17's sheet and an iPhone SE's, as they open and pulled up, under a key of one row; the SE's at the
    /// largest text size, under a key of two; and the Mac's window, at two sizes.
    nonisolated static let canvases = [CGSize(width: 402, height: 358), CGSize(width: 402, height: 718), CGSize(width: 375, height: 255),
                                       CGSize(width: 375, height: 478), CGSize(width: 375, height: 396), CGSize(width: 700, height: 498),
                                       CGSize(width: 900, height: 568)]

    @Test("Each of 97 volumes stands clear of every other and of the center's name, on every canvas", arguments: canvases)
    func everyVolumeStandsClear(canvas: CGSize) throws {
        let vm = Self.graph()
        #expect(vm.partnerVolumeIds.count == 97, "precondition")
        vm.onCanvasSizeChanged(canvas, reduceMotion: true)
        let center = try #require(vm.nodePositions[Self.central])
        #expect(center == CGPoint(x: canvas.width / 2, y: canvas.height / 2))
        let label = GraphLabelRequest(id: Self.central, center: center, radius: VolumeConnectionGraphViewModel.centralRadius,
                                      size: GraphTextMeasure.size(of: vm.labelLines(for: Self.central).map { ($0, 9, true) }))
        let ids = vm.allVolumeIds, discs = ids.map { vm.nodePositions[$0] ?? .zero }
        #expect(GraphDiscs.areClear(discs, radii: ids.map(vm.nodeRadius(for:)), pinned: 0,
                                    plate: GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: label))))
        // Inside the edges the layout keeps, and as large as the canvas allows: smaller only on a sheet that isn't pulled up.
        #expect(discs.allSatisfy { $0.x >= 48 && $0.x <= canvas.width - 48 && $0.y >= 48 && $0.y <= canvas.height - 48 })
        #expect(vm.partnerRadius >= 9)
        if canvas.height >= 450 { #expect(vm.partnerRadius >= 16, "\(vm.partnerRadius)") }
        if canvas.width >= 700 || canvas.height >= 700 { #expect(vm.partnerRadius == 18, "\(vm.partnerRadius)") }
    }

    @Test("A click or a tap anywhere on a volume's circle chooses that volume", arguments: canvases)
    func aTouchChoosesTheVolumeSeen(canvas: CGSize) {
        let vm = Self.graph()
        vm.onCanvasSizeChanged(canvas, reduceMotion: true)
        // The hit areas lie in the order of the volumes, a later one over an earlier (`nodeHitAreas`).
        let partners = vm.partnerVolumeIds
        var wrong: [String] = []
        for id in partners {
            guard let at = vm.nodePositions[id] else { continue }
            for step in 0..<12 {
                let angle = CGFloat(step) * .pi / 6, out = vm.partnerRadius - 0.5
                let touch = CGPoint(x: at.x + out * cos(angle), y: at.y + out * sin(angle))
                let taken = partners.last { other in
                    guard let there = vm.nodePositions[other], let reach = vm.touchRadii[other] else { return false }
                    return hypot(there.x - touch.x, there.y - touch.y) <= reach
                }
                if taken != id { wrong.append("\(id) gives \(taken ?? "nothing")") }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count): \(wrong.prefix(5))")
        #expect(partners.allSatisfy { (vm.touchRadii[$0] ?? 0) <= 24 })
    }

    @Test("An animated layout ends where a still one does, clear, in the change that lets the names in")
    func anAnimatedLayoutEndsClear() async throws {
        let still = Self.graph(), moving = Self.graph(), canvas = CGSize(width: 402, height: 358)
        still.onCanvasSizeChanged(canvas, reduceMotion: true)
        moving.onCanvasSizeChanged(canvas, reduceMotion: false)
        #expect(moving.isLayoutSettling, "precondition: the layout animates")
        for _ in 0..<400 where moving.isLayoutSettling { try await Task.sleep(for: .milliseconds(10)) }
        #expect(!moving.isLayoutSettling)
        let ids = moving.allVolumeIds
        #expect(GraphDiscs.areClear(ids.map { moving.nodePositions[$0] ?? .zero }, radii: ids.map(moving.nodeRadius(for:)), pinned: 0))
        #expect(moving.partnerRadius < 18 && still.partnerRadius < 18, "97 circles of 18 points don't fit this sheet")
        #expect(moving.touchRadii.count == 98)
    }

    @Test("A canvas too narrow for the layout's edges draws the graph without trapping")
    func aSliverOfACanvas() {
        let vm = Self.graph()
        vm.onCanvasSizeChanged(CGSize(width: 60, height: 40), reduceMotion: true)
        #expect(vm.nodePositions.count == 98 && vm.nodePositions.values.allSatisfy { $0.x.isFinite && $0.y.isFinite })
    }

    @Test("VoiceOver says how often each volume cites the one at the center and is cited by it (the owner's answer 1007)")
    func voiceOverSaysBothWays() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v06")
        func citing(_ id: String, _ count: Int) -> VolumeConnectionEdge { VolumeConnectionEdge(sourceVolumeId: id, targetVolumeId: "frus1961-63v06", count: count) }
        func cited(_ id: String, _ count: Int) -> VolumeConnectionEdge { VolumeConnectionEdge(sourceVolumeId: "frus1961-63v06", targetVolumeId: id, count: count) }
        vm.inboundEdges = [citing("frus1961-63v05", 70), citing("frus1945v06", 15), citing("frus1961-63v08", 1), citing("frus1961-63v13", 1)]
        vm.outboundEdges = [cited("frus1961-63v05", 13), cited("frus1906p2", 1_214), cited("frus1961-63v04", 1), cited("frus1961-63v13", 2)]
        vm.nameVolumes(from: { _ in nil })
        let said = Dictionary(uniqueKeysWithValues: vm.partnerVolumeIds.map { ($0, vm.spokenLabel(for: $0, locale: Locale(identifier: "en_US"))) })
        #expect(said == ["frus1961-63v05": "FRUS, 1961–1963, vol. V. 70 references to this volume, 13 from it.",
                         "frus1945v06": "FRUS, 1945, vol. VI. 15 references to this volume.",
                         "frus1906p2": "FRUS, 1906, pt. 2. 1,214 references from this volume.",
                         "frus1961-63v08": "FRUS, 1961–1963, vol. VIII. 1 reference to this volume.",
                         "frus1961-63v04": "FRUS, 1961–1963, vol. IV. 1 reference from this volume.",
                         "frus1961-63v13": "FRUS, 1961–1963, vol. XIII. 1 reference to this volume, 2 from it."], "\(said)")
        // In the order of their years, the oldest first.
        #expect(vm.partnerVolumeIds.first == "frus1906p2" && vm.partnerVolumeIds.dropFirst().first == "frus1945v06")
    }
}

// MARK: - CrossReferenceGraphLayoutTests

/// A document's graph on the canvases the app gives it (#2427; row L190, the owner's answer 1014): whole where there's room and in
/// groups where there isn't, with no two circles touching, and what opening and closing a group does.
///
/// The fixture is shaped like NSC 68's graph (`frus1950v01` d85) at three hops: 39 direct references, most of them of two volumes, and
/// hundreds of farther documents, pages and archival nodes. Until row L190, 33 of NSC 68's 39 had no line to the center there, and on
/// an iPad all but 3 of its 1,285 circles touched another.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
///   1.1 — 2026-12-31 (row L217): the timeline by days (`theTimelineByDays`), and the strip's height with the calendar in it
@MainActor
@Suite("A document's graph is whole where there's room, and in groups where there isn't (#2427)")
struct CrossReferenceGraphLayoutTests {

    private static let central = "frus1950v01/d85"
    nonisolated static let phone = CGSize(width: 402, height: 640), mac = CGSize(width: 579, height: 532), iPad = CGSize(width: 1_055, height: 861)

    private static func edge(_ source: String, _ target: String) -> CrossReferenceEdge {
        let s = source.split(separator: "/", maxSplits: 1).map(String.init), t = target.split(separator: "/", maxSplits: 1).map(String.init)
        return CrossReferenceEdge(sourceDocumentId: s[1], sourceVolumeId: s[0], targetDocumentId: t[1], targetVolumeId: t[0],
                                  context: "See the document.", referenceType: .footnote)
    }

    /// A graph of `direct` references, two thirds of them citing, and `farther` documents and pages of 40 volumes, 150 more of them
    /// in 1951, vol. I when `heavy`.
    private static func graph(direct: Int = 39, farther: Int = 600, heavy: Bool = true) -> CrossReferenceGraph {
        let near = (0..<direct).map { index in
            index.isMultiple(of: 3) ? "frus1950v01/d\(300 + index)" : index % 3 == 1 ? "frus1951v01/d\(300 + index)" : "frus195\(index % 7)v02/d\(300 + index)"
        }
        var far = (0..<farther).map { index in
            "frus\(1941 + (index % 40) / 4)v0\((index % 40) % 4 + 1)/\(index.isMultiple(of: 12) ? "pg_" : "d")\(500 + index)"
        }
        if heavy { far += (0..<150).map { "frus1951v01/d\(2_000 + $0)" } }
        var metadata: [String: CrossReferenceNodeMetadata] = [:]
        for key in [central] + near + far {
            let parts = key.split(separator: "/", maxSplits: 1).map(String.init), number = String(parts[1].drop { !$0.isNumber })
            let isPage = parts[1].hasPrefix("pg_")
            metadata[key] = CrossReferenceNodeMetadata(documentId: parts[1], volumeId: parts[0], documentNumber: isPage ? nil : number,
                                                       header: "Document \(key)", dateline: nil, citedPage: isPage ? Int(number) : nil)
        }
        return CrossReferenceGraph(
            centralDocumentId: "d85", centralVolumeId: "frus1950v01",
            inboundEdges: near.prefix(direct * 2 / 3).map { edge($0, central) }, outboundEdges: near.dropFirst(direct * 2 / 3).map { edge(central, $0) },
            hasUndownloadedSources: false, nodeMetadata: metadata,
            extendedEdges: far.enumerated().map { edge($0.element, near.isEmpty ? central : near[$0.offset % near.count]) }, fetchedDegree: 3)
    }

    /// The graph's view model, with an archival node for every fourth document, not laid out yet.
    private static func viewModel(_ graph: CrossReferenceGraph) -> CrossReferenceGraphViewModel {
        let vm = CrossReferenceGraphViewModel(centralDocumentId: graph.centralDocumentId, centralVolumeId: graph.centralVolumeId,
                                              downloadedVolumeIds: Set(graph.nodeMetadata.values.map(\.volumeId)))
        vm.graph = graph
        for (index, key) in graph.nodeMetadata.keys.sorted().enumerated() where index.isMultiple(of: 4) {
            vm.unitsByDocument[key] = [DisplayNode(id: "unit/\(key)/lot", kind: .unit(collectionId: "lot", name: "Lot"), metadata: nil,
                                                   isDownloaded: true)]
            vm.nodeConnectionCounts[key] = index
        }
        vm.rebuildDisplay()
        return vm
    }

    private static func laidOut(_ graph: CrossReferenceGraph, on canvas: CGSize) -> CrossReferenceGraphViewModel {
        let vm = viewModel(graph)
        vm.onCanvasSizeChanged(canvas, reduceMotion: true)
        return vm
    }

    // MARK: Whole or in groups

    @Test("A graph with room for every document is drawn whole, and says nothing of groups")
    func aSmallGraphIsWhole() {
        let vm = Self.laidOut(Self.graph(direct: 12, farther: 20, heavy: false), on: Self.phone)
        #expect(vm.grouping == .none && vm.groupsNote == nil && !vm.hasOpenGroups && vm.leadingEdgeIds == nil)
        #expect(vm.displayNodes.map(\.id) == vm.baseDisplayNodes.map(\.id))
        #expect(vm.displayNodes.allSatisfy { vm.nodePositions[$0.id] != nil })
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs)")
        #expect(vm.layoutSize == Self.phone && vm.fitScale == 1)
    }

    @Test("A graph with no room for every document is drawn in groups that fit, with no two circles touching",
          arguments: [phone, mac, iPad])
    func aLargeGraphIsInGroups(canvas: CGSize) throws {
        let vm = Self.laidOut(Self.graph(), on: canvas)
        #expect(vm.baseDisplayNodes.count > 900, "precondition: \(vm.baseDisplayNodes.count) circles")
        #expect(vm.grouping != .none)
        // The line counts every document and page: 1 + 39 + 550 + 150 documents, and the 50 pages.
        #expect(vm.groupsNote == "740 documents and 50 pages, in groups. Select one to open it.", "\(vm.groupsNote ?? "no line")")
        #expect(vm.displayNodes.allSatisfy { vm.nodePositions[$0.id] != nil })
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs.prefix(5))")
        #expect(vm.layoutSize == canvas && vm.fitScale == 1, "\(vm.displayNodes.count) circles fit no canvas of \(canvas)")
        // Its circles stay on the canvas, and clear of the center's name.
        let center = try #require(vm.displayNodes.firstIndex { $0.isCentral })
        let at = vm.displayNodes.map { vm.nodePositions[$0.id] ?? .zero }
        #expect(at.allSatisfy { $0.x >= 32 && $0.x <= canvas.width - 32 && $0.y >= 32 && $0.y <= canvas.height - 32 })
        let label = GraphLabelRequest(id: Self.central, center: at[center], radius: 24, size: GraphTextMeasure.size(of: [("Doc. 85", 10, false)]))
        #expect(GraphDiscs.areClear(at, radii: vm.displayNodes.map(vm.nodeRadius(for:)), pinned: center,
                                    plate: GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: label))))
        // The edges that lead back to the center keep their strength: one for each circle but the center, either way.
        let leading = try #require(vm.leadingEdgeIds)
        #expect(vm.displayEdges.contains { leading.contains($0.id) } && vm.displayEdges.contains { !leading.contains($0.id) })
    }

    @Test("Whatever is in groups, the list has every document once and the saves take every one")
    func theListAndTheSavesKeepEveryDocument() throws {
        let graph = Self.graph(), vm = Self.laidOut(graph, on: Self.phone)
        #expect(vm.listedNodes.count == graph.nodeMetadata.count - 1, "each document and page but the center has a row")
        #expect(Set(vm.listedNodes.map(\.id)).count == vm.listedNodes.count, "a document has two rows")
        #expect(vm.listedNodes.count(where: CrossReferenceGraphViewModel.isDirect) == 39)
        let before = try #require(vm.saveCapture())
        #expect(before.documentCount == 740 && before.pageCount == 50)
        let group = try #require(vm.displayNodes.first { $0.group != nil })
        vm.openGroup(group.id)
        #expect(vm.saveCapture() == before)
    }

    // MARK: Opening and closing

    @Test("The line counts the same documents and pages whatever is open, a page that stands by itself among them")
    func theLineCountsTheSameWhateverIsOpen() throws {
        let vm = Self.laidOut(Self.graph(), on: Self.phone)
        let note = try #require(vm.groupsNote)
        for key in ["years/extended/1945", "volume/extended/frus1945v01"] {
            vm.openGroup(key)
            #expect(vm.groupsNote == note, "with \(key) open: \(vm.groupsNote ?? "no line")")
        }
        #expect(vm.displayNodes.count(where: \.isPageNode) == 5, "precondition: the volume's five pages are drawn one by one")
    }

    @Test("A tap opens years into volumes and a volume into its documents, the graph grows past the canvas and is shown whole, and Close Groups puts all back")
    func openingAndClosing() throws {
        let vm = Self.laidOut(Self.graph(), on: Self.phone)
        let closed = vm.displayNodes.map(\.id), positions = vm.nodePositions
        #expect(vm.grouping == .fartherByYears, "precondition")
        // The pointer stands on the group it's about to open.
        vm.hoveredNodeKey = "years/extended/1951"
        #expect(!closed.contains("years/extended/1951"), "1951's farther documents are all of one volume, so it's named")
        let years = try #require(vm.displayNodes.first { $0.id == "years/extended/1945" })
        vm.tapNode(years.id, reduceMotion: true)
        #expect(vm.selectedNodeKey == nil, "a group is opened, not chosen")
        #expect(vm.hoveredNodeKey == nil, "a group that's gone is still under the pointer")
        #expect(vm.hasOpenGroups && !vm.displayNodes.contains { $0.id == years.id })
        let volumes = vm.displayNodes.filter { $0.id.hasPrefix("volume/extended/frus1945") }
        #expect(volumes.count == 4, "\(volumes.map(\.id))")

        vm.navigateToNode("volume/extended/frus1951v01")
        #expect(vm.centralKey == Self.central, "opening a group re-centred the graph")
        #expect(vm.displayNodes.count(where: { $0.id.hasPrefix("frus1951v01/d2") }) == 150)
        #expect(vm.groupsNote != nil, "the line went, and Close Groups with it")
        // More circles than the canvas has room for: a sheet of the same shape, shown whole.
        #expect(vm.layoutSize.width > Self.phone.width * 1.5)
        #expect(abs(vm.layoutSize.width / vm.layoutSize.height - Self.phone.width / Self.phone.height) < 0.001)
        #expect(abs(vm.fitScale * vm.layoutSize.width - Self.phone.width) < 0.01)
        #expect(vm.scale == vm.fitScale && vm.panOffset == .zero)
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs.prefix(5))")
        #expect(vm.nodePositions[Self.central] == CGPoint(x: vm.layoutSize.width / 2, y: vm.layoutSize.height / 2))

        // The reader zooms in to read it, and Reset View shows it whole again.
        vm.magnificationChanged(2)
        vm.magnificationEnded()
        #expect(abs(vm.scale - 2 * vm.fitScale) < 0.001)
        vm.resetViewport(animated: false)
        #expect(vm.scale == vm.fitScale)

        vm.closeGroups()
        #expect(!vm.hasOpenGroups && vm.displayNodes.map(\.id) == closed && vm.nodePositions == positions)
        #expect(vm.layoutSize == Self.phone && vm.scale == 1)
    }

    @Test("The second click of a double-click on a group is told from a first one, so that it opens nothing else")
    func aDoubleClickOnAGroup() async throws {
        let vm = Self.laidOut(Self.graph(), on: Self.mac)
        #expect(!vm.hasJustOpenedAGroup)
        let group = try #require(vm.displayNodes.first { $0.group != nil })
        vm.openGroup(group.id)
        #expect(vm.hasJustOpenedAGroup)
        try await Task.sleep(for: .milliseconds(600))
        #expect(!vm.hasJustOpenedAGroup, "the next click is taken for a second one")
    }

    @Test("A document chosen in the list is drawn, in place of the group that holds it, and the next one chosen closes it again")
    func choosingInTheList() throws {
        let vm = Self.laidOut(Self.graph(), on: Self.phone)
        func isDrawn(_ key: String) -> Bool { vm.displayNodes.contains { $0.id == key } }
        let first = "frus1945v01/d516", second = "frus1951v01/d2010"
        #expect(vm.baseDisplayNodes.contains { $0.id == first } && !isDrawn(first) && !isDrawn(second), "precondition")
        vm.selectedNodeKey = first
        vm.showInGraph(first)
        #expect(isDrawn(first) && vm.hasOpenGroups)
        vm.selectedNodeKey = second
        vm.showInGraph(second)
        #expect(isDrawn(second) && !isDrawn(first), "a reader going down the list would open every group")
        // One the reader opened stays open.
        vm.openGroup("years/extended/1945")
        vm.showInGraph(first)
        #expect(isDrawn(first) && vm.openGroupKeys == ["years/extended/1945"])
        vm.showInGraph(second)
        #expect(isDrawn(second) && vm.displayNodes.contains { $0.id == "volume/extended/frus1945v01" })
        // One that stands by itself opens nothing.
        let alone = try #require(vm.displayNodes.first { CrossReferenceGraphViewModel.isDirect($0) && $0.group == nil })
        vm.showInGraph(alone.id)
        #expect(!isDrawn(second))
        // Close Groups closes the one that the list opened too.
        vm.selectedNodeKey = second
        vm.showInGraph(second)
        #expect(isDrawn(second), "precondition")
        vm.closeGroups()
        #expect(!isDrawn(second) && !vm.hasOpenGroups && vm.selectedNodeKey == nil)
    }

    @Test("VoiceOver chooses a document that stands in a group, and one chosen before the graph is up is drawn when it is")
    func choosingWhatIsInAGroup() {
        let vm = Self.viewModel(Self.graph()), key = "frus1951v01/d2010"
        vm.selectedNodeKey = key
        vm.showInGraph(key)
        vm.onCanvasSizeChanged(Self.phone, reduceMotion: true)
        #expect(vm.displayNodes.contains { $0.id == key }, "the list's choice isn't on the canvas")
        let other = Self.laidOut(Self.graph(), on: Self.phone)
        other.tapNode(key, reduceMotion: true)
        #expect(other.selectedNodeKey == key && other.displayNodes.contains { $0.id == key })
    }

    @Test("A new depth, a new document and a new layout start with every group closed")
    func groupsCloseWithTheirGraph() throws {
        let vm = Self.laidOut(Self.graph(), on: Self.phone)
        let group = try #require(vm.displayNodes.first { $0.group != nil })
        vm.openGroup(group.id)
        vm.degreePickerChanged()
        #expect(vm.openGroupKeys.isEmpty)
        vm.openGroup(group.id)
        vm.recenterOn(documentId: "d1", volumeId: "frus1951v01", header: nil)
        #expect(vm.openGroupKeys.isEmpty && !vm.hasOpenGroups && vm.groupsNote == nil && vm.leadingEdgeIds == nil)
        // The strip over the graph names where the reader came from.
        #expect(vm.history.last?.title == "Document frus1950v01/d85")
    }

    // MARK: The line over the graph

    /// 54 circles have 60 points a side on an iPhone's canvas, and 58 where the line takes 36 of its height: by the canvas alone, a
    /// graph that's in groups would stay in them for the line that says so.
    @Test("The line that says a graph is in groups has no part in whether it is")
    func theLineDecidesNothing() {
        let whole = Self.phone, under = CGSize(width: Self.phone.width, height: Self.phone.height - 36)
        let vm = Self.viewModel(Self.graph(direct: 12, farther: 30, heavy: false))
        #expect(vm.baseDisplayNodes.count == 54, "precondition: \(vm.baseDisplayNodes.count)")
        vm.onCanvasSizeChanged(whole, reduceMotion: true)
        #expect(vm.grouping == .none)
        vm.onCanvasSizeChanged(under, room: whole, reduceMotion: true)
        #expect(vm.grouping == .none && vm.groupsNote == nil, "the graph is in groups for want of the line's own height")
        vm.onCanvasSizeChanged(under, reduceMotion: true)
        #expect(vm.grouping != .none, "precondition: a canvas of that height, with no line over it, is too low for them")
    }

    @Test("When only the line comes or goes, the graph is drawn settled at once, and a real change of size animates it")
    func theLineStartsNoAnimation() {
        let vm = Self.viewModel(Self.graph())
        vm.onCanvasSizeChanged(Self.phone, room: Self.phone, reduceMotion: false)
        #expect(vm.isAnimatingLayout, "precondition: the first layout animates")
        vm.onCanvasSizeChanged(CGSize(width: Self.phone.width, height: 604), room: Self.phone, reduceMotion: false)
        #expect(!vm.isAnimatingLayout, "the graph started to settle a second time")
        #expect(vm.touchingPairs.isEmpty)
        vm.onCanvasSizeChanged(Self.mac, room: Self.mac, reduceMotion: false)
        #expect(vm.isAnimatingLayout)
    }

    @Test("A graph shown whole stays whole as its window changes, and one the reader has zoomed keeps their view")
    func theViewportThroughAResize() {
        let vm = Self.laidOut(Self.graph(), on: Self.phone)
        vm.openGroup("volume/extended/frus1951v01")
        let before = vm.fitScale
        #expect(before < 0.7, "precondition: \(before)")
        vm.onCanvasSizeChanged(Self.mac, reduceMotion: true)
        #expect(vm.fitScale != before && vm.scale == vm.fitScale)
        vm.magnificationChanged(1.5)
        vm.magnificationEnded()
        let zoomed = vm.scale
        vm.onCanvasSizeChanged(Self.phone, reduceMotion: true)
        #expect(vm.scale == zoomed)
    }

    // MARK: The timeline

    /// The canvases a timeline has: an iPhone 17's as it opens at three hops and at the largest text size, an iPhone SE's with its
    /// sheet at half height, the Mac's window as it opens, and a 13-inch iPad's.
    nonisolated static let timelines = [CGSize(width: 402, height: 577), CGSize(width: 402, height: 339), CGSize(width: 375, height: 145),
                                        CGSize(width: 579, height: 513), iPad]

    /// A graph with NSC 68's dates: a document of April 1950, 33 that cite it over the three years after, six it cites from the two
    /// before, and 312 farther ones, 240 of them of 1949 to 1952.
    private static func datedGraph() -> CrossReferenceGraph {
        var metadata: [String: CrossReferenceNodeMetadata] = [:]
        /// A document dated so many months after January 1940, or with no date.
        func document(_ key: String, month: Int?, day: Int = 14) -> String {
            let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
            metadata[key] = CrossReferenceNodeMetadata(
                documentId: parts[1], volumeId: parts[0], documentNumber: String(parts[1].dropFirst()), header: "Document \(key)", dateline: nil,
                dateISO: month.map { String(format: "%04d-%02d-%02d", 1940 + $0 / 12, $0 % 12 + 1, day) })
            return key
        }
        _ = document(central, month: 123)
        let citing = (0..<33).map { document("frus1951v01/d\(300 + $0)", month: 121 + $0 * 40 / 33, day: 1 + $0 % 28) }
        let cited = (0..<6).map { document("frus1949v01/d\(300 + $0)", month: 96 + $0 * 5) }
        var far = (0..<240).map { document("frus195\($0 % 3)v02/d\(500 + $0)", month: 108 + $0 % 48, day: 1 + $0 % 28) }
        far += (0..<19).map { document("frus1945v01/d\(500 + $0)", month: 12 + $0 * 4) }
        far += (0..<48).map { document("frus1955-57v19/d\(500 + $0)", month: 160 + $0) }
        far += (0..<3).map { document("frus1964-68v10/d\(500 + $0)", month: 240 + $0 * 40) } + (0..<2).map { document("frus1950v04/d\(900 + $0)", month: nil) }
        let near = citing + cited
        return CrossReferenceGraph(
            centralDocumentId: "d85", centralVolumeId: "frus1950v01", inboundEdges: citing.map { edge($0, central) },
            outboundEdges: cited.map { edge(central, $0) }, hasUndownloadedSources: false, nodeMetadata: metadata,
            extendedEdges: far.enumerated().map { edge($0.element, near[$0.offset % near.count]) }, fetchedDegree: 3)
    }

    /// Where the kit's lanes have each circle of a timeline on a sheet, before the last step. A canvas decides what's in groups.
    private static func lanes(of vm: CrossReferenceGraphViewModel, on canvas: CGSize, sheet: CGSize) -> [String: CGPoint] {
        let own = CrossReferenceGraphDisplay.buildDateValues(for: vm.baseDisplayNodes)
        let (display, groups) = CrossReferenceGraphDisplay.dateGroupedDisplay(
            nodes: vm.baseDisplayNodes, edges: vm.baseDisplayEdges, dateValues: own, canvasWidth: Double(canvas.width),
            canvasHeight: Double(canvas.height), openKeys: vm.openGroupKeys)
        return CrossReferenceGraphDisplay.timelineLayout(
            nodes: display.nodes, edges: display.edges, dateValues: own.merging(groups) { first, _ in first }, centralKey: central,
            canvasWidth: Double(sheet.width), canvasHeight: Double(sheet.height)).positions.mapValues { CGPoint(x: $0.x, y: $0.y) }
    }

    /// The circles that have a date, the center's among them, which the Undated column doesn't hold.
    private static func dated(_ vm: CrossReferenceGraphViewModel) -> [DisplayNode] {
        vm.displayNodes.filter { $0.group != nil || vm.nodeDateLabels[$0.id] != nil }
    }

    @Test("On the timeline no circle lies on another, behind the center's name, past the top or on the axis, and each is at its date",
          arguments: timelines)
    func theTimelineStandsClear(canvas: CGSize) throws {
        let vm = Self.laidOut(Self.datedGraph(), on: canvas), circles = Self.dated(vm), radii = circles.map(vm.nodeRadius(for:))
        #expect(vm.layoutMode == .timeline && vm.groupsNote == "352 documents, in groups. Select one to open it.", "precondition: \(vm.groupsNote ?? "no line")")
        let center = try #require(circles.firstIndex { $0.isCentral })
        func isClear(_ places: [String: CGPoint]) -> Bool {
            let label = GraphLabelRequest(id: Self.central, center: places[Self.central] ?? .zero, radius: 24, size: GraphTextMeasure.size(of: [
                ("Doc. 85", 10, false), (vm.nodeDateLabels[Self.central] ?? "", 9, false)]))
            return GraphDiscs.areClear(circles.map { places[$0.id] ?? .zero }, radii: radii, pinned: center,
                                       plate: GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: label)))
        }
        #expect(circles.count >= 6 && !isClear(Self.lanes(of: vm, on: canvas, sheet: canvas)), "precondition: the lanes alone are clear")
        #expect(isClear(vm.nodePositions), "\(vm.touchingPairs)")
        let lanes = Self.lanes(of: vm, on: canvas, sheet: vm.layoutSize)
        for (circle, radius) in zip(circles, radii) {
            let place = try #require(vm.nodePositions[circle.id]), lane = try #require(lanes[circle.id])
            #expect(place.y >= radius && place.y + radius <= vm.timelineAxisY - 24, "\(circle.id) at \(place) has no room for its name over the axis")
            #expect(abs(place.x - lane.x) < 0.01, "\(circle.id) left its date by \(place.x - lane.x)")
        }
        // On all but the lowest the canvas itself has room. There the timeline is on a larger sheet, shown whole.
        #expect((vm.layoutSize == canvas) == (canvas.height > 200), "\(vm.layoutSize)")
        #expect(abs(vm.fitScale * vm.layoutSize.width - canvas.width) < 0.01 && vm.scale == vm.fitScale)
    }

    @Test("A span of dates opens into its documents, each at its date and none on another, on a larger timeline where they need one")
    func openingASpanOfDates() throws {
        let canvas = Self.timelines[0], vm = Self.laidOut(Self.datedGraph(), on: canvas), closed = vm.nodePositions
        let groups = vm.displayNodes.filter { $0.group != nil }.sorted { ($0.group?.count ?? 0) > ($1.group?.count ?? 0) }
        let largest = try #require(groups.first), documents = try #require(largest.group?.memberKeys)
        #expect(documents.count > 150, "precondition: \(documents.count)")
        vm.tapNode(largest.id, reduceMotion: true)
        #expect(Set(documents).isSubset(of: vm.displayNodes.map(\.id)) && vm.hasOpenGroups)
        #expect(Set(vm.displayNodes.filter { $0.group != nil }.map(\.id)) == Set(groups.map(\.id)).subtracting([largest.id]), "another group changed")
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs.count): \(vm.touchingPairs.prefix(5))")
        #expect(vm.layoutSize.width > canvas.width && vm.layoutSize.width <= canvas.width * 4)
        #expect(abs(vm.layoutSize.width / vm.layoutSize.height - canvas.width / canvas.height) < 0.001)
        #expect(abs(vm.fitScale * vm.layoutSize.width - canvas.width) < 0.01 && vm.scale == vm.fitScale, "it isn't shown whole")
        let lanes = Self.lanes(of: vm, on: canvas, sheet: vm.layoutSize)
        #expect(Self.dated(vm).allSatisfy { abs((vm.nodePositions[$0.id]?.x ?? 0) - (lanes[$0.id]?.x ?? -1)) < 0.01 }, "a circle left its date")
        // They gather about the center's line, a third of the way out at the mean, where lanes would have them at half.
        let middle = try #require(vm.nodePositions[Self.central]?.y), deep = documents.compactMap { vm.nodePositions[$0].map { abs($0.y - middle) } }
        #expect(deep.reduce(0, +) / CGFloat(deep.count) < 0.42 * middle, "\(deep.reduce(0, +) / CGFloat(deep.count)) of \(middle)")
        vm.closeGroups()
        #expect(vm.nodePositions == closed && vm.layoutSize == canvas && vm.scale == 1)
        // The smallest has room where it is, and its documents are of their own size.
        let small = try #require(groups.last), key = try #require(small.group?.memberKeys.first)
        vm.openGroup(small.id)
        #expect(vm.layoutSize == canvas && vm.touchingPairs.isEmpty, "\(small.group?.count ?? 0) documents: \(vm.touchingPairs)")
        let document = try #require(vm.displayNodes.first { $0.id == key })
        #expect(vm.nodeRadius(for: document) == CrossReferenceGraphViewModel.radius(for: document.kind, connectionCount: vm.nodeConnectionCounts[key] ?? 1))
    }

    @Test("Where not even the largest timeline has room for an opened group, its documents are drawn smaller, and only while it's open")
    func anOpenedSpanDrawnSmaller() throws {
        // The lowest canvas, four times as large at most, and the largest group on it.
        let vm = Self.laidOut(Self.datedGraph(), on: Self.timelines[2])
        let largest = try #require(vm.displayNodes.filter { $0.group != nil }.max { ($0.group?.count ?? 0) < ($1.group?.count ?? 0) })
        let documents = try #require(largest.group?.memberKeys)
        vm.openGroup(largest.id)
        #expect(vm.layoutSize.width == Self.timelines[2].width * 4, "precondition: \(vm.layoutSize)")
        let opened = vm.displayNodes.filter { documents.contains($0.id) }.map(vm.nodeRadius(for:))
        #expect(opened.count == documents.count && opened.allSatisfy { $0 <= 15 && $0 >= 9 }, "\(Set(opened))")
        #expect(vm.displayNodes.first { $0.isCentral }.map(vm.nodeRadius(for:)) == 24, "the center shrank too")
        vm.setLayoutMode(.network, reduceMotion: true)
        #expect(documents.allSatisfy { key in vm.baseDisplayNodes.first { $0.id == key }.map(vm.nodeRadius(for:)) ?? 0 >= 12 }, "they stayed small on the network")
    }

    // MARK: One hop

    // MARK: The timeline by days (row L217)

    /// Until row L217 a drag across the strip was the only way to a part of the timeline, and it stopped at 2% of the graph's years, which for
    /// Kennedy's letter of October 27, 1962, is eight months and a half.
    @Test("Two days in Dates hold the timeline to the documents dated in them, and the saves with it (the owner's answer 1127)")
    func theTimelineByDays() throws {
        let graph = Self.datedGraph(), vm = Self.laidOut(graph, on: CGSize(width: 900, height: 568))
        func day(_ iso: String) throws -> Int32 { try #require(SeriesSelection.dayNumber(fromISO: iso)) }
        let dates = graph.nodeMetadata.values.compactMap(\.dateISO).sorted(), first = try #require(dates.first), last = try #require(dates.last)
        let offered = try day(first)...day(last)
        #expect(vm.timelineDays == offered)
        #expect(vm.timelineDates == nil && vm.timelineDatesWords == CrossReferenceGraphDisplay.datesRule)

        let spring = SemanticMapDateRange(try day("1950-04-01"), try day("1950-06-30"))
        vm.showTimeline(dated: spring)
        let held = dates.count { $0 >= "1950-04-01" && $0 <= "1950-06-30" }
        try #require(held > 1 && held < dates.count, "precondition: \(held) of \(dates.count)")
        #expect(vm.timelineDates == spring, "the pickers would move by themselves")
        #expect(vm.timelineDatesWords == CrossReferenceGraphDisplay.datesSentence(dated: held, of: graph.nodeMetadata.count, in: spring))
        // What the graph saves is what the timeline shows: those documents, and the ones with no date, which stand in the Undated column.
        #expect(vm.saveCapture()?.documentCount == held + graph.nodeMetadata.count - dates.count)

        // A week is far less than the drag's 2%, and a day is a range as well.
        for range in [SemanticMapDateRange(try day("1950-04-10"), try day("1950-04-16")), SemanticMapDateRange(try day("1950-04-14"), try day("1950-04-14"))] {
            vm.showTimeline(dated: range)
            #expect(vm.timelineDates == range && vm.nodePositions[Self.central] != nil, "\(range)")
        }
        vm.setTimelineBrush(nil)
        #expect(vm.timelineDates == nil && vm.saveCapture()?.documentCount == graph.nodeMetadata.count)
    }

    /// The calendar takes 44 points of a touch from top to bottom, and the canvas's room is worked out from a strip of 30.
    @Test("The strip under a timeline is as tall with its calendar as it was without")
    func theStripKeepsItsHeight() {
        let vm = Self.laidOut(Self.datedGraph(), on: CGSize(width: 402, height: 577))
        for width in [375, 402, 700] as [CGFloat] {
            let strip = UIHostingController(rootView: TimelineBrushView(vm: vm).environment(\.dynamicTypeSize, .large))
            let height = strip.sizeThatFits(in: CGSize(width: width, height: 2_000)).height
            #expect(abs(height - 30) < 1, "\(height) at \(width)")
        }
    }

    @Test("Ten to twenty references on one side stay on an iPhone's canvas", arguments: [9, 10, 15, 20])
    func aLongColumnStaysOnTheCanvas(count: Int) {
        var graph = Self.graph(direct: count, farther: 0, heavy: false)
        graph = CrossReferenceGraph(centralDocumentId: "d85", centralVolumeId: "frus1950v01",
                                    inboundEdges: graph.inboundEdges + graph.outboundEdges.map { Self.edge("\($0.targetVolumeId)/\($0.targetDocumentId)", Self.central) },
                                    outboundEdges: [], hasUndownloadedSources: false, nodeMetadata: graph.nodeMetadata)
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d85", centralVolumeId: "frus1950v01")
        vm.graph = graph
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(CGSize(width: 402, height: 590), reduceMotion: true)
        #expect(vm.nodePositions.count == count + 1)
        let off = vm.nodePositions.filter { $0.value.y < 12 || $0.value.y > 578 || $0.value.x < 12 || $0.value.x > 390 }
        #expect(off.isEmpty, "\(off.count) of \(count) run off the canvas: \(off.prefix(3))")
        #expect(vm.touchingPairs.isEmpty)
    }

    @Test("At one hop NSC 68's 39 references are drawn one by one on an iPhone, where they were folders")
    func manyDirectReferences() {
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d85", centralVolumeId: "frus1950v01")
        vm.graph = Self.graph(direct: 39, farther: 0, heavy: false)
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(Self.phone, reduceMotion: true)
        #expect(vm.groupsNote == nil && vm.displayNodes.count == 40)
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs)")
    }

    /// The Atlantic Charter's 163 references on an iPhone stood in one column of ten, seven of them groups, with 60 points from one to
    /// the next: room for two of the ten names.
    @Test("At one hop a graph in groups gives its groups their names, which a column of them has no room for")
    func groupsAtOneHopHaveNames() throws {
        // With no archives: a graph that draws one was never in columns.
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d85", centralVolumeId: "frus1950v01")
        vm.graph = Self.graph(direct: 120, farther: 0, heavy: false)
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(Self.phone, reduceMotion: true)
        let groups = vm.displayNodes.filter { $0.group != nil }
        #expect(groups.count >= 6 && vm.displayNodes.count <= 21 && !vm.displayNodes.contains(where: \.terminatesWalk)
                && CrossReferenceGraphViewModel.columnsFit(vm.displayNodes, canvasSize: Self.phone), "precondition: \(vm.displayNodes.count) circles")
        var sizes: [String: CGSize] = [:], radii: [String: CGFloat] = [:]
        for node in vm.displayNodes {
            radii[node.id] = vm.nodeRadius(for: node)
            let lines = CrossReferenceGraphViewModel.labelLines(for: node)
            if !lines.isEmpty { sizes[node.id] = GraphTextMeasure.size(of: lines.map { ($0, CrossReferenceGraphViewModel.labelPointSize(isCentral: node.isCentral), false) }) }
        }
        let placed = GraphNodeLabels.place(
            CrossReferenceGraphViewModel.labelRequests(order: vm.labelPriority(focusKeys: nil), positions: vm.nodePositions, radii: radii, sizes: sizes),
            within: CGRect(origin: .zero, size: Self.phone))
        let named = groups.filter { placed[$0.id] != nil && sizes[$0.id] != nil }.count
        #expect(Double(named) >= 0.8 * Double(groups.count), "\(named) of \(groups.count) groups have a name")
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs)")
    }

    @Test("A page of the front matter has its numeral on the canvas, where the other pages have their number (L209)")
    func romanPageLabels() {
        func label(_ id: String) -> [String] {
            CrossReferenceGraphViewModel.labelLines(for: DisplayNode(
                id: "frus1917/\(id)", kind: .outbound,
                metadata: CrossReferenceNodeMetadata(documentId: id, volumeId: "frus1917", documentNumber: nil, header: "1917, its title",
                                                     dateline: nil, citedPage: CrossReferenceStore.citedPage(in: id)),
                isDownloaded: false))
        }
        #expect(label("pg_12") == ["p. 12"])
        #expect(label("pg_IX") == ["p. IX"])
    }

    /// It has a title since row L209, and no number for `citedPage`, which is what told a page from a document until then.
    @Test("A page of the front matter opens nothing, as any other page (L209)")
    func romanPageOpensNothing() {
        func metadata(_ id: String) -> CrossReferenceNodeMetadata {
            CrossReferenceStore.undatedEndpoint(volumeId: "frus1917", documentId: id, pageSpan: nil, map: nil, volume: nil)
        }
        let document = CrossReferenceNodeMetadata(documentId: "d5", volumeId: "frus1917", documentNumber: "5", header: "The Secretary of State to the Ambassador", dateline: nil)
        let nodes = [metadata("pg_IX"), metadata("pg_12"), document]
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d1", centralVolumeId: "frus1917", downloadedVolumeIds: ["frus1917"])
        vm.graph = CrossReferenceGraph(centralDocumentId: "d1", centralVolumeId: "frus1917", inboundEdges: [], outboundEdges: [],
                                       hasUndownloadedSources: false, nodeMetadata: Dictionary(uniqueKeysWithValues: nodes.map { ($0.nodeKey, $0) }))
        #expect(nodes.map { $0.header != nil } == [true, true, true], "each has a title")
        #expect(vm.makeEntry(for: "frus1917/pg_IX") == nil && vm.makeEntry(for: "frus1917/pg_12") == nil)
        #expect(vm.makeEntry(for: "frus1917/d5")?.documentId == "d5")
    }

    @Test("The circles' own sizes, which come after the graph, don't leave them touching")
    func sizesThatComeLater() {
        let vm = Self.viewModel(Self.graph(direct: 12, farther: 30, heavy: false))
        vm.nodeConnectionCounts = [:]
        vm.onCanvasSizeChanged(Self.iPad, reduceMotion: true)
        vm.nodeConnectionCounts = Dictionary(uniqueKeysWithValues: vm.baseDisplayNodes.map { ($0.id, 400) })
        vm.rebuildDisplay()
        #expect(vm.displayNodes.contains { vm.nodeRadius(for: $0) == 22 }, "precondition: the largest circles")
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs)")
    }
}

#if os(iOS)
// MARK: - GraphSheetCanvasTests

/// The drawing of a document's graph, which is the canvas's size whatever its sheet's (row L190).
///
/// With a group of dates open on a 13-inch iPad, the canvas was a view of 4,222 by 3,304 points, and it came out blank.
///
/// Version history:
///   1.0 — 2026-12-30 (row L190): initial implementation
@MainActor
@Suite("A graph's drawing is where its touches are, on a sheet of any size (#2427)")
struct GraphSheetCanvasTests {

    private static let canvas = CGSize(width: 1_055, height: 826), sheet = CGSize(width: 4_220, height: 3_304)
    /// The middle, two beside it, and two in opposite corners.
    private static let marks = [CGPoint(x: 2_110, y: 1_652), CGPoint(x: 1_900, y: 1_560), CGPoint(x: 2_300, y: 1_800), CGPoint(x: 40, y: 60),
                                CGPoint(x: 4_180, y: 3_240)]

    /// Which points of a view, drawn on the canvas, are red.
    private func red(_ view: some View) throws -> (CGPoint) -> Bool {
        let renderer = ImageRenderer(content: view.frame(width: Self.canvas.width, height: Self.canvas.height).clipped())
        renderer.scale = 1
        let image = try #require(renderer.cgImage), width = image.width, height = image.height
        let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                             space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let bytes = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        let pixels = Array(UnsafeBufferPointer(start: bytes, count: width * height * 4))
        return { point in
            let x = Int(point.x), y = Int(point.y)
            guard (0..<width).contains(x), (0..<height).contains(y) else { return false }
            return pixels[(y * width + x) * 4] > 150 && pixels[(y * width + x) * 4 + 3] > 150
        }
    }

    @Test("A sheet four times as wide as an iPad's canvas is drawn, magnified and moved as the hit areas over it are",
          arguments: [(0.25, 0, 0), (0.25, 60, -40), (1, 0, 0), (1, 120, 90), (2, -100, 30)])
    func theDrawingIsWhereTheTouchesAre(scale: Double, right: Double, down: Double) throws {
        let offset = CGSize(width: right, height: down), sheet = Self.sheet, marks = Self.marks
        let drawn = try red(GraphSheetCanvas(scale: scale, offset: offset, sheet: sheet) { context, _ in
            for mark in marks { context.fill(Path(ellipseIn: CGRect(x: mark.x - 24, y: mark.y - 24, width: 48, height: 48)), with: .color(.red)) }
        })
        // As the view has its hit areas (`graphContentArea(room:)`).
        let touched = try red(ZStack(alignment: .topLeading) {
            ForEach(marks.indices, id: \.self) { Circle().fill(.red).frame(width: 48, height: 48).position(marks[$0]) }
        }
        .frame(width: sheet.width, height: sheet.height).frame(width: Self.canvas.width, height: Self.canvas.height)
        .scaleEffect(scale, anchor: .center).offset(offset))
        var seen = 0
        for mark in marks {
            let at = CGPoint(x: Self.canvas.width / 2 + (mark.x - sheet.width / 2) * scale + right,
                             y: Self.canvas.height / 2 + (mark.y - sheet.height / 2) * scale + down)
            guard CGRect(origin: .zero, size: Self.canvas).insetBy(dx: 60, dy: 60).contains(at) || scale == 0.25 else { continue }
            guard CGRect(origin: .zero, size: Self.canvas).contains(at) else { continue }
            #expect(drawn(at) && touched(at), "\(mark) isn't at \(at): drawn \(drawn(at)), touched \(touched(at))")
            let beside = CGPoint(x: at.x + 30 * scale, y: at.y)
            #expect(!drawn(beside) && !touched(beside), "\(mark) is wider than its circle at \(scale)")
            seen += 1
        }
        #expect(seen >= (scale == 0.25 && right == 0 ? 5 : 1), "\(seen) of the marks are on the canvas")
    }
}

// MARK: - GraphKeyTests

/// The keys under the two graphs, at an iPhone's widths and every text size (row L190, the owner's answers 1005 and 1020).
///
/// A row's words wrap where they don't fit, which makes the key taller than its rows, so each check is of a height.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
@MainActor
@Suite("The graphs' keys fit an iPhone with no word cut (#2438)")
struct GraphKeyTests {

    /// How tall a view is at a width, at a text size.
    private func height(_ view: some View, width: CGFloat, size: DynamicTypeSize) -> CGFloat {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, size)).sizeThatFits(in: CGSize(width: width, height: 2_000)).height
    }

    /// How tall a key of so many rows is: its lines, 4 points over and under them, and `spacing` between two.
    private func rows(_ count: Int, spacing: CGFloat, size: DynamicTypeSize) -> CGFloat {
        let line = height(Text(verbatim: "Cites").font(.caption2), width: 375, size: size)
        return line * CGFloat(count) + spacing * CGFloat(count - 1) + 8
    }

    @Test("Volume Connections' key takes one row at ordinary text sizes and two at the largest")
    func theVolumesKey() {
        for width in [375, 402] as [CGFloat] {
            #expect(abs(height(VolumeConnectionKey(), width: width, size: .large) - rows(1, spacing: 0, size: .large)) < 1.5)
        }
        let largest = height(VolumeConnectionKey(), width: 375, size: .accessibility5)
        #expect(abs(largest - rows(2, spacing: 2, size: .accessibility5)) < 2, "\(largest)")
    }

    @Test("A document's key says what gray is, and takes a second row only where an iPhone's graph has archives as well")
    func theDocumentsKey() {
        func key(_ farther: Bool, _ collections: Bool, _ files: Bool) -> CrossReferenceGraphKey {
            CrossReferenceGraphKey(hasFartherDocuments: farther, hasCollections: collections, hasCentralFiles: files)
        }
        let one = rows(1, spacing: 3, size: .large), two = rows(2, spacing: 3, size: .large)
        for width in [375, 402] as [CGFloat] {
            for (shown, expected) in [(key(false, false, false), one), (key(true, false, false), one), (key(false, true, false), one),
                                      (key(false, false, true), one), (key(true, true, false), two), (key(true, false, true), two)] {
                let drawn = height(shown, width: width, size: .large)
                #expect(abs(drawn - expected) < 1.5, "\(shown) at \(width): \(drawn)")
            }
        }
        // An iPad's graph beside its list, and one that fills the screen, have room for all of it on one.
        #expect(abs(height(key(true, true, true), width: 700, size: .large) - one) < 1.5)
        #expect(abs(height(key(true, true, true), width: 1_032, size: .large) - one) < 1.5)
    }

    @Test("A document's key stops growing at the first accessibility size, where two rows still hold every word")
    func theDocumentsKeyAtTheLargestSizes() {
        let key = CrossReferenceGraphKey(hasFartherDocuments: true, hasCollections: true, hasCentralFiles: true)
        let two = rows(2, spacing: 3, size: .accessibility1)
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            let drawn = height(key, width: 375, size: size)
            #expect(abs(drawn - two) < 2, "at \(size): \(drawn), not \(two)")
        }
    }
}
#endif
