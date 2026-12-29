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

// MARK: - SemanticMapFramingTests

/// The frame a scope's documents get (row L80 of the plan of record from 2026-11-25, decision 376): what the map does
/// when the reader chooses one of their own sets, a tag of three documents having shown as 3 coloured pixels on the
/// whole map (§5, *Found by L77*).
///
/// The rule's own cases are drawn on small layouts made here, so that each number is worked by hand; then the rule is
/// run over the bundled map, where one document must be framed exactly as a reveal frames it, and over the series'
/// cross-reference graph, whose layout is its own and whose rows are the map's. The model's half — a frame owed until
/// the set's documents arrive, and dropped when the camera moves first — is `SemanticMapSurfaceTests`'.
///
/// Version history:
///   1.0 — 2026-12-01: row L80 of the plan of record from 2026-11-25: initial implementation
///   1.1 — 2026-12-13: row L126 (#2213) — what a camera shows of a layout, which a figure's plate counts by
///   1.2 — 2026-12-28: row L189 — where most of a scope's documents lie close together: a range's, a volume's, a subseries'
@Suite("Semantic map — framing a set")
struct SemanticMapFramingTests {

    /// The map's grid, which `frameAll` frames the plane at.
    private let whole: Float = 30_000

    /// A layout of the given places, with the given rows in scope.
    private func layout(_ places: [(Int16, Int16)], inScope: Set<Int>) -> (positions: [SIMD2<Int16>], flags: [UInt8]) {
        (places.map { SIMD2<Int16>($0.0, $0.1) }, places.indices.map { inScope.contains($0) ? 0 : 1 })
    }

    /// The map's own placements, as `SemanticMapModel.mapPoints(from:)` reads them: the plane's positions, one a row.
    private static func planePositions(_ map: SemanticMapVectors) -> [SIMD2<Int16>] {
        var positions = [SIMD2<Int16>]()
        positions.reserveCapacity(map.documentCount)
        map.withPlacements { base, count in
            for row in 0..<count {
                let offset = row * SemanticMapArtifacts.bytesPerDocument
                positions.append(SIMD2<Int16>(
                    Int16(bitPattern: base.loadUnaligned(fromByteOffset: offset, as: UInt16.self).littleEndian),
                    Int16(bitPattern: base.loadUnaligned(fromByteOffset: offset + 2, as: UInt16.self).littleEndian)))
            }
        }
        return positions
    }

    /// Whether every row in scope is in view through `camera` in a view of `aspect`, with `room` of the view's half
    /// left beyond it on each axis: `room` 0 asks only that it be on the screen.
    private func holds(_ positions: [SIMD2<Int16>], _ flags: [UInt8], camera: SemanticMapCamera,
                       aspect: Float, room: Float) -> Bool {
        let visible = camera.scale(aspect: aspect) / (1 + room)
        return positions.indices.allSatisfy { row in
            guard flags[row] == 0 else { return true }
            let offset = SIMD2<Float>(Float(positions[row].x), Float(positions[row].y)) - camera.centre
            return abs(offset.x) <= visible.x + 0.01 && abs(offset.y) <= visible.y + 0.01
        }
    }

    // MARK: The rule

    /// One document, or a few at one place, are framed as the reader's rail's *On the Map* frames a document.
    @Test("One document is framed as a reveal frames it, at the reveal's half-extent")
    func oneDocumentIsFramedAsARevealFramesIt() throws {
        let one = layout([(-4_000, 2_500), (100, 100), (9_000, -9_000)], inScope: [0])
        let camera = try #require(SemanticMapFraming.camera(positions: one.positions, scopeFlags: one.flags,
                                                            wholeExtent: whole))
        #expect(camera == SemanticMapCamera(centre: SIMD2(-4_000, 2_500),
                                            halfExtent: SemanticMapReveal.documentHalfExtent))
        #expect(SemanticMapFraming.closestHalfExtent == SemanticMapReveal.documentHalfExtent)

        // Two documents 300 units apart need 187.5 of half-extent: the reveal's 900 is the closest a frame comes.
        let near = layout([(1_000, 1_000), (1_300, 1_000)], inScope: [0, 1])
        let close = try #require(SemanticMapFraming.camera(positions: near.positions, scopeFlags: near.flags,
                                                           wholeExtent: whole))
        #expect(close == SemanticMapCamera(centre: SIMD2(1_150, 1_000), halfExtent: 900))
    }

    /// The box's centre, not the documents' mean: two documents at the left and one far to the right put the mean a
    /// third of the way across, where a frame fitted to the box's half-size would leave the far one off the screen.
    @Test("A set is centred on the box that holds it, with a quarter of its half-size to spare")
    func aSetIsCentredOnItsBox() throws {
        let set = layout([(-1_000, 0), (-900, 100), (3_000, 0)], inScope: [0, 1, 2])
        let bounds = try #require(SemanticMapFraming.bounds(positions: set.positions, scopeFlags: set.flags))
        #expect(bounds == SemanticMapFraming.Bounds(minimum: SIMD2(-1_000, 0), maximum: SIMD2(3_000, 100),
                                                    documentCount: 3))
        #expect(bounds.centre == SIMD2(1_000, 50) && bounds.halfSize == SIMD2(2_000, 50))
        let camera = SemanticMapFraming.camera(framing: bounds, wholeExtent: whole)
        // The longer half-size, 2,000, times 1.25.
        #expect(camera == SemanticMapCamera(centre: SIMD2(1_000, 50), halfExtent: 2_500))
    }

    /// A scope's ground is the reference it is read against, and never a reason to widen its frame.
    @Test("Documents out of scope do not widen the frame")
    func documentsOutOfScopeAreNotFramed() throws {
        let set = layout([(2_000, 2_000), (2_400, 1_800), (-29_000, 21_000), (29_000, -21_000)], inScope: [0, 1])
        let camera = try #require(SemanticMapFraming.camera(positions: set.positions, scopeFlags: set.flags,
                                                            wholeExtent: whole))
        #expect(camera == SemanticMapCamera(centre: SIMD2(2_200, 1_900), halfExtent: 900))
    }

    /// The camera's half-extent is half the shorter side of the view that draws it, so a frame fitted within it holds
    /// the set in a window of any shape: an iPhone upright, an iPad turned, a wide Mac window, and an exported
    /// figure's plate, which is none of them.
    @Test("The frame holds every document, with its margin, in a view of any shape")
    func theFrameHoldsTheSetInAViewOfAnyShape() throws {
        // Tall, wide and square sets, each in scope among ground.
        let sets = [
            layout([(0, 0), (500, -6_000), (-300, 7_000), (20_000, 20_000)], inScope: [0, 1, 2]),
            layout([(-9_000, 100), (8_000, -200), (0, 0), (-25_000, -20_000)], inScope: [0, 1, 2]),
            layout([(4_000, 4_000), (7_000, 7_000), (5_500, 5_000)], inScope: [0, 1, 2]),
        ]
        // An iPhone upright, a portrait iPad, a square, a landscape iPad and a wide figure plate.
        let aspects: [Float] = [0.46, 0.75, 1, 1.33, 2.17]
        for set in sets {
            let camera = try #require(SemanticMapFraming.camera(positions: set.positions, scopeFlags: set.flags,
                                                                wholeExtent: whole))
            #expect(camera.halfExtent < whole, "each of these sets is framed, not shown whole")
            for aspect in aspects {
                #expect(holds(set.positions, set.flags, camera: camera, aspect: aspect,
                              room: SemanticMapFraming.margin),
                        "a set at \(camera) leaves the view, or its margin, at aspect \(aspect)")
            }
        }
    }

    /// A set spread across the series is shown as the series: the whole map, centred, as ⌘0 and *Fit the Map* frame it
    /// (`SemanticMapRenderer.frameAll(extent:)`), rather than an off-centre view of nearly all of it.
    @Test("A set spread across the map is the whole map, as Fit the Map frames it")
    func aSetSpreadAcrossTheMapIsTheWholeMap() throws {
        let set = layout([(-28_000, 1_000), (28_500, -2_000), (0, 0)], inScope: [0, 1])
        let camera = try #require(SemanticMapFraming.camera(positions: set.positions, scopeFlags: set.flags,
                                                            wholeExtent: whole))
        #expect(camera == SemanticMapCamera(centre: SIMD2(0, 0), halfExtent: whole))
        // In any shape of view, every document of it is on the screen.
        for aspect: Float in [0.46, 1, 2.17] {
            #expect(holds(set.positions, set.flags, camera: camera, aspect: aspect, room: 0))
        }
    }

    /// The whole map begins where a frame would reach the layout's own half-extent: a box whose longer half-size is
    /// four fifths of it, 24,000 on the map's grid of 30,000.
    @Test("The whole map begins exactly where the frame would reach it")
    func theWholeMapBeginsWhereTheFrameReachesIt() {
        let inside = SemanticMapFraming.Bounds(minimum: SIMD2(-10_000, -23_999), maximum: SIMD2(-9_000, 23_999),
                                               documentCount: 2)
        #expect(SemanticMapFraming.camera(framing: inside, wholeExtent: whole)
                == SemanticMapCamera(centre: SIMD2(-9_500, 0), halfExtent: 29_998.75))
        let reaching = SemanticMapFraming.Bounds(minimum: SIMD2(-10_000, -24_000), maximum: SIMD2(-9_000, 24_000),
                                                 documentCount: 2)
        #expect(SemanticMapFraming.camera(framing: reaching, wholeExtent: whole)
                == SemanticMapCamera(centre: SIMD2(0, 0), halfExtent: whole))
        // A slice's plane or the series graph frame at their own half-extent.
        #expect(SemanticMapFraming.camera(framing: reaching, wholeExtent: 50_000)
                == SemanticMapCamera(centre: SIMD2(-9_500, 0), halfExtent: 30_000))
    }

    /// Nothing to frame leaves the camera where it is, which the model does with a `nil`.
    @Test("Nothing in scope, no layout, or a mask for other rows frames nothing")
    func nothingInScopeFramesNothing() {
        let none = layout([(0, 0), (1_000, 1_000)], inScope: [])
        #expect(SemanticMapFraming.camera(positions: none.positions, scopeFlags: none.flags, wholeExtent: whole) == nil)
        #expect(SemanticMapFraming.camera(positions: [], scopeFlags: [], wholeExtent: whole) == nil)
        // A mask of another length was made for other rows, and names other documents.
        let set = layout([(0, 0), (1_000, 1_000)], inScope: [0, 1])
        #expect(SemanticMapFraming.camera(positions: set.positions, scopeFlags: set.flags + [0],
                                          wholeExtent: whole) == nil)
        #expect(SemanticMapFraming.bounds(positions: set.positions, scopeFlags: Array(set.flags.prefix(1))) == nil)
    }

    // MARK: Where most of a scope lies (row L189)

    /// Four documents within 400 units and two at the map's far sides: the box that holds them all is the whole map, and the
    /// gathering is the four.
    @Test("Most of a scope that lies close together is framed, and says how much of it that is")
    func mostOfAScopeIsFramed() throws {
        let set = layout([(5_000, 5_000), (5_200, 5_300), (5_400, 5_100), (5_100, 5_400), (-28_000, 0), (28_000, -27_000), (5_300, 5_300)],
                         inScope: [0, 1, 2, 3, 4, 5])
        #expect(SemanticMapFraming.camera(positions: set.positions, scopeFlags: set.flags, wholeExtent: whole)?.halfExtent == whole)
        let gathering = try #require(SemanticMapFraming.gathering(positions: set.positions, scopeFlags: set.flags, wholeExtent: whole))
        #expect(gathering.documentCount == 4 && gathering.scopedDocumentCount == 6)
        // Four within 400 units are framed as near as a reveal comes, and are all in view.
        #expect(gathering.camera.halfExtent == SemanticMapFraming.closestHalfExtent)
        let four = layout([(5_000, 5_000), (5_200, 5_300), (5_400, 5_100), (5_100, 5_400)], inScope: [0, 1, 2, 3])
        #expect(holds(four.positions, four.flags, camera: gathering.camera, aspect: 0.5, room: 0))
    }

    /// The frame may take a quarter of the map's width and no more: 15,000 of its 60,000 units. Two documents `s` apart need a
    /// frame 1.25 `s` wide, so they gather up to about 12,000 apart.
    @Test("A scope whose documents lie far apart has no gathering, and neither has an empty one")
    func aScopeFarApartHasNone() {
        func gathering(_ apart: Int16) -> SemanticMapFraming.Gathering? {
            let set = layout([(0, 0), (apart, 0), (-28_000, 20_000)], inScope: [0, 1, 2])
            return SemanticMapFraming.gathering(positions: set.positions, scopeFlags: set.flags, wholeExtent: whole)
        }
        // Two of the three are two thirds, so the near pair is what is framed, and the third is far from both.
        #expect(gathering(11_000)?.documentCount == 2)
        #expect(gathering(13_000) == nil)
        let none = layout([(0, 0), (1_000, 1_000)], inScope: [])
        #expect(SemanticMapFraming.gathering(positions: none.positions, scopeFlags: none.flags, wholeExtent: whole) == nil)
        #expect(SemanticMapFraming.gathering(positions: [], scopeFlags: [], wholeExtent: whole) == nil)
        #expect(SemanticMapFraming.gathering(positions: none.positions, scopeFlags: [0], wholeExtent: whole) == nil)
        #expect(SemanticMapFraming.gathering(positions: none.positions, scopeFlags: [0, 0], wholeExtent: 0) == nil)
    }

    // MARK: What a camera shows (row L126, #2213)

    /// A figure says by this count how much of the map it shows, so the count is worked by hand here: a view twice as
    /// wide as it is high, centred on (100, 0), reaches 200 units to either side and 100 up and down.
    @Test("A camera shows what is inside its view or on its edge, and counts the scope's documents among them")
    func aCameraCountsWhatItShows() {
        // In the middle; at a corner; a unit past the right edge; a unit below the bottom one; at the far corner; far.
        let places = layout([(100, 0), (300, 100), (301, 0), (0, -101), (-100, -100), (29_000, 21_000)],
                            inScope: [0, 2, 4])
        let camera = SemanticMapCamera(centre: SIMD2(100, 0), halfExtent: 100)
        func shown(_ flags: [UInt8]?, _ camera: SemanticMapCamera, aspect: Float) -> SemanticMapFraming.InView {
            SemanticMapFraming.inView(positions: places.positions, scopeFlags: flags, camera: camera, aspect: aspect)
        }
        let wide = shown(places.flags, camera, aspect: 2)
        #expect(wide == SemanticMapFraming.InView(documentCount: 3, placedDocumentCount: 6, scopedDocumentCount: 2))
        #expect(!wide.isWhole)
        // The same camera in a view twice as high as it is wide reaches 100 to either side and 200 up and down.
        #expect(shown(nil, camera, aspect: 0.5)
                == SemanticMapFraming.InView(documentCount: 2, placedDocumentCount: 6, scopedDocumentCount: nil))
        // Moved, but with every document still in view: the whole layout.
        #expect(shown(nil, SemanticMapCamera(centre: SIMD2(1_000, -500), halfExtent: 30_000), aspect: 1).isWhole)
        // A mask made for other rows names other documents, so it counts none of these.
        #expect(shown([0], camera, aspect: 2).scopedDocumentCount == nil)
    }

    // MARK: Over the bundled files

    /// A set of one document of the bundled map is framed where the reveal lands (`SemanticMapReveal.reveal`): the
    /// same document, the same camera, whichever door the reader came through.
    @Test("A document of the bundled map is framed where its reveal lands")
    func aBundledDocumentIsFramedWhereItsRevealLands() throws {
        let loaded = try SemanticMapFixture.load()
        let positions = Self.planePositions(loaded.map)
        let volume = try #require(loaded.index.volumes.first { $0.volumeID == "frus1961-63v06" })
        let documentID = try #require(loaded.index.documentIDs(forVolume: volume.volumeID)?.dropFirst(10).first)
        let mask = SemanticMapColouring.scopeMask(documentKeys: ["\(volume.volumeID)/\(documentID)"],
                                                  map: loaded.map, index: loaded.index, eraForVolume: { _ in nil })
        try #require(mask.documentCount == 1)
        let framed = try #require(SemanticMapFraming.camera(positions: positions, scopeFlags: mask.flags,
                                                            wholeExtent: Float(loaded.map.gridExtent)))
        let revealed = try #require(SemanticMapReveal.reveal(
            volumeID: volume.volumeID, documentID: documentID, index: loaded.index, map: loaded.map,
            clusters: loaded.mapIndex.clusters, isReadable: { _ in false }))
        #expect(framed == revealed.camera)
    }

    /// A set across volumes, on the map's plane and on the series' cross-reference graph: L77's UI-test tag, two
    /// documents of `frus1961-63v06` and one of `frus1969-76v12`, and a key with no row, which the mask counts and the
    /// frame leaves out. Every one of its documents is in view in both layouts, with the margin to spare, which is
    /// what the rule promises whatever the bundled layouts come to at a release.
    @Test("A set of the bundled map keeps all its documents in view, on the plane and on the series graph")
    func aBundledSetKeepsAllItsDocumentsInView() throws {
        let loaded = try SemanticMapFixture.load()
        let keys = ["frus1961-63v06/d1", "frus1961-63v06/d2", "frus1969-76v12/d5", "frus-uitest-absent/d1"]
        let mask = SemanticMapColouring.scopeMask(documentKeys: keys, map: loaded.map, index: loaded.index,
                                                  eraForVolume: { _ in nil })
        try #require(mask.documentCount == 3 && mask.unplacedDocumentCount == 1)

        let plane = Self.planePositions(loaded.map)
        let onPlane = try #require(SemanticMapFraming.camera(positions: plane, scopeFlags: mask.flags,
                                                             wholeExtent: Float(loaded.map.gridExtent)))
        for aspect: Float in [0.46, 1, 2.17] {
            #expect(holds(plane, mask.flags, camera: onPlane, aspect: aspect,
                          room: onPlane.halfExtent < Float(loaded.map.gridExtent) ? SemanticMapFraming.margin : 0))
        }

        let maps = try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: loaded.mapIndex)
        var graph = [SIMD2<Int16>]()
        graph.reserveCapacity(maps.layout.rowCount)
        for row in 0..<maps.layout.rowCount {
            let place = try #require(maps.layout.position(at: row))
            graph.append(SIMD2<Int16>(place.x, place.y))
        }
        // The series maps are in the map's row order, so the map's mask is the graph's as it stands.
        try #require(graph.count == mask.flags.count)
        let onGraph = try #require(SemanticMapFraming.camera(positions: graph, scopeFlags: mask.flags,
                                                             wholeExtent: Float(maps.layout.gridExtent)))
        for aspect: Float in [0.46, 1, 2.17] {
            #expect(holds(graph, mask.flags, camera: onGraph, aspect: aspect,
                          room: onGraph.halfExtent < Float(maps.layout.gridExtent) ? SemanticMapFraming.margin : 0))
        }
        // L126 (#2213): the whole graph, as the app frames it, is whole on a figure's plate, documents on the rim and all.
        #expect(SemanticMapFraming.inView(
            positions: graph, scopeFlags: mask.flags,
            camera: SemanticMapCamera(centre: .zero, halfExtent: Float(maps.layout.gridExtent)), aspect: 1_144 / 900)
            == SemanticMapFraming.InView(documentCount: graph.count, placedDocumentCount: graph.count,
                                         scopedDocumentCount: 3))
    }

    /// The thirteen days of the Cuban missile crisis, whose 304 documents reach over most of the map's height: two thirds of
    /// them lie in a patch 27 times closer than the whole map. Truman's term reaches too far to gather.
    @Test("The missile crisis's days gather on the bundled map, and Truman's term doesn't")
    func aRangeGathersAndATermNeedNot() throws {
        let loaded = try SemanticMapFixture.load()
        let positions = Self.planePositions(loaded.map)
        let maps = try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: loaded.mapIndex)
        func gathering(_ first: Int32, _ last: Int32) -> SemanticMapFraming.Gathering? {
            let mask = SemanticMapColouring.scopeMask(range: SemanticMapDateRange(first, last), dates: maps.dates,
                                                      map: loaded.map, index: loaded.index, eraForVolume: { _ in nil })
            return SemanticMapFraming.gathering(positions: positions, scopeFlags: mask.flags,
                                                wholeExtent: Float(loaded.map.gridExtent))
        }
        let day = SeriesMapArtifacts.day(year:month:day:)
        let crisis = try #require(gathering(day(1962, 10, 16), day(1962, 10, 28)))
        #expect(crisis.scopedDocumentCount == 304)
        #expect(crisis.documentCount * 3 >= 304 * 2 && crisis.documentCount < 304)
        #expect(crisis.camera.halfExtent < Float(loaded.map.gridExtent) / 20)
        #expect(gathering(day(1945, 4, 12), day(1953, 1, 19)) == nil)
    }

    /// A volume and a subseries gather as a range does (the owner's answer 968): the volume on the missile crisis comes as near
    /// as the map goes, and Reagan's subseries, whose volumes are on many subjects, five times closer than the whole map. The
    /// documents of 1950's volumes, a year on every part of the world, lie too far apart.
    @Test("The volume on the missile crisis and Reagan's subseries gather on the bundled map, and 1950's volumes don't")
    func aVolumeAndASubseriesGather() throws {
        let loaded = try SemanticMapFixture.load()
        let positions = Self.planePositions(loaded.map), extent = Float(loaded.map.gridExtent)
        func gathering(_ isInScope: (String) -> Bool) throws -> SemanticMapFraming.Gathering? {
            let volumes = Set(loaded.index.volumes.map(\.volumeID).filter(isInScope))
            try #require(!volumes.isEmpty)
            let mask = SemanticMapColouring.scopeMask(volumeIDs: volumes, map: loaded.map, index: loaded.index,
                                                      eraForVolume: { _ in nil })
            return SemanticMapFraming.gathering(positions: positions, scopeFlags: mask?.flags ?? [], wholeExtent: extent)
        }
        let crisis = try #require(try gathering { $0 == "frus1961-63v11" })
        #expect(crisis.camera.halfExtent == SemanticMapFraming.closestHalfExtent)
        #expect(crisis.documentCount * 3 >= crisis.scopedDocumentCount * 2)
        let reagan = try #require(try gathering { $0.hasPrefix("frus1981-88v") })
        #expect(reagan.scopedDocumentCount > crisis.scopedDocumentCount)
        #expect(reagan.camera.halfExtent < extent / 5)
        #expect(try gathering { $0.hasPrefix("frus1950v") } == nil)
    }

    /// The map as the app frames it is whole on a figure's plate, though its frame stops at 30,000 units and the grid's
    /// plane at 32,768; and a zoomed plate's count is of the points drawn on it: the documents that the label layer's own
    /// projection, which mirrors the points' shader, puts on the plate.
    @Test("A figure of the bundled map counts the documents whose points fall on its plate")
    func aBundledFigureCountsThePointsOnItsPlate() throws {
        let loaded = try SemanticMapFixture.load()
        let positions = Self.planePositions(loaded.map)
        let size = CGSize(width: 1_144, height: 900)
        func shown(_ camera: SemanticMapCamera) -> SemanticMapFraming.InView {
            SemanticMapFraming.inView(positions: positions, scopeFlags: nil, camera: camera,
                                      aspect: Float(size.width / size.height))
        }
        let whole = shown(SemanticMapCamera(centre: .zero, halfExtent: Float(loaded.map.gridExtent)))
        #expect(whole.isWhole && whole.documentCount == loaded.mapIndex.documentCount)

        let region = try #require(loaded.mapIndex.clusters.max { $0.documentCount < $1.documentCount })
        let camera = SemanticMapCamera(centre: SIMD2(Float(region.centreX), Float(region.centreY)), halfExtent: 3_600)
        // A hundredth of a point of rounding: a document stands on whole units, eight of them to a point here.
        let onPlate = positions.count { place in
            let point = SemanticMapLabelLayout.project(SIMD2(Float(place.x), Float(place.y)), camera: camera, size: size)
            return point.x >= -0.01 && point.x <= size.width + 0.01 && point.y >= -0.01 && point.y <= size.height + 0.01
        }
        let zoomed = shown(camera)
        #expect(zoomed.documentCount == onPlate && !zoomed.isWhole)
        #expect(onPlate >= region.documentCount / 2, "the largest region should be in view, and \(onPlate) documents are")
    }
}
