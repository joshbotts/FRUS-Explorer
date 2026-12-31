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
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - Fixture Helpers

/// Builds a `CrossReferenceGraph` suitable for layout tests without a real database.
private func makeTestGraph(
    inboundCount: Int,
    outboundCount: Int,
    inboundVolumeIds: [String] = ["vol-src"],
    outboundVolumeIds: [String] = ["vol-tgt"],
    centralVolumeId: String = "vol1",
    centralDocumentId: String = "d0"
) -> CrossReferenceGraph {
    let centralKey = "\(centralVolumeId)/\(centralDocumentId)"
    var inboundEdges:  [CrossReferenceEdge] = []
    var outboundEdges: [CrossReferenceEdge] = []
    var meta: [String: CrossReferenceNodeMetadata] = [:]

    meta[centralKey] = CrossReferenceNodeMetadata(
        documentId: centralDocumentId, volumeId: centralVolumeId,
        documentNumber: "0", header: "Central Document", dateline: "Washington, 1969."
    )

    // Distribute inbound edges across the provided volume IDs
    for i in 0..<inboundCount {
        let vol = inboundVolumeIds[i % inboundVolumeIds.count]
        let doc = "d-in-\(i)"
        let key = "\(vol)/\(doc)"
        inboundEdges.append(CrossReferenceEdge(
            sourceDocumentId: doc, sourceVolumeId: vol,
            targetDocumentId: centralDocumentId, targetVolumeId: centralVolumeId,
            context: nil, referenceType: .footnote
        ))
        meta[key] = CrossReferenceNodeMetadata(
            documentId: doc, volumeId: vol,
            documentNumber: "\(i + 1)", header: "Source Document \(i + 1)", dateline: nil
        )
    }

    // Distribute outbound edges across the provided volume IDs
    for i in 0..<outboundCount {
        let vol = outboundVolumeIds[i % outboundVolumeIds.count]
        let doc = "d-out-\(i)"
        let key = "\(vol)/\(doc)"
        outboundEdges.append(CrossReferenceEdge(
            sourceDocumentId: centralDocumentId, sourceVolumeId: centralVolumeId,
            targetDocumentId: doc, targetVolumeId: vol,
            context: nil, referenceType: .footnote
        ))
        meta[key] = CrossReferenceNodeMetadata(
            documentId: doc, volumeId: vol,
            documentNumber: "\(i + 1)", header: "Target Document \(i + 1)", dateline: nil
        )
    }

    return CrossReferenceGraph(
        centralDocumentId: centralDocumentId,
        centralVolumeId: centralVolumeId,
        inboundEdges: inboundEdges,
        outboundEdges: outboundEdges,
        hasUndownloadedSources: false,
        nodeMetadata: meta
    )
}

// MARK: - CrossReferenceGraphTests

@MainActor
struct CrossReferenceGraphTests {

    let canvasWidth = 800.0, canvasHeight = 600.0
    #if !SWIFT_PACKAGE // the view model's canvas
    let canvasSize = CGSize(width: 800, height: 600)
    #endif

    #if !SWIFT_PACKAGE // the view model, which lays the graph out on its canvas and keeps the selection, is the app's
    // MARK: - StandardLayoutTest

    @Test("StandardLayoutTest: all 10 nodes within bounds with ≥60pt vertical separation")
    @MainActor
    func standardLayoutPositionsAllNodesWithinBounds() throws {
        let graph = makeTestGraph(inboundCount: 5, outboundCount: 4)
        let vm = CrossReferenceGraphViewModel(
            centralDocumentId: "d0", centralVolumeId: "vol1"
        )
        vm.graph = graph
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(canvasSize, reduceMotion: true)

        #expect(vm.displayNodes.count == 10)
        #expect(vm.nodePositions.count == 10)

        // All nodes within canvas bounds
        for (_, pos) in vm.nodePositions {
            #expect(pos.x >= 0 && pos.x <= canvasSize.width,
                    "x=\(pos.x) out of bounds [0, \(canvasSize.width)]")
            #expect(pos.y >= 0 && pos.y <= canvasSize.height,
                    "y=\(pos.y) out of bounds [0, \(canvasSize.height)]")
        }

        // Inbound column: ≥60pt vertical separation between consecutive nodes
        let inboundPositions = vm.displayNodes
            .filter { if case .inbound = $0.kind { true } else { false } }
            .compactMap { vm.nodePositions[$0.id] }
            .sorted { $0.y < $1.y }

        for i in 1..<inboundPositions.count {
            let sep = inboundPositions[i].y - inboundPositions[i - 1].y
            #expect(sep >= 60, "Inbound separation \(sep)pt < 60pt minimum")
        }

        // Outbound column: same check
        let outboundPositions = vm.displayNodes
            .filter { if case .outbound = $0.kind { true } else { false } }
            .compactMap { vm.nodePositions[$0.id] }
            .sorted { $0.y < $1.y }

        for i in 1..<outboundPositions.count {
            let sep = outboundPositions[i].y - outboundPositions[i - 1].y
            #expect(sep >= 60, "Outbound separation \(sep)pt < 60pt minimum")
        }
    }

    // MARK: - FallbackLayoutTest

    @Test("FallbackLayoutTest: force-directed positions within bounds; no node overlap")
    @MainActor
    func forceDirectedLayoutPositionsWithinBounds() throws {
        // Forty-nine direct references, which this canvas draws one by one.
        let graph = makeTestGraph(
            inboundCount: 25,
            outboundCount: 24,
            inboundVolumeIds:  (0..<25).map { "vol-in-\($0)" },
            outboundVolumeIds: (0..<24).map { "vol-out-\($0)" }
        )
        let vm = CrossReferenceGraphViewModel(
            centralDocumentId: "d0", centralVolumeId: "vol1"
        )
        vm.graph = graph
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(canvasSize, reduceMotion: true)

        #expect(vm.displayNodes.count == 50)
        #expect(vm.nodePositions.count == 50)

        let padding: CGFloat = 32

        // All nodes within padded canvas bounds
        for (_, pos) in vm.nodePositions {
            #expect(pos.x >= padding && pos.x <= canvasSize.width  - padding)
            #expect(pos.y >= padding && pos.y <= canvasSize.height - padding)
        }

        // No two discs touch (row L190; up to 5% of pairs could, until its last step parted them)
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs)")
    }
    #endif

    // MARK: - The graph is built whole (row L190)

    /// Above 30 direct references the build folded them into one node a volume, and at two or three hops added the same
    /// documents again among the farther ones, joined to each other and not to the center: 33 of the 39 of NSC 68
    /// (`frus1950v01` d85). The fixture has that shape: 35 documents of three volumes cite the center, and each is cited by
    /// one more.
    @Test("A graph with more than 30 references holds each of them once, joined to the center, at one hop and at three")
    func aLargeGraphIsBuiltWhole() throws {
        let graph = makeTestGraph(inboundCount: 35, outboundCount: 0, inboundVolumeIds: ["vol-a", "vol-b", "vol-c"])
        let centralKey = "vol1/d0"
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: centralKey, downloadedVolumeIds: [])
        #expect(nodes.count == 36, "the center and its 35 references, not \(nodes.count) nodes")
        #expect(edges.count == 35 && edges.allSatisfy { $0.target == centralKey })

        let farther = graph.inboundEdges.enumerated().map { index, edge in
            CrossReferenceEdge(sourceDocumentId: "far\(index)", sourceVolumeId: "vol-far", targetDocumentId: edge.sourceDocumentId,
                               targetVolumeId: edge.sourceVolumeId, context: nil, referenceType: .footnote)
        }
        let deep = CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "vol1", inboundEdges: graph.inboundEdges, outboundEdges: [],
            hasUndownloadedSources: false, nodeMetadata: graph.nodeMetadata, extendedEdges: farther, fetchedDegree: 3)
        let whole = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(graph: deep, centralKey: centralKey, downloadedVolumeIds: [])
        #expect(whole.nodes.count == 71)
        #expect(Set(whole.nodes.map(\.id)).count == 71, "a document is in the graph twice")
        let direct = whole.nodes.filter { if case .inbound = $0.kind { true } else { false } }
        #expect(direct.count == 35, "\(35 - direct.count) of the direct references are among the farther documents")
        // Every document has a way back to the center.
        let leads = CrossReferenceGraphDisplay.leads(nodes: whole.nodes, edges: whole.edges, centralKey: centralKey)
        #expect(leads.count == 70, "\(70 - leads.count) documents have no way back to the center")
    }

    @Test("A volume's documents carry its name, and one with no heading here goes by its number and never by its file (#2384)")
    func documentsCarryTheirVolumesName() throws {
        let graph = CrossReferenceGraph(
            centralDocumentId: "d85", centralVolumeId: "frus1950v01",
            inboundEdges: [CrossReferenceEdge(sourceDocumentId: "d12", sourceVolumeId: "frus1961-63v06", targetDocumentId: "d85",
                                              targetVolumeId: "frus1950v01", context: nil, referenceType: .footnote)],
            outboundEdges: [CrossReferenceEdge(sourceDocumentId: "d85", sourceVolumeId: "frus1950v01", targetDocumentId: "d7",
                                               targetVolumeId: "frus1948v01p2", context: nil, referenceType: .footnote)],
            hasUndownloadedSources: true,
            nodeMetadata: ["frus1948v01p2/d7": CrossReferenceNodeMetadata(
                documentId: "d7", volumeId: "frus1948v01p2", documentNumber: "7", header: "Memorandum of Conversation", dateline: nil)])
        let names = ["frus1950v01": "FRUS, 1950, vol. I", "frus1961-63v06": "FRUS, 1961–1963, vol. VI"]
        let nodes = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: "frus1950v01/d85", downloadedVolumeIds: [], volumeName: { names[$0] }).nodes
        func node(_ id: String) throws -> DisplayNode { try #require(nodes.first { $0.id == id }) }
        // No heading here: its number where the row names the volume beside it, and both where nothing does.
        let citing = try node("frus1961-63v06/d12")
        #expect(citing.title == "Document 12")
        #expect(citing.titleWithVolume == "FRUS, 1961–1963, vol. VI, Doc. 12")
        #expect(citing.accessibilityLabel == "Inbound: FRUS, 1961–1963, vol. VI, Doc. 12")
        #expect(try node("frus1950v01/d85").accessibilityLabel == "FRUS, 1950, vol. I, Doc. 85")
        // A heading stands as it is, and a host with no name for a volume gets its id.
        let cited = try node("frus1948v01p2/d7")
        #expect(cited.title == "Memorandum of Conversation" && cited.titleWithVolume == cited.title)
        #expect(cited.volumeName == nil)
    }

    #if !SWIFT_PACKAGE // the view model, which lays the graph out on its canvas and keeps the selection, is the app's
    // MARK: - ReduceMotionTest

    @Test("ReduceMotionTest: layout completes synchronously when reduce motion is active")
    @MainActor
    func reduceMotionProducesImmediateLayout() throws {
        let graph = makeTestGraph(inboundCount: 25, outboundCount: 24)
        let vm = CrossReferenceGraphViewModel(
            centralDocumentId: "d0", centralVolumeId: "vol1"
        )
        vm.graph = graph
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(canvasSize, reduceMotion: true)

        // With reduceMotion=true the settling animation task must NOT be running.
        #expect(!vm.isAnimatingLayout)
        // Positions must be populated immediately.
        #expect(!vm.nodePositions.isEmpty)
        #expect(vm.nodePositions.count == vm.displayNodes.count)
    }

    // MARK: - InteractionTest

    @Test("InteractionTest: tapping a node selects it; second tap re-centres the graph")
    @MainActor
    func tapSelectsNodeThenRecentres() throws {
        let graph = makeTestGraph(inboundCount: 3, outboundCount: 2)
        let vm = CrossReferenceGraphViewModel(
            centralDocumentId: "d0", centralVolumeId: "vol1"
        )
        vm.graph = graph
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(canvasSize, reduceMotion: true)

        // Pick a non-central node with metadata (so nodeMetadata lookup succeeds)
        let target = try #require(
            vm.displayNodes.first { !$0.isCentral && $0.metadata?.header != nil }
        )
        let targetDocId  = try #require(target.metadata?.documentId)
        let targetVolId  = try #require(target.metadata?.volumeId)

        // First tap: select (shows info panel)
        #expect(vm.selectedNodeKey == nil)
        vm.tapNode(target.id, reduceMotion: true)
        #expect(vm.selectedNodeKey == target.id)

        // Second tap: re-centres the graph (version 1.2 behavior).
        // recenterOn() pushes the old centre onto history and resets state.
        let prevDocId = vm.centralDocumentId
        vm.tapNode(target.id, reduceMotion: true)
        #expect(vm.selectedNodeKey == nil,    "selectedNodeKey should be cleared on re-centre")
        #expect(vm.centralDocumentId == targetDocId, "graph should re-centre on the tapped document")
        #expect(vm.centralVolumeId   == targetVolId, "volume should also update on re-centre")
        #expect(vm.history.count == 1,        "old centre should be pushed to history")
        #expect(vm.history.last?.documentId == prevDocId, "history entry should record old centre")
    }
    #endif

    // MARK: - AccessibilityTest

    @Test("AccessibilityTest: all display nodes have non-empty accessibility labels")
    func allDisplayNodesHaveAccessibilityLabels() throws {
        let graph = makeTestGraph(
            inboundCount: 5, outboundCount: 4,
            inboundVolumeIds: ["vol-src"]
        )
        let centralKey = "vol1/d0"

        let (nodes, _) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph,
            centralKey: centralKey,
            downloadedVolumeIds: ["vol1"]
        )

        for node in nodes {
            #expect(!node.accessibilityLabel.isEmpty,
                    "Node \(node.id) has empty accessibility label")
        }

    }

    // MARK: - ExtendedNodesTest

    @Test("ExtendedNodesTest: buildDisplayNodesAndEdges includes extended nodes for degree-2 graphs")
    func extendedNodesAppearsInDisplay() throws {
        let centralKey = "vol1/d0"

        // Build a graph that already has extendedEdges (simulating what expandedGraph returns).
        let baseGraph = makeTestGraph(inboundCount: 2, outboundCount: 2)

        // Manually add an extended edge connecting an inbound node to a new 2nd-degree node.
        let extEdge = CrossReferenceEdge(
            sourceDocumentId: "d-ext-99",
            sourceVolumeId:   "vol-ext",
            targetDocumentId: "d-in-0",    // connects to the 1st-degree inbound node
            targetVolumeId:   "vol-src",
            context:          "Extended context for testing.",
            referenceType:    .footnote
        )

        let extendedGraph = CrossReferenceGraph(
            centralDocumentId: baseGraph.centralDocumentId,
            centralVolumeId:   baseGraph.centralVolumeId,
            inboundEdges:      baseGraph.inboundEdges,
            outboundEdges:     baseGraph.outboundEdges,
            hasUndownloadedSources: false,
            nodeMetadata:      baseGraph.nodeMetadata,
            extendedEdges:     [extEdge],
            fetchedDegree:     2
        )

        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: extendedGraph,
            centralKey: centralKey,
            downloadedVolumeIds: ["vol1", "vol-src", "vol-tgt"]
        )

        // Should have the 1 central + 2 inbound + 2 outbound + 1 extended = 6 nodes.
        #expect(nodes.count == 6, "Expected 6 nodes (5 base + 1 extended), got \(nodes.count)")

        // The extended node (d-ext-99 / vol-ext) should be present with .extended kind.
        let extNode = nodes.first { $0.id == "vol-ext/d-ext-99" }
        #expect(extNode != nil, "Extended node vol-ext/d-ext-99 must appear in display nodes")
        if let n = extNode {
            if case .extended = n.kind { /* expected */ } else {
                Issue.record("Expected .extended kind for node \(n.id), got \(n.kind)")
            }
            #expect(n.degree == 2, "Extended node should have degree 2")
        }

        // The extended edge should appear in displayEdges with degree == 2.
        let extDisplayEdge = edges.first { $0.source == "vol-ext/d-ext-99" }
        #expect(extDisplayEdge != nil, "Extended edge must appear in displayEdges")
        #expect(extDisplayEdge?.degree == 2, "Extended edge should have degree 2")
        #expect(extDisplayEdge?.context == "Extended context for testing.",
                "Edge context must be preserved for extended edges")

        // VoiceOver says how far away it is as the Depth control does (row L176: it said "Degree 2:").
        if let extN = extNode {
            #expect(extN.accessibilityLabel == "2 hops: vol-ext, d-ext-99", "\(extN.accessibilityLabel)")
        }
    }

    /// Until row L190 every farther document had the depth the graph was loaded at, so at three hops VoiceOver said "3 hops" of
    /// all of them: of the 902 farther documents and pages of NSC 68's graph, 194 are two away.
    @Test("ExtendedGraphNodeTest: at three hops each document says how far it is itself, by the shortest way")
    func eachDocumentSaysHowFarItIs() {
        func edge(_ source: String, _ target: String) -> CrossReferenceEdge {
            CrossReferenceEdge(sourceDocumentId: source, sourceVolumeId: "v", targetDocumentId: target, targetVolumeId: "v", context: nil,
                               referenceType: .footnote)
        }
        // dIn cites the center, which cites dOut. dNear and dBoth are a reference away from those, dFar is two, and dBoth is cited by
        // dFar as well. Nothing leads to dLoose and dStray, which no graph of the store's holds.
        let graph = CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "v", inboundEdges: [edge("dIn", "d0")], outboundEdges: [edge("d0", "dOut")],
            hasUndownloadedSources: false, nodeMetadata: [:],
            extendedEdges: [edge("dFar", "dNear"), edge("dFar", "dBoth"), edge("dNear", "dIn"), edge("dOut", "dBoth"), edge("dIn", "dOut"),
                            edge("dNear", "dBoth"), edge("dLoose", "dStray")],
            fetchedDegree: 3)
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(graph: graph, centralKey: "v/d0", downloadedVolumeIds: [])
        let far = Dictionary(uniqueKeysWithValues: nodes.map { ($0.metadata?.documentId ?? String($0.id.dropFirst(2)), $0.degree) })
        #expect(far == ["d0": 0, "dIn": 1, "dOut": 1, "dNear": 2, "dBoth": 2, "dFar": 3, "dLoose": 3, "dStray": 3], "\(far)")
        let said = nodes.map(\.accessibilityLabel)
        #expect(said.contains("2 hops: v, dNear") && said.contains("2 hops: v, dBoth") && said.contains("3 hops: v, dFar"), "\(said)")
        // A line is the hop it's crossed at: a reference between two direct ones is the second, and one between two that are two away
        // is the third.
        let hop = Dictionary(uniqueKeysWithValues: edges.map { ($0.id.replacingOccurrences(of: "v/", with: ""), $0.degree) })
        #expect(hop == ["dIn->d0": 1, "d0->dOut": 1, "dIn->dOut": 2, "dNear->dIn": 2, "dOut->dBoth": 2, "dNear->dBoth": 3, "dFar->dNear": 3,
                        "dFar->dBoth": 3, "dLoose->dStray": 3], "\(hop)")
    }

    // MARK: - TimelineLayoutTest

    /// Builds a small graph whose nodes carry ISO dates for timeline-layout tests.
    private func makeDatedGraph() -> CrossReferenceGraph {
        let centralKey = "vol1/d0"
        var meta: [String: CrossReferenceNodeMetadata] = [:]
        meta[centralKey] = CrossReferenceNodeMetadata(
            documentId: "d0", volumeId: "vol1",
            documentNumber: "168", header: "Central Document", dateline: nil,
            dateISO: "1962-07-25"
        )
        meta["vol1/dEarly"] = CrossReferenceNodeMetadata(
            documentId: "dEarly", volumeId: "vol1",
            documentNumber: "95", header: "Early Document", dateline: nil,
            dateISO: "1962-03-04"
        )
        meta["vol1/dMid"] = CrossReferenceNodeMetadata(
            documentId: "dMid", volumeId: "vol1",
            documentNumber: "142", header: "Mid Document", dateline: nil,
            dateISO: "1962-05-30"
        )
        meta["vol1/dLate"] = CrossReferenceNodeMetadata(
            documentId: "dLate", volumeId: "vol1",
            documentNumber: "201", header: "Late Document", dateline: nil,
            dateISO: "1962-11-02"
        )
        meta["vol1/dUndated"] = CrossReferenceNodeMetadata(
            documentId: "dUndated", volumeId: "vol1",
            documentNumber: "7", header: "Undated Document", dateline: nil,
            dateISO: nil
        )

        func edge(_ src: String, _ tgt: String) -> CrossReferenceEdge {
            CrossReferenceEdge(
                sourceDocumentId: src, sourceVolumeId: "vol1",
                targetDocumentId: tgt, targetVolumeId: "vol1",
                context: nil, referenceType: .footnote
            )
        }
        return CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "vol1",
            inboundEdges:  [edge("dLate", "d0"), edge("dUndated", "d0")],
            outboundEdges: [edge("d0", "dEarly"), edge("d0", "dMid")],
            hasUndownloadedSources: false, nodeMetadata: meta
        )
    }

    @Test("TimelineLayoutTest: dated nodes order left-to-right by date; undated nodes park at the trailing edge")
    func timelineLayoutOrdersByDate() throws {
        let graph = makeDatedGraph()
        let centralKey = "vol1/d0"
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: centralKey,
            downloadedVolumeIds: ["vol1"]
        )
        let dateValues = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        let result = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: dateValues,
            centralKey: centralKey, canvasWidth: canvasWidth, canvasHeight: canvasHeight
        )

        let xEarly   = try #require(result.positions["vol1/dEarly"]?.x)
        let xMid     = try #require(result.positions["vol1/dMid"]?.x)
        let xCentral = try #require(result.positions[centralKey]?.x)
        let xLate    = try #require(result.positions["vol1/dLate"]?.x)
        let parked   = try #require(result.positions["vol1/dUndated"])

        #expect(xEarly < xMid,     "Mar 4 must sit left of May 30")
        #expect(xMid < xCentral,   "May 30 must sit left of Jul 25")
        #expect(xCentral < xLate,  "Jul 25 must sit left of Nov 2")
        #expect(parked.x > xLate,  "Undated node must park right of all dated nodes")
        #expect(result.hasParkedNodes, "Parking flag must be set when undated nodes exist")
        #expect(!result.ticks.isEmpty, "A multi-month span must produce axis ticks")

        // All positions stay within the canvas and above the axis label area.
        for (_, pos) in result.positions {
            #expect(pos.x >= 0 && pos.x <= canvasWidth)
            #expect(pos.y >= 0 && pos.y <= result.axisY)
        }

        // The central document owns the middle lane of the usable vertical band.
        let yCentral = try #require(result.positions[centralKey]?.y)
        let yTop = 64.0
        let yBottom = result.axisY - 60
        #expect(abs(yCentral - (yTop + yBottom) / 2) < 0.5,
                "Central node must sit on the centre lane")
    }

    @Test("TimelineBrushTest: a brush domain hides out-of-range dated nodes without parking them")
    func timelineBrushFiltersDomain() throws {
        let graph = makeDatedGraph()  // Mar 4 … Nov 2, 1962; one undated node
        let centralKey = "vol1/d0"
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: centralKey,
            downloadedVolumeIds: ["vol1"]
        )
        let dateValues = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        let calendar = Calendar(identifier: .gregorian)
        let domainStart = try #require(
            CrossReferenceGraphDisplay.date(fromISO: "1962-05-01", calendar: calendar)
        ).timeIntervalSinceReferenceDate
        let domainEnd = try #require(
            CrossReferenceGraphDisplay.date(fromISO: "1962-08-01", calendar: calendar)
        ).timeIntervalSinceReferenceDate

        let result = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: dateValues,
            centralKey: centralKey, canvasWidth: canvasWidth, canvasHeight: canvasHeight,
            domain: domainStart...domainEnd
        )

        // In-domain: dMid (May 30) and central (Jul 25). Out: dEarly (Mar 4),
        // dLate (Nov 2) — hidden, NOT parked. Undated still parks.
        #expect(result.positions["vol1/dMid"] != nil)
        #expect(result.positions[centralKey] != nil)
        #expect(result.positions["vol1/dEarly"] == nil, "Out-of-domain node must be hidden")
        #expect(result.positions["vol1/dLate"] == nil, "Out-of-domain node must be hidden")
        #expect(result.positions["vol1/dUndated"] != nil, "Undated node still parks")
        #expect(result.hasParkedNodes)

        // The axis spans the brushed window, not the full extent.
        let xMid = try #require(result.positions["vol1/dMid"]?.x)
        let xCentral = try #require(result.positions[centralKey]?.x)
        #expect(xCentral > xMid, "Chronological order preserved inside the domain")
    }

    @Test("TimelineLayoutTest: layout is empty when dates are missing or identical")
    func timelineLayoutRequiresDateSpan() throws {
        let graph = makeTestGraph(inboundCount: 3, outboundCount: 2)  // no dateISO values
        let centralKey = "vol1/d0"
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: centralKey,
            downloadedVolumeIds: ["vol1"]
        )
        let dateValues = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        #expect(dateValues.isEmpty)
        let result = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: dateValues,
            centralKey: centralKey, canvasWidth: canvasWidth, canvasHeight: canvasHeight
        )
        #expect(result.positions.isEmpty, "Undated graphs cannot be laid out chronologically")
        #expect(result.ticks.isEmpty)
    }

    @Test("TimelineLayoutTest: lenient ISO parsing accepts year, year-month, and full dates")
    func dateParsingHandlesPartialISO() throws {
        let calendar = Calendar(identifier: .gregorian)
        let full  = CrossReferenceGraphDisplay.date(fromISO: "1962-07-25", calendar: calendar)
        let month = CrossReferenceGraphDisplay.date(fromISO: "1962-07", calendar: calendar)
        let year  = CrossReferenceGraphDisplay.date(fromISO: "1962", calendar: calendar)
        let bad   = CrossReferenceGraphDisplay.date(fromISO: "n.d.", calendar: calendar)

        let fullDate = try #require(full)
        let monthDate = try #require(month)
        let yearDate = try #require(year)
        #expect(bad == nil)
        #expect(yearDate <= monthDate && monthDate <= fullDate,
                "Partial dates resolve to the start of their period")
        #expect(calendar.component(.year, from: fullDate) == 1962)
        #expect(calendar.component(.day,  from: fullDate) == 25)
    }

    // MARK: - #1893: the timeline at any width

    /// Three dated neighbours over nine years and one undated, so the axis takes year ticks, whose labels are
    /// the same in every locale. The first tick (1946) falls 160 days before the earliest date and the last
    /// (1956) 361 days after the latest, so each end of the axis's visible range shows or hides one of them
    /// as the canvas widens.
    private func makeYearSpanGraph() -> CrossReferenceGraph {
        var meta: [String: CrossReferenceNodeMetadata] = [:]
        for (doc, date) in [("d0", "1950-03-15"), ("dA", "1946-06-10"), ("dB", "1948-09-20"), ("dC", "1955-01-05"),
                            ("dU", nil)] as [(String, String?)] {
            meta["vol1/\(doc)"] = CrossReferenceNodeMetadata(
                documentId: doc, volumeId: "vol1", documentNumber: doc, header: "Document \(doc)", dateline: nil,
                dateISO: date)
        }
        func edge(_ source: String, _ target: String) -> CrossReferenceEdge {
            CrossReferenceEdge(sourceDocumentId: source, sourceVolumeId: "vol1", targetDocumentId: target,
                               targetVolumeId: "vol1", context: nil, referenceType: .footnote)
        }
        return CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "vol1",
            inboundEdges: [edge("dC", "d0"), edge("dU", "d0")], outboundEdges: [edge("d0", "dA"), edge("d0", "dB")],
            hasUndownloadedSources: false, nodeMetadata: meta)
    }

    /// The year-span graph's nodes and date values, as the view model passes them to the layout.
    private func yearSpanLayoutInput() -> (nodes: [DisplayNode], edges: [DisplayEdge], dateValues: [String: TimeInterval]) {
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: makeYearSpanGraph(), centralKey: "vol1/d0", downloadedVolumeIds: ["vol1"])
        return (nodes, edges, CrossReferenceGraphDisplay.buildDateValues(for: nodes))
    }

    @Test("Below 116 pt the timeline lays out without trapping: every node placed, and no tick, since none falls at x = 48 (#1893)",
          arguments: [1.0, 50, 115])
    func timelineLaysOutBelowTheAxisWidth(canvasWidth: Double) {
        let (nodes, edges, dateValues) = yearSpanLayoutInput()
        let layout = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: dateValues, centralKey: "vol1/d0", canvasWidth: canvasWidth,
            canvasHeight: 600)
        #expect(layout.positions.count == nodes.count, "\(layout.positions.keys.sorted())")
        #expect(layout.hasParkedNodes, "the undated document parks")
        #expect(layout.ticks.isEmpty, "\(layout.ticks)")
    }

    @Test("From 116 pt the timeline's ticks are those it drew before #1893's fix, at the widths the app gives the canvas")
    func timelineTicksAreUnchangedFromTheAxisWidth() {
        let (nodes, edges, dateValues) = yearSpanLayoutInput()
        // Taken from the layout at `db4f8236`, before the fix: each width's year labels and x positions. 116 and
        // 152 are the narrowest widths whose range was well formed, at the plot's 1-pt floor; the rest are the
        // canvases the app draws: the Mac window's minimum and default (640 and 900 pt) with the 321-pt reference
        // list beside the canvas (319 and 579) and without it; an iPhone SE's and an iPhone 17's portrait width
        // (375, 402); an iPad Pro 13-inch in landscape with the list and without it (1055, 1376). The dates are
        // local midnights, so a time zone's offsets over the nine years move an x by a few hundredths of a
        // point at most: hence 0.05.
        let pinned: [Double: [(label: String, x: Double)]] = [
            116: [],
            152: [("1946", 55.949), ("1948", 56.182), ("1950", 56.416), ("1952", 56.649), ("1954", 56.882), ("1956", 57.115)],
            319: [("1948", 86.404), ("1950", 125.394), ("1952", 164.329), ("1954", 203.319), ("1956", 242.255)],
            375: [("1948", 96.600), ("1950", 148.663), ("1952", 200.655), ("1954", 252.719), ("1956", 304.711)],
            402: [("1948", 101.515), ("1950", 159.882), ("1952", 218.170), ("1954", 276.537)],
            579: [("1948", 133.740), ("1950", 233.431), ("1952", 332.986), ("1954", 432.677)],
            640: [("1948", 144.846), ("1950", 258.779), ("1952", 372.555), ("1954", 486.488)],
            900: [("1948", 192.182), ("1950", 366.816), ("1952", 541.212), ("1954", 715.847)],
            1055: [("1948", 220.401), ("1950", 431.224), ("1952", 641.757), ("1954", 852.580)],
            1376: [("1948", 278.843), ("1950", 564.609), ("1952", 849.983), ("1954", 1135.749)],
        ]
        for width in [116.0, 152, 319, 375, 402, 579, 640, 900, 1055, 1376] {
            let layout = CrossReferenceGraphDisplay.timelineLayout(
                nodes: nodes, edges: edges, dateValues: dateValues, centralKey: "vol1/d0", canvasWidth: width,
                canvasHeight: 600)
            let drawn = layout.ticks.map { "\($0.label) at \(String(format: "%.3f", $0.x))" }
            guard let expected = pinned[width] else {
                Issue.record("No pin for \(width) pt, where the layout draws \(drawn)")
                continue
            }
            #expect(layout.ticks.map(\.label) == expected.map(\.label), "\(width) pt: \(drawn)")
            for (tick, pin) in zip(layout.ticks, expected) {
                #expect(abs(tick.x - pin.x) < 0.05, "\(width): \(tick.label) at \(tick.x), pinned at \(pin.x)")
            }
        }
    }

    // MARK: - Groups of dates

    @Test("Four documents or more that would lie on one another on the timeline are drawn as one, with one edge for all of theirs")
    func aPileupOfDatesIsDrawnAsAGroup() throws {
        let centralKey = "vol1/d0"
        var meta: [String: CrossReferenceNodeMetadata] = [:]
        meta[centralKey] = CrossReferenceNodeMetadata(
            documentId: "d0", volumeId: "vol1",
            documentNumber: "0", header: "Central", dateline: nil,
            dateISO: "1967-08-15"
        )
        // Five inbound documents dated within four days (a pileup), plus one
        // outbound document months later that must stay individual.
        var inbound: [CrossReferenceEdge] = []
        for (index, day) in [4, 5, 5, 6, 8].enumerated() {
            let doc = "m\(index)"
            inbound.append(CrossReferenceEdge(
                sourceDocumentId: doc, sourceVolumeId: "vol1",
                targetDocumentId: "d0", targetVolumeId: "vol1",
                context: "Context \(index).", referenceType: .footnote
            ))
            meta["vol1/\(doc)"] = CrossReferenceNodeMetadata(
                documentId: doc, volumeId: "vol1",
                documentNumber: "\(index + 1)", header: "Member \(index)", dateline: nil,
                dateISO: String(format: "1967-06-%02d", day)
            )
        }
        let outbound = [CrossReferenceEdge(
            sourceDocumentId: "d0", sourceVolumeId: "vol1",
            targetDocumentId: "far", targetVolumeId: "vol1",
            context: nil, referenceType: .footnote
        )]
        meta["vol1/far"] = CrossReferenceNodeMetadata(
            documentId: "far", volumeId: "vol1",
            documentNumber: "99", header: "Far Document", dateline: nil,
            dateISO: "1967-11-04"
        )
        let graph = CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "vol1",
            inboundEdges: inbound, outboundEdges: outbound,
            hasUndownloadedSources: false, nodeMetadata: meta
        )
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: centralKey,
            downloadedVolumeIds: ["vol1"]
        )
        let dateValues = CrossReferenceGraphDisplay.buildDateValues(for: nodes)

        let (display, groupDates) = CrossReferenceGraphDisplay.dateGroupedDisplay(
            nodes: nodes, edges: edges, dateValues: dateValues,
            canvasWidth: 800, canvasHeight: 600, openKeys: []
        )

        // One group stands for the five; central + far survive.
        let circle = try #require(display.nodes.first { $0.group != nil })
        let group = try #require(circle.group)
        #expect(group.count == 5 && group.memberKeys.count == 5)
        #expect(group.relation == .inbound, "the five cite the center, so the group is blue")
        #expect(group.basis == .dates("Jun 1967"))
        #expect(display.nodes.count == 3, "central + far + group, got \(display.nodes.count)")
        #expect(!display.nodes.contains { $0.id == "vol1/m0" }, "Members must be hidden")
        #expect(groupDates[circle.id] != nil, "A group needs a date value for x placement")
        #expect(display.isInGroups && display.openGroups.isEmpty)

        // The five member→central edges aggregate into one group→central edge, which carries their footnotes.
        let edge = try #require(display.edges.first { $0.source == circle.id && $0.target == centralKey })
        #expect(edge.referenceCount == 5)
        #expect(edge.contexts.count == 5)
        #expect(Set(display.edges.map(\.id)).count == display.edges.count,
                "Edge IDs must stay unique after rerouting")

        // Opening the group restores the original display, and says that a group is open.
        let opened = CrossReferenceGraphDisplay.dateGroupedDisplay(
            nodes: nodes, edges: edges, dateValues: dateValues,
            canvasWidth: 800, canvasHeight: 600, openKeys: [circle.id, "dates/inbound/gone"]
        ).display
        #expect(!opened.nodes.contains { $0.group != nil })
        #expect(opened.nodes.count == nodes.count)
        #expect(opened.isInGroups && opened.openGroups == [circle.id])
    }

    #if !SWIFT_PACKAGE // the view model, which lays the graph out on its canvas, is the app's
    // MARK: - #1914: the timeline through a relayout

    /// A graph four of whose five dated neighbours share one date, two days after the central document's, and
    /// the fifth eleven weeks later. On the timeline the four stand in one group.
    private func makeSharedDateGraph() -> CrossReferenceGraph {
        var meta: [String: CrossReferenceNodeMetadata] = [:]
        meta["vol1/d0"] = CrossReferenceNodeMetadata(
            documentId: "d0", volumeId: "vol1", documentNumber: "100", header: "Central Document", dateline: nil,
            dateISO: "1962-10-22")
        var inbound: [CrossReferenceEdge] = []
        for index in 0..<4 {
            let doc = "same\(index)"
            inbound.append(CrossReferenceEdge(
                sourceDocumentId: doc, sourceVolumeId: "vol1", targetDocumentId: "d0", targetVolumeId: "vol1",
                context: nil, referenceType: .footnote))
            meta["vol1/\(doc)"] = CrossReferenceNodeMetadata(
                documentId: doc, volumeId: "vol1", documentNumber: "\(101 + index)", header: "Same-Day Document \(index)",
                dateline: nil, dateISO: "1962-10-24")
        }
        let outbound = [CrossReferenceEdge(
            sourceDocumentId: "d0", sourceVolumeId: "vol1", targetDocumentId: "later", targetVolumeId: "vol1",
            context: nil, referenceType: .footnote)]
        meta["vol1/later"] = CrossReferenceNodeMetadata(
            documentId: "later", volumeId: "vol1", documentNumber: "200", header: "Later Document", dateline: nil,
            dateISO: "1963-01-10")
        return CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "vol1", inboundEdges: inbound, outboundEdges: outbound,
            hasUndownloadedSources: false, nodeMetadata: meta)
    }

    @Test("A graph whose dated neighbours share one date stays on the timeline after a resize, a brushed range and its group opened (#1914)")
    func timelineSurvivesARelayout() throws {
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1",
                                              downloadedVolumeIds: ["vol1"])
        vm.graph = makeSharedDateGraph()
        vm.onCanvasSizeChanged(CGSize(width: 1055, height: 861), reduceMotion: true)
        vm.rebuildDisplay()
        let sameDay = (0..<4).map { "vol1/same\($0)" }

        /// What the canvas draws: the timeline, its axis, the four in one group unless it is
        /// open, and the picker and brush enabled (the view reads `timelineEligible` for both).
        func expectTimeline(_ step: String, groupOpen: Bool = false) {
            #expect(vm.layoutMode == .timeline, "\(step)")
            #expect(!vm.timelineTicks.isEmpty, "\(step): the canvas draws the date axis only with ticks")
            #expect(vm.timelineEligible, "\(step): the layout picker and the brush read this")
            let groups = vm.displayNodes.filter { $0.group != nil }
            #expect(vm.hasOpenGroups == groupOpen, "\(step)")
            #expect(vm.groupsNote == "6 documents, in groups. Select one to open it.", "\(step): \(vm.groupsNote ?? "no line")")
            if groupOpen {
                #expect(groups.isEmpty, "\(step)")
                let xs = Set(sameDay.compactMap { vm.nodePositions[$0]?.x })
                #expect(xs.count == 1, "\(step): the four share one date, so one x: \(xs)")
            } else {
                #expect(groups.count == 1, "\(step): \(vm.displayNodes.map(\.id))")
                #expect(sameDay.allSatisfy { key in !vm.displayNodes.contains { $0.id == key } }, "\(step)")
            }
            #expect(vm.nodePositions["vol1/d0"] != nil && vm.nodePositions["vol1/later"] != nil, "\(step)")
        }

        expectTimeline("the first layout")
        let group = try #require(vm.displayNodes.first { $0.group != nil })

        vm.onCanvasSizeChanged(CGSize(width: 900, height: 640), reduceMotion: true)
        expectTimeline("after a resize")
        vm.onCanvasSizeChanged(CGSize(width: 1055, height: 861), reduceMotion: true)
        expectTimeline("after a second resize")

        let calendar = Calendar(identifier: .gregorian)
        let lower = try #require(CrossReferenceGraphDisplay.date(fromISO: "1962-10-01", calendar: calendar))
        let upper = try #require(CrossReferenceGraphDisplay.date(fromISO: "1963-02-01", calendar: calendar))
        vm.setTimelineBrush(lower.timeIntervalSinceReferenceDate...upper.timeIntervalSinceReferenceDate)
        expectTimeline("with a brushed range")
        vm.setTimelineBrush(nil)
        expectTimeline("with the brush cleared")

        vm.openGroup(group.id)
        expectTimeline("with its group open", groupOpen: true)
        vm.onCanvasSizeChanged(CGSize(width: 900, height: 640), reduceMotion: true)
        expectTimeline("open, after a resize", groupOpen: true)
        vm.closeGroups()
        expectTimeline("with the groups closed again")
    }
    #endif

    // MARK: - AggregationTest

    @Test("AggregationTest: parallel references collapse into one weighted edge; node and edge IDs are unique")
    func parallelReferencesAggregate() throws {
        let centralKey = "vol1/d0"
        var meta: [String: CrossReferenceNodeMetadata] = [:]
        meta[centralKey] = CrossReferenceNodeMetadata(
            documentId: "d0", volumeId: "vol1",
            documentNumber: "0", header: "Central Document", dateline: nil
        )
        meta["vol-src/dA"] = CrossReferenceNodeMetadata(
            documentId: "dA", volumeId: "vol-src",
            documentNumber: "1", header: "Document A", dateline: nil
        )

        // Document A references the centre in two separate footnotes (two raw rows),
        // and the centre also references document A back (bidirectional pair).
        let inbound = [
            CrossReferenceEdge(
                sourceDocumentId: "dA", sourceVolumeId: "vol-src",
                targetDocumentId: "d0", targetVolumeId: "vol1",
                context: "First footnote.", referenceType: .footnote
            ),
            CrossReferenceEdge(
                sourceDocumentId: "dA", sourceVolumeId: "vol-src",
                targetDocumentId: "d0", targetVolumeId: "vol1",
                context: "Second footnote.", referenceType: .footnote
            ),
        ]
        let outbound = [
            CrossReferenceEdge(
                sourceDocumentId: "d0", sourceVolumeId: "vol1",
                targetDocumentId: "dA", targetVolumeId: "vol-src",
                context: nil, referenceType: .footnote
            ),
        ]
        let graph = CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "vol1",
            inboundEdges: inbound, outboundEdges: outbound,
            hasUndownloadedSources: false, nodeMetadata: meta
        )

        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph,
            centralKey: centralKey,
            downloadedVolumeIds: ["vol1", "vol-src"]
        )

        // Document A must appear exactly once even though it is inbound twice and
        // outbound once; node and edge identifiers must be unique (ForEach contract).
        #expect(nodes.count == 2, "Expected central + 1 unique neighbour, got \(nodes.count)")
        #expect(Set(nodes.map(\.id)).count == nodes.count, "Node IDs must be unique")
        #expect(Set(edges.map(\.id)).count == edges.count, "Edge IDs must be unique")

        // The two inbound rows aggregate into one edge with both context passages.
        let inEdge = try #require(edges.first { $0.source == "vol-src/dA" && $0.target == centralKey })
        #expect(inEdge.referenceCount == 2)
        #expect(inEdge.contexts == ["First footnote.", "Second footnote."])
        #expect(inEdge.combinedContext == "First footnote.\n\nSecond footnote.")

        // The reverse direction stays a separate edge (distinct id).
        let outEdge = try #require(edges.first { $0.source == centralKey && $0.target == "vol-src/dA" })
        #expect(outEdge.referenceCount == 1)
        #expect(outEdge.contexts.isEmpty)
    }

    // MARK: - DeterminismTest

    @Test("DeterminismTest: display build output is stable across repeated invocations")
    func displayBuildIsDeterministic() throws {
        let graph = makeTestGraph(
            inboundCount: 8, outboundCount: 7,
            inboundVolumeIds: ["vol-b", "vol-a"], outboundVolumeIds: ["vol-d", "vol-c"]
        )
        let centralKey = "vol1/d0"

        let first = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: centralKey,
            downloadedVolumeIds: []
        )
        for _ in 0..<5 {
            let again = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
                graph: graph, centralKey: centralKey,
                downloadedVolumeIds: []
            )
            #expect(again.nodes.map(\.id) == first.nodes.map(\.id),
                    "Node order must be deterministic so layouts are stable across visits")
            #expect(again.edges.map(\.id) == first.edges.map(\.id),
                    "Edge order must be deterministic")
        }
    }

    // MARK: - NodeDegreeTest

    @Test("NodeDegreeTest: degree-1 nodes carry degree 1; central node carries degree 0")
    func nodeDegreeValues() throws {
        let graph = makeTestGraph(inboundCount: 3, outboundCount: 2)
        let centralKey = "vol1/d0"

        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph,
            centralKey: centralKey,
            downloadedVolumeIds: ["vol1"]
        )

        let centralNode = nodes.first { $0.isCentral }
        #expect(centralNode?.degree == 0, "Central node should have degree 0")

        let inboundNodes = nodes.filter { if case .inbound = $0.kind { true } else { false } }
        for n in inboundNodes {
            #expect(n.degree == 1, "Inbound node \(n.id) should have degree 1")
        }

        let outboundNodes = nodes.filter { if case .outbound = $0.kind { true } else { false } }
        for n in outboundNodes {
            #expect(n.degree == 1, "Outbound node \(n.id) should have degree 1")
        }

        for e in edges {
            #expect(e.degree == 1, "Degree-1 display edges should carry degree 1")
        }
    }

    #if !SWIFT_PACKAGE // the view model's display, and the node's glyph, which the app's view draws
    // MARK: - #837: unprinted archival units on the canvas

    /// A unit node attaches to its citing document and carries an edge to it.
    @Test("Unit nodes join the display with an edge from their citing document")
    @MainActor
    func unitNodesAttachToTheirDocument() throws {
        let graph = makeTestGraph(inboundCount: 2, outboundCount: 2)
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1")
        vm.graph = graph
        vm.unitsByDocument = ["vol1/d0": [
            DisplayNode(id: "unit/vol1/d0/lot:60D627",
                        kind: .unit(collectionId: "lot:60D627", name: "Conference Files"),
                        metadata: nil, isDownloaded: true)
        ]]
        vm.rebuildDisplay()

        let unit = try #require(vm.displayNodes.first { $0.isUnit })
        #expect(unit.unitCollectionId == "lot:60D627")
        #expect(vm.displayEdges.contains { $0.source == "vol1/d0" && $0.target == unit.id }, """
            The unit node is on the canvas with no edge to the document that cites it — a \
            floating node saying nothing about who pointed at it.
            """)
    }

    /// Every teal node draws the archive glyph. A central-file class is not a unit (`isUnit` is
    /// false for it, deliberately), and the glyph used to branch on `isUnit`, so a class node drew
    /// `doc.text` and read as a downloaded document but for its colour. The graph help says "Teal
    /// nodes with the building icon", so the two archival kinds must agree.
    @Test("Both archival kinds draw the building icon; documents keep theirs")
    func archivalNodesDrawTheBuildingIcon() {
        let unit = DisplayNode(id: "unit/vol1/d0/lot:60D627",
                               kind: .unit(collectionId: "lot:60D627", name: "Conference Files"),
                               metadata: nil, isDownloaded: true)
        let fileClass = DisplayNode(id: "class/vol1/d0/711.5611",
                                    kind: .centralFileClass(key: "711.5611", gloss: nil),
                                    metadata: nil, isDownloaded: true)
        #expect(!fileClass.isUnit, "precondition: a class is not a unit, which is why the glyph must not read isUnit")
        #expect(unit.glyphName == "building.columns")
        #expect(fileClass.glyphName == "building.columns", """
            A central-file class node draws \(fileClass.glyphName): it is teal like a unit, and the \
            help promises the building icon on every teal node.
            """)
        let document = DisplayNode(id: "vol1/d1", kind: .inbound, metadata: nil, isDownloaded: true)
        let notDownloaded = DisplayNode(id: "vol2/d1", kind: .inbound, metadata: nil, isDownloaded: false)
        #expect(document.glyphName == "doc.text")
        #expect(notDownloaded.glyphName == "icloud.slash")
    }

    /// A unit whose citing document is NOT on the canvas must not be drawn: the canvas would
    /// otherwise carry an archival node with no visible reason for being there.
    @Test("A unit whose document is absent is not drawn")
    @MainActor
    func unitWithoutItsDocumentIsDropped() throws {
        let graph = makeTestGraph(inboundCount: 1, outboundCount: 1)
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1")
        vm.graph = graph
        vm.unitsByDocument = ["vol9/dNotOnCanvas": [
            DisplayNode(id: "unit/vol9/dNotOnCanvas/lot:X",
                        kind: .unit(collectionId: "lot:X", name: "Elsewhere"),
                        metadata: nil, isDownloaded: true)
        ]]
        vm.rebuildDisplay()
        #expect(!vm.displayNodes.contains { $0.isUnit })
    }

    /// A unit node is `isDownloaded: true` BY CONSTRUCTION — it has no volume, so every
    /// not-downloaded affordance (dashed ring, icloud.slash, the two disabled menu items)
    /// would be lying about it. The drawing code additionally guards on `isUnit`, so this
    /// pins the invariant the guard depends on.
    @Test("A unit node never presents as an undownloaded document")
    @MainActor
    func unitNodeIsNeverUndownloaded() throws {
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1")
        vm.graph = makeTestGraph(inboundCount: 1, outboundCount: 1)
        vm.unitsByDocument = ["vol1/d0": [
            DisplayNode(id: "unit/vol1/d0/lot:A",
                        kind: .unit(collectionId: "lot:A", name: "A Collection"),
                        metadata: nil, isDownloaded: true)
        ]]
        vm.rebuildDisplay()
        let unit = try #require(vm.displayNodes.first { $0.isUnit })
        #expect(unit.isDownloaded, """
            A unit node built as not-downloaded would take the dashed ring and the icloud.slash \
            glyph, offering a download for a node that has no volume.
            """)
        #expect(unit.metadata == nil, "a unit stands for an archive, not a document")
    }

    /// A network small enough for the three columns (#2081): 21 nodes or fewer, none two hops out.
    /// The columns place the central document, the documents citing it and the ones it cites, and
    /// no archival node, so L42 saw `frus1952-54v02p1` d16 at one hop draw none of its four units
    /// in the network, where the timeline drew all four.
    @Test("A small network draws its archival nodes (#2081)")
    @MainActor
    func smallNetworkDrawsItsArchivalNodes() throws {
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1")
        vm.graph = makeTestGraph(inboundCount: 3, outboundCount: 2)
        vm.unitsByDocument = [
            "vol1/d0": [DisplayNode(id: "unit/vol1/d0/lot:A", kind: .unit(collectionId: "lot:A", name: "A Collection"),
                                    metadata: nil, isDownloaded: true),
                        DisplayNode(id: "class/vol1/d0/711.5611", kind: .centralFileClass(key: "711.5611", gloss: nil),
                                    metadata: nil, isDownloaded: true)],
            "vol-src/d-in-1": [DisplayNode(id: "unit/vol-src/d-in-1/lot:B", kind: .unit(collectionId: "lot:B", name: "B"),
                                           metadata: nil, isDownloaded: true)],
        ]
        vm.rebuildDisplay()
        vm.onCanvasSizeChanged(canvasSize, reduceMotion: true)
        #expect(vm.layoutMode == .network, "precondition: the fixture's documents carry no dates")
        #expect(vm.displayNodes.count == 9 && vm.displayNodes.filter(\.terminatesWalk).count == 3,
                "precondition: six documents and three archival nodes, \(vm.displayNodes.map(\.id))")
        let unplaced = vm.displayNodes.filter { vm.nodePositions[$0.id] == nil }.map(\.id)
        #expect(unplaced.isEmpty, "the network draws no node for \(unplaced)")
        for (key, point) in vm.nodePositions {
            #expect(point.x >= 0 && point.x <= canvasSize.width && point.y >= 0 && point.y <= canvasSize.height,
                    "\(key) at \(point) is off the \(canvasSize) canvas")
        }
    }
    #endif

    /// The VoiceOver label is the only description a screen-reader user gets — the canvas is
    /// accessibilityHidden — so it must say both what the node is and what happens on tap.
    @Test("A unit node's accessibility label names it and its action")
    @MainActor
    func unitAccessibilityLabelSaysWhatItDoes() throws {
        let unit = DisplayNode(id: "unit/vol1/d0/lot:A",
                               kind: .unit(collectionId: "lot:A", name: "Conference Files"),
                               metadata: nil, isDownloaded: true)
        let label = unit.accessibilityLabel
        #expect(label.contains("Conference Files"))
        #expect(label.lowercased().contains("collection"), """
            The label does not say tapping opens the collection record. On a canvas that is \
            accessibilityHidden, this string is the whole affordance.
            """)
    }
}

// MARK: - CentralFileClassNodeTests

/// Pins the central-file class node the cross-reference graph gained in #834.
///
/// ## Why this node exists
/// Until #834 the graph dropped any footnote citation without a collection-authority record, and a
/// central-file class has none — the authority holds classes only as id-less display children. So a
/// document whose editors cited by decimal number showed NO teal nodes however many archival
/// footnotes it carried, and the help text had to apologise for it. Citing by number is the usual
/// practice before 1946 and still the majority channel through the 1950s.
///
/// Version history:
///   1.0 — Session 2026-08-20: #834
@Suite("Central-file class graph nodes (#834)")
struct CentralFileClassNodeTests {

    private func classNode(_ key: String, gloss: String? = nil) -> DisplayNode {
        DisplayNode(id: "class/vol1/d1/\(key)",
                    kind: .centralFileClass(key: key, gloss: gloss),
                    metadata: nil, isDownloaded: true)
    }

    /// **A class is not a unit, and the distinction is load-bearing.** `unitCollectionId` feeds an
    /// authority lookup that cannot answer for a class; if a class ever reported itself as a unit,
    /// every existing unit path would try to resolve it and quietly get nothing.
    @Test("A class node is archival but is not an authority-backed unit")
    func classIsNotAUnit() {
        let node = classNode("763.72")
        #expect(!node.isUnit, """
            A central-file class reported itself as a unit. `unitCollectionId` feeds the collection \
            authority, which holds no class records — every unit path would resolve it to nothing.
            """)
        #expect(node.unitCollectionId == nil)
        #expect(node.centralFileClassKey == "763.72")
        #expect(node.terminatesWalk, """
            The walk must stop at a class: there is no document behind a file number, exactly as \
            there is none behind a lot.
            """)
    }

    /// The canvas is `accessibilityHidden`, so this label is the ONLY description a VoiceOver
    /// reader gets. A bare key is a string of digits read aloud.
    @Test("The accessibility label speaks the class, with its gloss when there is one")
    func accessibilityLabelSpeaks() {
        let bare = classNode("763.72").accessibilityLabel
        #expect(bare.contains("763.72"))
        #expect(!bare.isEmpty)
        let glossed = classNode("763.72", gloss: "China and Japan").accessibilityLabel
        #expect(glossed.contains("763.72") && glossed.contains("China and Japan"), """
            The gloss must reach the label when present: "central file 763.72, China and Japan" is \
            speech; the key alone is digits.
            """)
    }

    /// A document citing several classes in one footnote must yield several nodes. They share a
    /// repository and carry no collection, so an id built from anything but the key collides.
    @Test("Two classes on one document are distinct nodes")
    func twoClassesAreDistinct() {
        let a = classNode("763.72")
        let b = classNode("811.24546")
        #expect(a.id != b.id, """
            Two class nodes collided on id. `Identifiable` collisions render as one node, so the \
            reader silently loses a citation — the same defect the external_citations row id had.
            """)
    }

    /// The gloss is `nil` by decision, not by omission (#828): the classification was renumbered in
    /// 1950 and only the 1910-49 schedule ships, so glossing a post-1949 key against it would
    /// confidently mislabel it. This pins that a MISSING gloss still produces a usable label.
    @Test("A node with no gloss still labels itself")
    func noGlossStillLabels() {
        let node = classNode("611.93")
        #expect(!node.accessibilityLabel.isEmpty, """
            Where the label table cannot place a key the app says nothing rather than something \
            wrong — but the node must still describe itself, or it is unreachable by VoiceOver.
            """)
    }
}

#if !SWIFT_PACKAGE // the volume graph's view model, the graph's help, and the network layout, node sizes and
// canvas labels, which stay with the app's view model and view (FRUSCoreKit has the display half alone)
// MARK: - VolumeConnectionHoverSelectionTests (#1383)

/// The volume connection graph's hover and click rules, driven through the view model methods the
/// view's closures call (#1383). The graph carried the co-mention graph's handler, which wrote the
/// pointer's hover into the clicked selection, so it gets the same rules and the same fixtures
/// (`PersonCoMentionHoverSelectionTests`), plus one this graph alone needs: its info panel floats
/// over the canvas, so the view must know when the panel is only a hover preview.
///
/// The two fixtures that pin a click dropping the hover whatever it names and whichever way it
/// toggles are the co-mention suite's too, for the same two partial versions of the rule.
///
/// Version history:
///   1.0 — 2026-09-23: #1383 hover separated from the clicked selection
///   1.1 — 2026-09-24: #1383 review — a click under another volume's stale hover, and an unpin
///          after re-entry, one fixture each
@MainActor
struct VolumeConnectionHoverSelectionTests {

    private let a = "frus1969-76v01", b = "frus1969-76v02", c = "frus1969-76v03"

    @Test("A hover over another volume and off it leaves the clicked volume pinned")
    func hoverElsewhereKeepsTheClickedVolume() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.toggleSelection(a)
        vm.hoverChanged(b, hovering: true)
        vm.hoverChanged(b, hovering: false)
        #expect(vm.selectedPartnerId == a)
        #expect(vm.displayedPartnerId == a)
    }

    @Test("A click on the volume the pointer has just entered pins it, not clears it")
    func clickAfterHoverPins() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.hoverChanged(a, hovering: true)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == a)
        #expect(vm.displayedPartnerId == a)
    }

    @Test("The panel previews the hovered volume, then returns to the clicked one")
    func panelPreviewsThenReturns() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.toggleSelection(a)
        vm.hoverChanged(b, hovering: true)
        #expect(vm.displayedPartnerId == b)
        #expect(vm.selectedPartnerId == a)
        vm.hoverChanged(b, hovering: false)
        #expect(vm.displayedPartnerId == a)
    }

    @Test("An exit from an earlier volume arriving after the next one's entry keeps that one's preview")
    func lateExitKeepsTheLaterPreview() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.toggleSelection(c)
        vm.hoverChanged(a, hovering: true)
        vm.hoverChanged(b, hovering: true)
        vm.hoverChanged(a, hovering: false)
        #expect(vm.hoveredPartnerId == b)
        #expect(vm.displayedPartnerId == b)
        #expect(vm.selectedPartnerId == c)
    }

    @Test("A hover alone pins nothing: the panel is gone once the pointer leaves")
    func hoverAlonePinsNothing() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.hoverChanged(a, hovering: true)
        vm.hoverChanged(a, hovering: false)
        #expect(vm.selectedPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }

    @Test("A click that unpins the volume under the pointer closes the panel at once")
    func unpinUnderThePointerClosesThePanel() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.hoverChanged(a, hovering: true)
        vm.toggleSelection(a)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }

    @Test("A click on one volume while another is hovered selects the clicked volume and drops the hover")
    func clickUnderAnotherVolumesHoverSelectsTheClickedVolume() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        // A hover on b whose exit never arrived, then a click on a.
        vm.hoverChanged(b, hovering: true)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == a)
        #expect(vm.hoveredPartnerId == nil)
        #expect(vm.displayedPartnerId == a)
        #expect(!vm.isPreviewingHover)
    }

    @Test("A click that unpins the volume after the pointer re-enters it closes the panel at once")
    func unpinAfterReenteringThePinnedVolumeClosesThePanel() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.toggleSelection(a)
        // Off the node and back on: the hover is live again when the unpinning click lands.
        vm.hoverChanged(a, hovering: false)
        vm.hoverChanged(a, hovering: true)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == nil)
        #expect(vm.hoveredPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }

    @Test("The panel is a hover preview only while it shows a hovered volume that is not the pinned one")
    func previewFlagFollowsEachConjunct() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        // Nothing hovered: the pinned panel is the real one.
        vm.toggleSelection(a)
        #expect(!vm.isPreviewingHover)
        // Hovering the pinned volume itself shows what is pinned: not a preview.
        vm.hoverChanged(a, hovering: true)
        #expect(!vm.isPreviewingHover)
        // Hovering another volume while one is pinned: a preview.
        vm.hoverChanged(b, hovering: true)
        #expect(vm.isPreviewingHover)
        // Hovering with nothing pinned: a preview.
        let bare = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        bare.hoverChanged(b, hovering: true)
        #expect(bare.isPreviewingHover)
    }

    @Test("A reload drops the hover, whose volume may be gone")
    func loadDropsTheHover() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSVolumeHover-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL,
                                 volumesDirectory: volDir, concurrencyLimit: 1)
        let store = try CrossReferenceStore(databaseURL: dbURL)

        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v01")
        vm.hoverChanged(a, hovering: true)
        await vm.load(from: store, naming: { _ in nil })
        #expect(vm.error == nil)
        #expect(vm.hoveredPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }
}

// MARK: - VolumeConnectionGraphRecentreTests (#1500, #1471)

/// The volume graph after Explore connections and Back, and the Mac window that titles it (#1500,
/// #1471), driven through the real view model over a real store.
///
/// **#1500.** The Mac Cross-Reference Graph window titled its Volume Connections stage with the
/// volume the stage OPENED on, while the graph's own Explore connections
/// (`recenterOn(volumeId:from:)`) and Back (`navigateBack(from:)`) moved the view model's
/// `centralVolumeId` — the view's private `@State`, out of the window's reach — so after an Explore
/// the title named volume A over volume B's discs and figures. The window now keeps the view model
/// in its stage and titles the stage through ``VolumeConnectionGraphViewModel/centreTitle(in:)``.
/// `exploreAndBackMoveTheTitleAndOpenWithAnEmptyPanel` drives two Explores and two Backs and reads
/// the title after each; `aCentreTheManifestDoesNotListIsTitledByItsName` is the lookup's fallback.
///
/// **#1471.** After Explore connections or Back the panel showed a partner no click had chosen —
/// the last-sorted one — and no click on empty canvas closed it. The view model already dropped the
/// pin and the hover on every reload; the first fixture pins that it still does — the first Explore
/// over a pin and a lingering hover both, the second over a pin, the first Back over a hover and the
/// second over a pin — since the fault was never here: each node hit area wrote its
/// `.onHover` after `.position(pos)`, so its hover region was the whole canvas and the rebuilt hit
/// areas re-reported a hover at once
/// (`CodingStandardsAuditTests.pointerModifiersPrecedeTheirPosition` is that half). The
/// empty-canvas click is new: ``VolumeConnectionGraphViewModel/clearSelection()``, one fixture per
/// state it drops.
///
/// `theWindowTitlesTheStageFromTheGraphsCentre` reads the window and the graph view themselves,
/// with comments and strings masked, because the window is `#if os(macOS)` and the unit tests run
/// on iOS: the stage holds the view model, the title reads its centre, the graph view is handed
/// that model and keyed on it, both ways onto the stage — the mode choice and the Corpus Browser's
/// `pendingVolumeGraph` hand-off — make a fresh one, and the Mac canvas's empty space takes the
/// clearing click, being a clear view given a content shape and nothing that turns its hits off.
/// Every fixture here reads source or drives models, so each fails the same way on
/// any destination, iPhone or iPad; that the Mac title bar and panel redraw is the owner's by-eye
/// check.
///
/// Version history:
///   1.0 — 2026-09-26: #1500, #1471
///   1.1 — 2026-09-26: review round 1 — the empty canvas must be hit-testable, not only call
///          `clearSelection()`
///   1.2 — 2026-10-01: #1517 — the empty canvas is laid on both platforms, as the shared
///          `GraphEmptyCanvas`, and only the Mac's clears on a click
///   1.3 — 2026-12-23 (row L176): each load names the volumes it brings
@MainActor
struct VolumeConnectionGraphRecentreTests {

    /// The volume the graph opens on.
    private let opening = "frus1961-63v05"
    /// A partner of the opening volume, explored first.
    private let explored = "frus1961-63v14"
    /// A partner of `explored` only, explored second.
    private let further = "frus1961-63v07"
    /// The partner that sorts last in both the opening and the explored graph — #1471's
    /// `frus1961-63v25`, the volume the panel showed unasked.
    private let lastSorted = "frus1961-63v25"

    /// A manifest entry titled "Title <volumeId>".
    private func entry(_ volumeId: String) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: volumeId, filename: "\(volumeId).xml", subseries: "1961-63",
            title: "Title \(volumeId)",
            dateRange: DateRange(earliest: nil, latest: nil),
            publicationDate: "2000", status: .published,
            editors: [], generalEditor: nil,
            sizeBytes: 0, tags: []
        )
    }

    /// The four fixture volumes' manifest entries.
    private var entries: [VolumeManifestEntry] {
        [opening, explored, further, lastSorted].map(entry)
    }

    /// The catalogue's answer for a volume, as the view hands it to a load.
    private func catalogued(_ volumeId: String) -> VolumeManifestEntry? {
        entries.first { $0.volumeId == volumeId }
    }

    /// A store whose cross-references give the opening volume the partners `explored` and
    /// `lastSorted`, `explored` the partners `opening`, `further` and `lastSorted`, and `further`
    /// the partner `explored` — so each Explore and Back below lands on a graph with partners.
    private func makeStore() throws -> (dir: URL, store: CrossReferenceStore) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSVolumeRecentre-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL,
                                 volumesDirectory: volDir, concurrencyLimit: 1)

        var db: OpaquePointer?
        try #require(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK,
                     "fixture: cannot open \(dbURL.path)")
        defer { sqlite3_close_v2(db) }
        let edges: [(source: String, target: String, count: Int)] = [
            (opening, explored, 3), (explored, opening, 1), (lastSorted, opening, 2),
            (lastSorted, explored, 1), (explored, further, 1), (further, explored, 1),
        ]
        var document = 0
        for edge in edges {
            for _ in 0..<edge.count {
                document += 1
                let sql = """
                    INSERT INTO cross_references
                        (source_volume_id, source_document_id, target_volume_id, target_document_id)
                    VALUES ('\(edge.source)', 'd\(document)', '\(edge.target)', 'd\(document + 1000)')
                    """
                try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK,
                             "fixture: \(String(cString: sqlite3_errmsg(db)))")
            }
        }
        return (dir, try CrossReferenceStore(databaseURL: dbURL))
    }

    @Test("Explore connections and Back move the title to the graph's centre, and each opens with nothing in the panel")
    func exploreAndBackMoveTheTitleAndOpenWithAnEmptyPanel() async throws {
        let (dir, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let graph = VolumeConnectionGraphViewModel(centralVolumeId: opening)
        await graph.load(from: store, naming: catalogued)
        try #require(graph.error == nil && graph.partnerVolumeIds == [explored, lastSorted],
                     "fixture: \(graph.error ?? "no error"), partners \(graph.partnerVolumeIds)")
        #expect(graph.name(of: further) == further, "a volume the graph doesn't reach was named")
        #expect(graph.centreTitle(in: entries) == "Title \(opening)")

        // The reader clicks the explored volume, and a hover lingers on the last-sorted one.
        graph.toggleSelection(explored)
        graph.hoverChanged(lastSorted, hovering: true)
        // Explore connections, in the panel.
        await graph.recenterOn(volumeId: explored, from: store, naming: catalogued)
        #expect(graph.allVolumeIds.allSatisfy { graph.name(of: $0) == ReaderCopy.volumeName($0, entry: entry($0)) },
                "the new graph's volumes read \(graph.allVolumeIds.map(graph.name(of:)))")
        #expect(graph.partnerVolumeIds == [opening, further, lastSorted], "fixture: the graph did not re-centre")
        #expect(graph.centreTitle(in: entries) == "Title \(explored)",
                "after Explore connections the title reads \(graph.centreTitle(in: entries)), the graph is on \(graph.centralVolumeId)")
        #expect(graph.selectedPartnerId == nil && graph.hoveredPartnerId == nil,
                "Explore connections opened with \(graph.displayedPartnerId ?? "nothing") in the panel")

        // A second Explore goes one further.
        graph.toggleSelection(further)
        await graph.recenterOn(volumeId: further, from: store, naming: catalogued)
        #expect(graph.centreTitle(in: entries) == "Title \(further)",
                "after a second Explore the title reads \(graph.centreTitle(in: entries)), the graph is on \(graph.centralVolumeId)")
        #expect(graph.displayedPartnerId == nil)

        // Back, twice — each over a pin or a hover.
        graph.hoverChanged(explored, hovering: true)
        await graph.navigateBack(from: store, naming: catalogued)
        #expect(graph.centreTitle(in: entries) == "Title \(explored)",
                "after Back the title reads \(graph.centreTitle(in: entries)), the graph is on \(graph.centralVolumeId)")
        #expect(graph.selectedPartnerId == nil && graph.hoveredPartnerId == nil,
                "Back opened with \(graph.displayedPartnerId ?? "nothing") in the panel")
        graph.toggleSelection(lastSorted)
        await graph.navigateBack(from: store, naming: catalogued)
        #expect(graph.centreTitle(in: entries) == "Title \(opening)",
                "after the second Back the title reads \(graph.centreTitle(in: entries)), the graph is on \(graph.centralVolumeId)")
        #expect(graph.selectedPartnerId == nil && graph.hoveredPartnerId == nil,
                "the second Back opened with \(graph.displayedPartnerId ?? "nothing") in the panel")
        #expect(!graph.canNavigateBack)
        #expect(!graph.isPreviewingHover)
    }

    @Test("A centre the manifest does not list is titled by its name (#2439)")
    func aCentreTheManifestDoesNotListIsTitledByItsName() async throws {
        let (dir, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let graph = VolumeConnectionGraphViewModel(centralVolumeId: opening)
        await graph.load(from: store, naming: catalogued)
        await graph.recenterOn(volumeId: explored, from: store, naming: catalogued)
        let withoutTheCentre = entries.filter { $0.volumeId != explored }
        #expect(graph.centreTitle(in: withoutTheCentre) == "FRUS, 1961–1963, vol. XIV",
                "a centre with no manifest entry is titled \(graph.centreTitle(in: withoutTheCentre))")
    }

    @Test("A click on empty canvas unpins the pinned volume, closing the panel")
    func anEmptyCanvasClickUnpins() throws {
        let graph = VolumeConnectionGraphViewModel(centralVolumeId: opening)
        graph.toggleSelection(explored)
        try #require(graph.displayedPartnerId == explored, "fixture: the click did not pin the volume")
        graph.clearSelection()
        #expect(graph.selectedPartnerId == nil)
        #expect(graph.displayedPartnerId == nil)
    }

    @Test("A click on empty canvas drops a hover preview, closing the panel")
    func anEmptyCanvasClickDropsAHoverPreview() {
        let graph = VolumeConnectionGraphViewModel(centralVolumeId: opening)
        graph.hoverChanged(lastSorted, hovering: true)
        graph.clearSelection()
        #expect(graph.hoveredPartnerId == nil)
        #expect(graph.displayedPartnerId == nil)
        #expect(!graph.isPreviewingHover)
    }

    // MARK: - The window's wiring, read from source

    @Test("The Mac window titles the volume graph from its view model's centre, which its stage holds")
    func theWindowTitlesTheStageFromTheGraphsCentre() throws {
        let window = try Self.source("FRUSExplorer/CrossReference/CrossReferenceGraphWindowView.swift")
        let windowCode = String(decoding: CodingStandardsAuditTests.maskedCode(window), as: UTF8.self)

        // The stage holds the graph's view model, and only one function makes one.
        let stages = try Self.body("private enum PickerStage {", in: window)
        #expect(Self.count("case volumeGraph(VolumeConnectionGraphViewModel)", in: stages) == 1,
                "PickerStage's volume-graph case does not hold the view model")
        let maker = try Self.body("private func volumeGraphStage(_ volumeId: String) -> PickerStage {", in: window)
        #expect(Self.count(".volumeGraph(VolumeConnectionGraphViewModel(centralVolumeId: volumeId))", in: maker) == 1,
                "volumeGraphStage does not make a fresh view model on the volume it is given")
        #expect(Self.count("VolumeConnectionGraphViewModel(", in: windowCode) == 1,
                "the window makes a view model outside volumeGraphStage")

        // Both ways onto the stage make a fresh graph: the mode choice and the Corpus Browser's
        // hand-off, which on `v2` left a window already showing a volume graph on its old volume.
        let handOff = try Self.body("private func consumePendingVolumeGraph() {", in: window)
        #expect(Self.count("stage = volumeGraphStage(volumeId)", in: handOff) == 1,
                "the pendingVolumeGraph hand-off does not open a fresh volume graph")
        let modeChoice = try Self.body("private func modeChoiceView(volumeId: String) -> some View {", in: window)
        #expect(Self.count("stage = volumeGraphStage(volumeId)", in: modeChoice) == 1,
                "the mode choice does not open a fresh volume graph")
        #expect(Self.count("stage = .volumeGraph(", in: windowCode) == 0,
                "the window sets the volume-graph stage without volumeGraphStage")

        // The title reads the graph's centre, which Explore connections and Back move.
        let content = try Self.body("private var pickerContent: some View {", in: window)
        #expect(Self.count(".navigationTitle(pickerNavigationTitle)", in: content) == 1,
                "the picker is not titled by pickerNavigationTitle")
        let title = try Self.body("private var pickerNavigationTitle: String {", in: window)
        #expect(try Self.matches(#"case\s+\.volumeGraph\(let\s+graph\):\s*return\s+graph\.centreTitle\(in:\s*allEntries\)"#,
                                 in: title) == 1,
                "the volume-graph stage's title does not read graph.centreTitle(in: allEntries)")

        // The graph view draws that same view model, and a new one is a new view whose load runs.
        let stageView = try Self.body("private var pickerStageView: some View {", in: window)
        #expect(try Self.matches(#"case\s+\.volumeGraph\(let\s+graph\):\s*if\s+appState\.crossReferenceStore\s*!=\s*nil\s*\{\s*VolumeConnectionGraphView\(vm:\s*graph\)\s*\.id\(ObjectIdentifier\(graph\)\)"#,
                                 in: stageView) == 1,
                "the volume-graph stage does not draw VolumeConnectionGraphView(vm: graph) keyed .id(ObjectIdentifier(graph))")
        #expect(Self.count("VolumeConnectionGraphView(volumeId:", in: windowCode) == 0,
                "the window makes a graph view with a view model of its own, which its title cannot read")

        // The graph view keeps the model it is handed, and on the Mac its empty canvas clears.
        let view = try Self.source("FRUSExplorer/CrossReference/VolumeConnectionGraphView.swift")
        let handedIn = try Self.body("init(vm: VolumeConnectionGraphViewModel) {", in: view)
        #expect(Self.count("_vm = State(initialValue: vm)", in: handedIn) == 1,
                "init(vm:) does not keep the view model it is handed")
        let emptyCanvas = try Self.body("private var emptyCanvas: some View {", in: view)
        // A clear view takes no hits without a content shape, and `graphCanvas` takes none at all,
        // so the click, drag and double-click reach empty canvas only through a clear view given a
        // content shape, with nothing turning its hits off (review round 1). Since #1517 that view
        // is the graphs' shared `GraphEmptyCanvas` (`CodingStandardsAuditTests` pins its body), on
        // both platforms; the click that clears is the Mac's alone, so a tap on an iPhone or iPad
        // clears nothing, as in the document graph (the owner's decision D8).
        #expect(try Self.matches(#"GraphEmptyCanvas\(\)\s*#if\s+os\(macOS\)\s*\.onTapGesture\s*\{\s*vm\.clearSelection\(\)\s*\}\s*#endif"#,
                                 in: emptyCanvas) == 1,
                "the empty canvas is not GraphEmptyCanvas() with a Mac-only .onTapGesture { vm.clearSelection() }")
        #expect(Self.count("allowsHitTesting", in: emptyCanvas) == 0,
                "the empty canvas turns its hits off, so no click, drag or double-click reaches it")
        let graphContent = try Self.body("private var graphContent: some View {", in: view)
        // After the pan offset, so the empty canvas stays under the window however far the graph
        // is panned; before the gestures, so a drag or double-click on it still pans or resets; and
        // on both platforms (#1517).
        #expect(try Self.matches(#"\.offset\(vm\.panOffset\)\s*\.background\s*\{\s*emptyCanvas\s*\}\s*\.gesture\(magnificationGesture\)"#,
                                 in: graphContent) == 1,
                "the canvas does not lay emptyCanvas behind the graph on both platforms, between .offset and the gestures")
    }

    // MARK: - Source reading

    /// The file at `relativePath` under the repository root.
    private static func source(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
    }

    /// The masked body of the one declaration in `source` whose header is `header`.
    private static func body(_ header: String, in source: String) throws -> String {
        try #require(CodingStandardsAuditTests.maskedDeclarationBody(header, in: source),
                     "`\(header)` is not declared exactly once")
    }

    /// How many times `needle` occurs in `haystack`.
    private static func count(_ needle: String, in haystack: String) -> Int {
        haystack.ranges(of: needle).count
    }

    /// How many times the regular expression `pattern` matches `text`.
    private static func matches(_ pattern: String, in text: String) throws -> Int {
        try NSRegularExpression(pattern: pattern)
            .numberOfMatches(in: text, range: NSRange(text.startIndex..., in: text))
    }
}

// MARK: - VolumeConnectionLabelTests (#1384)

/// The volume connection graph's side of #1384. It drew each label as the volume id's first ten
/// characters, unmarked and unplaced — the co-mention graph's two defects — and now draws through
/// the same `GraphNodeLabels` rules, whose own fixtures are `GraphNodeLabelTests`.
///
/// Version history:
///   1.0 — 2026-09-24: #1384
///   1.1 — 2026-09-24: #1384 review — the laid-out graphs hold the central label to the disc rule
///          and pin their counts
///   1.2 — 2026-09-24: #1384 review round 2 — by the owner's decision the central label is always
///          placed, on the one plate, which no partner label overlaps
///   1.3 — 2026-10-01: #1434 — an animated layout labels only the central volume until its last
///          pass (`GraphLayoutFrames`), and a layout settled at once never holds the labels back
///   1.4 — 2026-12-23 (row L176, the owner's answer 838): the labels are volumes' names, on one line or two, and stay
///          inside the canvas; the laid-out graphs hold volumes of the catalogue, with their names
@MainActor
struct VolumeConnectionLabelTests {

    /// The bundled catalogue.
    private static func catalogue() throws -> [VolumeManifestEntry] {
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        try #require(entries.count > 500, "read \(entries.count) manifest entries")
        return entries
    }

    /// Row L176. The label was the id, and the canvas has room for a name: 33 of the 553 take a second line, and none is
    /// cut, so no two volumes in a graph read alike.
    @Test("Every volume of the catalogue is labelled with its whole name, on two lines at most, and no two alike")
    func everyVolumeIsLabelledWithItsWholeName() throws {
        let entries = try Self.catalogue()
        let central = try #require(entries.first).volumeId
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: central)
        vm.outboundEdges = entries.dropFirst().map {
            VolumeConnectionEdge(sourceVolumeId: central, targetVolumeId: $0.volumeId, count: 1)
        }
        let byId = Dictionary(uniqueKeysWithValues: entries.map { ($0.volumeId, $0) })
        vm.nameVolumes(from: { byId[$0] })
        var labels: Set<String> = []
        for entry in entries {
            let name = ReaderCopy.volumeName(entry.volumeId, entry: entry)
            #expect(vm.name(of: entry.volumeId) == name)
            let lines = vm.labelLines(for: entry.volumeId)
            #expect(lines.count <= 2 && lines.allSatisfy { $0.count <= VolumeConnectionGraphViewModel.labelLimit }, "\(lines)")
            #expect("FRUS, " + lines.joined(separator: " ") == name, "\(lines) for \(name)")
            labels.insert(lines.joined(separator: " "))
        }
        #expect(labels.count == entries.count)
        #expect(entries.count { vm.labelLines(for: $0.volumeId).count == 2 } == 33)
        #expect(vm.labelLines(for: "frus1943v01") == ["1943, vol. I"])
        #expect(vm.labelLines(for: "frus1969-76v38p1") == ["1969–1976, vol. XXXVIII, pt. 1"])
        // After a comma where both lines then fit, and anywhere else where they wouldn't.
        #expect(vm.labelLines(for: "frus1919Parisv08") == ["The Paris Peace Conference,", "1919, vol. VIII"])
        #expect(vm.labelLines(for: "frus1945Berlinv02")
                == ["The Conference of Berlin (The", "Potsdam Conference), 1945, vol. II"])
    }

    @Test("A volume the catalogue doesn't list is labelled by the name in its id (#2439), and one whose id has none by its id, cut and marked where it's longer than a line")
    func aVolumeTheCatalogueDoesNotListIsLabelledByItsName() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "mine")
        let long = "frus1969-76v99-longer-than-any-id-of-the-series"
        vm.outboundEdges = [long, "frus1981-88v12"].map { VolumeConnectionEdge(sourceVolumeId: "mine", targetVolumeId: $0, count: 1) }
        vm.nameVolumes(from: { _ in nil })
        #expect(vm.name(of: "frus1981-88v12") == "FRUS, 1981–1988, vol. XII")
        #expect(vm.labelLines(for: "frus1981-88v12") == ["1981–1988, vol. XII"])
        #expect(vm.name(of: "mine") == "mine")
        #expect(vm.labelLines(for: "mine") == ["mine"])
        let drawn = vm.labelLines(for: long)
        #expect(drawn.count == 1)
        #expect(drawn[0].hasSuffix("…"))
        #expect(drawn[0].count == VolumeConnectionGraphViewModel.labelLimit)
    }

    @Test("The panel says how often each volume cites the other, by name and with its count grouped")
    func thePanelCountsReferencesByName() {
        let volume = "FRUS, 1943, vol. I"
        #expect(VolumeConnectionGraphView.referencesTo(volume, count: 1) == "1 reference to FRUS, 1943, vol. I")
        #expect(VolumeConnectionGraphView.referencesTo(volume, count: 124) == "124 references to FRUS, 1943, vol. I")
        #expect(VolumeConnectionGraphView.referencesFrom(volume, count: 1) == "1 reference from FRUS, 1943, vol. I")
        #expect(VolumeConnectionGraphView.referencesFrom(volume, count: 1_204)
                == "\(1_204.formatted()) references from FRUS, 1943, vol. I")
    }

    @Test("Labels are ranked: the central volume, the displayed partner, then partners by references")
    func labelsAreRankedCentralDisplayedThenReferences() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "frus1961-63v05")
        // v01: 3 in + 4 out = 7; v02: 9 in; v03: 2 out; v04: 9 out, tied with v02 and after it by id.
        vm.inboundEdges = [
            VolumeConnectionEdge(sourceVolumeId: "frus1961-63v01", targetVolumeId: "frus1961-63v05", count: 3),
            VolumeConnectionEdge(sourceVolumeId: "frus1961-63v02", targetVolumeId: "frus1961-63v05", count: 9),
        ]
        vm.outboundEdges = [
            VolumeConnectionEdge(sourceVolumeId: "frus1961-63v05", targetVolumeId: "frus1961-63v01", count: 4),
            VolumeConnectionEdge(sourceVolumeId: "frus1961-63v05", targetVolumeId: "frus1961-63v03", count: 2),
            VolumeConnectionEdge(sourceVolumeId: "frus1961-63v05", targetVolumeId: "frus1961-63v04", count: 9),
        ]
        #expect(vm.labelPriority == ["frus1961-63v05", "frus1961-63v02", "frus1961-63v04",
                                     "frus1961-63v01", "frus1961-63v03"])
        vm.toggleSelection("frus1961-63v03")
        #expect(vm.labelPriority == ["frus1961-63v05", "frus1961-63v03", "frus1961-63v02",
                                     "frus1961-63v04", "frus1961-63v01"])
        vm.hoverChanged("frus1961-63v01", hovering: true)
        #expect(vm.labelPriority == ["frus1961-63v05", "frus1961-63v01", "frus1961-63v02",
                                     "frus1961-63v04", "frus1961-63v03"])
    }

    @Test("A node with no position or no measured size asks for no label")
    func aNodeWithNoPositionOrSizeAsksForNoLabel() {
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: "c")
        vm.inboundEdges = [VolumeConnectionEdge(sourceVolumeId: "a", targetVolumeId: "c", count: 2),
                           VolumeConnectionEdge(sourceVolumeId: "b", targetVolumeId: "c", count: 1)]
        vm.nodePositions = ["c": CGPoint(x: 200, y: 200), "a": CGPoint(x: 300, y: 200)]
        let size = CGSize(width: 40, height: 10)
        // "b" has a size and no position.
        #expect(vm.labelRequests(sizes: ["a": size, "b": size, "c": size]).map(\.id) == ["c", "a"])
        // "a" has a position and no size.
        #expect(vm.labelRequests(sizes: ["b": size, "c": size]).map(\.id) == ["c"])
        // Each request carries the radius the canvas draws the disc at.
        #expect(vm.labelRequests(sizes: ["a": size, "c": size]).map(\.radius)
                == [VolumeConnectionGraphViewModel.centralRadius, 18])
        vm.toggleSelection("a")
        #expect(vm.labelRequests(sizes: ["a": size, "c": size]).map(\.radius)
                == [VolumeConnectionGraphViewModel.centralRadius, 22])
    }

    /// One laid-out case: a canvas and how many of the 49 labels fit on it.
    struct LayoutCase: CustomTestStringConvertible, Sendable {
        /// The canvas.
        let canvas: CGSize
        /// Labels placed there, the central volume's counted.
        let placed: Int
        /// The case name Swift Testing shows.
        var testDescription: String { "\(Int(canvas.width)) × \(Int(canvas.height)) places \(placed)" }
    }

    @Test("Over a layout the graph produces, the central volume is labelled on its plate, and no partner label touches a label, the plate or a disc",
          arguments: [LayoutCase(canvas: CGSize(width: 700, height: 520), placed: 24),
                      LayoutCase(canvas: CGSize(width: 360, height: 420), placed: 7)])
    func aLaidOutGraphPlacesClearLabels(_ layoutCase: LayoutCase) throws {
        let vm = try fortyNinePartnerGraph()
        let central = vm.centralVolumeId
        // Reduce Motion settles the layout synchronously through the same `runPhysics` the view runs.
        vm.onCanvasSizeChanged(layoutCase.canvas, reduceMotion: true)
        #expect(vm.nodePositions.count == 49)
        #expect(Set(vm.nodePositions.values.map { "\($0)" }).count == 49, "a volume lies exactly under another")

        let requests = vm.labelRequests(sizes: labelSizes(vm))
        let canvas = CGRect(origin: .zero, size: layoutCase.canvas)
        let placed = GraphNodeLabels.place(requests, within: canvas)
        #expect(placed.values.allSatisfy { $0.minX >= canvas.minX && $0.maxX <= canvas.maxX },
                "a label runs off the canvas's side: \(placed.filter { $0.value.minX < canvas.minX || $0.value.maxX > canvas.maxX })")

        #expect(requests.count == 49)
        // Measured: in both layouts the central label keeps clear of every partner's disc. It is
        // placed whatever lies under it (the owner's decision), on the one plate, which no partner
        // label overlaps.
        let centralRect = GraphNodeLabels.labelRect(for: requests[0])
        let under = GraphNodeLabelTests.discsUnder(centralRect, of: central, requests: requests)
        #expect(under.isEmpty, "a partner's disc now lies under the central label: \(under)")
        #expect(placed[central] == centralRect)
        #expect(GraphNodeLabels.plate(for: requests, placed: placed)
                == GraphNodeLabels.plateRect(behind: centralRect))
        let overlaps = GraphNodeLabelTests.plateOverlaps(placed: placed, requests: requests)
        #expect(overlaps.isEmpty, "\(overlaps)")
        // Pinned, so the counts cannot drift unnoticed; the sizes are `estimatedSize`'s, not a font's. On the narrow canvas
        // it was 17 until row L190, because 28 of the 48 partners lay exactly under others, whose names had the room: now each
        // stands by itself (#2436), and 7 names fit. The wide canvas's 24 stands, since no two of its circles touched.
        #expect(placed.count == layoutCase.placed, "placed \(placed.count) of \(requests.count)")
        let violations = GraphNodeLabelTests.clearanceViolations(placed: placed, requests: requests)
        #expect(violations.isEmpty, "\(violations.count) violation(s): \(violations.prefix(5))")
    }

    /// A view model over the 49-node graph the laid-out cases hold, not yet laid out: forty-eight partners of one
    /// Nixon–Ford volume, half citing it and half cited by it. They're the first forty-eight others of 1969–1976 in the
    /// catalogue, by id, so that the labels are the names the app draws.
    private func fortyNinePartnerGraph() throws -> VolumeConnectionGraphViewModel {
        let entries = try Self.catalogue()
        let central = "frus1969-76v17"
        let vm = VolumeConnectionGraphViewModel(centralVolumeId: central)
        let partners = Array(entries.map(\.volumeId).filter { $0.hasPrefix("frus1969-76") && $0 != central }.sorted().prefix(48))
        try #require(partners.count == 48)
        vm.inboundEdges = partners.prefix(24).enumerated().map {
            VolumeConnectionEdge(sourceVolumeId: $0.element, targetVolumeId: central, count: 48 - $0.offset)
        }
        vm.outboundEdges = partners.suffix(24).enumerated().map {
            VolumeConnectionEdge(sourceVolumeId: central, targetVolumeId: $0.element, count: 24 - $0.offset)
        }
        let byId = Dictionary(uniqueKeysWithValues: entries.map { ($0.volumeId, $0) })
        vm.nameVolumes(from: { byId[$0] })
        return vm
    }

    /// Each label's size as the canvas measures it, by `estimatedSize` rather than a font: its longer line across, and
    /// its lines one under the other.
    private func labelSizes(_ vm: VolumeConnectionGraphViewModel) -> [String: CGSize] {
        Dictionary(uniqueKeysWithValues: vm.allVolumeIds.map { id in
            let lines = vm.labelLines(for: id).map {
                GraphNodeLabelTests.estimatedSize($0, fontSize: id == vm.centralVolumeId ? 9 : 8)
            }
            return (id, CGSize(width: lines.map(\.width).max() ?? 0, height: lines.map(\.height).reduce(0, +)))
        })
    }

    @Test("While the layout animates only the central volume is labelled; its last pass places the settled labels (#1434)")
    func anAnimatedLayoutLabelsOnlyTheCentreUntilItSettles() async throws {
        let vm = try fortyNinePartnerGraph()
        let central = vm.centralVolumeId
        let sizes = labelSizes(vm)
        // What the canvas places on a frame drawn now: its own call, with the flag it reads.
        func drawn() -> [String: CGRect] {
            GraphNodeLabels.place(vm.labelRequests(sizes: sizes), settling: vm.isLayoutSettling)
        }

        // Reduce Motion off and 49 nodes: the layout animates, as it does after a load, an Explore
        // connections, a Back or a resize.
        vm.onCanvasSizeChanged(CGSize(width: 700, height: 520), reduceMotion: false)
        let tracked = try await GraphLayoutFrames.track(settling: { vm.isLayoutSettling },
                                                        positions: { vm.nodePositions },
                                                        drawn: { Set(drawn().keys) })
        #expect(tracked.framesWhileSettling >= 3,
                "saw \(tracked.framesWhileSettling) layout pass(es) while settling: the sample missed the animation")
        #expect(tracked.labelsWhileSettling == [[central]], "labelled while settling: \(tracked.labelsWhileSettling)")
        #expect(tracked.movedAfterSettling == false, "the layout kept moving after it said it had settled")
        let settled = drawn()
        #expect(settled == GraphNodeLabels.place(vm.labelRequests(sizes: sizes)))
        #expect(settled.count > 1, "only \(settled.count) label(s) placed on the settled layout")
    }

    @Test("A layout settled at once never holds the labels back, and it ends an animated one (#1434)")
    func aLayoutSettledAtOnceIsNeverSettling() async throws {
        let vm = try fortyNinePartnerGraph()
        vm.onCanvasSizeChanged(CGSize(width: 700, height: 520), reduceMotion: true)
        #expect(!vm.isLayoutSettling)
        vm.onCanvasSizeChanged(CGSize(width: 640, height: 480), reduceMotion: false)
        #expect(vm.isLayoutSettling)
        vm.onCanvasSizeChanged(CGSize(width: 700, height: 520), reduceMotion: true)
        #expect(!vm.isLayoutSettling)
        let resting = vm.nodePositions
        try await Task.sleep(for: .milliseconds(400))
        #expect(!vm.isLayoutSettling)
        #expect(vm.nodePositions == resting, "the cancelled layout went on publishing")
    }
}

// MARK: - The info popover's gestures (#1481)

/// #1481 (lane WB): iPhone and iPad read the graph's "Navigating the graph" in touch gestures. One
/// shared key used to tell them to click and right-click. This reads what the iOS host's popover
/// is given; `CodingStandardsAuditTests.macClickVariantsStayOffIOS` holds the Mac branch apart, and
/// `CodingStandardsAuditTests.iOSTextNeverSaysClick` holds every other iOS string to the same rule.
///
/// Version history:
///   1.0 — 2026-09-30: #1481
///   1.1 — 2026-09-30: #1481 review, round 1 — the touch text taps and says no click at all, and
///         does not promise the main window its long-press menu does not open
///   1.2 — 2026-10-01: #1481 (lane GRAPH, the owner's decision D9) — the long-press menu's open item
///         reads "View Document" on iOS; `CodingStandardsAuditTests.macClickVariantsStayOffIOS`
///         holds the Mac's "Open in Main Window" apart
///   1.3 — 2026-12-23 (row L176, the owner's answer 838): the paragraph on Depth, in the control's own words
///   1.4 — 2026-12-29 (row L190): and on the groups
@Suite("Cross-reference graph — interaction help")
struct CrossReferenceGraphHelpTests {

    /// The paragraph said "1°", "2°" and "3°" beside a control whose choices are hops, and told an iPhone's reader to
    /// resize a window. Since row L190 it ends with the groups a deep graph is drawn in (the owner's answer 1014).
    @Test("The help explains Depth in the control's words, and the groups; and only a window's reader is told to resize it")
    @MainActor
    func helpExplainsDepthInTheControlsWords() {
        let hops = "1 hop shows only direct references to and from the central document. 2 hops adds the neighbors of those documents. 3 hops extends one hop further."
        let groups = "Where there isn’t room for every document, the graph draws them in groups: by volume, by their volumes’ years, or, on the timeline, by date. Select a group to open it."
        #expect(CrossReferenceGraphView.depthHelp(resizesWindow: false) == "\(hops) \(groups)")
        #expect(CrossReferenceGraphView.depthHelp(resizesWindow: true)
                == "\(hops) Resize the window to see denser graphs more clearly. \(groups)")
    }

    @Test("On iOS the graph's help says tap, long-press and pinch, and never click (#1481)")
    @MainActor
    func helpNamesTouchGestures() {
        let help = CrossReferenceGraphView.interactHelp
        #expect(help.hasPrefix("Tap a node to see its details."), "\(help)")
        #expect(help.contains("Long-press to recenter"), "\(help)")
        #expect(help.contains("pinch-to-zoom"), "\(help)")
        #expect(help.range(of: "click", options: .caseInsensitive) == nil,
                "the touch text names a Mac gesture: \(help)")
        // On iOS the long-press menu's open item pushes the document inside the graph's own stack
        // (`nodeContextMenuItems`), so the help may not promise the main window.
        #expect(!help.contains("main window"), "the touch text promises a window it does not open: \(help)")
    }

    @Test("On iOS the node menu's open item names what it does, as the info panel's button does (#1481)")
    @MainActor
    func theOpenItemNamesWhatItDoes() {
        // The item pushes the document inside the graph's own navigation stack, as the info panel's
        // "View Document" button does; it used to read "Open in Main Window", which the Mac's does.
        let name = CrossReferenceGraphView.openDocumentActionName
        #expect(name == "View Document", "\(name)")
        #expect(name.range(of: "window", options: .caseInsensitive) == nil,
                "the iOS item promises a window it does not open: \(name)")
        // The help that names the menu ("…or open it") still describes it.
        #expect(CrossReferenceGraphView.interactHelp.contains("or open it"))
    }
}

// MARK: - The network at three hops (#1764)

/// The graph the cross-reference canvas laid out at three hops from `frus1952-54v02p1` d16, as its
/// topology: the display nodes and edges `CrossReferenceGraphViewModel.loadGraph()` built over S1's
/// full index (553 volumes, index version 71, 2026-10-21), the library the iPad capture of #1764 was
/// taken from, read on 2026-11-01 at `3cc517fa`.
///
/// `kinds` has one character per node in build order — `c` the central document, `i` inbound, `o`
/// outbound, `e` three hops out, `u` an archival unit, `k` a central-file class — and `edges` one
/// `source-target` pair of indexes per display edge. `connectionCounts` are the corpus-wide counts
/// that size each disc. Node 7 is the outbound page node `frus1948v01p2/pg_507`. The archival units
/// and classes come last, grouped by citing document in key order, as `rebuildDisplay()` appends them
/// since #1764; two launches over the same index built the same graph in two orders of those groups.
@MainActor
enum D16ThreeHopFixture {
    static let kinds =
        "ciiiiiiooooeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee" +
        "eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeuuuuuuuuukkuuuuuuk" +
        "uuuuuuuuuuuuuuuuuuuuuuuuuuuukuukkkkuukuuuuuuuuuuuuuuuuuuuuuuuuu"

    static let edges =
        "1-0 2-0 3-0 4-0 5-0 6-0 0-7 0-8 0-1 0-9 0-10 11-7 11-12 13-14 15-16 16-17 16-18 16-15 16-19 " +
        "16-20 16-1 16-21 16-22 19-16 23-24 24-23 24-25 24-26 24-9 27-25 27-28 27-29 27-26 27-30 27-9 " +
        "27-31 27-32 27-33 27-34 27-35 27-36 37-27 38-39 38-9 38-31 38-32 38-40 38-41 38-42 38-43 " +
        "38-44 39-45 39-23 39-24 39-46 39-29 39-27 39-37 39-47 39-38 39-48 39-49 39-26 39-50 39-9 " +
        "39-31 39-32 39-51 39-52 53-54 55-54 56-54 57-54 58-54 59-54 60-54 61-54 62-54 63-54 64-54 " +
        "65-54 66-54 67-54 68-54 69-54 69-70 70-71 70-72 70-69 70-73 70-74 70-75 70-76 77-69 78-70 " +
        "79-70 80-54 81-82 83-82 84-82 85-82 86-82 87-82 88-54 89-54 90-82 14-54 14-77 14-82 14-91 " +
        "14-10 92-93 8-54 8-77 8-82 8-10 1-14 1-94 1-95 1-96 94-1 94-95 2-94 95-1 3-95 4-8 4-1 4-95 " +
        "4-3 5-95 5-4 97-4 6-4 6-98 99-14 99-95 99-4 99-100 100-8 100-95 100-4 100-6 100-99 100-101 " +
        "100-10 101-6 102-103 102-104 102-69 102-91 102-105 102-1 102-106 102-107 108-14 108-100 " +
        "109-4 109-5 109-97 109-100 109-110 111-100 111-109 111-110 110-95 110-4 110-100 110-109 " +
        "110-111 110-112 113-14 113-100 113-110 114-14 114-110 10-54 10-70 10-82 10-115 10-96 116-14 " +
        "117-110 118-110 119-100 93-9 120-93 121-7 121-68 121-69 121-10 121-122 123-93 124-100 96-1 " +
        "96-10 96-122 125-93 126-110 126-96 127-82 128-121 35-14 35-94 35-95 35-100 35-110 35-93 " +
        "129-14 130-14 44-93 131-132 133-132 134-132 132-1 132-107 132-135 132-136 137-7 137-138 " +
        "137-139 137-140 141-137 142-137 143-137 144-100 145-146 146-147 146-1 146-148 146-145 " +
        "146-149 146-146 146-150 151-146 152-146 153-146 154-150 155-115 150-156 150-157 150-1 " +
        "150-158 150-159 160-1 161-115 162-146 163-146 164-146 165-146 17-166 16-167 25-168 27-169 " +
        "27-170 27-171 49-172 49-173 26-174 55-175 56-176 64-177 66-178 68-179 68-180 69-181 70-182 " +
        "86-183 14-184 92-185 30-186 30-187 94-188 4-189 98-190 6-191 99-192 100-193 109-194 111-195 " +
        "9-196 9-197 110-198 110-199 112-200 116-201 120-202 121-203 123-204 126-205 126-206 127-207 " +
        "35-208 129-209 129-210 130-211 135-212 137-213 141-214 140-215 136-216 136-217 143-218 " +
        "148-219 148-220 159-221 146-222 146-223 151-224 153-225 153-226 153-227 155-228 150-229 " +
        "150-230 160-231 36-232 36-233 36-234 36-235 161-236 162-237 162-238 163-239 163-240 163-241 " +
        "164-242 164-243 164-244 165-245 165-246 "

    static let connectionCounts =
        "13 17 3 3 12 4 5 4 8 12 13 2 1 2 17 8 13 68 5 2 58 1 1 8 7 6 9 23 5 10 22 4 4 3 3 70 9 2 12 " +
        "21 2 2 1 2 4 1 9 1 4 16 3 1 2 3 22 2 2 1 8 1 1 5 3 8 11 7 7 4 33 29 12 6 8 6 8 5 1 3 3 2 3 5 " +
        "11 30 22 4 13 2 1 10 1 7 16 10 7 17 6 2 1 5 17 2 8 28 2 3 2 32 2 10 16 5 5 6 3 3 14 1 4 6 2 " +
        "7 3 5 20 8 5 3 2 8 10 2 7 4 6 2 4 7 52 8 9 1 8 2 5 4 17 10 5 3 10 2 1 5 17 1 7 6 4 12 1 1 12 " +
        "8 6 14 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 " +
        "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 "

    /// The canvas of the iPad capture: the iPad Pro 13-inch in landscape with the reference list
    /// open, measured from the corner nodes the clamp held 32 pt from each edge. The graph's 247 circles have 57 pt a side each
    /// here, so the canvas draws it in groups since row L190.
    static let canvas = CGSize(width: 1055, height: 861)

    /// The iPad's canvas with the list closed, where each circle has 65 pt a side and the graph is drawn whole.
    static let wideCanvas = CGSize(width: 1376, height: 860)

    /// The central document's key.
    static let centralKey = "frus1952-54v02p1/d16"

    /// The node id at `index`: the central document's key, or a stand-in.
    static func id(_ index: Int) -> String { index == 0 ? centralKey : "fixture/n\(index)" }

    /// The display nodes, in build order.
    static func nodes() -> [DisplayNode] {
        kinds.enumerated().map { index, code in
            let kind: DisplayNode.Kind
            switch code {
            case "c": kind = .central
            case "i": kind = .inbound
            case "o": kind = .outbound
            case "e": kind = .extended
            case "u": kind = .unit(collectionId: "unit-\(index)", name: "Unit \(index)")
            default:  kind = .centralFileClass(key: "class-\(index)", gloss: nil)
            }
            return DisplayNode(id: id(index), kind: kind, metadata: nil, isDownloaded: true,
                               degree: code == "c" ? 0 : code == "e" ? 3 : 1)
        }
    }

    /// The display edges.
    static func displayEdges() -> [DisplayEdge] {
        edges.split(separator: " ").map { pair in
            let ends = pair.split(separator: "-").compactMap { Int($0) }
            return DisplayEdge(source: id(ends[0]), target: id(ends[1]), referenceType: .footnote, context: nil)
        }
    }

    /// The corpus-wide connection counts, by node id.
    static func counts() -> [String: Int] {
        Dictionary(uniqueKeysWithValues: connectionCounts.split(separator: " ").enumerated().map {
            (id($0.offset), Int($0.element) ?? 0)
        })
    }

    /// The graph's view model with the graph laid out on `canvas`, as Reduce Motion draws it.
    static func viewModel(on canvas: CGSize) -> CrossReferenceGraphViewModel {
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d16", centralVolumeId: "frus1952-54v02p1")
        vm.nodeConnectionCounts = counts()
        vm.displayNodes = nodes()
        vm.displayEdges = displayEdges()
        vm.onCanvasSizeChanged(canvas, reduceMotion: true)
        return vm
    }
}

extension CrossReferenceGraphViewModel {
    /// The pairs of circles that touch, as the canvas draws them.
    var touchingPairs: [String] {
        let circles = displayNodes.compactMap { node in nodePositions[node.id].map { (id: node.id, at: $0, radius: nodeRadius(for: node)) } }
        var pairs: [String] = []
        for i in circles.indices {
            for j in circles.indices where j > i {
                let (a, b) = (circles[i], circles[j])
                if hypot(a.at.x - b.at.x, a.at.y - b.at.y) < a.radius + b.radius { pairs.append("\(a.id) and \(b.id)") }
            }
        }
        return pairs
    }
}

/// What a layout looks like at the canvas's edges: the figures #1764 was measured by.
struct NetworkLayoutCensus: CustomStringConvertible {
    /// Nodes held at an edge of the canvas (inside `layoutPad`).
    let atEdge: Int
    /// Nodes held at a corner: at an edge in both directions.
    let atCorner: Int
    /// Pairs of nodes within half a point of each other: drawn as one.
    let coincidentPairs: Int
    /// Pairs whose 12 pt discs, the smallest the canvas draws, overlap.
    let overlappingPairs: Int
    /// The distance between the closest two nodes.
    let closestPair: CGFloat

    /// Counts `positions` on `canvas`.
    init(_ positions: [String: CGPoint], canvas: CGSize) {
        let pad = CrossReferenceGraphViewModel.layoutPad
        let points = Array(positions.values)
        func onEdge(_ value: CGFloat, _ length: CGFloat) -> Bool {
            abs(value - pad) < 0.5 || abs(value - (length - pad)) < 0.5
        }
        atEdge = points.count { onEdge($0.x, canvas.width) || onEdge($0.y, canvas.height) }
        atCorner = points.count { onEdge($0.x, canvas.width) && onEdge($0.y, canvas.height) }
        var coincident = 0, overlapping = 0
        var closest = CGFloat.infinity
        for i in points.indices {
            for j in points.indices where j > i {
                let d = hypot(points[i].x - points[j].x, points[i].y - points[j].y)
                closest = min(closest, d)
                if d < 0.5 { coincident += 1 }
                if d < 24 { overlapping += 1 }
            }
        }
        coincidentPairs = coincident
        overlappingPairs = overlapping
        closestPair = closest
    }

    var description: String {
        "\(atEdge) at an edge, \(atCorner) in a corner, \(coincidentPairs) coincident pairs, "
            + "\(overlappingPairs) overlapping pairs, closest pair \(closestPair) pt"
    }
}

#endif

@Suite("The cross-reference network at three hops (#1764)")
@MainActor
struct NetworkAtThreeHopsTests {
    #if !SWIFT_PACKAGE // the network layout, the node sizes and the canvas's labels are the app's view model's

    @Test("At three hops from d16 the network leaves no two circles touching and holds none at an edge")
    func theD16NetworkStacksNothing() {
        let canvas = D16ThreeHopFixture.wideCanvas
        let vm = D16ThreeHopFixture.viewModel(on: canvas)
        #expect(vm.grouping == .none && vm.groupsNote == nil, "each circle has 65 pt a side here, so all are drawn")
        let positions = vm.nodePositions
        let census = NetworkLayoutCensus(positions, canvas: canvas)
        print("[#1764] d16 at three hops, 1376 × 860: \(census)")
        #expect(positions.count == 247)
        // Before #1764, 189 of them were at an edge of the capture's canvas and 173 in four stacks on its corners; since row
        // L190 the last step parts any two whose discs still touch, as they're drawn.
        #expect(vm.touchingPairs.isEmpty, "\(vm.touchingPairs.count): \(vm.touchingPairs.prefix(5))")
        #expect(census.atCorner == 0, "\(census)")
        let pad = CrossReferenceGraphViewModel.layoutPad
        for (id, point) in positions {
            #expect((pad...(canvas.width - pad)).contains(point.x) && (pad...(canvas.height - pad)).contains(point.y),
                    "\(id) at \(point)")
        }
        #expect(positions[D16ThreeHopFixture.centralKey] == CGPoint(x: canvas.width / 2, y: canvas.height / 2))
    }

    @Test("The animated layout's batches end where Reduce Motion's one call does")
    func theAnimatedBatchesEndAtTheReduceMotionLayout() async throws {
        let canvas = D16ThreeHopFixture.wideCanvas
        let still = D16ThreeHopFixture.viewModel(on: canvas)
        // From a canvas that draws it whole as well: the fixture gives the drawn nodes alone, with no graph as built behind them,
        // so one that had been drawn in groups would be laid out from its groups.
        let moving = D16ThreeHopFixture.viewModel(on: CGSize(width: 1_500, height: 900))
        #expect(moving.grouping == .none && moving.nodePositions != still.nodePositions, "precondition")
        moving.onCanvasSizeChanged(canvas, reduceMotion: false)
        #expect(moving.isAnimatingLayout, "precondition: the layout animates")
        for _ in 0..<400 where moving.isAnimatingLayout { try await Task.sleep(for: .milliseconds(10)) }
        #expect(!moving.isAnimatingLayout, "the layout went on settling")
        #expect(moving.nodePositions == still.nodePositions)
    }

    @Test("The central document and its direct references weigh 4 in the layout, and a graph of them alone still fits the canvas")
    func directReferencesWeighMoreAndAGraphOfThemAloneFits() {
        func group(_ relation: DisplayGroup.Relation, of count: Int) -> DisplayNode.Kind {
            .group(DisplayGroup(relation: relation, basis: .volume("FRUS, 1951, vol. I"), members: (0..<count).map {
                DisplayNode(id: "v/d\($0)", kind: .extended, metadata: nil, isDownloaded: true)
            }))
        }
        for kind: DisplayNode.Kind in [.central, .inbound, .outbound, group(.inbound, of: 2), group(.outbound, of: 2)] {
            #expect(CrossReferenceGraphViewModel.layoutWeight(for: kind) == 4)
        }
        for kind: DisplayNode.Kind in [.extended, .unit(collectionId: "u", name: "U"),
                                       .centralFileClass(key: "711.00", gloss: nil), group(.extended, of: 3)] {
            #expect(CrossReferenceGraphViewModel.layoutWeight(for: kind) == 1)
        }
        // Past one hop the center weighs most, and a group of farther documents the more it holds.
        let farther = [2, 8, 128].map { CrossReferenceGraphViewModel.networkWeight(for: group(.extended, of: $0)) }
        #expect(farther == farther.sorted() && farther[0] > CrossReferenceGraphViewModel.networkWeight(for: .extended))
        #expect(CrossReferenceGraphViewModel.networkWeight(for: .central) > farther[2])
        // Forty-nine direct references around the central document: every node weighs
        // 4, so the weights cancel (`k′ = k / w̄`) and the star fills the canvas as an unweighted one
        // would. Without that division, measured on this star in a harness, all 49 settled at the
        // canvas's edge.
        let graph = makeTestGraph(inboundCount: 25, outboundCount: 24,
                                  inboundVolumeIds: (0..<25).map { "vol-in-\($0)" },
                                  outboundVolumeIds: (0..<24).map { "vol-out-\($0)" })
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1")
        vm.graph = graph
        vm.rebuildDisplay()
        let canvas = CGSize(width: 800, height: 600)
        vm.onCanvasSizeChanged(canvas, reduceMotion: true)
        #expect(vm.displayNodes.allSatisfy { CrossReferenceGraphViewModel.layoutWeight(for: $0.kind) == 4 })
        let census = NetworkLayoutCensus(vm.nodePositions, canvas: canvas)
        #expect(vm.nodePositions.count == 50)
        #expect(census.atEdge == 0, "\(census)")
        #expect(census.overlappingPairs == 0, "\(census)")
    }

    @Test("A small graph stays near the central document rather than spreading to the canvas's edges")
    func aSmallGraphStaysCompact() {
        // Ten documents citing the central one, on the iPad capture's canvas: each node's share of it
        // is 268 pt on a side, and the ideal distance is held to `layoutMaximumDistance`.
        let graph = makeTestGraph(inboundCount: 10, outboundCount: 0)
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1")
        vm.graph = graph
        vm.rebuildDisplay()
        let canvas = D16ThreeHopFixture.canvas
        let nodes = vm.displayNodes
        #expect(nodes.count == 11)
        let positions = CrossReferenceGraphViewModel.forceDirectedLayout(
            nodes: nodes, edges: vm.displayEdges,
            initialPositions: CrossReferenceGraphViewModel.initialPositions(nodes: nodes, centralKey: "vol1/d0",
                                                                             canvasSize: canvas),
            centralKey: "vol1/d0", canvasSize: canvas, iterations: CrossReferenceGraphViewModel.layoutIterations)
        let centre = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
        let farthest = positions.values.map { hypot($0.x - centre.x, $0.y - centre.y) }.max() ?? 0
        let census = NetworkLayoutCensus(positions, canvas: canvas)
        print("[#1764] ten citing documents, 1055 × 861: \(census), the farthest \(farthest) pt from the centre")
        #expect(census.atEdge == 0, "\(census)")
        #expect(farthest < 2 * CrossReferenceGraphViewModel.layoutMaximumDistance, "\(farthest)")
    }

    @Test("Two nodes that start on one point move apart")
    func coincidentNodesSeparate() throws {
        // Two leaves of the central document on one point, as the old layout's clamp left them in
        // a corner: their repulsion had no direction, and they stayed one disc.
        let canvas = CGSize(width: 600, height: 400)
        let nodes = [DisplayNode(id: "v/c", kind: .central, metadata: nil, isDownloaded: true, degree: 0),
                     DisplayNode(id: "v/a", kind: .outbound, metadata: nil, isDownloaded: true),
                     DisplayNode(id: "v/b", kind: .outbound, metadata: nil, isDownloaded: true)]
        let edges = [DisplayEdge(source: "v/c", target: "v/a", referenceType: .footnote, context: nil),
                     DisplayEdge(source: "v/c", target: "v/b", referenceType: .footnote, context: nil)]
        let corner = CGPoint(x: 32, y: 32)
        let positions = CrossReferenceGraphViewModel.forceDirectedLayout(
            nodes: nodes, edges: edges,
            initialPositions: ["v/c": CGPoint(x: 300, y: 200), "v/a": corner, "v/b": corner],
            centralKey: "v/c", canvasSize: canvas, iterations: CrossReferenceGraphViewModel.layoutIterations)
        let a = try #require(positions["v/a"])
        let b = try #require(positions["v/b"])
        #expect(hypot(a.x - b.x, a.y - b.y) > 50, "a \(a), b \(b)")
    }

    @Test("The archival nodes join the graph by citing document's key, so a graph is laid out the same at every launch")
    func archivalNodesJoinInKeyOrder() {
        let graph = makeTestGraph(inboundCount: 8, outboundCount: 0)
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d0", centralVolumeId: "vol1")
        vm.graph = graph
        // One unit per citing document, seeded in reverse key order.
        let citing = (0..<8).map { "vol-src/d-in-\($0)" }
        for key in citing.reversed() {
            vm.unitsByDocument[key] = [DisplayNode(id: "unit/\(key)/u", kind: .unit(collectionId: "u", name: "U"),
                                                   metadata: nil, isDownloaded: true)]
        }
        vm.rebuildDisplay()
        #expect(vm.baseDisplayNodes.filter(\.isUnit).map(\.id) == citing.sorted().map { "unit/\($0)/u" })
        #expect(vm.baseDisplayEdges.suffix(8).map(\.source) == citing.sorted())
    }

    // MARK: Labels

    @Test("Over the settled d16 network, labels keep clear of each other, of every disc and of the canvas's edges, and all 10 direct references have theirs")
    func theD16NetworkPlacesClearLabels() {
        let canvas = D16ThreeHopFixture.wideCanvas
        let vm = D16ThreeHopFixture.viewModel(on: canvas)
        let nodes = vm.displayNodes
        let central = D16ThreeHopFixture.centralKey
        let order = vm.labelPriority(focusKeys: nil)
        #expect(order.first == central)
        // A document's label as the canvas draws it, its number over its date, at the canvas's font
        // sizes; an archival unit or a class has none. The sizes are `estimatedSize`'s, not a font's.
        var sizes: [String: CGSize] = [:]
        var radii: [String: CGFloat] = [:]
        for (index, node) in nodes.enumerated() {
            radii[node.id] = vm.nodeRadius(for: node)
            guard !node.terminatesWalk else { continue }
            let fontSize = CrossReferenceGraphViewModel.labelPointSize(isCentral: node.isCentral)
            let title = GraphNodeLabelTests.estimatedSize("Doc. \(index)", fontSize: fontSize)
            let date = GraphNodeLabelTests.estimatedSize("Aug 15, 1952", fontSize: fontSize - 1)
            sizes[node.id] = CGSize(width: max(title.width, date.width), height: title.height + 1 + date.height)
        }
        let requests = CrossReferenceGraphViewModel.labelRequests(order: order, positions: vm.nodePositions,
                                                                  radii: radii, sizes: sizes)
        #expect(requests.count == 247)
        #expect(requests.first?.id == central)
        // The 166 labelled nodes come first, and the 81 units and classes after them.
        #expect(sizes.count == 166)
        #expect(requests.prefix(166).allSatisfy { sizes[$0.id] != nil })
        #expect(requests.dropFirst(166).allSatisfy { sizes[$0.id] == nil && $0.size == .zero })

        let bounds = CGRect(origin: .zero, size: canvas)
        let placed = GraphNodeLabels.place(requests, within: bounds).filter { sizes[$0.key] != nil }
        print("[#1764] d16 at three hops, 1376 × 860: \(placed.count) of \(sizes.count) labels placed")
        #expect(placed[central] == GraphNodeLabels.labelRect(for: requests[0]))
        #expect(placed.values.allSatisfy { bounds.contains($0) }, "a label crosses the canvas's edge")
        // Pinned, so the count cannot drift unnoticed; the sizes are `estimatedSize`'s, not a font's. As #1764 placed the
        // graph, 45 fitted here, and 32 pairs of discs touched.
        #expect(placed.count == 88, "placed \(placed.count) of \(sizes.count)")
        let direct = nodes.filter(CrossReferenceGraphViewModel.isDirect)
        let unlabelled = direct.filter { placed[$0.id] == nil }.map(\.id)
        #expect(direct.count == 10)
        #expect(unlabelled.isEmpty, "\(unlabelled) of the center's own references have no label")
        let violations = GraphNodeLabelTests.clearanceViolations(placed: placed, requests: requests)
        #expect(violations.isEmpty, "\(violations.count) violation(s): \(violations.prefix(5))")
        #expect(GraphNodeLabelTests.plateOverlaps(placed: placed, requests: requests).isEmpty)
        // Row L190: no circle lies under the central document's label.
        let under = GraphNodeLabelTests.discsUnder(GraphNodeLabels.labelRect(for: requests[0]), of: central, requests: requests)
        #expect(under.isEmpty, "\(under)")
        // While the layout animates, the central document's label alone.
        #expect(Set(GraphNodeLabels.place(requests, settling: true).keys) == [central])
    }

    @Test("Labels are offered the central document first, then the selected node and its neighbours, then direct references, groups of farther documents and the rest, each by documents or connections, hops and list order")
    func labelsAreOfferedInPriorityOrder() {
        func node(_ id: String, _ kind: DisplayNode.Kind, degree: Int = 1) -> DisplayNode {
            DisplayNode(id: id, kind: kind, metadata: nil, isDownloaded: true, degree: degree)
        }
        func group(_ id: String, _ relation: DisplayGroup.Relation, of count: Int) -> DisplayNode {
            node(id, .group(DisplayGroup(relation: relation, basis: .volume("FRUS, 1951, vol. I"),
                                         members: (0..<count).map { node("v9/d\($0)", .extended) })))
        }
        let nodes = [node("v1/d9", .extended, degree: 3), node("v1/d8", .outbound), node("v1/d7", .inbound),
                     group("volume/extended/v3", .extended, of: 2), group("volume/extended/v2", .extended, of: 90),
                     group("volume/inbound/v2", .inbound, of: 4), node("v1/d11", .extended, degree: 2),
                     node("v1/d6", .inbound), node("v1/d5", .outbound), node("v1/d10", .inbound),
                     node("v1/d1", .central, degree: 0)]
        // d8 has more connections than the group has documents; d7 and d10 tie, and d7 comes first in the list, as d5 does before
        // d6; d9 and d11 tie, and d11 is nearer.
        let counts = ["v1/d9": 50, "v1/d11": 50, "v1/d8": 50, "v1/d7": 2, "v1/d10": 2, "v1/d6": 1, "v1/d5": 1]
        #expect(CrossReferenceGraphViewModel.labelPriority(nodes: nodes, connectionCounts: counts,
                                                           selectedKey: nil, focusKeys: nil)
                == ["v1/d1", "v1/d8", "volume/inbound/v2", "v1/d7", "v1/d10", "v1/d5", "v1/d6",
                    "volume/extended/v2", "volume/extended/v3", "v1/d11", "v1/d9"])
        // Selecting d9, which d11 and a group neighbour.
        #expect(CrossReferenceGraphViewModel.labelPriority(nodes: nodes, connectionCounts: counts,
                                                           selectedKey: "v1/d9",
                                                           focusKeys: ["v1/d9", "v1/d11", "volume/extended/v3"])
                == ["v1/d1", "v1/d9", "v1/d11", "volume/extended/v3", "v1/d8", "volume/inbound/v2", "v1/d7", "v1/d10",
                    "v1/d5", "v1/d6", "volume/extended/v2"])
    }

    @Test("A node with no label is offered last at no size, the central document stays first, and a node with no position is left out")
    func labelRequestsPutUnlabelledDiscsLast() {
        let size = CGSize(width: 30, height: 20)
        let point = CGPoint(x: 100, y: 100)
        let requests = CrossReferenceGraphViewModel.labelRequests(
            order: ["c", "unit-1", "a", "b", "unit-2"],
            positions: ["c": point, "unit-1": point, "a": point, "unit-2": point],
            radii: ["c": 24, "a": 15],
            sizes: ["a": size, "b": size])
        #expect(requests.map(\.id) == ["c", "a", "unit-1", "unit-2"])
        #expect(requests.map(\.size) == [.zero, size, .zero, .zero])
        #expect(requests.map(\.radius) == [24, 15, 18, 18])
    }

    // MARK: The reference list's order

    #endif

    @Test("A section lists its documents in catalogue order, by volume and printed number, and its page nodes after them")
    func aSectionListsDocumentsInCatalogueOrderAndPagesLast() {
        func node(_ id: String, number: String? = nil, kind: DisplayNode.Kind = .outbound) -> DisplayNode {
            let parts = id.split(separator: "/", maxSplits: 1).map(String.init)
            let metadata = number.map {
                CrossReferenceNodeMetadata(documentId: parts[1], volumeId: parts[0], documentNumber: $0,
                                           header: "Document \($0)", dateline: nil)
            }
            return DisplayNode(id: id, kind: kind, metadata: metadata, isDownloaded: true)
        }
        // d16's Cited By This Document as the display builder made it, by key as a string: the page
        // node first, and d41 before d5.
        let citedByD16 = [node("frus1948v01p2/pg_507"), node("frus1952-54v02p1/d11"),
                          node("frus1952-54v02p1/d41"), node("frus1952-54v02p1/d5")]
        #expect(citedByD16.sorted(by: CrossReferenceGraphDisplay.precedesInReferenceList).map(\.id)
                == ["frus1952-54v02p1/d5", "frus1952-54v02p1/d11", "frus1952-54v02p1/d41",
                    "frus1948v01p2/pg_507"])

        // Volumes in Finder's order; within one, printed numbers in Finder's order (373a between 373
        // and 374), then a document with none; pages by volume, then page.
        let mixed = [node("frus1952-54v02p1/pg_328"), node("frus1952-54v10/d1", number: "1"),
                     node("frus1952-54v02p1/d1", number: "374"), node("frus1952-54v02p1/d0"),
                     node("frus1952-54v02p1/d2", number: "373a"), node("frus1952-54v02p1/pg_49"),
                     node("frus1952-54v02p1/d3", number: "373"), node("frus1948v01p2/pg_507"),
                     node("frus1952-54v02p2/d1", number: "1")]
        #expect(mixed.sorted(by: CrossReferenceGraphDisplay.precedesInReferenceList).map(\.id)
                == ["frus1952-54v02p1/d3", "frus1952-54v02p1/d2", "frus1952-54v02p1/d1", "frus1952-54v02p1/d0",
                    "frus1952-54v02p2/d1", "frus1952-54v10/d1",
                    "frus1948v01p2/pg_507", "frus1952-54v02p1/pg_49", "frus1952-54v02p1/pg_328"])
        // A page node is one whatever its page is called.
        #expect(node("frus1952-54v02p1/pg_III").isPageNode)
        #expect(!node("frus1952-54v02p1/d16").isPageNode)
    }
}

// MARK: - What the graph saves (#1990, L42)

/// A data source that vends exactly what the packet builder reads, for the visit's preview.
@MainActor
private struct GraphVisitStub: TripPacketReferenceDataSource {
    var sources: [CollectionGeneratedBlocks.SourceRecord] = []
    var citations: [String: [ExternalCitation]] = [:]

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "\(volumeId)/\(documentId)"
    }
    func dateMetadata(for documents: [(volumeId: String, documentId: String)])
        async -> [String: DocumentDateMetadata] { [:] }
    func documentNumbers(for documents: [(volumeId: String, documentId: String)])
        async -> [String: String] { [:] }
    func documentSources(for documents: [(volumeId: String, documentId: String)])
        async -> [CollectionGeneratedBlocks.SourceRecord] {
        let requested = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return sources.filter { requested.contains("\($0.volumeId)/\($0.documentId)") }
    }
    func externalCitations(for documents: [(volumeId: String, documentId: String)])
        async -> [String: [ExternalCitation]] {
        let requested = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return citations.filter { requested.contains($0.key) }
    }
    func archivalResolution(recordGroup: String?, lotFile: String?)
        -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)])
        async -> [CollectionGeneratedBlocks.PersonMention] { [] }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

/// The rule behind the graph's two saves (#1990, decisions 180 and 181): every document the graph
/// holds as drawn, at its depth, with the documents its groups stand for and those in
/// volumes not downloaded, within a brushed range where one is brushed, and without its page nodes; and
/// the words each save says it in.
///
/// Version history:
///   1.0 — 2026-11-27 (#1990, L42): initial implementation
///   1.1 — 2026-11-28 (L63): the visit's line and preview read every class the graph draws as a target
@Suite("What the cross-reference graph saves (#1990)")
@MainActor
struct CrossReferenceGraphCaptureTests {

    private static let english = Locale(identifier: "en_US")

    private func meta(_ key: String, number: String? = nil, date: String? = nil) -> CrossReferenceNodeMetadata {
        let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
        return CrossReferenceNodeMetadata(documentId: parts[1], volumeId: parts[0], documentNumber: number,
                                          header: "Head \(key)", dateline: nil, dateISO: date)
    }

    private func edge(_ source: String, _ target: String) -> CrossReferenceEdge {
        let s = source.split(separator: "/", maxSplits: 1).map(String.init)
        let t = target.split(separator: "/", maxSplits: 1).map(String.init)
        return CrossReferenceEdge(sourceDocumentId: s[1], sourceVolumeId: s[0],
                                  targetDocumentId: t[1], targetVolumeId: t[0],
                                  context: nil, referenceType: .footnote)
    }

    /// A graph loaded at three hops: the central document, two citing it, a document and a page it
    /// cites, and one three hops out, undated, in a volume the device lacks.
    private func threeHopGraph() -> CrossReferenceGraph {
        let keys: [(key: String, number: String?, date: String?)] = [
            ("v1/d0", "0", "1962-07-25"), ("v2/d1", "1", "1962-08-01"), ("v2/d2", "2", "1963-01-10"),
            ("v3/d3", "3", "1961-05-02"), ("v3/pg_12", nil, "1961-06-01"), ("v4/d4", "4", nil)]
        var metadata: [String: CrossReferenceNodeMetadata] = [:]
        for (key, number, date) in keys { metadata[key] = meta(key, number: number, date: date) }
        return CrossReferenceGraph(
            centralDocumentId: "d0", centralVolumeId: "v1",
            inboundEdges: [edge("v2/d1", "v1/d0"), edge("v2/d2", "v1/d0")],
            outboundEdges: [edge("v1/d0", "v3/d3"), edge("v1/d0", "v3/pg_12")],
            hasUndownloadedSources: false, nodeMetadata: metadata,
            extendedEdges: [edge("v4/d4", "v2/d1")], fetchedDegree: 3)
    }

    /// The archival nodes the graph draws for its documents: a unit and a class for v2/d1, the same
    /// unit for v4/d4, and a unit for a document the graph does not hold.
    private func units() -> [String: [DisplayNode]] {
        func unit(_ document: String, _ record: String) -> DisplayNode {
            DisplayNode(id: "unit/\(document)/\(record)", kind: .unit(collectionId: record, name: record),
                        metadata: nil, isDownloaded: true)
        }
        return ["v2/d1": [unit("v2/d1", "lot:60D627"),
                          DisplayNode(id: "class/v2/d1/611.61", kind: .centralFileClass(key: "611.61", gloss: nil),
                                      metadata: nil, isDownloaded: true)],
                "v4/d4": [unit("v4/d4", "lot:60D627")],
                "v9/dElsewhere": [unit("v9/dElsewhere", "lot:X")]]
    }

    /// The graph's nodes and edges as the view model builds them, with their archival nodes attached.
    private func built(_ graph: CrossReferenceGraph,
                       units: [String: [DisplayNode]] = [:]) -> (nodes: [DisplayNode], edges: [DisplayEdge]) {
        let display = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: "\(graph.centralVolumeId)/\(graph.centralDocumentId)",
            downloadedVolumeIds: ["v1", "v2", "v3"])
        return CrossReferenceGraphDisplay.attachingUnits(units, to: display.nodes, edges: display.edges)
    }

    private func capture(_ graph: CrossReferenceGraph,
                         units: [String: [DisplayNode]] = [:],
                         window: ClosedRange<TimeInterval>? = nil) -> CrossReferenceGraphCapture {
        let (nodes, edges) = built(graph, units: units)
        return CrossReferenceGraphDisplay.capture(
            nodes: nodes, edges: edges, graph: graph,
            dateValues: CrossReferenceGraphDisplay.buildDateValues(for: nodes), dateWindow: window)
    }

    private func day(_ iso: String) -> TimeInterval {
        CrossReferenceGraphDisplay.date(fromISO: iso, calendar: Calendar(identifier: .gregorian))!
            .timeIntervalSinceReferenceDate
    }

    @Test("Both saves take every document drawn, nearest first, and leave out its page nodes")
    func takesTheDocumentsDrawn() {
        let taken = capture(threeHopGraph(), units: units())
        #expect(taken.documentKeys == ["v1/d0", "v2/d1", "v2/d2", "v3/d3", "v4/d4"], """
            The central document, the two citing it, the one it cites and the one three hops out, in the \
            graph's order: \(taken.documentKeys)
            """)
        #expect(taken.pageCount == 1, "v3/pg_12 is a page node, which opens nothing and is no document")
        #expect(taken.depth == 3)
        #expect(taken.dateWindow == nil)
        #expect(taken.seeds.map { "\($0.volumeId)/\($0.documentId)" } == taken.documentKeys)
    }

    @Test("A volume in no download is held as the graph draws it")
    func takesDocumentsInVolumesNotDownloaded() throws {
        let graph = threeHopGraph()
        let (nodes, _) = built(graph)
        let undownloaded = try #require(nodes.first { $0.id == "v4/d4" })
        #expect(!undownloaded.isDownloaded, "precondition: v4 is not downloaded")
        #expect(capture(graph).documentKeys.contains("v4/d4"))
    }

    @Test("The archival nodes are reported by the documents they hang off, each record and class once")
    func reportsTheArchivalNodes() {
        let taken = capture(threeHopGraph(), units: units())
        #expect(taken.documentsWithArchivalNodes == ["v2/d1", "v4/d4"])
        #expect(taken.unitIds == ["lot:60D627"], "two nodes, one record: \(taken.unitIds)")
        #expect(taken.classKeys == ["611.61"])
        #expect(!taken.documentKeys.contains { $0.hasPrefix("unit/") || $0.hasPrefix("class/") },
                "an archival node is not a document, and neither save takes one")
    }

    @Test("The saves take every document of a graph that the canvas draws in groups, and read a group through its documents")
    func takesTheDocumentsOfGroups() {
        // Above 30 direct references the build folded them by volume until row L190, and the saves unfolded them.
        let graph = makeTestGraph(inboundCount: 25, outboundCount: 10,
                                  inboundVolumeIds: ["volA", "volB"], outboundVolumeIds: ["volC"])
        let taken = capture(graph)
        #expect(taken.documentCount == 36, "the central document and its 35 references: \(taken.documentCount)")
        #expect(taken.documentKeys.first == "vol1/d0")
        // A host that hands over the nodes as drawn gets the same documents.
        let (nodes, edges) = built(graph)
        let drawn = CrossReferenceGraphDisplay.groupedDisplay(nodes: nodes, edges: edges, grouping: .byVolume)
        #expect(drawn.nodes.count == 4, "precondition: the center and three groups, \(drawn.nodes.map(\.id))")
        let throughGroups = CrossReferenceGraphDisplay.capture(nodes: drawn.nodes, edges: drawn.edges, graph: graph,
                                                               dateValues: [:], dateWindow: nil)
        #expect(Set(throughGroups.documentKeys) == Set(taken.documentKeys))
    }

    @Test("A page among many references is left out and counted, in a group and out of one")
    func leavesOutAPageAmongMany() {
        var edges = (0..<31).map { edge("w\($0 % 2)/d\($0)", "v1/d0") }
        edges.append(edge("w0/pg_9", "v1/d0"))
        var metadata = ["v1/d0": meta("v1/d0", number: "0")]
        for e in edges { metadata["\(e.sourceVolumeId)/\(e.sourceDocumentId)"] = meta("\(e.sourceVolumeId)/\(e.sourceDocumentId)") }
        let graph = CrossReferenceGraph(centralDocumentId: "d0", centralVolumeId: "v1", inboundEdges: edges,
                                        outboundEdges: [], hasUndownloadedSources: false, nodeMetadata: metadata)
        let (nodes, links) = built(graph)
        let drawn = CrossReferenceGraphDisplay.groupedDisplay(nodes: nodes, edges: links, grouping: .byVolume)
        for taken in [capture(graph), CrossReferenceGraphDisplay.capture(nodes: drawn.nodes, edges: drawn.edges, graph: graph,
                                                                         dateValues: [:], dateWindow: nil)] {
            #expect(taken.pageCount == 1)
            #expect(taken.documentCount == 32)
            #expect(!taken.documentKeys.contains("w0/pg_9"))
        }
    }

    @Test("A brushed range leaves out the documents dated outside it and keeps the undated ones")
    func holdsToABrushedRange() {
        // 1962-06-01 to 1962-12-31: the central document and v2/d1, not v2/d2 (1963) or v3/d3 (1961).
        let window = day("1962-06-01")...day("1962-12-31")
        let taken = capture(threeHopGraph(), units: units(), window: window)
        #expect(taken.documentKeys == ["v1/d0", "v2/d1", "v4/d4"], """
            v4/d4 has no date, so the timeline parks it in its Undated column, drawn: \(taken.documentKeys)
            """)
        #expect(taken.pageCount == 0, "the page is dated June 1961, outside the range, so it is not drawn")
        #expect(taken.dateWindow == window)
    }

    @Test("A brushed range holds many documents of one volume to their own dates")
    func holdsManyDocumentsToTheRange() {
        var edges: [CrossReferenceEdge] = []
        var metadata = ["v1/d0": meta("v1/d0", number: "0", date: "1962-07-25")]
        for index in 0..<31 {
            let key = "w/d\(index)"
            edges.append(edge(key, "v1/d0"))
            // Documents d0 to d9 dated 1962, the rest 1950.
            metadata[key] = meta(key, number: "\(index)", date: index < 10 ? "1962-09-0\(index % 9 + 1)" : "1950-01-02")
        }
        let graph = CrossReferenceGraph(centralDocumentId: "d0", centralVolumeId: "v1", inboundEdges: edges,
                                        outboundEdges: [], hasUndownloadedSources: false, nodeMetadata: metadata)
        let taken = capture(graph, window: day("1962-01-01")...day("1962-12-31"))
        #expect(taken.documentCount == 11, "the central document and the ten dated in 1962: \(taken.documentCount)")
    }

    @Test("A brushed range with no document in it leaves nothing to save, and the saves say so")
    func saysWhenARangeHoldsNothing() {
        let metadata = ["v1/d0": meta("v1/d0", number: "0", date: "1962-07-25"),
                        "v2/d1": meta("v2/d1", number: "1", date: "1962-08-01")]
        let graph = CrossReferenceGraph(centralDocumentId: "d0", centralVolumeId: "v1",
                                        inboundEdges: [edge("v2/d1", "v1/d0")], outboundEdges: [],
                                        hasUndownloadedSources: false, nodeMetadata: metadata)
        #expect(capture(graph).documentCount == 2)
        #expect(capture(graph, window: day("1900-01-01")...day("1900-12-31")).documentCount == 0)
        #expect(CrossReferenceGraphCapture.nothingToSave
                == "The graph has no document in the dates you’ve chosen on the timeline, so there is nothing to save.")
    }

    @Test("A unit whose document the brushed range leaves out is not reported")
    func leavesOutTheUnitsOfDocumentsOutsideTheRange() {
        let window = day("1963-01-01")...day("1963-12-31")
        let taken = capture(threeHopGraph(), units: units(), window: window)
        #expect(taken.documentKeys == ["v2/d2", "v4/d4"])
        #expect(taken.documentsWithArchivalNodes == ["v4/d4"])
        #expect(taken.unitIds == ["lot:60D627"])
        #expect(taken.classKeys.isEmpty, "the class hangs off v2/d1, which the range leaves out")
    }

    @Test("A timeline's group is read through its documents")
    func readsAGroupOfDates() {
        let graph = threeHopGraph()
        let (nodes, edges) = built(graph)
        let gathered = ["v2/d1", "v2/d2", "v3/pg_12"]
        let displayed = nodes.filter { !gathered.contains($0.id) } + [
            DisplayNode(id: "dates/inbound/v2/d1", kind: .group(DisplayGroup(
                relation: .inbound, basis: .dates("1961–1963"), members: nodes.filter { gathered.contains($0.id) })),
                        metadata: nil, isDownloaded: true)]
        let taken = CrossReferenceGraphDisplay.capture(
            nodes: displayed, edges: edges, graph: graph,
            dateValues: CrossReferenceGraphDisplay.buildDateValues(for: nodes), dateWindow: nil)
        #expect(Set(taken.documentKeys) == Set(capture(graph).documentKeys))
        #expect(taken.pageCount == 1)
    }

    @Test("A working corpus keeps the first 15,000 documents and says so before the save")
    func boundsAWorkingCorpusAndSaysSo() {
        let keys = (0..<15_001).map { "v/d\($0)" }
        let capture = WorkingCorpusCapture(name: "N", keys: keys + ["v/d0"], sourceDescription: "Source")
        #expect(capture.documentKeys == Array(keys.prefix(15_000)))
        #expect(capture.total == 15_001, "a key given twice counts once")
        #expect(capture.isTruncated)
        #expect(capture.truncationLine(locale: Self.english) == "Saving the first 15,000 of 15,001.")
        // Exactly as many, and one fewer, are kept whole and say nothing.
        for count in [14_999, 15_000] {
            let fits = WorkingCorpusCapture(name: "N", keys: Array(keys.prefix(count)), sourceDescription: "Source")
            #expect(fits.documentKeys.count == count && !fits.isTruncated)
            #expect(fits.truncationLine(locale: Self.english) == nil)
        }
        let whole = WorkingCorpusCapture(name: "N", keys: ["v/d1", "w/d2"], sourceDescription: "Source")
        #expect(!whole.isTruncated)
        #expect(whole.truncationLine(locale: Self.english) == nil)
        let coverage = WorkingCorpusResolver(indexedVolumeIds: ["v"]).resolve(documentKeys: whole.documentKeys)
        #expect(whole.statement(coverage: coverage, notes: ["A note."], locale: Self.english)
                == "Source.\n1 of 2 documents indexed on this device.\nA note.")
    }

    @Test("The working corpus is named for the graph's document with the capture's stamp")
    func namesTheWorkingCorpus() {
        let label = CrossReferenceGraphCapture.documentLabel(volumeId: "frus1952-54v02p1", documentId: "d16",
                                                             documentNumber: "16")
        #expect(label == "frus1952-54v02p1, Doc. 16")
        #expect(CrossReferenceGraphCapture.documentLabel(volumeId: "v", documentId: "ch4", documentNumber: nil)
                == "v, ch4")
        // Where the host names the volume, which the app does from its catalog (row L176).
        #expect(CrossReferenceGraphCapture.documentLabel(
            volumeId: "frus1952-54v02p1", volumeName: "FRUS, 1952–1954, vol. II, pt. 1", documentId: "d16", documentNumber: "16")
                == "FRUS, 1952–1954, vol. II, pt. 1, Doc. 16")
        let taken = capture(threeHopGraph())
        let corpus = taken.workingCorpus(documentLabel: label, stamp: "Nov 27, 2026 at 10:41 AM")
        #expect(corpus.name == "Cross-references of frus1952-54v02p1, Doc. 16 — Nov 27, 2026 at 10:41 AM")
        #expect(corpus.sourceDescription == "Cross-reference graph of frus1952-54v02p1, Doc. 16, at three hops")
        #expect(corpus.documentKeys == taken.documentKeys)
        #expect(!corpus.isTruncated)
        #expect(CrossReferenceGraphCapture.visitName(documentLabel: label) == "Cross-references of frus1952-54v02p1, Doc. 16")
    }

    @Test("A brushed range is named in the description, which is enough to draw the set again")
    func namesTheBrushedRange() throws {
        let window = day("1962-06-01")...day("1962-12-31")
        let taken = capture(threeHopGraph(), window: window)
        let phrase = try #require(taken.dateWindowPhrase)
        #expect(phrase.contains("1962"))
        #expect(taken.sourceDescription(documentLabel: "v1, Doc. 0")
                == "Cross-reference graph of v1, Doc. 0, at three hops, dated \(phrase)")
        let one = CrossReferenceGraphCapture(documentKeys: [], pageCount: 0, documentsWithArchivalNodes: [],
                                             unitIds: [], classKeys: [], depth: 1, dateWindow: nil)
        #expect(one.depthPhrase == "one hop")
        #expect(one.dateWindowPhrase == nil)
    }

    @Test("The page nodes left out are said before the save, in the singular for one")
    func saysWhatThePagesAre() {
        func pages(_ count: Int) -> CrossReferenceGraphCapture {
            CrossReferenceGraphCapture(documentKeys: ["v/d1"], pageCount: count, documentsWithArchivalNodes: [],
                                       unitIds: [], classKeys: [], depth: 3, dateWindow: nil)
        }
        #expect(pages(0).pagesNote(locale: Self.english) == nil)
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9).
        #expect(pages(1).pagesNote(locale: Self.english)
                == "The graph’s 1 cited page could not be resolved to a document and is left out.")
        #expect(pages(1_204).pagesNote(locale: Self.english)
                == "The graph’s 1,204 cited pages could not be resolved to documents and are left out.")
    }

    @Test("The visit's line says where its documents come from, what they give a visit, and that the graph's classes are among them")
    func saysWhatAVisitLists() {
        let taken = CrossReferenceGraphCapture(
            documentKeys: ["v/d1", "v/d2", "w/d3"], pageCount: 0, documentsWithArchivalNodes: ["v/d1"],
            unitIds: ["lot:A"], classKeys: ["611.61", "711.5611"], depth: 2, dateWindow: nil)
        let label = "v, Doc. 1"
        let source: String = "from the cross-reference graph of v, Doc. 1, at two hops."
        #expect(taken.visitBasis(documentLabel: label, preview: nil, locale: Self.english) == source)
        let whole = CrossReferenceGraphVisitPreview(targetCount: 12, classesListed: 2, indexedSeedCount: 3)
        let wholeLine: String = source + " On this device a visit of these documents lists 12 targets."
            + " The graph’s 2 central-file classes are among them."
        #expect(taken.visitBasis(documentLabel: label, preview: whole, locale: Self.english) == wholeLine)
        let partial = CrossReferenceGraphVisitPreview(targetCount: 1, classesListed: 1, indexedSeedCount: 2)
        let oneClass = CrossReferenceGraphCapture(
            documentKeys: taken.documentKeys, pageCount: 0, documentsWithArchivalNodes: [], unitIds: [],
            classKeys: ["611.61"], depth: 2, dateWindow: nil)
        let partialLine: String = source
            + " On this device a visit of these documents lists 1 target, from the 2 documents indexed here."
            + " The graph’s 1 central-file class is among them."
        #expect(oneClass.visitBasis(documentLabel: label, preview: partial, locale: Self.english) == partialLine)
        // Fewer than the graph draws, which only a volume indexed again between the graph's read and the
        // line's can leave: the line says how many, with no verb to agree with the count.
        let short = CrossReferenceGraphVisitPreview(targetCount: 12, classesListed: 1, indexedSeedCount: 3)
        #expect(taken.visitBasis(documentLabel: label, preview: short, locale: Self.english)
                == source + " On this device a visit of these documents lists 12 targets."
                    + " Of the graph’s 2 central-file classes, it lists 1.")
        let none = CrossReferenceGraphVisitPreview(targetCount: 1, classesListed: 0, indexedSeedCount: 2)
        #expect(oneClass.visitBasis(documentLabel: label, preview: none, locale: Self.english)
                == source + " On this device a visit of these documents lists 1 target, from the 2 documents indexed here."
                    + " Of the graph’s 1 central-file class, it lists 0.")
        let noClasses = CrossReferenceGraphCapture(
            documentKeys: taken.documentKeys, pageCount: 0, documentsWithArchivalNodes: [], unitIds: [],
            classKeys: [], depth: 2, dateWindow: nil)
        let noClassesLine: String = source + " On this device a visit of these documents lists 12 targets."
        #expect(noClasses.visitBasis(documentLabel: label, preview: whole, locale: Self.english) == noClassesLine)
        #expect(CrossReferenceGraphCapture.visitOutcome(documentCount: 1, planName: "P", locale: Self.english)
                == "Added 1 document to “P”")
        #expect(CrossReferenceGraphCapture.visitOutcome(documentCount: 1_204, planName: "P", locale: Self.english)
                == "Added 1,204 documents to “P”")
        #expect(WorkingCorpusCapture.outcome(savedName: "N") == "Saved as the working corpus “N”")
        #expect(WorkingCorpusCapture.outcome(savedName: nil) == "The working corpus could not be saved.")
    }

    /// The preview reads the packet the documents derive: a class a document's own source note names is a
    /// target, and since L63 so is a class only a footnote cites (`ExternalCitation.anchorsOutsideThePacket`
    /// no longer names the class), so every class the graph draws is among the targets.
    @Test("The visit's preview counts the packet's targets and the graph's classes among them")
    func previewsTheVisit() async {
        let classCitation = ExternalCitation(
            anchor: "centralFileClass", repository: "Department of State", collection: nil, lotFile: nil,
            lotFileNorm: nil, fileId: nil, inherited: false, rawText: "711.5611/1-1553", noteOrdinal: 1,
            decimalClass: "711.5611")
        let otherClass = ExternalCitation(
            anchor: "centralFileClass", repository: "Department of State", collection: nil, lotFile: nil,
            lotFileNorm: nil, fileId: nil, inherited: false, rawText: "611.61/2-253", noteOrdinal: 2,
            decimalClass: "611.61")
        let lotCitation = ExternalCitation(
            anchor: "lotFile", repository: "Department of State", collection: nil, lotFile: "60 D 627",
            lotFileNorm: "60D627", fileId: nil, inherited: false, rawText: "Not printed. (Lot 60 D 627)",
            noteOrdinal: 3)
        let stub = GraphVisitStub(
            sources: [.init(volumeId: "v", documentId: "d1", repository: nil, recordGroup: "59", lotFile: nil,
                            seriesName: nil, rawText: "Department of State, Central Files, 611.61/1-1553",
                            citationEra: "decimal")],
            citations: ["v/d2": [classCitation, otherClass, lotCitation]])
        let taken = CrossReferenceGraphCapture(
            documentKeys: ["v/d1", "v/d2", "w/d3"], pageCount: 0, documentsWithArchivalNodes: ["v/d2"],
            unitIds: ["lot:60D627"], classKeys: ["711.5611", "611.61"], depth: 3, dateWindow: nil)
        let model = await TripPacketBuilder.build(
            sourceDocuments: taken.seeds, referenceDocuments: taken.seeds, researchQuestion: nil,
            dataSource: stub, indexes: TripPacketIndexes())
        let preview = CrossReferenceGraphVisitPreview(model: model, capture: taken, indexedVolumeIds: ["v"])
        #expect(Set(model.targets.map(\.key)) == ["class|611.61", "class|711.5611", "lot|60D627"], """
            The source note's class, which a footnote cites too, the footnote's other class and its lot: \
            \(model.targets.map(\.key))
            """)
        #expect(preview.targetCount == 3)
        #expect(preview.classesListed == 2, "611.61 from v/d1's own source note and v/d2's footnote; 711.5611 from the footnote")
        #expect(preview.indexedSeedCount == 2, "w is not indexed")
        let both = model.targets.first { $0.key == "class|611.61" }
        #expect(both?.drawnFrom.map(\.documentId) == ["d1"])
        #expect(both?.pointedAt.map(\.documentId) == ["d2"], "one target with both claims")
    }
}

// MARK: - The timeline's archival nodes (#2081)

/// Where the timeline draws the archival nodes, which have no date: in its Undated column, clear of
/// the axis's dates, and only while the document citing each is drawn (#2081).
///
/// L42 saw both defects in `frus1952-54v02p1` d16 on an iPad. At three hops its 81 archival nodes
/// filled the Undated column for six columns leftward from the canvas's trailing edge, over the
/// dated documents of the axis's last years; and under a brushed range the column held the archival
/// nodes of documents the range hides.
///
/// Version history:
///   1.0 — 2026-12-05 (#2081, L114): initial implementation
@Suite("The timeline's archival nodes: clear of the axis, and only beside a drawn document (#2081)")
struct TimelineArchivalNodeTests {

    let canvasWidth = 800.0, canvasHeight = 600.0

    private func day(_ iso: String) -> TimeInterval {
        CrossReferenceGraphDisplay.date(fromISO: iso, calendar: Calendar(identifier: .gregorian))!
            .timeIntervalSinceReferenceDate
    }

    /// A timeline of 1950 to 1960: the central document on 15 July 1955, and twelve documents citing
    /// it, one every eleven months from January 1950, each citing `perDocument` archival nodes,
    /// alternately a unit and a central-file class, with the edge `attachingUnits` gives each.
    private func timeline(perDocument: Int) -> (nodes: [DisplayNode], edges: [DisplayEdge], central: String) {
        func document(_ id: String, _ kind: DisplayNode.Kind, _ iso: String) -> DisplayNode {
            DisplayNode(id: "v/\(id)", kind: kind,
                        metadata: CrossReferenceNodeMetadata(documentId: id, volumeId: "v", documentNumber: nil,
                                                             header: nil, dateline: nil, dateISO: iso),
                        isDownloaded: true)
        }
        var nodes = [document("d0", .central, "1955-07-15")]
        var edges: [DisplayEdge] = []
        for i in 1...12 {
            let month = (i - 1) * 11
            let iso = String(format: "%04d-%02d-15", 1950 + month / 12, month % 12 + 1)
            nodes.append(document("d\(i)", .inbound, iso))
            edges.append(DisplayEdge(source: "v/d\(i)", target: "v/d0", referenceType: .footnote, context: nil))
        }
        for i in 1...12 {
            for j in 0..<perDocument {
                let archival = j.isMultiple(of: 2)
                    ? DisplayNode(id: "unit/v/d\(i)/lot:\(i)-\(j)", kind: .unit(collectionId: "lot:\(i)-\(j)", name: "Lot \(i)-\(j)"),
                                  metadata: nil, isDownloaded: true)
                    : DisplayNode(id: "class/v/d\(i)/\(i).\(j)", kind: .centralFileClass(key: "\(i).\(j)", gloss: nil),
                                  metadata: nil, isDownloaded: true)
                nodes.append(archival)
                edges.append(DisplayEdge(source: "v/d\(i)", target: archival.id, referenceType: .footnote, context: nil))
            }
        }
        return (nodes, edges, "v/d0")
    }

    @Test("However many archival nodes the Undated column holds, it stands clear of the axis's dated documents")
    func undatedColumnStandsClearOfTheDates() throws {
        let (nodes, edges, central) = timeline(perDocument: 3)
        let values = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        let layout = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: values, centralKey: central,
            canvasWidth: canvasWidth, canvasHeight: canvasHeight)
        let archival = nodes.filter(\.terminatesWalk)
        let parked = archival.compactMap { layout.positions[$0.id] }
        #expect(parked.count == 36, "every archival node is drawn: \(parked.count) of 36")
        let dated = nodes.filter { values[$0.id] != nil }.compactMap { layout.positions[$0.id] }
        #expect(dated.count == 13)
        // A document's disc is at most 22 pt in radius and the central's 24; an archival node's 15, as the app
        // sizes a node with no connection count (`CrossReferenceGraphViewModel.radius(for:connectionCount:)`).
        let datesEnd = (dated.map(\.x).max() ?? 0) + 24
        let columnStart = (parked.map(\.x).min() ?? 0) - 15
        #expect(columnStart > datesEnd, """
            The Undated column's 36 archival nodes start at x = \(columnStart), over the dated documents, \
            which reach x = \(datesEnd) on a canvas \(canvasWidth) pt wide.
            """)
    }

    @Test("Under a brushed range, the archival nodes of the documents the range hides are not drawn")
    func brushedRangeHidesTheArchivalNodesOfHiddenDocuments() throws {
        let (nodes, edges, central) = timeline(perDocument: 2)
        let values = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        let range = day("1952-01-01")...day("1958-12-31")
        let layout = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: values, centralKey: central,
            canvasWidth: canvasWidth, canvasHeight: canvasHeight, domain: range)
        for i in 1...12 {
            let document = "v/d\(i)"
            let isInRange = range.contains(values[document] ?? 0)
            #expect((layout.positions[document] != nil) == isInRange, "precondition: \(document) is drawn only in range")
            let own = nodes.filter { $0.terminatesWalk && $0.id.contains("/v/d\(i)/") }
            #expect(own.count == 2)
            for node in own {
                #expect((layout.positions[node.id] != nil) == isInRange, """
                    \(node.id) is \(layout.positions[node.id] == nil ? "not drawn" : "drawn") while the document \
                    citing it, \(document), is \(isInRange ? "drawn" : "hidden by the range")
                    """)
            }
        }
    }

    @Test("The axis's line reaches past the last date and stops short of the Undated band's first disc")
    func theAxisLineEndsShortOfTheBand() throws {
        let (nodes, edges, central) = timeline(perDocument: 3)
        let values = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        let layout = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: values, centralKey: central,
            canvasWidth: canvasWidth, canvasHeight: canvasHeight)
        // Bound first: an optional chain anywhere in a `#require`'s receiver has the macro call `max()` on it as an optional.
        let datedXs = nodes.filter { values[$0.id] != nil }.compactMap { layout.positions[$0.id]?.x }
        let discXs = nodes.filter(\.terminatesWalk).compactMap { layout.positions[$0.id]?.x }
        let lastDate = try #require(datedXs.max())
        let firstDisc = try #require(discXs.min()) - 15
        #expect(layout.axisEndX > lastDate && layout.axisEndX < firstDisc,
                "the line ends at \(layout.axisEndX), the last date stands at \(lastDate) and the band's first disc at \(firstDisc)")
        #expect(layout.ticks.allSatisfy { $0.x <= layout.axisEndX }, "\(layout.ticks.map(\.x)) against \(layout.axisEndX)")
    }

    @Test("An Undated band of one column leaves the timeline as it was drawn before L114")
    func oneColumnLeavesTheTimelineAsItWas() throws {
        // Nine archival nodes, which the 600 pt canvas's one column holds, and the same documents with none.
        let (all, allEdges, central) = timeline(perDocument: 1)
        let kept = Set(all.filter { node in !node.terminatesWalk || (1...9).contains { node.id.contains("/v/d\($0)/") } }.map(\.id))
        let nodes = all.filter { kept.contains($0.id) }
        let edges = allEdges.filter { kept.contains($0.source) && kept.contains($0.target) }
        #expect(nodes.filter(\.terminatesWalk).count == 9, "precondition: \(nodes.filter(\.terminatesWalk).map(\.id))")
        let documents = all.filter { !$0.terminatesWalk }
        let values = CrossReferenceGraphDisplay.buildDateValues(for: all)
        let withBand = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: values, centralKey: central,
            canvasWidth: canvasWidth, canvasHeight: canvasHeight)
        let without = CrossReferenceGraphDisplay.timelineLayout(
            nodes: documents, edges: edges.filter { kept.contains($0.source) && !$0.target.hasPrefix("unit/")
                                                    && !$0.target.hasPrefix("class/") },
            dateValues: values, centralKey: central, canvasWidth: canvasWidth, canvasHeight: canvasHeight)
        #expect(withBand.hasParkedNodes && !without.hasParkedNodes)
        #expect(withBand.axisEndX == canvasWidth - 64 && without.axisEndX == canvasWidth - 64,
                "the line ends 64 pt from the edge, as it always did: \(withBand.axisEndX), \(without.axisEndX)")
        for document in documents {
            #expect(withBand.positions[document.id] == without.positions[document.id], "\(document.id)")
        }
        #expect(withBand.ticks.map(\.x) == without.ticks.map(\.x))
        let column = Set(nodes.filter(\.terminatesWalk).compactMap { withBand.positions[$0.id]?.x })
        #expect(column == [canvasWidth - 44], "one column, 44 pt in from the edge: \(column)")
    }

    @Test("On an iPhone's canvas the band takes at most half the plot, and still stands clear of the dates")
    func aNarrowCanvasKeepsHalfThePlot() throws {
        let (nodes, edges, central) = timeline(perDocument: 7)
        let values = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        // An iPhone 17's canvas in portrait.
        let width = 402.0, height = 640.0
        let layout = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: values, centralKey: central, canvasWidth: width, canvasHeight: height)
        let parked = nodes.filter(\.terminatesWalk).compactMap { layout.positions[$0.id] }
        #expect(parked.count == 84, "every archival node is drawn: \(parked.count) of 84")
        let dated = nodes.filter { values[$0.id] != nil }.compactMap { layout.positions[$0.id]?.x }
        let plot = (dated.max() ?? 0) - (dated.min() ?? 0)
        #expect(plot >= (width - 56 - 96) / 2 - 0.001, "the dates span \(plot) pt of the \(width - 152) one column leaves")
        #expect((parked.map(\.x).min() ?? 0) - 15 > (dated.max() ?? 0) + 24, "the band crowds the dates")
        #expect(parked.allSatisfy { $0.x <= width - 44 && $0.y >= 72 && $0.y <= height - 94 }, "\(parked)")
    }

    /// Until row L190 the archival nodes of a group's documents stayed in the band: the 336 of NSC 68's graph filled it.
    @Test("A group of dates takes its documents' archival nodes with it, and the band is as wide as what's left in it")
    func aGroupTakesItsArchivalNodes() throws {
        // Four documents within a week of each other make a group; each cites two archival nodes, as a document outside it does.
        func document(_ id: String, _ kind: DisplayNode.Kind, _ iso: String) -> DisplayNode {
            DisplayNode(id: "v/\(id)", kind: kind,
                        metadata: CrossReferenceNodeMetadata(documentId: id, volumeId: "v", documentNumber: nil,
                                                             header: nil, dateline: nil, dateISO: iso),
                        isDownloaded: true)
        }
        var nodes = [document("d0", .central, "1955-07-15"), document("dEarly", .inbound, "1950-01-15"),
                     document("dLate", .inbound, "1960-06-15")]
        var edges = [DisplayEdge(source: "v/dEarly", target: "v/d0", referenceType: .footnote, context: nil),
                     DisplayEdge(source: "v/dLate", target: "v/d0", referenceType: .footnote, context: nil)]
        for i in 1...4 {
            nodes.append(document("f\(i)", .inbound, "1957-03-0\(i)"))
            edges.append(DisplayEdge(source: "v/f\(i)", target: "v/d0", referenceType: .footnote, context: nil))
            for j in 0..<2 {
                let unit = DisplayNode(id: "unit/v/f\(i)/lot:\(i)-\(j)", kind: .unit(collectionId: "lot:\(i)-\(j)", name: "L"),
                                       metadata: nil, isDownloaded: true)
                nodes.append(unit)
                edges.append(DisplayEdge(source: "v/f\(i)", target: unit.id, referenceType: .footnote, context: nil))
            }
        }
        let values = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        for j in 0..<2 {
            let unit = DisplayNode(id: "unit/v/dEarly/lot:\(j)", kind: .unit(collectionId: "lot:\(j)", name: "L"), metadata: nil,
                                   isDownloaded: true)
            nodes.append(unit)
            edges.append(DisplayEdge(source: "v/dEarly", target: unit.id, referenceType: .footnote, context: nil))
        }
        let before = CrossReferenceGraphDisplay.undatedNodes(nodes: nodes, edges: edges, dateValues: values, domain: nil)
        #expect(before.count == 10, "precondition: ten archival nodes, \(before.map(\.id))")
        func band(openKeys: Set<String>) -> (parked: [String], groups: [String], drawn: [String]) {
            let (display, dates) = CrossReferenceGraphDisplay.dateGroupedDisplay(
                nodes: nodes, edges: edges, dateValues: values, canvasWidth: canvasWidth, canvasHeight: canvasHeight,
                openKeys: openKeys)
            let merged = values.merging(dates) { base, _ in base }
            let layout = CrossReferenceGraphDisplay.timelineLayout(
                nodes: display.nodes, edges: display.edges, dateValues: merged, centralKey: "v/d0",
                canvasWidth: canvasWidth, canvasHeight: canvasHeight)
            let parked = CrossReferenceGraphDisplay.undatedNodes(nodes: display.nodes, edges: display.edges, dateValues: merged,
                                                                 domain: nil).map(\.id)
            return (parked, display.nodes.filter { $0.group != nil }.map(\.id), display.nodes.filter { layout.positions[$0.id] != nil }.map(\.id))
        }
        let closed = band(openKeys: [])
        #expect(closed.groups == ["dates/inbound/v/f1"], "precondition: the four make a group")
        #expect(closed.parked == ["unit/v/dEarly/lot:0", "unit/v/dEarly/lot:1"], "\(closed.parked)")
        #expect(closed.drawn.count == 6, "the center, two documents, the group and two archival nodes: \(closed.drawn)")
        // Opened, its documents bring theirs back.
        let open = band(openKeys: ["dates/inbound/v/f1"])
        #expect(open.groups.isEmpty && open.parked == before.map(\.id), "\(open.parked)")
    }
}
