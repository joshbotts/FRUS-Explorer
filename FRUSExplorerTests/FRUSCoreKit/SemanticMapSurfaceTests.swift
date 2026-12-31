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

import Testing
import Foundation
#if !SWIFT_PACKAGE
import MetalKit
#if canImport(UIKit)
import UIKit
#endif
#endif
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

/// Whether this host has a GPU at all.
///
/// The renderer tests are *disabled* rather than failed where there is none: a machine without Metal
/// is a real condition, and a red suite there would say something false about the map. Evaluated once
/// so the three traits agree with each other.
#if !SWIFT_PACKAGE
// The app's renderer is Metal's.
private let semanticMapHasMetal = MTLCreateSystemDefaultDevice() != nil
#endif

#if canImport(UIKit)
/// An `MTKView` whose draw notifications produce nothing: #1700's condition on the Mac, made by hand
/// for a suite that runs on iOS.
///
/// In MetalKit's `enableSetNeedsDisplay` mode a dirty mark reaches the view as the layer's
/// `displayLayer:`, and the view's implementation of it is what produces the frame. On the Mac that
/// implementation merges into a dispatch source that a closed window has cancelled, so it produces
/// nothing; here it simply does nothing. `draw()` does not go through it.
#if !SWIFT_PACKAGE
// MetalKit's view, the app's surface.
private final class NotificationlessMTKView: MTKView {
    /// Takes the layer's display request and draws nothing, as the Mac's cancelled source does.
    override func display(_ layer: CALayer) {}
}
#endif
#endif

/// The map surface: the bundled loader, what a colour means, and whether anything reaches the GPU.
///
/// Version history:
///   1.0 — V-4: initial implementation
///   1.1 — V-4: adds the model/surface tests, after the map shipped drawing nothing. Every test
///         here before that pass checked the *artifact*, which was correct the whole time — the
///         defect was in the SwiftUI wiring, and the only thing watching that was my own eyes.
///   1.2 — V-4: those model tests asserted `placedCount`, which the model assigns from the array it
///         just built — a tautology that stayed green with `setPoints` stubbed out. They now read
///         the renderer's own `uploadedPointCount` and `uploadCount`. `.serialized` added: seven
///         cases drive `BundledSemanticMap`'s static state and one resets it.
///   1.3 — V-4: the map was still blank on **macOS**. The cause turned out to be the SwiftUI
///         `.sheet` — a Metal layer hosted in one draws and presents and never reaches the screen —
///         and NOT, as this entry first claimed, SwiftUI realizing the representable more than once;
///         it is realized once. The late-attach test is still replaced by one that makes several
///         views from one surface and requires every one to be born attached, because that closes a
///         real ordering hole even though it was not the macOS cause.
///   1.4 — V-4: adds the region-label layout tests. Pure functions of (clusters, camera, size), so
///         they run without a GPU — the thing this surface has repeatedly needed and not had.
///   1.5 — V-4: the on-demand rendering pass. The first draft of these cases asserted a counter
///         incremented at the *top* of `setNeedsRedraw`, which a body that had stopped marking
///         anything would still satisfy, and asserted pipeline identity through the cache's front
///         door, which holds whether or not `init?` uses it. They now read `markedViewCount` (bumped
///         per view, after the platform call) and `pipelineCompileCount` while building real
///         renderers. All three are mutation-tested: removing `camera`'s `didSet`, bypassing the
///         cache, and making the view list strong each turn one of them red.
///   1.6 — A3c (#1700): the renderer draws each frame itself, so `markedViewCount` is now
///         `drawnViewCount` (bumped per view, after `draw()`), the configuration case pins MetalKit's
///         explicit-drawing mode, and two cases are added: requests drawn on the next main-queue
///         turn, one frame per turn, and #1700's regression test, a change reaching a presented frame
///         on a view whose MetalKit draw notifications produce nothing.
///   1.7 — 2026-11-24: FRUS Explorer Light's S28a — moved into the kit's suites with the map's rules: the
///         pure tests load the bundled map through the kit by URL (`SemanticMapFixture`) and run in the
///         package, the two lasso tests with the kit's positions and no Metal gate, since they read no
///         renderer; what drives the app's loader, its model, its renderer, its view or its Info.plist
///         is Xcode's
///   1.8 — 2026-11-27: row L32 of the plan of record from 2026-11-25 (#1986) — a dated scale's ticks are
///         the same through `tickYears(for:)` as through `tickYears(min:max:)`
///   1.9 — 2026-11-30: row L77 of the plan of record from 2026-11-25 (#2120) — a scope of documents asked for
///         before the map loads (`documentScopeRequestedBeforeLoadIsApplied`)
///   2.0 — 2026-12-01: row L80 of the plan of record from 2026-11-25 (decision 376) — a set's frame on the map
///         and on the series graph: made when the set is chosen, owed while a search runs or the map loads, dropped
///         by a move first, and left alone by a scope of volumes (`aSetIsFramedWhenItIsChosen` and the three after it)
///   2.1 — 2026-12-01: row L81 of the plan of record from 2026-11-25 (decision 383) — a small scope's documents
///         marked on the map and the graph, through a slice, and a large scope's not (`aSmallScopesDocumentsAreMarked`)
///   2.2 — 2026-12-07: row Copy-3 (decision 602) — the corpus sentence's count is grouped, so
///         `corpusStatementDescribesTheBundledArtifact` reads "1,000" (re-taken under decision 9)
///   2.3 — 2026-12-22: row L166 of the plan of record from 2026-12-12 (#2320) — `bundledMapLoads` loads the map again
///         keeping the one the loader holds, where it emptied the loader under the suites beside it, and tells the new
///         load's map from the held one by its address
///   2.4 — 2026-12-25: row L179 (the owner's answer 757) — a range of dates through the model: its mask on the renderer and the
///         graph, its markers, a lasso under it, and the camera, which it leaves (`aRangeOfDatesScopesTheMaps`)
///   2.5 — 2026-12-31: row L217 (the owner's answer 1126) — one kind of source shown alone, through the model (`aKindShownAlone`)
@Suite("Semantic map surface", .serialized)
struct SemanticMapSurfaceTests {

    // MARK: - The bundled map

    #if !SWIFT_PACKAGE
    // The app's loader and its statics.
    /// Coordinates are computed *from* vectors, so a map drawn against a different generation would
    /// place every document where different vectors put it — wrong in a way no reader could detect.
    ///
    /// The loader is asked to load again and keeps the map it holds until the new load succeeds (#2320). Suites run side
    /// by side and share its one map: until L166 this test emptied the loader first, and a suite that looked for the map
    /// before the load finished found none.
    @MainActor
    @Test("The bundled map loads and pins to the same generation as the vectors")
    func bundledMapLoads() async throws {
        await BundledSemanticMap.prepare()
        let held = BundledSemanticMap.vectors
        await BundledSemanticMap.reloadForTesting()
        // Queued before this test waits, so it looks before the load finishes, as a suite beside this one may.
        let beside = Task { @MainActor in BundledSemanticMap.vectors != nil && BundledSemanticMap.index != nil }
        await BundledSemanticMap.prepare()

        #expect(BundledSemanticMap.isAvailable,
                "map unavailable: \(String(describing: BundledSemanticMap.unavailableReason))")
        #expect(await beside.value, "the loader had no map while it loaded again, so a suite beside this one finds none")
        let map = try #require(BundledSemanticMap.vectors)
        // A refused load leaves the held map in place, and the loader still says it has one. Each load maps the file
        // afresh, and the held map is alive until this line, so only a load that succeeded has another address.
        #expect(Self.address(of: map) != held.map(Self.address(of:)),
                "the load was refused, and this map is the one held before it")
        let mapIndex = try #require(BundledSemanticMap.index)
        let vectors = try #require(BundledSemanticVectors.index)

        #expect(map.documentCount == vectors.documentCount)
        #expect(mapIndex.provenanceDigest == vectors.provenance.digestHex)
        #expect(map.clusterCount == mapIndex.clusters.count)
        #expect(map.gridExtent == mapIndex.gridExtent)
    }

    /// Where a map's placements are in memory, which tells one load's map from another's while both are held.
    private static func address(of map: SemanticMapVectors) -> UInt {
        map.withPlacements { base, _ in UInt(bitPattern: base) }
    }
    #endif

    /// Every placement must sit inside the grid the artifact declares, or the renderer's framing
    /// puts documents off screen with no indication anything is wrong.
    @MainActor
    @Test("Every placement is inside the declared grid, and clusters are in range")
    func placementsAreInBounds() async throws {
        let map = try SemanticMapFixture.load().map
        let extent = Int16(clamping: map.gridExtent)

        // Corners of the row space plus a stride through the middle: a systematic error shows at the
        // ends, and a per-row check over 314,483 placements would dominate the suite.
        var rows = [0, map.documentCount - 1]
        rows += stride(from: 0, to: map.documentCount, by: max(1, map.documentCount / 500))
        for row in rows {
            let placement = try #require(map.placement(at: row), "row \(row)")
            #expect(placement.x >= -extent && placement.x <= extent, "row \(row) x")
            #expect(placement.y >= -extent && placement.y <= extent, "row \(row) y")
            if placement.cluster != SemanticMapArtifacts.unclustered {
                #expect(Int(placement.cluster) < map.clusterCount, "row \(row) cluster")
            }
        }
        #expect(map.placement(at: -1) == nil)
        #expect(map.placement(at: map.documentCount) == nil)
    }

    // MARK: - Lenses

    @MainActor
    @Test("The cluster lens dims the unclustered and cycles the rest through the palette")
    func clusterLensColours() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index

        let colours = SemanticMapColouring.indices(
            for: .cluster, map: map, index: index,
            eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        #expect(colours.count == map.documentCount)
        #expect(colours.allSatisfy { $0 < SemanticMapColouring.paletteSize })

        // Slot 0 is reserved for the unclustered 28%; a clustered document must never take it.
        for row in stride(from: 0, to: map.documentCount, by: 997) {
            let placement = try #require(map.placement(at: row))
            if placement.cluster == SemanticMapArtifacts.unclustered {
                #expect(colours[row] == 0, "row \(row) is unclustered and must use the dim slot")
            } else {
                #expect(colours[row] != 0, "row \(row) is clustered and must not use the dim slot")
            }
        }
    }

    /// The lenses that are properties of a volume must colour a volume's whole row block the same,
    /// which is also why they cost a few hundred range fills rather than 314,483 lookups.
    @MainActor
    @Test("Volume-derived lenses colour each volume's rows uniformly")
    func volumeLensesAreUniformPerVolume() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index
        let downloaded = Set(index.volumes.prefix(3).map(\.volumeID))

        let colours = SemanticMapColouring.indices(
            for: .availability, map: map, index: index,
            eraForVolume: { _ in nil }, isDownloaded: { downloaded.contains($0) })

        for volume in index.volumes.prefix(6) {
            let range = try #require(index.rows(forVolume: volume.volumeID))
            let expected: UInt8 = downloaded.contains(volume.volumeID) ? 1 : 0
            #expect(range.allSatisfy { colours[$0] == expected }, "\(volume.volumeID) rows")
        }
    }

    @MainActor
    @Test("The era lens bands by the app's own CoverageEra")
    func eraLensUsesCoverageEra() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index

        let colours = SemanticMapColouring.indices(
            for: .era, map: map, index: index,
            eraForVolume: { $0 == index.volumes[0].volumeID ? .coldWar : .pre1900 },
            isDownloaded: { _ in false })
        let first = try #require(index.rows(forVolume: index.volumes[0].volumeID))
        #expect(colours[first.lowerBound] == UInt8(CoverageEra.coldWar.rawValue))
        let second = try #require(index.rows(forVolume: index.volumes[1].volumeID))
        #expect(colours[second.lowerBound] == UInt8(CoverageEra.pre1900.rawValue))
    }

    /// An ordered variable drawn with a categorical palette is the commonest way a map lies about
    /// its data, so the two are deliberately different ramps.
    @Test("Each lens supplies a full palette, and era's is a ramp rather than categorical hues")
    func palettesAreLensAppropriate() {
        for lens in SemanticMapLens.allCases {
            let palette = SemanticMapColouring.palette(for: lens)
            #expect(palette.count == SemanticMapColouring.paletteSize, "\(lens.rawValue) palette")
            #expect(palette.allSatisfy { $0.w > 0 && $0.w <= 1 }, "\(lens.rawValue) alpha")
            #expect(!lens.displayName.isEmpty)
            #expect(!lens.legend.isEmpty)
        }
        // The era ramp moves monotonically in red across its used slots; a categorical palette would
        // not.
        let era = SemanticMapColouring.palette(for: .era)
        #expect(era[0].x < era[CoverageEra.allCases.count - 1].x)
    }

    // MARK: - The model, and the defect it was extracted for

    #if !SWIFT_PACKAGE
    // The app's model, its renderer and its MetalKit view.
    /// The test that would have caught the blank map — on its second attempt.
    ///
    /// The screen shipped with the renderer built inside the representable, which wrote SwiftUI state
    /// during a view update; nothing was ever uploaded. Every check on the *artifact* was already
    /// green, so the missing question was whether the artifact reached a GPU buffer.
    ///
    /// **The first version of this test did not ask it.** It asserted `model.placedCount`, which the
    /// model assigns from the array it has just built, one statement after `setPoints` and with no
    /// dependency on it — stub `setPoints` to an empty body and every assertion stayed green over a
    /// blank screen. `uploadedPointCount` reads through the renderer's `pointBuffer`, which is what
    /// `draw(in:)` gates on, so it fails both an empty `setPoints` and a `makeBuffer` returning nil.
    @MainActor
    @Test("Preparing the model uploads every document into the vertex buffer",
          .enabled(if: semanticMapHasMetal))
    func modelUploadsEveryDocument() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)

        let model = SemanticMapModel()
        #expect(model.renderer != nil, "the renderer is built in init, before any view can exist")
        #expect(model.placedCount == 0, "but nothing is uploaded until prepare runs")

        await model.prepare(eraForVolume: { _ in nil }, isDownloaded: { _ in false })

        #expect(model.unavailable == nil,
                "prepare reported: \(model.unavailable ?? "")")
        let renderer = try #require(model.renderer)
        #expect(renderer.uploadedPointCount == map.documentCount,
                "every placement must reach the vertex buffer")
        #expect(renderer.uploadCount == 1)
        // Separately: the extraction loop read one point per placement.
        #expect(model.placedCount == map.documentCount)
    }

    /// Idempotence matters because `.task` re-runs on identity changes, and re-uploading 314,483
    /// points on every appearance would be a visible stall.
    ///
    /// It needs `uploadCount`, not `placedCount` or even `uploadedPointCount`: a full re-upload of
    /// the same corpus leaves both of those identical, so neither can tell the two apart. The first
    /// version of this test asserted a number that is invariant under the thing it claimed to detect.
    @MainActor
    @Test("Preparing twice keeps one renderer and uploads only once",
          .enabled(if: semanticMapHasMetal))
    func modelPrepareIsIdempotent() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)

        let model = SemanticMapModel()
        await model.prepare(eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let first = try #require(model.renderer)
        // Without this the two assertions below hold trivially when nothing ever loaded.
        #expect(first.uploadedPointCount == map.documentCount)
        #expect(first.uploadCount == 1)

        await model.prepare(eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        #expect(model.renderer === first)
        #expect(first.uploadCount == 1, "the second prepare must not re-upload")
        #expect(first.uploadedPointCount == map.documentCount)
    }

    /// The macOS regression test, reproduced headlessly.
    ///
    /// The map was blank on macOS because SwiftUI realized the representable **more than once** — a
    /// `.sheet` is where that happens — and connection depended on a later `updateNSView` landing on
    /// the right instance. It landed on the wrong one, so the visible `MTKView` kept `delegate ==
    /// nil`; an `MTKView` with no delegate never draws, so its layer had no contents and the sheet's
    /// white showed through.
    ///
    /// No unit test can call `updateNSView` (`Context` is not constructible), and there is no macOS
    /// test host. But the *seam* is reproducible: create the view more than once from one surface,
    /// as SwiftUI does, and require that **every** view is usable. Under the old shape the first one
    /// came back with no delegate.
    @MainActor
    @Test("Every view the surface creates is born attached, however many it makes",
          .enabled(if: semanticMapHasMetal))
    func everyRealizationIsBornAttached() async throws {
        let model = SemanticMapModel()
        let surface = SemanticMapSurface(model: model)
        let renderer = try #require(model.renderer)

        // Three realizations: the discarded measurement pass, the real one, and a rebuild.
        let views = [surface.makeMap(), surface.makeMap(), surface.makeMap()]
        for (index, view) in views.enumerated() {
            #expect(view.delegate === renderer, "view \(index) was created without a delegate")
            #expect(view.device === renderer.device, "view \(index) must share the pipeline's device")
        }

        // And loading later must not disturb any of them — whichever one SwiftUI composited.
        await model.prepare(eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        for (index, view) in views.enumerated() {
            surface.attach(to: view)
            #expect(view.delegate === renderer, "view \(index) lost its delegate")
        }
    }

    /// The view's configuration decides whether a frame is ever produced, and none of it is checked
    /// by the compiler.
    ///
    /// `colorPixelFormat` is the sharp one: it must equal the format the pipeline was built for, in
    /// another file, or every draw call fails at validation. Both now read one constant, and this is
    /// what holds them together.
    @MainActor
    @Test("The MTKView draws on demand, in the pipeline's own pixel format",
          .enabled(if: semanticMapHasMetal))
    func surfaceConfiguresOnDemandDrawing() throws {
        let view = SemanticMapSurface(model: SemanticMapModel()).makeMap()
        #expect(view.colorPixelFormat == SemanticMapRenderer.pixelFormat)
        #expect(view.isPaused, "a free-running display link redraws a still image 60 times a second")
        #expect(!view.enableSetNeedsDisplay, """
            MetalKit's draw notifications are not how the map draws: on the Mac they run through a \
            dispatch source a closed window cancels, and the map froze after its window was \
            reopened (#1700). The renderer calls draw() itself.
            """)
        #expect(view.preferredFramesPerSecond > 0)
    }

    /// On-demand drawing has one failure mode and it is total: a mutator that does not ask for a
    /// frame leaves the map frozen at whatever it last drew. The renderer counts the views it draws —
    /// per view, immediately after `draw()` — and this drives each mutator in turn. A deleted `didSet`
    /// fails here rather than reaching a reader as a map that will not pan.
    ///
    /// `drawPendingFrame()` draws only a frame a request left pending, so calling it here, rather than
    /// waiting for the main queue to, cannot make a mutator that asked for nothing look as if it had.
    /// The frame the view's registration asked for is drawn first, so the first mutator cannot ride
    /// on it.
    @MainActor
    @Test("Every mutator asks for a frame, and the view is on the redraw list",
          .enabled(if: semanticMapHasMetal))
    func mutatorsRequestARedraw() throws {
        let model = SemanticMapModel()
        let renderer = try #require(model.renderer)
        let view = SemanticMapSurface(model: model).makeMap()
        #expect(renderer.attachedViewCount == 1, "an unregistered view is never drawn")
        renderer.drawPendingFrame()

        var seen = renderer.drawnViewCount
        func expectRequest(_ what: String, _ change: () -> Void) {
            change()
            renderer.drawPendingFrame()
            #expect(renderer.drawnViewCount > seen, "\(what) asked for no frame")
            seen = renderer.drawnViewCount
        }

        expectRequest("panning") { renderer.pan(by: CGSize(width: 10, height: 10)) }
        expectRequest("zooming") { renderer.zoom(by: 1.5) }
        expectRequest("framing") { renderer.frameAll(extent: 1000) }
        expectRequest("resizing") {
            renderer.mtkView(view, drawableSizeWillChange: CGSize(width: 800, height: 400))
        }
        expectRequest("point size") { renderer.pointSize = 4 }
        expectRequest("uploading points") {
            renderer.setPoints([.init(position: SIMD2<Int16>(0, 0), colourIndex: 0, flags: 0)])
        }
        expectRequest("recolouring") { renderer.setColourIndices([1]) }
        expectRequest("repalettising") { renderer.setPalette(SemanticMapRenderer.defaultPalette) }
        expectRequest("scoping") { renderer.setScopeFlags([1]) }
        expectRequest("clearing the scope") { renderer.setScopeFlags([]) }
    }

    /// A surface can produce several views, and the renderer keeps all of them rather than the last.
    ///
    /// **Not because multiplicity was measured** — entry 1.3 above records the opposite, that the
    /// representable is realized once and that the macOS blank was the sheet — but because the two
    /// failures are not symmetrical: a redundant view costs one `draw()` on something `draw(in:)`
    /// skips, while a single slot holding the wrong instance costs a map that never redraws.
    @MainActor
    @Test("A second realization joins the redraw list rather than replacing the first",
          .enabled(if: semanticMapHasMetal))
    func everyRealizationJoinsTheRedrawList() throws {
        let model = SemanticMapModel()
        let renderer = try #require(model.renderer)
        let surface = SemanticMapSurface(model: model)
        let first = surface.makeMap()
        let second = surface.makeMap()
        #expect(renderer.attachedViewCount == 2)
        // Re-asserting an existing attachment must not add a duplicate.
        surface.attach(to: first)
        surface.attach(to: second)
        #expect(renderer.attachedViewCount == 2)
        #expect(first.delegate === renderer)
        #expect(second.delegate === renderer)

        // Both are drawn, not just the last one registered — the property the list exists for.
        renderer.drawPendingFrame()
        let before = renderer.drawnViewCount
        renderer.pointSize = 3
        renderer.drawPendingFrame()
        #expect(renderer.drawnViewCount == before + 2, "a frame must reach every live view")
    }

    /// The frame a request asks for is drawn on the next main-queue turn, with nothing calling
    /// `drawPendingFrame()` — the path every reader's pan takes — and requests made in one turn share
    /// it, as MetalKit's own source coalesced its merges. A load asks four times in a row; drawing
    /// each request on the spot would draw the corpus four times and wait on four drawables.
    @MainActor
    @Test("A request is drawn on the next main-queue turn, and requests in one turn share it",
          .enabled(if: semanticMapHasMetal))
    func requestsAreDrawnOnTheNextTurn() async throws {
        let model = SemanticMapModel()
        let renderer = try #require(model.renderer)
        let view = SemanticMapSurface(model: model).makeMap()
        await Self.mainQueueTurn()
        let before = renderer.drawnViewCount

        renderer.pan(by: CGSize(width: 5, height: 0))
        renderer.zoom(by: 1.2)
        renderer.pointSize = 3
        #expect(renderer.drawnViewCount == before, "a request must wait for its turn, not draw on the spot")
        await Self.mainQueueTurn()
        #expect(renderer.drawnViewCount == before + 1, """
            Three requests in one turn drew \(renderer.drawnViewCount - before) frame(s); they share one.
            """)
        withExtendedLifetime(view) {}
    }

    /// #1700's regression test: a change made after MetalKit's draw notifications have stopped still
    /// reaches a presented frame.
    ///
    /// On the Mac the notifications stop for good when the map's window closes, because
    /// `-[MTKView _windowWillClose:]` cancels the dispatch source a dirty mark goes through, and
    /// SwiftUI then reopens the same window with the same view. iOS has no such close and the suite
    /// runs on iOS, so the condition is made by hand: a view whose `displayLayer:` does nothing,
    /// configured exactly as the map's is (`SemanticMapSurface.configure`) and hosted in a real window
    /// so that `draw(in:)` has a drawable. Under the code before the fix, which marked the view dirty
    /// and left the frame to that path, the first frame and the pan's both stopped at the layer and
    /// this failed; the renderer now calls `draw()`, which does not go through it. The control, the
    /// same old code with an ordinary `MTKView`, presented both frames, so it is the dead path the
    /// test fails on and not the window it draws in.
    @MainActor
    @Test("A change after MetalKit's draw notifications have stopped still reaches a presented frame",
          .enabled(if: semanticMapHasMetal))
    func aChangeAfterTheNotificationsStopStillPresents() async throws {
        #if canImport(UIKit)
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to draw in")
        let model = SemanticMapModel()
        let renderer = try #require(model.renderer)
        let view = NotificationlessMTKView(
            frame: CGRect(x: 0, y: 0, width: 240, height: 160), device: renderer.device)
        SemanticMapSurface(model: model).configure(view)
        let window = UIWindow(windowScene: scene)
        window.frame = view.frame
        window.addSubview(view)
        window.isHidden = false
        window.layoutIfNeeded()
        defer {
            window.isHidden = true
            view.removeFromSuperview()
        }
        renderer.setPoints([.init(position: SIMD2<Int16>(0, 0), colourIndex: 0, flags: 0)])

        let first = await Self.presentedFrameCount(after: 0, on: renderer)
        #expect(first > 0, "the map's first frame never reached a drawable")

        renderer.pan(by: CGSize(width: 24, height: 0))
        #expect(await Self.presentedFrameCount(after: first, on: renderer) > first, """
            A pan after the draw notifications stopped reached no drawable: the points stay where \
            they were while the labels move, which is #1700.
            """)
        #else
        Issue.record("the regression test hosts its view in a UIKit window")
        #endif
    }

    /// Waits until the main queue has run everything queued before this call, which includes any
    /// frame a request asked for.
    @MainActor
    private static func mainQueueTurn() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.main.async { continuation.resume() }
        }
    }

    /// Waits, for two seconds at most, until the renderer has presented more than `count` frames,
    /// and returns how many it has.
    ///
    /// A wait rather than one main-queue turn, so the regression test asks only whether a frame
    /// arrives, not when: MetalKit's own path draws at the next Core Animation commit, which can
    /// come after that turn, and the control run that keeps that path alive must be able to pass.
    @MainActor
    private static func presentedFrameCount(after count: Int, on renderer: SemanticMapRenderer) async -> Int {
        let deadline = ContinuousClock.now + .seconds(2)
        while renderer.presentedFrameCount <= count, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(10))
        }
        return renderer.presentedFrameCount
    }

    /// The list holds views weakly, and the doc comment says a strong reference "would close a cycle
    /// around every window the map opens". That claim had no test: a `WeakView` holding its view
    /// strongly leaks a `MTKView` — and its drawable — per window, and nothing would have noticed.
    @MainActor
    @Test("A released view leaves the redraw list", .enabled(if: semanticMapHasMetal))
    func releasedViewsLeaveTheRedrawList() throws {
        let model = SemanticMapModel()
        let renderer = try #require(model.renderer)
        let surface = SemanticMapSurface(model: model)
        let kept = surface.makeMap()

        weak var released: MTKView?
        do {
            let temporary = surface.makeMap()
            released = temporary
            #expect(renderer.attachedViewCount == 2)
        }
        #expect(released == nil, "the list is holding the view strongly — one leak per window")
        #expect(renderer.attachedViewCount == 1)
        #expect(kept.delegate === renderer)
    }

    /// The renderer is constructed more often than it is used — a `@State` initial-value expression
    /// runs on every initialisation of the view struct, and SwiftUI throws the duplicates away after
    /// the shader has already been compiled.
    ///
    /// **This drives the renderer's own initialiser, not the cache's front door**, because the
    /// regression it exists for is `init?` going back to compiling inline: two calls to
    /// `pipeline(for:)` would return the same object either way. `pipelineCompileCount` is the only
    /// observation that separates them — two renderers both succeed whether or not a shader was built
    /// twice.
    @MainActor
    @Test("Building several renderers compiles the shader once",
          .enabled(if: semanticMapHasMetal))
    func pipelineIsCompiledOncePerDevice() throws {
        let device = try #require(MTLCreateSystemDefaultDevice())
        // Warm the cache first: the count is process-wide and other cases in this suite build
        // renderers, so only the DELTA over renderers built here is a claim about anything.
        _ = SemanticMapRenderer(device: device)
        let before = SemanticMapRenderer.pipelineCompileCount

        let first = try #require(SemanticMapRenderer(device: device))
        let second = try #require(SemanticMapRenderer(device: device))
        #expect(first !== second, "the test must be building two renderers for the count to mean anything")
        #expect(SemanticMapRenderer.pipelineCompileCount == before, """
            Building two renderers compiled the shader \
            \(SemanticMapRenderer.pipelineCompileCount - before) more time(s). Every discarded \
            view-struct initialisation pays that cost.
            """)
    }

    /// The model decodes placements by hand from the raw block for speed; `SemanticMapVectors`
    /// decodes them through `placement(at:)`. Two decoders over one byte layout, and until now only
    /// the second had a test — so a sign error or a swapped offset in the one that actually feeds the
    /// GPU would have gone unnoticed.
    @MainActor
    @Test("The model's hand decode agrees with the reader's", .enabled(if: semanticMapHasMetal))
    func handDecodeMatchesReader() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)

        var decoded: [(x: Int16, y: Int16)] = []
        map.withPlacements { base, count in
            for row in stride(from: 0, to: count, by: 1_499) {
                let offset = row * SemanticMapArtifacts.bytesPerDocument
                decoded.append((
                    x: Int16(bitPattern: base.loadUnaligned(
                        fromByteOffset: offset, as: UInt16.self).littleEndian),
                    y: Int16(bitPattern: base.loadUnaligned(
                        fromByteOffset: offset + 2, as: UInt16.self).littleEndian)))
            }
        }
        #expect(decoded.count > 100)
        for (index, sample) in decoded.enumerated() {
            let row = index * 1_499
            let reference = try #require(map.placement(at: row), "row \(row)")
            #expect(sample.x == reference.x, "row \(row) x")
            #expect(sample.y == reference.y, "row \(row) y")
        }
    }
    #endif

    // MARK: - Region labels

    /// The label layer has to land text on the same pixels a point lands on, so its projection is
    /// pinned to the shader's rule: `(grid - centre) / scale`, y up, [-1,1] across the viewport.
    @Test("A region at the camera's centre is drawn at the centre of the view")
    func projectionCentres() {
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 30_000)
        let size = CGSize(width: 400, height: 200)
        let middle = SemanticMapLabelLayout.project(SIMD2<Float>(0, 0), camera: camera, size: size)
        #expect(abs(middle.x - 200) < 0.001)
        #expect(abs(middle.y - 100) < 0.001)

        // Aspect is applied to the horizontal half-extent, so on a 2:1 viewport the grid's own
        // half-height reaches the top edge while its half-width reaches only the middle of the right.
        let top = SemanticMapLabelLayout.project(SIMD2<Float>(0, 30_000), camera: camera, size: size)
        #expect(abs(top.y) < 0.001, "y is flipped: grid up is view down")
        let right = SemanticMapLabelLayout.project(
            SIMD2<Float>(30_000, 0), camera: camera, size: size)
        #expect(abs(right.x - 300) < 0.001)
    }

    /// Panning must move the names with the points, or the map lies about what it is naming.
    @Test("Moving the camera moves the labels the opposite way")
    func projectionFollowsCamera() {
        let size = CGSize(width: 400, height: 400)
        let origin = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 30_000)
        let moved = SemanticMapCamera(centre: SIMD2<Float>(15_000, 0), halfExtent: 30_000)
        let before = SemanticMapLabelLayout.project(SIMD2<Float>(0, 0), camera: origin, size: size)
        let after = SemanticMapLabelLayout.project(SIMD2<Float>(0, 0), camera: moved, size: size)
        #expect(after.x < before.x, "camera moved right, so the region moves left on screen")

        // Zooming in spreads two regions apart.
        let close = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 15_000)
        let wideGap = abs(
            SemanticMapLabelLayout.project(SIMD2<Float>(10_000, 0), camera: origin, size: size).x
            - before.x)
        let closeGap = abs(
            SemanticMapLabelLayout.project(SIMD2<Float>(10_000, 0), camera: close, size: size).x
            - before.x)
        #expect(closeGap > wideGap)
    }

    /// 179 regions and room for two dozen names: the rule is rank by size, then drop anything that
    /// collides with a name already placed. Ranking by size rather than proximity is what keeps the
    /// labelling stable while panning.
    @Test("Crowded regions yield one label, and the largest region wins it")
    func labelsResolveCrowding() {
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 30_000)
        let size = CGSize(width: 400, height: 400)
        let crowd = [
            makeCluster(id: 1, terms: ["small", "one"], x: 0, y: 0, documents: 100),
            makeCluster(id: 2, terms: ["big", "two"], x: 60, y: 60, documents: 9_000),
            makeCluster(id: 3, terms: ["far", "three"], x: 20_000, y: 0, documents: 500),
        ]
        let labels = SemanticMapLabelLayout.labels(for: crowd, camera: camera, size: size)
        #expect(labels.count == 2, "the two overlapping regions must collapse to one name")
        #expect(labels.first?.id == 2, "and the larger of them keeps it")
        #expect(labels.contains { $0.id == 3 })
        #expect(labels.allSatisfy { $0.text.split(separator: " ").count == 2 })
    }

    /// A name for a region nobody can see is noise, and the limit is what keeps the map readable.
    @Test("Off-screen regions are dropped and the count is capped")
    func labelsCullAndCap() {
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 1_000)
        let size = CGSize(width: 400, height: 400)
        let offScreen = [makeCluster(id: 9, terms: ["gone"], x: 25_000, y: 0, documents: 5_000)]
        #expect(SemanticMapLabelLayout.labels(for: offScreen, camera: camera, size: size).isEmpty)

        // Spread apart, and kept clear of the edges: a centre near the edge is pulled inward by the
        // clamp, and three of those pulled to the same edge would collide and be dropped — which is
        // the clamp working, not the cap, and would make this test measure the wrong thing.
        let many = (0..<60).map { index in
            makeCluster(id: index, terms: ["t\(index)"],
                        x: -500 + index * 17, y: (index % 2 == 0) ? -900 : 900,
                        documents: 1_000 - index)
        }
        let capped = SemanticMapLabelLayout.labels(
            for: many, camera: camera, size: size, limit: 5, spacing: 1)
        #expect(capped.count == 5)
        #expect(capped.map(\.id) == [0, 1, 2, 3, 4], "the largest five, in size order")

        #expect(SemanticMapLabelLayout.labels(
            for: many, camera: camera, size: .zero).isEmpty, "no view, no labels")
    }

    /// A name running off the edge is worse than a name nudged inward — the first build drew
    /// "srael israeli" and a truncated "seward dayton" against the viewport edges.
    @Test("Labels near an edge are pulled inside the view")
    func labelsStayInsideTheView() {
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 10_000)
        let size = CGSize(width: 400, height: 400)
        // Centres hard against each edge of the visible grid.
        let edges = [
            makeCluster(id: 1, terms: ["left"], x: -10_000, y: 0, documents: 900),
            makeCluster(id: 2, terms: ["right"], x: 10_000, y: 0, documents: 800),
            makeCluster(id: 3, terms: ["top"], x: 0, y: 10_000, documents: 700),
            makeCluster(id: 4, terms: ["bottom"], x: 0, y: -10_000, documents: 600),
        ]
        let labels = SemanticMapLabelLayout.labels(for: edges, camera: camera, size: size)
        #expect(labels.count == 4)
        for label in labels {
            #expect(label.position.x > 0 && label.position.x < size.width, "\(label.text) x")
            #expect(label.position.y > 0 && label.position.y < size.height, "\(label.text) y")
        }
        // The clamp must not smuggle two names on top of each other.
        for (index, label) in labels.enumerated() {
            for other in labels.dropFirst(index + 1) {
                let gap = hypot(label.position.x - other.position.x,
                                label.position.y - other.position.y)
                #expect(gap >= SemanticMapLabelLayout.defaultSpacing,
                        "\(label.text) and \(other.text) collide after clamping")
            }
        }
    }

    /// Row L189 (#2380): centers 72 points apart keep two names clear at the standard text size, where a name is about that
    /// wide. At the first accessibility size a name is about 130, and the names ran together.
    @Test("Measured names keep clear of one another by their own size, and each is whole inside the view")
    func measuredNamesKeepClear() {
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 10_000)
        // Fifty of the map's units to a point: two regions 100 points apart, and one at the view's near edge.
        let size = CGSize(width: 400, height: 400)
        let regions = [
            makeCluster(id: 1, terms: ["berlin"], x: 0, y: 0, documents: 900),
            makeCluster(id: 2, terms: ["soviet"], x: 5_000, y: 0, documents: 800),
            makeCluster(id: 3, terms: ["edge"], x: -9_900, y: 8_000, documents: 700),
        ]
        func labels(_ width: CGFloat, _ height: CGFloat = 20) -> [SemanticMapLabel] {
            SemanticMapLabelLayout.labels(for: regions, camera: camera, size: size,
                                          measure: { _ in CGSize(width: width, height: height) })
        }
        // At 96 points each there are 4 between the two, the least there may be. At 97 the larger region keeps its name.
        #expect(labels(96).map(\.id) == [1, 2, 3])
        #expect(labels(97).map(\.id) == [1, 3])
        #expect(labels(130).map(\.id) == [1, 3])
        for width: CGFloat in [40, 96, 130, 300] {
            for label in labels(width) {
                #expect(label.position.x - width / 2 >= 4 && label.position.x + width / 2 <= size.width - 4, "\(width): \(label)")
                #expect(label.position.y - 10 >= 4 && label.position.y + 10 <= size.height - 4, "\(width): \(label)")
            }
        }
        // One wider than the view stands in its middle, and leaves room for no other on its line.
        #expect(labels(500).map(\.position.x) == [200, 200])
        // A host that measures nothing keeps the rule of the centers.
        #expect(SemanticMapLabelLayout.labels(for: regions, camera: camera, size: size).map(\.id) == [1, 2, 3])
    }

    // MARK: - Picking

    /// A tap resolved through a slightly different rule than the one that drew the point would select
    /// the document *next to* the reader's finger — wrongness that reads as imprecision, not a bug.
    /// So the inverse is pinned against the forward projection rather than derived again.
    @Test("Unprojecting a projected point returns the same grid coordinate")
    func unprojectInvertsProject() {
        let cameras = [
            SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: 30_000),
            SemanticMapCamera(centre: SIMD2<Float>(-12_000, 4_500), halfExtent: 3_000),
        ]
        let sizes = [CGSize(width: 400, height: 400), CGSize(width: 900, height: 300),
                     CGSize(width: 300, height: 900)]
        let grids = [SIMD2<Float>(0, 0), SIMD2<Float>(7_500, -2_500), SIMD2<Float>(-14_000, 9_000)]
        for camera in cameras {
            for size in sizes {
                for grid in grids {
                    let round = SemanticMapLabelLayout.unproject(
                        SemanticMapLabelLayout.project(grid, camera: camera, size: size),
                        camera: camera, size: size)
                    #expect(abs(round.x - grid.x) < 1, "x for \(grid) at \(size)")
                    #expect(abs(round.y - grid.y) < 1, "y for \(grid) at \(size)")
                }
            }
        }
    }

    /// Tapping a document must select that document — and tapping empty map must select nothing,
    /// because a pick that always returns *something* would hand the reader an arbitrary document
    /// from across the corpus and call it a result.
    @MainActor
    @Test("A tap selects the document under it, and empty map selects nothing")
    func pickingFindsTheNearestDocument() async throws {
        let map = try SemanticMapFixture.load().map
        let size = CGSize(width: 600, height: 600)
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0),
                                       halfExtent: Float(map.gridExtent))
        // Picking scans what is DRAWN. In map mode that is the artifact's own placements, which the
        // kit reads as the model's `mapPoints(from:)` does (`pickingFindsTheNearestDocument` holds
        // the two equal in Xcode).
        let positions = SemanticMapPicking.positions(of: map)
        #if !SWIFT_PACKAGE
        // The model's own decode of the plane, which `setSlice(axis: nil)` restores the map from, is
        // the kit's, row for row.
        #expect(SemanticMapModel.mapPoints(from: map).map(\.position) == positions)
        #endif

        // Aim at a document the artifact actually holds, and require that one back.
        let target = try #require(map.placement(at: 12_345))
        let onScreen = SemanticMapLabelLayout.project(
            SIMD2<Float>(Float(target.x), Float(target.y)), camera: camera, size: size)
        let hit = try #require(SemanticMapPicking.hit(
            at: onScreen, positions: positions, camera: camera, size: size))
        #expect(hit.position.x == Float(target.x))
        #expect(hit.position.y == Float(target.y))

        // Far outside the grid there is nothing to select, however generous the radius.
        let empty = SemanticMapLabelLayout.project(
            SIMD2<Float>(Float(map.gridExtent) * 4, Float(map.gridExtent) * 4),
            camera: camera, size: size)
        #expect(SemanticMapPicking.hit(at: empty, positions: positions, camera: camera, size: size) == nil)
    }

    /// The provenance lens is per-VOLUME data on a per-DOCUMENT map, so the two things that can go
    /// wrong are a volume taking the wrong category and a volume with no data taking someone else's.
    /// Slot 0 is reserved for absence precisely because the first category is the largest — a missing
    /// volume defaulting to slot 0-as-a-category would have been absorbed by `centralDecimalFile`
    /// without a trace.
    @MainActor
    @Test("The provenance lens colours by category, and absence keeps its own slot")
    func provenanceLensColoursByCategory() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index

        // Two volumes with known, different categories, and one with none.
        let volumes = Array(index.volumes.prefix(2).map(\.volumeID))
        let lookup: [String: SourceProvenanceCategory] = [
            volumes[0]: .presidentialLibrary,
            volumes[1]: .lotFile,
        ]
        let colours = SemanticMapColouring.indices(
            for: .provenance, map: map, index: index,
            eraForVolume: { _ in nil }, isDownloaded: { _ in false },
            provenanceForVolume: { lookup[$0] })

        let categories = SourceProvenanceCategory.allCases
        let libraryslot = UInt8(1 + (try #require(categories.firstIndex(of: .presidentialLibrary))))
        let lotSlot = UInt8(1 + (try #require(categories.firstIndex(of: .lotFile))))
        #expect(libraryslot != lotSlot, "two categories must not share a slot")

        let first = try #require(index.rows(forVolume: volumes[0]))
        #expect(first.allSatisfy { colours[$0] == libraryslot })
        let second = try #require(index.rows(forVolume: volumes[1]))
        #expect(second.allSatisfy { colours[$0] == lotSlot })

        // Every other volume has no category and must take slot 0 — not the first category's slot.
        let uncovered = try #require(index.volumes.last?.volumeID)
        if !volumes.contains(uncovered) {
            let rows = try #require(index.rows(forVolume: uncovered))
            #expect(rows.allSatisfy { colours[$0] == 0 })
        }
        #expect(UInt8(1 + (try #require(categories.firstIndex(of: .centralDecimalFile)))) != 0)

        // The palette must actually distinguish what the slots separate, and the legend must name
        // every slot the colouring can produce — a swatch with no name is decoration.
        let palette = SemanticMapColouring.palette(for: .provenance)
        #expect(palette.count == SemanticMapColouring.paletteSize)
        #expect(palette[Int(libraryslot)] != palette[Int(lotSlot)])
        #expect(SemanticMapLens.provenance.legend.count == categories.count + 1)
        #expect(colours.allSatisfy { Int($0) < SemanticMapLens.provenance.legend.count })
    }

    /// A lens whose data the build does not carry is withheld rather than drawn empty — the
    /// `supportsVolumeScope` posture. Nothing else in the app would notice a provenance lens that
    /// painted all 552 volumes "no source notes".
    @Test("The provenance lens is withheld when the artifact has no per-volume table")
    func provenanceLensNeedsItsTable() {
        #expect(SemanticMapLens.provenance.isAvailable(volumeProvenance: nil) == false)
        #expect(SemanticMapLens.provenance.isAvailable(volumeProvenance: []) == false)
        let table = [VolumeProvenance(volumeId: "frus1952-54v01", decade: 1950,
                                      totalNotes: 3, counts: ["lotFile": 3])]
        #expect(SemanticMapLens.provenance.isAvailable(volumeProvenance: table))
        // The three that read data every build carries are never withheld.
        for lens in [SemanticMapLens.cluster, .era, .availability] {
            #expect(lens.isAvailable(volumeProvenance: nil))
        }
    }

    /// Every colour a lens hands out must have a name under the map, or it is decoration.
    ///
    /// **The first version of this test asserted `legend.count <= paletteSize` and called that
    /// coverage.** It is the opposite: it passes for a lens that names one of sixteen colours, which
    /// is exactly what `cluster` does. Coverage is now checked against the slots the colouring
    /// ACTUALLY produces over the real artifact, and a lens that cannot name them all must say so
    /// through `namesEveryColour` rather than quietly under-naming.
    @MainActor
    @Test("Every lens names every colour it hands out, or declares that it cannot")
    func legendsCoverTheirPalettes() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index
        let byVolume = try SemanticMapFixture.provenanceByVolume()
        let dominant = SemanticMapVolumes.dominantProvenance(byVolume: byVolume)
        let downloaded = Set(index.volumes.prefix(5).map(\.volumeID))

        for lens in SemanticMapLens.allCases {
            let legend = lens.legend
            #expect(!legend.isEmpty, "\(lens.displayName) has no legend at all")
            #expect(legend.allSatisfy { !$0.isEmpty })
            #expect(legend.count <= SemanticMapColouring.paletteSize)

            // Two legend entries in one colour is a key that cannot be used.
            #if SWIFT_PACKAGE
            // A swatch is its palette entry made opaque: the app's `swatch` draws it as SwiftUI's Color.
            let palette = SemanticMapColouring.palette(for: lens)
            let swatches = (0..<legend.count).map { "\(palette[$0].x) \(palette[$0].y) \(palette[$0].z)" }
            #expect(Set(swatches).count == swatches.count,
                    "\(lens.displayName) draws two legend entries in the same colour")
            #else
            let swatches = (0..<legend.count).map { SemanticMapSpikeView.swatch(lens: lens, slot: $0) }
            #expect(Set(swatches.map { "\($0)" }).count == swatches.count,
                    "\(lens.displayName) draws two legend entries in the same colour")
            #endif

            // The slots this lens really produces, over the shipped artifact.
            let colours = SemanticMapColouring.indices(
                for: lens, map: map, index: index,
                eraForVolume: { CoverageEra.bucket(year: Int($0.dropFirst(4).prefix(4)) ?? 1950) },
                isDownloaded: { downloaded.contains($0) },
                provenanceForVolume: { dominant[$0] })
            let used = Set(colours)
            #expect(!used.isEmpty)

            if lens.namesEveryColour {
                let unnamed = used.filter { Int($0) >= legend.count }.sorted()
                #expect(unnamed.isEmpty, """
                    \(lens.displayName) paints slots \(unnamed) that its legend does not name — \
                    a colour on screen with no key.
                    """)
            } else {
                // The escape hatch has to be earned: a lens claiming it cannot name its colours must
                // actually use more of them than it names, and must carry a caption that says so.
                #expect(used.count > legend.count,
                        "\(lens.displayName) says it cannot name its colours, but it names them all")
                #expect(lens.caption(namesRegions: false) != nil && lens.caption(namesRegions: true) != nil,
                        "\(lens.displayName) under-names its colours and offers no explanation")
            }
        }
    }

    /// #1543: the provenance lens names eleven categories and "too few source notes", each in its
    /// own colour. The Subject-Numeric File is the second category and takes the third blue,
    /// between the decimal file's and "Previously Published"; the two central-file colours the
    /// lens already had do not move, so a reader's memory of them still holds.
    @Test("The provenance legend has twelve entries, each in its own colour, and keeps the two old blues")
    @MainActor
    func provenanceLegendHasTwelveColours() throws {
        let legend = SemanticMapLens.provenance.legend
        #expect(legend.count == 12, "got \(legend)")
        #expect(legend.prefix(4) == ["Too few source notes", "Central Decimal File", "Subject-Numeric File",
                                      "Central Foreign Policy File"])
        let palette = SemanticMapColouring.palette(for: .provenance)
        let named = Array(palette.prefix(legend.count))
        #expect(named.count == 12)
        #expect(Set(named.map { "\($0)" }).count == 12, "two legend entries share a colour: \(named)")
        // The colours v2 gave the two central-file categories it had, at the slots they now sit in.
        #expect(named[1] == SemanticMapColouring.hsb(hue: 0.58, saturation: 0.70, brightness: 0.95, alpha: 0.75))
        #expect(named[3] == SemanticMapColouring.hsb(hue: 0.52, saturation: 0.55, brightness: 0.95, alpha: 0.75))
        // The new one: a third blue, one step from the decimal file's on the other side.
        #expect(named[2] == SemanticMapColouring.hsb(hue: 0.64, saturation: 0.55, brightness: 0.95, alpha: 0.75))
        // "Other Sources" stays last and stays the dim one.
        #expect(named[11] == SemanticMapColouring.hsb(hue: 0.10, saturation: 0.12, brightness: 0.62, alpha: 0.75))
        // Nothing past the legend is a category colour: the filler is the absence slot's.
        #expect(palette[12...].allSatisfy { $0 == palette[0] })
    }

    /// The key draws a short name for the one type of source whose whole name is wider than its column, and every other entry as the
    /// legend has it, which is what VoiceOver says (row L175, the owner's answer 820).
    @Test("The map's key shortens one name")
    @MainActor
    func keyShortensOneName() {
        for lens in SemanticMapLens.allCases {
            let changed = zip(lens.keyNames, lens.legend).filter { $0 != $1 }
            #expect(lens.keyNames.count == lens.legend.count)
            #expect(changed.map(\.0) == (lens == .provenance ? ["Libraries"] : []), "\(lens.displayName): \(changed)")
            #expect(changed.map(\.1) == (lens == .provenance ? ["Presidential and Other Libraries"] : []))
        }
    }

    /// The caption under the provenance lens states two measured figures: how many volumes the
    /// lens colours, and for how many of them the winning category holds under half the notes.
    /// They are recomputed here from the bundled index through the lens's own function, so a
    /// regenerated artifact that moves either one fails the suite. On v2 the caption said 73 of
    /// 499 and the index gave 75 of 499.
    @Test("The provenance caption's two figures are the bundled index's")
    @MainActor
    func provenanceCaptionFiguresAreMeasured() throws {
        let byVolume = try SemanticMapFixture.provenanceByVolume()
        #expect(byVolume.count == 478, "read \(byVolume.count) volumes")
        let dominant = SemanticMapVolumes.dominantProvenance(byVolume: byVolume)
        var pluralityOnly = 0
        for volume in byVolume {
            guard let winner = dominant[volume.volumeId] else { continue }
            if volume.count(for: winner) * 2 < volume.totalNotes { pluralityOnly += 1 }
        }
        #expect(dominant.count > 400 && pluralityOnly > 0, "coloured \(dominant.count), plurality-only \(pluralityOnly)")

        let caption = try #require(SemanticMapLens.provenance.caption(namesRegions: false))
        let figures = caption.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        #expect(figures == [pluralityOnly, dominant.count], """
            The caption prints \(figures); the bundled index gives \(pluralityOnly) of \
            \(dominant.count). Caption: \(caption)
            """)
        #expect(caption.contains("for \(pluralityOnly) of the \(dominant.count) volumes it colors"))
        // The winners: the Subject-Numeric File now wins volumes, which is why the figure moved.
        #expect(dominant.values.contains(.subjectNumericFile))
    }

    /// The floor exists because one parsed note is not a finding about an archive, and the
    /// measurement behind it is in the code. This pins both ends: a thin volume is left uncoloured,
    /// and a volume at the floor is not.
    @Test("The provenance floor excludes thin volumes and keeps the ones at the line")
    @MainActor
    func provenanceFloorExcludesThinVolumes() {
        let below = VolumeProvenance(volumeId: "frus1898", decade: 1890, totalNotes: 1,
                                     counts: ["unrecognized": 1])
        let at = VolumeProvenance(volumeId: "frus1958-60v01", decade: 1950,
                                  totalNotes: SemanticMapVolumes.minimumProvenanceNotes,
                                  counts: ["lotFile": 6, "centralDecimalFile": 4])
        let table = SemanticMapVolumes.dominantProvenance(byVolume: [below, at])
        #expect(table["frus1898"] == nil, "a volume resting on one note must not be coloured")
        #expect(table["frus1958-60v01"] == .lotFile)

        // The winner is the plurality, and ties break on `allCases` order rather than on dictionary
        // iteration — which has none, so the map would otherwise repaint itself between launches.
        let tied = VolumeProvenance(volumeId: "frus1969-76v01", decade: 1970, totalNotes: 20,
                                    counts: ["lotFile": 10, "centralDecimalFile": 10])
        let order = SourceProvenanceCategory.allCases
        let expected = order.firstIndex(of: .lotFile)! < order.firstIndex(of: .centralDecimalFile)!
            ? SourceProvenanceCategory.lotFile : .centralDecimalFile
        #expect(SemanticMapVolumes.dominantProvenance(byVolume: [tied])["frus1969-76v01"] == expected)
    }

    // MARK: - The slice scale (UI review X-5 / MR-13)

    /// The gutter is what stops an unknown date being drawn AS a date: undated volumes used to plot
    /// at the exact vertical centre, indistinguishable from a mid-century midpoint. The gutter must
    /// sit strictly below every dated year, with a gap.
    @Test("Undated volumes sit in a gutter below every dated year")
    func sliceGutterIsBelowTheDatedBand() {
        let scale = SemanticMapSlice.Scale(minYear: 1861, maxYear: 1988, undatedCount: 3)
        let earliest = SemanticMapSlice.y(forYear: scale.minYear, scale: scale)
        let latest = SemanticMapSlice.y(forYear: scale.maxYear, scale: scale)
        #expect(earliest < latest, "the axis must run early → late upward")
        #expect(SemanticMapSlice.gutterY < earliest - 0.1,
                "the gutter must be visibly below the earliest dated year, not adjacent to it")
        // The dated band spans most of the plane; the map's own frame shows all of it.
        #expect(latest <= 1.0 + 1e-5)
        #expect(SemanticMapSlice.gutterY >= -1.0)
    }

    /// Ticks come from the same function as the points, so they cannot drift; and the tick chooser
    /// must produce a readable handful inside the observed range, never outside it.
    @Test("Tick years are round, within range, and at most a handful")
    func sliceTicksAreSane() {
        for (lo, hi) in [(1861, 1988), (1945, 1952), (1900, 1901), (1969, 1976)] {
            let ticks = SemanticMapSlice.tickYears(min: lo, max: hi)
            #expect(!ticks.isEmpty, "\(lo)-\(hi)")
            #expect(ticks.count <= 6, "\(lo)-\(hi) produced \(ticks.count) ticks")
            #expect(ticks.allSatisfy { $0 >= lo && $0 <= hi }, "\(lo)-\(hi): \(ticks)")
            #expect(ticks == ticks.sorted())
            let scale = SemanticMapSlice.Scale(minYear: lo, maxYear: hi, undatedCount: 0)
            #expect(SemanticMapSlice.tickYears(for: scale) == ticks, "\(lo)-\(hi): a dated scale's ticks")
            for year in ticks {
                let y = SemanticMapSlice.y(forYear: year, scale: scale)
                #expect(y >= -0.82 - 1e-5 && y <= 1.0 + 1e-5,
                        "tick \(year) projects outside the dated band")
            }
        }
        #expect(SemanticMapSlice.tickYears(min: 1950, max: 1950) == [1950])
    }

    // MARK: - Scope

    /// The mask is the whole feature: it decides what is drawn brightly, what a tap can reach, what a
    /// lasso captures, and the number under the map. All four read the same array, so this pins the
    /// array itself against the index's own volume ranges rather than against another copy of the
    /// arithmetic.
    @MainActor
    @Test("A scope masks exactly its volumes' rows, and counts what it masked")
    func scopeMaskCoversExactlyItsVolumes() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index

        #expect(SemanticMapColouring.scopeMask(volumeIDs: nil, map: map, index: index,
                                               eraForVolume: { _ in nil }) == nil,
                "an unscoped map must be distinguishable from one scoped to everything")

        let chosen = Array(index.volumes.prefix(3).map(\.volumeID))
        let mask = try #require(SemanticMapColouring.scopeMask(
            volumeIDs: Set(chosen), map: map, index: index, eraForVolume: { _ in nil }))
        #expect(mask.flags.count == map.documentCount)
        #expect(mask.volumeCount == chosen.count)

        var expected = 0
        for volumeID in chosen {
            let rows = try #require(index.rows(forVolume: volumeID))
            expected += rows.count
            #expect(rows.allSatisfy { mask.flags[$0] == 0 }, "\(volumeID) rows must be in scope")
        }
        #expect(mask.documentCount == expected)
        #expect(mask.flags.filter { $0 == 0 }.count == expected,
                "the count and the flags must describe the same set")

        // A volume that is NOT named must be masked out — the direction that actually fails when the
        // loop is inverted, since an all-zero mask satisfies every assertion above.
        let excluded = try #require(index.volumes.last?.volumeID)
        if !chosen.contains(excluded) {
            let rows = try #require(index.rows(forVolume: excluded))
            #expect(rows.allSatisfy { mask.flags[$0] == 1 })
        }

        // A volume the artifact does not carry contributes nothing rather than widening the scope.
        let unknown = SemanticMapColouring.scopeMask(
            volumeIDs: ["frus-no-such-volume"], map: map, index: index, eraForVolume: { _ in nil })
        #expect(unknown?.documentCount == 0)
        #expect(unknown?.volumeCount == 0)
    }

    /// A scoped map keeps the whole plane on screen, so its labels are the one thing that can lie
    /// about what is in scope: the artifact's clusters are whole-corpus, and the label layer ranks by
    /// size and keeps a dozen.
    @MainActor
    @Test("Scoped labels drop empty regions and rank by what is in scope")
    func scopedLabelsFollowTheScope() async throws {
        // The kit's rule over the bundled map, as a host labels it; the app's model, below, labels by it.
        let loaded = try SemanticMapFixture.load()
        let map = loaded.map, index = loaded.index
        let clusters = loaded.mapIndex.clusters
        #expect(!clusters.isEmpty)
        #expect(SemanticMapLabelLayout.labelledClusters(clusters, scope: nil).count == clusters.count,
                "an unscoped map labels every region it knows")

        // One volume: few enough that most of the 179 regions must drop out.
        let volumeID = try #require(index.volumes.first?.volumeID)
        let scope = try #require(SemanticMapColouring.scopeMask(volumeIDs: [volumeID], map: map, index: index,
                                                                eraForVolume: { _ in nil }))
        let labelled = SemanticMapLabelLayout.labelledClusters(clusters, scope: scope)
        #expect(labelled.count < clusters.count,
                "scoping to one volume left every region labelled")
        #expect(labelled.allSatisfy { scope.regionCounts[UInt16(clamping: $0.id)] != nil })
        for cluster in labelled {
            #expect(cluster.documentCount == scope.regionCounts[UInt16(clamping: cluster.id)],
                    "region \(cluster.id) is still carrying its whole-corpus size")
            #expect(cluster.documentCount > 0)
        }
        // The counts must sum to the clustered documents in scope — not to the scope's total, since
        // some of it is unclustered.
        #expect(labelled.reduce(0) { $0 + $1.documentCount } <= scope.documentCount)

        // **Recounted from the artifact, independently of the mask that produced them.** Every
        // assertion above compares `regionCounts` with itself or with the flags it was built beside;
        // deleting the counting loop and returning an empty dictionary satisfies all of them by
        // making `labelled` empty. This walks the placements for the scoped volume and rebuilds the
        // histogram by hand.
        let rows = try #require(index.rows(forVolume: volumeID))
        var expected: [UInt16: Int] = [:]
        for row in rows {
            guard let placement = map.placement(at: row),
                  placement.cluster != SemanticMapArtifacts.unclustered else { continue }
            expected[placement.cluster, default: 0] += 1
        }
        #expect(!expected.isEmpty, "the fixture volume has no clustered documents to count")
        #expect(scope.regionCounts == expected,
                "the mask's per-region counts disagree with the artifact's own cluster membership")

        #if !SWIFT_PACKAGE
        // The app's model labels by the kit's rule, through its own scope.
        await BundledSemanticMap.prepare()
        let model = SemanticMapModel()
        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        #expect(model.labelledClusters.count == model.clusters.count,
                "an unscoped map labels every region it knows")
        model.setScope(volumeIDs: [volumeID])
        #expect(model.scope == scope)
        #expect(model.labelledClusters.map(\.id) == labelled.map(\.id))
        #expect(model.labelledClusters.map(\.documentCount) == labelled.map(\.documentCount))
        model.setScope(volumeIDs: nil)
        #expect(model.scope == nil)
        #expect(model.labelledClusters.count == model.clusters.count)
        #endif
    }

    #if !SWIFT_PACKAGE
    // The app's model and its renderer.
    /// Everything else about the scope is observable in Swift; this is the one step that is not.
    /// `setScopeFlags` writes one byte per row at an offset inside an 8-byte stride, and a wrong
    /// offset lands on the colour index — recolouring the corpus rather than dimming it, which draws
    /// a wrong picture rather than no picture. Read back through the same buffer the GPU reads.
    @MainActor
    @Test("Scope flags reach the vertex buffer, on the flag byte and not the colour byte",
          .enabled(if: semanticMapHasMetal))
    func scopeFlagsReachTheVertexBuffer() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)
        let index = try #require(BundledSemanticVectors.index)
        let model = SemanticMapModel()
        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let renderer = try #require(model.renderer)
        #expect(renderer.isScoped == false, "an unscoped upload must not claim a scope")

        // The colours before the scope, so a flag written over the colour byte is caught.
        let sampleRows = [0, 1, map.documentCount / 2, map.documentCount - 1]
        let coloursBefore = sampleRows.map { renderer.uploadedColourIndex(at: $0) }

        let volumeID = try #require(index.volumes.first?.volumeID)
        model.setScope(volumeIDs: [volumeID])
        let mask = try #require(model.scope)
        #expect(renderer.isScoped, "the renderer must know a scope is live, for the shader's floor")

        for row in sampleRows {
            #expect(renderer.uploadedFlags(at: row) == mask.flags[row], "row \(row) flag")
        }
        #expect(sampleRows.map { renderer.uploadedColourIndex(at: $0) } == coloursBefore,
                "the scope wrote over the colour byte")
        // Both values must occur, or the assertion above is satisfied by a buffer of zeroes.
        let rows = try #require(index.rows(forVolume: volumeID))
        #expect(renderer.uploadedFlags(at: rows.lowerBound) == 0)
        #expect(renderer.uploadedFlags(at: map.documentCount - 1) == 1)

        // Clearing restores every row and drops the scoped state.
        model.setScope(volumeIDs: nil)
        #expect(renderer.isScoped == false)
        #expect(renderer.uploadedFlags(at: map.documentCount - 1) == 0)
        #expect(renderer.uploadedFlags(at: -1) == nil)
        #expect(renderer.uploadedFlags(at: map.documentCount) == nil)
    }

    /// The scope is the second thing `setPoints` silently erases — it rewrites every byte of the
    /// buffer, flags included — and the first was the lens, which shipped that way.
    @MainActor
    @Test("A re-layout keeps the scope", .enabled(if: semanticMapHasMetal))
    func scopeSurvivesARelayout() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)
        let index = try #require(BundledSemanticVectors.index)
        let model = SemanticMapModel()
        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let renderer = try #require(model.renderer)
        let volumeID = try #require(index.volumes.first?.volumeID)
        model.setScope(volumeIDs: [volumeID])
        let last = map.documentCount - 1
        #expect(renderer.uploadedFlags(at: last) == 1)

        // `setSlice(axis: nil, …)` is the re-layout the reader reaches by clearing an axis: it
        // rebuilds the whole vertex buffer from the artifact.
        model.setSlice(axis: nil, yearForVolume: { _ in nil })
        #expect(renderer.isScoped, "the re-layout dropped the scope")
        #expect(renderer.uploadedFlags(at: last) == 1)
        let rows = try #require(index.rows(forVolume: volumeID))
        #expect(renderer.uploadedFlags(at: rows.lowerBound) == 0)
    }

    /// A scope asked for before the artifact loads must be applied when it arrives, not dropped. The
    /// chip is driven by view state and shows its name either way, so a dropped request is a control
    /// that renders and does nothing — the failure this surface has shipped five times.
    @MainActor
    @Test("A scope requested before the map loads is applied when it arrives",
          .enabled(if: semanticMapHasMetal))
    func scopeRequestedBeforeLoadIsApplied() async throws {
        await BundledSemanticMap.prepare()
        let index = try #require(BundledSemanticVectors.index)
        let volumeID = try #require(index.volumes.first?.volumeID)

        // A model that has NOT been prepared: `index` is nil, exactly as during the load.
        let model = SemanticMapModel()
        model.setScope(volumeIDs: [volumeID])
        #expect(model.scope == nil, "nothing can be masked before the artifact is read")
        #expect(model.hasUnappliedScope, "the surface must be able to say the scope is not applied")

        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let scope = try #require(model.scope, "the pending scope was dropped rather than applied")
        #expect(scope.volumeCount == 1)
        #expect(model.hasUnappliedScope == false)
        let renderer = try #require(model.renderer)
        #expect(renderer.isScoped)
    }

    /// The documents' twin of the deferral above (L77, #2120): a scope of the reader's own documents asked for before
    /// the artifact loads is applied when it arrives, lights its documents and not their volumes, and a scope of no
    /// documents greys every row rather than reading as the whole series. In this serialized suite because it reads
    /// the app's shared loaders, which `bundledMapLoads` resets.
    @MainActor
    @Test("A scope of documents asked for before the map loads is applied, and no documents greys every row",
          .enabled(if: semanticMapHasMetal))
    func documentScopeRequestedBeforeLoadIsApplied() async throws {
        await BundledSemanticMap.prepare()
        let index = try #require(BundledSemanticVectors.index)
        let volumeID = try #require(index.volumes.first?.volumeID)
        let ids = try #require(index.documentIDs(forVolume: volumeID))

        let model = SemanticMapModel()
        model.setScope(documentKeys: ["\(volumeID)/\(ids[0])", "frus-no-such-volume/d1"])
        #expect(model.scope == nil, "nothing can be masked before the artifact is read")
        #expect(model.hasUnappliedScope, "the surface must be able to say the scope is not applied")

        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let scope = try #require(model.scope, "the pending scope of documents was dropped rather than applied")
        #expect(scope.documentCount == 1 && scope.unplacedDocumentCount == 1)
        #expect(model.hasUnappliedScope == false)
        let renderer = try #require(model.renderer)
        #expect(renderer.isScoped)
        let first = try #require(index.row(documentID: ids[0], volumeID: volumeID))
        #expect(renderer.uploadedFlags(at: first) == 0)
        #expect(renderer.uploadedFlags(at: first + 1) == 1, "the document's volume was lit whole")

        model.setScope(documentKeys: [])
        #expect(model.scope?.documentCount == 0, "no documents must be a scope, not the whole series")
        #expect(renderer.uploadedFlags(at: first) == 1)
        model.setScope(volumeIDs: nil)
        #expect(model.scope == nil)
    }

    /// L217 (the owner's answer 1126): one kind of volume shown alone narrows the one mask that the map, its names, a lasso and every
    /// export go by, and the reader's scope is kept beside it for the scope's own line. A kind is of one lens. In this serialized suite
    /// because it reads the app's shared loaders.
    @MainActor
    @Test("A kind of source shown alone narrows what the map colors, and the reader's scope keeps its own count",
          .enabled(if: semanticMapHasMetal))
    func aKindShownAlone() async throws {
        await BundledSemanticMap.prepare()
        let index = try #require(BundledSemanticVectors.index)
        let category = SemanticMapVolumes.dominantProvenance(byVolume: try SemanticMapFixture.provenanceByVolume())
        let mapped = index.volumes.map(\.volumeID)
        let libraries = mapped.filter { category[$0] == .presidentialLibrary }, files = mapped.filter { category[$0] == .centralDecimalFile }
        func documents(in volumes: [String]) -> Int { volumes.reduce(0) { $0 + (index.rows(forVolume: $1)?.count ?? 0) } }
        let kind = SemanticMapKind.source(.presidentialLibrary)

        // Asked for while the map loads, as a window that opens again asks: it's shown once the map has its colors.
        let model = SemanticMapModel()
        model.show(kind)
        #expect(model.shownKind == nil && model.scope == nil && model.kindCounts.isEmpty)
        await model.prepare(lens: .provenance, eraForVolume: { _ in nil }, isDownloaded: { _ in false },
                            provenanceForVolume: { category[$0] })
        #expect(model.shownKind == kind)
        #expect(model.scope?.volumeCount == libraries.count && model.scope?.documentCount == documents(in: libraries))
        #expect(model.readersScope == nil, "the reader chose no scope, and the line under the row would say they had")

        // In a scope it's what both hold, on the renderer too, and the scope's own line still counts the scope.
        let renderer = try #require(model.renderer)
        let chosen = [libraries[0], libraries[1], files[0]]
        model.setScope(volumeIDs: Set(chosen))
        #expect(model.readersScope?.volumeCount == 3 && model.readersScope?.documentCount == documents(in: chosen))
        #expect(model.scope.map { Set($0.documentsByVolume.keys) } == Set(chosen.prefix(2)))
        #expect(model.kindCounts[Int(kind.slot)] == model.scope?.documentCount && model.kindCounts.count { $0 > 0 } == 2)
        let lit = try #require(index.rows(forVolume: libraries[0])).lowerBound, ground = try #require(index.rows(forVolume: files[0])).lowerBound
        #expect(renderer.uploadedFlags(at: lit) == 0 && renderer.uploadedFlags(at: ground) == 1)
        model.show(nil)
        #expect(model.shownKind == nil && model.scope == model.readersScope && renderer.uploadedFlags(at: ground) == 0)

        func color(_ lens: SemanticMapLens, downloaded: [String] = []) {
            model.apply(lens: lens, eraForVolume: { _ in nil }, isDownloaded: { downloaded.contains($0) }, provenanceForVolume: { category[$0] })
        }
        model.show(kind)
        let changes = model.scopeGeneration
        color(.provenance)
        #expect(model.scopeGeneration == changes, "the same colors again took away what was selected")
        color(.era)
        #expect(model.shownKind == nil && model.scope == model.readersScope, "a kind of source is shown under another lens")

        // Under *Downloaded* the kind grows as volumes come.
        model.setScope(volumeIDs: nil)
        model.show(.downloaded(true))
        color(.availability, downloaded: Array(libraries.prefix(1)))
        #expect(model.scope?.volumeCount == 1)
        color(.availability, downloaded: Array(libraries.prefix(2)))
        #expect(model.scope?.volumeCount == 2, "a volume that came while its kind was shown alone stays gray")
    }

    /// Three documents of one volume, as a reader's tag of them is keyed: the set the frame tests choose.
    private func threeDocumentKeys(_ index: SemanticVectorIndex) throws -> [String] {
        let volumeID = "frus1961-63v06"
        let ids = try #require(index.documentIDs(forVolume: volumeID))
        return ids.prefix(3).map { "\(volumeID)/\($0)" }
    }

    /// L80 (decision 376): choosing one of the reader's own sets frames its documents by the kit's rule
    /// (`SemanticMapFraming`), renderer and mirror together; then a scope of volumes, and the whole corpus, leave the
    /// camera where the set put it, so its neighbourhood shows in colour.
    @MainActor
    @Test("A set of documents is framed when it is chosen, and a scope of volumes leaves the camera",
          .enabled(if: semanticMapHasMetal))
    func aSetIsFramedWhenItIsChosen() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)
        let index = try #require(BundledSemanticVectors.index)
        let model = SemanticMapModel()
        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let renderer = try #require(model.renderer)
        let whole = SemanticMapCamera(centre: SIMD2(0, 0), halfExtent: Float(map.gridExtent))
        #expect(model.camera == whole, "the map opens on its whole grid")

        model.setScope(documentKeys: try threeDocumentKeys(index))
        model.requestScopeFrame()
        let scope = try #require(model.scope)
        let framed = try #require(SemanticMapFraming.camera(positions: model.positions, scopeFlags: scope.flags,
                                                            wholeExtent: Float(map.gridExtent)))
        try #require(framed != whole, "these three documents frame as the whole map: choose three closer together")
        #expect(model.camera == framed)
        #expect(renderer.camera == model.camera, "the renderer and its mirror moved together")
        #expect(model.owesScopeFrame == false)

        // A scope of volumes, and the whole corpus, never move the camera.
        model.setScope(volumeIDs: ["frus1961-63v06"])
        #expect(model.camera == framed)
        model.setScope(volumeIDs: nil)
        #expect(model.camera == framed)

        // A set none of whose documents has a point leaves the camera where it is.
        model.setScope(documentKeys: ["frus-no-such-volume/d1"])
        model.requestScopeFrame()
        #expect(model.camera == framed)
    }

    /// L189 (the owner's answer 968): a scope that leaves the camera where it is offers the way in on most of its documents,
    /// where they lie together (`SemanticMapZoomButton`). A volume has it and so has a subseries, which the page holds as one
    /// kind of scope with the chip's other sets of volumes. One of the reader's own sets, which is framed whole when it is
    /// chosen, has none.
    @MainActor
    @Test("A volume and a subseries offer the way in on most of their documents, and one of the reader's sets doesn't",
          .enabled(if: semanticMapHasMetal))
    func aScopeOfVolumesOffersTheWayIn() async throws {
        await BundledSemanticMap.prepare()
        let index = try #require(BundledSemanticVectors.index)
        let model = SemanticMapModel()
        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let whole = model.camera
        #expect(model.gathering == nil && model.showsWholeLayout, "the whole series, whole, has nowhere closer to go")

        let subseries = Set(index.volumes.map(\.volumeID).filter { $0.hasPrefix("frus1981-88v") })
        try #require(subseries.count > 1)
        for volumes: Set<String> in [["frus1961-63v11"], subseries] {
            model.setScope(volumeIDs: volumes)
            #expect(model.camera == whole, "a scope of volumes never moves the camera by itself")
            let gathering = try #require(model.gathering, "\(volumes.count) volumes offer no way in")
            #expect(gathering.scopedDocumentCount == model.scope?.documentCount)
            model.frameGathering()
            #expect(model.camera == gathering.camera && model.renderer?.camera == model.camera && !model.showsWholeLayout)
            model.frameAll()
            #expect(model.camera == whole && model.showsWholeLayout)
        }

        model.setScope(volumeIDs: ["frus1950v06"])
        #expect(model.scope != nil && model.gathering == nil, "two thirds of this volume's documents lie too far apart")
        model.setScope(documentKeys: try threeDocumentKeys(index))
        #expect(model.scope != nil && model.gathering == nil, "a set of the reader's own has its own frame")
        model.setScope(volumeIDs: nil)
        #expect(model.gathering == nil)
    }

    /// L80: a saved search scopes the map to nothing while it runs. The frame its choice owed waits for its results;
    /// a zoom while it runs, or a reveal, takes the frame's place, and the results then leave the camera where it is.
    @MainActor
    @Test("A search's frame waits for its results, and a move or a reveal while it runs takes its place",
          .enabled(if: semanticMapHasMetal))
    func aSearchsFrameWaitsForItsResults() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)
        let index = try #require(BundledSemanticVectors.index)
        let model = SemanticMapModel()
        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let whole = SemanticMapCamera(centre: SIMD2(0, 0), halfExtent: Float(map.gridExtent))
        let keys = try threeDocumentKeys(index)

        // The search's placeholder, then its results.
        model.setScope(documentKeys: [])
        model.requestScopeFrame()
        #expect(model.camera == whole, "nothing is framed while the search runs")
        #expect(model.owesScopeFrame)
        model.setScope(documentKeys: keys)
        #expect(model.camera != whole, "the results were not framed")
        #expect(model.owesScopeFrame == false)

        // A zoom while it runs.
        model.frameAll()
        model.setScope(documentKeys: [])
        model.requestScopeFrame()
        model.zoom(by: 2)
        let zoomed = model.camera
        #expect(model.owesScopeFrame == false, "the reader's zoom takes the frame's place")
        model.setScope(documentKeys: keys)
        #expect(model.camera == zoomed, "the results moved a camera the reader had moved")

        // A reveal while it runs: the finer ask.
        model.frameAll()
        model.setScope(documentKeys: [])
        model.requestScopeFrame()
        #expect(model.reveal(documentKey: "frus1969-76v12/d5", isReadable: { _ in false }) == .revealed)
        let revealed = model.camera
        model.setScope(documentKeys: keys)
        #expect(model.camera == revealed, "the results took the camera from the reveal")
    }

    /// L80: a set chosen while the map loads is framed when it arrives, after the whole map `prepare()` frames.
    @MainActor
    @Test("A set chosen before the map loads is framed when the map arrives", .enabled(if: semanticMapHasMetal))
    func aSetChosenBeforeTheMapLoadsIsFramedWhenItArrives() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)
        let index = try #require(BundledSemanticVectors.index)
        let model = SemanticMapModel()
        model.setScope(documentKeys: try threeDocumentKeys(index))
        model.requestScopeFrame()
        #expect(model.owesScopeFrame, "nothing can be framed before the artifact is read")

        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let scope = try #require(model.scope)
        let framed = try #require(SemanticMapFraming.camera(positions: model.positions, scopeFlags: scope.flags,
                                                            wholeExtent: Float(map.gridExtent)))
        #expect(model.camera == framed)
        #expect(model.owesScopeFrame == false)
    }

    /// L80: the series' cross-reference graph frames the set in its own layout, whose rows are the map's, when it is
    /// given the set's scope: here a set chosen before the graph was ever shown. It waits through a scope with no
    /// document of the set (a search's placeholder), and a zoom of the graph first takes the frame's place.
    @MainActor
    @Test("The series graph frames a set in its own layout when it is given the set's scope",
          .enabled(if: semanticMapHasMetal))
    func theSeriesGraphFramesASetWhenItIsGivenItsScope() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)
        let index = try #require(BundledSemanticVectors.index)
        let set = SemanticMapColouring.scopeMask(documentKeys: try threeDocumentKeys(index), map: map, index: index,
                                                 eraForVolume: { _ in nil })
        let nothing = [UInt8](repeating: 1, count: map.documentCount)

        let graph = SeriesViewsModel()
        graph.requestScopeFrame()
        await graph.prepare()
        let maps = try #require(graph.maps, "the bundled series maps did not load")
        let whole = SemanticMapCamera(centre: SIMD2(0, 0), halfExtent: Float(maps.layout.gridExtent))
        #expect(graph.graphCamera == whole, "the graph opens on its whole grid")

        graph.update(colours: [], lens: .cluster, scope: nothing)
        #expect(graph.graphCamera == whole, "nothing of the set to frame yet")
        #expect(graph.owesScopeFrame)
        graph.update(colours: [], lens: .cluster, scope: set.flags)
        let framed = try #require(SemanticMapFraming.camera(positions: graph.graphPositions, scopeFlags: set.flags,
                                                            wholeExtent: Float(maps.layout.gridExtent)))
        #expect(graph.graphCamera == framed)
        #expect(graph.graphRenderer?.camera == graph.graphCamera, "the renderer and its mirror moved together")
        #expect(graph.owesScopeFrame == false)

        // A zoom of the graph before the scope reaches it.
        graph.frameAll()
        graph.requestScopeFrame()
        graph.zoom(by: 2)
        let zoomed = graph.graphCamera
        graph.update(colours: [], lens: .cluster, scope: set.flags)
        #expect(graph.graphCamera == zoomed, "the scope moved a graph the reader had moved")
        // And a scope of volumes drops a frame still owed.
        graph.requestScopeFrame()
        graph.dropScopeFrame()
        graph.update(colours: [], lens: .cluster, scope: set.flags)
        #expect(graph.graphCamera == zoomed)
    }

    /// L81 (decision 383): a small scope's documents are drawn as markers, on the map and on the series graph, the same
    /// rows in each, and they follow the map into a slice's layout; a scope of hundreds, and no scope, have none.
    @MainActor
    @Test("A small scope's documents are marked on the map and the graph, and a large scope's are not",
          .enabled(if: semanticMapHasMetal))
    func aSmallScopesDocumentsAreMarked() async throws {
        await BundledSemanticMap.prepare()
        let map = try #require(BundledSemanticMap.vectors)
        let index = try #require(BundledSemanticVectors.index)
        let model = SemanticMapModel()
        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        let renderer = try #require(model.renderer)

        model.setScope(documentKeys: try threeDocumentKeys(index))
        let scope = try #require(model.scope)
        let expected = SemanticMapMarkers.rows(scopeFlags: scope.flags)
        #expect(expected.count == 3)
        #expect(renderer.markerRows == expected && model.markedDocumentCount == 3)
        // A slice lays the same rows out again: the markers are rows, so they stay.
        model.setSlice(axis: nil, yearForVolume: { _ in nil })
        #expect(renderer.markerRows == expected && model.markedDocumentCount == 3)

        let graph = SeriesViewsModel()
        await graph.prepare()
        graph.update(colours: [], lens: .cluster, scope: scope.flags)
        #expect(graph.graphRenderer?.markerRows == expected && graph.markedDocumentCount == 3)

        // A whole volume holds hundreds: no markers. No scope: none.
        model.setScope(volumeIDs: ["frus1961-63v06"])
        #expect(model.markedDocumentCount == 0 && renderer.uploadedMarkerCount == 0)
        model.setScope(volumeIDs: nil)
        #expect(model.markedDocumentCount == 0)
        graph.update(colours: [], lens: .cluster, scope: nil)
        #expect(graph.markedDocumentCount == 0)
        #expect(map.documentCount > SemanticMapMarkers.documentLimit)
    }

    /// Row L179 (the owner's answer 757): everything on the three maps that reads the scope, under October 16 to 28, 1962,
    /// and then under one day of it, whose 27 documents are few enough to be marked.
    @MainActor
    @Test("A range of dates scopes the map and the graph, marks a day's documents, and moves no camera",
          .enabled(if: semanticMapHasMetal))
    func aRangeOfDatesScopesTheMaps() async throws {
        await BundledSeriesMaps.prepare()
        let dates = try #require(BundledSeriesMaps.maps).dates
        let day = { (month: Int, day: Int) in SeriesMapArtifacts.day(year: 1962, month: month, day: day) }
        let crisis = SemanticMapDateRange(day(10, 16), day(10, 28))
        let model = SemanticMapModel()
        // Asked for before the map loads, it is applied when it does, as any scope is.
        model.setScope(dates: crisis)
        #expect(model.scope == nil && model.hasUnappliedScope)
        await model.prepare(lens: .cluster, eraForVolume: { _ in .coldWar }, isDownloaded: { _ in false })
        let renderer = try #require(model.renderer)
        #expect(model.scope?.documentCount == 304 && model.scope?.leftOutDocumentCount == 694 && !model.hasUnappliedScope)
        #expect(renderer.isScoped && model.markedDocumentCount == 0, "304 documents are too many to mark")
        // The regions' names, table and VoiceOver's list are counted in the range.
        #expect(!model.listedClusters.isEmpty)
        for region in model.listedClusters {
            #expect(region.eraCounts == ["\(CoverageEra.coldWar.rawValue)": region.documentCount])
        }
        #expect(model.listedClusters.reduce(0) { $0 + $1.documentCount } <= 304)

        // A camera the reader has moved stays where it is, from one day to the next.
        model.zoom(by: 3)
        let camera = model.camera
        model.setScope(dates: SemanticMapDateRange(day(10, 22), day(10, 22)))
        #expect(model.camera == camera && !model.owesScopeFrame)
        let scope = try #require(model.scope)
        #expect(scope.documentCount == 27 && model.markedDocumentCount == 27 && renderer.markerRows.count == 27)
        #expect(renderer.markerRows.allSatisfy { dates.range(at: Int($0))?.first == day(10, 22) })

        // A lasso around the whole map keeps the day's documents and no others.
        model.frameAll()
        let size = CGSize(width: 900, height: 900)
        for corner in [CGPoint(x: 1, y: 1), CGPoint(x: 899, y: 1), CGPoint(x: 899, y: 899), CGPoint(x: 1, y: 899)] {
            model.extendLasso(to: corner)
        }
        model.finishLasso(size: size)
        #expect(model.lassoResult?.total == 27)

        // The graph takes the same rows, and the timeline the same days.
        let graph = SeriesViewsModel()
        await graph.prepare()
        graph.update(colours: [], lens: .cluster, scope: scope.flags)
        #expect(graph.markedDocumentCount == 27 && graph.graphRenderer?.markerRows == renderer.markerRows)

        // A day with nothing dated to it is a scope of none, and never the whole series.
        let empty = SeriesMapArtifacts.day(year: 1903, month: 1, day: 4)
        model.setScope(dates: SemanticMapDateRange(empty, empty))
        #expect(model.scope?.documentCount == 0 && renderer.isScoped && model.markedDocumentCount == 0)
        // And a choice of volumes leaves the range.
        model.setScope(volumeIDs: nil)
        #expect(model.scope == nil && !renderer.isScoped)
    }

    /// The pole twin of the scope deferral above (W-2). Before it, `setPole` during the load
    /// HALF-applied: the missing-centroid branch rolled the pole back and posted
    /// `semanticMap.axis.noSummary` — a confident diagnosis of the wrong cause — so a Handoff
    /// continuation could never carry an axis.
    @MainActor
    @Test("Poles requested before the map loads are applied when it arrives",
          .enabled(if: semanticMapHasMetal))
    func polesRequestedBeforeLoadAreApplied() async throws {
        await BundledSemanticMap.prepare()
        let index = try #require(BundledSemanticVectors.index)
        let negative = try #require(index.volumes.first?.volumeID)
        let positive = try #require(index.volumes.last?.volumeID)
        try #require(negative != positive)

        // L179: the dates a slice stands on, read, so that the axis is laid out as soon as the map can place it.
        await BundledSeriesMaps.prepare()
        let model = SemanticMapModel()
        model.setPole(volumeID: negative, isPositive: false, yearForVolume: { _ in 1900 })
        model.setPole(volumeID: positive, isPositive: true, yearForVolume: { _ in 1950 })
        #expect(model.poles.negative == nil && model.poles.positive == nil,
                "nothing can be resolved before the artifact is read")
        #expect(model.slice == nil)
        #expect(model.axisNotice == nil,
                "a load in progress is not a diagnosis — no refusal message may show yet")
        #expect(model.requestedPoles.negative == negative)
        #expect(model.requestedPoles.positive == positive)

        await model.prepare(lens: .cluster, eraForVolume: { _ in nil }, isDownloaded: { _ in false })
        model.applyRequestedPolesIfNeeded(yearForVolume: { _ in 1950 })
        #expect(model.poles.negative == negative)
        #expect(model.poles.positive == positive)
        #expect(model.slice != nil, "the deferred axis was dropped rather than applied")
        #expect(model.requestedPoles.negative == nil && model.requestedPoles.positive == nil)
    }
    #endif

    /// An out-of-scope point is drawn as ground, so it must not be pickable or lassoable. Both
    /// scans take the same mask; if either ignored it, the map would hand back a document the reader
    /// had excluded — and a lasso would build a working corpus out of ghosts.
    @MainActor
    @Test("Picking and the lasso both refuse out-of-scope documents")
    func scopeGatesPickingAndLasso() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index
        let size = CGSize(width: 600, height: 600)
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0),
                                       halfExtent: Float(map.gridExtent))
        let positions = SemanticMapPicking.positions(of: map)

        // Scope to one volume, then aim at a document in a DIFFERENT one.
        let inScopeVolume = try #require(index.volumes.first?.volumeID)
        let mask = try #require(SemanticMapColouring.scopeMask(
            volumeIDs: [inScopeVolume], map: map, index: index, eraForVolume: { _ in nil }))
        let outsideRow = try #require((0..<map.documentCount).first { mask.flags[$0] == 1 })
        let outside = try #require(map.placement(at: outsideRow))
        let point = SemanticMapLabelLayout.project(
            SIMD2<Float>(Float(outside.x), Float(outside.y)), camera: camera, size: size)

        // Unscoped it is pickable; scoped, the same tap must not return that row.
        #expect(SemanticMapPicking.hit(at: point, positions: positions,
                                       camera: camera, size: size) != nil)
        let scopedHit = SemanticMapPicking.hit(at: point, positions: positions, camera: camera,
                                               size: size, scopeMask: mask.flags)
        #expect(scopedHit?.row != outsideRow, "a ghost was pickable")
        if let scopedHit { #expect(mask.flags[scopedHit.row] == 0) }

        // A lasso over the whole grid: every captured row in scope, and the TOTAL gated too — a
        // total counted over ghosts would make the truncation note describe a cap that never applied.
        let extent = CGFloat(map.gridExtent)
        let corners = [SIMD2<Float>(-Float(extent), -Float(extent)),
                       SIMD2<Float>(Float(extent), -Float(extent)),
                       SIMD2<Float>(Float(extent), Float(extent)),
                       SIMD2<Float>(-Float(extent), Float(extent))]
            .map { SemanticMapLabelLayout.project($0, camera: camera, size: size) }
        let caught = SemanticMapPicking.rows(
            inside: corners, positions: positions, camera: camera, size: size,
            limit: SemanticMapPicking.corpusCaptureLimit, scopeMask: mask.flags)
        #expect(caught.total > 0)
        #expect(caught.total <= mask.documentCount)
        #expect(caught.rows.allSatisfy { mask.flags[$0] == 0 })

        // A mask of the wrong length is IGNORED rather than trusted: silently treating a stale mask
        // as authoritative would filter against the previous scope's rows.
        let stale = [UInt8](repeating: 1, count: 7)
        #expect(SemanticMapPicking.hit(at: point, positions: positions, camera: camera,
                                       size: size, scopeMask: stale) != nil)
    }

    /// The row a pick returns is only useful if it resolves to a document, and identity is STORED in
    /// the artifact rather than derived from the ordinal — the design's implicit keying mis-keyed
    /// 15,097 documents, so this checks the pick lands in the keying that replaced it.
    @MainActor
    @Test("A picked row resolves to a real volume and document")
    func pickedRowResolvesToADocument() async throws {
        let map = try SemanticMapFixture.load().map
        let index = try SemanticMapFixture.load().index
        let size = CGSize(width: 600, height: 600)
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0),
                                       halfExtent: Float(map.gridExtent))
        // Picking scans what is DRAWN. In map mode that is the artifact's own placements, which the
        // kit reads as the model's `mapPoints(from:)` does (`pickingFindsTheNearestDocument` holds
        // the two equal in Xcode).
        let positions = SemanticMapPicking.positions(of: map)

        // Include the volume whose ids are NOT `dN` — `frus1958-60v05mSupp` keys its 628 documents
        // `eta_d1…`, which is exactly the case a shape assumption would break on.
        var rows = Array(stride(from: 0, to: map.documentCount, by: 41_000))
        if let odd = index.rows(forVolume: "frus1958-60v05mSupp")?.lowerBound { rows.append(odd) }
        for row in rows {
            let placement = try #require(map.placement(at: row))
            let point = SemanticMapLabelLayout.project(
                SIMD2<Float>(Float(placement.x), Float(placement.y)), camera: camera, size: size)
            let hit = try #require(SemanticMapPicking.hit(
                at: point, positions: positions, camera: camera, size: size), "row \(row)")
            let document = try #require(index.document(at: hit.row), "row \(hit.row)")
            #expect(!document.volumeID.isEmpty)
            // NOT `hasPrefix("d")`. A first draft asserted that and passed only because the sampled
            // rows happened to be `dN`: `frus1958-60v05mSupp` keys its 628 documents `eta_d1…`, and
            // the corpus also carries `d373a`, `appA` and `s05sub04`. Asserting the shape would
            // have baked in the same assumption that mis-keyed 15,097 documents when the design
            // tried to derive ids from ordinals.
            #expect(!document.documentID.isEmpty, "row \(hit.row)")
            #expect(index.rows(forVolume: document.volumeID)?.contains(hit.row) == true)
            #expect(index.row(documentID: document.documentID,
                              volumeID: document.volumeID) == hit.row,
                    "identity must round-trip for \(document.volumeID)/\(document.documentID)")
        }
    }

    /// The scan runs once per tap, not per frame — but "once per tap" is still a human waiting, so
    /// the cost is measured rather than assumed. A linear pass over 1.9 MB should be well under the
    /// threshold; if this ever fails, a spatial index has become worth its second source of truth.
    @MainActor
    @Test("Picking the whole corpus is fast enough for a tap")
    func pickingIsFastEnough() async throws {
        let map = try SemanticMapFixture.load().map
        let size = CGSize(width: 600, height: 600)
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0),
                                       halfExtent: Float(map.gridExtent))
        // Picking scans what is DRAWN. In map mode that is the artifact's own placements, which the
        // kit reads as the model's `mapPoints(from:)` does (`pickingFindsTheNearestDocument` holds
        // the two equal in Xcode).
        let positions = SemanticMapPicking.positions(of: map)

        // **Best of five batches, not the mean of one.** A wall-clock budget in a suite that also
        // prepares three full-corpus models measures the machine as much as the code: this case has
        // now been raised once (60 ms → 100 ms) and tripped again at 110 ms purely because later
        // cases got heavier. The minimum is the standard answer for a microbenchmark under
        // contention — it is the best the code achieved, which is what "is a tap fast enough" asks,
        // and a busy machine can only push it DOWN toward the truth, never up into a false red.
        var found = 0
        var best: Duration = .seconds(60)
        for _ in 0..<5 {
            let start = ContinuousClock.now
            for step in 0..<5 {
                let point = CGPoint(x: 40 + Double(step) * 26, y: 40 + Double(step) * 26)
                if SemanticMapPicking.hit(at: point, positions: positions,
                                          camera: camera, size: size) != nil {
                    found += 1
                }
            }
            best = min(best, (ContinuousClock.now - start) / 5)
        }
        let each = best
        // 100 ms is the claim: the classic still-feels-immediate threshold for a tap. A full-corpus
        // scan of 314,483 rows costs 55.9 ms per tap alone on this machine, so the budget carries
        // most of a factor of two — headroom against a real regression rather than against the
        // suite's own load, which `best` above cannot be inflated by.
        #if SWIFT_PACKAGE
        // The package, which the web edition's Linux CI also runs, as a debug build on shared runners,
        // holds ten times the device's budget: a guard against a regression in kind, as the web's
        // browser suite holds its frame budget, not a measurement of the runner.
        #expect(each < .seconds(1), "a tap took \(each)")
        #else
        #expect(each < .milliseconds(100), "a tap took \(each)")
        #endif
        #expect(found > 0, "20 taps down the diagonal of a full-corpus map should hit something")
    }

    // MARK: - Lasso

    /// Even-odd, not winding: a hand-drawn path that crosses itself should leave the overlap
    /// *outside*, matching what the stroke looks like. A winding rule would swallow it.
    @Test("Containment is even-odd, and the boundary does not speckle")
    func polygonContainment() {
        let square = [SIMD2<Float>(0, 0), SIMD2<Float>(10, 0),
                      SIMD2<Float>(10, 10), SIMD2<Float>(0, 10)]
        #expect(SemanticMapPicking.contains(polygon: square, x: 5, y: 5))
        #expect(!SemanticMapPicking.contains(polygon: square, x: 15, y: 5))
        #expect(!SemanticMapPicking.contains(polygon: square, x: 5, y: -1))

        // A horizontal edge at the test point's own height is where a naive crossing test counts a
        // vertex twice and punches holes along the edge. Walk a row straight through it.
        for step in 1..<10 {
            #expect(SemanticMapPicking.contains(polygon: square, x: Float(step), y: 5),
                    "hole at x=\(step)")
        }

        // A concave "C": the notch is outside even though it is inside the bounding box.
        let cShape = [SIMD2<Float>(0, 0), SIMD2<Float>(10, 0), SIMD2<Float>(10, 3),
                      SIMD2<Float>(3, 3), SIMD2<Float>(3, 7), SIMD2<Float>(10, 7),
                      SIMD2<Float>(10, 10), SIMD2<Float>(0, 10)]
        #expect(SemanticMapPicking.contains(polygon: cShape, x: 1, y: 5), "the spine is inside")
        #expect(!SemanticMapPicking.contains(polygon: cShape, x: 7, y: 5), "the notch is outside")
    }

    /// The lasso must select what the reader drew — and the denominator must keep counting past the
    /// capture limit, because `WorkingCorpus` stores it as the thing a truncated capture is a
    /// fraction *of*.
    @MainActor
    @Test("A lasso selects the documents inside it and counts every one")
    func lassoSelectsEnclosedDocuments() async throws {
        let map = try SemanticMapFixture.load().map
        let size = CGSize(width: 600, height: 600)
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0),
                                       halfExtent: Float(map.gridExtent))
        // Picking scans what is DRAWN. In map mode that is the artifact's own placements, which the
        // kit reads as the model's `mapPoints(from:)` does (`pickingFindsTheNearestDocument` holds
        // the two equal in Xcode).
        let positions = SemanticMapPicking.positions(of: map)

        // A box around the whole grid encloses the entire corpus.
        let everything = [CGPoint(x: -50, y: -50), CGPoint(x: 650, y: -50),
                          CGPoint(x: 650, y: 650), CGPoint(x: -50, y: 650)]
        let all = SemanticMapPicking.rows(
            inside: everything, positions: positions, camera: camera, size: size, limit: 100)
        #expect(all.total == map.documentCount, "every document is inside a lasso around everything")
        #expect(all.rows.count == 100, "but only the limit is kept")

        // Degenerate paths select nothing rather than everything.
        #expect(SemanticMapPicking.rows(
            inside: [CGPoint(x: 10, y: 10), CGPoint(x: 20, y: 20)],
            positions: positions, camera: camera, size: size, limit: 100).total == 0)

        // A small box around one document's own position must contain it.
        let target = try #require(map.placement(at: 200_000))
        let at = SemanticMapLabelLayout.project(
            SIMD2<Float>(Float(target.x), Float(target.y)), camera: camera, size: size)
        let tight = [CGPoint(x: at.x - 6, y: at.y - 6), CGPoint(x: at.x + 6, y: at.y - 6),
                     CGPoint(x: at.x + 6, y: at.y + 6), CGPoint(x: at.x - 6, y: at.y + 6)]
        let near = SemanticMapPicking.rows(
            inside: tight, positions: positions, camera: camera, size: size, limit: 5_000)
        #expect(near.rows.contains(200_000), "the lasso must contain the point it was drawn around")
    }

    /// The capture limit is the synced record's size budget, so a lasso must respect it and say so
    /// rather than quietly writing a corpus larger than the model was designed for.
    @MainActor
    @Test("A lasso over everything is capped, and reports what it left out")
    func lassoRespectsTheCaptureLimit() async throws {
        let map = try SemanticMapFixture.load().map
        let size = CGSize(width: 600, height: 600)
        let camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0),
                                       halfExtent: Float(map.gridExtent))
        // Picking scans what is DRAWN. In map mode that is the artifact's own placements, which the
        // kit reads as the model's `mapPoints(from:)` does (`pickingFindsTheNearestDocument` holds
        // the two equal in Xcode).
        let positions = SemanticMapPicking.positions(of: map)
        let everything = [CGPoint(x: -50, y: -50), CGPoint(x: 650, y: -50),
                          CGPoint(x: 650, y: 650), CGPoint(x: -50, y: 650)]

        let capped = SemanticMapPicking.rows(
            inside: everything, positions: positions, camera: camera, size: size,
            limit: SemanticMapPicking.corpusCaptureLimit)
        #expect(capped.rows.count == SemanticMapPicking.corpusCaptureLimit)
        #expect(capped.total == map.documentCount)

        let result = SemanticMapPicking.LassoResult(
            documentKeys: (0..<capped.rows.count).map { "v/d\($0)" },
            total: capped.total, regionNames: [])
        #expect(result.isTruncated, "a capture that kept 15,000 of 314,483 is truncated")

        // And a capture inside the limit must NOT claim truncation — `wasTruncatedAtCapture` is a
        // three-state read where a wrong `true` is as misleading as a wrong `false`.
        let whole = SemanticMapPicking.LassoResult(
            documentKeys: ["v/d1", "v/d2"], total: 2, regionNames: [])
        #expect(!whole.isTruncated)
    }

    // MARK: - Semantic axis

    /// The axis is the normalised difference of two poles, and two poles that are the same point have
    /// no direction between them — normalising that would produce a direction made of rounding.
    @Test("An axis is the unit difference of its poles, and identical poles make none")
    func axisIsNormalisedDifference() throws {
        let axis = try #require(SemanticAxis.between(
            negative: [1, 0, 0, 0], negativeLabel: "a",
            positive: [0, 1, 0, 0], positiveLabel: "b"))
        let length = axis.direction.reduce(Float(0)) { $0 + $1 * $1 }.squareRoot()
        #expect(abs(length - 1) < 1e-5, "direction must be unit-norm, was \(length)")
        #expect(axis.direction[0] < 0, "away from the negative pole")
        #expect(axis.direction[1] > 0, "toward the positive pole")

        #expect(SemanticAxis.between(negative: [1, 2, 3], negativeLabel: "a",
                                     positive: [1, 2, 3], positiveLabel: "b") == nil)
        #expect(SemanticAxis.between(negative: [], negativeLabel: "a",
                                     positive: [], positiveLabel: "b") == nil)
        #expect(SemanticAxis.between(negative: [1, 0], negativeLabel: "a",
                                     positive: [0, 1, 0], positiveLabel: "b") == nil,
                "mismatched widths have no difference")
    }

    /// The bit convention is the artifact's and must not be re-derived: MSB-first, with zero packed
    /// as a SET bit. Get it backwards and every coordinate is still a plausible number.
    @Test("Projection reads sign bits MSB-first, set-bit-positive")
    func projectionReadsTheArtifactsBitOrder() {
        // A 16-dimension axis pointing entirely at dimension 0.
        var direction = [Float](repeating: 0, count: 16)
        direction[0] = 1
        let axis = SemanticAxis(direction: direction, negativeLabel: "a", positiveLabel: "b")

        // 0b1000_0000 sets the MOST significant bit, which is dimension 0.
        var bytes: [UInt8] = [0b1000_0000, 0b0000_0000]
        var high = Float(0)
        bytes.withUnsafeBytes { raw in
            high = axis.project(signBitsAt: raw.baseAddress!, row: 0, bytesPerRow: 2)
        }
        #expect(high > 0, "a set high bit is +1 along dimension 0")

        bytes = [0b0111_1111, 0b1111_1111]
        var low = Float(0)
        bytes.withUnsafeBytes { raw in
            low = axis.project(signBitsAt: raw.baseAddress!, row: 0, bytesPerRow: 2)
        }
        #expect(low < 0, "a clear high bit is -1 along dimension 0")
        #expect(abs(high + low) < 1e-5, "the two must be exact opposites on this axis")

        // The coordinate is a cosine: a document whose every bit agrees with a uniform axis lands at
        // exactly 1, which is what bounds the slice grid.
        let uniform = SemanticAxis(
            direction: [Float](repeating: 1 / Float(16).squareRoot(), count: 16),
            negativeLabel: "a", positiveLabel: "b")
        let allSet: [UInt8] = [0xFF, 0xFF]
        var extreme = Float(0)
        allSet.withUnsafeBytes { raw in
            extreme = uniform.project(signBitsAt: raw.baseAddress!, row: 0, bytesPerRow: 2)
        }
        #expect(abs(extreme - 1) < 1e-5, "all bits agreeing is the +1 end, was \(extreme)")
    }

    /// Dequantizing a centroid is `code * scale`, and the poles depend on it being exactly that.
    @Test("Centroid dequantization is code times scale")
    func centroidDequantization() {
        let vector = SemanticAxis.dequantize(codes: [127, -128, 0, 64], scale: 0.01)
        #expect(abs(vector[0] - 1.27) < 1e-5)
        #expect(abs(vector[1] + 1.28) < 1e-5)
        #expect(vector[2] == 0)
        #expect(abs(vector[3] - 0.64) < 1e-5)
    }

    /// Builds a cluster record for the layout tests.
    /// - Parameters:
    ///   - id: Cluster id.
    ///   - terms: Its label terms.
    ///   - x: Grid x of its centre.
    ///   - y: Grid y of its centre.
    ///   - documents: How many documents it holds.
    /// - Returns: The cluster.
    private func makeCluster(
        id: Int, terms: [String], x: Int, y: Int, documents: Int
    ) -> SemanticMapArtifacts.Cluster {
        SemanticMapArtifacts.Cluster(
            id: id, terms: terms, documentCount: documents,
            centreX: x, centreY: y, eraCounts: [:])
    }

    // MARK: - Wiring

    #if !SWIFT_PACKAGE
    // Reads the app's view.
    @Test("The map surface reads the bundled artifact rather than a developer file")
    func surfaceReadsTheBundle() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift"),
            encoding: .utf8)
        #expect(source.contains("BundledSemanticMap.prepare()"))
        #expect(source.contains("BundledSemanticMap.vectors"))
        // The spike's fallbacks are gone: a device with no map says so rather than inventing one.
        #expect(!source.contains("syntheticCloud"))
        #expect(!source.contains("spikeCoordsPath"))
    }
    #endif
}

// MARK: - Export (UI review M-20 / F-28)

/// Pins the map's CSV: its ranking, its era columns, and the one sentence that would be a lie.
@Suite("Semantic map — export")
@MainActor
struct SemanticMapExportTests {

    /// A three-region index whose counts and eras are all distinct, so a mis-mapped column or a
    /// mis-ordered row cannot coincidentally look right.
    private func index() -> SemanticMapArtifacts.MapIndex {
        SemanticMapArtifacts.MapIndex(
            schema: 1,
            generated: "2026-08-12",
            provenanceDigest: "deadbeef",
            documentCount: 1_000,
            gridExtent: 30_000,
            layout: SemanticMapArtifacts.MapIndex.Layout(
                method: "PCA-50 -> UMAP-2 (cosine)", sourceDims: 256, neighbors: 15,
                minDist: 0.1, seed: 18_610_810,
                clustering: "HDBSCAN(min_cluster_size=250)", unclusteredCount: 400,
                labelSampling: "c-TF-IDF over 300 per cluster"),
            clusters: [
                // Deliberately NOT in rank order, and the two 200s tie so the id tiebreak is live.
                SemanticMapArtifacts.Cluster(id: 7, terms: ["beta", "second"], documentCount: 200,
                                             centreX: 10, centreY: -20,
                                             eraCounts: ["1": 150, "2": 50]),
                SemanticMapArtifacts.Cluster(id: 3, terms: ["alpha", "first"], documentCount: 400,
                                             centreX: -5, centreY: 5,
                                             eraCounts: ["0": 400]),
                SemanticMapArtifacts.Cluster(id: 4, terms: ["gamma", "third"], documentCount: 200,
                                             centreX: 0, centreY: 0,
                                             eraCounts: ["3": 200]),
            ])
    }

    @Test("Rows are the map's own ranking: count descending, id breaking ties")
    func rowsFollowTheMapsRanking() {
        let table = SemanticMapExport.regionsTable(clusters: index().clusters)
        let ids = table.rows.map { $0.cells[0] }
        // 400 first; then the two 200s in id order (4 before 7) — NOT artifact order, which would
        // give 7, 3, 4. The map draws its labels by this comparator, so the top of this table is
        // the set of names a reader can actually see on screen.
        #expect(ids == ["3", "4", "7"])
    }

    @Test("Era counts land in the column their key names")
    func eraCountsMapToTheRightColumns() throws {
        let table = SemanticMapExport.regionsTable(clusters: index().clusters)
        let eraStart = 5   // Region, Terms, Documents, Centre X, Centre Y
        #expect(table.columns.count == eraStart + CoverageEra.allCases.count)
        // The artifact keys eraCounts by CoverageEra's RAW VALUE as a string. A reader that
        // treated the dictionary's own ordering as the column order would scramble every row.
        let alpha = try #require(table.rows.first { $0.cells[0] == "3" })
        #expect(Array(alpha.cells[eraStart...]) == ["400", "0", "0", "0"])
        let gamma = try #require(table.rows.first { $0.cells[0] == "4" })
        #expect(Array(gamma.cells[eraStart...]) == ["0", "0", "0", "200"])
        let beta = try #require(table.rows.first { $0.cells[0] == "7" })
        #expect(Array(beta.cells[eraStart...]) == ["0", "150", "50", "0"])
    }

    /// The trap this whole factory exists to avoid.
    ///
    /// `AnalyticsProvenance`'s default corpus caveat says counts "cover only the N volume(s)
    /// indexed on this device, not the entire FRUS series". For every other analytics surface that
    /// is true. For the map it is false: the artifact is bundled and draws all 314,483 documents
    /// with nothing downloaded. Shipping the default would put a false methods statement in a file
    /// written to outlive the screen — worse than exporting nothing.
    @Test("The corpus sentence says the map is bundled, not device-limited")
    func corpusStatementDescribesTheBundledArtifact() {
        let provenance = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil,
            lens: .cluster, indexedVolumeCount: 3)
        let caveat = provenance.corpusCaveat
        // Row Copy-3 (decision 602, rule 19): the count is grouped, "1,000", where it printed "1000"; re-taken under
        // decision 9.
        #expect(caveat.contains("1,000"), "the whole-series document count must be stated, grouped")
        #expect(!caveat.hasPrefix("Corpus: counts cover only"),
                "the default device-limited caveat is false for a bundled artifact")
        #expect(caveat.contains("3"), "the openable-volume count is still owed to the reader")
    }

    @Test("The unclustered documents are disclosed, not silently dropped")
    func coverageCaveatNamesTheUnclustered() {
        let provenance = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil,
            lens: .cluster, indexedVolumeCount: 0)
        // 400 of 1,000 are in no region, so no row below can describe them. A regions table that
        // did not say so would read as a description of the whole corpus.
        let joined = provenance.extraCaveats.joined(separator: " ")
        #expect(joined.contains("600"))
        #expect(joined.contains("400"))
    }

    /// **The lens's own caveat has to reach the export, and until now it reached only the screen.**
    ///
    /// A lens carries a `caption` exactly when its colouring would otherwise overstate the
    /// evidence: the provenance lens assigns each volume the category its source notes name most
    /// often, which is a plurality and not a majority for 76 of the 478 volumes it colours.
    /// `provenance` used to
    /// take a lens LABEL, so the caption was structurally unreachable — a figure or CSV taken on
    /// that lens made a stronger claim than the data supports and said nothing about it.
    @Test("A lens with a caveat carries it into the export; one without adds nothing")
    func lensCaptionReachesTheExport() throws {
        let flagged = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil,
            lens: .provenance, indexedVolumeCount: 1)
        let caption = try #require(SemanticMapLens.provenance.caption(namesRegions: false))
        #expect(flagged.extraCaveats.contains { $0 == caption })
        #expect(flagged.extraCaveats.joined(separator: " ").contains("plurality"))

        // `.era` has no caption, and must not acquire one — an empty caveat line would read as a
        // qualification the lens does not make.
        #expect(SemanticMapLens.era.caption(namesRegions: false) == nil && SemanticMapLens.era.caption(namesRegions: true) == nil)
        let plain = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil,
            lens: .era, indexedVolumeCount: 1)
        #expect(plain.extraCaveats.count == flagged.extraCaveats.count - 1)
        #expect(!plain.extraCaveats.contains { $0.isEmpty })
    }

    // MARK: - The figure's frame (gap 5)

    /// **A figure is a photograph of a view, and the view is not the reader's.** The export frames
    /// from its own plate rectangle, so the field of view differs from a wide Mac window's; nothing
    /// on the plate said so, and nothing said which camera produced it.
    @Test("A figure states its frame; a table has none to state")
    func figureStatesItsFrame() {
        let frame = SemanticMapExport.FigureFrame(
            camera: SemanticMapCamera(centre: SIMD2<Float>(120, -240), halfExtent: 4_000),
            size: CGSize(width: 1144, height: 900),
            labelledRegionCount: 12, positions: [.zero, SIMD2(30_000, 0)], scopeFlags: nil)
        let figure = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil,
            lens: .cluster, indexedVolumeCount: 1, figureTitle: "Semantic map", frame: frame)
        let text = figure.extraCaveats.joined(separator: " ")
        #expect(text.contains("centered at 120 across and -240 up on the map’s own grid"), "the camera centre")
        #expect(text.contains("These numbers only record which part of the map is shown."),
                "the coordinates must be given with the warning against reading them as measurement")
        // The picture's size in points is no fact about the map, the app has nowhere to enter a camera, and the line on
        // reading position already says that the map has no axis, scale, or origin (row L169; the owner's answer 728).
        #expect(!text.contains("1144") && !text.contains("restored") && !text.contains("no axis, no scale"))

        // The regions CSV lists every region whatever was on screen, so a frame sentence there
        // would describe a framing the table does not depend on.
        let table = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil,
            lens: .cluster, indexedVolumeCount: 1)
        #expect(!table.extraCaveats.joined(separator: " ").contains("Frame:"))
    }

    /// The label layer re-runs its spacing rule against the export rectangle, so the figure can
    /// name regions the reader never saw named — and the plate is the only place that can say so.
    @Test("A figure says how many regions it names, and a slice says nothing")
    func figureStatesItsLabelCount() {
        func caveats(labelled: Int) -> String {
            SemanticMapExport.provenance(
                index: index(), scopeLabel: nil, scopedDocumentCount: nil,
                lens: .cluster, indexedVolumeCount: 1, figureTitle: "Semantic map",
                frame: SemanticMapExport.FigureFrame(
                    camera: SemanticMapCamera(centre: .zero, halfExtent: 4_000),
                    size: CGSize(width: 1144, height: 900),
                    labelledRegionCount: labelled, positions: [.zero], scopeFlags: nil)
            ).extraCaveats.joined(separator: " ")
        }
        // 3 regions in the fixture index.
        #expect(caveats(labelled: 2).contains("Region names shown: the 2 of 3 that fit this figure. FRUS Explorer’s own window may show others."))
        #expect(caveats(labelled: 1).contains("Region names shown: the 1 of 3 that fits this figure."))
        #expect(caveats(labelled: 3).contains("Region names shown: all 3."))
        // A slice draws no labels at all; `sliceDescription` explains that, and a "0 of 3" line
        // would contradict it by implying names were selected and none fitted.
        #expect(!caveats(labelled: 0).contains("Region names shown"))
    }

    /// Row L176 (the owner's answer 831). 140 regions share 15 colors, so no color names a region. Only a figure of the
    /// map with names on it can send a reader to them.
    @Test("The regions' lens sends a reader to the names where there are some, and elsewhere says that a color doesn't name a region")
    func regionColorsGoByTheNamesWhereThereAreSome() {
        let byName = "Each color marks several regions, so go by the names on the map."
        let alone = "Each color marks several of the semantic map’s regions, so a color alone does not say which."
        #expect(SemanticMapLens.cluster.caption(namesRegions: true) == byName)
        #expect(SemanticMapLens.cluster.caption(namesRegions: false) == alone)
        func caveats(slice: Bool = false, labelled: Int?) -> [String] {
            SemanticMapExport.provenance(
                index: index(), scopeLabel: nil, scopedDocumentCount: nil, lens: .cluster, indexedVolumeCount: 1,
                slice: slice ? (from: "a", to: "b") : nil,
                frame: labelled.map {
                    SemanticMapExport.FigureFrame(camera: SemanticMapCamera(centre: .zero, halfExtent: 4_000),
                                                  size: CGSize(width: 1144, height: 900), labelledRegionCount: $0,
                                                  positions: [.zero], scopeFlags: nil)
                }).extraCaveats
        }
        #expect(caveats(labelled: 2).last { $0.hasPrefix("Each color") } == byName)
        #expect(caveats(labelled: 0).last { $0.hasPrefix("Each color") } == alone, "a figure zoomed in past every name")
        #expect(caveats(labelled: nil).last { $0.hasPrefix("Each color") } == alone, "the regions table")
        #expect(caveats(slice: true, labelled: 0).last { $0.hasPrefix("Each color") } == alone, "a slice")
    }

    /// "Grouped by: Documents" stood over a table with a row for each region.
    @Test("The regions table is grouped by region")
    func regionsTableIsGroupedByRegion() {
        let table = SemanticMapExport.provenance(index: index(), scopeLabel: nil, scopedDocumentCount: nil, lens: .cluster,
                                                 indexedVolumeCount: 1)
        #expect(table.axisLabel == "Region")
    }

    /// Fully zoomed out, the honest sentence is that nothing is cropped — not a span in units
    /// wider than the plane itself. At 30,000 units of half-extent, the grid's own and the frame the app gives the whole
    /// map (`frameAll`): until L126 (#2213) this asked at 32,768, which the app never frames, and passed while every
    /// figure the app made of the whole map gave a span.
    @Test("A whole-map frame says so rather than printing a span past the grid")
    func wholeMapFrameSaysSo() {
        let text = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil,
            lens: .cluster, indexedVolumeCount: 1, figureTitle: "Semantic map",
            frame: SemanticMapExport.FigureFrame(
                camera: SemanticMapCamera(centre: .zero, halfExtent: Float(index().gridExtent)),
                size: CGSize(width: 1144, height: 900),
                labelledRegionCount: 1, positions: [.zero, SIMD2(-30_000, 21_722)], scopeFlags: nil)
        ).extraCaveats.joined(separator: " ")
        #expect(text.contains("Frame: the figure shows the whole map."))
        #expect(!text.contains("units wide"))
    }

    /// The caveats are shared by the regions CSV and the figure, so wording that assumes a table
    /// is false on half the exports it ships in.
    @Test("No caveat assumes the export is a table")
    func caveatsDoNotAssumeATable() {
        let provenance = SemanticMapExport.provenance(
            index: index(), scopeLabel: "Truman", scopedDocumentCount: 120,
            lens: .provenance, indexedVolumeCount: 1)
        let text = (provenance.extraCaveats + [provenance.corpusCaveat])
            .joined(separator: " ").lowercased()
        for phrase in ["row below", "this table was taken", "rows below"] {
            #expect(!text.contains(phrase), "a figure has no \(phrase)")
        }
    }

    @Test("A scoped export says the rows are counted inside that scope")
    func scopedExportStatesItsScope() {
        let provenance = SemanticMapExport.provenance(
            index: index(), scopeLabel: "Truman", scopedDocumentCount: 120,
            lens: .era, indexedVolumeCount: 5)
        #expect(provenance.corpusCaveat.contains("120"))
        #expect(provenance.scopeDescription == "Truman")
    }

    /// Row 1.1's copy pass (answer 382): whoever reads an exported slice hasn't seen the screen's volume ids.
    @Test("A slice's export names its volumes by their short citations, the second by its locator where the years match")
    func sliceVolumesByShortCitation() throws {
        let manifest = Dictionary(try testManifestEntries().map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
        func names(_ from: String, _ to: String) -> (from: String, to: String) {
            SemanticMapExport.sliceVolumeNames(negative: (from, manifest[from]), positive: (to, manifest[to]))
        }
        let sameYears = names("frus1961-63v05", "frus1961-63v14")
        #expect(sameYears.from == "FRUS, 1961–1963, vol. V")
        #expect(sameYears.to == "vol. XIV")
        let otherYears = names("frus1958-60v04", "frus1961-63v05")
        #expect(otherYears.from == "FRUS, 1958–1960, vol. IV")
        #expect(otherYears.to == "FRUS, 1961–1963, vol. V")
        let unknown = names("frus1961-63v05", "frus2099v01")
        #expect(unknown.from == "FRUS, 1961–1963, vol. V")
        #expect(unknown.to == "frus2099v01", "a volume the catalogue does not know keeps its id")
        // In the sentence, a short citation is closed by a comma, as the ruling's text has it; an id is not.
        #expect(SemanticMapExport.sliceCaveat(from: sameYears.from, to: sameYears.to)
            .contains("leans in meaning from FRUS, 1961–1963, vol. V, toward vol. XIV. Up and down"))
        #expect(SemanticMapExport.sliceCaveat(from: "frus1961-63v05", to: "frus1961-63v14")
            .contains("leans in meaning from frus1961-63v05 toward frus1961-63v14. Up and down"))
    }

    /// Row 1.1's copy pass (answer 386): the method in sentences, its figures read from the notes `SemanticVectorsGenerator`
    /// writes; a note in any other form gives the notes as written, so the line never states a step the map did not take.
    @Test("The method line reads its figures from the map's notes, and gives the notes as written in any other form")
    func methodLineReadsTheNotes() {
        let english = Locale(identifier: "en_US")
        func layout(method: String = "PCA-50 -> UMAP-2 (cosine)",
                    clustering: String = "HDBSCAN(min_cluster_size=250) over the 2-D embedding",
                    labels: String = "c-TF-IDF over up to 300 stride-sampled documents per cluster (41670 read of 226557 clustered)")
            -> SemanticMapArtifacts.MapIndex.Layout {
            SemanticMapArtifacts.MapIndex.Layout(method: method, sourceDims: 1024, neighbors: 15, minDist: 0.1, seed: 1,
                                                  clustering: clustering, unclusteredCount: 0, labelSampling: labels)
        }
        #expect(SemanticMapExport.methodLine(layout(), locale: english)
            == "Method: each document’s 1,024-dimension embedding was reduced to 50 dimensions (PCA) and then to the map’s "
            + "two (UMAP, cosine distance, 15 neighbors), and clustered with HDBSCAN, at least 250 documents to a cluster. "
            + "Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to 300 of its documents, sampled "
            + "evenly: 41,670 of the 226,557 clustered.")
        for other in [layout(method: "UMAP-2 (cosine)"), layout(clustering: "HDBSCAN(min_cluster_size=250)"),
                      layout(labels: "c-TF-IDF over 300 per cluster")] {
            #expect(SemanticMapExport.methodLine(other, locale: english)
                == "Method: \(other.method) from 1,024 dimensions (neighbors 15), clustered with \(other.clustering). "
                + "Labels: \(other.labelSampling).")
        }
    }
}

// MARK: - Region tap (UI review F-29 / M-21)

/// Pins the region card's two arithmetic rules, both of which fail silently if broken.
@Suite("Semantic map — region card")
@MainActor
struct SemanticMapRegionCardTests {

    /// The era rows must keep every key, including ones this app has no case for.
    ///
    /// The generator emits `"unknown"` for a volume with no parseable coverage year, and `"3"`
    /// (1991–present) becomes reachable the moment such a volume enters the manifest. A card that
    /// only rendered `CoverageEra` cases would drop those documents, and the rows would stop
    /// summing to the headline count with nothing on screen to say why.
    @Test("Era rows account for every document in the region")
    func eraRowsSumToTheHeadline() {
        let cluster = SemanticMapArtifacts.Cluster(
            id: 1, terms: ["a"], documentCount: 100, centreX: 0, centreY: 0,
            eraCounts: ["0": 10, "1": 20, "2": 30, "unknown": 40])
        let rows = SemanticMapRegionRows.eraRows(cluster)
        // The counts are grouped for the locale since #1478 ("3,803"), so read the digits.
        let summed = rows.compactMap { Int($0.count.filter(\.isNumber)) }.reduce(0, +)
        #expect(summed == cluster.documentCount,
                "the rows must account for every document the headline claims")
        #expect(rows.count == 4, "an unrecognised era key must be shown, not dropped")
    }

    /// Only the eras actually present are drawn.
    @Test("An era with no documents is not given a row")
    func absentErasAreNotDrawn() {
        let cluster = SemanticMapArtifacts.Cluster(
            id: 2, terms: ["b"], documentCount: 50, centreX: 0, centreY: 0,
            eraCounts: ["2": 50])
        let rows = SemanticMapRegionRows.eraRows(cluster)
        // Iterating CoverageEra.allCases would print a permanently empty "1991–present" on every
        // card in the shipped artifact — a zero is a claim about the corpus, not a missing value.
        #expect(rows.count == 1)
        #expect(rows[0].count == "50")
    }

    /// Eras are drawn oldest-first regardless of dictionary order.
    @Test("Era rows are in era order, not dictionary order")
    func eraRowsAreOrdered() {
        let cluster = SemanticMapArtifacts.Cluster(
            id: 3, terms: ["c"], documentCount: 6, centreX: 0, centreY: 0,
            eraCounts: ["2": 3, "0": 1, "1": 2])
        let counts = SemanticMapRegionRows.eraRows(cluster).map(\.count)
        #expect(counts == ["1", "2", "3"])
    }
}

// MARK: - Handoff (UI review F-28)

/// Pins the map's Handoff payload and, above all, its registration.
@Suite("Semantic map — handoff")
@MainActor
struct SemanticMapHandoffTests {

    @Test("A request survives the userInfo round trip")
    func requestRoundTrips() throws {
        let request = SemanticMapRequest(volumeIDs: ["frus1969v12", "frus1969v13"],
                                         scopeLabel: "Nixon", lensRawValue: "era")
        let restored = try #require(SemanticMapRequest.from(userInfo: request.userInfo))
        #expect(restored == request)
    }

    @Test("An unscoped map round-trips as unscoped, not as an empty scope")
    func unscopedRoundTrips() throws {
        // The keys are omitted rather than encoded as null, so this also pins that an absent key
        // reads as "whole series" — the difference between showing the corpus and showing nothing.
        let request = SemanticMapRequest(volumeIDs: nil, scopeLabel: nil, lensRawValue: "cluster")
        #expect(request.userInfo.count == 1)
        let restored = try #require(SemanticMapRequest.from(userInfo: request.userInfo))
        #expect(restored.volumeIDs == nil)
        #expect(restored.scopeLabel == nil)
    }

    @Test("A payload with no lens is refused")
    func lessPayloadIsRefused() {
        // The one field with no sensible default. Everything else absent means "whole series".
        #expect(SemanticMapRequest.from(userInfo: ["scopeLabel": "Nixon"]) == nil)
        #expect(SemanticMapRequest.from(userInfo: nil) == nil)
    }

    @Test("An unknown lens is kept, not rejected")
    func unknownLensSurvives() throws {
        // An older build receiving a lens it has no case for should still open the scoped map;
        // the view ignores a lens it cannot resolve rather than dropping the whole continuation.
        let restored = try #require(SemanticMapRequest.from(userInfo: ["lens": "notALens"]))
        #expect(restored.lensRawValue == "notALens")
        #expect(SemanticMapLens(rawValue: restored.lensRawValue) == nil)
    }

    @Test("Slice poles survive the userInfo round trip, and only as a pair")
    func polesRoundTrip() throws {
        // W-2 (the F-28 remainder): a sliced map continues sliced. Both poles or neither —
        // a lone pole cannot draw a slice, only a half-finished axis card.
        let sliced = SemanticMapRequest(volumeIDs: nil, scopeLabel: nil, lensRawValue: "cluster",
                                        axisNegativeVolumeID: "frus1969v12",
                                        axisPositiveVolumeID: "frus1981-88v03")
        let restored = try #require(SemanticMapRequest.from(userInfo: sliced.userInfo))
        #expect(restored.axisNegativeVolumeID == "frus1969v12")
        #expect(restored.axisPositiveVolumeID == "frus1981-88v03")

        let lonePole = SemanticMapRequest(volumeIDs: nil, scopeLabel: nil,
                                          lensRawValue: "cluster",
                                          axisNegativeVolumeID: "frus1969v12")
        #expect(lonePole.userInfo["axisNegative"] == nil,
                "a half-picked axis is a gesture in progress, not an analysis to hand off")
        // And an old payload with no pole keys decodes with nils, not a failure.
        let old = try #require(SemanticMapRequest.from(userInfo: ["lens": "cluster"]))
        #expect(old.axisNegativeVolumeID == nil && old.axisPositiveVolumeID == nil)
    }

    @Test("Poles are part of the window identity")
    func polesKeyTheWindow() {
        // Two maps sliced along different axes are two windows — the same rule this type
        // documents for scopes and reveals. Without it, opening a second slice would focus the
        // first window and silently do nothing.
        let flat = SemanticMapRequest.wholeCorpus
        var sliced = SemanticMapRequest.wholeCorpus
        sliced.axisNegativeVolumeID = "frus1969v12"
        sliced.axisPositiveVolumeID = "frus1981-88v03"
        #expect(flat != sliced)
    }

    #if !SWIFT_PACKAGE
    // The app's Info.plist and its activity types.
    /// **The test that would have caught the whole feature being dead.**
    ///
    /// Handoff routes an activity to an app only if its type string is registered in that target's
    /// `Info.plist` under `NSUserActivityTypes`. Publishing and continuing can both be perfectly
    /// wired and the feature still does nothing. Nothing in this repo pinned that registration —
    /// `grep NSUserActivityTypes FRUSExplorerTests/` was empty before this — and the plists are
    /// **generated by XcodeGen from `project.yml`**, so editing a plist by hand is reverted by the
    /// next `xcodegen generate`. This reads the built app's own plist, so it fails whether the
    /// declaration was never added or was regenerated away.
    @Test("Every activity type the app publishes is registered for Handoff")
    func activityTypesAreRegistered() throws {
        let declared = try #require(
            Bundle.main.object(forInfoDictionaryKey: "NSUserActivityTypes") as? [String])
        #expect(declared.contains(AppActivityTypes.document))
        #expect(declared.contains(AppActivityTypes.semanticMap),
                "the semantic map publishes this type; unregistered, Handoff silently ignores it")
    }
    #endif
}

// MARK: - The map's sources (PV-1)

extension SemanticMapExportTests {

    /// The map's export stated "Read from … the FRUS volumes, and from no other source" above positions this app's
    /// model computed: `semantic-map-index.json` is `.appModel` in `BundledArtifactProvenance`, and the export passed no
    /// sources (the 2026-09-28 audit).
    @Test("The map's export states that this app's model placed its documents (PV-1)")
    func mapStatesTheModel() {
        let provenance = SemanticMapExport.provenance(
            index: index(), scopeLabel: nil, scopedDocumentCount: nil, lens: .cluster, indexedVolumeCount: 3)
        #expect(provenance.sources == [.frusText, .appModel], "\(provenance.sources)")
        #expect(provenance.csvPreambleLines.joined(separator: "\n")
            .contains(ProvenanceSource.appModel.methodSentence), "the CSV does not say the model computed the map")
    }
}
