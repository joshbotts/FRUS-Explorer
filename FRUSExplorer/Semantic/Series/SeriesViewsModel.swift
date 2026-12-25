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
/// **One scope and one lens serve the three views** (the owner's answer, decision 367): the
/// map's model keeps them, as it always has, and this reads them from it —
/// ``update(colours:lens:scope:)`` — so a choice in the map's scope bar, its *Administration*
/// menu or *Your Research* (L77) is the chronology's and the graph's at once. The series maps are in
/// the map's row order, so the mask's byte for a row is that row's here as well.
///
/// **Loaded only when one of the two views is first shown** (`BundledSeriesMaps`), and the graph's
/// renderer is built in `init`, as the map's is (`SemanticMapModel`), so its surface can never be
/// made before it.
///
/// **A tap selects, as on the map** (row L79, decision 371): on the chronology a day, whose
/// documents its card lists (``selectDay(decade:x:stripWidth:)``); on the graph the document
/// nearest the tap (``selectGraphDocument(at:size:)``), whose first hop its card lists. The rules
/// are the kit's (`SeriesSelection`); the cards and their doors out of the map are the window's.
///
/// **A set of the reader's own frames the graph too** (row L80, decision 376): its documents are brought into view
/// in the graph's own layout, by the map's rule (`SemanticMapFraming`), the first time the graph is given the set's
/// scope (``requestScopeFrame()``), unless the reader has moved the graph since the set was chosen.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L79): the selected day and its documents, and the selected document on the
///          graph and its first hop
///   1.2 — 2026-12-01 (row L80): a set's frame on the graph, owed from the set's choice until the graph is given
///          its documents, and the map's camera transit for it
///   1.3 — 2026-12-01 (row L81): a small scope's documents drawn as markers on the graph, as on the map
///   1.4 — 2026-12-03 (row L93): the semantic map's view is named *Language*
///   1.5 — 2026-12-25 (row L179): the first day of a range of dates the maps are scoped to, which the chronology shows
@MainActor
@Observable
final class SeriesViewsModel {

    /// Which of the three the map's window shows.
    enum Kind: String, CaseIterable, Identifiable {
        /// The semantic map: the series' language, as a model reads it.
        case map
        /// The series' chronology.
        case chronology
        /// The series' cross-reference graph.
        case crossReferences

        var id: String { rawValue }

        /// The picker's name for it. The semantic map is *Language* (row L93, the owner's answer 146), where it was
        /// *Map*, which named all three.
        var title: String {
            switch self {
            case .map:
                return String(localized: "seriesMaps.kind.language", defaultValue: "Meaning")
            case .chronology:
                return String(localized: "seriesMaps.kind.chronology", defaultValue: "Timeline")
            case .crossReferences:
                return String(localized: "seriesMaps.kind.crossReferences", defaultValue: "Cross-References")
            }
        }
    }

    /// How many documents the graph names, the most cited first: the kit's, whose export says how many there were.
    static let labelledDocumentLimit = SeriesGraph.labelledDocumentLimit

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
    /// The first day of the range of dates the maps are scoped to (row L179), or `nil` under any other scope: the
    /// chronology brings its decade into view.
    private(set) var rangeFirstDay: Int32?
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
            ? SemanticMapCopy.cannotDraw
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
    ///   - rangeFirstDay: The first day of the range of dates the scope is, or `nil` for any other.
    func update(colours: [UInt8], lens: SemanticMapLens, scope: [UInt8]?, rangeFirstDay: Int32? = nil) {
        self.colours = colours
        self.lens = lens
        self.scopeFlags = scope
        self.rangeFirstDay = rangeFirstDay
        applyToGraph()
        recountChronology()
        recountDay()
        // L80: a set's documents, given to the graph, are framed if the set's choice owed them a frame.
        payOwedScopeFrame()
    }

    // MARK: - Selection (row L79)

    /// The day a tap picked on the chronology, as days since 1970-01-01, or `nil`.
    private(set) var selectedDay: Int32?
    /// The documents dated to the selected day alone, the scope's first.
    private(set) var dayDocuments: SeriesSelection.DayDocuments?
    /// The document a tap picked on the graph, by row, or `nil`.
    private(set) var selectedGraphRow: Int?
    /// The selected document's links at the first hop.
    private(set) var firstHop: SeriesSelection.FirstHop?

    /// How far a tap may miss, in points: the map's own reach for a fingertip
    /// (`SemanticMapPicking.tapRadius`). On a strip a day is narrower than a point, so on the chronology
    /// it is a reach of many days.
    static let tapRadius = SemanticMapPicking.tapRadius

    /// Selects the day nearest a tap on a decade's strip that carries a document, in or out of the
    /// scope, since the strip draws both; a tap with none within reach clears the selection.
    ///
    /// - Parameters:
    ///   - decade: The strip's decade.
    ///   - x: Where the tap landed across the strip, in points from its left edge.
    ///   - stripWidth: The strip's width in points: it draws `SeriesChronologyRaster.stripWidth`
    ///     columns, a day each, so it turns the tap and its reach into days.
    func selectDay(decade: Int, x: CGFloat, stripWidth: CGFloat) {
        guard stripWidth > 0, let chronology = wholeChronology ?? chronology,
              let row = chronology.rows.first(where: { $0.decade == decade }) else { return }
        let columnsPerPoint = CGFloat(SeriesChronologyRaster.stripWidth) / stripWidth
        let day = SeriesSelection.day(atColumn: Int((x * columnsPerPoint).rounded(.down)), of: row)
        let reach = Int((Self.tapRadius * columnsPerPoint).rounded(.up))
        if let picked = SeriesSelection.nearestDay(to: day, within: reach, in: row) {
            selectDay(picked)
        } else {
            clearDay()
        }
    }

    /// Selects a day.
    /// - Parameter day: The day, as days since 1970-01-01.
    func selectDay(_ day: Int32) {
        selectedDay = day
        recountDay()
    }

    /// Moves the selection to the next (or previous) day that carries a document, across decades.
    /// - Parameter forward: `true` for the next day.
    func stepDay(forward: Bool) {
        guard let day = selectedDay, let chronology = wholeChronology ?? chronology,
              let next = SeriesSelection.step(from: day, forward: forward, in: chronology) else { return }
        selectDay(next)
    }

    /// Clears the chronology's selection.
    func clearDay() {
        selectedDay = nil
        dayDocuments = nil
    }

    /// Lists the selected day's documents again, under the scope as it now stands.
    private func recountDay() {
        guard let maps, let selectedDay else {
            dayDocuments = nil
            return
        }
        dayDocuments = SeriesSelection.documents(onDay: selectedDay, dates: maps.dates, scope: scopeFlags)
    }

    /// Selects the document nearest a tap on the graph, within the map's reach, among the scope's
    /// documents when there is a scope, as the map selects; a tap on empty ground clears it.
    ///
    /// - Parameters:
    ///   - point: Where the tap landed, in the surface's points.
    ///   - size: The surface's size.
    func selectGraphDocument(at point: CGPoint, size: CGSize) {
        guard let hit = SemanticMapPicking.hit(at: point, positions: graphPositions, camera: graphCamera,
                                               size: size, scopeMask: scopeFlags) else {
            clearGraphSelection()
            return
        }
        selectGraphRow(hit.row)
    }

    /// Selects a document on the graph by its row, as a row of the card's lists does.
    /// - Parameter row: The document's row.
    func selectGraphRow(_ row: Int) {
        guard let maps, row >= 0, row < graphPositions.count else { return }
        selectedGraphRow = row
        firstHop = SeriesSelection.firstHop(of: row, links: maps.links)
    }

    /// Clears the graph's selection.
    func clearGraphSelection() {
        selectedGraphRow = nil
        firstHop = nil
    }

    /// Where the selected document is drawn, in grid units, for the ring the graph draws on it.
    var selectedGraphPosition: SIMD2<Float>? {
        guard let row = selectedGraphRow, row < graphPositions.count else { return nil }
        return SIMD2<Float>(Float(graphPositions[row].x), Float(graphPositions[row].y))
    }

    /// How many of the scope's documents the graph draws as markers (row L81): the map's rule
    /// (`SemanticMapMarkers`) over the same rows, so the graph marks the documents the map marks.
    private(set) var markedDocumentCount = 0

    /// Colours and scopes the graph, and counts its links and names again.
    private func applyToGraph() {
        guard let maps else { return }
        if let graphRenderer {
            graphRenderer.setPalette(SemanticMapColouring.palette(for: lens))
            if colours.count == graphPositions.count { graphRenderer.setColourIndices(colours) }
            let flags = scopeFlags?.count == graphPositions.count ? scopeFlags ?? [] : []
            graphRenderer.setScopeFlags(flags)
            // L81: a small scope's documents as markers, in the graph's own layout.
            graphRenderer.setMarkers(rows: SemanticMapMarkers.rows(scopeFlags: flags))
            markedDocumentCount = graphRenderer.uploadedMarkerCount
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
        cancelCameraMove()
        graphRenderer.pan(by: translation)
        graphCamera = graphRenderer.camera
    }

    /// Zooms the graph about its centre; >1 magnifies.
    func zoom(by factor: Float) {
        guard let graphRenderer else { return }
        cancelCameraMove()
        graphRenderer.zoom(by: factor)
        graphCamera = graphRenderer.camera
    }

    /// Frames the whole graph.
    func frameAll() {
        guard let graphRenderer, let maps else { return }
        cancelCameraMove()
        graphRenderer.frameAll(extent: Float(maps.layout.gridExtent))
        graphCamera = graphRenderer.camera
    }

    // MARK: - A set's frame (row L80, decision 376)

    /// Whether the scope's documents are owed a frame on the graph: the map's rule
    /// (`SemanticMapModel.owesScopeFrame`), for the graph's own camera and layout.
    ///
    /// **Paid when the graph is given the set's scope** (``update(colours:lens:scope:)``), never at the request:
    /// the window asks for the frame as it applies the set to the map, and the map's scope reaches the graph after
    /// that, by the map's scope generation, so the flags the graph holds at the request are the scope before the set.
    /// A graph not yet loaded is given the scope when it is first shown, and frames the set then. A pan, a zoom or
    /// *Fit the Map* of the graph first, or a scope of volumes (``dropScopeFrame()``), takes the frame's place.
    private(set) var owesScopeFrame = false

    /// How long a frame takes to travel, or `nil` to land at once: the map's motion contract
    /// (`SemanticMapSpikeView.cameraTransit`, `nil` under Reduce Motion), which the window sets.
    var cameraTransitDuration: Duration?

    /// The frame's transit in flight, so a reader's gesture stops it rather than fighting it.
    private var transitTask: Task<Void, Never>?

    /// One frame of a transit, as the map's: 60 Hz.
    private static let transitFrame: Duration = .milliseconds(16)

    /// Asks for the scope's documents to be framed on the graph when it is next given the scope (row L80).
    func requestScopeFrame() {
        owesScopeFrame = true
    }

    /// Drops a frame still owed, when the reader leaves the set for a scope of volumes or the whole corpus.
    func dropScopeFrame() {
        owesScopeFrame = false
    }

    /// Frames the scope's documents in the graph's layout, when a frame is owed and they have a place in it; a scope
    /// with none leaves the camera, and the frame owed.
    private func payOwedScopeFrame() {
        guard owesScopeFrame, let maps, graphRenderer != nil, let scopeFlags,
              let framed = SemanticMapFraming.camera(positions: graphPositions, scopeFlags: scopeFlags,
                                                     wholeExtent: Float(maps.layout.gridExtent)) else { return }
        owesScopeFrame = false
        moveCamera(to: framed)
    }

    /// Moves the graph's camera to `target`, over ``cameraTransitDuration`` or at once: the map's transit
    /// (`SemanticMapCameraTransit`), its zoom in log space, driving the renderer and its mirror at every step.
    private func moveCamera(to target: SemanticMapCamera) {
        transitTask?.cancel()
        transitTask = nil
        let transit = SemanticMapCameraTransit(from: graphCamera, to: target)
        guard let duration = cameraTransitDuration, transit.isWorthAnimating else { return applyCamera(target) }
        let steps = max(1, Int(duration / Self.transitFrame))
        transitTask = Task { @MainActor [weak self] in
            for step in 1...steps {
                try? await Task.sleep(for: Self.transitFrame)
                guard !Task.isCancelled, let self else { return }
                self.applyCamera(transit.camera(at: Double(step) / Double(steps)))
            }
        }
    }

    /// Writes the camera to the renderer, then mirrors it for the labels and the ring.
    private func applyCamera(_ target: SemanticMapCamera) {
        guard let graphRenderer else { return }
        graphRenderer.focus(on: target.centre, halfExtent: target.halfExtent)
        graphCamera = graphRenderer.camera
    }

    /// Stops a frame's transit and drops a frame still owed: the reader's own move comes first.
    private func cancelCameraMove() {
        transitTask?.cancel()
        transitTask = nil
        owesScopeFrame = false
    }

    /// The reader's words for why the series maps cannot be drawn.
    /// - Parameter reason: Why.
    /// - Returns: The sentence.
    static func describe(_ reason: SemanticUnavailable) -> String {
        switch reason {
        case .pending:
            return String(localized: "seriesMaps.pending", defaultValue: "Loading the series maps…")
        default:
            // Whichever way the bundled files can't be read, what a reader can do is the same (row L176).
            return SemanticMapCopy.unreadable
        }
    }

    // MARK: - A document held on both views (row L147, #2272)

    /// The document *On the Map* brought from a reader's rail, waiting for the series maps and the
    /// index that numbers their rows to load (``hold(documentKey:of:)``).
    @ObservationIgnored private var heldDocument: (volumeID: String, documentID: String)?
    /// The request last handed to ``hold(documentKey:of:)``, so the same request asked again holds nothing.
    @ObservationIgnored private var lastHeldRequest: SemanticMapRequest?
}

// MARK: - A document held on both views (row L147, #2272)

/// *On the Map* holds its document on the chronology and the graph as well as on the map.
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2272): initial implementation
extension SeriesViewsModel {

    /// Holds a document on the chronology and the graph (row L147, #2272): on the chronology its day
    /// selected, when it is dated to a single day, and on the graph the document selected and the
    /// camera brought to it, as the map's reveal brings the map's.
    ///
    /// **Held until the series maps are loaded.** The window loads them the first time the reader
    /// turns to the chronology or the graph (`prepare()`), which can be long after the map revealed the
    /// document, so the document waits here and ``applyHeldDocument()`` lands it once they are.
    ///
    /// **A document dated to a span selects no day** (decision 1053): the chronology draws only the
    /// documents dated to a single day, and the day card lists only those, so a span's first day would
    /// open a card the document is not on. Its day is cleared rather than left on an earlier choice.
    ///
    /// **A request holds once**, as the window applies it once (`appliedContinuation`). The window asks
    /// the map again while the map loads, and the series maps can load first: a second hold would take
    /// the reader's own choice on the chronology or the graph back to the document. A new request holds
    /// again, the same document's included, and so does the same request chosen again from the document's
    /// *On the Map* menu, after ``letGoOfHeldRequest()``.
    ///
    /// - Parameters:
    ///   - key: `"volumeId/documentId"`. A key with no separator holds nothing.
    ///   - request: The request that names it.
    func hold(documentKey key: String, of request: SemanticMapRequest) {
        guard request != lastHeldRequest, let parts = SemanticMapReveal.documentKey(key) else { return }
        lastHeldRequest = request
        heldDocument = parts
        applyHeldDocument()
    }

    /// Lets go of the last request held, so that the same request, handed to ``hold(documentKey:of:)`` again, holds
    /// its document again (row L147, #2272): the reader chose the same map from the same document's *On the Map* menu,
    /// and the window open on it has nothing new to apply (`SemanticMapSpikeView.takeChosenMap(arriving:)`).
    func letGoOfHeldRequest() {
        lastHeldRequest = nil
    }

    /// Lands the held document once the series maps and the vector index are loaded; before then it
    /// keeps waiting, and a document neither places is let go.
    ///
    /// **The finer ask, as on the map** (L80): a document landed takes the place of a set's frame still
    /// owed, as the map's reveal does (`SemanticMapModel.reveal(documentKey:isReadable:)`), so a request
    /// carrying both shows the document on the graph as it does on the map.
    func applyHeldDocument() {
        guard let held = heldDocument, let maps, let index = BundledSemanticVectors.index else { return }
        heldDocument = nil
        guard let row = index.row(documentID: held.documentID, volumeID: held.volumeID) else { return }
        if let days = maps.dates.range(at: row), days.isSingleDay {
            selectDay(days.first)
        } else {
            clearDay()
        }
        guard row < graphPositions.count else { return clearGraphSelection() }
        selectGraphRow(row)
        dropScopeFrame()
        let place = graphPositions[row]
        moveCamera(to: SemanticMapCamera(centre: SIMD2<Float>(Float(place.x), Float(place.y)),
                                         halfExtent: SemanticMapReveal.documentHalfExtent))
    }
}

// MARK: - A map chosen from a document's rail (row L147, #2272)

/// A map a reader chose from a document's *On the Map* menu, waiting for the window its request opens
/// (`AppState.seriesMapChoice`).
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2272): initial implementation
struct SeriesMapChoice: Equatable {
    /// The request the menu opened Series Maps with: the document, revealed on the map.
    let request: SemanticMapRequest
    /// The map chosen.
    let map: SeriesViewsModel.Kind
    /// New at every choice, so the same map chosen again from the same document is a new choice.
    let token = UUID()

    /// What a map window does with a choice that names its request.
    enum Take: Equatable {
        /// Turn to the map chosen. The request has just reached the window, which reveals the document as it applies it.
        case turn
        /// Turn to the map chosen, and reveal and hold the document again: the window was open on the request already.
        case turnAndRevealAgain
    }

    /// What the window showing `continued` does with this choice (`SemanticMapSpikeView.takeChosenMap(arriving:)`).
    ///
    /// **Not whether the window has applied the request.** The Mac's one window never records its request applied:
    /// the map's load runs in a task begun on the view as it was before the request was handed to it, with none, and
    /// the map reveals the document from its own memory instead (`SemanticMapModel.pendingRevealKey`). Asked that, the
    /// Mac's window only turned at the same map chosen again, and the Timeline kept the day the reader had moved to
    /// (measured in L147's walk of the check copy). A window that hasn't applied its request yet, as while the map
    /// loads, reveals the document again to no harm: the hold lands once the series maps load, and the map's reveal
    /// waits for the map.
    ///
    /// - Parameters:
    ///   - continued: The window's request, or `nil` before it has one.
    ///   - arriving: Whether the window was just handed `continued`, rather than hearing the choice while open on it.
    /// - Returns: `nil` for a choice that names another request, which is left for its own window. Otherwise
    ///   ``Take/turnAndRevealAgain`` when the choice reached a window open on its request that names a document, and
    ///   ``Take/turn`` when it didn't.
    func take(in continued: SemanticMapRequest?, arriving: Bool) -> Take? {
        guard let continued, request == continued else { return nil }
        guard !arriving, continued.focusDocumentKey != nil else { return .turn }
        return .turnAndRevealAgain
    }
}
