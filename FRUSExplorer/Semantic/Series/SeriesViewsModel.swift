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
import Metal
import simd

/// The state of the two views beside the semantic map (#2119, row L76): the series' chronology and
/// its cross-reference graph, drawn from the bundled series maps under the map's own scope and lens.
///
/// **One scope and one lens serve the three views** (the owner's answer, decision 363): the
/// map's model keeps them, as it always has, and this reads them from it —
/// ``update(colours:lens:scope:)`` — so a choice in the map's scope bar, its *Administration*
/// menu or *Your Research* (L77) is the chronology's and the graph's at once. The series maps are in
/// the map's row order, so the mask's byte for a row is that row's here as well.
///
/// **Loaded only when one of the two views is first shown** (`BundledSeriesMaps`), and the graph's
/// renderer is built in `init`, as the map's is (`SemanticMapModel`), so its surface can never be
/// made before it.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
@MainActor
@Observable
final class SeriesViewsModel {

    /// Which of the three the map's window shows.
    enum Kind: String, CaseIterable, Identifiable {
        /// The semantic map.
        case map
        /// The series' chronology.
        case chronology
        /// The series' cross-reference graph.
        case crossReferences

        var id: String { rawValue }

        /// The picker's name for it.
        var title: String {
            switch self {
            case .map:
                return String(localized: "seriesMaps.kind.map", defaultValue: "Map")
            case .chronology:
                return String(localized: "seriesMaps.kind.chronology", defaultValue: "Chronology")
            case .crossReferences:
                return String(localized: "seriesMaps.kind.crossReferences", defaultValue: "Cross-References")
            }
        }
    }

    /// How many documents the graph names, the most cited first.
    static let labelledDocumentLimit = 10

    /// The loaded set, once loaded.
    private(set) var maps: SeriesBundledMaps?
    /// Why the views cannot be drawn, when they cannot, in the reader's words.
    private(set) var unavailable: String?
    /// Whether a load is under way.
    private(set) var isLoading = false

    /// The whole series' chronology, counted with no scope and no lens: the scale, and under a
    /// scope the ground.
    private(set) var wholeChronology: SeriesChronology?
    /// The chronology the view draws: under the scope and the lens.
    private(set) var chronology: SeriesChronology?
    /// The decades' strips, drawn from ``chronology`` over ``wholeChronology``.
    private(set) var strips: SeriesChronologyRaster.Strips?

    /// The graph's renderer: the map's own, with the link layer set.
    let graphRenderer: SemanticMapRenderer?
    /// Where the graph's camera is looking, mirrored out of its renderer for the labels.
    private(set) var graphCamera = SemanticMapCamera()
    /// Each row's place in the graph's layout.
    private(set) var graphPositions: [SIMD2<Int16>] = []
    /// How many documents cite each row.
    private(set) var citedBy: [UInt32] = []
    /// The graph's groups, for the line and the export.
    private(set) var groups: SeriesGraph.Groups?
    /// Each link's state under the scope, or `nil` with none.
    private(set) var linkMask: SeriesGraph.LinkMask?
    /// The rows the graph names, the most cited in scope first.
    private(set) var mostCited: [Int] = []

    /// The lens last applied, which a figure names.
    private(set) var lens: SemanticMapLens = .cluster
    /// The scope's flags last applied, or `nil` with none.
    private(set) var scopeFlags: [UInt8]?
    /// The colours last applied.
    private var colours: [UInt8] = []
    /// Counts the chronology's recounts, so a recount that finishes after a later one began is
    /// dropped rather than shown.
    private var chronologyGeneration = 0

    /// Builds the graph's renderer.
    init() {
        if let device = MTLCreateSystemDefaultDevice() {
            graphRenderer = SemanticMapRenderer(device: device)
        } else {
            graphRenderer = nil
        }
    }

    /// Loads the series maps once, and the graph's points and links with them.
    func prepare() async {
        guard maps == nil, !isLoading else { return }
        isLoading = true
        await BundledSeriesMaps.prepare()
        isLoading = false
        guard let loaded = BundledSeriesMaps.maps else {
            unavailable = Self.describe(BundledSeriesMaps.unavailableReason ?? .pending)
            return
        }
        maps = loaded
        unavailable = graphRenderer == nil
            ? String(localized: "semanticMap.noMetal", defaultValue: "This device has no Metal renderer.")
            : nil
        loadGraph(loaded)
    }

    /// Uploads the graph's points, at its layout, and its links.
    private func loadGraph(_ maps: SeriesBundledMaps) {
        var points = [SemanticMapRenderer.MapPoint]()
        points.reserveCapacity(maps.layout.rowCount)
        maps.layout.withPositions { base, count in
            for row in 0..<count {
                let offset = row * SeriesMapArtifacts.bytesPerPosition
                points.append(SemanticMapRenderer.MapPoint(
                    position: SIMD2<Int16>(
                        Int16(bitPattern: base.loadUnaligned(fromByteOffset: offset, as: UInt16.self).littleEndian),
                        Int16(bitPattern: base.loadUnaligned(fromByteOffset: offset + 2,
                                                             as: UInt16.self).littleEndian)),
                    colourIndex: 0, flags: 0))
            }
        }
        graphPositions = points.map(\.position)
        citedBy = SeriesGraph.citedBy(links: maps.links)
        groups = SeriesGraph.groups(links: maps.links)
        guard let graphRenderer else { return }
        graphRenderer.setPoints(points)
        maps.links.withPairs { pairs, count in
            graphRenderer.setLinks(pairs: pairs, count: count, footnotes: maps.links.footnoteCount)
        }
        graphRenderer.frameAll(extent: Float(maps.layout.gridExtent))
        graphCamera = graphRenderer.camera
        applyToGraph()
    }

    /// Takes the map's lens and scope, and draws both views again by them.
    ///
    /// - Parameters:
    ///   - colours: Each row's palette slot under the map's lens (`SemanticMapModel.colourIndices`).
    ///   - lens: The lens.
    ///   - scope: The map's scope flags, or `nil` for the whole series.
    func update(colours: [UInt8], lens: SemanticMapLens, scope: [UInt8]?) {
        self.colours = colours
        self.lens = lens
        self.scopeFlags = scope
        applyToGraph()
        recountChronology()
    }

    /// Colours and scopes the graph, and counts its links and names again.
    private func applyToGraph() {
        guard let maps else { return }
        if let graphRenderer {
            graphRenderer.setPalette(SemanticMapColouring.palette(for: lens))
            if colours.count == graphPositions.count { graphRenderer.setColourIndices(colours) }
            graphRenderer.setScopeFlags(scopeFlags?.count == graphPositions.count ? scopeFlags ?? [] : [])
        }
        linkMask = SeriesGraph.linkMask(links: maps.links, scope: scopeFlags)
        mostCited = SeriesGraph.mostCited(citedBy: citedBy, scope: scopeFlags, limit: Self.labelledDocumentLimit)
    }

    /// Counts the chronology again, and draws its strips, off the main actor.
    private func recountChronology() {
        guard let maps else { return }
        chronologyGeneration += 1
        let generation = chronologyGeneration
        let dates = maps.dates
        let colours = colours.count == maps.index.rowCount ? colours : nil
        let scope = scopeFlags
        let whole = wholeChronology
        let palette = SemanticMapColouring.palette(for: lens)
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                () -> (SeriesChronology, SeriesChronology, SeriesChronologyRaster.Strips) in
                let wholeCount = whole ?? SeriesChronology(dates: dates, colours: nil, scope: nil)
                let shown = SeriesChronology(dates: dates, colours: colours, scope: scope)
                // With no scope the series' own columns carry the lens; under one they are ground.
                let strips = scope == nil
                    ? SeriesChronologyRaster.strips(whole: shown, scoped: nil, palette: palette)
                    : SeriesChronologyRaster.strips(whole: wholeCount, scoped: shown, palette: palette)
                return (wholeCount, shown, strips)
            }.value
            guard generation == chronologyGeneration else { return }
            wholeChronology = result.0
            chronology = result.1
            strips = result.2
        }
    }

    // MARK: - The graph's camera

    /// Pans the graph by a gesture's translation in points.
    func pan(by translation: CGSize) {
        guard let graphRenderer else { return }
        graphRenderer.pan(by: translation)
        graphCamera = graphRenderer.camera
    }

    /// Zooms the graph about its centre; >1 magnifies.
    func zoom(by factor: Float) {
        guard let graphRenderer else { return }
        graphRenderer.zoom(by: factor)
        graphCamera = graphRenderer.camera
    }

    /// Frames the whole graph.
    func frameAll() {
        guard let graphRenderer, let maps else { return }
        graphRenderer.frameAll(extent: Float(maps.layout.gridExtent))
        graphCamera = graphRenderer.camera
    }

    /// The reader's words for why the series maps cannot be drawn.
    /// - Parameter reason: Why.
    /// - Returns: The sentence.
    static func describe(_ reason: SemanticUnavailable) -> String {
        switch reason {
        case .pending:
            return String(localized: "seriesMaps.pending", defaultValue: "Loading the series maps…")
        case .noArtifact:
            return String(localized: "seriesMaps.noArtifact",
                          defaultValue: "This build does not carry the series maps.")
        case .provenanceMismatch:
            return String(localized: "seriesMaps.mismatch",
                          defaultValue: "The series maps were made for another semantic map, so they are not being drawn.")
        default:
            return String(localized: "seriesMaps.malformed",
                          defaultValue: "The series maps could not be read.")
        }
    }
}
