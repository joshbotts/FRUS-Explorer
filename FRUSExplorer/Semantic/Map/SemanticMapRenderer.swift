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
import MetalKit
import simd

/// Draws the whole corpus in one call.
///
/// The design (`Vector-Embeddings-Semantic-Design.md` §6.3) budgets the discovery map's rendering as
/// "the one place this workstream buys new rendering machinery — budget it honestly (it is a session,
/// not an afternoon)", and specifies **Metal with level-of-detail** on the grounds that SwiftUI
/// `Canvas` degrades past ~20–50k points and the corpus is 6–15× that. This began as the spike that
/// tested the first half of that claim. **The measurement came back: one draw call over 314,483
/// points costs ~0.05 ms**, so level-of-detail is an optimisation this surface has never needed, and
/// none of §6.3's LOD machinery was built.
///
/// ## What it does
///
/// Uploads every document's grid position once and then moves only the camera. Points are drawn as
/// round sprites in a single instanced draw call; colour is a palette *index* per point, so switching
/// lens rewrites 314 KB rather than 5 MB and the palette can follow the theme without touching
/// positions.
///
/// The artifact packs a placement into 6 bytes, but `MapPoint` measures **size 6, alignment 4, stride
/// 8** — `Array.withUnsafeBytes` hands `makeBuffer` the strided length, so the vertex buffer is 8
/// bytes per document, 2.5 MB for the corpus rather than the 1.26 MB an earlier version of this
/// comment claimed. The Metal struct has the same layout, which is what makes the indexing agree.
///
/// **Frames are produced on demand, and this class produces them.** The view is paused with MetalKit's
/// draw notifications off, and every mutator here asks for a frame, which `drawPendingFrame()` draws by
/// calling the view's `draw()`. So a map nobody is touching costs nothing; see `setNeedsRedraw()`.
/// That is the one thing to know before adding state that affects the picture — a new stored property
/// without a `didSet` will simply not appear until something else moves.
///
/// ## What it deliberately does not do
///
/// No density layer and no level-of-detail. Region labels and picking exist but are not the
/// renderer's: they are pure functions over the same camera in `SemanticMapLabels` and
/// `SemanticMapPicking`, which is what lets them be tested without a GPU.
///
/// **Main-actor-isolated, and that is load-bearing rather than tidiness.** `MTKView` is
/// `NS_SWIFT_UI_ACTOR`, so asking a view to draw is a main-actor call; the two `MTKViewDelegate`
/// witnesses are main-actor for the same reason, and every caller — `SemanticMapModel` and the
/// representable — already was. An earlier version of this file left the class nonisolated and
/// claimed in a comment that "a renderer is a perfectly reasonable thing to build off the main
/// actor". It is not: the class is not `Sendable`, so a renderer built elsewhere could not legally
/// reach the `@MainActor` model that must own it, and the compiler said so — a clean build of the
/// macOS scheme emitted *main actor-isolated property 'needsDisplay' can not be mutated from a
/// nonisolated context*, against a repo rule of zero source warnings.
///
/// Version history:
///   1.0 — V-4a: initial spike
///   1.1 — V-4: promoted with the map into Semantic Analytics. On-demand drawing replaces the
///         free-running 60 fps loop, and the pipeline is compiled once per process rather than once
///         per view-struct initialisation. Main-actor-isolated, which the redraw path requires.
///   1.2 — W-3 (#1007): the offscreen export path. `draw(in:)`'s encoding half is extracted into
///         `encode(into:buffer:uniforms:)` — ONE encode path, two callers — and
///         `renderOffscreen(pixelSize:supersample:clearColor:)` renders the same corpus through the
///         same pipeline into a private texture and reads it back as a `CGImage`. The offscreen
///         call builds its OWN uniforms (aspect from the export texture, point size scaled to the
///         export height) and never touches the stored view state, so the restore guarantee is
///         structural rather than procedural.
///   1.3 — A3c (#1700): the renderer draws each frame itself, through the view's `draw()` on the next
///         main-queue turn, where it used to mark the view dirty and leave the frame to MetalKit. On
///         macOS that path ran through a dispatch source a closed window cancels, so a map whose
///         window had been closed and reopened never drew again; see `setNeedsRedraw()`.
///   1.4 — 2026-12-01 (row L76, #2119): an optional link layer, which the series' cross-reference graph
///         sets and the map never does — `setLinks(pairs:count:footnotes:)`, drawn under the points
///         in the same pass, additively, each link's brightness read from its two documents' scope
///         flags. The shader is compiled once per process for both pipelines (`library(for:)`).
///   1.5 — 2026-12-01 (row L81, decision 383): a small scope's markers — `setMarkers(rows:)`,
///         drawn last in the same pass by an indexed draw over the marked rows, a ring, a gap and a
///         core in the lens's colour at `markerDiameter` points, scaled in an export as the points are
///   1.6 — 2026-12-04 (row L97, #2159): a footnote's line reads on the Mac's screen — its weight 0.35
///         where the whole graph fills a thousand pixels or fewer, rising with the square root of the
///         magnification to the text's 0.55 (`footnoteLinkWeight(pixelsPerUnit:)`), and the links blended
///         as a screen, so that where many gather they near white rather than clipping to it
///   1.7 — 2026-12-17 (row L137, #2265): `markerDiameter(inFrameOfHeight:)`, a marker's size in the frame a
///         host labels, which a figure's plate draws larger than the screen when the view is shorter than it
///   1.8 — 2026-12-28 (row L189): the points grow as the camera comes closer than the whole layout
///         (`growth(whole:halfExtent:)`), on the screen and in an export alike
@MainActor
final class SemanticMapRenderer: NSObject, MTKViewDelegate {

    /// One document as the GPU sees it. Layout must match `MapPoint` in the shader exactly.
    struct MapPoint {
        /// Grid position, as stored in the artifact.
        var position: SIMD2<Int16>
        /// Index into the active palette.
        var colourIndex: UInt8
        /// Per-document bits. Bit 0 is **out of scope**, which the shader ghosts; the rest are
        /// still free (selection and the anchor's own row are the obvious next tenants).
        var flags: UInt8
    }

    /// Camera and appearance, mirroring `MapUniforms` in the shader.
    struct Uniforms {
        var centre: SIMD2<Float>
        var scale: SIMD2<Float>
        var pointSize: Float
        var alpha: Float
        /// 1 while a scope is active, 0 otherwise.
        ///
        /// The shader needs to know, because "in scope" has to look different from every colour the
        /// unscoped map already uses — and the one it collided with was the cluster lens's own dim
        /// achromatic ground for the unclustered 28%.
        var scopeActive: Float
    }

    /// The link layer's appearance, mirroring `LinkUniforms` in the shader (L76).
    struct LinkUniforms {
        /// Links before this place stand in footnotes; the rest in editorial notes or the text. The
        /// links file is in that order, so a link's kind is its place.
        var footnoteCount: UInt32
        /// 1 while a scope is active, 0 otherwise.
        var scopeActive: Float
        /// What one footnote's line adds to a pixel, before the layer's alpha.
        var footnoteWeight: Float
        /// What one line of the text adds to a pixel.
        var textWeight: Float
    }

    /// What one footnote's line adds where the plate holds the graph's whole extent in a thousand
    /// pixels or fewer (row L97, #2159): fainter than a line of the text, so that the web brightens
    /// where the editors' footnotes gather, and bright enough that a line alone still reads.
    ///
    /// **0.11 until L97, which the Mac's screen did not show** (#2159). It followed the website's
    /// image, which the series maps tool draws (`tools/series-maps/maps_graph.py`) on a canvas of
    /// 3,840 pixels by 2,160 at twice that size, the graph 1,868 pixels across, each footnote's line
    /// adding 0.27 of its colour to a sum the tool turns to brightness as `1 − exp(−sum)`. The Mac's
    /// window holds the graph in 1,040 pixels, where 42% of the lit pixels hold a line alone and 77%
    /// three or fewer: at 0.11, added, a line alone came to 1.2:1 against the ground and the median
    /// lit pixel to 1.5:1, so the web read as a few bright knots on black. At 0.35, blended as a
    /// screen (0.36 in that window, by the rule below), a line alone comes to 2.0:1 and the median
    /// lit pixel to 3.7:1, while 2.3% of the lit pixels near full brightness, so the places where
    /// footnotes gather still stand out.
    static let footnoteLinkBaseWeight: Float = 0.35
    /// The plate's pixels per grid unit at which a footnote's line takes its base weight: a thousand
    /// pixels across the graph's whole extent of 60,000 units, as the series' layout frames it.
    static let footnoteLinkReferenceDensity: Float = 1_000 / 60_000
    /// What one line of an editorial note or the text adds: bright enough to read alone, and the
    /// most a footnote's line rises to.
    static let textLinkWeight: Float = 0.55

    /// What one footnote's line adds on a plate of `pixelsPerUnit` pixels for each grid unit (row
    /// L97, #2159): ``footnoteLinkBaseWeight`` wherever the graph is held as small as a thousand
    /// pixels across its whole extent, rising with the square root of the magnification beyond that,
    /// as the camera closes in or a figure's plate grows, until it is ``textLinkWeight``.
    ///
    /// **The square root is the row's choice, measured, not a law.** A camera that closes in spreads
    /// the lines apart, so fewer of them meet in a pixel and the web dims; a weight that rose with the
    /// magnification itself would hold the web's brightness and draw a line alone as brightly as the
    /// text's at twice the zoom, and one that did not rise would leave a line alone at 2.0:1 however
    /// close the reader came. Between them, a footnote's line takes the text's weight, and a line alone
    /// 3.1:1, at about 2.4 times the whole view on the Mac.
    ///
    /// **A figure's plate is denser than the screen**, 1,800 pixels for the graph's height against
    /// the Mac window's 1,040, so its lines take 0.47 by this rule. Drawn in a texture twice the
    /// plate's size and averaged down, a line alone is at least as bright at its core as the
    /// screen's, and the brightest gatherings agree (the 99th percentile of the lit pixels 16.9:1
    /// against 18.3:1, measured over the bundled graph); the middling ones are dimmer, since each of
    /// the texture's pixels nears white before it is averaged with the ground beside it.
    ///
    /// - Parameter pixelsPerUnit: The plate's pixels for each grid unit under the camera, from its
    ///   shorter side (``pixelsPerUnit(plate:)``).
    /// - Returns: The weight.
    static func footnoteLinkWeight(pixelsPerUnit: Float) -> Float {
        guard pixelsPerUnit.isFinite, pixelsPerUnit > 0 else { return footnoteLinkBaseWeight }
        let magnification = max(1, pixelsPerUnit / footnoteLinkReferenceDensity)
        return min(textLinkWeight, footnoteLinkBaseWeight * magnification.squareRoot())
    }

    // MARK: - Frame statistics (DEBUG only)
    //
    // **The overlay was gated and the measurement behind it was not**, so a shipping build was
    // paying for a number no shipping view could read: a GPU completion handler on every command
    // buffer, a lock and an array append per presented frame, and an unstructured `Task` hop to the
    // main actor per presented frame — during pan and zoom, which is precisely when the main actor
    // is worth protecting. `#if DEBUG` on the overlay's *mount* (`SemanticMapSpikeView`) removed the
    // readout and left all of that behind it.
    //
    // Everything from here to the end of `StatsSink` is therefore gated, not merely the display.
    // Every reference was enumerated before gating — `Stats`, `onStats`, `statsSink`,
    // `setPointCount`, the completion handler, and the model's `stats`/`accept` are the whole set,
    // and nothing outside this file and `SemanticMapSpikeView` touches them.

    #if DEBUG
    /// Rolling frame statistics — the spike's original output, now the DEBUG overlay's.
    struct Stats: Sendable, Equatable {
        /// Documents in the vertex buffer.
        var pointCount: Int = 0
        /// Mean GPU frame time over the recent window, in milliseconds.
        var frameMilliseconds: Double = 0
        /// Worst frame in the recent window.
        var worstMilliseconds: Double = 0
        /// Frames presented since the renderer was built.
        ///
        /// **The overlay was unable to tell "drawing" from "drew once and stopped".** A window is
        /// published every 30 samples and the model then keeps that value, so the blank macOS
        /// surface showed a confident "4.09 ms mean" that proved only that some frames had happened
        /// at some point. A running total makes a frozen surface visible.
        ///
        /// Read it differently now that the map draws on demand: a count that stops climbing while
        /// the reader is not touching the map is correct rather than alarming. It is also the reason
        /// `record` publishes on every frame — see there.
        var presentedFrames: Int = 0
    }

    /// Called on the main actor after every presented frame.
    var onStats: (@Sendable @MainActor (Stats) -> Void)? {
        get { statsSink.onStats }
        set { statsSink.onStats = newValue }
    }
    #endif

    /// The colour format the pipeline is built for; the MTKView must be given the same one, and
    /// `SemanticMapSurfaceTests` asserts they agree because nothing else does.
    static let pixelFormat: MTLPixelFormat = .bgra8Unorm

    /// The colour space an exported readback is TAGGED with — sRGB, not device RGB.
    ///
    /// The pipeline renders `.bgra8Unorm` (not `_srgb`), so the shader writes sRGB-encoded values
    /// directly and blending happens in that encoded space. Those bytes are already sRGB; the only
    /// question is whether the image says so. `CGColorSpaceCreateDeviceRGB()` does not — it is
    /// *untagged*, so a colour-managed consumer is free to interpret it as the display's space, and
    /// a figure that leaves this app for a journal or a printer is exactly such a consumer. Tagging
    /// changes no pixel VALUE; it fixes their meaning.
    ///
    /// Readback only. The on-screen path never travels through this.
    static let readbackColorSpace: CGColorSpace =
        CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

    /// The map's background — ONE definition, shared by the on-screen view's `clearColor` and the
    /// offscreen export's pass descriptor (W-3). The shader's scope treatment was tuned against
    /// this dark ground (see the ghost-alpha notes in the shader source); an export cleared to
    /// anything else would change what the ghosted points read as.
    static let backgroundClearColor = MTLClearColor(red: 0.06, green: 0.07, blue: 0.09, alpha: 1)

    /// The device the pipeline was built on; the MTKView must be given the same one.
    let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    /// The whole point layer's opacity, 0...1 — the lens dip's lever (visual-marketing §3.2, M-3).
    ///
    /// The field existed in `Uniforms`, was consumed by the shader, and was hardcoded to 1.0 at
    /// both call sites: an end-to-end lever with nothing on the end of it. It drives the ON-SCREEN
    /// pass only; `renderOffscreen` passes 1.0 explicitly, so an export taken mid-dip is a full
    /// plate rather than a faded one.
    ///
    /// `didSet` redraws for the same reason `camera` does — the view is `isPaused = true`, so a
    /// write that did not ask for a frame would simply not appear.
    var layerAlpha: Float = 1 {
        didSet { if layerAlpha != oldValue { setNeedsRedraw() } }
    }

    private var pointBuffer: MTLBuffer?
    private var paletteBuffer: MTLBuffer
    private var pointCount = 0

    /// The link layer's rows, two `UInt32` per link, or `nil` when no links are set (the map).
    private var linkBuffer: MTLBuffer?
    /// Links in ``linkBuffer``.
    private var linkCount = 0
    /// Of them, the footnotes, which come first.
    private var footnoteLinkCount = 0
    /// The link pipeline, built the first time links are set, so a renderer that never draws a
    /// link (the map's) never builds it.
    private var linkPipeline: MTLRenderPipelineState?

    /// Links in the link layer, for tests: `0` until ``setLinks(pairs:count:footnotes:)`` has
    /// uploaded them, and `0` when the pipeline could not be built, since nothing would draw them.
    var uploadedLinkCount: Int { linkBuffer == nil || linkPipeline == nil ? 0 : linkCount }

    /// The rows a small scope's markers stand on (L81), as a `UInt32` index buffer into the point
    /// buffer, or `nil` with none; see ``setMarkers(rows:)``.
    private var markerBuffer: MTLBuffer?
    /// The rows in ``markerBuffer``, kept to check them against the points and for tests.
    private(set) var markerRows: [UInt32] = []
    /// The marker pipeline, built once a renderer is given markers: a renderer never given any
    /// never builds it.
    private var markerPipeline: MTLRenderPipelineState?

    /// Markers the marker pass draws, for tests and the DEBUG readout: `0` with none, and `0` when
    /// the pipeline could not be built, since nothing would draw them.
    var uploadedMarkerCount: Int { markerBuffer == nil || markerPipeline == nil ? 0 : markerRows.count }

    /// A marker's diameter in points (`SemanticMapMarkers.diameter`), drawn at that size whatever
    /// the zoom and the point size.
    var markerDiameter: Float = SemanticMapMarkers.diameter { didSet { setNeedsRedraw() } }

    /// Drawable pixels a point spans: the screen's scale, from the drawable and the viewport the
    /// view last reported, and `1` for a renderer no view has attached to (tests).
    var pixelsPerPoint: Float {
        Float(drawablePixelSize.height / max(1, viewportPoints.height))
    }

    /// A marker's diameter, in points, in a frame `height` points high that shows what the view shows (row L137,
    /// #2265): ``markerDiameter`` in the view's own frame, and on a figure's plate the share of the plate's height
    /// that a marker is of the view's, as ``renderOffscreen(pixelSize:supersample:clearColor:)`` draws it. A plate
    /// 900 points high made at an iPhone 17's graph, 377.67 points high, draws a 12-point marker 28.6 points wide.
    /// A renderer no view has attached to reads its 600-point default.
    /// - Parameter height: The frame's height, in points.
    /// - Returns: The marker's diameter in that frame, in points.
    func markerDiameter(inFrameOfHeight height: CGFloat) -> CGFloat {
        CGFloat(markerDiameter) * height / max(1, viewportPoints.height)
    }

    /// Draws a small scope's documents as markers (L81, decision 383): each again over the map, last,
    /// at ``markerDiameter`` points, as a light ring, a gap and a core in the lens's colour at full
    /// opacity, so that each one can be seen at any zoom.
    ///
    /// The rows index the points already uploaded, so a marker follows its document into whatever
    /// layout the points have, a slice's or the series graph's, and takes its colour from the lens
    /// as the point does: nothing but the rows is kept. Which rows is the kit's rule
    /// (`SemanticMapMarkers.rows(scopeFlags:limit:)`).
    ///
    /// - Parameter rows: The marked rows, or none to clear them. A row past the points clears them
    ///   all, since it would index past the vertex buffer.
    func setMarkers(rows: [UInt32]) {
        defer { setNeedsRedraw() }
        guard !rows.isEmpty, rows.allSatisfy({ Int($0) < pointCount }),
              let pipeline = Self.markerPipeline(for: device) else {
            markerBuffer = nil
            markerRows = []
            return
        }
        markerPipeline = pipeline
        markerBuffer = rows.withUnsafeBytes { raw in
            device.makeBuffer(bytes: raw.baseAddress!, length: raw.count, options: .storageModeShared)
        }
        markerRows = markerBuffer == nil ? [] : rows
    }

    /// Documents actually in the vertex buffer — what `draw(in:)` gates on.
    ///
    /// **This exists so a test can tell an upload from a counter.** The first version of the map's
    /// suite asserted the model's own `placedCount`, which the model assigns from the array it just
    /// built; stubbing `setPoints` to do nothing left every assertion green over a blank screen. This
    /// reads through `pointBuffer`, so it also catches a `makeBuffer` that returned nil.
    var uploadedPointCount: Int { pointBuffer == nil ? 0 : pointCount }

    /// Reads a row's uploaded scope flag back out of the vertex buffer.
    ///
    /// **The byte-offset arithmetic in `setScopeFlags` is the one part of the scope path a test could
    /// not see.** It writes into a struct whose stride (8) is larger than its size (6), at an offset
    /// computed from two `MemoryLayout` terms; get it wrong by one and the flag lands on the colour
    /// index, which recolours the corpus instead of dimming it — a wrong picture that still draws.
    /// Reading through the same buffer the GPU reads is the only observation that closes it.
    ///
    /// - Parameter row: The document row.
    /// - Returns: The stored flags byte, or `nil` when the row is outside the buffer.
    func uploadedFlags(at row: Int) -> UInt8? {
        guard let pointBuffer, row >= 0, row < pointCount else { return nil }
        let offset = row * MemoryLayout<MapPoint>.stride
            + MemoryLayout<SIMD2<Int16>>.size + MemoryLayout<UInt8>.size
        return pointBuffer.contents().advanced(by: offset).load(as: UInt8.self)
    }

    /// Reads a row's uploaded palette index back out of the vertex buffer, for the same reason.
    ///
    /// - Parameter row: The document row.
    /// - Returns: The stored colour index, or `nil` when the row is outside the buffer.
    func uploadedColourIndex(at row: Int) -> UInt8? {
        guard let pointBuffer, row >= 0, row < pointCount else { return nil }
        let offset = row * MemoryLayout<MapPoint>.stride + MemoryLayout<SIMD2<Int16>>.size
        return pointBuffer.contents().advanced(by: offset).load(as: UInt8.self)
    }

    /// Whether the vertex buffer currently carries a scope.
    ///
    /// Read by `draw(in:)` into the uniforms, and by the suite, which otherwise has no way to tell a
    /// cleared scope from one that was never set.
    private(set) var isScoped = false

    /// How many times points have been uploaded.
    ///
    /// Idempotence is not observable from `uploadedPointCount` — a re-upload of the same corpus
    /// leaves it identical — so the claim "preparing twice does not re-upload" needs its own counter
    /// or it cannot be tested at all.
    private(set) var uploadCount = 0

    /// Sprite size in pixels, with the whole layout in view.
    var pointSize: Float = 2.0 { didSet { setNeedsRedraw() } }

    /// The half-extent of the layout as it was last framed whole (``frameAll(extent:)``), or `nil` before it was.
    private var wholeExtent: Float?

    /// The size a point is drawn at from where the camera is, in pixels.
    private var drawnPointSize: Float { pointSize * Self.growth(whole: wholeExtent, halfExtent: camera.halfExtent) }

    /// How many times larger than ``pointSize`` a point is drawn as the camera comes closer than the whole layout: the square
    /// root of how many times closer it is, and eight at most (row L189).
    ///
    /// At one size a map drawn close is nearly black: the 204 documents that *Zoom In* brings a reader to in October 1962,
    /// 27 times closer, were each two pixels wide, under a point on an iPhone. By the square root the points cover less of the
    /// view the closer it comes, so no view is more crowded than the whole.
    /// - Parameters:
    ///   - whole: The layout's half-extent, or `nil` where it was never framed whole.
    ///   - halfExtent: The camera's.
    /// - Returns: The factor, 1 with the whole layout in view.
    static func growth(whole: Float?, halfExtent: Float) -> Float {
        guard let whole, whole > halfExtent, halfExtent > 0 else { return 1 }
        return min(8, (whole / halfExtent).squareRoot())
    }

    /// Where the camera is looking. The label layer projects through the same value, which is the
    /// point of the type: one definition of where a grid coordinate lands.
    private(set) var camera = SemanticMapCamera() { didSet { setNeedsRedraw() } }
    /// Viewport width divided by height, from the drawable rather than assumed.
    private(set) var aspect: Float = 1 { didSet { setNeedsRedraw() } }
    /// The viewport in points, for converting a gesture's translation into grid units.
    private(set) var viewportPoints = CGSize(width: 600, height: 600)
    /// The live drawable's size in PIXELS, recorded alongside `aspect` — the reference the
    /// offscreen export scales `pointSize` against (W-3, Trap 1): Metal reads `[[point_size]]`
    /// in pixels of the render target, so an export at plate resolution must scale the sprite
    /// by exportHeight / this height or the plate draws dramatically sparser than the screen.
    /// The 600-point default only ever applies to a renderer no view has attached to (tests).
    private(set) var drawablePixelSize = CGSize(width: 600, height: 600)

    /// A view held without keeping it alive.
    private final class WeakView {
        weak var view: MTKView?
        init(_ view: MTKView) { self.view = view }
    }

    /// The views to draw, weakly.
    ///
    /// **A list rather than one reference.** Whether SwiftUI realizes *this* representable more than
    /// once is a question this file has answered wrongly before — the suite's version history records
    /// "NOT, as this entry first claimed, SwiftUI realizing the representable more than once; it is
    /// realized once" — so the list is not justified by a measured multiplicity. It is justified by
    /// the cost asymmetry: a second live view costs one redundant `draw()` on a view `draw(in:)`
    /// already skips for having no window, while a single slot holding the wrong instance costs a map
    /// that never redraws at all. The suite does construct several views from one surface, and every
    /// one of them is drawn.
    ///
    /// Weak, and it must stay weak: `MTKView.delegate` is itself weak and the model owns the
    /// renderer, so a strong reference here would close a cycle around every window the map opens.
    private var attachedViews: [WeakView] = []

    /// How many views have been drawn, in total, across every frame this renderer asked for.
    ///
    /// **Counts the call, not the request**, and the distinction is the whole value of the counter.
    /// A counter incremented in `setNeedsRedraw` would stay green against a `drawPendingFrame` that
    /// had stopped drawing anything, which is a map frozen at its last frame: the most complete
    /// failure this surface has, and the one #1700 put in front of a reader. So it is incremented
    /// immediately after the view's `draw()`, per view, where the two cannot be separated by a
    /// one-line edit.
    private(set) var drawnViewCount = 0

    /// Frames `draw(in:)` has encoded, presented and committed, in total.
    ///
    /// `drawnViewCount` cannot see past the `draw()` call: a view with no window or no drawable takes
    /// it and returns without a frame. This is counted after `commit()`, so it moves only when a
    /// request reached a drawable, which is what #1700's regression test needs to see.
    private(set) var presentedFrameCount = 0

    /// Whether a frame has been asked for and not yet drawn.
    private var isFramePending = false

    /// Asks every attached surface for one frame, drawn on the next main-queue turn.
    ///
    /// **The map draws on demand, not on a clock.** It is a static image unless the camera moves,
    /// the lens changes or the corpus is re-uploaded, so a free-running display link re-issued the
    /// same 314,616-point draw call sixty times a second for as long as a window stayed open —
    /// affordable while this was a spike being measured, not for a window a reader leaves open
    /// beside their work. Every mutator above asks for a frame instead, which is why they are
    /// `didSet` rather than plain stored properties.
    ///
    /// **And the renderer draws that frame itself** (#1700). It used to mark the view dirty and leave
    /// the frame to MetalKit, whose paused `enableSetNeedsDisplay` mode turns a dirty mark into a
    /// frame through machinery of its own: on macOS, `-[MTKView displayLayer:]` merges into a private
    /// dispatch source on the main queue, and that source's handler calls `draw()`. When the view's
    /// window closes, `-[MTKView _windowWillClose:]` cancels the source. SwiftUI's `Window` scene does
    /// not destroy a closed window; it hides it and shows the same one, with the same view, when the
    /// reader opens it again. So after the Semantic Analytics window had been closed once, every dirty
    /// mark went into a cancelled source: the labels and the legend, which are SwiftUI, followed each
    /// pan, zoom and lens while the points stayed where they were. Measured in the Mac check copy at
    /// `0b511628` on 2026-10-16: on a fresh map a zoom went `displayLayer:`, the source, `draw()`,
    /// `draw(in:)`; closing the window ran `_windowWillClose:`, after which libdispatch described the
    /// source as "cancelled, deleted"; after the window was reopened, 71 `displayLayer:` merges
    /// produced no `draw()`, and `draw()` called on that same view drew the current camera and lens at
    /// once. The surface now uses MetalKit's explicit-drawing mode (`SemanticMapSurface.configure`),
    /// in which nothing draws unless `draw()` is called, and `drawPendingFrame()` calls it.
    ///
    /// Requests made in one turn share a frame, as the source's merges did: a load sets the points,
    /// the scope, the camera and the palette back to back and draws once.
    private func setNeedsRedraw() {
        attachedViews.removeAll { $0.view == nil }
        guard !attachedViews.isEmpty, !isFramePending else { return }
        isFramePending = true
        DispatchQueue.main.async { [weak self] in self?.drawPendingFrame() }
    }

    /// Draws the frame `setNeedsRedraw()` asked for, on every attached view.
    ///
    /// The main queue calls it on the turn after the request, and the suite calls it directly to
    /// draw without waiting for that turn. It draws nothing when no frame is pending, so a test that
    /// calls it cannot produce a frame no mutator asked for.
    func drawPendingFrame() {
        guard isFramePending else { return }
        isFramePending = false
        attachedViews.removeAll { $0.view == nil }
        for box in attachedViews {
            guard let view = box.view else { continue }
            view.draw()
            drawnViewCount += 1
        }
    }

    /// Registers a view to receive redraw requests, and asks it for a first frame.
    ///
    /// Idempotent: registering a view already known replaces its entry rather than adding a second.
    ///
    /// - Parameter view: The view this renderer is the delegate of.
    func register(_ view: MTKView) {
        attachedViews.removeAll { $0.view == nil || $0.view === view }
        attachedViews.append(WeakView(view))
        setNeedsRedraw()
    }

    /// How many live views are registered, for tests.
    var attachedViewCount: Int {
        attachedViews.reduce(0) { $0 + ($1.view == nil ? 0 : 1) }
    }

    /// Grid coordinate at the centre of the view.
    var centre: SIMD2<Float> { camera.centre }

    /// Grid units per half-viewport, in each axis.
    ///
    /// Derived rather than stored: the shader maps `(grid - centre) / scale` straight to clip space,
    /// where both axes span [-1,1] whatever shape the viewport is, so a single scale value stretches
    /// the map non-uniformly. It shipped that way — `frameAll` was called with a hardcoded `aspect: 1`
    /// and `drawableSizeWillChange` was empty — and the corpus was drawn distorted on every device.
    var scale: SIMD2<Float> { camera.scale(aspect: aspect) }

    #if DEBUG
    /// Draw calls received, for the blank-surface probe.
    private var drawCallCount = 0
    #endif

    #if DEBUG
    /// Accumulates GPU frame times off the main actor and publishes a value type per frame.
    /// GPU-reported timestamps are the honest measure; CPU wall time around `commit` is not, because
    /// the command buffer has barely started when `commit` returns.
    private let statsSink = StatsSink()
    #endif

    /// Compiled pipelines, keyed by device.
    ///
    /// **Because the renderer is built more often than it looks.** `SemanticMapModel` constructs one
    /// in `init` — deliberately, so no view can exist before the renderer does — and a `@State`
    /// property's initial value expression is evaluated on *every* initialisation of the view struct,
    /// not only the first. SwiftUI discards the duplicates, but the shader compilation had already
    /// happened. Caching makes the pipeline half of a discarded construction cost a dictionary
    /// lookup — a command queue and a 256-byte palette buffer are still made and thrown away, which
    /// is the cheap part and not worth a second cache.
    ///
    /// A bare dictionary rather than a locked box: the whole type is main-actor-isolated, so the
    /// isolation *is* the synchronisation. A failure is not cached — nothing here would make a second
    /// attempt succeed, but neither does a stored `nil` earn its complexity.
    private static var pipelineCache: [ObjectIdentifier: MTLRenderPipelineState] = [:]

    /// How many times the shader has actually been compiled.
    ///
    /// The point of the cache is that this does *not* grow with the number of renderers, and there is
    /// no other way to observe that: two constructions both succeed either way.
    private(set) static var pipelineCompileCount = 0

    /// The render pipeline for a device, compiling it once per process.
    ///
    /// - Parameter device: The device to build for.
    /// - Returns: The pipeline, or `nil` when the shader will not compile or link.
    static func pipeline(for device: MTLDevice) -> MTLRenderPipelineState? {
        let key = ObjectIdentifier(device)
        if let cached = pipelineCache[key] { return cached }
        guard let built = buildPipeline(for: device) else { return nil }
        pipelineCache[key] = built
        return built
    }

    /// Compiled shader libraries, keyed by device: one compilation serves both pipelines (L76).
    private static var libraryCache: [ObjectIdentifier: MTLLibrary] = [:]

    /// The shader library for a device, compiling `shaderSource` once per process.
    ///
    /// `pipelineCompileCount` counts these compilations, as it counted the point pipeline's before
    /// the link pipeline shared its source.
    ///
    /// - Parameter device: The device to build for.
    /// - Returns: The library, or `nil` when the source will not compile.
    private static func library(for device: MTLDevice) -> MTLLibrary? {
        let key = ObjectIdentifier(device)
        if let cached = libraryCache[key] { return cached }
        pipelineCompileCount += 1
        guard let built = try? device.makeLibrary(source: shaderSource, options: nil) else { return nil }
        libraryCache[key] = built
        return built
    }

    /// Compiled link pipelines, keyed by device (L76).
    private static var linkPipelineCache: [ObjectIdentifier: MTLRenderPipelineState] = [:]

    /// The link pipeline for a device, built once per process from the shared library.
    ///
    /// **Additive, where the points are source-over.** One footnote's line is faint and a thousand
    /// that run together are bright, which is the picture the website's image draws by accumulating
    /// light along every line; source-over would let the last line drawn decide a pixel. The alpha
    /// channel is left as the clear colour set it, opaque, so a readback stays opaque.
    ///
    /// - Parameter device: The device to build for.
    /// - Returns: The pipeline, or `nil` when the shader will not compile or link.
    static func linkPipeline(for device: MTLDevice) -> MTLRenderPipelineState? {
        let key = ObjectIdentifier(device)
        if let cached = linkPipelineCache[key] { return cached }
        guard let library = library(for: device),
              let vertexFunction = library.makeFunction(name: "seriesLinkVertex"),
              let fragmentFunction = library.makeFunction(name: "seriesLinkFragment")
        else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragmentFunction
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        descriptor.colorAttachments[0].isBlendingEnabled = true
        descriptor.colorAttachments[0].rgbBlendOperation = .add
        descriptor.colorAttachments[0].alphaBlendOperation = .add
        // A screen, 1 − (1 − ground)(1 − line), since L97 (#2159): a line alone adds what it adds on
        // the ground, and lines drawn over one another brighten toward white without clipping to it,
        // so a gathering of three footnotes still reads apart from one of thirty. Added, as until L97,
        // the brighter weights a line alone needs would turn every crossing white.
        descriptor.colorAttachments[0].sourceRGBBlendFactor = .oneMinusDestinationColor
        descriptor.colorAttachments[0].destinationRGBBlendFactor = .one
        descriptor.colorAttachments[0].sourceAlphaBlendFactor = .zero
        descriptor.colorAttachments[0].destinationAlphaBlendFactor = .one
        guard let built = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        linkPipelineCache[key] = built
        return built
    }

    /// Compiled marker pipelines, keyed by device (L81).
    private static var markerPipelineCache: [ObjectIdentifier: MTLRenderPipelineState] = [:]

    /// The marker pipeline for a device, built once per process from the shared library: the point
    /// pipeline's source-over blending, so a marker composites as a point does, over the points.
    ///
    /// - Parameter device: The device to build for.
    /// - Returns: The pipeline, or `nil` when the shader will not compile or link.
    static func markerPipeline(for device: MTLDevice) -> MTLRenderPipelineState? {
        let key = ObjectIdentifier(device)
        if let cached = markerPipelineCache[key] { return cached }
        guard let library = library(for: device),
              let vertexFunction = library.makeFunction(name: "semanticMapMarkerVertex"),
              let fragmentFunction = library.makeFunction(name: "semanticMapMarkerFragment")
        else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragmentFunction
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        descriptor.colorAttachments[0].isBlendingEnabled = true
        descriptor.colorAttachments[0].rgbBlendOperation = .add
        descriptor.colorAttachments[0].alphaBlendOperation = .add
        descriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
        descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
        guard let built = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        markerPipelineCache[key] = built
        return built
    }

    /// Compiles and links the point-sprite pipeline.
    ///
    /// - Parameter device: The device to build for.
    /// - Returns: The pipeline, or `nil` when the shader will not compile or link.
    private static func buildPipeline(for device: MTLDevice) -> MTLRenderPipelineState? {
        guard let library = library(for: device),
              let vertexFunction = library.makeFunction(name: "semanticMapVertex"),
              let fragmentFunction = library.makeFunction(name: "semanticMapFragment")
        else { return nil }

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertexFunction
        descriptor.fragmentFunction = fragmentFunction
        descriptor.colorAttachments[0].pixelFormat = pixelFormat
        // Ordinary source-over compositing. `.add` here is the *combine operation*, and with
        // `.sourceAlpha` / `.oneMinusSourceAlpha` factors that is plain alpha blending — overlapping
        // documents saturate toward the source colour rather than accumulating. An earlier version of
        // this comment called it "additive … which is what makes density legible without a separate
        // heat layer"; that is not what these factors do, and a real density layer is still owed.
        //
        // **The ALPHA source factor is `.one`, and the RGB one is `.sourceAlpha`. They differ, and
        // the difference is the whole of source-over.** RGB wants the source weighted by its own
        // coverage; alpha wants the coverage itself, unweighted. Using `.sourceAlpha` for both —
        // which is what shipped until the visual-marketing review — squares it: a dot with alpha
        // 0.5 over an opaque ground yields 0.75 rather than 1, so a readback lands at ~0.79–0.84
        // and the image is *declared* premultiplied. Composited over a white figure canvas the
        // brightest dots then clamp to pure white instead of lightening uniformly.
        //
        // On screen this was invisible and remains so: `MTKView`'s layer is opaque, so nothing
        // reads the alpha channel. The defect was structurally unobservable — no test reads an
        // alpha channel and the fixture palette's alpha is 1 — which is why it survived the design
        // doc asserting the opposite. `renderedAlphaIsOpaque` now reads it.
        descriptor.colorAttachments[0].isBlendingEnabled = true
        descriptor.colorAttachments[0].rgbBlendOperation = .add
        descriptor.colorAttachments[0].alphaBlendOperation = .add
        descriptor.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
        descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
        descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha

        return try? device.makeRenderPipelineState(descriptor: descriptor)
    }

    /// Creates the renderer, taking the shared pipeline for this device.
    ///
    /// - Parameter device: The Metal device to render with.
    /// - Returns: `nil` when the device has no command queue or the shaders are missing — the caller
    ///   shows an unavailable state rather than crashing, because a simulator or a stripped build
    ///   are both real conditions.
    init?(device: MTLDevice) {
        // Compiled from source at runtime rather than from a `.metal` file in the target.
        //
        // **The map has now shipped, so the original justification has expired and is replaced
        // rather than left standing.** It read: a build-time shader needs the Metal toolchain
        // component installed, which a spike does not justify. What keeps runtime compilation now is
        // narrower and worth stating plainly — the shader and the code that binds its buffers are
        // the two halves of one contract with no compiler checking between them, and keeping them
        // in one file is what makes a layout mismatch visible. The cost is one compilation per
        // process, because `pipeline(for:)` above caches it; the risk is that a compilation failure
        // becomes a runtime `nil` instead of a build error, which is why `init?` exists and why the
        // caller draws an unavailable state rather than crashing.
        guard let queue = device.makeCommandQueue(),
              let pipeline = Self.pipeline(for: device)
        else { return nil }

        guard let palette = device.makeBuffer(
                length: MemoryLayout<SIMD4<Float>>.stride * 16, options: .storageModeShared)
        else { return nil }

        self.device = device
        self.queue = queue
        self.pipeline = pipeline
        self.paletteBuffer = palette
        super.init()
        setPalette(Self.defaultPalette)
    }

    /// Uploads the document positions.
    ///
    /// - Parameter points: One entry per document, in artifact row order.
    func setPoints(_ points: [MapPoint]) {
        pointCount = points.count
        uploadCount += 1
        #if DEBUG
        statsSink.setPointCount(points.count)
        #endif
        // A fresh buffer carries `flags: 0` for every row, so the scope is gone until the caller
        // re-asserts it. Saying so here is what keeps `isScoped` from describing the previous upload.
        isScoped = false
        // L81: the markers name rows, which a re-layout keeps (a slice draws the same documents
        // elsewhere), so they stay; a row past the new points would index past the buffer, so then
        // they go.
        if markerRows.contains(where: { Int($0) >= points.count }) {
            markerBuffer = nil
            markerRows = []
        }
        defer { setNeedsRedraw() }
        guard !points.isEmpty else { pointBuffer = nil; return }
        pointBuffer = points.withUnsafeBytes { raw in
            device.makeBuffer(bytes: raw.baseAddress!, length: raw.count, options: .storageModeShared)
        }
    }

    /// Replaces only the per-document colour indices, leaving positions untouched.
    ///
    /// This is why a point carries a palette *index* rather than a colour: switching lens rewrites
    /// one byte per document — 314 KB — against the 5 MB a colour-per-point buffer would cost, and
    /// the position half of the buffer is never re-uploaded at all.
    ///
    /// - Parameter colours: One palette index per document, in artifact row order.
    func setColourIndices(_ colours: [UInt8]) {
        guard let pointBuffer, colours.count == pointCount else { return }
        let stride = MemoryLayout<MapPoint>.stride
        let base = pointBuffer.contents()
        for row in 0..<colours.count {
            base.advanced(by: row * stride + MemoryLayout<SIMD2<Int16>>.size)
                .storeBytes(of: colours[row], as: UInt8.self)
        }
        setNeedsRedraw()
    }

    /// Replaces only the per-document scope flags, leaving positions and colours untouched.
    ///
    /// **Why a flag rather than a palette slot.** A scope has to compose with whichever lens is
    /// active — the reader scopes to a subseries *in order to* see where its era or its regions sit —
    /// so spending a palette index on "out of scope" would mean every lens losing a colour and the
    /// dimmed points losing the lens's meaning entirely. The `flags` byte was reserved for exactly
    /// this, costs nothing (`MapPoint` already strides 8), and lets the shader ghost a point while
    /// keeping its colour.
    ///
    /// - Parameter flags: One byte per document, in artifact row order; bit 0 set means out of
    ///   scope. Pass an empty array to clear the scope.
    func setScopeFlags(_ flags: [UInt8]) {
        guard let pointBuffer, pointCount > 0 else { return }
        // Recorded BEFORE the length check rejects a mismatched array, so a stale mask cannot leave
        // the shader in scoped mode over unscoped flags.
        isScoped = !flags.isEmpty && flags.count == pointCount
        let stride = MemoryLayout<MapPoint>.stride
        let offset = MemoryLayout<SIMD2<Int16>>.size + MemoryLayout<UInt8>.size
        let base = pointBuffer.contents()
        if flags.isEmpty {
            for row in 0..<pointCount {
                base.advanced(by: row * stride + offset).storeBytes(of: 0, as: UInt8.self)
            }
        } else {
            guard flags.count == pointCount else { return }
            for row in 0..<pointCount {
                base.advanced(by: row * stride + offset)
                    .storeBytes(of: flags[row], as: UInt8.self)
            }
        }
        setNeedsRedraw()
    }

    /// Replaces the colour palette.
    ///
    /// - Parameter colours: Up to 16 RGBA colours; a point's `colourIndex` selects one.
    func setPalette(_ colours: [SIMD4<Float>]) {
        let contents = paletteBuffer.contents().bindMemory(
            to: SIMD4<Float>.self, capacity: 16)
        for index in 0..<16 {
            contents[index] = index < colours.count ? colours[index] : SIMD4<Float>(1, 1, 1, 1)
        }
        setNeedsRedraw()
    }

    /// Uploads the link layer: every link as the rows of its two documents, footnotes first (L76).
    ///
    /// The rows index the points already uploaded, so the links follow whatever layout the points
    /// have, and each link's brightness follows its two documents' scope flags, read on the GPU:
    /// no second mask is kept, and a scope change that rewrites the points' flags restyles the
    /// links in the same frame. A row past the points is the caller's error and is not checked
    /// here; `SeriesLinks` refuses a file with one when it loads.
    ///
    /// - Parameters:
    ///   - pairs: `count` pairs of little-endian `UInt32` rows, the citing row first, as
    ///     `SeriesLinks.withPairs` hands them; every Apple GPU reads little-endian.
    ///   - count: Links.
    ///   - footnotes: How many of the first links stand in footnotes.
    func setLinks(pairs: UnsafeRawPointer, count: Int, footnotes: Int) {
        defer { setNeedsRedraw() }
        guard count > 0, let pipeline = Self.linkPipeline(for: device) else {
            clearLinks()
            return
        }
        linkPipeline = pipeline
        linkBuffer = device.makeBuffer(bytes: pairs, length: count * 2 * MemoryLayout<UInt32>.size,
                                       options: .storageModeShared)
        linkCount = linkBuffer == nil ? 0 : count
        footnoteLinkCount = min(max(0, footnotes), linkCount)
    }

    /// Removes the link layer.
    func clearLinks() {
        linkBuffer = nil
        linkCount = 0
        footnoteLinkCount = 0
        setNeedsRedraw()
    }

    /// Frames the whole dataset, whatever shape the viewport currently is.
    ///
    /// - Parameter extent: The grid half-extent to fit.
    func frameAll(extent: Float) {
        wholeExtent = extent
        camera = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: extent)
    }

    /// Brings the camera to one point on the grid.
    ///
    /// **Here rather than on the model, because the renderer owns the camera.** `SemanticMapModel`
    /// keeps a mirror for the SwiftUI layers — region labels and the selection marker project
    /// through it — and every other move (`pan`, `zoom`, `frameAll`) changes the renderer's copy and
    /// then re-reads the mirror from it. A reveal that assigned the mirror directly moved the labels
    /// and left the points where they were, which is exactly what a reader saw: names floating off
    /// the edge of the cloud they belong to.
    ///
    /// - Parameters:
    ///   - centre: Where to look, in grid units.
    ///   - halfExtent: How much to keep in view.
    func focus(on centre: SIMD2<Float>, halfExtent: Float) {
        camera = SemanticMapCamera(centre: centre, halfExtent: halfExtent)
    }

    /// Multiplies the zoom about the centre.
    /// - Parameter factor: >1 magnifies.
    func zoom(by factor: Float) {
        guard factor.isFinite, factor > 0 else { return }
        camera.halfExtent /= factor
    }

    /// A plate's pixels for each grid unit under the camera (row L97): its shorter side over the
    /// extent the camera keeps across it, which `SemanticMapCamera.scale(aspect:)` fits to the
    /// shorter side whatever the plate's shape.
    ///
    /// - Parameter plate: The plate's size in pixels: the drawable's, or a figure's before supersampling.
    /// - Returns: The density, which a footnote's line weight is read from.
    func pixelsPerUnit(plate: CGSize) -> Float {
        Float(min(plate.width, plate.height)) / (2 * max(camera.halfExtent, .leastNormalMagnitude))
    }

    /// Pans by a gesture translation in points.
    ///
    /// Converts through the real viewport rather than a constant. The first version divided by a
    /// hardcoded 300, which is right only on a 600-point-wide view.
    ///
    /// - Parameter translation: The delta in points.
    func pan(by translation: CGSize) {
        let halfWidth = Float(max(1, viewportPoints.width / 2))
        let halfHeight = Float(max(1, viewportPoints.height / 2))
        camera.centre.x -= Float(translation.width) / halfWidth * scale.x
        camera.centre.y += Float(translation.height) / halfHeight * scale.y
    }

    /// Records the viewport so framing and panning use the real shape.
    ///
    /// This was an empty method, which is why the map was drawn stretched: the shader normalises by
    /// `scale` in both axes, so without the true aspect a wide viewport squashes the layout.
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        aspect = Float(size.width / size.height)
        drawablePixelSize = size
        #if os(macOS)
        let factor = view.window?.backingScaleFactor ?? 2
        #else
        let factor = view.contentScaleFactor
        #endif
        let points = max(factor, 1)
        viewportPoints = CGSize(width: size.width / points, height: size.height / points)
    }

    func draw(in view: MTKView) {
        #if DEBUG
        // The blank-macOS-surface probe, kept rather than deleted. Six candidate mechanisms were
        // reviewed and all six were refuted, so if the surface is ever blank again the next report
        // should be conclusive instead of another round of theories. It used to print one line every
        // ~2 seconds because frames came from a display link; now that the map draws on demand, 120
        // draws is however long it takes a reader to move the camera 120 times, and a probe that
        // never prints is itself the news.
        drawCallCount += 1
        if drawCallCount % 120 == 1 {
            print("[SemanticMapRenderer] draw view=\(ObjectIdentifier(view)) "
                  + "window=\(view.window != nil) bounds=\(view.bounds.size) "
                  + "drawable=\(view.drawableSize) delegateIsSelf=\(view.delegate === self) "
                  + "uploaded=\(uploadedPointCount) frame=\(drawCallCount)")
        }
        #endif

        // A view with no window is not the one the reader is looking at. SwiftUI can realize a
        // representable more than once — a macOS sheet is where this actually happens — and a
        // discarded view whose display link is still running would otherwise contribute phantom
        // frames to the statistics, making them describe a surface nobody can see.
        guard view.window != nil else { return }

        // NOTE the points are NOT part of this guard. `clearColor` is not something an MTKView
        // paints on its own: it is the `.clear` load action inside `currentRenderPassDescriptor`,
        // and it reaches the screen only if a pass is encoded and presented. Returning early with a
        // drawable in hand would leave the layer with NO CONTENTS — transparent, showing whatever is
        // behind it — which is exactly the white rectangle the macOS map presented, and it is
        // indistinguishable by eye from not being attached at all. Encoding an empty pass costs
        // nothing and makes "dark" mean attached-and-idle, "white" mean not-attached.
        guard let descriptor = view.currentRenderPassDescriptor,
              let drawable = view.currentDrawable,
              let buffer = queue.makeCommandBuffer()
        else { return }

        var uniforms = Uniforms(
            centre: centre, scale: scale, pointSize: drawnPointSize, alpha: layerAlpha,
            scopeActive: isScoped ? 1 : 0)

        encode(into: descriptor, buffer: buffer, uniforms: &uniforms,
               pixelsPerUnit: pixelsPerUnit(plate: drawablePixelSize),
               markerPixels: markerDiameter * pixelsPerPoint)

        // GPU timestamps, not wall time around `commit`: the command buffer has barely begun when
        // `commit` returns, so a CPU-side measurement here would report the encode cost and call it
        // the frame cost.
        // The completion handler runs on a Metal-owned thread, so the sample window is behind a
        // lock and only a value type crosses to the main actor — capturing `self` here is what
        // Swift 6 correctly refuses.
        //
        // DEBUG-only: this handler is the per-frame cost a shipping build was paying for a readout
        // it could not show. A release build now registers no completion handler at all.
        #if DEBUG
        let sink = statsSink
        buffer.addCompletedHandler { completed in
            let elapsed = (completed.gpuEndTime - completed.gpuStartTime) * 1000.0
            sink.record(elapsed)
        }
        #endif
        buffer.present(drawable)
        buffer.commit()
        presentedFrameCount += 1
    }

    /// Encodes the point pass into a descriptor — the ONE encode path (W-3 / #1007).
    ///
    /// `draw(in:)` calls it with the view's descriptor and presents; `renderOffscreen` calls it
    /// with a descriptor over its own texture and blits out. A figure produced by a second,
    /// export-only draw path would not be a picture of what the reader saw — it would be a
    /// picture of a nearby program — which is the same one-definition rule `SemanticMapCamera`
    /// states for the projection.
    ///
    /// Encodes an empty pass when there are no points, exactly as `draw(in:)` always has: the
    /// clear colour reaches the surface only if a pass is encoded.
    ///
    /// The link layer, when one is set (L76), is drawn first, under the points, in the same pass:
    /// `linkScale` multiplies its weights, which the offscreen export raises by its supersampling
    /// factor, since a line one pixel wide in the oversized texture covers a fraction of a pixel once
    /// it is downsampled, and would otherwise come out fainter than the screen drew it. A footnote's
    /// weight is read from `pixelsPerUnit`, the plate's own density before any supersampling (L97).
    ///
    /// A small scope's markers, when set (L81), are drawn last, over the points, in the same pass,
    /// at `markerPixels` wide: the screen's ``markerDiameter`` in its pixels, which the export scales
    /// as it scales the point size, so a marker is the same share of a figure as of the screen.
    private func encode(into descriptor: MTLRenderPassDescriptor,
                        buffer: MTLCommandBuffer,
                        uniforms: inout Uniforms,
                        linkScale: Float = 1,
                        pixelsPerUnit: Float,
                        markerPixels: Float) {
        if let encoder = buffer.makeRenderCommandEncoder(descriptor: descriptor) {
            if let pointBuffer, pointCount > 0, let linkBuffer, let linkPipeline, linkCount > 0 {
                var linkUniforms = LinkUniforms(
                    footnoteCount: UInt32(footnoteLinkCount), scopeActive: uniforms.scopeActive,
                    footnoteWeight: Self.footnoteLinkWeight(pixelsPerUnit: pixelsPerUnit) * linkScale
                        * uniforms.alpha,
                    textWeight: Self.textLinkWeight * linkScale * uniforms.alpha)
                encoder.setRenderPipelineState(linkPipeline)
                encoder.setVertexBuffer(pointBuffer, offset: 0, index: 0)
                encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
                encoder.setVertexBuffer(linkBuffer, offset: 0, index: 3)
                encoder.setVertexBytes(&linkUniforms, length: MemoryLayout<LinkUniforms>.stride, index: 4)
                // Every link in one call too: two vertices a link, each pulling its document's place
                // from the point buffer.
                encoder.drawPrimitives(type: .line, vertexStart: 0, vertexCount: linkCount * 2)
            }
            if let pointBuffer, pointCount > 0 {
                encoder.setRenderPipelineState(pipeline)
                encoder.setVertexBuffer(pointBuffer, offset: 0, index: 0)
                encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
                encoder.setVertexBuffer(paletteBuffer, offset: 0, index: 2)
                // ONE draw call for the entire corpus. If this is fast enough, the design's
                // level-of-detail machinery becomes an optimisation rather than a prerequisite.
                encoder.drawPrimitives(type: .point, vertexStart: 0, vertexCount: pointCount)
            }
            if let pointBuffer, pointCount > 0, let markerBuffer, let markerPipeline, !markerRows.isEmpty {
                // The marked rows again, over everything: an indexed draw hands the vertex function
                // each row as its `vertex_id`, so it reads the row's place and colour from the same
                // buffer the points were drawn from. The size is this pass's own, through `pointSize`.
                var markerUniforms = uniforms
                markerUniforms.pointSize = markerPixels
                encoder.setRenderPipelineState(markerPipeline)
                encoder.setVertexBuffer(pointBuffer, offset: 0, index: 0)
                encoder.setVertexBytes(&markerUniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
                encoder.setVertexBuffer(paletteBuffer, offset: 0, index: 2)
                encoder.drawIndexedPrimitives(type: .point, indexCount: markerRows.count, indexType: .uint32,
                                              indexBuffer: markerBuffer, indexBufferOffset: 0)
            }
            encoder.endEncoding()
        }
    }

    // MARK: - Offscreen rendering (W-3 / #1007)

    /// Renders the current map state into a private texture and reads it back as a `CGImage` —
    /// the capability `SemanticMapExport`'s "No figure, deliberately" refusal waited on.
    ///
    /// ## The four traps this signature exists to close (design §3)
    /// - **Point size is in pixels of the render target**, so the sprite is scaled by
    ///   `textureHeight / drawablePixelSize.height` — the dot subtends the same fraction of the
    ///   plate as it did of the screen. Unscaled, a 3000-pixel plate rendered with the reader's
    ///   on-screen `pointSize` is dramatically sparser and still perfectly plausible.
    /// - **Aspect comes from the export texture**, via a locally built `Uniforms` — the stored
    ///   `aspect`/`pointSize`/`camera` are never written, so the on-screen view cannot be left
    ///   holding export geometry.
    /// - **Anti-aliasing is supersampling, not MSAA**: sample count is part of the pipeline
    ///   state, and a figure drawn by a pipeline the on-screen map never uses is not evidence of
    ///   what the reader saw. Render at `supersample`× and downsample in CoreGraphics.
    /// - **Readback is blit-to-shared-buffer** (`.private` render target → `MTLBlitCommandEncoder`
    ///   → `.storageModeShared` buffer), the uniform path across Apple Silicon and Intel; the
    ///   `CGImage` is `.byteOrder32Little` + `.premultipliedFirst` because the pipeline is
    ///   `.bgra8Unorm` — wrong order yields a plausible map with red and blue swapped.
    ///
    /// - Parameters:
    ///   - pixelSize: The plate's final size in pixels.
    ///   - supersample: Oversampling factor (≥1); the texture is this multiple of `pixelSize`.
    ///   - clearColor: The background. Defaults to the map's own; injectable so a test can clear
    ///     to a known non-grey colour and assert channel order (Trap 4).
    /// - Returns: The rendered plate, or `nil` when the texture, encoder, or readback fails.
    func renderOffscreen(pixelSize: CGSize,
                         supersample: Int = 2,
                         clearColor: MTLClearColor = SemanticMapRenderer.backgroundClearColor) -> CGImage? {
        let factor = max(1, supersample)
        let width = Int(pixelSize.width.rounded()) * factor
        let height = Int(pixelSize.height.rounded()) * factor
        guard width > 0, height > 0 else { return nil }

        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: Self.pixelFormat, width: width, height: height, mipmapped: false)
        textureDescriptor.usage = [.renderTarget, .shaderRead]
        textureDescriptor.storageMode = .private
        guard let texture = device.makeTexture(descriptor: textureDescriptor) else { return nil }

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = clearColor

        // The export's OWN uniforms: aspect from the texture (Trap 2), point size scaled to the
        // texture height (Trap 1). The stored view state is read, never written.
        var uniforms = Uniforms(
            centre: centre,
            scale: camera.scale(aspect: Float(width) / Float(height)),
            pointSize: drawnPointSize * Float(height) / Float(max(1, drawablePixelSize.height)),
            // **1.0 EXPLICITLY, never `layerAlpha`.** A figure exported while the on-screen lens
            // dip is mid-fade would be a faded plate — a published figure whose points are
            // washed out for a reason no reader could recover. The export reads the stored view
            // state and never the transient part of it.
            alpha: 1.0,
            scopeActive: isScoped ? 1 : 0)

        guard let buffer = queue.makeCommandBuffer() else { return nil }
        // L81: a marker is scaled as the point size is (Trap 1), the same share of the plate as of the
        // screen.
        encode(into: pass, buffer: buffer, uniforms: &uniforms, linkScale: Float(factor),
               pixelsPerUnit: pixelsPerUnit(plate: CGSize(width: width / factor, height: height / factor)),
               markerPixels: markerDiameter * pixelsPerPoint * Float(height)
                   / Float(max(1, drawablePixelSize.height)))

        // Blit into a shared buffer with 256-byte-aligned rows (the safe row alignment for a
        // texture→buffer copy on every device family this app runs on).
        let bytesPerRow = ((width * 4 + 255) / 256) * 256
        guard let readback = device.makeBuffer(length: bytesPerRow * height,
                                               options: .storageModeShared),
              let blit = buffer.makeBlitCommandEncoder() else { return nil }
        blit.copy(from: texture,
                  sourceSlice: 0, sourceLevel: 0,
                  sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0),
                  sourceSize: MTLSize(width: width, height: height, depth: 1),
                  to: readback,
                  destinationOffset: 0,
                  destinationBytesPerRow: bytesPerRow,
                  destinationBytesPerImage: bytesPerRow * height)
        blit.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()

        let data = Data(bytes: readback.contents(), count: bytesPerRow * height)
        guard let provider = CGDataProvider(data: data as CFData),
              let full = CGImage(
                width: width, height: height,
                bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: bytesPerRow,
                space: Self.readbackColorSpace,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
                    | CGBitmapInfo.byteOrder32Little.rawValue),
                provider: provider, decode: nil,
                shouldInterpolate: false, intent: .defaultIntent)
        else { return nil }
        guard factor > 1 else { return full }

        // Downsample to the plate size — free anti-aliasing through the exact shipping pipeline.
        let finalWidth = width / factor
        let finalHeight = height / factor
        guard let context = CGContext(
            data: nil, width: finalWidth, height: finalHeight,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: Self.readbackColorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return full }
        context.interpolationQuality = .high
        context.draw(full, in: CGRect(x: 0, y: 0, width: finalWidth, height: finalHeight))
        return context.makeImage()
    }

    #if DEBUG
    /// Thread-safe accumulator for frame times.
    ///
    /// A final class behind a lock rather than an actor: `addCompletedHandler` is synchronous and on
    /// Metal's thread, and hopping to an actor per frame would measure the hop.
    final class StatsSink: @unchecked Sendable {
        private let lock = NSLock()
        private var samples: [Double] = []
        private var pointCount = 0
        private var presentedFrames = 0
        /// The last closed window's timings, republished until the next one closes.
        private var window: Stats?
        /// Called after every presented frame; assigned on the main actor before rendering starts.
        var onStats: (@Sendable @MainActor (Stats) -> Void)?

        /// Records the document count for the next published window.
        /// - Parameter count: Documents in the vertex buffer.
        func setPointCount(_ count: Int) {
            lock.lock(); pointCount = count; lock.unlock()
        }

        /// Folds one frame in and publishes.
        ///
        /// **Published on every frame, not every thirtieth**, since the map went on-demand. The old
        /// shape waited for a window of 30 samples to close, which was invisible under a 60 fps
        /// display link and is not now: a map the reader has looked at but not touched draws a
        /// handful of frames and then stops, so the overlay sat at "0 frames presented · 0.00 ms
        /// mean" over a surface that had plainly drawn — the exact reading the counter was added to
        /// prevent. The mean and worst are still over the last closed window of 30, so the figures
        /// stay as steady as they were; only the publish cadence changed.
        ///
        /// - Parameter milliseconds: The frame's GPU duration.
        func record(_ milliseconds: Double) {
            lock.lock()
            samples.append(milliseconds)
            presentedFrames += 1
            if samples.count >= 30 {
                window = Stats(
                    pointCount: pointCount,
                    frameMilliseconds: samples.reduce(0, +) / Double(samples.count),
                    worstMilliseconds: samples.max() ?? 0,
                    presentedFrames: presentedFrames)
                samples.removeAll(keepingCapacity: true)
            }
            // Before the first window closes there are no averages to report, so the frame times
            // read zero — and the frame count, which is the part that says "this surface is alive",
            // is current from frame one.
            var stats = window ?? Stats()
            stats.pointCount = pointCount
            stats.presentedFrames = presentedFrames
            let sink = onStats
            lock.unlock()
            guard let sink else { return }
            Task { @MainActor in sink(stats) }
        }
    }
    #endif

    /// The point-sprite shader pair.
    ///
    /// `MapPoint` and `MapUniforms` here must match the Swift structs above field for field; there is
    /// no compiler checking that across the boundary, which is why both sides are in one file.
    static let shaderSource = """
    #include <metal_stdlib>
    using namespace metal;

    struct MapUniforms {
        float2 centre;
        float2 scale;
        float pointSize;
        float alpha;
        float scopeActive;
    };

    struct MapPoint {
        short2 position;
        uchar colourIndex;
        uchar flags;
    };

    struct RasterPoint {
        float4 position [[position]];
        float pointSize [[point_size]];
        half4 colour;
    };

    vertex RasterPoint semanticMapVertex(
        uint vertexID [[vertex_id]],
        const device MapPoint *points [[buffer(0)]],
        constant MapUniforms &uniforms [[buffer(1)]],
        constant float4 *palette [[buffer(2)]]
    ) {
        MapPoint p = points[vertexID];
        float2 grid = float2(p.position);
        float2 view = (grid - uniforms.centre) / uniforms.scale;
        RasterPoint out;
        out.position = float4(view, 0.0, 1.0);
        out.pointSize = uniforms.pointSize;
        float4 colour = palette[p.colourIndex];
        // Bit 0 of `flags` is "out of scope". Such a point stays on screen — the whole plane is the
        // context a scope is read against — but is pushed toward the background so it reads as
        // ground rather than as a dimmer value of the lens. Fading alone was not enough: a low-alpha
        // red still looks red, and a reader comparing a subseries against the corpus would see two
        // shades of one hue and take both for data.
        //
        // **Two numbers here are corrections, and both were wrong in a way that looked fine.**
        // (1) The ghost alpha is FIXED rather than a multiple of the palette's, because a multiplier
        // erases the lens's own dim values entirely — the cluster lens's unclustered slot sits at
        // 0.30, and 22% of that is 0.066, invisible over a 0.06 background. Every ghost now carries
        // the same weight whatever lens is showing.
        // (2) The in-scope points get a FLOOR while a scope is active, because the ghost grey and the
        // cluster lens's own achromatic ground for the unclustered 28% composited to within 6% of
        // each other — so ~89,000 in-scope documents were indistinguishable from excluded ones on
        // the map's default lens.
        if ((p.flags & 1u) != 0u) {
            float grey = dot(colour.rgb, float3(0.2126, 0.7152, 0.0722)) * 0.55;
            colour = float4(grey, grey, grey, 0.16);
        } else if (uniforms.scopeActive > 0.5) {
            colour.a = max(colour.a, 0.45);
        }
        out.colour = half4(half3(colour.rgb), half(colour.a * uniforms.alpha));
        return out;
    }

    // Round rather than square: a square point at small sizes reads as a pixel-grid artifact
    // rather than as a document, and the corpus view is mostly small points.
    fragment half4 semanticMapFragment(
        RasterPoint in [[stage_in]],
        float2 coordinate [[point_coord]]
    ) {
        float d = length(coordinate - float2(0.5));
        if (d > 0.5) { discard_fragment(); }
        half edge = half(smoothstep(0.5, 0.35, d));
        return half4(in.colour.rgb, in.colour.a * edge);
    }

    // A small scope's documents as markers (L81), drawn after the points over the rows the marker
    // buffer names, which an indexed draw hands in as `vertex_id`. The place is the point's; the size
    // is this pass's, passed as `pointSize`; the colour is the lens's at FULL opacity, under the
    // layer's alpha alone, since the cluster lens's slot between regions is 0.30 and would leave a
    // marked document as dim as the ground.
    vertex RasterPoint semanticMapMarkerVertex(
        uint vertexID [[vertex_id]],
        const device MapPoint *points [[buffer(0)]],
        constant MapUniforms &uniforms [[buffer(1)]],
        constant float4 *palette [[buffer(2)]]
    ) {
        MapPoint p = points[vertexID];
        float2 grid = float2(p.position);
        float2 view = (grid - uniforms.centre) / uniforms.scale;
        RasterPoint out;
        out.position = float4(view, 0.0, 1.0);
        out.pointSize = uniforms.pointSize;
        float4 colour = palette[p.colourIndex];
        out.colour = half4(half3(colour.rgb), half(uniforms.alpha));
        return out;
    }

    // The marker: a light ring at the rim, a gap that shows the map, and a core in the lens's colour,
    // so that the ring says where a document is whatever its colour and the core keeps what the lens
    // says of it. In the sprite's own units, its radius 0.5: the ring from 0.40, the core to 0.29,
    // each edge smoothed over about a pixel of a 24-pixel marker.
    fragment half4 semanticMapMarkerFragment(
        RasterPoint in [[stage_in]],
        float2 coordinate [[point_coord]]
    ) {
        float d = length(coordinate - float2(0.5));
        if (d > 0.5) { discard_fragment(); }
        half ring = half(smoothstep(0.38, 0.41, d) * smoothstep(0.5, 0.47, d));
        half core = half(smoothstep(0.30, 0.27, d));
        half cover = max(ring, core);
        if (cover <= 0.0h) { discard_fragment(); }
        half3 rgb = ring > core ? half3(0.97h, 0.97h, 0.98h) : in.colour.rgb;
        return half4(rgb, cover * in.colour.a);
    }

    // The series' cross-reference graph's links (L76). `LinkUniforms` must match the Swift struct.
    struct LinkUniforms {
        uint footnoteCount;
        float scopeActive;
        float footnoteWeight;
        float textWeight;
    };

    struct RasterLink {
        float4 position [[position]];
        half4 colour;
    };

    // Two vertices a link, each pulling its document's place and scope flag from the point buffer,
    // so the links follow the points' layout and their scope with no state of their own.
    vertex RasterLink seriesLinkVertex(
        uint vertexID [[vertex_id]],
        const device MapPoint *points [[buffer(0)]],
        constant MapUniforms &uniforms [[buffer(1)]],
        const device uint *links [[buffer(3)]],
        constant LinkUniforms &linkUniforms [[buffer(4)]]
    ) {
        uint link = vertexID / 2u;
        MapPoint citing = points[links[link * 2u]];
        MapPoint cited = points[links[link * 2u + 1u]];
        MapPoint p = (vertexID & 1u) == 0u ? citing : cited;
        float2 view = (float2(p.position) - uniforms.centre) / uniforms.scale;
        RasterLink out;
        out.position = float4(view, 0.0, 1.0);
        // The website's two colours: a footnote's blue-grey, fainter, and the text's amber, bright. Each
        // line's weight is the renderer's, a footnote's rising as the camera closes in (L97).
        bool footnote = link < linkUniforms.footnoteCount;
        float3 rgb = footnote ? float3(0.55, 0.62, 0.78) : float3(1.00, 0.74, 0.30);
        float weight = footnote ? linkUniforms.footnoteWeight : linkUniforms.textWeight;
        if (linkUniforms.scopeActive > 0.5) {
            bool citingIn = (citing.flags & 1u) == 0u;
            bool citedIn = (cited.flags & 1u) == 0u;
            if (citingIn != citedIn) {
                // Leaving or entering the scope: dimmer than a link inside it, never faded away.
                weight *= 0.4;
            } else if (!citingIn) {
                // Outside the scope altogether: grey ground, as an out-of-scope point is.
                float grey = dot(rgb, float3(0.2126, 0.7152, 0.0722)) * 0.55;
                rgb = float3(grey);
                weight *= 0.3;
            }
        }
        out.colour = half4(half3(rgb * weight), 1.0h);
        return out;
    }

    fragment half4 seriesLinkFragment(RasterLink in [[stage_in]]) {
        return in.colour;
    }
    """

    /// A neutral palette for the spike: one colour, plus a spread for lens testing.
    static let defaultPalette: [SIMD4<Float>] = [
        SIMD4(0.42, 0.62, 0.90, 0.75),
        SIMD4(0.90, 0.52, 0.36, 0.75),
        SIMD4(0.45, 0.78, 0.52, 0.75),
        SIMD4(0.82, 0.71, 0.36, 0.75),
        SIMD4(0.70, 0.52, 0.86, 0.75),
        SIMD4(0.38, 0.76, 0.82, 0.75),
    ]
}
