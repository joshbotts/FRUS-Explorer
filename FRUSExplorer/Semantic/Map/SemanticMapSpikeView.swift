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

import SwiftUI
import SwiftData
import MetalKit
import simd

/// Owns the map's renderer and its load, outside SwiftUI's view update.
///
/// **This class exists because the first version drew nothing.** What is established from the source
/// and the console: the renderer was built inside `makeUIView`, which then performed two `@State`
/// writes during a view update — `renderer = made`, and then `unavailable = …` from an eager load
/// that ran before `BundledSemanticMap.prepare()` had and so found no map. That is two writes and the
/// console reported exactly two "Modifying state during view update" lines. Nothing was ever uploaded
/// and the screen stayed empty.
///
/// **Which of those two writes took effect is not determined**, and this comment deliberately does
/// not guess. SwiftUI documents a state write during a view update as undefined behaviour; a first
/// draft of this file asserted that the `.task` had "captured the view struct from before the
/// renderer was assigned" and therefore read `nil`, which is not how `@State` reads work — a `@State`
/// property reads through a SwiftUI-owned location, which is why ordinary `.task` and button-action
/// bodies see current values. Nor did the body swapping the surface out destroy the renderer: it was
/// held by the view's own `@State` and `MTKView.delegate` is `weak`, so the swap tore down the view
/// and nothing else. The honest statement is that the code invoked undefined behaviour and the map
/// never appeared; the fix removes the undefined behaviour rather than reasoning about which write
/// survived it.
///
/// The renderer does not need the `MTKView`; the `MTKView` needs the renderer. So it is built here,
/// on the main actor — **synchronously, in `init`** — and the representable attaches it the moment it
/// creates a view.
///
/// **The macOS cause was the SwiftUI `.sheet`, confirmed by observation**: moving this screen into
/// its own `Window` scene made the map appear, with nothing else changed. A Metal layer hosted in a
/// SwiftUI sheet on macOS draws and presents — a faithful reproduction logged the `MTKView` attached,
/// sized, in `SheetPresentationWindow`, presenting 600 frames at a clean 60 fps — and none of it
/// reaches the screen. **Do not put an `MTKView` in a SwiftUI sheet on macOS.**
///
/// Two things about how that was found are worth keeping, because the failure was in the diagnosing
/// rather than the code. Nineteen candidate mechanisms were reviewed adversarially and every one was
/// refuted, including two of mine; the sheet hypothesis survived only as the last one standing and
/// was settled by *looking*, not by argument. And the symptom was unreadable until `draw(in:)`
/// started encoding an empty pass: `clearColor` is not a property the view paints — it is the
/// `.clear` load action inside `currentRenderPassDescriptor` — so an unpresented layer has no
/// contents at all and composites transparent. White meant nothing reached the screen; dark means
/// attached-and-idle. Without that distinction a screenshot could not tell the two apart, which is
/// what made three confident explanations survive as long as they did.
///
/// Building the renderer in `init` is kept and is independently sound — a renderer that arrives after
/// the last `update*View` could never be attached — but it was **not** the macOS cause.
///
/// Extracting a plain class is what made the load testable: a test can hold one, drive `prepare()`,
/// and read the renderer back. (The two volume lookups are **closures rather than an `AppState`** for
/// ergonomics, not for testability — `AppState()` is default-constructible and the suite builds one
/// in dozens of places.)
///
/// Version history:
///   1.0 — V-4: extracted from the view after the blank-map defect
///   1.1 — 2026-11-24: FRUS Explorer Light's S28a — its rules are FRUSCoreKit's and it calls them: the
///          labelled regions (`SemanticMapLabelLayout.labelledClusters(_:scope:)`), a tap's and a reveal's
///          region (`SemanticMapPicking.regionName(ofRow:map:clusters:)`), the reveal and the region focus
///          (`SemanticMapReveal`), a region's and a lasso's capture (`SemanticMapCapture`), a pole's
///          centroid (`SemanticAxis.centroid(forVolume:index:corpus:)`), the poles' refusals
///          (`SemanticMapPoles`) and the slice's layout (`SemanticMapSlice`); its state, its camera
///          moves and its renderer stay here
///   1.2 — 2026-11-27: row L32 of the plan of record from 2026-11-25 (#2010) — a reveal lands where the
///          map draws the document (`positions`), on a slice too, and the regions list's row is the
///          model's (`selectRegionFromList`), which opens a region's card on a slice; and, by the owner's
///          answers of 2026-11-27, a selection's ring follows every re-layout (`placeSelectionInLayout`)
///          and a region focus that arrives on a slice returns the map to its plane first
///          (`focusRegion(id:digest:reapplyLens:)`)
///   1.3 — 2026-12-01: row L80 (decision 376) — a set of the reader's own documents is framed when it is chosen
///          (`requestScopeFrame()`, the kit's `SemanticMapFraming`): owed until its documents are on the loaded map, a
///          saved search's when it returns, and dropped when the camera moves first or a scope of volumes is chosen
///   1.4 — 2026-12-01: row L81 (decision 383) — a small scope's documents drawn as markers (`applyMarkers()`, the
///          kit's `SemanticMapMarkers`), and `markedDocumentCount`, which a figure's sentence reads
///   1.5 — 2026-12-13: row L126 — `listedClusters`, the regions the regions table and VoiceOver's list name, and
///          `volumeEras`, by which a scope counts its regions' documents
///   1.6 — 2026-12-25: row L179 (the owner's answers 757 and 758) — a range of dates as a scope (`setScope(dates:)`); and a
///          slice puts each document at its own date, so an axis waits for the series' dates to be read
///          (`sliceAwaitingDates`) and falls back to the volumes' years where they are refused
///   1.7 — 2026-12-28: row L189 (the owner's answer 968) — where most of a scope's documents lie close together
///          (`gathering`), which a reader moves in on (`frameGathering()`)
@MainActor
@Observable
final class SemanticMapModel {

    /// The renderer, once the device has been resolved.
    private(set) var renderer: SemanticMapRenderer?
    /// Why the map cannot be drawn, when it cannot.
    private(set) var unavailable: String?
    #if DEBUG
    /// The most recent frame statistics. DEBUG-only, like the overlay that is its only reader.
    var stats = SemanticMapRenderer.Stats()
    #endif
    /// Why the last attempt to set an axis pole did not produce a slice.
    ///
    /// Exists because the refusal used to be silent: `setPole` returned without drawing and without
    /// saying why, so a legitimate constraint was indistinguishable from a dead control. Cleared on
    /// the next pole attempt and when the slice is cleared.
    var axisNotice: String?
    /// Documents placed, for the overlay.
    private(set) var placedCount = 0
    /// The regions the artifact names, for the label layer.
    private(set) var clusters: [SemanticMapArtifacts.Cluster] = []

    /// The document the reader last tapped, if any.
    private(set) var selection: SemanticMapPicking.Selection?

    /// The axis the corpus is currently laid out along, when it is not on the map's own plane.
    private(set) var slice: SemanticAxis?

    /// The year range a slice's vertical axis spans, and how many documents fell outside it: the
    /// kit's (`SemanticMapSlice.Scale`), under the name the view and the tick overlay read.
    typealias SliceScale = SemanticMapSlice.Scale

    /// The active slice's scale, or `nil` on the map's own plane.
    private(set) var sliceScale: SliceScale?

    /// What a scope can be asked for as (L77): a set of volumes, or the whole series as `nil`; or a set of documents, by
    /// their `"volumeId/documentId"` keys, which one of the reader's own sets gives; or a president's term (L97).
    enum ScopeRequest: Equatable {
        /// The volumes in scope, or `nil` for the whole series.
        case volumes(Set<String>?)
        /// The documents in scope. An empty list is a scope of no documents, never the whole series.
        case documents([String])
        /// A president's term (row L97, #2157): the documents the series' dates put in it. `volumes` are the
        /// administration's volumes on the map, which the scope falls back to, whole, where the dates are refused.
        case term(SemanticMapTerm, volumes: Set<String>)
        /// A range of dates the reader chose (row L179): the documents the series' dates put inside it. Asked for only once
        /// those dates are read, since the days a reader can choose come from them.
        case dates(SemanticMapDateRange)
    }

    /// The scope the reader asked for, whether or not it could be applied yet.
    ///
    /// Distinct from `scope`, which is the *resolved* mask: the two differ exactly while the artifact
    /// is loading or absent, which is the window the first version dropped the request in.
    private(set) var requestedScope: ScopeRequest?

    /// Whether a scope was asked for but could not be applied.
    ///
    /// The chip has no way to know on its own — it is driven by view state that is written whatever
    /// the model does — so the surface asks. A scope of documents counts even when it names none: it is still a scope,
    /// whose sentence the map cannot give until it has loaded.
    var hasUnappliedScope: Bool {
        guard let requestedScope, readersScope == nil else { return false }
        switch requestedScope {
        case .volumes(let ids): return !(ids?.isEmpty ?? true)
        case .documents, .term, .dates: return true
        }
    }

    /// The term whose documents' dates are being read (row L97), or `nil`: the series' dates load when a series view is
    /// first shown, or when a president is chosen before then.
    private(set) var termAwaitingDates: SemanticMapTerm?

    /// Whether the scope asked for is a president's term whose dates are still being read, which the line says.
    var isReadingTermDates: Bool {
        guard termAwaitingDates != nil, case .term = requestedScope else { return false }
        return true
    }

    /// The term the current mask was made from by its documents' dates (row L97), or `nil`: any other scope, or a term
    /// whose dates were refused, which fell back to its volumes and is said as volumes are.
    private(set) var scopeTerm: SemanticMapTerm?

    /// Poles asked for before the artifact was ready (W-2, the F-28 slice-poles deferral).
    ///
    /// `setPole` before `prepare()` used to half-apply: the missing-centroid branch rolled the
    /// pole back and posted `semanticMap.axis.noSummary` — a confident diagnosis of the wrong
    /// cause, since during a load a centroid is missing because NOTHING has loaded, not because
    /// the build lacks that volume's summary. Remembering the request instead is what lets a
    /// Handoff continuation carry poles at all; the view re-applies after `prepare()` the same
    /// way it retries a deferred reveal.
    private(set) var requestedPoles: (negative: String?, positive: String?) = (nil, nil)

    /// What the reader has scoped the map to, when they have.
    ///
    /// **A scope narrows the map without shrinking it.** Out-of-scope documents stay on screen as
    /// grey ground, because the question a scope answers here — *where does this subseries, this
    /// administration, this detected topic actually sit in the corpus's language?* — is unanswerable
    /// without the rest of the corpus to sit against. That is the difference between this and the
    /// scope on every other analytics surface, where out-of-scope data is simply excluded from a
    /// sum: here it is the reference frame.
    ///
    /// While one kind of volume is shown alone (``shownKind``) it is what of the reader's scope is of that kind. The points, the names,
    /// the markers, a lasso, what is saved from the map, the two series views and every export read this one mask.
    private(set) var scope: SemanticMapColouring.ScopeMask?

    /// The reader's scope by itself, whichever kind is shown of it: what the line under the scope's row counts (row L217).
    private(set) var readersScope: SemanticMapColouring.ScopeMask?

    /// The kind of volume asked for (``show(_:)``), which a window that opens again can ask for before the map has its colors. It waits for
    /// its lens, and the view drops it when the reader picks another.
    private(set) var chosenKind: SemanticMapKind?

    /// The one kind of volume the maps show alone, or `nil` where they show every kind (row L217, the owner's answer 1126). A kind is of
    /// one lens, and is shown while the map is colored by it.
    var shownKind: SemanticMapKind? {
        guard let chosenKind, chosenKind.lens == appliedLens, !colourIndices.isEmpty else { return nil }
        return chosenKind
    }

    /// How many documents each color has in the reader's scope, by palette slot, from which the menu takes its kinds. Empty until the
    /// map has its colors.
    private(set) var kindCounts: [Int] = []

    /// The regions to label, re-counted against the scope: `SemanticMapLabelLayout.labelledClusters`'s
    /// rule, whose note says why a region with (almost) nothing in scope is dropped and a survivor's
    /// count is its in-scope count.
    var labelledClusters: [SemanticMapArtifacts.Cluster] {
        SemanticMapLabelLayout.labelledClusters(clusters, scope: scope)
    }

    /// The regions the regions table and VoiceOver's list name (row L126): every one that holds a document in scope,
    /// its documents and their eras counted in the scope, by `SemanticMapLabelLayout.listedClusters`'s rule.
    var listedClusters: [SemanticMapArtifacts.Cluster] {
        SemanticMapLabelLayout.listedClusters(clusters, scope: scope)
    }

    /// The volumes chosen as the axis's poles, low end first.
    ///
    /// Poles are picked by **tapping a document**, not from a list. 553 volumes and 107 subseries do
    /// not fit in a menu anyone would read, and the reader is already pointing at the thing they mean
    /// — "away from what this document is, toward what that one is" is the question a slice answers.
    private(set) var poles: (negative: String?, positive: String?) = (nil, nil)

    /// The grid positions currently on screen, one per row.
    ///
    /// Kept because the map has two layouts — the packed UMAP plane and a semantic-axis slice — and
    /// every interaction has to agree with what is drawn rather than with the artifact.
    private(set) var positions: [SIMD2<Int16>] = []

    /// Whether `unavailable` describes a load still in flight rather than a refusal.
    ///
    /// The two were one string, so a screen that would show the map in a moment announced "Map
    /// unavailable" — a failure headline for a transient state.
    private(set) var isLoadingArtifact = false

    /// The lasso being drawn, in view points. Empty when not drawing.
    private(set) var lassoPath: [CGPoint] = []
    /// What the last completed lasso enclosed.
    private(set) var lassoResult: SemanticMapPicking.LassoResult?

    /// Where the camera is looking, mirrored out of the renderer.
    ///
    /// The renderer is not `@Observable` — it is a drawing object, not a source of truth for SwiftUI
    /// — so gestures go through `pan`/`zoom` here, which move the camera and republish it. That is
    /// what makes the labels follow the map instead of sitting where they were when it loaded.
    private(set) var camera = SemanticMapCamera()

    /// The lens the points are currently coloured by.
    ///
    /// Recorded because an EXPORT has to name it and could not otherwise ask. The frame-sequence
    /// harness used to hardcode `.cluster` into its provenance sidecar: correct only for as long as
    /// nothing rendered a sequence on another lens, and silently wrong the moment something did.
    private(set) var appliedLens: SemanticMapLens = .cluster

    /// Each row's palette slot under ``appliedLens``, as last applied, which the series' chronology
    /// and graph colour their documents by (L76): one lens for the three views. Empty until the map
    /// has loaded.
    private(set) var colourIndices: [UInt8] = []
    /// Counts the lens's applications, so a view beside the map recolours when it changes without
    /// comparing 314,616 bytes.
    private(set) var colourGeneration = 0
    /// Counts the scope's applications, for the same reason: a view beside the map counts again
    /// when it changes.
    private(set) var scopeGeneration = 0

    /// The vector index, for the volume row ranges every lens but `cluster` fills.
    private var index: SemanticVectorIndex?
    /// Each volume's coverage era, read once when the map loads, by which a scope counts its regions' documents (row
    /// L126): a scope is applied long after the load, whose lookup does not outlive it.
    private var volumeEras: [String: CoverageEra] = [:]
    /// Whether the points have been uploaded.
    private var isLoaded = false

    /// Where a slice reads its documents' dates from (row L179): the bundled series maps, which load when something first
    /// asks for them and can be refused, or a test's own, which can be made to do either.
    struct SliceDates {
        /// Whether the dates are neither read nor refused.
        var isPending: @MainActor () -> Bool
        /// Reads them, or finds them refused.
        var read: @MainActor () async -> Void
        /// Each row's days, or `nil` until they are read and where they are refused.
        var days: @MainActor () -> SeriesDates?

        /// The bundled series maps'.
        static let bundled = SliceDates(isPending: { BundledSeriesMaps.isPending },
                                        read: { await BundledSeriesMaps.prepare() },
                                        days: { BundledSeriesMaps.maps?.dates })
    }

    /// Where a slice reads its documents' dates from.
    private let sliceDates: SliceDates

    /// Creates the model and its renderer.
    ///
    /// The renderer is built here rather than in `prepare()` so that no view can ever be created
    /// before it exists. Costs one `MTLCreateSystemDefaultDevice()` and one runtime shader
    /// compilation — a few milliseconds, once, against a surface that would otherwise be silently
    /// blank on macOS.
    ///
    /// - Parameter sliceDates: Where a slice reads its documents' dates from; the bundled files unless a test passes its own.
    init(sliceDates: SliceDates = .bundled) {
        self.sliceDates = sliceDates
        guard let device = MTLCreateSystemDefaultDevice(),
              let made = SemanticMapRenderer(device: device) else {
            unavailable = SemanticMapCopy.cannotDraw
            return
        }
        // No `Task` hop here: `onStats` is already `@MainActor`, and `StatsSink` does the hop.
        // DEBUG-only: a release build leaves the sink with no callback, so nothing is published.
        #if DEBUG
        made.onStats = { [weak self] measured in self?.accept(measured) }
        #endif
        renderer = made
    }

    /// Takes a statistics window, keeping the frame counter monotonic.
    ///
    /// **Frames arrive out of order.** `StatsSink` hops each window to the main actor with its own
    /// unstructured `Task`, and independent tasks have no ordering guarantee — so a later frame can
    /// be delivered before an earlier one, and the count that exists to prove the surface is alive
    /// could tick backwards in front of a reader. Dropping a stale window is the whole fix; the
    /// timings it carries are a rolling mean either way.
    ///
    /// - Parameter measured: The window as reported.
    #if DEBUG
    private func accept(_ measured: SemanticMapRenderer.Stats) {
        guard measured.presentedFrames >= stats.presentedFrames else { return }
        stats = measured
    }
    #endif

    /// Narrows the map to a set of volumes, or restores the whole series.
    ///
    /// - Parameter volumeIDs: The volumes in scope, or `nil` for the whole series.
    func setScope(volumeIDs: Set<String>?) {
        setScope(.volumes(volumeIDs))
    }

    /// Narrows the map to a set of documents (L77, #2120): one of the reader's own sets, read for its documents' keys.
    ///
    /// The mask is the kit's (`SemanticMapColouring.scopeMask(documentKeys:map:index:eraForVolume:)`), so the renderer,
    /// picking, the lasso, the labels and the exports read it as they read a scope of volumes. No keys is a scope of no
    /// documents, which draws the map as ground, never the whole series.
    ///
    /// - Parameter documentKeys: The documents in scope, as `"volumeId/documentId"` keys.
    func setScope(documentKeys: [String]) {
        setScope(.documents(documentKeys))
    }

    /// Narrows the map to a president's term (row L97, #2157): the documents the series' dates put in it, by the
    /// kit's mask (`SemanticMapColouring.scopeMask(term:dates:map:index:handovers:eraForVolume:)`), which the renderer, picking,
    /// the lasso, the labels, the exports and the two series views read as they read any other.
    ///
    /// The dates are the series maps', which load when one of their views is first shown; a term chosen before then
    /// loads them, and nothing is in scope while they are read (``isReadingTermDates``), as for a set whose search runs.
    /// Where they are refused the term falls back to `volumes`, whole, as before L97, and the line says so.
    ///
    /// - Parameters:
    ///   - term: The term.
    ///   - volumes: The administration's volumes on the map.
    func setScope(term: SemanticMapTerm, volumes: Set<String>) {
        setScope(.term(term, volumes: volumes))
        readTermDatesIfOwed()
    }

    /// Narrows the map to a range of dates (row L179, the owner's answer 757): the documents the series' dates put inside it,
    /// by the kit's mask (`SemanticMapColouring.scopeMask(range:dates:map:index:eraForVolume:)`), which the renderer, picking,
    /// the lasso, the labels, the markers, the exports and the two series views read as they read any other.
    ///
    /// - Parameter range: The range, chosen from the series' own days, so that its dates are read by now.
    func setScope(dates range: SemanticMapDateRange) {
        setScope(.dates(range))
    }

    /// Reads the series' dates for a term asked for before they were read, once the map has loaded, and applies the
    /// scope asked for when they arrive or are refused (row L97). The map's load calls this too, for a term that a
    /// continuation asked for while it loaded.
    private func readTermDatesIfOwed() {
        guard case .term(let term, _) = requestedScope, BundledSeriesMaps.maps == nil,
              BundledSeriesMaps.unavailableReason == .pending,
              BundledSemanticMap.vectors != nil, termAwaitingDates == nil else { return }
        termAwaitingDates = term
        Task { [weak self] in
            await BundledSeriesMaps.prepare()
            guard let self else { return }
            termAwaitingDates = nil
            // The scope asked for now, which a later choice may have changed meanwhile.
            if let requested = requestedScope, case .term = requested { setScope(requested) }
        }
    }

    /// Applies a scope of either grain, remembering it first.
    ///
    /// - Parameter request: The scope.
    private func setScope(_ request: ScopeRequest) {
        // **Remembered before it is applied, and that ordering is the fix.** The scope chip is gated
        // on `BundledSemanticVectors`, which loads at app start; the mask needs `BundledSemanticMap`,
        // which loads lazily and may never load at all (a provenance mismatch, a build with no map,
        // a device with no Metal). The first version returned early here, so a scope picked during
        // the load — or on a build where the map is dead — was thrown away while the chip went on
        // showing its name. That is the sixth control on this surface to render and do nothing.
        requestedScope = request
        // L80: a scope of volumes never moves the camera, and takes the place of a set's frame still owed; nor does a
        // president's term (L97), which is as wide, or a range of dates (L179), which is like it: a reader who moves the
        // days one at a time would lose their place at each.
        switch request {
        case .volumes, .term, .dates: owesScopeFrame = false
        case .documents: break
        }
        guard let map = BundledSemanticMap.vectors, let index else { return }
        readersScope = Self.mask(for: request, map: map, index: index, eras: volumeEras)
        scopeTerm = Self.termByDates(request)
        applyScope()
        // L80: a set's documents, arriving, are given the frame its choice owed them: a saved search's when it returns.
        payOwedScopeFrame()
    }

    /// Shows one kind of volume alone, of the reader's scope or of the whole series, or every kind again (row L217, the owner's answer
    /// 1126).
    ///
    /// - Parameter kind: The kind, or `nil` for all. One of a lens that the map isn't colored by yet waits for it.
    func show(_ kind: SemanticMapKind?) {
        let shown = shownKind
        chosenKind = kind
        if shownKind != shown { applyScope() }
    }

    /// Colors what the reader's scope and the kind shown alone leave, on this map and through ``scopeGeneration`` on the other two.
    private func applyScope() {
        scope = narrowedScope()
        countKinds()
        scopeGeneration += 1
        // A selection or a lasso made before the scope may name documents the scope excludes. Both
        // are dropped rather than filtered: a card that survived a scope change would be showing a
        // document the map has stopped drawing, and a lasso whose count no longer matches what a
        // re-draw would catch is worse than no lasso at all.
        selection = nil
        lassoResult = nil
        renderer?.setScopeFlags(scope?.flags ?? [])
        applyMarkers()
        findGathering()
    }

    /// The reader's scope, or what of it is of the kind shown alone, by the colors the map has.
    private func narrowedScope() -> SemanticMapColouring.ScopeMask? {
        guard let shownKind, let map = BundledSemanticMap.vectors, let index else { return readersScope }
        return SemanticMapColouring.scopeMask(showing: shownKind, colours: colourIndices, within: readersScope, map: map, index: index,
                                              eraForVolume: { volumeEras[$0] })
    }

    /// Counts each color's documents in the reader's scope.
    private func countKinds() {
        kindCounts = colourIndices.isEmpty ? [] : SemanticMapColouring.kindCounts(colours: colourIndices, within: readersScope)
    }

    /// Where most of a scope's documents lie close together on the layout drawn (row L189, the owner's answer 968), or `nil`:
    /// no scope, one whose documents lie too far apart, or one of the reader's own sets, which the map frames whole by itself. One kind
    /// of volume shown alone is a scope of volumes here (row L217).
    /// A range, a term and a scope of volumes leave the camera where it is, so the map offers the move instead
    /// (`SemanticMapZoomButton`). A volume, a subseries, a subject's volumes and a reader's own list of volumes are one kind
    /// of scope here, so one rule serves them.
    private(set) var gathering: SemanticMapFraming.Gathering?

    /// Finds ``gathering`` for the scope and the layout as they now stand.
    private func findGathering() {
        switch requestedScope {
        case .volumes, .term, .dates, nil:
            gathering = scope.flatMap {
                SemanticMapFraming.gathering(positions: positions, scopeFlags: $0.flags, wholeExtent: layoutExtent)
            }
        case .documents:
            gathering = nil
        }
    }

    /// Moves the camera in on ``gathering``.
    func frameGathering() {
        guard let gathering, isLoaded else { return }
        owesScopeFrame = false
        moveCamera(to: gathering.camera)
    }

    /// Whether the camera shows the whole layout, as ``frameAll()`` frames it.
    var showsWholeLayout: Bool { camera == SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: layoutExtent) }

    /// How many of the scope's documents the map draws as markers (row L81): all of a scope of a
    /// hundred documents on the map or fewer (`SemanticMapMarkers`), else none. What the renderer
    /// draws, so a figure's sentence and the DEBUG readout say what the plate shows.
    private(set) var markedDocumentCount = 0

    /// Draws a small scope's documents as markers, and clears them for a larger scope or none (row
    /// L81): the kit's rule over the scope's mask, the rows handed to the renderer, which draws each
    /// where the layout on screen puts it.
    private func applyMarkers() {
        renderer?.setMarkers(rows: SemanticMapMarkers.rows(scopeFlags: scope?.flags ?? []))
        markedDocumentCount = renderer?.uploadedMarkerCount ?? 0
    }

    /// The mask a scope request comes to over the loaded map: the kit's, by volumes, by documents or by a term's dates.
    ///
    /// - Parameters:
    ///   - request: The scope.
    ///   - map: The mapped placements.
    ///   - index: The vector index that keys the rows.
    ///   - eras: Each volume's coverage era.
    /// - Returns: The mask, or `nil` for the whole series.
    private static func mask(for request: ScopeRequest, map: SemanticMapVectors, index: SemanticVectorIndex,
                             eras: [String: CoverageEra]) -> SemanticMapColouring.ScopeMask? {
        switch request {
        case .volumes(let volumeIDs):
            return SemanticMapColouring.scopeMask(volumeIDs: volumeIDs, map: map, index: index,
                                                  eraForVolume: { eras[$0] })
        case .documents(let keys):
            return SemanticMapColouring.scopeMask(documentKeys: keys, map: map, index: index,
                                                  eraForVolume: { eras[$0] })
        case .term(let term, let volumes):
            if let dates = BundledSeriesMaps.maps?.dates {
                return SemanticMapColouring.scopeMask(term: term, dates: dates, map: map, index: index,
                                                      handovers: PresidentialHandoversStore.shared,
                                                      eraForVolume: { eras[$0] })
            }
            if let reason = BundledSeriesMaps.unavailableReason, reason != .pending {
                // Refused, as a build whose series files do not match its map would refuse them: the administration's
                // volumes, whole, as before L97, under the line that says "whole volumes".
                return SemanticMapColouring.scopeMask(volumeIDs: volumes, map: map, index: index,
                                                      eraForVolume: { eras[$0] })
            }
            // Not read yet: nothing is known to be in the term until they are, as for a set whose search runs (L77).
            return SemanticMapColouring.scopeMask(documentKeys: [], map: map, index: index, eraForVolume: { eras[$0] })
        case .dates(let range):
            // Never reached without the dates: the range was chosen from them. Nothing in scope, and not the whole series.
            guard let dates = BundledSeriesMaps.maps?.dates else {
                return SemanticMapColouring.scopeMask(documentKeys: [], map: map, index: index, eraForVolume: { eras[$0] })
            }
            return SemanticMapColouring.scopeMask(range: range, dates: dates, map: map, index: index,
                                                  eraForVolume: { eras[$0] })
        }
    }

    /// The term a request's mask is made from by its documents' dates, or `nil`: another scope, or a term whose dates
    /// are not read, whose mask is its volumes' or none (row L97).
    ///
    /// - Parameter request: The scope.
    /// - Returns: The term, when the series' dates made its mask.
    private static func termByDates(_ request: ScopeRequest) -> SemanticMapTerm? {
        guard case .term(let term, _) = request, BundledSeriesMaps.maps != nil else { return nil }
        return term
    }

    /// Loads the bundled map into the renderer. Idempotent.
    ///
    /// - Parameters:
    ///   - lens: The lens to colour the first frame by.
    ///   - eraForVolume: A volume's coverage era.
    ///   - isDownloaded: Whether a volume is on this device, which the Downloaded lens colors by.
    func prepare(
        lens: SemanticMapLens = .cluster,
        eraForVolume: (String) -> CoverageEra?,
        isDownloaded: (String) -> Bool,
        provenanceForVolume: (String) -> SourceProvenanceCategory? = { _ in nil }
    ) async {
        guard !isLoaded, let renderer else { return }

        await BundledSemanticMap.prepare()
        guard let map = BundledSemanticMap.vectors,
              let vectorIndex = BundledSemanticVectors.index else {
            let reason = BundledSemanticMap.unavailableReason ?? .pending
            isLoadingArtifact = reason == .pending
            unavailable = Self.describe(reason)
            return
        }
        index = vectorIndex
        // Before the scope asked for while this loaded is applied, below: its regions' documents are counted by these.
        volumeEras = vectorIndex.volumes.reduce(into: [:]) { $0[$1.volumeID] = eraForVolume($1.volumeID) }
        unavailable = nil
        isLoadingArtifact = false

        // Positions come straight out of the mapped artifact; only the colour byte is computed,
        // which is why switching lens later rewrites 314 KB and never touches a coordinate.
        var points = [SemanticMapRenderer.MapPoint]()
        points.reserveCapacity(map.documentCount)
        map.withPlacements { base, count in
            for row in 0..<count {
                let offset = row * SemanticMapArtifacts.bytesPerDocument
                points.append(SemanticMapRenderer.MapPoint(
                    position: SIMD2<Int16>(
                        Int16(bitPattern: base.loadUnaligned(
                            fromByteOffset: offset, as: UInt16.self).littleEndian),
                        Int16(bitPattern: base.loadUnaligned(
                            fromByteOffset: offset + 2, as: UInt16.self).littleEndian)),
                    colourIndex: 0, flags: 0))
            }
        }
        positions = points.map(\.position)
        renderer.setPoints(points)
        // `setPoints` rewrites every byte of the vertex buffer, flags included, so the scope has to
        // be re-asserted after each one. This is the same trap the lens hit: a re-layout silently
        // dropped the reader's colouring and painted the corpus in slot 0.
        // Apply whatever the reader asked for while this was loading. The lens does the same thing
        // a few lines later in the view's `.task`, for the same reason and after the same race.
        if let requestedScope {
            readersScope = Self.mask(for: requestedScope, map: map, index: vectorIndex, eras: volumeEras)
            scope = readersScope
            scopeTerm = Self.termByDates(requestedScope)
            scopeGeneration += 1
        }
        renderer.setScopeFlags(scope?.flags ?? [])
        applyMarkers()
        renderer.frameAll(extent: Float(map.gridExtent))
        camera = renderer.camera
        clusters = BundledSemanticMap.index?.clusters ?? []
        placedCount = points.count
        isLoaded = true
        findGathering()
        apply(lens: lens, eraForVolume: eraForVolume, isDownloaded: isDownloaded,
              provenanceForVolume: provenanceForVolume)
        // L80: a set chosen while the map loaded is framed now, from the whole map just framed above.
        payOwedScopeFrame()
        // L97: a president's term asked for while the map loaded reads its documents' dates now the map is here.
        readTermDatesIfOwed()
    }

    /// Selects the document nearest a tap, or clears the selection when the tap found nothing.
    ///
    /// - Parameters:
    ///   - point: Where the reader tapped, in view points.
    ///   - size: The view's size in points.
    ///   - isReadable: Whether a volume's XML is on disk — **not** whether it is indexed. The two
    ///     are different gates and this one is the one that matters: on iOS, opening a document
    ///     whose volume is absent leaves `DocumentView` on "Opening document…" forever with no
    ///     error, so a wrong answer here is a dead end rather than a message. A volume that is
    ///     downloaded but not yet indexed reads perfectly well.
    func select(at point: CGPoint, size: CGSize, isReadable: (String) -> Bool) {
        guard let map = BundledSemanticMap.vectors, let index else { return }
        // UI review F-29 / M-21: a tap on a region's NAME selects the region.
        //
        // Resolved here rather than by making the label layer hit-testable, and that is the whole
        // design. `labelOverlay` is an `.overlay` of the Metal surface and the tap/drag/magnify
        // gestures are applied *after* it, so they wrap it — turning those `Text`s into `Button`s
        // reproduces the failure this file documents twice already, where the control highlights
        // and nothing happens. Resolving inside the existing gesture introduces no new
        // hit-testable view at all, so `.allowsHitTesting(false)` stays exactly as it is.
        if let label = regionLabel(at: point, size: size) {
            // Identity from `clusters`, NOT `labelledClusters`, which counts the region in the scope:
            // the card's headline and its era rows are the region's in the whole series, as its
            // line says ("in the series"), and the in-scope number is carried separately, below.
            selectedRegion = clusters.first { $0.id == label.id }
            selection = nil
            return
        }
        guard let hit = SemanticMapPicking.hit(
            at: point, positions: positions, camera: camera, size: size,
            scopeMask: scope?.flags) else {
            selection = nil
            return
        }
        guard let document = index.document(at: hit.row) else {
            // A row the artifact places but cannot name is a keying failure, not an empty tap, and
            // saying so is better than silently selecting nothing.
            selection = nil
            #if DEBUG
            print("[SemanticMapModel] row \(hit.row) has a placement but no document id")
            #endif
            return
        }
        // The region comes from the artifact by ROW, not from the hit: a slice re-lays the same
        // documents out, so a position means something different, but a row still means the same
        // document and therefore the same region.
        selection = SemanticMapPicking.Selection(
            row: hit.row,
            volumeID: document.volumeID,
            documentID: document.documentID,
            position: hit.position,
            regionName: SemanticMapPicking.regionName(ofRow: hit.row, map: map, clusters: clusters),
            isDownloaded: isReadable(document.volumeID))
    }

    /// Clears the selection.
    func clearSelection() { selection = nil }

    /// The region whose name the reader tapped, or `nil` (UI review F-29 / M-21).
    ///
    /// Whole-corpus identity straight out of the artifact, so `documentCount` and `eraCounts`
    /// describe the same population. Any in-scope number shown beside it is read separately from
    /// `scope?.regionCounts`.
    private(set) var selectedRegion: SemanticMapArtifacts.Cluster?

    /// Dismisses the region card.
    func clearRegion() { selectedRegion = nil }

    /// Selects a region from the regions list, VoiceOver's way into the map.
    ///
    /// **On the map's plane** the row resolves a region as a tap at its centre would, on its drawn
    /// name or else the document nearest. It frames the map first, deliberately: `select(at:)`
    /// hit-tests within a radius converted into grid units through the current camera scale, so a
    /// zoomed-in camera can put a region's centre outside the view entirely and the row would read as
    /// a dead button. Framing makes the projection well defined for every region before the hit test.
    ///
    /// **On a slice a region's centre has no place** (#2010): it is a coordinate of the map's plane,
    /// and the slice draws other documents there. Projected onto the slice, it hit-tested whatever
    /// document sat there and selected that. So the row opens the region's card, as a tap on its name
    /// does on the plane, and the camera stays where the reader left it.
    ///
    /// **A row is one region's, whatever the tap finds** (row L126). A tap takes the nearest name or document, which
    /// can be another region's, and finds nothing where a scope holds a few of the region's documents and none near
    /// its centre. The row says it selects this region, so it then opens this region's card, as on a slice. Until
    /// L126 it opened the other region's card or document, or did nothing.
    ///
    /// - Parameters:
    ///   - region: The list's region.
    ///   - size: The view's size in points.
    ///   - isReadable: Whether a volume's XML is on disk, as ``select(at:size:isReadable:)`` takes it.
    func selectRegionFromList(_ region: SemanticMapArtifacts.Cluster, size: CGSize,
                              isReadable: (String) -> Bool) {
        guard slice == nil else {
            openCard(ofRegion: region.id)
            return
        }
        guard size != .zero else { return }
        frameAll()
        let centre = SIMD2<Float>(Float(region.centreX), Float(region.centreY))
        let point = SemanticMapLabelLayout.project(centre, camera: camera, size: size)
        select(at: point, size: size, isReadable: isReadable)
        if !isSelection(inRegion: region.id) { openCard(ofRegion: region.id) }
    }

    /// Opens a region's card, and closes a document's.
    ///
    /// Identity from `clusters`, not from the list's entry, which counts the region in the scope, for the reason
    /// `select(at:)` gives: the card says what the region holds in the whole series.
    ///
    /// - Parameter id: The region.
    private func openCard(ofRegion id: Int) {
        guard let whole = clusters.first(where: { $0.id == id }) else { return }
        selectedRegion = whole
        selection = nil
    }

    /// Whether what is selected is a region's: a document in it, or the region itself by its card.
    ///
    /// - Parameter id: The region.
    /// - Returns: Whether it is.
    private func isSelection(inRegion id: Int) -> Bool {
        guard let selection else { return selectedRegion?.id == id }
        return BundledSemanticMap.vectors?.placement(at: selection.row)?.cluster == UInt16(clamping: id)
    }

    /// Reveals one document on the map: selects it and brings the camera to it.
    ///
    /// The map draws every document in the published series, so this works for a volume the device
    /// does not hold — the point is *there*, and showing where a document sits in the corpus's
    /// language is worth doing whether or not it can be opened. The selection card already says
    /// when a volume is absent.
    ///
    /// **Not every page has a point.** 7,133 of the app's rows at index version 81 are chapter divs, front
    /// matter and appendix structure that were never embedded, so a reveal can legitimately fail.
    /// The caller is told, rather than left looking at an unmoved map wondering which dot lit up.
    ///
    /// - Parameters:
    ///   - key: `"volumeId/documentId"`.
    ///   - isReadable: Whether a volume's XML is on disk — the same closure `select(at:)` takes, and
    ///     for the same reason: readability is the view's question, not the artifact's.
    /// - Returns: What happened — and `.notReady` is the case that matters, see `RevealOutcome`.
    @discardableResult
    func reveal(documentKey key: String, isReadable: (String) -> Bool) -> RevealOutcome {
        guard let parts = SemanticMapReveal.documentKey(key) else {
            pendingRevealKey = nil
            return .notFound
        }
        guard let index, let map = BundledSemanticMap.vectors else {
            pendingRevealKey = key
            return .notReady
        }
        pendingRevealKey = nil
        // Where it lands is the kit's (`SemanticMapReveal.reveal`): region identity by ROW and from
        // `clusters`, exactly as `select(at:)` derives it, the camera at the reveal's half-extent, and
        // the place the one the map DRAWS: `positions`, a slice's while one is drawn (#2010), and on
        // the plane the artifact's own, which are the same.
        guard let revealed = SemanticMapReveal.reveal(
            volumeID: parts.volumeID, documentID: parts.documentID, index: index, map: map,
            clusters: clusters, positions: positions, isReadable: isReadable) else { return .notFound }
        // Only now, having found the document: a reveal that fails must not clear a region card the
        // reader opened. The two cards are alternatives, so a SUCCESSFUL reveal replaces one with
        // the other, exactly as `select(at:)` does.
        selectedRegion = nil
        selection = revealed.selection
        // L80: a reveal is the finer ask, and takes the place of a set's frame still owed.
        owesScopeFrame = false
        moveCamera(to: revealed.camera)
        return .revealed
    }

    /// The three ways a reveal can end: the kit's (`SemanticMapReveal.Outcome`), whose note says why
    /// `.notReady` is not a failure.
    typealias RevealOutcome = SemanticMapReveal.Outcome

    /// A reveal asked for before the map could honour it.
    ///
    /// **The same shape as `requestedScope`, and for the same reason.** The caller's copy of the
    /// request does not survive: measured on macOS, the continuation reaches the view, `reveal`
    /// answers `.notReady` because `prepare()` is still uploading 314,616 points, and by the time
    /// prepare finishes the view's `continued` has gone back to nil — so a retry driven from the
    /// caller's value finds nothing to apply. Storing the key HERE makes the retry independent of
    /// whatever happens to the caller's state.
    private(set) var pendingRevealKey: String?


    /// Focuses a region by artifact cluster id (#1051 B-7 — Browse's "See on the semantic map").
    ///
    /// The reveal's twin, with the reveal's `.notReady` deferral — a focus that arrives while
    /// `prepare()` is still uploading 314,616 points is stored and re-applied, never dropped. The
    /// one extra guard is the DIGEST: cluster ids re-mint per artifact generation, and this request
    /// can ride window restoration across an app update that regenerated the artifact, so a focus
    /// whose digest does not match the loaded artifact is refused (`.notFound` — the map opens
    /// unfocused) rather than landing on whatever re-minted cluster now wears the number.
    ///
    /// **A region's place is the map's plane.** On a slice its centre is a coordinate the slice gives
    /// to other documents, so a focus that arrives there (Browse's See on the semantic map, into the
    /// Mac's one map window while it shows a slice) returns the map to its plane first, as Back to the
    /// map does, and then frames the region (the owner's answer of 2026-11-27).
    ///
    /// - Parameters:
    ///   - id: The artifact's cluster id.
    ///   - digest: The provenance digest the id was minted against.
    ///   - reapplyLens: The view's lens, re-applied after a return to the plane, as
    ///     ``clearSlice(yearForVolume:reapplyLens:)`` takes it.
    /// - Returns: What happened — `.notReady` means ask again, exactly as `reveal` documents.
    @discardableResult
    func focusRegion(id: Int, digest: String, reapplyLens: (() -> Void)? = nil) -> RevealOutcome {
        guard index != nil, BundledSemanticMap.index != nil else {
            #if DEBUG
            print("[SemanticMapModel] focusRegion(\(id)) deferred: not ready")
            #endif
            pendingFocusRegion = PendingRegionFocus(id: id, digest: digest)
            return .notReady
        }
        pendingFocusRegion = nil
        guard let focused = SemanticMapReveal.focus(
            regionID: id, digest: digest, artifactDigest: BundledSemanticMap.index?.layoutIdentity,
            clusters: clusters) else {
            #if DEBUG
            print("[SemanticMapModel] focusRegion(\(id)) refused: digest or id did not land")
            #endif
            return .notFound
        }
        #if DEBUG
        print("[SemanticMapModel] focusRegion(\(id)) applied")
        #endif
        // Back to the plane first, and only for a focus that lands: a refused one leaves the slice.
        // The plane's layout reads no year, so none is passed.
        if slice != nil { clearSlice(yearForVolume: { _ in nil }, reapplyLens: reapplyLens) }
        // A successful focus replaces a document card with the region card, exactly as
        // `select(at:)` swaps the two — and a FAILED one must not clear anything.
        selection = nil
        selectedRegion = focused.region
        // L80: as a reveal does, a region's focus takes the place of a set's frame still owed.
        owesScopeFrame = false
        moveCamera(to: focused.camera)
        return .revealed
    }

    /// A region focus asked for before the map could honour it — the `pendingRevealKey`
    /// shape, and for the same measured reason: the caller's copy of the request does not
    /// survive until `prepare()` finishes.
    struct PendingRegionFocus: Equatable {
        let id: Int
        let digest: String
    }

    /// See ``PendingRegionFocus``.
    private(set) var pendingFocusRegion: PendingRegionFocus?



    /// Gathers the selected region as a capture, ready to become a working corpus.
    ///
    /// **Returns the same type the lasso does, on purpose.** A region is a set of documents the map
    /// can already name and count, and the reader has had no way to carry it anywhere — the lasso
    /// could save one and a region could not, which meant tracing a shape by hand around a set the
    /// artifact had already decided. Producing a `LassoResult` means the save path, its naming rule,
    /// its truncation disclosure and its scope provenance are the ones already in use rather than a
    /// second set that could disagree.
    ///
    /// Honours the active scope for the same reason the lasso does: a scoped map shows a region
    /// partly greyed, and a capture that quietly included the grey would not be the set on screen.
    ///
    /// - Returns: The capture, or `nil` when no region is selected or the map is unavailable.
    func regionCapture() -> SemanticMapPicking.LassoResult? {
        guard let region = selectedRegion,
              let map = BundledSemanticMap.vectors,
              let index else { return nil }
        // The kit's capture (`SemanticMapCapture.region`), named for the region itself, so the saved
        // corpus is identifiable in a list months later. The lasso derives its name from whichever
        // regions it happened to cross; here there is exactly one, and it is the thing the reader
        // pointed at.
        return SemanticMapCapture.region(region, map: map, index: index, scopeMask: scope?.flags)
    }


    /// The drawn label within tap range of `point`, if any.
    ///
    /// Tests the **laid-out label position**, not the projected centroid, and the difference is
    /// visible on screen: `SemanticMapLabelLayout` nudges a name into an inset so it stays
    /// readable near an edge, which can move it well off its region's centre. The reader aims at
    /// the word they can see, so that is what this measures against.
    ///
    /// Suppressed in a slice for the reason `labelOverlay` gives: region names are not drawn there,
    /// and a tap must not select something invisible.
    func regionLabel(at point: CGPoint, size: CGSize) -> SemanticMapLabel? {
        guard slice == nil else { return nil }
        return SemanticMapLabelLayout.labels(for: labelledClusters, camera: camera, size: size)
            .first { hypot($0.position.x - point.x, $0.position.y - point.y) <= Self.regionTapRadius }
    }

    /// How near a name a tap counts as hitting it. Matches the document picker's own radius, so a
    /// name and a point are equally easy to hit.
    static let regionTapRadius: CGFloat = 22

    /// Extends the lasso being drawn.
    /// - Parameter point: The latest point, in view points.
    func extendLasso(to point: CGPoint) {
        // Thin the stroke as it is drawn rather than after: a finger produces a point per frame, and
        // the containment test walks every edge for every candidate, so an unthinned path makes the
        // scan several times more expensive for a shape the reader cannot tell apart.
        if let last = lassoPath.last,
           abs(last.x - point.x) < 4, abs(last.y - point.y) < 4 { return }
        lassoPath.append(point)
    }

    /// Closes the lasso and resolves what it enclosed.
    ///
    /// - Parameter size: The view's size in points.
    func finishLasso(size: CGSize) {
        defer { lassoPath = [] }
        guard let map = BundledSemanticMap.vectors, let index, lassoPath.count >= 3 else {
            lassoResult = nil
            return
        }
        let found = SemanticMapPicking.rows(
            inside: lassoPath, positions: positions, camera: camera, size: size,
            limit: SemanticMapPicking.corpusCaptureLimit,
            scopeMask: scope?.flags)
        // The kit resolves what it caught (`SemanticMapCapture.lasso`): the kept keys, named by the
        // regions it caught most of, and — once a scope is active — an empty capture rather than none,
        // since silence over a ring of grey reads as a broken control rather than as an answer.
        lassoResult = SemanticMapCapture.lasso(
            rows: found.rows, total: found.total, isScoped: scope != nil,
            map: map, index: index, clusters: clusters)
    }

    /// Clears the last lasso result.
    func clearLasso() { lassoResult = nil }

    /// A volume's centroid, dequantized into the float vector a pole needs.
    ///
    /// The centroid block stores **volumes in index order first, then subseries**, so a volume's slot
    /// is its position in `index.volumes` — the one place this ordering is relied on, and the reason
    /// it is stated here rather than assumed at the call site.
    ///
    /// - Parameter volumeID: The volume.
    /// - Returns: Its centroid, or `nil` when the artifact does not carry one.
    func centroid(forVolume volumeID: String) -> [Float]? {
        guard let index, let vectors = BundledSemanticVectors.corpusVectors else { return nil }
        return SemanticAxis.centroid(forVolume: volumeID, index: index, corpus: vectors)
    }

    /// Makes the selected document's volume one of the axis's poles.
    ///
    /// - Parameters:
    ///   - volumeID: The volume to use.
    ///   - isPositive: Whether it is the high end.
    ///   - yearForVolume: A volume's coverage midpoint, for the slice's y-axis.
    func setPole(volumeID: String, isPositive: Bool,
                 yearForVolume: @escaping (String) -> Int?,
                 reapplyLens: (() -> Void)? = nil) {
        if isPositive { poles.positive = volumeID } else { poles.negative = volumeID }
        axisNotice = nil
        // The pair's fate is the kit's (`SemanticMapPoles.resolve`), whose note gives the three
        // refusals and why each says what it says. What happens to this model's state is this:
        // a refusal clears the end just set, so the reader's earlier choice survives; a pair completed
        // before the artifact is ready is REMEMBERED, not resolved, with `poles` cleared so the axis
        // card does not sit half-drawn while the load runs — the view re-applies it after `prepare()`,
        // beside its deferred-reveal retry, and the refusals then run with knowable causes.
        switch SemanticMapPoles.resolve(negative: poles.negative, positive: poles.positive,
                                        isReady: index != nil, centroid: centroid(forVolume:)) {
        case .incomplete:
            return
        case .refused(let refusal):
            if isPositive { poles.positive = nil } else { poles.negative = nil }
            axisNotice = refusal.notice
        case .deferred(let negative, let positive):
            requestedPoles = (negative, positive)
            poles = (nil, nil)
        case .axis(let axis):
            setSlice(axis: axis, yearForVolume: yearForVolume, reapplyLens: reapplyLens)
        }
    }

    /// Clears the poles and returns to the map's own plane.
    /// - Parameter yearForVolume: A volume's coverage midpoint.
    func clearSlice(yearForVolume: @escaping (String) -> Int?, reapplyLens: (() -> Void)? = nil) {
        poles = (nil, nil)
        requestedPoles = (nil, nil)
        axisNotice = nil
        setSlice(axis: nil, yearForVolume: yearForVolume, reapplyLens: reapplyLens)
    }

    /// Applies poles remembered from before the artifact was ready, once it is.
    ///
    /// The view calls this after `prepare()`, beside its deferred-reveal retry. Each pole goes
    /// back through ``setPole(volumeID:isPositive:yearForVolume:reapplyLens:)`` so the three
    /// refusals — same volume, no summary, too alike — run now that their causes are knowable,
    /// with their honest notices.
    func applyRequestedPolesIfNeeded(yearForVolume: @escaping (String) -> Int?,
                                     reapplyLens: (() -> Void)? = nil) {
        let (negative, positive) = requestedPoles
        guard negative != nil || positive != nil, index != nil else { return }
        requestedPoles = (nil, nil)
        if let negative {
            setPole(volumeID: negative, isPositive: false,
                    yearForVolume: yearForVolume, reapplyLens: reapplyLens)
        }
        if let positive {
            setPole(volumeID: positive, isPositive: true,
                    yearForVolume: yearForVolume, reapplyLens: reapplyLens)
        }
    }

    /// The axis asked for while the documents' dates are still being read (row L179), or `nil`: the series' dates load when
    /// something first needs them, and a slice puts each document at its own. The map stays as it was until they come.
    private(set) var sliceAwaitingDates: SemanticAxis?

    /// Lays the corpus out along a semantic axis, or returns it to the map's own plane.
    ///
    /// **x is the projection, y is the document's own date** (row L179, the owner's answer 758) — the design's "drive the
    /// x-axis with it while y stays date". The dates are the series maps', which load when first needed, so an axis asked
    /// for before then is laid out once they are read (``sliceAwaitingDates``), and a later choice takes its place. Where
    /// they are refused, a build whose files do not match its map, the height is the middle year each document's volume
    /// covers, as it was before L179, and every sentence says so (``sliceScale``).
    ///
    /// - Parameters:
    ///   - axis: The axis to slice along, or `nil` to restore the map.
    ///   - yearForVolume: A volume's coverage midpoint year, for that fallback.
    ///   - reapplyLens: Colors the points again after a layout, which rewrites their colors.
    func setSlice(axis: SemanticAxis?,
                  yearForVolume: @escaping (String) -> Int?,
                  reapplyLens: (() -> Void)? = nil) {
        sliceAwaitingDates = nil
        guard let axis, index != nil, sliceDates.isPending() else {
            return layOut(axis: axis, yearForVolume: yearForVolume, reapplyLens: reapplyLens)
        }
        sliceAwaitingDates = axis
        Task { [weak self, sliceDates] in
            await sliceDates.read()
            guard let self, sliceAwaitingDates == axis else { return }
            sliceAwaitingDates = nil
            layOut(axis: axis, yearForVolume: yearForVolume, reapplyLens: reapplyLens)
        }
    }

    /// Lays the points out along an axis, by the documents' dates or, without them, the volumes' years; or back on the plane.
    private func layOut(axis: SemanticAxis?, yearForVolume: (String) -> Int?, reapplyLens: (() -> Void)?) {
        slice = axis
        defer { reapplyLens?() }
        // L80: a re-layout frames its own plane, and takes the place of a set's frame still owed.
        owesScopeFrame = false
        guard let renderer, let map = BundledSemanticMap.vectors else { return }
        guard let axis else {
            sliceScale = nil
            // Back to the artifact's own coordinates.
            var points = Self.mapPoints(from: map)
            positions = points.map(\.position)
            placeSelectionInLayout()
            renderer.setPoints(points)
            renderer.setScopeFlags(scope?.flags ?? [])
            renderer.frameAll(extent: Float(map.gridExtent))
            camera = renderer.camera
            points.removeAll()
            findGathering()
            return
        }
        guard let index, let vectors = BundledSemanticVectors.corpusVectors else { return }

        // The layout is the kit's (`SemanticMapSlice.layout`): x the projection of each row's sign
        // bits, scaled to the band the corpus spans, y its own date (L179), and what the axis can't hold in
        // a strip below it.
        let layout = if let dates = sliceDates.days() {
            SemanticMapSlice.layout(along: axis, map: map, corpus: vectors, dates: dates)
        } else {
            SemanticMapSlice.layout(along: axis, map: map, index: index, corpus: vectors, yearForVolume: yearForVolume)
        }
        let points = layout.positions.map {
            SemanticMapRenderer.MapPoint(position: $0, colourIndex: 0, flags: 0)
        }
        sliceScale = layout.scale
        positions = layout.positions
        placeSelectionInLayout()
        renderer.setPoints(points)
        renderer.setScopeFlags(scope?.flags ?? [])
        renderer.frameAll(extent: Float(SemanticAxis.sliceExtent))
        camera = renderer.camera
        findGathering()
    }

    /// Moves the selection's ring to where the layout now drawn puts its document.
    ///
    /// A selection carries its document's grid position, so the marker rings the document rather
    /// than the finger, and that position belongs to the layout it was made on. A slice lays every
    /// row out again and the way back does it once more, so a selection kept across either (the
    /// second pole's document, whose card is open when "…to here" draws the slice) rang the old
    /// layout's coordinates, where another document is drawn. The row names the same document and its
    /// region is by row, so only the position moves.
    private func placeSelectionInLayout() {
        guard let current = selection, positions.indices.contains(current.row) else { return }
        let drawn = positions[current.row]
        selection = SemanticMapPicking.Selection(
            row: current.row, volumeID: current.volumeID, documentID: current.documentID,
            position: SIMD2(Float(drawn.x), Float(drawn.y)), regionName: current.regionName,
            isDownloaded: current.isDownloaded)
    }

    /// The normalised y of the strip below a slice's axis: below every dated year, with a visible gap.
    nonisolated static var sliceGutterY: Float { SemanticMapSlice.gutterY }

    /// Reads the artifact's own placements into renderer points.
    /// - Parameter map: The mapped placements.
    /// - Returns: One point per document, in row order.
    static func mapPoints(from map: SemanticMapVectors) -> [SemanticMapRenderer.MapPoint] {
        var points = [SemanticMapRenderer.MapPoint]()
        points.reserveCapacity(map.documentCount)
        map.withPlacements { base, count in
            for row in 0..<count {
                let offset = row * SemanticMapArtifacts.bytesPerDocument
                points.append(SemanticMapRenderer.MapPoint(
                    position: SIMD2<Int16>(
                        Int16(bitPattern: base.loadUnaligned(
                            fromByteOffset: offset, as: UInt16.self).littleEndian),
                        Int16(bitPattern: base.loadUnaligned(
                            fromByteOffset: offset + 2, as: UInt16.self).littleEndian)),
                    colourIndex: 0, flags: 0))
            }
        }
        return points
    }

    // MARK: - Camera moves (visual-marketing plan §3.2, M-1)

    /// How long a focus takes to travel. **`nil` lands instantly, and that is three things at
    /// once**: the default, so a model built without a view — every test in this suite — keeps the
    /// synchronous contract it asserts; the Reduce Motion path, which is simply today's shipped
    /// behaviour; and the fallback whenever no host has opted in.
    ///
    /// Set by `SemanticMapSpikeView` from the environment. See ``moveCamera(to:)``.
    var cameraTransitDuration: Duration?

    /// The in-flight transit, so a second move cancels the first rather than fighting it.
    private var transitTask: Task<Void, Never>?

    /// Moves the camera to `target`, instantly or over ``cameraTransitDuration``.
    ///
    /// **The mirror is maintained at every step, not just at the ends.** `revealKeepsCamerasInStep`
    /// asserts `model.camera == renderer.camera`, and the plan warned that the obvious shape — set
    /// the target synchronously, then animate toward it — fails that assertion by construction,
    /// because the model's camera becomes the destination while the renderer's is mid-tween. So the
    /// tween drives BOTH through `applyCamera`, which writes the renderer and mirrors it. The
    /// invariant holds mid-flight, which is stronger than what shipped, not weaker.
    ///
    /// **A camera write is at most one frame.** The renderer is paused and draws only the frames it
    /// asks for, one per main-queue turn, and `camera` carries `didSet { setNeedsRedraw() }`, so a
    /// transit is N frame requests and costs nothing when idle. That property is why this is
    /// affordable on a 314,616-point map at all.
    private func moveCamera(to target: SemanticMapCamera) {
        transitTask?.cancel()
        transitTask = nil
        guard let duration = cameraTransitDuration else { return applyCamera(target) }
        let transit = SemanticMapCameraTransit(from: camera, to: target)
        guard transit.isWorthAnimating, renderer != nil else { return applyCamera(target) }

        let steps = max(1, Int(duration / Self.transitFrame))
        transitTask = Task { @MainActor [weak self] in
            for step in 1...steps {
                try? await Task.sleep(for: Self.transitFrame)
                guard !Task.isCancelled, let self else { return }
                self.applyCamera(transit.camera(at: Double(step) / Double(steps)))
            }
        }
    }

    /// One frame of a transit — 60 Hz, so a 0.6 s move is ~36 frame requests.
    private static let transitFrame: Duration = .milliseconds(16)

    /// Writes the camera to the renderer and mirrors it, in that order.
    ///
    /// The RENDERER first, then the mirror — the order `pan` and `zoom` use. Writing the mirror
    /// alone moves the labels and the marker while the points stay put.
    private func applyCamera(_ target: SemanticMapCamera) {
        renderer?.focus(on: target.centre, halfExtent: target.halfExtent)
        if let renderer { camera = renderer.camera }
    }

    /// Stops any transit in flight.
    ///
    /// Every other camera write calls this first. The plan named the race as a reveal arriving
    /// before `applyScope`; **that premise is false of the shipped code** — `setScope` rebuilds the
    /// scope mask and drops the selection, and never touches the camera. The real race is with the
    /// writes that DO move it: `frameAll`, a pan and a zoom. A tween still running through a
    /// reader's own gesture would drag the map out from under their finger. (L80: a set's frame,
    /// owed by its choice and paid when its documents arrive, is a move of its own through
    /// ``moveCamera(to:)``, and these three take its place when they come first.)
    private func cancelTransit() {
        transitTask?.cancel()
        transitTask = nil
    }

    /// Pans the camera by a gesture translation in points.
    /// - Parameter translation: The delta since the last change.
    func pan(by translation: CGSize) {
        guard let renderer else { return }
        cancelTransit()
        owesScopeFrame = false
        renderer.pan(by: translation)
        camera = renderer.camera
    }

    /// Zooms about the centre.
    /// - Parameter factor: >1 magnifies.
    func zoom(by factor: Float) {
        guard let renderer else { return }
        cancelTransit()
        owesScopeFrame = false
        renderer.zoom(by: factor)
        camera = renderer.camera
    }

    /// Frames the whole layout — ⌘0's action, and the way back from any lost zoom.
    ///
    /// The extent depends on which layout is on screen: the map's own grid, or a slice's synthetic
    /// plane. Framing the wrong one leaves the reader staring at a corner of nothing.
    func frameAll() {
        guard let renderer else { return }
        cancelTransit()
        owesScopeFrame = false
        renderer.frameAll(extent: layoutExtent)
        camera = renderer.camera
    }

    /// The half-extent of the layout drawn, at which ``frameAll()`` frames it: the map's own grid, or
    /// a slice's synthetic plane.
    private var layoutExtent: Float {
        slice == nil
            ? Float(BundledSemanticMap.vectors?.gridExtent ?? SemanticAxis.sliceExtent)
            : Float(SemanticAxis.sliceExtent)
    }

    // MARK: - A set's frame (row L80, decision 376)

    /// Whether the scope's documents are owed a frame: set when the reader chooses one of their own sets
    /// (``requestScopeFrame()``), and paid when its documents are on the loaded map.
    ///
    /// **Owed rather than made at once, because the documents can come after the choice.** A saved
    /// search scopes the map to nothing while it runs, and a set chosen while the map loads waits for
    /// ``prepare(lens:eraForVolume:isDownloaded:provenanceForVolume:)``: a frame made at the choice
    /// would frame nothing, and a frame made whenever the documents came would take the camera from a
    /// reader who had moved it while they waited. So the frame waits for the documents, and anything
    /// that moves the camera first takes its place: a pan, a zoom, *Fit the Map*, a reveal, a
    /// region's focus or a slice's layout; so does a scope of volumes, which never moves it. A set none
    /// of whose documents has a place on the map leaves the camera where it is, and its frame owed
    /// until one of those comes.
    private(set) var owesScopeFrame = false

    /// Frames the scope's documents (row L80): now, if they are on the map, or as soon as they are.
    ///
    /// The frame is the kit's (`SemanticMapFraming`): every document of the set in view, in a window of
    /// any shape, no closer than a reveal and no wider than the whole map. Called after the set's scope
    /// is applied (``setScope(documentKeys:)``), so that what it frames is the set's.
    func requestScopeFrame() {
        owesScopeFrame = true
        payOwedScopeFrame()
    }

    /// Moves the camera to frame the scope's documents in the layout drawn, the plane or a slice, when
    /// a frame is owed and they have a place there.
    private func payOwedScopeFrame() {
        guard owesScopeFrame, isLoaded, let flags = readersScope?.flags,
              let framed = SemanticMapFraming.camera(positions: positions, scopeFlags: flags,
                                                     wholeExtent: layoutExtent) else { return }
        owesScopeFrame = false
        moveCamera(to: framed)
    }

    /// Recolours the map for a lens.
    ///
    /// - Parameters:
    ///   - lens: The lens to colour by.
    ///   - eraForVolume: A volume's coverage era.
    ///   - isDownloaded: Whether a volume is on this device, which the Downloaded lens colors by.
    ///   - provenanceForVolume: The archival category most of a volume's source notes name.
    func apply(
        lens: SemanticMapLens,
        eraForVolume: (String) -> CoverageEra?,
        isDownloaded: (String) -> Bool,
        provenanceForVolume: (String) -> SourceProvenanceCategory? = { _ in nil }
    ) {
        guard let renderer, let map = BundledSemanticMap.vectors, let index else { return }
        let colours = SemanticMapColouring.indices(
            for: lens, map: map, index: index,
            eraForVolume: eraForVolume, isDownloaded: isDownloaded,
            provenanceForVolume: provenanceForVolume)
        let recolour = {
            renderer.setPalette(SemanticMapColouring.palette(for: lens))
            renderer.setColourIndices(colours)
        }
        let shown = shownKind
        appliedLens = lens
        // The views beside the map take the lens at once; only the map's own points dip.
        colourIndices = colours
        colourGeneration += 1
        // L217: under a kind's own lens its documents can have changed, as when a volume has been downloaded. Where they haven't, what is
        // selected stays.
        if shownKind != shown || (shown != nil && narrowedScope() != scope) { applyScope() } else { countKinds() }
        guard let duration = lensDipDuration else { return recolour() }
        dip(over: duration, at: recolour)
    }

    // MARK: - Lens dip (visual-marketing plan §3.2, M-3)

    /// How long a lens swap dips, or `nil` to swap instantly.
    ///
    /// Same shape and same three reasons as ``cameraTransitDuration``: the default keeps every
    /// existing test's synchronous contract, it is the Reduce Motion path, and it is the fallback
    /// when no host opts in.
    var lensDipDuration: Duration?

    /// The in-flight dip.
    private var dipTask: Task<Void, Never>?

    /// Fades the point layer down, recolours at the bottom, and fades back up.
    ///
    /// **A dip, not a cross-dissolve, and that is forced by the artifact.** `colourIndex` means a
    /// different thing under each lens — region id here, era there — so interpolating between two
    /// palettes produces colours that belong to neither, and a true dissolve needs two draws of
    /// 314,616 points. Fading through the floor is the honest form: it says *the colouring is
    /// changing* without asserting an intermediate colouring that means nothing.
    ///
    /// The swap happens at the BOTTOM of the dip, so the reader never sees the two colourings at
    /// once. `setColourIndices` leaves the flags byte untouched, so a dip composes correctly with a
    /// live scope — the ghosted out-of-scope points stay ghosted throughout.
    private func dip(over duration: Duration, at recolour: @escaping () -> Void) {
        dipTask?.cancel()
        guard let renderer else { return recolour() }
        let half = duration / 2
        let steps = max(1, Int(half / Self.transitFrame))
        dipTask = Task { @MainActor [weak self] in
            for step in 1...steps {
                try? await Task.sleep(for: Self.transitFrame)
                guard !Task.isCancelled, self != nil else { return }
                renderer.layerAlpha = Self.dipFloor
                    + (1 - Self.dipFloor) * Float(1 - Double(step) / Double(steps))
            }
            guard !Task.isCancelled else { renderer.layerAlpha = 1; return }
            recolour()
            for step in 1...steps {
                try? await Task.sleep(for: Self.transitFrame)
                guard !Task.isCancelled, self != nil else { renderer.layerAlpha = 1; return }
                renderer.layerAlpha = Self.dipFloor
                    + (1 - Self.dipFloor) * Float(Double(step) / Double(steps))
            }
            renderer.layerAlpha = 1
        }
    }

    /// How far down the dip goes. Not to zero: a map that blanks entirely reads as a failure, and
    /// the point field's shape is the thing that reassures the reader nothing else moved.
    static let dipFloor: Float = 0.25

    /// Turns an unavailability into a sentence a reader can act on.
    /// - Parameter reason: Why the map is unavailable.
    /// - Returns: The message.
    static func describe(_ reason: SemanticUnavailable) -> String {
        switch reason {
        case .pending:
            return String(localized: "semanticMap.pending", defaultValue: "Loading the map…")
        default:
            // Whichever way the bundled files can't be read, what a reader can do is the same (row L176).
            return SemanticMapCopy.unreadable
        }
    }
}

/// The corpus as a map of its own vocabulary.
///
/// Draws the bundled Tier-0 artifact — 314,616 documents placed by the layout stage, coloured by a
/// lens the reader picks, with tap-to-open, lasso capture and axis slices over it.
///
/// It is the body of `SemanticAnalyticsView`, which is where it ended up after starting as a
/// `#if DEBUG` row in Settings ▸ Data & Recovery. The name still says "spike" because that is what
/// it was; the type is what it grew into.
///
/// Version history:
///   1.0 — V-4a: initial spike
///   1.1 — V-4: reads the bundled artifact; renderer ownership moved to `SemanticMapModel` after
///         the map failed to appear at all
///   1.2 — #1274: `onNavigateAway`, forwarded to the scope bar so its Topic-index door closes the
///         sheet this map is presented in
///   1.3 — 2026-11-24: FRUS Explorer Light's S28a — the rules among its statics are FRUSCoreKit's, which
///         they forward to: the slice's caveat and ticks (`SemanticMapSlice`), a volume's year and its
///         plurality provenance (`SemanticMapVolumes`), the scope's summary
///         (`SemanticMapColouring.scopeSummary(documents:volumes:ofVolumes:)`), a continuation's settling
///         (`SemanticMapReveal`), and a capture's name and source description (`SemanticMapCapture`)
///   1.4 — 2026-11-27: row L32 of the plan of record from 2026-11-25 (#2010, #1986) — the regions list's
///         row is the model's (`SemanticMapModel.selectRegionFromList(_:size:isReadable:)`), which opens a
///         region's card on a slice rather than hit-testing it; the slice's ticks are the kit's for its
///         scale (`tickYears(for:)`), none without a dated volume; its two region focuses pass the lens,
///         which a return to the plane re-applies
///   1.5 — 2026-12-01: row L79 (decision 371) — the card's *Show Cluster in Browse*, and the series
///         views' cards' doors (`seriesCardActions`): a document opened as the card opens one,
///         Analytics' Chronology around a day, a document's cross-reference graph; `onHandOff`
///         carries a door's hand-off out of an iPad sheet or window
///   1.6 — 2026-12-01: row L80 (decision 376) — choosing one of the reader's own sets frames its
///         documents on the map and on the series' cross-reference graph (`requestSetFrame()`); a
///         continuation frames its set after its axis and before its reveal; and, in DEBUG, the
///         camera's place under the frame counter, which the UI test reads
///   1.7 — 2026-12-01: row L81 (decision 383) — a figure of the map or the graph says when it draws a
///         small scope's documents as markers (`SemanticMapMarkers.figureCaveat`); and, in DEBUG, how
///         many the map marks, under the camera's place
///   1.8 — 2026-12-03: row L93 (the owner's answers 145 and 146) — the window is *Series Maps*, with a header
///         for the map it shows (`SeriesMapsHeader`), its map named *Language*, and its lasso shown on Language
///         alone; a document opens in the reader under its heading, read from the index (`openInReader`, the
///         sitting's D1); the graph's names come apart, topic and tag (A3), and its figure names the ranks it draws
///         (A2)
///   1.9 — 2026-12-04: row L100 (the owner's answers 178 and 179) — the timeline and the cross-references on every
///         device, an iPhone and an iPad window at a compact width included, where decision 368 kept them to an iPad
///         at a regular width and the Mac; at a compact width the picker is a menu that names the map shown
///         (`seriesViewPicker`), a series view's card stands under the view in the controls' place
///         (`compactSeriesCard`), taking its height before the view upright (`controlsLead`), and on a
///         phone a document card's cross-reference graph opens in a sheet over the map, where `openWindow` opened
///         nothing
///   1.10 — 2026-12-05: row L110 (#2086) — the region list's header says its counts through `CountCopy`, and on a
///         slice what left to right and up and down are, where it said *Position shows similarity, not time* there too
///         (`spokenSummary(regions:covered:between:slice:)`)
///   1.11 — 2026-12-07: row Copy-3 (D1, the owner's answer 284) — the three maps' figures print a short plate: the
///         series maps' with the lens's fragment in their facts line (`SemanticMapLens.plateColoring`), and a figure
///         that draws markers says so on its plate as well as in its CSV
///   1.12 — 2026-12-08: row Copy-4 (the owner's answer 308) — a figure that draws markers says so on its plate in
///         sentences of its own (`SemanticMapMarkers.plateSentence`), and keeps the longer caveat in its method
///   1.13 — 2026-12-13: row L126 (#2213, the owner's answer 567) — a figure of the map or the graph gives its
///         statement the documents in its view (`SemanticMapExport.FigureFrame`), so a figure of a part says so, and
///         it explains a small scope's markers only where it shows one
///   1.14 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.15 — 2026-12-18: row L147 (#2272, the owner's answers 674 and 676) — the window turns to the map a reader
///         chose from a document's On the Map menu (`takeChosenMap(arriving:)`), and the map's cards scroll in the
///         map's room where it is shorter than they are (`cardsInTheMapsRoom`): a document's card made the window
///         taller than an iPhone's sheet, and Meaning's header rose under the bar
///   1.16 — 2026-12-21 (row L169, the owner's answer 728): a mark that follows a quotation goes inside its closing
///         quotation mark, and none is added to a saved region's name that ends in a mark of its own; the
///         cross-references' method says its markers are on the graph
///   1.17 — L173 (the owner's answer 799): the graph's sheet says that the index would not open
///   1.18 — 2026-12-23 (row L176, the owner's answer 831): the map's own sentences are `SemanticMapCopy`'s; *Nearest in
///         meaning* says why it's empty and looks again when a file it waits for comes (`SemanticMapNearest`); a slice names
///         its volumes as the reader does; the Downloaded lens asks whether a volume can be opened; and upright on an
///         iPhone the controls take their height before the map (`controlsLead`)
///   1.19 — 2026-12-25 (row L179, the owner's answers 757 and 758): *Dates*, beside *Administration* and *Your Research*,
///         scopes the three maps to a range of dates (`SemanticMapDatesPicker`, `applyDates(_:)`); and a slice says that up
///         and down is each document's own date, with a label on the strip that holds the documents of before 1860
///   1.20 — 2026-12-25 (R14): the lines that say what a scope or a lasso holds answer Increase Contrast (`StatusLineStyle`)
///   1.21 — 2026-12-25 (R14, the owner's answer 901): at an accessibility text size the controls scroll in half the page at most
///         (`controlsInTheirRoom`), and the lens's name and choice and the key's names are whole
///   1.22 — 2026-12-28 (row L189, #2380, #2392 and #2393; the owner's answers 967 and 968): what stands under a map is one
///         line wherever it would leave the map less than a third of the page (`SeriesMapsRoom`), and opens in a sheet; on an
///         iPhone a slice's way back is under it (`axisLine`), and the bar's picker is a menu with a label of its own
///         (`seriesViewMenu`); a button moves in on most of a scope's documents (`SemanticMapZoomButton`); and a slice's
///         years are a view that a saved picture draws too (`SemanticMapSliceYears`)
///   1.23 — 2026-12-31 (row L217, the owner's answer 1126): one kind of volume shown alone, from a menu beside *Color by*
///         (`SemanticMapKindMenu`), with the kind in the key's place (`kindKey(_:inSheet:)`). It narrows the model's scope, which all that
///         is drawn, saved and exported goes by; the scope's own lines read `readersScope`
struct SemanticMapSpikeView: View {

    /// Hands the model the motion contract — one place, both effects.
    ///
    /// Under Reduce Motion both become `nil`, which is not a special path but the behaviour that
    /// shipped for this surface's whole life: the camera lands, the lens swaps. Nothing is removed
    /// from what the reader can see or do; only the journey between two identical states goes.
    /// L80: the series graph's camera takes the same transit, for a set's frame.
    private func applyMotionContract() {
        model.cameraTransitDuration = reduceMotion ? nil : Self.cameraTransit
        seriesModel.cameraTransitDuration = reduceMotion ? nil : Self.cameraTransit
        model.lensDipDuration = reduceMotion
            ? nil
            : .milliseconds(Int(FRUSTheme.semanticLensDipDuration * 1000))
    }

    /// How long a region focus takes to travel, when motion is allowed.
    ///
    /// Long enough to read as a move rather than a cut, short enough that a reader who pressed
    /// "See on the semantic map" is not waiting for the map. Not `cloudTransformDuration`: that
    /// constant means "this surface is changing what it is showing you", and a camera transit
    /// changes nothing about what is shown — the same documents, from a nearer position.
    static let cameraTransit: Duration = .milliseconds(600)

    /// The app state, for the volume metadata every lens except `cluster` is computed from.
    let appState: AppState

    /// A continued map's scope and lens (UI review F-28), applied once when the artifact is ready.
    ///
    /// Nil for a map the reader opened here. **Scope and lens only** — see
    /// `AppActivityTypes.semanticMap` for why the slice poles are not carried.
    var continued: SemanticMapRequest?

    /// Invoked just before the scope bar's Topic-index door navigates away, so a host presented as
    /// a SHEET closes first (#1274). `nil` in a window, where nothing must close.
    ///
    /// Threaded from `SemanticAnalyticsView`, which is the presentation; this view never reads
    /// `\.dismiss` itself, because on macOS the same chain is a window.
    var onNavigateAway: (() -> Void)? = nil

    /// Hands a door's hand-off out of the map on iOS (row L79): *Show Cluster in Browse* and the day
    /// card's *Open in Chronology*. The host addresses the hand-off to the window Browse is in, closes
    /// a sheet before it (#1274) or a window after it (#1368), and shows Browse; the closure it is
    /// given makes the hand-off to the scene it names. Threaded from `SemanticAnalyticsView`, which
    /// owns the presentation, as ``onNavigateAway`` is. Unused on macOS, where each door fronts its
    /// own window.
    var onHandOff: ((@escaping (SceneID?) -> Void) -> Void)? = nil

    @State private var model = SemanticMapModel()
    @State private var lens: SemanticMapLens = .cluster
    @State private var zoom: Double = 1.0
    @State private var pan = CGSize.zero
    @State private var pointSize: Double = 2.0
    /// The series' chronology and cross-reference graph, beside the map (L76).
    @State private var seriesModel = SeriesViewsModel()
    /// Which of the map, the chronology and the graph the window shows (L76).
    @State private var shownView: SeriesViewsModel.Kind = .map
    /// The surface's size, which picking needs and a gesture does not carry.
    @State private var surfaceSize = CGSize.zero
    /// Whether a drag draws a lasso instead of panning.
    @State private var isLassoing = false
    // MARK: - The motion contract (visual-marketing plan §3.2, M-2)
    //
    // Until this, a grep across `FRUSExplorer/Semantic/` returned ZERO references to either of
    // these, while eight other files read them. **The contract, in the words the drift canvas
    // already uses: pin the VALUE, not the schedule; simplify the transition, never remove it.**
    //
    // For this surface that resolves unusually cheaply, because the map is `isPaused = true` and
    // has no ambient motion to slow down. Its only motion is the camera transit M-1 adds, and the
    // Reduce Motion path is therefore the behaviour that shipped for the map's whole life: the
    // camera lands instantly. The destination, the labels and the selection are identical either
    // way — only the journey is removed, which is exactly "simplify the transition" for a
    // transition whose simplest form is arrival.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // **Reduce Transparency: no change, and the reason is worth stating rather than implying.**
    // The setting asks for opaque substitutes where a blur or a translucency would otherwise let
    // background through. This map has neither: it is a full-bleed opaque field cleared to a solid
    // colour, and its points' alpha is a DATA channel — the ghosting that marks a document as
    // outside the current scope. Raising those to opacity would not reduce transparency, it would
    // delete the scope's only visual encoding and assert that every document is in scope. So the
    // honest response is to leave it alone, and to say so where the next reader looks.
    //
    // `accessibilityDifferentiateWithoutColor` is a REAL gap here and is deliberately not closed in
    // this change: the cluster lens is an even hue sweep and the provenance lens an eleven-hue legend,
    // so colour is load-bearing on a surface where `WordCloudView` honours the setting on far less.
    // Closing it needs a second channel (shape, or a labelled sub-selection), which is a design
    // question and not a contract to state. Recorded in the plan rather than half-answered here.
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// Whether the window is short, as an iPhone held sideways is: there a series card keeps the share of the height a
    /// stack gives it, so the view keeps the few points it has (row L100, `controlsLead`).
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif
    /// Which action card compact width shows, when more than one has content.
    ///
    /// **One at a time on a phone** (UI review P-13): the axis, selection and lasso cards stack at
    /// ~85% of a 390-pt screen, and in the exact state of active use — an axis set, a document
    /// selected, a lasso drawn — the three together covered effectively the whole canvas, including
    /// the lassoed area itself. The newest interaction claims the slot; the pills name the others.
    @State private var activeCompactCard: CompactCard? = nil

    /// The action cards a compact layout can single out.
    enum CompactCard: String, CaseIterable, Identifiable {
        case axis, region, selection, lasso
        var id: String { rawValue }
    }
    /// What was saved, so the card can say so instead of leaving the reader guessing.
    @State private var savedCorpusName: String?
    /// The corpus a region save produced, so the card can confirm it by name.
    @State private var savedRegionCorpusName: String?
    /// A region capture that hit the cap, so the card can say what it is a fraction of.
    @State private var regionCaptureTruncation: SemanticMapPicking.LassoResult?
    /// The volumes the map is scoped to, or `nil` for the whole series.
    ///
    /// An array rather than a set because that is `AnalyticsScopeBar`'s binding type, and the whole
    /// point of this control is that it is the same one Archival Analytics and the word cloud use.
    @State private var scopeVolumeIds: [String]?

    /// Holds the pending export file and any failure (UI review M-20 / F-28). The same box every
    /// Series dashboard uses, so the map's CSV is delivered exactly as theirs are — `NSSavePanel`
    /// on macOS, a temp file plus `ShareLink` on iOS — without this view knowing which.
    @State private var exportBox = SeriesExportBox()
    /// Whether a Handoff continuation has already been applied to this map (UI review F-28).
    /// The continuation already applied, so a re-render does not re-apply it and a genuinely new
    /// one is not ignored.
    ///
    /// **Was a `Bool`, which was wrong on macOS.** That window is a valueless singleton, so a second
    /// "On the Map" from another document hands the same live view a new request — and a flag that
    /// only remembers *that* something was applied refuses it. Remembering *what* was applied keeps
    /// the original guarantee (a rebuild with an unchanged request must not fight the reader's own
    /// scope changes) and fixes the second reveal.
    @State private var appliedContinuation: SemanticMapRequest?
    /// A document the reader asked to see that the map cannot place, or `nil`.
    ///
    /// **Was a `Bool` that nothing rendered.** #941's commit claimed a failed reveal "is reported,
    /// rather than leaving the reader looking at an unmoved map"; it was assigned and never read, so
    /// the reader got exactly the unmoved map that commit said they would not. Holding the key
    /// rather than a flag also lets the notice say which volume, which is the part that tells a
    /// reader this is about their document and not about the map being broken.
    @State private var revealFailedKey: String?
    /// The nearest documents to the current selection, once computed.
    @State private var neighbours: [GeneratedCandidate] = []
    /// Why the list has nothing in it, once a look has said so (row L176).
    @State private var neighboursAbsence: SemanticMapNearest.Absence?
    /// Whether a look for the current selection has finished, so one cut short is made again.
    @State private var neighboursAnswered = false
    /// The volumes whose match file the last look left on its way.
    @State private var neighboursAwaited: Set<String> = []
    /// Set while the neighbour query runs, so the card can say it is working.
    @State private var neighboursLoading = false
    /// The selection the current `neighbours` describe, so a stale list is never shown
    /// against a newly tapped document.
    @State private var neighboursAnchor: Int?
    /// What to call the active scope, in the reader's terms.
    @State private var scopeLabel: String?
    /// The reader's own set the map is scoped to (L77, #2120): a tag, a collection, a working corpus or a saved search,
    /// by its record's kind and id; `nil` for a scope of volumes, or none. Its request carries this, never its documents.
    @State private var scopeRecord: SemanticMapScopeRecord?
    /// The administration whose term the map is scoped to (row L97, #2157), by its profile's id, or `nil` for any other
    /// scope. The chip names its president (`scopeLabel`) and `scopeVolumeIds` holds its volumes on the map, which a
    /// request carries beside the id for a build that reads no term; the mask is the term's, by its documents' dates
    /// (`SemanticMapModel.setScope(term:volumes:)`).
    @State private var scopeAdministrationID: String?
    /// The range of dates the map is scoped to (row L179, the owner's answer 757), or `nil` for any other scope. The chip names
    /// it (`scopeLabel`), and a request carries it.
    @State private var scopeDateRange: SemanticMapDateRange?
    /// Whether *Dates* is open: its popover, or its sheet on an iPhone. Kept here and presented from the row that holds the
    /// button, because the button itself is drawn again when the row takes another of its layouts, as it can when the
    /// chip's name changes with the range, and a popover hung on it would close under the reader's hand.
    @State private var showsDates = false
    /// Where *Dates* stands in that row, which its popover points at.
    @State private var datesButtonFrame = CGRect.zero
    /// The scope control's width, and the height of the line under the row, as they stood when *Dates* opened in a popover:
    /// they keep them until it closes (`holdsStill`).
    @State private var scopeBarWidth = CGFloat.zero
    /// The line's height, or 0 with no line.
    @State private var scopeLineHeight = CGFloat.zero
    /// The width of the label over a slice's strip, by which it's kept clear of the axis card and the map's edge (row L179).
    @State private var stripLabelWidth: CGFloat = 130
    /// A request that names dates, waiting for the series' dates to be read before it is applied (row L179).
    @State private var continuationAwaitingDates: SemanticMapRequest?
    /// What that set came to when it was read, which the caption and the exports say; `nil` while a search reads it.
    @State private var scopeReading: SemanticMapScopeReading?
    /// A set whose search is running, which the body's `.task(id:)` waits on.
    @State private var pendingSetSearch: PendingSetSearch?
    @Environment(\.modelContext) private var modelContext
    #if os(iOS)
    /// The document to push, when the reader opens one.
    @State private var openedDocument: DocumentBrowserEntry?
    /// Whether a door opens a window of its own: an iPad with windows, never a phone, the iPhone Duo included
    /// (`AuxWindowGate`). Row L100: a series card's *Cross-Reference Graph* opened a window on every device, and on a
    /// phone `openWindow` opens nothing.
    @AuxWindowGate private var opensAuxWindows
    /// The document whose cross-reference graph the sheet over the map shows, on a phone (row L100), as the reader's
    /// rail shows one there.
    @State private var graphSheetEntry: DocumentBrowserEntry?
    /// That sheet's height: the whole screen at first, as the reader opens its graph (Session 161), and half on a drag.
    @State private var graphSheetDetent: PresentationDetent = .large
    /// The scene this map renders in, which the graph's sheet is given, since a sheet does not reliably inherit it.
    @Environment(\.sceneID) private var sceneID
    #endif
    /// Opens windows: the Mac's document and tool windows, and on both platforms a document's
    /// cross-reference graph (`GraphWindowRequest`, row L79).
    @Environment(\.openWindow) private var openWindow

    /// The reader's text size, at whose accessibility sizes the controls scroll (`controlsInTheirRoom`).
    @Environment(\.dynamicTypeSize) private var textSize
    /// A row of the key at that size, and the least width of a name in it.
    @ScaledMetric(relativeTo: .caption2) private var keyRow: CGFloat = 22
    @ScaledMetric(relativeTo: .caption2) private var keyName: CGFloat = 132
    /// A line of the controls' text at that size, by which the page tells whether they leave the map its share
    /// (`SeriesMapsRoom.foldsControls(at:in:line:with:)`).
    @ScaledMetric(relativeTo: .caption) private var controlsTextLine: CGFloat = 16
    /// The page's size, and the controls' own height, and a series card's.
    @State private var page = CGSize.zero
    @State private var controlsHeight: CGFloat = 0
    @State private var seriesCardHeight: CGFloat = 0
    /// Whether the sheet that holds what is folded away under a map is open (row L189).
    @State private var showsControls = false
    /// Whether the reader has sets of their own, whose menu can add a row to the controls (`additions`). The menu says so, where
    /// it is drawn: its queries are its own, so that they don't draw the page again.
    @State private var hasReaderSets = false

    var body: some View {
        VStack(spacing: 0) {
            // L93 (the owner's answer 146): a header for the map shown, its title and the line saying what it is drawn
            // from, where one header for the window said of all three that it placed documents "by an AI model's
            // scoring … not by citations", which the Cross-References view is.
            SeriesMapsHeader(kind: shownView, page: page, additions: additions)
            // The surface is ALWAYS present, and an unavailability is drawn OVER it rather than
            // replacing it. Not because a swap would destroy the renderer — it would not, the model
            // owns it — but because a transient or premature unavailable state would otherwise tear
            // down the drawable and rebuild it, which is exactly the churn the old shape produced.
            // The card is a SIBLING of the gestured surface, not an overlay on it — and that is a
            // fix, not a preference. As an overlay it sat inside the view the tap/drag gestures are
            // attached to, so the surface's `SpatialTapGesture` swallowed the Open button: the
            // button highlighted and nothing opened. A sibling in the ZStack gets its own hits.
            // L76: the series' chronology and its cross-reference graph take the map's place, under its scope and lens,
            // when the reader picks one, on every device since L100; the controls below serve the three.
            if showsSeriesView {
                seriesArea
            } else {
            ZStack(alignment: .bottomLeading) {
                SemanticMapSurface(model: model)
                    .overlay { labelOverlay }
                    .overlay { sliceScaleOverlay }
                    .overlay { lassoOverlay }
                    .overlay { selectionMarker }
                    // UI review F-30. Placed HERE — over the drawn layers, but *before*
                    // `unavailableOverlay` below — and the order is load-bearing:
                    // `.accessibilityRepresentation` replaces the subtree it wraps, so attaching
                    // it further down would swallow the "Map unavailable" message and leave a
                    // VoiceOver reader with an empty region list and no announcement of the
                    // failure, while a sighted reader saw the explanation. Ungated, so the fix
                    // lands on macOS too — the review filed this iPad-only, but the same view is
                    // the Mac window and iOS is if anything the worse platform, having no
                    // non-gesture camera control at all.
                    .accessibilityRepresentation { mapAccessibilityList }
                    #if DEBUG
                    // Developer instrumentation, and now DEBUG-gated because this surface ships.
                    // "314483 documents · 0.05 ms mean · 18,849 fps equivalent" is the language of a
                    // rendering spike, not of an analytics window, and it was only ever acceptable
                    // because no user could reach the screen. The numbers are still worth having —
                    // the frame counter is what distinguishes a live surface from a dead one — so
                    // they stay for developers rather than being deleted.
                    .overlay(alignment: .topLeading) { StatsOverlay(model: model) }
                    .overlay { surfaceReadout }
                    #endif
                    .overlay { unavailableOverlay }
                    // Before the drag gesture, so a tap is a tap and a drag is still a pan.
                    .gesture(
                        SpatialTapGesture()
                            .onEnded { value in
                                model.select(at: value.location, size: surfaceSize,
                                             isReadable: isReadable)
                            })
                    .onGeometryChange(for: CGSize.self) { $0.size } action: { surfaceSize = $0 }
                    .gesture(
                        DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                if isLassoing {
                                    model.extendLasso(to: value.location)
                                } else {
                                    model.pan(by: CGSize(
                                        width: value.translation.width - pan.width,
                                        height: value.translation.height - pan.height))
                                    pan = value.translation
                                }
                            }
                            .onEnded { _ in
                                if isLassoing {
                                    savedCorpusName = nil
                                    model.finishLasso(size: surfaceSize)
                                } else {
                                    pan = .zero
                                }
                            })
                    .gesture(
                        MagnifyGesture()
                            .onChanged { value in
                                model.zoom(by: Float(value.magnification / zoom))
                                zoom = value.magnification
                            }
                            .onEnded { _ in zoom = 1.0 })
                // Siblings, not overlays, for the reason the Open button taught: an overlay of the
                // gestured surface has its buttons swallowed by that surface's gestures.
                //
                // **Stacked rather than layered.** All three are bottom-leading in this ZStack, so as
                // bare siblings a lasso result drew exactly on top of a selection card — hiding Open
                // Document and the pole buttons behind a card that looked like the only thing there.
                cardsInTheMapsRoom
                revealFailureNotice
                SemanticMapZoomButton(model: model)
            }
            if axisStandsUnderTheMap { axisLine }
            if !foldsControls { provenanceCaveat }
            }
            // The controls' height first, or the card's in their place, and the view's after it (`controlsLead`): offered
            // a share as the view is, a card was cut short, half a row of its list and a line of its headline on an
            // iPhone SE, and so was the line that says what a president's term holds.
            controlsArea.layoutPriority(controlsLead ? 1 : 0)
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { page = $0 }
        // Matches the window, the menu item and the toolbar row. It used to say "Semantic Map",
        // which titled the macOS window differently from every door that opens it. L93 (the owner's
        // answer 146): *Series Maps*, the window of the series' three maps, where *Semantic Analytics*
        // named the one map of them a model draws.
        //
        // macOS only, as all three sibling analytics views do (#219): there the title IS the window
        // title, while in the iOS sheet a large title spends a band of vertical space that the map
        // wants — and the sheet already carries the map's name in its header. VoiceOver
        // gets the name either way.
        #if os(macOS)
        .navigationTitle(Self.windowName)
        #else
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Self.windowName)
        #endif
        // In the toolbar rather than beside the point-size slider, and that is a fix: the controls
        // row sits at the bottom of the screen where the iCloud status banner overlaid it until
        // #1565, so the toggle was drawn but could not be tapped — the drag kept panning. A mode
        // switch has to be reachable whatever transient chrome the app is showing.
        .toolbar {
            // L76: which of the three the window shows (decision 367), on every device since L100 (the owner's answers
            // 178 and 179, where decision 368 kept the iPhone and a narrow iPad to the map alone). At a compact width
            // the three segments do not fit the bar beside Export and Done, so they fold to a menu, which names the map
            // shown as its label, as Archival Analytics' modes fold (UI review P-8). `pickerStyle` takes a concrete
            // type, hence a branch over two items and one picker, which keeps the two from drifting.
            if isCompactWidth {
                ToolbarItem(placement: .principal) { seriesViewMenu }
            } else {
                ToolbarItem(placement: .principal) {
                    seriesViewPicker
                        .pickerStyle(.segmented)
                        .fixedSize()
                        .accessibilityIdentifier(Self.seriesViewPickerIdentifier)
                }
            }
            #if os(macOS)
            // ⌘+/⌘−/⌘0 with clickable buttons (MR-12): the keyboard equivalents a Mac window is
            // expected to carry, and — being buttons — a zoom a mouse can reach without any
            // gesture. They drive the same camera as pinch and scroll: the graph's while it is shown (L76).
            ToolbarItemGroup {
                Button {
                    if showsSeriesGraph { seriesModel.zoom(by: 1.4) } else { model.zoom(by: 1.4) }
                } label: {
                    Label(String(localized: "semanticMap.zoomIn", defaultValue: "Zoom In"),
                          systemImage: "plus.magnifyingglass")
                }
                // The chronology has no camera (L76).
                .disabled(showsSeriesView && !showsSeriesGraph)
                .keyboardShortcut("+", modifiers: .command)
                Button {
                    if showsSeriesGraph { seriesModel.zoom(by: 1 / 1.4) } else { model.zoom(by: 1 / 1.4) }
                } label: {
                    Label(String(localized: "semanticMap.zoomOut", defaultValue: "Zoom Out"),
                          systemImage: "minus.magnifyingglass")
                }
                // The chronology has no camera (L76).
                .disabled(showsSeriesView && !showsSeriesGraph)
                .keyboardShortcut("-", modifiers: .command)
                Button {
                    if showsSeriesGraph { seriesModel.frameAll() } else { model.frameAll() }
                } label: {
                    Label(String(localized: "semanticMap.zoomFit", defaultValue: "Fit the Map"),
                          systemImage: "arrow.down.left.and.arrow.up.right")
                }
                // The chronology has no camera (L76).
                .disabled(showsSeriesView && !showsSeriesGraph)
                .keyboardShortcut("0", modifiers: .command)
            }
            #endif
            // The lasso captures from the map alone (L76), so it is Language's alone (L93, the owner's answer 146),
            // where L76 drew it dimmed beside the chronology and the graph.
            if !showsSeriesView {
                ToolbarItem {
                    Toggle(isOn: $isLassoing) {
                        Label(String(localized: "semanticMap.lasso", defaultValue: "Lasso"),
                              systemImage: "lasso")
                    }
                    .toggleStyle(.button)
                    // A mode, not a modifier key: the same drag has to pan on one device and enclose on
                    // another, and there is no chord a finger can hold.
                    .onChange(of: isLassoing) { _, _ in
                        model.clearLasso()
                        savedCorpusName = nil
                    }
                }
            }
            // UI review M-20 / F-28: the map's exit. CSV only, and the control renders exactly
            // that — and since W-3 the figure half too: `exportMapFigure` composites the
            // offscreen Metal point layer with the label layer at export geometry. See
            // `SemanticMapExport`'s header for how the figure is assembled. L76: the chronology's
            // and the graph's while either is shown.
            ToolbarItem {
                AnalyticsSectionExportControl(
                    isEnabled: showsSeriesView
                        ? seriesModel.maps != nil && BundledSemanticVectors.index != nil
                        : BundledSemanticMap.index != nil && !model.clusters.isEmpty,
                    exportCSV: {
                        switch shownView {
                        case .chronology: exportChronologyCSV()
                        case .crossReferences: exportGraphCSV()
                        case .map: exportRegionsCSV()
                        }
                    },
                    exportFigure: { format in
                        switch shownView {
                        case .chronology: exportChronologyFigure(format)
                        case .crossReferences: exportGraphFigure(format)
                        case .map: exportMapFigure(format)
                        }
                    })
                    .accessibilityLabel(String(localized: "semanticMap.export.a11y",
                                               defaultValue: "Export map data"))
            }
        }
        .seriesExportPresentation(exportBox)
        // UI review F-28. The map advertises itself to the reader's other devices: an analysis
        // built on the iPad — a scope, and the lens it is read through — continues on the Mac.
        // Documents have published an activity since the app shipped; no analytics surface ever
        // has, which is what the finding is about.
        //
        // Keyed on the scope and lens so the activity is refreshed when either changes, rather
        // than advertising the state the map happened to open in.
        .userActivity(AppActivityTypes.semanticMap,
                      element: SemanticMapRequest(volumeIDs: requestedVolumes.ids,
                                                  scopeLabel: requestedVolumes.name,
                                                  lensRawValue: lens.rawValue,
                                                  // Only a COMPLETE axis travels — a lone pole
                                                  // is a gesture in progress, not an analysis.
                                                  axisNegativeVolumeID: model.slice != nil
                                                      ? model.poles.negative : nil,
                                                  axisPositiveVolumeID: model.slice != nil
                                                      ? model.poles.positive : nil,
                                                  // L77: a set travels as its record, never as its documents.
                                                  scopeRecord: scopeRecord,
                                                  // L97: a term travels as its administration, beside its volumes.
                                                  administrationID: scopeAdministrationID,
                                                  // L179: and a range of dates as its two days.
                                                  dateRange: scopeDateRange,
                                                  // L217: and one kind of volume shown alone by its name.
                                                  kindRawValue: model.shownKind?.rawValue)) { request, activity in
            activity.title = request.dateRange?.name() ?? request.scopeLabel ?? Self.windowName
            activity.userInfo = request.userInfo
            activity.isEligibleForHandoff = true
        }
        #if os(iOS)
        // The map's own document destination. Its host — now `SemanticAnalyticsView`'s
        // `NavigationStack`, previously the Settings stack it was pushed inside — carries none, and a
        // destination declared outside any stack is inert, which is why that wrapper is load-bearing
        // rather than cosmetic. macOS opens a real document window instead and needs none of this.
        .navigationDestination(item: $openedDocument) { entry in
            // The page turn has to stay in THIS stack (#750). Without a handler `DocumentView`
            // falls back to `appState.openTab(.browse)` + `openBrowseDocument`, so an edge tap or
            // ⌥⌘↓ inside the map's sheet threw the reader out to the Browse tab — losing the map,
            // the lens, and any lasso behind it. Found by an adversarial review of CW-6a, which
            // noticed this was the one of nine iOS `DocumentView` hosts passing no handler.
            //
            // Both jump kinds resolve to a replacement here because the destination is
            // `item:`-driven, not path-driven: there is one slot, so re-assigning it swaps the
            // document in place. That is exactly `.replace`, and it is also right for `.push` —
            // a cross-reference followed from inside the map has nowhere else to go, and Back
            // still returns to the map itself.
            DocumentView(entry: entry, onNavigateToDocument: { next, _ in openedDocument = next })
        }
        // Row L100: a series card's cross-reference graph on a phone, in a sheet over the map, as the reader's rail
        // opens one there (`DocumentView.openCrossReferenceGraph()`), since a phone opens no second window. A sheet and
        // not a push: the graph's view carries a stack of its own, and its Done.
        .sheet(item: $graphSheetEntry) { entry in
            if let store = appState.crossReferenceStore {
                CrossReferenceGraphView(entry: entry, crossReferenceStore: store,
                                        indexingPipeline: appState.indexingPipeline,
                                        downloadedVolumeIds: downloadedVolumeIDs)
                    .presentationDetents([.medium, .large], selection: $graphSheetDetent)
                    // Sheets do not reliably inherit the scene (#752, audit L-39), which a cross-reference followed
                    // inside the graph's stack posts to.
                    .environment(\.sceneID, sceneID)
            } else {
                // The store opens after the first frame, and again after a re-index (#757): "not yet", not "nothing".
                BootPlaceholderView(
                    detail: String(localized: "graphSheet.preparing.detail",
                                   defaultValue: "The cross-reference graph will appear in a moment."))
                    .givesWayToIndexFailure(in: appState)
                    .presentationDetents([.medium, .large], selection: $graphSheetDetent)
            }
        }
        #endif
        // Set before `prepare`, so the very first focus a deferred request performs already obeys
        // it, and re-applied on change so toggling the setting takes effect without a relaunch.
        .onAppear { applyMotionContract() }
        .onChange(of: reduceMotion) { _, _ in applyMotionContract() }
        .task {
            primeProvenanceIfNeeded()
            await model.prepare(lens: lens, eraForVolume: eraForVolume,
                                isDownloaded: isReadable,
                                provenanceForVolume: provenanceForVolume)
            // Re-apply after the await. `model.apply` refuses until the index has loaded, so a lens
            // the reader picks *during* the load is otherwise dropped and then overwritten by
            // whatever `prepare` was started with.
            model.apply(lens: lens, eraForVolume: eraForVolume, isDownloaded: isReadable,
                        provenanceForVolume: provenanceForVolume)
            applyContinuedRequestIfNeeded()
            // Honour poles the map was not ready for (W-2) — the same shape as the reveal
            // retry below, and before it, because a reveal centres a document at whatever
            // positions the points then hold and a slice moves every one of them.
            model.applyRequestedPolesIfNeeded(yearForVolume: yearForVolume,
                                              reapplyLens: applyLens)
            // **And then honour a reveal the map was not ready for.** Driven from the MODEL's
            // memory, not from `continued`, because measurement showed `continued` is nil again by
            // now: the request arrives, `reveal` defers, prepare finishes, and the caller's copy has
            // gone. This line is what actually selects the document a reader arrived from.
            applyPendingRevealIfNeeded()
        }
        // The macOS window is a singleton: a second reveal reaches an EXISTING view, where the
        // `.task` above has already run and will not run again. Without this the first "On the Map"
        // worked and every later one silently did nothing.
        .onChange(of: continued) { _, _ in applyContinuedRequestIfNeeded() }
        // L147: the map chosen from a document's On the Map menu, at once, before the map's artifact has loaded, so a
        // document's Timeline opens on the Timeline; the document is held for it when the continuation applies, after
        // the load. A window open already on the request hears the choice itself, since its request doesn't change.
        .onChange(of: continued, initial: true) { _, _ in takeChosenMap(arriving: true) }
        .onChange(of: appState.seriesMapChoice) { _, _ in takeChosenMap(arriving: false) }
        // L77: a saved search, or a collection linked to one, read for the map. A new choice changes the id, which
        // cancels the search before it.
        .task(id: pendingSetSearch) { await runPendingSetSearch() }
        // L76: the series maps load when one of their views is first shown, and take the map's lens and scope then and
        // at every change; the graph takes the point size the reader set.
        .task(id: shownView) {
            guard showsSeriesView else { return }
            await prepareSeriesViews()
            seriesModel.graphRenderer?.pointSize = Float(pointSize)
            syncSeriesViews()
        }
        .onChange(of: model.colourGeneration) { _, _ in syncSeriesViews() }
        .onChange(of: model.scopeGeneration) { _, _ in syncSeriesViews() }
    }

    // MARK: - The series' chronology and cross-reference graph (L76)

    /// The identifier of the picker that chooses among the map, the chronology and the graph.
    static let seriesViewPickerIdentifier = "seriesMaps.viewPicker"

    /// The window's name, *Series Maps* (row L93, the owner's answer 146): its title on the Mac, its name for
    /// VoiceOver on iOS, and a continuation's title. The Mac's scene, its menu items and Browse's Analysis Tools name it
    /// so too. Computed, as the menu names are, so the lookup is made where it is read.
    static var windowName: String {
        String(localized: "seriesMaps.title", defaultValue: "Series Maps")
    }

    /// The picker among the map, the chronology and the graph, in the toolbar's centre: a segmented control at a
    /// regular width and a menu at a compact one (row L100), its style set where it is placed. One picker for both,
    /// as Archival Analytics' `modePicker` is, so the two arrangements cannot drift in their options or identifier.
    ///
    /// Offered on every device since L100 (the owner's answers 178 and 179): decision 368 had kept the iPhone, and an
    /// iPad narrowed to a compact width, to the map alone, by a gate on the idiom and the width together.
    private var seriesViewPicker: some View {
        Picker(Self.seriesViewPickerName, selection: $shownView) {
            ForEach(SeriesViewsModel.Kind.allCases) { kind in
                Text(kind.title).tag(kind)
            }
        }
    }

    /// What the picker is called, which VoiceOver says before the map shown.
    private static var seriesViewPickerName: String {
        String(localized: "seriesMaps.kind.picker", defaultValue: "Show")
    }

    /// That picker at a compact width: a menu under the shown map's name, in a label of the app's own.
    ///
    /// A picker in the menu style is a UIKit button there, which drops what its text is told (row L170). In an iPad's
    /// narrowest window, from XXXL up, it broke *Meaning*, which has the lasso beside it, as "Mean" over "ing" (row L189). In
    /// this label one word stays on one line, smaller where it has to be, and *Cross-References* may take two, at its hyphen.
    private var seriesViewMenu: some View {
        Menu {
            seriesViewPicker.pickerStyle(.inline).labelsHidden()
        } label: {
            Text(shownView.title)
                .font(.body)
                .foregroundStyle(Color.accentColor)
                .lineLimit(shownView == .crossReferences ? 2 : 1)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.leading)
                // As large as the bar's other items grow.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                // Room to touch, and not a padding: the bar gives the label its height, and a padding took it from the words.
                .frame(minHeight: 34)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Self.seriesViewPickerName)
        .accessibilityValue(shownView.title)
        .accessibilityIdentifier(Self.seriesViewPickerIdentifier)
    }

    /// Whether the chronology or the graph is shown in the map's place.
    private var showsSeriesView: Bool { shownView != .map }

    /// Whether the graph is shown, whose camera the Mac's zoom commands then drive.
    private var showsSeriesGraph: Bool { shownView == .crossReferences }

    /// The chronology or the graph, in the map's place. Each draws its card itself at a regular width; at a compact
    /// width this window draws it under the view (`compactSeriesCard`, row L100).
    @ViewBuilder
    private var seriesArea: some View {
        switch shownView {
        case .chronology:
            SeriesChronologyView(model: seriesModel, actions: seriesCardActions, showsCard: !isCompactWidth,
                                 showsLine: !foldsControls)
        case .crossReferences:
            SeriesGraphView(model: seriesModel, volumeLabel: volumeLabel, actions: seriesCardActions,
                            showsCard: !isCompactWidth, showsLineAndKey: !foldsControls)
        case .map:
            EmptyView()
        }
    }

    /// Whether a series view's card stands in the controls' place (row L100, decision 484): at a compact width, while
    /// the timeline has a day selected or the graph a document, on the conditions each card draws on, so the
    /// controls are never hidden behind nothing.
    private var showsCompactSeriesCard: Bool {
        guard isCompactWidth else { return false }
        switch shownView {
        case .chronology:
            return seriesModel.selectedDay != nil && seriesModel.dayDocuments != nil
        case .crossReferences:
            return seriesModel.firstHop != nil
                && seriesModel.selectedGraphRow.flatMap { seriesCardDocument(row: $0) } != nil
        case .map:
            return false
        }
    }

    /// Whether the controls under a view, or the compact series card in their place, take the height they need before the
    /// view takes the rest (row L100, decision 484): at a compact width, upright, yes. A stack offers its flexible children
    /// equal shares, and the view and the card, whose list scrolls, are both flexible, so the card took about half the
    /// height under the header and cut itself short: on an iPhone SE (3rd generation) its headline lost its second line and
    /// its list all but half a row, and on an iPhone 17 the last row of its list lost the foot of its letters. Taking its
    /// height first, the card leaves the view the rest, which `SeriesMapsViewsTests` holds to at least 80 points on both
    /// phones (`leastViewBesideACard`).
    ///
    /// The controls lead since row L176 as well. On an iPhone 17, with the introduction above the map open, the line that
    /// says what a president's term holds lost its last lines to a map that had height to spare: "… and are in scope
    /// because the…". Nothing in the controls stretches, so they take what they need and no more.
    ///
    /// Held sideways, where the header and the controls take most of the height (decision 481), each keeps its share,
    /// since taking its height first would leave the view none.
    /// Folded to a line, they lead there too (row L189).
    private var controlsLead: Bool {
        #if os(iOS)
        return (isCompactWidth && !isShort) || (foldsControls && !showsCompactSeriesCard)
        #else
        return false
        #endif
    }

    /// What stands under a map: the controls, or a series card in their place at a compact width; and the sheet that holds the
    /// controls where the page folds them (row L189), here so that it stays open if turning the phone unfolds them.
    private var controlsArea: some View {
        // L100 (decision 484): at a compact width a series view's card takes the controls' place, under its view,
        // until it is closed, so the view stays whole. Laid over the view, a day's card with its list was taller
        // than an iPhone SE's timeline. The controls stay laid out beneath the card, hidden, so that they come back as
        // they were.
        ZStack(alignment: .topLeading) {
            controlsInTheirRoom
                .opacity(showsCompactSeriesCard ? 0 : 1)
                .allowsHitTesting(!showsCompactSeriesCard)
                .accessibilityHidden(showsCompactSeriesCard)
            if showsCompactSeriesCard {
                compactSeriesCardInItsRoom
            }
        }
        // The lens's and the library's observers, here and not on the controls, which the page can fold away (L189).
        .onChange(of: lens) { _, lens in
            // L217: another way of coloring shows every kind again. A window that opens on a kind sets it with its lens, and keeps it.
            if let chosen = model.chosenKind, chosen.lens != lens { model.show(nil) }
            applyLens()
        }
        // A lens whose data this build does not carry is withheld, and if the reader is already
        // ON it — impossible today, but a stored selection would make it reachable — the picker
        // falls back rather than showing a blank name.
        .onChange(of: availableLenses) { _, options in
            if !options.contains(lens) { lens = .cluster; applyLens() }
        }
        // The availability lens reads a set that is filled by a detached query at boot. Open the
        // map before that returns — likeliest when a restored window appears with no user action
        // — and every point is painted not-on-this-device and stays that way for the life of the
        // window, because nothing else re-applies. It states a fact about the reader's own
        // library, so being wrong is worse here than on any other lens.
        .onChange(of: appState.indexedVolumeIds) { _, _ in applyLens() }
        // A volume leaves the queue when its file is here, before it is indexed, and this lens colors by the file.
        .onChange(of: appState.downloadQueue) { _, _ in if lens == .availability { applyLens() } }
        #if os(iOS)
        .sheet(isPresented: $showsControls) { controlsSheet }
        #endif
    }

    /// That card as the page holds it: as tall as it is, and at an accessibility text size at most half the page, where it
    /// scrolls (row L189, #2380), as the controls do that a wide page doesn't fold.
    @ViewBuilder
    private var compactSeriesCardInItsRoom: some View {
        if textSize.isAccessibilitySize {
            ScrollView {
                compactSeriesCard.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { seriesCardHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(seriesCardHeight, page.height / 2))
        } else {
            compactSeriesCard
        }
    }

    /// The shown view's card, under the view in the controls' place at a compact width (row L100). Its × closes it, and
    /// the controls come back.
    @ViewBuilder
    private var compactSeriesCard: some View {
        switch shownView {
        case .chronology:
            SeriesDayCard(model: seriesModel, actions: seriesCardActions)
        case .crossReferences:
            SeriesDocumentCard(model: seriesModel, actions: seriesCardActions)
        case .map:
            EmptyView()
        }
    }

    // MARK: - The series cards' doors (row L79)

    /// What the series views' cards ask of this window (row L79): a row's document, named as this
    /// window's own card names one, and the doors out of the map, which this window owns as it owns
    /// its card's Open.
    private var seriesCardActions: SeriesCardActions {
        SeriesCardActions(
            document: { row in seriesCardDocument(row: row) },
            open: { document in openSeriesDocument(document) },
            openChronology: { day in openChronology(around: day) },
            openGraph: { document in openCrossReferenceGraph(for: document) })
    }

    /// A row's document: by the bundled vectors' index, which orders the series maps' rows as it
    /// orders the map's, named by its volume's short label (a list's) and full title (a headline's).
    private func seriesCardDocument(row: Int) -> SeriesCardDocument? {
        guard let key = BundledSemanticVectors.index?.document(at: row) else { return nil }
        let title = appState.manifestStore.entry(forVolumeId: key.volumeID)?.displayTitle
        let parts = volumeLabel(key.volumeID)
        return SeriesCardDocument(
            row: row, volumeID: key.volumeID, documentID: key.documentID,
            topic: parts?.topic ?? "", tag: parts?.tag ?? key.volumeID,
            headline: SeriesMapsExport.documentName(volumeTitle: title,
                                                    volumeID: key.volumeID, documentID: key.documentID),
            isOnDevice: isReadable(key.volumeID),
            known: SeriesDocumentNames.name(volumeID: key.volumeID, documentID: key.documentID))
    }

    /// Opens a series card's document where this window's own card opens one: routed on the Mac, and
    /// pushed onto the map's own stack on iOS, under its heading (row L93).
    private func openSeriesDocument(_ document: SeriesCardDocument) {
        openInReader(volumeID: document.volumeID, documentID: document.documentID)
    }

    /// Opens a document in the reader from this window, the series cards' *Open* and the map card's *Open Document*
    /// alike: routed on the Mac, and pushed onto the map's own stack on iOS, under its heading as the device's index
    /// stores it (row L93, the sitting's D1; `SeriesMapsReaderEntry`), so the Mac window's centre names it as Browse
    /// and Search do.
    ///
    /// The heading is one row of `document_cache`, read when the reader asks for the document, since no card lists
    /// headings: the files carry none (decision 370).
    private func openInReader(volumeID: String, documentID: String) {
        Task {
            let entry = SeriesMapsReaderEntry.entry(
                volumeID: volumeID, documentID: documentID,
                heading: await indexedHeading(volumeID: volumeID, documentID: documentID))
            #if os(macOS)
            appState.openDocument(entry, from: .tool(.semanticAnalytics), using: openWindow)
            #else
            openedDocument = entry
            #endif
        }
    }

    /// A document's heading as the device's index stores it, or `nil` for one it does not hold. Read through the
    /// cross-reference store, as the collections' openers read theirs (L89): its connection is its own and reads only,
    /// so an index being written does not hold it.
    private func indexedHeading(volumeID: String, documentID: String) async -> String? {
        guard let store = appState.crossReferenceStore,
              let headings = await FailureWords.passingOver("Reading a mapped document’s heading", { try await store.documentHeaders(for: [(volumeId: volumeID, documentId: documentID)]) })
        else { return nil }
        return headings["\(volumeID)/\(documentID)"]
    }

    /// Opens Analytics' Chronology on the widest range around `day` that it groups by day and lists
    /// whole (row L79; `SeriesSelection.chronologyRange(around:overlapping:)`). The window is read as the
    /// Chronology reads a range, from this device's index (`documentDatesInDateRange`), so it narrows only
    /// where the documents this device holds would pass the Chronology's list's limit; with no index it
    /// is the whole 366 days.
    private func openChronology(around day: Int32) {
        Task {
            let whole = SeriesSelection.wholeChronologyWindow(around: day)
            var window = whole
            if let pipeline = appState.indexingPipeline {
                let iso = SeriesSelection.isoDays(whole)
                if let entries = await FailureWords.passingOver("Reading the days around one on a map", {
                    try await pipeline.documentDatesInDateRange(DateRange(earliest: iso.start, latest: iso.end)) }) {
                    let rows = entries.compactMap { entry -> (first: Int32, last: Int32)? in
                        guard let first = SeriesSelection.dayNumber(fromISO: entry.dateISO) else { return nil }
                        return (first, entry.dateISOMax.flatMap(SeriesSelection.dayNumber(fromISO:)) ?? first)
                    }
                    window = SeriesSelection.chronologyRange(around: day, overlapping: rows)
                }
            }
            let iso = SeriesSelection.isoDays(window)
            // The window's two days, which are the same days in every zone (L102).
            let parameters = ChronologyParameters(startDay: iso.start, endDay: iso.end)
            #if DEBUG
            print("[SemanticMapSpikeView] Handoff to Chronology — \(iso.start)…\(iso.end) around "
                  + SeriesMapArtifacts.isoDay(day))
            #endif
            #if os(macOS)
            // Chronology inherits the map's provenance, as it inherits the word cloud's.
            appState.bindTool(.chronology, to: appState.provenance(of: .semanticAnalytics))
            appState.openChronology(parameters, from: nil)
            openWindow.fronting(id: "frus.chronology")
            #else
            onHandOff?({ target in appState.openChronology(parameters, from: target) })
            #endif
        }
    }

    /// Opens a document's cross-reference graph in a window of its own, as the Research rail's Graph
    /// tile does, where a window opens: the Mac, and an iPad with windows. On a phone (row L100), in a
    /// sheet over the map, as the reader's rail opens one there, where `openWindow` opened nothing.
    private func openCrossReferenceGraph(for document: SeriesCardDocument) {
        appState.bindTool(.graph, to: appState.provenance(of: .semanticAnalytics))
        #if os(iOS)
        guard opensAuxWindows else {
            graphSheetEntry = document.graphEntry
            return
        }
        #endif
        openWindow(value: GraphWindowRequest(entry: document.graphEntry))
    }

    #if os(iOS)
    /// The volumes whose files are on this device, which the graph's sheet draws as readable, read as the
    /// graph's window reads them (`CrossReferenceGraphWindowView`).
    private var downloadedVolumeIDs: Set<String> {
        let entries = appState.manifestStore.catalogueEntries
        return Set(entries.compactMap { entry in isReadable(entry.volumeId) ? entry.volumeId : nil })
    }
    #endif

    // MARK: - The map card's door to Browse (row L79)

    /// The card's *Show Cluster in Browse* button's identifier, which the UI tests find it by.
    static let showClusterInBrowseIdentifier = "semanticMap.selection.clusterInBrowse"

    /// Whether a door out of the map can hand off: always on the Mac, where it fronts a window, and on
    /// iOS when the host passed ``onHandOff``, which every host of the map does.
    private var canHandOff: Bool {
        #if os(macOS)
        return true
        #else
        return onHandOff != nil
        #endif
    }

    /// The selected document's cluster on Browse's Semantic Clusters axis, or `nil` between regions
    /// (28% of the corpus) or for a cluster the map's index does not list.
    ///
    /// By the selection's ROW, as its region's name is (`SemanticMapPicking.regionName`): a slice lays
    /// the same documents out again, and a row still means the same document and cluster.
    private func browseCluster(for selection: SemanticMapPicking.Selection) -> BrowseClusterTarget? {
        guard let id = BundledSemanticMap.vectors?.placement(at: selection.row)?.cluster,
              id != SemanticMapArtifacts.unclustered,
              let cluster = model.clusters.first(where: { $0.id == Int(id) }) else { return nil }
        return BrowseClusterTarget(id: cluster.id, label: ClustersAxis.rowLabel(cluster))
    }

    /// Opens a cluster's page in Browse: the Mac's corpus browser, fronted; on iOS, through the host,
    /// which leaves the map for Browse (``onHandOff``).
    private func openBrowseCluster(_ cluster: BrowseClusterTarget) {
        #if os(macOS)
        appState.openBrowseCluster(cluster, from: nil)
        openWindow.fronting(id: "frus.corpusBrowser")
        #else
        onHandOff?({ target in appState.openBrowseCluster(cluster, from: target) })
        #endif
    }

    /// A volume's topic, uncut, and its tag apart (`SeriesGraphLabels.volumeLabelParts(for:)`), for the graph's names
    /// and the series cards' lists, as Chronology's legend names a volume: the full title, which the exports keep,
    /// truncated on a label to its words common to every volume. Apart, so a name cuts the topic once, at its end, and
    /// keeps the tag whole (row L93, the sitting's A3; #1388's rule for a surface that cuts).
    private func volumeLabel(_ volumeID: String) -> VolumeLabelParts? {
        appState.manifestStore.entry(forVolumeId: volumeID).map(SeriesGraphLabels.volumeLabelParts(for:))
    }

    /// Hands the map's lens and scope to the chronology and the graph, once the series maps have
    /// loaded and the map has coloured its rows. Before the map has loaded there is nothing to hand
    /// over, and the map's load calls this again through its generations. A map with no Metal
    /// renderer never colours its rows, and the chronology, which needs none, takes the series
    /// uncoloured rather than waiting for them.
    private func syncSeriesViews() {
        guard seriesModel.maps != nil, !model.colourIndices.isEmpty || model.renderer == nil else { return }
        seriesModel.update(colours: model.colourIndices, lens: model.appliedLens, scope: model.scope?.flags,
                           rangeFirstDay: scopeDateRange?.firstDay)
    }

    /// Reveals a document the map could not place when it was first asked.
    ///
    /// `prepare()` frames the whole map as its last act, so this must run after it or the camera
    /// move is immediately overruled — which is why it lives at the end of the view's `.task`
    /// rather than inside `prepare`.
    private func applyPendingRevealIfNeeded() {
        if let pending = model.pendingFocusRegion {
            // The region-focus twin (#1051 B-7): driven from the model's memory for the
            // same measured reason as the key below.
            model.focusRegion(id: pending.id, digest: pending.digest, reapplyLens: applyLens)
        }
        guard let key = model.pendingRevealKey else { return }
        revealFailedKey = model.reveal(documentKey: key, isReadable: isReadable) == .notFound ? key : nil
    }

    /// Whether a continuation that produced this reveal outcome may be marked applied.
    ///
    /// **Extracted because the inline version could not be tested, and the bug lived in it.** A
    /// mutation that banked the continuation on `.notReady` survived a suite that already tested the
    /// outcome enum — the enum was right and the caller threw the answer away. Marking a
    /// continuation applied is precisely what prevents the retry that makes the feature work.
    ///
    /// - Parameter outcome: The reveal's result, or `nil` when the continuation carried no document.
    /// - Returns: `true` when the answer is final.
    nonisolated static func continuationIsSettled(_ outcome: SemanticMapModel.RevealOutcome?) -> Bool {
        SemanticMapReveal.continuationIsSettled(outcome)
    }

    /// The continuation to apply: the host's, or, in a UI test that arms `UITestBrowseSeams.semanticMapFocusKey`, the
    /// host's request revealing the seam's document (row L79), which takes the same path a document's rail takes. The
    /// host's own request is kept, since an iPad's map is a window opened with one: measured, a seam that waited for
    /// no request revealed nothing there.
    private var continuedOrSeam: SemanticMapRequest? {
        #if DEBUG
        if let key = UITestBrowseSeams.semanticMapFocus {
            var request = continued
                ?? SemanticMapRequest(volumeIDs: nil, scopeLabel: nil, lensRawValue: SemanticMapLens.cluster.rawValue)
            if request.focusDocumentKey == nil { request.focusDocumentKey = key }
            return request
        }
        #endif
        return continued
    }

    /// Applies a Handoff continuation's scope and lens, once (UI review F-28).
    ///
    /// **After `prepare()` has returned, deliberately.** `setScope` would in fact tolerate arriving
    /// early — it stores `requestedScope` and `prepare()` re-applies it — but applying here keeps
    /// the continuation to one ordering instead of two, and it is the ordering that also works for
    /// the lens, which has no such deferral.
    ///
    /// Guarded by `hasAppliedContinuation` rather than by clearing `continued`, because `continued`
    /// is a `let`-shaped input from the host: the view is re-created on any host re-render, and a
    /// continuation that re-applied on every rebuild would fight the reader's own scope changes.
    private func applyContinuedRequestIfNeeded() {
        guard let continued = continuedOrSeam, continued != appliedContinuation else { return }
        // L179: a range of dates, and a slice, whose documents stand at their dates, are applied once the series' dates are
        // read, which happens when something first asks for them. Applied before, the slice would be laid out after the
        // frame and the reveal below, and take the camera from both.
        let namesDates = continued.dateRange != nil
            || (continued.axisNegativeVolumeID != nil && continued.axisPositiveVolumeID != nil)
        guard namesDates, BundledSeriesMaps.isPending else { return apply(continued) }
        guard continuationAwaitingDates != continued else { return }
        continuationAwaitingDates = continued
        Task {
            await BundledSeriesMaps.prepare()
            // A request that came meanwhile has been applied, and this one is behind it.
            guard continuationAwaitingDates == continued else { return }
            apply(continued)
        }
    }

    /// Applies a continuation: its lens, its scope, its axis, then its frame or its reveal, in that order.
    ///
    /// - Parameter continued: The request.
    private func apply(_ continued: SemanticMapRequest) {
        continuationAwaitingDates = nil
        // An unknown lens string is ignored rather than rejected — an older build receiving a lens
        // it does not have should still open the scoped map.
        if let restored = SemanticMapLens(rawValue: continued.lensRawValue) {
            lens = restored
        }
        // L217: the kind shown alone, which waits for its lens; or every kind.
        model.show(continued.kindRawValue.flatMap(SemanticMapKind.init(rawValue:)))
        // L77: a set is read from this device's own records, named as they name it now; a record that has gone keeps
        // the name it was sent under, and reads as no documents. A kind this build does not have opens the map as
        // a request without a set would. L80: its frame is asked for below, after the axis.
        let framesASet = continued.scopeRecord?.kind != nil
        if let record = continued.scopeRecord, let kind = record.kind {
            applyRecord(record, label: scopeReader.name(of: kind, id: record.id)
                        ?? continued.scopeLabel ?? SemanticMapScopeReader.kindName(kind), frames: false)
        } else if let range = continued.dateRange, BundledSeriesMaps.maps != nil {
            // L179: a range of dates, by this device's own dates. Where they can't be read, the volumes that came beside it
            // are drawn whole, under the name they came with, as a build before L179 draws them.
            applyDates(range)
        } else if let id = continued.administrationID,
                  let profile = appState.administrationProfilesStore.index?.administrations.first(where: { $0.id == id }) {
            // L97: a president's term, read from this device's profiles; its volumes are the sender's, which are the
            // ones the map falls back to. An administration this device does not know opens the map as its volumes.
            applyAdministration(profile, volumes: continued.volumeIDs ?? [])
        } else {
            applyScope(continued.volumeIDs, label: continued.scopeLabel)
        }
        // The sender's axis, before any reveal: a slice re-lays every point, so a document
        // centred first would move. Both poles or nothing — see the request's own doc. Arriving
        // before `prepare()` is safe: `setPole` now defers to `requestedPoles` and the `.task`
        // retries after the artifact loads.
        if let negative = continued.axisNegativeVolumeID,
           let positive = continued.axisPositiveVolumeID {
            model.setPole(volumeID: negative, isPositive: false,
                          yearForVolume: yearForVolume, reapplyLens: applyLens)
            model.setPole(volumeID: positive, isPositive: true,
                          yearForVolume: yearForVolume, reapplyLens: applyLens)
        }
        // L80: a set's frame after the axis, whose slice frames its own plane and would take the frame's place,
        // so the set is framed where the slice draws it.
        if framesASet { requestSetFrame() }
        // The reveal comes last, and after the scope on purpose: a set's frame (L80) moves the camera,
        // so revealing first would centre the document and then be overruled. A scope of volumes
        // never moves it.
        var outcome: SemanticMapModel.RevealOutcome?
        if let key = continued.focusDocumentKey {
            outcome = revealOnEveryMap(documentKey: key, of: continued)
            revealFailedKey = outcome == .notFound ? key : nil
        } else if let clusterID = continued.focusClusterID {
            // The cluster focus (#1051 B-7), only when no document focus rides the same
            // request — a document reveal is the finer ask and would overrule the camera
            // anyway. A digest-mismatched or unknown id opens the map unfocused, with no
            // banner: the request outlived its artifact, and there is nothing to point at.
            outcome = model.focusRegion(id: clusterID,
                                        digest: continued.focusClusterDigest ?? "",
                                        reapplyLens: applyLens)
        }
        // **Recorded LAST, and that ordering is the whole fix.** This assignment used to be the
        // first line of the method, so the continuation was banked before the reveal was even
        // attempted — and since recording it is exactly what stops the retry, a reveal that arrived
        // while `prepare()` was still uploading 314,616 points was discarded and never asked again.
        // The map opened with nothing selected, which is what a reader reported.
        guard Self.continuationIsSettled(outcome) else { return }
        appliedContinuation = continued
    }

    /// Whether a requested reveal could not be honoured.
    ///
    /// Worth its own state rather than a silent no-op: 7,133 of the app's rows — chapter divs, front
    /// matter, appendix structure — were never embedded and have no point on the map. A reader who
    /// chose "Show on Semantic Map" and saw an unchanged map would reasonably read that as a bug.

    /// What the reader is looking at, and what it does and does not mean.
    ///
    /// **The design requires this and names the reason**: *"This is honest in a way the UMAP plane is
    /// not — UMAP preserves neighborhoods, not global distances, and the UI copy should say so."* The
    /// map has shipped without any such caveat until now; a slice makes the omission worse, because a
    /// projection onto a stated axis *looks* like a measurement and the plane behind it is not one.
    @ViewBuilder
    private var provenanceCaveat: some View {
        Group {
            Text(verbatim: mapLine)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }

    /// What *Meaning*'s map does and does not mean, or a slice of it, and what the slice's strip holds where the strip has no
    /// room for its label (`stripLabelFits`), as on an upright iPhone (rows L179 and L189).
    private var mapLine: String {
        guard let names = sliceNames else { return SemanticMapExport.mapPosition }
        return [SemanticMapSlice.caveat(from: names.from, to: names.to, height: model.sliceScale?.height ?? .volumeYears),
                stripLabelFits ? nil : model.sliceScale.flatMap { SemanticMapExport.sliceStrip($0) }]
            .compactMap { $0 }.joined(separator: " ")
    }

    /// The line of the map shown, which stands under it, or in the sheet where the page folds it away (row L189): what
    /// *Meaning* means, or how many documents the timeline or the graph draws.
    private var shownLine: String? {
        switch shownView {
        case .map: mapLine
        case .chronology:
            seriesModel.chronology.map {
                SeriesMapsExport.chronologySummary($0, isScoped: seriesModel.scopeFlags != nil)
            }
        case .crossReferences:
            seriesModel.maps.map {
                SeriesMapsExport.graphSummary(links: $0.links, linkedDocuments: seriesModel.groups?.linkedDocuments ?? 0,
                                              mask: seriesModel.linkMask)
            }
        }
    }

    /// The two volumes of the slice on screen, as a sentence names them (the kit's
    /// `SemanticMapExport.sliceVolumeNames`), or `nil` on the map. The figure's plate names them the same way.
    private var sliceNames: (from: String, to: String)? {
        model.slice.map {
            SemanticMapExport.sliceVolumeNames(
                negative: ($0.negativeLabel, appState.manifestStore.entry(forVolumeId: $0.negativeLabel)),
                positive: ($0.positiveLabel, appState.manifestStore.entry(forVolumeId: $0.positiveLabel)))
        }
    }

    /// A volume as the reader's sentences name it: "FRUS, 1961–1963, vol. V", or its id where the catalogue has none. A
    /// slice's ends and its card stand alone, so each has its whole name.
    private func volumeName(_ volumeID: String) -> String {
        ReaderCopy.volumeName(volumeID, entry: appState.manifestStore.entry(forVolumeId: volumeID))
    }

    /// A volume's coverage era, from the manifest.
    /// - Parameter volumeID: The volume.
    /// - Returns: Its era, when the manifest knows one.
    private func eraForVolume(_ volumeID: String) -> CoverageEra? {
        appState.manifestStore.eraForVolume(volumeID)
    }

    /// Re-applies the active lens.
    ///
    /// `setPoints` rewrites every colour byte, so a re-layout silently drops the lens and paints the
    /// corpus in slot 0 — which is the dim "between regions" colour, so the slice came out grey. The
    /// layout changes; what a colour means does not.
    private func applyLens() {
        primeProvenanceIfNeeded()
        model.apply(lens: lens, eraForVolume: eraForVolume, isDownloaded: isReadable,
                    provenanceForVolume: provenanceForVolume)
    }

    /// The middle year a volume covers, for the height of a slice whose documents' own dates can't be read
    /// (`SemanticMapModel.setSlice(axis:yearForVolume:reapplyLens:)`; until row L179 it was every slice's). The caveat says
    /// which of the two a slice was laid out by.
    ///
    /// - Parameter volumeID: The volume.
    /// - Returns: The year, or `nil` when nothing gives the volume one.
    private func yearForVolume(_ volumeID: String) -> Int? {
        SemanticMapVolumes.coverageYear(of: appState.manifestStore.entry(forVolumeId: volumeID))
    }

    /// The category a volume's source notes name most often, when there are enough of them: a
    /// plurality, not a majority, by the kit's rule (`SemanticMapVolumes.dominantProvenance(byVolume:)`),
    /// whose floor of ten notes is `SemanticMapVolumes.minimumProvenanceNotes`.
    ///
    /// - Parameter byVolume: The aggregate's per-volume table.
    /// - Returns: The dominant category per volume, omitting volumes below the evidence floor.
    static func dominantProvenance(
        byVolume: [VolumeProvenance]
    ) -> [String: SourceProvenanceCategory] {
        SemanticMapVolumes.dominantProvenance(byVolume: byVolume)
    }

    /// The dominant-category table, built once and kept.
    ///
    /// **A `@State` cache, not a computed property, and the difference was about a second of frozen
    /// UI.** The first version computed the whole 523-volume table inside `provenanceForVolume`, which
    /// the colouring calls once per volume — so one recolour rebuilt it 553 times, 553 × 523 × 10
    /// comparisons on the main actor, while a doc comment two lines above claimed it was "built once
    /// per lens application and cached". It was neither.
    @State private var dominantProvenance: [String: SourceProvenanceCategory] = [:]

    /// Fills the dominant-category cache if it is empty.
    ///
    /// Lazy rather than eager because three of the four lenses never look at it, and the aggregate is
    /// itself lazily decoded — building this at view init would pull a 134 KB JSON decode into the
    /// first frame of a surface whose whole history is about what happens during its first frame.
    private func primeProvenanceIfNeeded() {
        guard dominantProvenance.isEmpty,
              let byVolume = appState.sourceProvenanceStore.index?.byVolume else { return }
        dominantProvenance = Self.dominantProvenance(byVolume: byVolume)
    }

    /// The category a volume's source notes name most often.
    /// - Parameter volumeID: The volume.
    /// - Returns: Its dominant category, or `nil` when the aggregate does not cover it or the volume
    ///   is below the evidence floor.
    private func provenanceForVolume(_ volumeID: String) -> SourceProvenanceCategory? {
        dominantProvenance[volumeID]
    }

    /// Whether a volume's XML is on disk — the question that decides whether a tap can open it, and since row L176 the
    /// one the *Downloaded* lens colors by (the owner's answer 831).
    ///
    /// **Not whether it is indexed.** Reading a document needs the file; being in the search index is a later, separate
    /// step. A volume downloaded but not yet indexed reads perfectly well, and gating the Open button on the index would
    /// refuse it; the lens asked the index, and gave such a volume the color of *Not downloaded* while its documents
    /// opened. It is one file check a volume, asked when the lens or the library changes and never for a frame.
    ///
    /// Before boot completes there is no `downloadManager` and nothing is readable, which is honest
    /// rather than conservative: opening would fail then too.
    ///
    /// - Parameter volumeID: The volume.
    /// - Returns: `true` when the document can actually be opened.
    private func isReadable(_ volumeID: String) -> Bool {
        appState.downloadManager?.isVolumeDownloaded(volumeID) ?? false
    }

    #if DEBUG
    /// Frame statistics, for judging the renderer while the surface is still experimental.
    ///
    /// **A view of its own because it reads the camera and the frames' counts** (row L189), as `SemanticMapZoomButton` is. Read
    /// in the page's body, each step of a move drew the whole page again, and a move is 37 steps: six seconds after a touch on
    /// that button a simulator's map had come a third of the way. With this it is there within three.
    ///
    /// Gated with its mount, not merely beside it: the declaration used to compile in release and
    /// only the `.overlay` call was guarded, which is how the whole measuring chain behind it stayed
    /// alive in a shipping build.
    ///
    /// **No `String(format:)` here, and the reason is a Swift trap worth carrying elsewhere.**
    ///
    /// The first version filled the console with
    /// `String(format:locale:arguments:): Provided argument types ["Swift.Int"] (with inferred
    /// specifiers ["%lld"]) do not match the format string's specifiers … Format '%.0f fps
    /// equivalent' does not match expected '%lld'`. Both halves came from one line:
    ///
    /// ```swift
    /// String(format: "%.0f fps equivalent", ms > 0 ? 1000 / ms : 0)   // ms is a Double
    /// ```
    ///
    /// Under a `CVarArg...` parameter the ternary's branches are erased to the existential
    /// **independently**, so the bare literal `0` takes its default type `Int` — verified by running
    /// it: a `CVarArg...` probe prints `Int` when `ms == 0` and `Double` otherwise. So the argument
    /// really was an `Int` against a `%f`, and it fired only while `frameMilliseconds` was still 0,
    /// i.e. the frames before `StatsSink` publishes its first 30-sample window — which is why there
    /// were about nine and then no more. `LocalizedStringKey` was never involved: `Text("\(count)
    /// points")` builds the key `%lld points` and matches its own `Int`.
    ///
    /// A first draft of this comment said the diagnostic paired a format string from one line with an
    /// argument from another and that the mechanism could not be reproduced. Both were wrong, and the
    /// general rule this leaves is checkable: **`cond ? someDouble : 0` under `CVarArg` is an `Int`
    /// half the time.** `FloatingPointFormatStyle` takes no varargs, so it cannot recur here.
    private struct StatsOverlay: View {
        /// The map.
        let model: SemanticMapModel

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: CountCopy.documents(model.placedCount))
                Text(verbatim: "\(SemanticMapSpikeView.milliseconds(model.stats.frameMilliseconds)) ms mean · "
                     + "\(SemanticMapSpikeView.milliseconds(model.stats.worstMilliseconds)) ms worst")
                Text(verbatim: SemanticMapSpikeView.framesPerSecond(model.stats.frameMilliseconds))
                // The running total is here because the averages alone could not tell a live surface
                // from one that drew thirty frames and stopped — which is exactly the ambiguity the
                // blank macOS map hid behind.
                Text(verbatim: "\(model.stats.presentedFrames) frames presented")
                // L80: where the camera looks, which a UI test cannot read from the Metal surface: a set's
                // frame is checked by it (`SemanticMapReaderSetScopeTests`).
                Text(verbatim: SemanticMapSpikeView.cameraReadout(model.camera))
                    .accessibilityIdentifier(SemanticMapSpikeView.cameraReadoutIdentifier)
                // L81: how many documents the map draws as markers, which the UI test reads beside the frame.
                Text(verbatim: SemanticMapSpikeView.markersReadout(model.markedDocumentCount))
                    .accessibilityIdentifier(SemanticMapSpikeView.markersReadoutIdentifier)
            }
            .font(.caption2.monospacedDigit())
            .padding(8)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 6))
            .padding(8)
        }
    }

    /// An element as large as the map, by whose frame a UI test tells how much of the page the map keeps (row L189), as it
    /// does by the timeline's and the graph's own.
    private var surfaceReadout: some View {
        Color.clear
            .allowsHitTesting(false)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "Map"))
            .accessibilityIdentifier(Self.surfaceReadoutIdentifier)
    }

    /// That element's identifier.
    static let surfaceReadoutIdentifier = "semanticMap.debug.surface"

    /// The camera readout's identifier, which the UI tests find it by (L80).
    static let cameraReadoutIdentifier = "semanticMap.debug.camera"

    /// A camera's place, in grid units, as the DEBUG readouts give it (L80): its centre and half-extent, rounded,
    /// as *camera -21952, -1478 · 2802*.
    /// - Parameter camera: The camera.
    /// - Returns: The line.
    static func cameraReadout(_ camera: SemanticMapCamera) -> String {
        "camera \(Int(camera.centre.x.rounded())), \(Int(camera.centre.y.rounded()))"
            + " · \(Int(camera.halfExtent.rounded()))"
    }

    /// The marker readout's identifier, which the UI tests find it by (L81).
    static let markersReadoutIdentifier = "semanticMap.debug.markers"

    /// How many documents a view draws as markers, as the DEBUG readouts give it (L81): *3 marked*.
    /// - Parameter count: The marked documents.
    /// - Returns: The line.
    static func markersReadout(_ count: Int) -> String {
        "\(count) marked"
    }

    /// Renders a frame time to two places.
    /// - Parameter value: The duration in milliseconds.
    /// - Returns: The formatted number, with no unit.
    private static func milliseconds(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(2)))
    }

    /// Renders a frame time as its frame-rate equivalent.
    /// - Parameter value: The mean frame duration in milliseconds.
    /// - Returns: The rate, or a dash before any frame has been measured.
    private static func framesPerSecond(_ value: Double) -> String {
        guard value > 0 else { return "—" }
        let rate = (1000 / value).formatted(.number.precision(.fractionLength(0)))
        return "\(rate) fps equivalent"
    }
    #endif

    /// The names of the regions, drawn over the points.
    ///
    /// SwiftUI text rather than glyphs in the Metal pass: two dozen labels are nothing to lay out,
    /// they inherit Dynamic Type and the theme for free, and a text renderer in the shader would be
    /// a second typography stack to keep honest. If the label count ever grows past what SwiftUI can
    /// place in a frame, that is the moment to reconsider — not before.
    /// The slice's scale: year ticks, pole names at the plane's edges, and the strip below the axis.
    ///
    /// **This is what turns the slice from an unlabelled chart into a labelled one** (X-5/MR-13).
    /// Everything here projects through the same camera as the points, and the years
    /// (`SemanticMapSliceYears`) stand by the kit's `SemanticMapSlice.y(forYear:scale:)`, the arithmetic
    /// the layout placed each row by, so a tick sits exactly on the row of documents from that year, at
    /// every zoom.
    @ViewBuilder
    private var sliceScaleOverlay: some View {
        if let slice = model.slice, let scale = model.sliceScale {
            GeometryReader { proxy in
                let extent = Float(SemanticAxis.sliceExtent)
                SemanticMapSliceYears(scale: scale, camera: model.camera, size: proxy.size)
                // The poles, at the ends of the axis they define. Which end is which is exactly
                // the thing the unlabelled chart made the reader guess.
                // Side by side along the foot, half the width each, since a volume's name is far wider than the id that
                // stood here (row L176): a long one takes a second line rather than running off the edge.
                let poles = poleNames(slice)
                HStack(alignment: .bottom, spacing: 12) {
                    Text(verbatim: poles.near)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: poles.far)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.caption2.weight(.medium))
                .lineLimit(2)
                .foregroundStyle(.white.opacity(0.85))
                .shadow(color: .black.opacity(0.9), radius: 2)
                .padding(.horizontal, 12)
                .padding(.bottom, 6)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .bottom)
                // The strip's own label, only when something is in it: under the documents' own dates what it holds, in the
                // words Timeline uses for what it leaves out, and in the ticks' color, since a date before 1860 is not
                // missing (row L179). It stands over the middle of the strip, or as near it as the axis card allows, which
                // covers the foot of the near side: at the far edge it stood on the pole's name there and read as one with it.
                // Where the poles' names leave it no room, as on an upright iPhone, the line under the map says it (row L189).
                let gutterAt = SemanticMapLabelLayout.project(
                    SIMD2<Float>(0, SemanticMapModel.sliceGutterY * extent),
                    camera: model.camera, size: proxy.size)
                if let holds = SemanticMapSlice.stripContents(scale) {
                    let above = gutterAt.y - 14
                    // Where the axis stands under the map, no card is over it, and the label keeps to the middle.
                    let near = (axisStandsUnderTheMap ? 12 : Self.axisCardReach + 12) + stripLabelWidth / 2
                    if stripLabelFits, above > 8, above < proxy.size.height - 8 {
                        Text(verbatim: holds)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                            .shadow(color: .black.opacity(0.9), radius: 2)
                            .fixedSize()
                            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { stripLabelWidth = $0 }
                            .position(x: min(max(gutterAt.x, near), proxy.size.width - 12 - stripLabelWidth / 2), y: above)
                    }
                } else if scale.undatedCount > 0, gutterAt.y > 8, gutterAt.y < proxy.size.height - 8 {
                    Text(String(format: String(
                        localized: "semanticMap.slice.gutter %lld",
                        defaultValue: "undated (%lld)"), Int64(scale.undatedCount)))
                        .font(.caption2)
                        .foregroundStyle(.orange.opacity(0.9))
                        .shadow(color: .black.opacity(0.9), radius: 2)
                        .position(x: 44, y: gutterAt.y)
                }
            }
            .allowsHitTesting(false)
        }
    }

    /// The names at the ends of a slice's axis, as the map's foot draws them.
    private func poleNames(_ slice: SemanticAxis) -> (near: String, far: String) {
        ("← \(volumeName(slice.negativeLabel))", "\(volumeName(slice.positiveLabel)) →")
    }

    /// Whether the strip's label has room on the strip, between the names at the ends of the axis (row L189, #2393). It's asked
    /// only where the axis stands under the map: in a wider window the label has the room between the axis's card and the far
    /// name.
    private var stripLabelFits: Bool {
        guard axisStandsUnderTheMap, let slice = model.slice, let scale = model.sliceScale,
              let holds = SemanticMapSlice.stripContents(scale) else { return true }
        let poles = poleNames(slice), half = (page.width - 36) / 2
        let taken = [poles.near, poles.far].reduce(0) { $0 + min(half, SeriesGraphLabels.nameSize($1, at: textSize).width) }
        return page.width - 24 - taken >= SeriesGraphLabels.nameSize(holds, at: textSize).width + 24
    }

    /// How far the axis card can reach from the map's near edge: its widest, and the space before it (`sliceCard`).
    private static let axisCardReach: CGFloat = 340 + 12

    @ViewBuilder
    private var labelOverlay: some View {

        GeometryReader { proxy in
            // A cluster's centre is a coordinate in the MAP's plane. In a slice the same documents
            // sit somewhere else entirely, so a label drawn at that centre names a region that is no
            // longer there — decoration over unrelated coordinates. Hidden rather than recomputed:
            // a slice's x is a projection and its y is a date, and the centroid of a region in that
            // space is a different claim needing its own justification.
            //
            // L189 (#2380): each name is measured at the reader's text size, by which the names keep clear of one another.
            let labels = model.slice == nil
                ? SemanticMapLabelLayout.labels(
                    for: model.labelledClusters, camera: model.camera, size: proxy.size,
                    measure: { [textSize] in SeriesGraphLabels.nameSize($0, at: textSize) })
                : []
            ForEach(labels) { label in
                Text(label.text)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.9), radius: 2)
                    .shadow(color: .black.opacity(0.6), radius: 5)
                    .position(label.position)
                    .allowsHitTesting(false)
            }
        }
        .allowsHitTesting(false)
    }

    /// A ring on the selected document, drawn where the document is rather than where the finger was.
    @ViewBuilder
    private var selectionMarker: some View {
        if let selection = model.selection {
            GeometryReader { proxy in
                let point = SemanticMapLabelLayout.project(
                    selection.position, camera: model.camera, size: proxy.size)
                Circle()
                    .strokeBorder(.white, lineWidth: 2)
                    .frame(width: 18, height: 18)
                    .shadow(color: .black.opacity(0.8), radius: 3)
                    .position(point)
                    .allowsHitTesting(false)
            }
            .allowsHitTesting(false)
        }
    }

    /// Whether this layout is a compact phone width.
    private var isCompactWidth: Bool {
        #if os(iOS)
        return horizontalSizeClass == .compact
        #else
        return false
        #endif
    }

    /// Whether the window is short, as an iPhone held sideways is, a Max among them, whose width isn't compact there.
    private var isShort: Bool {
        #if os(iOS)
        return verticalSizeClass == .compact
        #else
        return false
        #endif
    }

    /// The cards that currently have content, in the stack's own order.
    private var populatedCards: [CompactCard] {
        var cards: [CompactCard] = []
        if !axisStandsUnderTheMap, model.slice != nil || model.poles.negative != nil || model.poles.positive != nil
            || model.axisNotice != nil { cards.append(.axis) }
        if model.selectedRegion != nil { cards.append(.region) }
        if model.selection != nil { cards.append(.selection) }
        if model.lassoResult != nil { cards.append(.lasso) }
        return cards
    }

    /// Says so when a document the reader arrived from has no place on the map.
    ///
    /// **An ordinary outcome, not an error, and the wording carries that** (`SemanticMapCopy.noPoint`). 7,133 of the
    /// app's rows are front matter, chapters' opening pages and other pages that were never embedded, and no document
    /// published since the map was made has a point either. Silence here is the worst option: the reader chose
    /// "On the Map", the map opened on the whole corpus, and nothing said why — indistinguishable
    /// from the routing bugs that preceded this.
    ///
    /// Withdrawn as soon as there is a selection, because a tap has superseded the question.
    @ViewBuilder
    private var revealFailureNotice: some View {
        if revealFailedKey != nil, model.selection == nil {
            let message = SemanticMapCopy.noPoint(mapMadeOn: BundledSemanticMap.index?.generated)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "mappin.slash")
                    .foregroundStyle(FRUSTheme.warningText)
                VStack(alignment: .leading, spacing: 2) {
                    Text(message.title)
                        .font(.caption.weight(.semibold))
                    Text(message.detail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Button {
                    revealFailedKey = nil
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "semanticMap.reveal.notOnMap.dismiss",
                                           defaultValue: "Dismiss"))
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .frame(maxWidth: 340)
            .padding(12)
        }
    }

    /// The action cards as they fit in the map's room, and scrolling there where they don't (row L147, the owner's
    /// answer 676).
    ///
    /// **A ZStack is never shorter than its tallest child**, so the map's room could not be shorter than its card,
    /// and a tall card made the window's whole stack taller than the window: SwiftUI centred what overflowed, so the
    /// header rose under the bar and the controls' last row fell below the screen. Measured on an iPhone 17 under iOS
    /// 27.0 on the code before L147, with a document's card from its rail's *On the Map* (the card lists the
    /// document's neighbours) and the header whole: Meaning's header stood 37 points higher than Timeline's, under the
    /// bar's Done. Opened without a card, the map takes up the slack, so nothing overflowed.
    ///
    /// The plain cards come FIRST, so where they fit they are laid out and placed as they were, at the room's foot;
    /// the scroll view is only the fallback, as `InfoPopoverScrolling` does for an info popover. It is as wide as the
    /// cards, so the map beside them still pans.
    private var cardsInTheMapsRoom: some View {
        ViewThatFits(in: .vertical) {
            cardStack
            ScrollView { cardStack }
                .scrollBounceBehavior(.basedOnSize)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    /// The action cards: all of them at regular width, one at a time at compact (P-13).
    @ViewBuilder
    private var cardStack: some View {
        let populated = populatedCards
        if isCompactWidth, populated.count > 1 {
            VStack(alignment: .leading, spacing: 4) {
                // The pills name what is condensed, so nothing silently disappears — the failure
                // mode the stacking originally existed to prevent, one level up.
                HStack(spacing: 6) {
                    ForEach(populated) { card in
                        Button {
                            activeCompactCard = card
                        } label: {
                            Label(compactCardName(card), systemImage: compactCardIcon(card))
                                .font(.caption2)
                                .labelStyle(.titleAndIcon)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                        .tint(resolvedCompactCard == card ? .accentColor : .secondary)
                    }
                }
                .padding(.horizontal, 12)
                switch resolvedCompactCard {
                case .axis: sliceCard
                case .region: regionCard
                case .selection: selectionCard
                case .lasso: lassoCard
                case nil: EmptyView()
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 0) {
                sliceCard
                regionCard
                selectionCard
                lassoCard
            }
        }
    }

    /// The card compact width shows: the reader's explicit pick if it still has content, else the
    /// newest interaction (last in stack order).
    private var resolvedCompactCard: CompactCard? {
        let populated = populatedCards
        if let chosen = activeCompactCard, populated.contains(chosen) { return chosen }
        return populated.last
    }

    /// A pill's name.
    private func compactCardName(_ card: CompactCard) -> String {
        switch card {
        case .axis: return String(localized: "semanticMap.card.axis", defaultValue: "Axis")
        case .region: return String(localized: "semanticMap.card.region", defaultValue: "Region")
        case .selection: return String(localized: "semanticMap.card.selection",
                                       defaultValue: "Selection")
        case .lasso: return String(localized: "semanticMap.card.lasso", defaultValue: "Lasso")
        }
    }

    /// A pill's glyph.
    private func compactCardIcon(_ card: CompactCard) -> String {
        switch card {
        case .axis: return "arrow.left.and.right"
        case .region: return SemanticGlyph.clusters
        case .selection: return "hand.point.up.left"
        case .lasso: return "lasso"
        }
    }

    /// The axis the corpus is laid out along, and the way back to the map.
    ///
    /// **This is the only exit from a slice, and for one release there was none.** `clearSlice` was
    /// written when the slice was, and nothing ever called it: picking two poles re-laid the corpus,
    /// hid the region labels, and left closing the window as the only way back — on a surface that
    /// had already shipped four controls which drew correctly and did nothing. The card also makes
    /// the *half-set* state visible, which nothing else did: after "Axis: from here" the reader is
    /// one pole in with no indication of it anywhere on screen.
    ///
    /// **On an iPhone a whole slice's card is a line under the map** (``axisLine``, row L189, #2393). As wide as the map
    /// there, the card stood over the slice's lower third, the names of its two volumes and what its strip holds.
    @ViewBuilder
    private var sliceCard: some View {
        if !axisStandsUnderTheMap, model.slice != nil || model.poles.negative != nil {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Label(String(localized: "semanticMap.axis.title", defaultValue: "Axis"),
                          systemImage: "arrow.left.and.right")
                        .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 12)
                    Button {
                        model.clearSlice(yearForVolume: yearForVolume, reapplyLens: applyLens)
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "semanticMap.axis.clear",
                                               defaultValue: "Clear axis and return to the map"))
                }
                if let slice = model.slice {
                    Text(verbatim: "\(volumeName(slice.negativeLabel)) → \(volumeName(slice.positiveLabel))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    axisBackButton
                } else if let axis = model.sliceAwaitingDates {
                    // L179: both poles are in, and the slice waits for the documents' dates.
                    Text(verbatim: "\(volumeName(axis.negativeLabel)) → \(volumeName(axis.positiveLabel))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    readingDatesLine
                } else if let pole = model.poles.negative ?? model.poles.positive {
                    // One pole in. Say so, and say what the second one costs.
                    Text(verbatim: volumeName(pole))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(localized: "semanticMap.axis.needsSecondPole.v2",
                                defaultValue: "Select a document in a different volume and choose \u{201C}…to here.\u{201D} The map will then display every document in the series by where it falls between your chosen documents’ enclosing volumes."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let notice = model.axisNotice {
                    Text(notice)
                        .font(.caption)
                        .foregroundStyle(FRUSTheme.warningText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .frame(maxWidth: Self.axisCardReach - 12)
            .padding(.horizontal, 12)
            .padding(.top, 12)
        }
    }

    /// Whether a slice's way back stands under the map and not over it: on an iPhone, upright or held sideways, and in an
    /// iPad's narrow window, once the slice is drawn. The slice's foot names its two volumes there, so the line gives the way
    /// back alone. While one end is set, and where an end is refused, the card says so over the map.
    private var axisStandsUnderTheMap: Bool {
        (isCompactWidth || isShort) && model.slice != nil && model.axisNotice == nil
    }

    /// The way back from a slice, under it on an iPhone (row L189, #2393).
    private var axisLine: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                Label(String(localized: "semanticMap.axis.title", defaultValue: "Axis"), systemImage: "arrow.left.and.right")
                    .font(.caption.weight(.semibold))
                    .fixedSize()
                Spacer(minLength: 12)
                axisBackButton.fixedSize()
            }
            axisBackButton.frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(.bar)
    }

    /// *Back to the map*, on the axis's card and its line.
    private var axisBackButton: some View {
        Button(String(localized: "semanticMap.axis.back", defaultValue: "Back to the map")) {
            model.clearSlice(yearForVolume: yearForVolume, reapplyLens: applyLens)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    /// A tapped region: how big it is, and when it is (UI review F-29 / M-21).
    ///
    /// **This card is what gives `eraCounts` a reader.** The artifact has carried a per-region era
    /// histogram since the map shipped, stored — in its own words — "so a cluster tooltip can say
    /// *when* as well as *what*", and until now nothing in the app read it. The region names told
    /// you what a cluster is about; nothing told you which decades it came from, which is often
    /// the more interesting half (`mikolajczyk, soviet, polish, stalin` is 1,552 documents from
    /// 1900–1944 and 830 from 1945–1990; `bolshevik, siberia, petrograd, kolchak` is 3,215 of
    /// 3,220 pre-war).
    ///
    /// **Both examples were re-chosen on 2026-09-10, not re-counted**, and the reason is the rule
    /// §14.10 of the Agentic Guide states: cluster ids and their labels re-mint on every relayout.
    /// The pair this named before — `shah iran iranian mosadeq` and `nanking shanghai hankow
    /// chinese` — do not exist in the 2026-09-09 artifact under those labels, so their counts could
    /// not be bumped, only replaced. Quote a label matched on WHOLE terms and its `documentCount`,
    /// never an id.
    ///
    /// Two rules the rows follow, both of which look like fussiness and are not:
    ///
    /// - **Only the eras present are drawn.** Iterating `CoverageEra.allCases` would print a
    ///   permanently empty "1991–present" on every card in the shipped artifact, and an era row
    ///   reading zero is a claim about the corpus rather than an absence of data.
    /// - **A key that is not a `CoverageEra` is kept, not dropped.** The generator emits
    ///   `"unknown"` for a volume with no parseable coverage year, and `"3"` becomes reachable the
    ///   moment a post-1991 volume enters the manifest. Dropping either would make the rows stop
    ///   summing to the headline without saying why.
    @ViewBuilder
    private var regionCard: some View {
        if let region = model.selectedRegion {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Label(String(localized: "semanticMap.region.title", defaultValue: "Region"),
                          systemImage: SemanticGlyph.clusters)
                        .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 12)
                    Button {
                        model.clearRegion()
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .controlHelp(
                        String(localized: "semanticMap.region.clear", defaultValue: "Dismiss region"),
                        detail: String(localized: "semanticMap.region.clear.help",
                                       defaultValue: "Closes this region’s card"),
                        systemImage: "xmark.circle.fill")
                }
                // The region's own words. `verbatim` because these are corpus tokens, not UI copy.
                Text(verbatim: region.terms.prefix(3).joined(separator: " "))
                    .font(.callout.weight(.medium))
                Text(regionCountSummary(region))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                // **What a region is, and what its name is not.**
                //
                // The complement of the slice introduction on the selection card, and the pair is
                // the point: a slice is a contrast the reader *proposes*, a region is a grouping the
                // corpus *produced* without being asked. Saying so is what makes the two features
                // legible as different tools rather than two ways of colouring the same dots.
                //
                // The second sentence is the load-bearing one. These names are the most distinctive
                // words in a SAMPLE of each region's documents — c-TF-IDF over up to 300 of them —
                // and they are not subject headings, were not chosen by an editor, and do not mean
                // every document in the region is about them. A reader who takes "maize cottonseed
                // oversea" for a topic label will over-read every region on the map.
                //
                // The last says where else the groups are, which Browse calls clusters (row L172, the
                // owner's answer 745); its list says that the map draws them.
                Text(String(
                    localized: "semanticMap.region.whatItIs",
                    defaultValue: "A region is a group the corpus fell into on its own — documents whose meaning an AI model detected to be alike, found by mathematical clustering rather than chosen by a human editor. Its name reflects the most distinctive words in a sample of those documents. It is NOT a subject heading, so read it as a hint at what the group is about rather than a claim about every document in it. Browse lists the same groups under Clusters."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(regionEraRows(region), id: \.label) { row in
                    HStack(spacing: 6) {
                        Text(verbatim: row.label)
                            .font(.caption2)
                        Spacer(minLength: 8)
                        Text(verbatim: row.count)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                Text(String(localized: "semanticMap.region.eraCaveat",
                            defaultValue: "A document counts in the era its volume covers, not by its own date."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                // The lasso could carry a set off the map and a region could not, which left the
                // reader tracing a shape by hand around a group the artifact had already decided.
                if let saved = savedRegionCorpusName {
                    Text(SemanticMapPlateScope.insideQuotes(String(
                        format: String(localized: "semanticMap.region.saved %@",
                                       defaultValue: "Saved as “%@”. Find it under Working Corpora, where it can scope a search."),
                        saved)))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Button(String(localized: "semanticMap.region.save",
                                  defaultValue: "Save as Working Corpus")) {
                        if let capture = model.regionCapture() {
                            savedRegionCorpusName = saveWorkingCorpus(capture)
                            regionCaptureTruncation = capture.isTruncated ? capture : nil
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                if let truncated = regionCaptureTruncation {
                    Text(SemanticMapCopy.regionCutShort(truncated, volumeName: volumeName))
                        .font(.caption2)
                        .foregroundStyle(FRUSTheme.warningText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .frame(maxWidth: 340)
            .padding(.horizontal, 12)
            .padding(.top, 12)
            // A new region is a new capture: without this the previous region's "Saved as …" line
            // stays on screen over a different set, which reads as having saved this one.
            .onChange(of: region.id) { _, _ in
                savedRegionCorpusName = nil
                regionCaptureTruncation = nil
            }
        }
    }

    /// The region's size, with the in-scope number beside it when a scope is on.
    ///
    /// The two counts come from different places on purpose: the headline is the artifact's
    /// whole-corpus `documentCount`, which is what the era rows below add up to, while the
    /// in-scope figure is read from `scope.regionCounts`. `labelledClusters` and `listedClusters` count a
    /// region and its eras in the scope, for the names on the map, the table and VoiceOver's list; this
    /// card is the region's own, in the series.
    ///
    /// Both go through `.formatted()` (#1374): 57 of the 171 regions carry 1,000 documents or
    /// more, and region 29 read "3803 documents in the series".
    private func regionCountSummary(_ region: SemanticMapArtifacts.Cluster) -> String {
        SemanticMapRegionRows.countSummary(
            documentCount: region.documentCount,
            inScope: model.scope?.regionCounts[UInt16(clamping: region.id)])
    }

    /// The era rows, in era order, keeping any key the app does not recognise.
    ///
    /// Delegates to `SemanticMapRegionRows` so the rule is testable — see that type for why.
    private func regionEraRows(_ region: SemanticMapArtifacts.Cluster)
        -> [SemanticMapRegionRows.Row] {
        SemanticMapRegionRows.eraRows(region)
    }

    /// The ten documents nearest in meaning to the selected point's.
    ///
    /// **Reuses `SemanticSimilarityGenerator`, which is the answer to "does the Related Documents
    /// axis provide this path".** It does, and taking it whole rather than re-deriving the funnel
    /// means a neighbour here is a neighbour there: the same Tier-1 Hamming candidates over all
    /// 314,616 documents, the same exact int8 rerank, the same tie-breaks, the same shard fetches
    /// queued for next time. A second implementation would be a second thing to drift.
    ///
    /// **What it inherits is a fence, and the map is exactly where that matters.** The generator
    /// scores against Tier-2 shards and *drops* a candidate whose shard is absent rather than
    /// ranking it by Hamming — raw binary recalled 0.53 of the exact top ten at 256, where the
    /// shipped 512-width funnel recalls 0.851, and the two are
    /// different scales, so a mixed list would be sorted by a number meaning different things in
    /// different rows. On a map that draws the whole published series including volumes the reader
    /// does not have, that means this list is drawn from a **subset of what is on screen**, and the
    /// caption says so. Silently presenting it as "the ten nearest" would be the map's most
    /// confident lie. With nothing to list, `SemanticMapNearest` says which of three things is so.
    @ViewBuilder
    private func nearestSection(for selection: SemanticMapPicking.Selection) -> some View {
        Divider().padding(.vertical, 2)
        if neighboursLoading {
            HStack(spacing: 6) {
                ProgressView().controlSize(.mini)
                Text(String(localized: "semanticMap.nearest.loading",
                            defaultValue: "Finding nearest documents…"))
                    .font(.caption2).foregroundStyle(.secondary)
            }
        } else if !neighbours.isEmpty {
            nearestHeader
            ForEach(Array(neighbours.enumerated()), id: \.offset) { _, candidate in
                Button {
                    model.reveal(documentKey: "\(candidate.key.volumeId)/\(candidate.key.documentId)",
                                 isReadable: isReadable)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(verbatim: candidate.record.header)
                            .font(.caption2)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 6)
                        Text(String(
                            format: String(localized: "semanticMap.nearest.score %lld",
                                           defaultValue: "%lld%%"),
                            Int64((candidate.strength * 100).rounded())))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
            Text(String(localized: "semanticMap.nearest.fence",
                        defaultValue: "This list covers only volumes you’ve indexed that have a match file on this device. The series may hold nearer documents."))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } else if let absence = neighboursAbsence, neighboursAnchor == selection.row {
            // The sentence says "this list", so it stands under the list's name.
            nearestHeader
            Text(AttributedString(markdownBody: SemanticMapNearest.text(absence)))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The list's name.
    private var nearestHeader: some View {
        Text(String(localized: "semanticMap.nearest.header", defaultValue: "Nearest in meaning"))
            .font(.caption.weight(.semibold))
    }

    /// What a look for the nearest documents answers: for which point, over which match files and indexed volumes. A
    /// change in any of them starts the card's task again, and cancels one under way.
    private struct NearestQuestion: Hashable {
        /// The selected document's row.
        let row: Int
        /// Moves on when a match file may have come or gone (`AppState.semanticShardsGeneration`).
        let files: Int
        /// How many volumes are indexed.
        let indexedVolumes: Int
    }

    /// Looks for the nearest documents to a selection, and again when what the list was short of may have come.
    private func loadNeighbours(for selection: SemanticMapPicking.Selection) async {
        if neighboursAnchor == selection.row, neighboursAnswered {
            // Files come in bunches, and each starts this task again, so only the last of a bunch gets past here.
            guard (try? await Task.sleep(for: .milliseconds(300))) != nil, await looksForNeighboursAgain() else { return }
        } else if neighboursAnchor != selection.row {
            neighbours = []
            neighboursAbsence = nil
            neighboursAwaited = []
            neighboursAnswered = false
            neighboursAnchor = selection.row
        }
        neighboursLoading = neighbours.isEmpty
        defer { neighboursLoading = false }
        await findNeighbours(for: selection)
    }

    /// Whether a file or a volume the list waits for has come (`SemanticMapNearest.looksAgain`).
    private func looksForNeighboursAgain() async -> Bool {
        let here = Set(await appState.semanticShardStore?.volumeIDsOnDisk() ?? [])
        let failed = Set(await appState.semanticShardFetcher?.recordedFailures.keys.map { $0 } ?? [])
        return SemanticMapNearest.looksAgain(isEmpty: neighbours.isEmpty, absence: neighboursAbsence,
                                             awaited: neighboursAwaited, here: here, failed: failed)
    }

    /// Runs the query and takes what it finds, asking for each match file it was short of.
    private func findNeighbours(for selection: SemanticMapPicking.Selection) async {
        let requests = SemanticMapNearest.Requests()
        // A look cut short by a file's arrival answers nothing, and the task that cut it looks again.
        guard let pool = try? await SemanticSimilarityGenerator().candidates(
            for: DocumentKey(volumeId: selection.volumeID, documentId: selection.documentID),
            anchorYear: nil,
            limit: Self.nearestCount,
            // Unscoped on purpose: a map scope narrows what is DRAWN, and a reader asking what a
            // document is nearest to is asking about the corpus, not about their current view.
            scopeVolumeIds: nil,
            appState: appState,
            requestShard: { requests.add($0) }) else { return }
        // Each file is asked for here rather than by the query, whose request answers nothing: this one says whether a
        // download is under way for it. One still on its way from the last look isn't asked for twice: a second request
        // ends at once, which counts as a file that may have come, and would start this look again.
        let failed = Set(await appState.semanticShardFetcher?.recordedFailures.keys.map { $0 } ?? [])
        // Only while the reader has not moved on: an await here can outlive the selection.
        guard neighboursAnchor == selection.row else { return }
        neighboursAwaited.formIntersection(requests.volumes)
        neighboursAwaited.subtract(failed)
        for volumeID in requests.volumes where !neighboursAwaited.contains(volumeID) {
            // Cut short, it leaves the rest to the task that cut it, with what it asked for on record.
            guard !Task.isCancelled else { return }
            guard await appState.requestSemanticShardForSearch(volumeID) else { continue }
            guard neighboursAnchor == selection.row else { return }
            neighboursAwaited.insert(volumeID)
        }
        guard neighboursAnchor == selection.row else { return }
        neighbours = pool.candidates
        neighboursAbsence = neighbours.isEmpty
            ? SemanticMapNearest.absence(indexedVolumes: appState.indexedVolumeIds.count, wanted: requests.volumes,
                                         underWay: neighboursAwaited)
            : nil
        neighboursAnswered = true
    }

    /// How many neighbours the card offers.
    static let nearestCount = 10

    /// What the reader tapped, and what they can do about it.
    ///
    /// An **overlay, never a sheet**: a SwiftUI sheet on macOS does not composite the Metal layer
    /// underneath it, which is what made this whole screen blank for two sessions. Anything that
    /// covers the map has to be drawn over it in the same window.
    @ViewBuilder
    private var selectionCard: some View {
        if let selection = model.selection {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    // The volume's TITLE, not its id (X-4/MR-14): the artifact carries no
                    // per-document titles, so "volume title · Doc id" is the honest ceiling — but
                    // `frus1969v12 · d45` was developer-speak the scope bar on the same screen
                    // already knew better than. Raw ids drop to the caption below.
                    Text(verbatim: selectionHeadline(for: selection))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                    Spacer(minLength: 12)
                    Button {
                        model.clearSelection()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "semanticMap.selection.dismiss",
                                               defaultValue: "Dismiss"))
                }
                Text(verbatim: "\(selection.volumeID) · \(selection.documentID)")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                if let region = selection.regionName {
                    Text(verbatim: region)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    // L79: the region is a cluster on Browse's Semantic Clusters axis, which lists its documents.
                    if canHandOff, let cluster = browseCluster(for: selection) {
                        Button(String(localized: "semanticMap.selection.showInBrowse",
                                      defaultValue: "Show Cluster in Browse")) {
                            openBrowseCluster(cluster)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .accessibilityIdentifier(Self.showClusterInBrowseIdentifier)
                    }
                } else {
                    Text(String(localized: "semanticMap.selection.betweenRegions",
                                defaultValue: "Between regions"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                // **What a slice adds, said where a slice is started.**
                //
                // The map and the slice answer different questions, and until now the app said so
                // nowhere a reader would meet it — the onboarding section explains the mechanism,
                // and slices are reachable only from this card. The distinction is the whole reason
                // the feature exists: the map's plane has no nameable direction (UMAP preserves
                // local similarity; "left" means nothing, and the surface caveat says as much),
                // whereas a slice's horizontal IS a direction the reader chose and can state.
                //
                // The second sentence is the one that keeps this honest, and it is not decoration.
                // **Any two differing volumes produce a slice, and every document lands somewhere on
                // it.** The picture is equally tidy whether the contrast is real or arbitrary, so a
                // smooth spread is not evidence of anything — the map cannot invite that error
                // because it offers no axis to over-read, and the slice can. A reader told only what
                // a slice shows, and not what it will show regardless, is worse off than before.
                if model.slice == nil {
                    Text(String(
                        localized: "semanticMap.axis.whatItAdds",
                        defaultValue: "On the map no direction has a meaning. A slice gives one that does: left to right becomes how far each document “leans” between two volumes you pick, with time running up the side. Any two volumes should produce a spread, so read it as a contrast you are interested in investigating — not one the corpus found."))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Poles come from tapped documents, so the control lives on the selection card.
                HStack(spacing: 8) {
                    Button(String(localized: "semanticMap.axis.poleFrom",
                                  defaultValue: "Axis: from here")) {
                        model.setPole(volumeID: selection.volumeID, isPositive: false,
                                      yearForVolume: yearForVolume,
                                      reapplyLens: applyLens)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    Button(String(localized: "semanticMap.axis.poleTo",
                                  defaultValue: "…to here")) {
                        model.setPole(volumeID: selection.volumeID, isPositive: true,
                                      yearForVolume: yearForVolume,
                                      reapplyLens: applyLens)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(model.poles.negative == nil)
                }
                nearestSection(for: selection)
                if selection.isDownloaded {
                    openButton(for: selection)
                } else {
                    // The map draws the whole corpus; this device holds part of it. Saying so beats
                    // an Open button that fails.
                    Text(String(localized: "semanticMap.selection.notDownloaded",
                                defaultValue: "This volume is not on this device."))
                        .font(.caption)
                        .foregroundStyle(FRUSTheme.warningText)
                }
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .frame(maxWidth: 320)
            .padding(12)
            .task(id: NearestQuestion(row: selection.row, files: appState.semanticShardsGeneration,
                                      indexedVolumes: appState.indexedVolumeIds.count)) {
                await loadNeighbours(for: selection)
            }
        }
    }

    /// The card's headline: the volume's shown title (`displayTitle`) with the document id, ids as fallback.
    /// - Parameter selection: The selected document.
    /// - Returns: E.g. "Vietnam, January–August 1968 · Doc d45".
    private func selectionHeadline(for selection: SemanticMapPicking.Selection) -> String {
        let title = appState.manifestStore.entry(forVolumeId: selection.volumeID)?.displayTitle
        guard let title, !title.isEmpty else {
            return "\(selection.volumeID) · \(selection.documentID)"
        }
        return "\(title) · \(selection.documentID)"
    }

    /// The action that opens the selected document, per platform.
    ///
    /// - Parameter selection: The selected document.
    /// - Returns: The button.
    @ViewBuilder
    private func openButton(for selection: SemanticMapPicking.Selection) -> some View {
        #if os(macOS)
        // Routed through provenance, like Cross-Reference Analytics and the corpus browser, NOT
        // minted directly the way Citation Lookup does. This started as a direct
        // `openWindow(value: DocumentWindowID(...))` "matching Citation Lookup", which left
        // `ToolWindowID.semanticAnalytics` written by both launchers and read by nobody — a binding
        // that documented a route it did not take. Routing keeps the property that comment was
        // reaching for (the map is its own window, so it stays put either way) and additionally puts
        // the document where the reader launched the map from; with no live host, `openDocument`
        // mints the standalone window itself. L93: under the document's heading, read from the index
        // (`openInReader`), where it carried the card's headline, the volume's title, as the window's centre.
        Button(String(localized: "semanticMap.selection.open", defaultValue: "Open Document")) {
            openInReader(volumeID: selection.volumeID, documentID: selection.documentID)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.small)
        #else
        // `navigationDestination(item:)` driven from state, NOT a value-based `NavigationLink`.
        // Measured when the map was still a pushed destination of the Settings stack: with the link,
        // the destination was registered by a view that was itself a pushed destination, and the push
        // did not stick — the document was built (the log shows its WebKit content loading) and the
        // reader stayed on the map. The map now has a stack of its own, so that particular
        // registration race is gone, but the state-driven form is kept: it is the shape that was
        // actually verified to push, and re-testing a link to save one binding buys nothing. L93: `openInReader`
        // sets that state, under the document's heading read from the index.
        Button(String(localized: "semanticMap.selection.open", defaultValue: "Open Document")) {
            openInReader(volumeID: selection.volumeID, documentID: selection.documentID)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.small)
        #endif
    }

    /// The lasso as it is drawn.
    @ViewBuilder
    private var lassoOverlay: some View {
        if model.lassoPath.count > 1 {
            Path { path in
                path.addLines(model.lassoPath)
                path.closeSubpath()
            }
            .stroke(.white, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            // Closed while drawing, because containment is decided against the closed shape — showing
            // an open stroke would let the reader believe a gap excludes what it does not.
            .background(
                Path { path in
                    path.addLines(model.lassoPath)
                    path.closeSubpath()
                }
                .fill(.white.opacity(0.10)))
            .allowsHitTesting(false)
        }
    }

    /// What the lasso caught, and what can be done with it.
    @ViewBuilder
    private var lassoCard: some View {
        if let result = model.lassoResult {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(verbatim: result.total == 0
                         ? String(localized: "semanticMap.lasso.emptyInScope",
                                  defaultValue: "Nothing in scope here")
                         : Self.documentCount(result.total))
                        .font(.subheadline.weight(.semibold))
                    Spacer(minLength: 12)
                    Button {
                        model.clearLasso()
                        savedCorpusName = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "semanticMap.lasso.dismiss",
                                               defaultValue: "Dismiss"))
                }
                if !result.regionNames.isEmpty {
                    Text(verbatim: result.regionNames.joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                // **The one capture in the app whose MEMBERSHIP is a model's opinion** (wave PV-4).
                // The documents are FRUS's; what is not FRUS's is the fact that these particular
                // ones are together — they are near each other because the model placed them there.
                // A reader who later writes "these documents form a cluster" is reporting the app's
                // reading of the language, and the corpus this button makes carries only its
                // `sourceDescription` afterwards, "Semantic map selection" and what the map was
                // showing, which names the mechanism without saying it is a model.
                //
                // Placed above the Save button on the same reasoning the truncation note beside it
                // gives: say it before the corpus is made, not only in its provenance afterwards.
                if result.total > 0 {
                    ProvenanceChip(source: .appModel)
                }
                if result.isTruncated {
                    // Say it before the corpus is made, not only in its provenance afterwards.
                    Text(verbatim: SemanticMapCopy.lassoCutShort(result, volumeName: volumeName))
                        .font(.caption)
                        .foregroundStyle(FRUSTheme.warningText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // **A lasso is the first capture path that can enclose documents this device cannot
                // search.** Every corpus before it came from a search result set, so its members
                // were indexed by construction; the map draws all 553 volumes. Applying a corpus
                // silently narrows to the indexed keys, and one with none is refused outright — so
                // the coverage is stated here, at capture, rather than discovered later in Search.
                if result.total > 0 {
                    Text(verbatim: coverage(for: result).coverageDescription)
                        .font(.caption)
                        .foregroundStyle(StatusLineStyle(isWarning: !coverage(for: result).isComplete))
                } else {
                    Text(String(localized: "semanticMap.lasso.emptyInScope.detail",
                                defaultValue: "Everything you drew around is outside the current scope. Widen the scope, or draw around the colored documents."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if result.total == 0 {
                    EmptyView()
                } else if let saved = savedCorpusName {
                    Label(saved, systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                } else {
                    Button(String(localized: "semanticMap.lasso.save",
                                  defaultValue: "Save as Working Corpus")) {
                        savedCorpusName = saveWorkingCorpus(result)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .frame(maxWidth: 340)
            .padding(12)
        }
    }

    /// How much of a lasso this device could actually search.
    ///
    /// Uses `WorkingCorpusResolver` rather than counting volumes here, so the number shown at capture
    /// is produced by the same code that decides what a corpus searches when it is applied. Two
    /// implementations of "reachable" would eventually disagree, and the reader would be told one
    /// number and given the other.
    ///
    /// - Parameter result: What the lasso enclosed.
    /// - Returns: The resolution against this device's index.
    private func coverage(for result: SemanticMapPicking.LassoResult) -> WorkingCorpusResolution {
        WorkingCorpusResolver(indexedVolumeIds: appState.indexedVolumeIds)
            .resolve(WorkingCorpus(name: "", documentKeys: result.documentKeys))
    }

    /// Creates a working corpus from a lasso and returns its name.
    ///
    /// - Parameter result: What the lasso enclosed.
    /// - Returns: The corpus name, or `nil` when the save failed.
    private func saveWorkingCorpus(_ result: SemanticMapPicking.LassoResult) -> String? {
        // Names are NOT unique by design, and both `SearchFilterView` and `SettingsView` look
        // corpora up BY NAME — so two lassos over the same regions must not produce the same string.
        // The capture time disambiguates them and is also the most useful thing to see in a list.
        // The name and the description are the kit's (`SemanticMapCapture`).
        let name = SemanticMapCapture.corpusName(regionNames: result.regionNames,
                                                 stamp: SemanticMapCapture.stamp(for: Date()))
        let corpus = WorkingCorpus(
            name: name,
            documentKeys: result.documentKeys,
            // No query produced this set, and `sourceQuery` exists so a corpus can be re-derived by
            // hand. A lasso cannot be, so claiming one would be worse than leaving it empty.
            sourceQuery: nil,
            // Names the scope, when there was one. A corpus captured from a scoped map holds only
            // that scope's documents, and its provenance is the one place that fact survives after
            // the map is closed — without it, two lassos over the same region under two different
            // scopes are indistinguishable in the corpora list. Named by its kind, as a figure's
            // plate names it: a tag and a collection can share a name (the owner's answer 738).
            sourceDescription: SemanticMapCapture.sourceDescription(scope: plateScope),
            indexedVolumeCountAtCapture: appState.indexedVolumeIds.count,
            wasTruncatedAtCapture: result.isTruncated,
            totalMatchCountAtCapture: result.total)
        modelContext.insert(corpus)
        do {
            try modelContext.save()
        } catch {
            #if DEBUG
            print("[SemanticMapSpikeView] working corpus save failed: \(error)")
            #endif
            return nil
        }
        return name
    }

    /// "1 document" / "12,067 documents", through `CountCopy`.
    ///
    /// This comment used to say "localised for plurals", which the `%lld` it described never was:
    /// it printed "1 documents" and an ungrouped number (#1374).
    /// - Parameter count: How many.
    /// - Returns: The phrase.
    private static func documentCount(_ count: Int) -> String {
        CountCopy.documents(count)
    }

    /// The message shown when there is nothing to draw.
    @ViewBuilder
    private var unavailableOverlay: some View {
        if let message = model.unavailable {
            // "Map unavailable" was also the headline while the artifact was still loading, which
            // reads as a failure for a state that resolves on its own a moment later. The pending
            // case gets a progress view instead; only a real refusal gets the headline.
            if model.isLoadingArtifact {
                ProgressView { Text(verbatim: message) }
                    .controlSize(.large)
                    .padding(24)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            } else {
                ContentUnavailableView(
                    SemanticMapCopy.unavailableTitle,
                    systemImage: "map",
                    description: Text(message))
                .background(.regularMaterial)
            }
        }
    }

    /// The volumes the map is drawing brightly, and the doors that choose them.
    ///
    /// **The same `AnalyticsScopeBar` the rest of the analytics family uses**, with the same
    /// administration menu Archival Analytics puts beside it — so a reader who has scoped a word
    /// cloud to the Nixon volumes or to a detected topic already knows this control, and can put the
    /// *same* segment on the map to see where its language actually sits. That comparison is the
    /// feature: a subseries is an editorial fact, a detected topic is a subject fact, an
    /// administration is a political fact, and the map is the only surface that can show all three
    /// against a layout none of them produced.
    ///
    /// The population is the **series**, not the reader's library — `SemanticVectorIndex.volumes`,
    /// the 553 the artifact covers — for the reason Archival Analytics gives: this derivation is
    /// bundled and is honest with nothing downloaded. The `availability` lens is where the library
    /// enters, and it stays a lens rather than becoming a scope.
    ///
    /// - Parameter inSheet: Whether they stand in the sheet that a folded page opens (row L189), where at an accessibility
    ///   text size each has a row of its own and its words whole.
    @ViewBuilder
    private func scopeControls(inSheet: Bool) -> some View {
        let scopable = scopableVolumeIds
        if !scopable.isEmpty {
            // L77: the reader's own sets, *Your Research*, beside *Administration*. Three layouts, widest first: one row;
            // the bar above the two menus; and, at the largest text sizes, each on a row of its own. L179: *Dates* joins
            // them without a row of its own in any of the three.
            let bar = scopeBar(scopable)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { if !showsDates { scopeBarWidth = $0 } }
                .frame(width: holdsStill ? scopeBarWidth : nil, alignment: .leading)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    bar; administrationMenu(scopable); readerSetsMenu; datesButton()
                    Spacer(minLength: 0)
                }
                VStack(alignment: .leading, spacing: 8) {
                    bar
                    HStack(spacing: 8) { administrationMenu(scopable); readerSetsMenu; datesButton() }
                }
                if inSheet {
                    VStack(alignment: .leading, spacing: 8) {
                        bar; administrationMenu(scopable); readerSetsMenu; datesButton()
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) { bar; datesButton(showsName: false) }
                        administrationMenu(scopable); readerSetsMenu
                    }
                }
            }
            // Along the leading edge with what stands under them, where the two stacked layouts stood in the middle.
            .frame(maxWidth: .infinity, alignment: .leading)
            .coordinateSpace(.named(Self.scopeRowSpace))
            // From the row, and not from the button (`showsDates`).
            .popover(isPresented: $showsDates, attachmentAnchor: .rect(.rect(datesButtonFrame)),
                     arrowEdge: Self.datesArrowEdge) {
                SemanticMapDatesPicker(range: scopeDateRange, line: dateRangeScopeSentence,
                                       leavesSomeOut: (model.readersScope?.leftOutDocumentCount ?? 0) > 0,
                                       isSheet: isCompactWidth,
                                       choose: { applyDates($0) }, clear: { applyScope(nil, label: nil) })
            }
            if showsScopeLine, !holdsStill || scopeLineHeight > 0 {
                scopeLine(scopable)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { if !showsDates { scopeLineHeight = $0 } }
                    .frame(height: holdsStill ? scopeLineHeight : nil, alignment: .top)
            }
        }
    }

    /// Whether the row and the line under it hold still (row L179): while *Dates* is open in a popover, where a range's
    /// longer name would move the button sideways and its line would lift the row, and the panel would slide out from under
    /// the calendar a reader is choosing in. The panel says what the range holds meanwhile, and the controls take the
    /// range's name and line as it closes. An iPhone's sheet covers them.
    private var holdsStill: Bool { showsDates && !isCompactWidth }

    /// Whether a line under the row says what the scope holds.
    private var showsScopeLine: Bool {
        scopeRecord != nil || model.isReadingTermDates || model.readersScope != nil || model.hasUnappliedScope
    }

    /// The line under the row, for each kind of scope.
    @ViewBuilder
    private func scopeLine(_ scopable: Set<String>) -> some View {
        if scopeRecord != nil {
            readerSetCaption
        } else if model.isReadingTermDates {
            readingDatesLine
                .frame(maxWidth: .infinity, alignment: .leading)
        } else if let sentence = termScopeSentence ?? dateRangeScopeSentence {
            // L97: a president's term, which names the documents dated in it and never whole volumes; and L179: a range
            // of dates, which does the same.
            Text(verbatim: sentence)
                .font(.caption2)
                .foregroundStyle(StatusLineStyle(isWarning: (model.readersScope?.documentCount ?? 0) == 0))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(Self.scopeCaptionIdentifier)
        } else if let scope = model.readersScope {
            // The denominator, always. A reader looking at a scoped map is looking at a subset
            // whose size they cannot see — most of the screen is still the corpus — and "12
            // volumes" alone would let a scope that resolved to almost nothing look the same as
            // one that resolved to a subseries.
            Text(verbatim: Self.scopeSummary(documents: scope.documentCount,
                                             volumes: scope.volumeCount,
                                             ofVolumes: scopable.count))
                .font(.caption2)
                .foregroundStyle(StatusLineStyle(isWarning: scope.documentCount == 0))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(Self.scopeCaptionIdentifier)
        } else if model.hasUnappliedScope {
            notAppliedCaption
        }
    }

    /// The identifier of the line under the controls that says what a scope holds, for either grain (L77's UI test).
    static let scopeCaptionIdentifier = "semanticMap.scope.caption"

    /// What the map shows while a scope is asked for and cannot be applied: the map has not loaded.
    ///
    /// The chip is driven by view state and will show the scope's name whatever the model did with it. When the map is
    /// not there to be masked, say so rather than letting the name imply a map that is filtered.
    private var notAppliedCaption: some View {
        Text(String(localized: "semanticMap.scope.notApplied",
                    defaultValue: "The map is not loaded, so this scope is not applied yet."))
            .font(.caption2)
            .foregroundStyle(FRUSTheme.warningText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The line under the controls for a scope of the reader's own documents (L77): the kit's sentence
    /// (`SemanticMapColouring.scopeSummary(reading:mask:indexedVolumeIDs:locale:)`), which names the set's documents and not whole volumes,
    /// says how many have no point on the map, and for a search the volumes it ran over; or, while a search reads the
    /// set, that it is running.
    @ViewBuilder
    private var readerSetCaption: some View {
        if let sentence = readerSetScopeSentence {
            Text(verbatim: sentence)
                .font(.caption2)
                .foregroundStyle(StatusLineStyle(isWarning: (model.readersScope?.documentCount ?? 0) == 0))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(Self.scopeCaptionIdentifier)
        } else if scopeReading == nil {
            HStack(spacing: 6) {
                ProgressView().controlSize(.mini)
                Text(String(localized: "semanticMap.scope.set.searching",
                            defaultValue: "Running the saved search…"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if model.hasUnappliedScope {
            notAppliedCaption
        }
    }

    /// The sentence a scope of the reader's own documents comes to, once it is read and the map is loaded; the caption
    /// and both exports read this one value. It is told which volumes this device has indexed, so that it says how many
    /// of the set's documents on the map a word cloud of the same set does not count (decision 355).
    private var readerSetScopeSentence: String? {
        guard scopeRecord != nil, let scopeReading, let scope = model.readersScope else { return nil }
        return SemanticMapColouring.scopeSummary(reading: scopeReading, mask: scope,
                                                 indexedVolumeIDs: appState.indexedVolumeIds)
    }

    /// The sentence a president's term comes to (row L97, #2157), once its documents' dates are read and the map is
    /// loaded: the kit's (`SemanticMapColouring.scopeSummary(term:mask:locale:)`), which names the documents dated in the
    /// term, the days that bound it and the volumes they fall in. The caption and every export read this one value.
    /// `nil` for any other scope, and for a term whose dates were refused, whose mask is its volumes' and whose line is
    /// theirs.
    private var termScopeSentence: String? {
        guard scopeRecord == nil, let term = model.scopeTerm, let scope = model.readersScope else { return nil }
        return SemanticMapColouring.scopeSummary(term: term, mask: scope)
    }

    /// The sentence a range of dates comes to (row L179, the owner's answer 757), once the map is loaded: the kit's
    /// (`SemanticMapColouring.scopeSummary(range:mask:locale:)`), which counts the documents dated inside it and says how many
    /// it leaves out. The caption, *Dates* itself and every export read this one value.
    private var dateRangeScopeSentence: String? {
        guard let scopeDateRange, let scope = model.readersScope else { return nil }
        return SemanticMapColouring.scopeSummary(range: scopeDateRange, mask: scope)
    }

    /// The volumes a request carries, and what it calls them: under a range of dates (row L179), those that hold a document
    /// of it, by a name that says so, for a build that knows no document's date (`SemanticMapRequest.dateRange`).
    private var requestedVolumes: (ids: [String]?, name: String?) {
        scopeDateRange?.volumesInItsPlace(mask: model.readersScope) ?? (scopeVolumeIds, scopeLabel)
    }

    /// The scope's own line in an export (L77, L97, L179): a set's, a term's or a range's, or `nil` for a scope of volumes,
    /// whose count the statement gives itself.
    ///
    /// While one kind of volume is shown alone the kind's sentence follows (L217). A scope of volumes then has its line too, since the
    /// count that the statement would give is the kind's.
    private var scopeExportSentence: String? {
        let scope = readerSetScopeSentence ?? termScopeSentence ?? dateRangeScopeSentence
        guard let kind = model.shownKind, let shown = model.scope else { return scope }
        let volumes = model.readersScope.map {
            Self.scopeSummary(documents: $0.documentCount, volumes: $0.volumeCount, ofVolumes: scopableVolumeIds.count)
        }
        return [scope ?? volumes, SemanticMapColouring.kindSentence(kind, mask: shown)].compactMap { $0 }.joined(separator: " ")
    }

    /// What a figure's short plate calls the scope (row Copy-3, the owner's answer 287): one of the reader's sets by its
    /// kind and name; a president's term, with the successor whose first day ends it; a range of dates by its days (L179);
    /// or a scope of volumes, by the bar's label and its volumes on the map. `nil` with no scope. And the kind of volume shown alone,
    /// of the scope or of the whole series (L217).
    private var plateScope: SemanticMapPlateScope? {
        model.shownKind.map { .kind($0, within: readersPlateScope) } ?? readersPlateScope
    }

    /// What an export's scope line calls what is in color: the scope by its name in the bar, and the kind of volume shown alone (L217).
    private var exportScopeLabel: String? {
        model.shownKind.map { $0.label(within: scopeLabel) } ?? scopeLabel
    }

    /// What a plate calls the reader's scope by itself.
    private var readersPlateScope: SemanticMapPlateScope? {
        guard let scope = model.readersScope else { return nil }
        if let kind = scopeRecord?.kind, let scopeLabel {
            return .set(kind, name: scopeLabel)
        }
        if scopeRecord == nil, let term = model.scopeTerm {
            let profiles = appState.administrationProfilesStore.index?.administrations ?? []
            return .term(term, successor: SemanticMapPlateScope.successor(of: term.administrationID, in: profiles))
        }
        if let scopeDateRange { return .range(scopeDateRange) }
        return .volumes(name: scopeLabel, volumeCount: scope.volumeCount)
    }

    /// What the map says while the documents' dates are read: under the controls for a president's term (row L97), of which
    /// nothing is in scope until they are, so that the chip's name doesn't stand over an empty map unexplained; and on the
    /// axis card for a slice (L179), which waits for them on the map as it was.
    private var readingDatesLine: some View {
        HStack(spacing: 6) {
            ProgressView().controlSize(.mini)
            Text(String(localized: "semanticMap.scope.term.reading",
                        defaultValue: "Reading the documents’ dates…"))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    /// The menu of the reader's own sets, beside *Administration* (L77): their tags, collections, working corpora and
    /// saved searches. A choice scopes the map to the set's documents.
    private var readerSetsMenu: some View {
        SemanticMapReaderSetsMenu(chosen: scopeRecord) { record, name in
            applyRecord(record, label: name)
        }
        // Only a menu that is there has a width (`additions`). It's never told that there is none, since the page takes the
        // menu away itself where it folds the controls.
        .onGeometryChange(for: Bool.self) { $0.size.width > 1 } action: { if $0 { hasReaderSets = true } }
    }

    /// *Dates*, beside *Administration* and *Your Research* (row L179, the owner's answer 757): opens the two days the maps
    /// are scoped to (`SemanticMapDatesPicker`).
    ///
    /// - Parameter showsName: Whether its name stands beside its calendar. Without it, where the names of the row's other
    ///   controls leave no room, VoiceOver still says the name, and a touch held on it shows it large.
    private func datesButton(showsName: Bool = true) -> some View {
        let label = Label(String(localized: "semanticMap.scope.dates", defaultValue: "Dates"), systemImage: "calendar")
        return Button {
            if !showsScopeLine { scopeLineHeight = 0 }
            showsDates = true
        } label: {
            if showsName {
                label.font(.caption)
            } else {
                label.font(.caption).labelStyle(.iconOnly)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .accessibilityShowsLargeContentViewer { label }
        .accessibilityIdentifier(Self.datesButtonIdentifier)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.scopeRowSpace)) } action: { datesButtonFrame = $0 }
    }

    /// *Dates*' identifier, which the UI tests find it by.
    static let datesButtonIdentifier = "semanticMap.scope.dates"
    /// The side of the button *Dates* opens on: over it, since the controls stand at the window's foot. An iPad's system
    /// picks the side with room. Asked for the top, as the Mac is, it hung the panel under the button, 180 points high, with
    /// *From* scrolled out of it.
    private static var datesArrowEdge: Edge? {
        #if os(macOS)
        return .top
        #else
        return nil
        #endif
    }
    /// The row of scope controls' coordinate space, in which *Dates* tells its popover where to point.
    nonisolated private static let scopeRowSpace = "semanticMap.scope.row"

    /// Reads the reader's sets for the map, from this view's context and the app's search.
    private var scopeReader: SemanticMapScopeReader {
        SemanticMapScopeReader(modelContext: modelContext, searchService: appState.searchService,
                               indexedVolumeCount: appState.indexedVolumeIds.count,
                               personMentionStore: appState.personMentionStore)
    }

    /// Scopes the map to one of the reader's own sets (L77, #2120), under the name the menu gives it.
    ///
    /// The set is read for its documents' keys at once, from its record, or by its search, which runs while the map
    /// shows nothing in scope and the caption says the search is running: nothing is known to be in scope until it
    /// returns. A later choice stops it, and a reading that arrives after another choice is dropped. Choosing the same
    /// set again reads it again, which is how a tag tagged since is brought up to date.
    ///
    /// The scope bar reads the set's name as its scope's (`scopeBar(_:)`), and any choice there, or in *Administration*,
    /// leaves the set (`applyScope(_:label:)`).
    ///
    /// **L80: the set is framed** (decision 376): its documents are brought into view on the map, and on the series'
    /// cross-reference graph in its own layout (``requestSetFrame()``), at once for a set read from its record and
    /// when a search's results arrive, unless the reader has moved that view first.
    ///
    /// - Parameters:
    ///   - record: The set, by its record's kind and id.
    ///   - label: Its name.
    ///   - frames: Whether to frame it here: a continuation asks for the frame itself, after its axis.
    private func applyRecord(_ record: SemanticMapScopeRecord, label: String, frames: Bool = true) {
        // A kind this build does not have, from a newer build's request, cannot be read: the map keeps its scope.
        guard let kind = record.kind else { return }
        scopeRecord = record
        scopeAdministrationID = nil
        scopeDateRange = nil
        scopeVolumeIds = nil
        scopeLabel = label
        savedCorpusName = nil
        if let reading = scopeReader.readWithoutSearching(kind, id: record.id) {
            pendingSetSearch = nil
            scopeReading = reading
            model.setScope(documentKeys: reading.documentKeys)
            if frames { requestSetFrame() }
            return
        }
        scopeReading = nil
        model.setScope(documentKeys: [])
        // L80: owed while the search runs, and given when its results are applied (`runPendingSetSearch()`).
        if frames { requestSetFrame() }
        // `.task(id:)` runs it, and stops the one before.
        pendingSetSearch = PendingSetSearch(record: record, kind: kind, nonce: UUID())
    }

    /// Frames the reader's set on each view with a camera (row L80, decision 376): the map's, and the series'
    /// cross-reference graph's in its own layout, whose rows are the map's. The chronology has no camera.
    ///
    /// Each view keeps the frame owed until the set's documents are on it: the map at once, or when a saved search
    /// returns; the graph when it is next given the map's scope, which is the first time it is shown if it has not
    /// been. A move of that view first, or a scope of volumes, takes the frame's place (`SemanticMapModel.owesScopeFrame`).
    private func requestSetFrame() {
        model.requestScopeFrame()
        seriesModel.requestScopeFrame()
    }

    /// A set read by a search, waiting for it: the record, its kind, and a nonce, so that choosing the same set again
    /// runs the search again.
    struct PendingSetSearch: Equatable {
        /// The set.
        let record: SemanticMapScopeRecord
        /// Its kind.
        let kind: SemanticMapScopeRecord.Kind
        /// Tells two choices of one set apart.
        let nonce: UUID
    }

    /// Runs the pending set's search and scopes the map to what it found, unless the reader has chosen again since: the
    /// body's `.task(id:)`, which SwiftUI cancels when ``pendingSetSearch`` changes.
    private func runPendingSetSearch() async {
        guard let pending = pendingSetSearch else { return }
        let reading = await scopeReader.read(pending.kind, id: pending.record.id)
        guard !Task.isCancelled, pendingSetSearch == pending else { return }
        scopeReading = reading
        model.setScope(documentKeys: reading.documentKeys)
        pendingSetSearch = nil
    }

    /// The volumes a scope may name — those the artifact actually places.
    private var scopableVolumeIds: Set<String> {
        Set(BundledSemanticVectors.index?.volumes.map(\.volumeID) ?? [])
    }

    /// The shared analytics scope selector.
    /// - Parameter scopable: The volumes in the artifact.
    /// - Returns: The bar.
    private func scopeBar(_ scopable: Set<String>) -> some View {
        AnalyticsScopeBar(
            indexedVolumeIds: scopable,
            wholeScope: .series,
            volumeTitle: { appState.manifestStore.entry(forVolumeId: $0)?.displayTitle ?? $0 },
            // Both halves go through `applyScope`, so a selection cannot change the label without
            // re-masking the map — the shape Archival Analytics arrived at after a scope change left
            // its chart untouched.
            //
            // L77: under one of the reader's own sets the bar is handed no volumes rather than none, so its chip
            // names the set (`scopeLabel`) where it would otherwise say *Whole corpus* beside a scoped map; a set
            // names documents, and no volume is in scope whole. Any choice in the bar leaves the set. L97: and so
            // under a president's term, which names the documents dated in it; and L179: under a range of dates.
            scopeVolumeIds: Binding(
                get: { scopeRecord != nil || scopeAdministrationID != nil || scopeDateRange != nil ? [] : scopeVolumeIds },
                set: { applyScope($0, label: scopeLabel) }),
            scopeLabel: Binding(get: { scopeLabel },
                                set: { applyScope(scopeVolumeIds, label: $0) }),
            onChange: {},
            // The bar's Topic-index door leaves this surface for the Browse tab, so the sheet
            // presenting it has to close behind it (#1274); a window passes nil and stays.
            // L189: and the folded controls' own sheet with it, where the bar stands in one.
            onNavigateAway: { showsControls = false; onNavigateAway?() },
            presentation: .chip)
    }

    /// Scope to one president's term.
    ///
    /// A second menu rather than a row inside the bar, matching Archival Analytics. **Since L97 (#2157) a choice scopes
    /// the map to the documents dated in the term** (`applyAdministration(_:volumes:)`), and not to the administration's
    /// volumes whole, which held 18,347 documents for Theodore Roosevelt's term against the 7,567 dated in it: a volume
    /// is listed under every administration its documents reach, so the volumes of a term also hold its neighbours'.
    /// The volumes still decide which presidents the menu offers, and are the fallback where the dates are refused.
    ///
    /// - Parameter scopable: The volumes in the artifact.
    /// - Returns: The menu, or nothing when the profiles are unavailable.
    @ViewBuilder
    private func administrationMenu(_ scopable: Set<String>) -> some View {
        let profiles = appState.administrationProfilesStore.index?.administrations ?? []
        if !profiles.isEmpty {
            Menu {
                ForEach(profiles, id: \.id) { profile in
                    // **Disabled rather than dead.** The profile index covers every administration
                    // back to Washington; the map covers the volumes the artifact places. Six
                    // presidents have no mapped volume at all, and the first version gave them a
                    // button that guarded on an empty set and returned — a menu item that highlights
                    // and does nothing, which is the failure this surface has shipped five times.
                    // The `SeriesScopeBar` custom-scope idiom: show it, disable it, say why.
                    let ids = profile.volumes.map(\.volumeId).filter { scopable.contains($0) }
                    if ids.isEmpty {
                        Text(String(format: String(
                            localized: "semanticMap.scope.administration.none %@",
                            defaultValue: "%@ (no volumes yet)"), profile.president))
                            .foregroundStyle(.secondary)
                    } else {
                        Button(profile.president) {
                            applyAdministration(profile, volumes: ids.sorted())
                        }
                    }
                }
            } label: {
                Label(String(localized: "semanticMap.scope.administration",
                             defaultValue: "Administration"),
                      systemImage: "person.crop.square")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    // MARK: - Export (UI review M-20 / F-28)

    /// Writes the regions table with its methods statement and hands it to the shared delivery.
    ///
    /// Uses `listedClusters` — the scope-aware list, whose counts and eras are re-tallied against the
    /// current scope — so the numbers in the file are the numbers on the screen, and a region the map has
    /// no name for, with fewer than five of the scope's documents, has its row too (row L126). Under no
    /// scope that property returns the whole set, so the unscoped export is every region.
    private func exportRegionsCSV() {
        guard let index = BundledSemanticMap.index else { return }
        let clusters = model.listedClusters
        let table = SemanticMapExport.regionsTable(clusters: clusters)
        let provenance = SemanticMapExport.provenance(
            index: index,
            scopeLabel: exportScopeLabel,
            scopedDocumentCount: model.scope?.documentCount,
            lens: lens,
            indexedVolumeCount: appState.indexedVolumeIds.count,
            // L77: a set's scope says in the file what its caption says on screen; L97: and so does a term's.
            scopeDescription: scopeExportSentence)
        exportBox.deliver(table, provenance)
    }

    /// Renders the map as a publication figure (W-3 / #1007): the offscreen Metal point layer
    /// composited with the region labels, on the analytics figure canvas.
    ///
    /// ## One export rectangle (design §3, Trap 3)
    /// On screen, the Metal pass and the label layer measure the SAME rectangle — in pixels and
    /// in points — so their agreement is a construction. In export there is no shared rectangle,
    /// so both are derived here from `mapPoints`: the Metal plate at `mapPoints ×
    /// AnalyticsFigureExporter.scale` pixels, the labels at `mapPoints` points. Deriving either
    /// anywhere else re-opens the drift the on-screen design closed.
    ///
    /// A slice figure carries NO region labels — the same rule as `labelOverlay`, for the same
    /// reason — and its provenance says so (`slice`), because a figure that silently
    /// lost its region names would leave the reader no way to know why.
    private func exportMapFigure(_ format: AnalyticsFigureFormat) {
        guard let index = BundledSemanticMap.index, let renderer = model.renderer else { return }
        let mapPoints = CGSize(width: AnalyticsFigureExporter.defaultWidth - 56, height: 900)
        let scale = AnalyticsFigureExporter.scale
        guard let plate = renderer.renderOffscreen(
            pixelSize: CGSize(width: mapPoints.width * scale, height: mapPoints.height * scale),
            supersample: 2) else {
            exportBox.error = String(localized: "analytics.export.error.render",
                                     defaultValue: "The app couldn’t draw the figure. Try again.")
            return
        }
        let labels = model.slice == nil
            ? SemanticMapLabelLayout.labels(
                for: model.labelledClusters, camera: model.camera, size: mapPoints,
                measure: { SeriesGraphLabels.nameSize($0, at: .large) })
            : []
        // The figure's own framing, which the plate cannot otherwise state. `labels` is the list actually drawn, so the
        // count is what the reader sees rather than what was offered, and it is 0 for a slice, which suppresses the
        // label sentence. `positions` are the points drawn, a slice's while one is, so the figure says how much of them
        // it shows (#2213).
        let frame = SemanticMapExport.FigureFrame(camera: model.camera, size: mapPoints,
                                                  labelledRegionCount: labels.count,
                                                  positions: model.positions, scopeFlags: model.scope?.flags)
        var provenance = SemanticMapExport.provenance(
            index: index,
            scopeLabel: exportScopeLabel,
            scopedDocumentCount: model.scope?.documentCount,
            lens: lens,
            indexedVolumeCount: appState.indexedVolumeIds.count,
            figureTitle: String(localized: "semanticMap.export.figureTitle",
                                defaultValue: "Semantic map"),
            // Row Copy-5: the slice's two volumes; the kit writes its plate and its method's lead sentence, and names
            // each by its short citation (row 1.1's copy pass, answer 382).
            slice: sliceNames,
            // L179: the scale it is laid out at, by which the plate says what up and down is, since a figure has no ticks.
            sliceScale: model.sliceScale,
            frame: frame,
            scopeDescription: scopeExportSentence, plateScope: plateScope)
        // L81: a small scope's markers are drawn larger than the map's points, and the figure says so: on its short
        // plate too (row Copy-3), since a marker is read off the figure, in the scope's paragraph (answer 287), in
        // sentences of its own (row Copy-4, answer 308), unless it shows none of them (#2213).
        let marked = SemanticMapMarkers.explainedCount(model.markedDocumentCount, in: frame)
        if let markers = SemanticMapMarkers.figureCaveat(markedDocumentCount: marked) {
            provenance.extraCaveats.append(markers)
        }
        if let markers = SemanticMapMarkers.plateSentence(markedDocumentCount: marked) {
            provenance.plate?.scope.append(markers)
        }
        exportBox.deliverFigure(format, provenance: provenance, chartHeight: mapPoints.height) {
            SemanticMapFigureContent(plate: plate, plateScale: scale,
                                     size: mapPoints, labels: labels, sliceScale: model.sliceScale, camera: model.camera)
        }
    }

    // MARK: - The series maps' exports (L76)

    /// The chronology's methods statement, for its table or its figure: the map's scope, named and
    /// counted as the map's own exports name it, and a set's line (L77) after the count.
    private func chronologyProvenance(_ chronology: SeriesChronology, index: SeriesMapArtifacts.Index,
                                      figureTitle: String? = nil) -> AnalyticsProvenance {
        SeriesMapsExport.chronologyProvenance(
            index: index, chronology: chronology, scopeLabel: exportScopeLabel,
            scopedDocumentCount: model.scope?.documentCount, lens: lens.displayName,
            scopeDescription: scopeExportSentence, figureTitle: figureTitle, coloringLens: lens, plateScope: plateScope)
    }

    /// The graph's methods statement, for its table or its figure: a figure's names by the ranks it draws (row L93), and
    /// how much of the graph it shows by its frame (#2213).
    private func graphProvenance(_ maps: SeriesBundledMaps, figureTitle: String? = nil, labelledRanks: [Int]? = nil,
                                 frame: SemanticMapExport.FigureFrame? = nil) -> AnalyticsProvenance {
        SeriesMapsExport.graphProvenance(
            index: maps.index, mask: seriesModel.linkMask,
            linkedDocuments: seriesModel.groups?.linkedDocuments ?? 0, links: maps.links,
            scopeLabel: exportScopeLabel, scopedDocumentCount: model.scope?.documentCount, lens: lens.displayName,
            scopeDescription: scopeExportSentence, figureTitle: figureTitle,
            labelledRanks: labelledRanks, coloringLens: lens, plateScope: plateScope, frame: frame)
    }

    /// Writes the chronology's table, a row a decade, with its methods statement.
    private func exportChronologyCSV() {
        guard let maps = seriesModel.maps, let chronology = seriesModel.chronology else { return }
        exportBox.deliver(SeriesMapsExport.chronologyTable(chronology),
                          chronologyProvenance(chronology, index: maps.index))
    }

    /// Renders the chronology as a figure: the strips and their labels as the view draws them, on the
    /// map's dark ground, inset in the light figure canvas as the map's figure is.
    private func exportChronologyFigure(_ format: AnalyticsFigureFormat) {
        guard let maps = seriesModel.maps, let chronology = seriesModel.chronology,
              let strips = seriesModel.strips else { return }
        let width = AnalyticsFigureExporter.defaultWidth - 56
        let height = SeriesChronologyRows.height(rows: chronology.rows.count) + 24
        let ground = SeriesChronologyRaster.ground
        let provenance = chronologyProvenance(
            chronology, index: maps.index,
            figureTitle: String(localized: "seriesMaps.chronology.export.title",
                                defaultValue: "The series’ chronology"))
        exportBox.deliverFigure(format, provenance: provenance, chartHeight: height) {
            SeriesChronologyRows(strips: strips, chronology: chronology,
                                 stripWidth: SeriesChronologyRows.stripWidth(forRowsWidth: width - 24))
                .padding(12)
                .frame(width: width, height: height, alignment: .topLeading)
                .background(Color(red: Double(ground.x), green: Double(ground.y), blue: Double(ground.z)))
        }
    }

    /// Writes the most-cited documents in scope, a hundred at most, with the graph's methods statement.
    private func exportGraphCSV() {
        guard let maps = seriesModel.maps, let index = BundledSemanticVectors.index else { return }
        let rows = SeriesGraph.mostCited(citedBy: seriesModel.citedBy, scope: seriesModel.scopeFlags, limit: 100)
        let table = SeriesMapsExport.mostCitedTable(
            rows: rows, citedBy: seriesModel.citedBy,
            document: { row in index.document(at: row).map { (volumeID: $0.volumeID, documentID: $0.documentID) } },
            volumeTitle: { appState.manifestStore.entry(forVolumeId: $0)?.displayTitle })
        exportBox.deliver(table, graphProvenance(maps))
    }

    /// Renders the graph as a figure: the offscreen Metal plate, its links and points through the
    /// pipeline the screen uses, with the most-cited documents named over it at the plate's geometry,
    /// as the map's figure is assembled (`exportMapFigure`).
    private func exportGraphFigure(_ format: AnalyticsFigureFormat) {
        guard let maps = seriesModel.maps, let renderer = seriesModel.graphRenderer else { return }
        let plateSize = CGSize(width: AnalyticsFigureExporter.defaultWidth - 56, height: 900)
        let scale = AnalyticsFigureExporter.scale
        guard let plate = renderer.renderOffscreen(
            pixelSize: CGSize(width: plateSize.width * scale, height: plateSize.height * scale),
            supersample: 2) else {
            exportBox.error = String(localized: "analytics.export.error.render",
                                     defaultValue: "The app couldn’t draw the figure. Try again.")
            return
        }
        // L189: measured at the standard text size, which every figure is drawn at.
        let labels = SeriesGraphLabels.labels(model: seriesModel, size: plateSize, textSize: .large, volumeLabel: volumeLabel)
        let frame = SemanticMapExport.FigureFrame(camera: seriesModel.graphCamera, size: plateSize,
                                                  positions: seriesModel.graphPositions,
                                                  scopeFlags: seriesModel.scopeFlags)
        // L93 (the sitting's A2): the statement names the ranks the figure draws, where it named a count, "the 3 most
        // cited", over labels of ranks 1, 2 and 5.
        var provenance = graphProvenance(
            maps, figureTitle: String(localized: "seriesMaps.graph.export.title",
                                      defaultValue: "The series’ cross-references"),
            labelledRanks: SeriesGraphLabels.ranks(labels), frame: frame)
        // L81: the graph's markers, as the map's figure says of its own, on its short plate too (row Copy-3), in
        // sentences of its own (row Copy-4).
        let marked = SemanticMapMarkers.explainedCount(seriesModel.markedDocumentCount, in: frame)
        if let markers = SemanticMapMarkers.figureCaveat(markedDocumentCount: marked, on: .graph) {
            provenance.extraCaveats.append(markers)
        }
        if let markers = SemanticMapMarkers.plateSentence(markedDocumentCount: marked) {
            provenance.plate?.scope.append(markers)
        }
        exportBox.deliverFigure(format, provenance: provenance, chartHeight: plateSize.height) {
            SeriesGraphFigureContent(plate: plate, plateScale: scale, size: plateSize, labels: labels)
        }
    }

    // MARK: - Accessibility (UI review F-30)

    /// The map's content as a list, for VoiceOver.
    ///
    /// **What was actually wrong is narrower than F-30 says, and worth stating.** The finding
    /// reads the `.accessibilityElement(children: .contain)` at the body's root as the map's
    /// accessibility provision; it is not — that is the shared #219 idiom every sibling analytics
    /// view uses to supply a screen name where iOS drops the navigation title, and `.contain`
    /// exists to *keep* children navigable. The cards, the slice scale and the drawn region labels
    /// are all announced already. What a VoiceOver reader cannot do is **create** a selection:
    /// selection and lasso each have exactly one producer, a spatial gesture on an `MTKView`,
    /// which is not an accessibility element and never can be.
    ///
    /// So this is a route in, not a caption. It follows the app's own idiom for a drawn surface —
    /// `.accessibilityRepresentation` over a parallel list, as `CrossReferenceGraphView` and
    /// `WordCloudView` do — and each row selects that region, landing the reader on the existing
    /// selection card with its Open Document button.
    ///
    /// Two rules inherited from those precedents: list what the **data** has rather than what the
    /// drawing had room for (the canvas keeps ~22 labels; this lists every region, and under a scope every
    /// region with a document in scope, row L126), and state what the list cannot cover — 88,059 of 314,616
    /// documents sit between regions, and a region list is structurally incapable of reaching them.
    @ViewBuilder
    private var mapAccessibilityList: some View {
        let clusters = model.listedClusters.sorted {
            $0.documentCount == $1.documentCount ? $0.id < $1.id
                                                 : $0.documentCount > $1.documentCount
        }
        VStack(alignment: .leading) {
            Text(accessibilitySummary)
                .accessibilityAddTraits(.isHeader)
            ForEach(clusters, id: \.id) { cluster in
                Button {
                    model.selectRegionFromList(cluster, size: surfaceSize, isReadable: isReadable)
                } label: {
                    Text(verbatim: cluster.terms.prefix(3).joined(separator: " "))
                }
                .accessibilityLabel(regionAccessibilityLabel(cluster))
                .accessibilityValue(regionAccessibilityValue(cluster))
                .accessibilityHint(String(
                    localized: "semanticMap.a11y.region.hint",
                    defaultValue: "Selects this region and shows its card"))
            }
        }
    }

    /// What the region list is, and what it leaves out: both counts are the scope's where one is on, as the list
    /// is (row L126), and were the whole map's over a scope's regions until then.
    private var accessibilitySummary: String {
        guard let index = BundledSemanticMap.index else {
            return String(localized: "semanticMap.a11y.unavailable",
                          defaultValue: "The semantic map is unavailable.")
        }
        let listed = model.listedClusters
        let coverage = SemanticMapLabelLayout.coverage(
            of: listed, documentCount: model.scope?.documentCount ?? index.documentCount)
        return Self.spokenSummary(regions: listed.count, covered: coverage.inRegions, between: coverage.between,
                                  slice: sliceNames, scale: model.sliceScale)
    }

    /// What the region list's header says: how many regions it lists and the documents they cover, how many more sit
    /// between regions, and what a point's position means.
    ///
    /// Row L110 split it. Its three counts are `CountCopy`'s, where one `%lld` format said "1 regions covering 1
    /// documents. 1 more sit" at one and grouped nothing; and its last sentence is the map's or the slice's. On a slice
    /// it said *Position shows similarity, not time* (#2086), where left to right is a lean between two volumes and up
    /// and down is each volume's coverage midpoint: it now says what the caveat under the slice says of the two
    /// directions (`SemanticMapSlice.caveat`), and leaves the caveat's note on how approximate a lean is to the caveat.
    ///
    /// - Parameters:
    ///   - regions: The regions listed.
    ///   - covered: The documents those regions hold.
    ///   - between: The documents between regions, which the list cannot reach.
    ///   - slice: The two volumes of the slice on screen, as `SemanticMapExport.sliceVolumeNames` names them, or `nil`
    ///     on the map.
    ///   - scale: The slice's scale (row L179): by the documents' own dates, the summary gives the years the ticks give a
    ///     reader who sees them, and what the strip holds.
    ///   - locale: The locale that groups the strip's count; the reader's own unless a test passes one.
    /// - Returns: The summary.
    nonisolated static func spokenSummary(regions: Int, covered: Int, between: Int,
                                          slice: (from: String, to: String)?, scale: SemanticMapSlice.Scale? = nil,
                                          locale: Locale = .autoupdatingCurrent) -> String {
        let regionCount = CountCopy.phrase(
            regions,
            one: String(localized: "semanticMap.a11y.summary.regions.one", defaultValue: "%@ region"),
            many: String(localized: "semanticMap.a11y.summary.regions.many", defaultValue: "%@ regions"))
        let counts = String(localized: "semanticMap.a11y.summary.counts",
                            defaultValue: "Semantic map: \(regionCount) covering \(CountCopy.documents(covered)).")
        let unlisted = CountCopy.phrase(
            between,
            one: String(localized: "semanticMap.a11y.summary.between.one",
                        defaultValue: "Not listed: %@ document that sits between regions."),
            many: String(localized: "semanticMap.a11y.summary.between.many",
                         defaultValue: "Not listed: %@ documents that sit between regions."))
        let position = slice.map { ends in
            if let scale, case .documentDates = scale.height {
                let first = String(scale.minYear), last = String(scale.maxYear)
                return [
                    String(localized: "semanticMap.a11y.summary.position.slice.dates",
                           defaultValue: "On this slice, left to right is how far each document leans from \(SemanticMapExport.closed(ends.from)) toward \(ends.to). Up and down is each document’s date, from \(first) to \(last), with later dates higher."),
                    SemanticMapExport.sliceStrip(scale, locale: locale),
                ].compactMap { $0 }.joined(separator: " ")
            }
            return String(localized: "semanticMap.a11y.summary.position.slice",
                   defaultValue: "On this slice, left to right is how far each document leans from \(SemanticMapExport.closed(ends.from)) toward \(ends.to). Up and down is the middle year each document’s volume covers, with later years higher, not the document’s own date.")
        } ?? SemanticMapExport.mapPosition
        return [counts, unlisted, position].joined(separator: " ")
    }

    /// A region's spoken name, following the accessibility decision's "[name], [element type]" form.
    private func regionAccessibilityLabel(_ cluster: SemanticMapArtifacts.Cluster) -> String {
        String(format: String(localized: "semanticMap.a11y.region.label %@",
                              defaultValue: "%1$@, region"),
               cluster.terms.prefix(3).joined(separator: " "))
    }

    /// A region's count and the era most of it falls in — the artifact's `eraCounts` reaching a
    /// reader for the first time. It was shipped "so a cluster tooltip can say *when* as well as
    /// *what*" and, until this, nothing in the app read it. Both are the scope's where one is on, and
    /// the count stands alone where no era holds more than half (row L126).
    private func regionAccessibilityValue(_ cluster: SemanticMapArtifacts.Cluster) -> String {
        // #1374: through `CountCopy`, as the card's own headline is.
        let count = CountCopy.documents(cluster.documentCount)
        guard let era = SemanticMapRegionRows.eraOfMost(cluster) else { return count }
        return count + ", " + String(format: String(
            localized: "semanticMap.a11y.region.era %@",
            defaultValue: "mostly %1$@"), era.label)
    }

    /// Applies a scope of volumes to the map and remembers what to call it.
    ///
    /// - Parameters:
    ///   - ids: The volumes in scope, or `nil` for the whole series.
    ///   - label: The scope's name.
    private func applyScope(_ ids: [String]?, label: String?) {
        // **The set is compared before the mask is rebuilt**, because `AnalyticsScopeBar` writes its
        // two bindings separately: one menu tap calls this twice, once for the ids and once for the
        // label. Rebuilding on both meant two passes over 314,616 rows per selection, the second of
        // them redundant. The label still updates either way.
        //
        // L77: leaving one of the reader's own sets is always a change, whatever the volumes were, and it stops a
        // search still reading the set. L80: it leaves the camera where the set put it, so the set's neighbourhood
        // shows in colour, and drops a frame the graph still owed the set; the map's model drops its own.
        let leavesASet = scopeRecord != nil
        // L97: and so is leaving a president's term, whose volumes may be the ones asked for now, whole; and L179: a range
        // of dates, which has no volumes at all.
        let leavesDates = scopeAdministrationID != nil || scopeDateRange != nil
        let changed = leavesASet || leavesDates || ids.map(Set.init) != scopeVolumeIds.map(Set.init)
        scopeAdministrationID = nil
        scopeDateRange = nil
        if leavesASet {
            scopeRecord = nil
            scopeReading = nil
            pendingSetSearch = nil
            seriesModel.dropScopeFrame()
        }
        scopeVolumeIds = ids
        scopeLabel = label
        guard changed else { return }
        model.setScope(volumeIDs: ids.map(Set.init))
        savedCorpusName = nil
    }

    /// Scopes the map to a president's term (row L97, #2157): the documents the series' dates put in it, in whatever
    /// volume they are, by the model's term mask (`SemanticMapModel.setScope(term:volumes:)`).
    ///
    /// The chip names the president, and `scopeVolumeIds` keeps the administration's volumes on the map, which a request
    /// carries beside the term for a build that reads none, and which the mask falls back to, whole, where the dates are
    /// refused. A choice in the bar or of one of the reader's sets leaves the term (`applyScope(_:label:)`,
    /// `applyRecord(_:label:frames:)`). A term is as wide as a scope of volumes, so it moves no camera, and it drops a
    /// frame the graph still owed a set it leaves. A profile whose days cannot be read is scoped by its volumes, as
    /// before L97.
    ///
    /// - Parameters:
    ///   - profile: The administration.
    ///   - ids: Its volumes on the map.
    private func applyAdministration(_ profile: AdministrationProfile, volumes ids: [String]) {
        guard let term = SemanticMapTerm(profile: profile) else {
            applyScope(ids, label: profile.president)
            return
        }
        leaveReaderSet()
        scopeDateRange = nil
        scopeAdministrationID = profile.id
        scopeVolumeIds = ids
        scopeLabel = profile.president
        savedCorpusName = nil
        model.setScope(term: term, volumes: Set(ids))
    }

    /// Scopes the three maps to a range of dates (row L179, the owner's answer 757): the documents dated inside it, in
    /// whatever volume they are, by the model's mask (`SemanticMapModel.setScope(dates:)`).
    ///
    /// The chip names the range, and a choice in the bar, in *Administration* or of one of the reader's sets leaves it. Like
    /// a term it moves no camera: *Dates* applies each day as the reader changes it, and a camera that followed would take
    /// their place on the map from them every time.
    ///
    /// - Parameter range: The range, chosen in *Dates* or carried by a request.
    private func applyDates(_ range: SemanticMapDateRange) {
        guard range != scopeDateRange else { return }
        leaveReaderSet()
        scopeAdministrationID = nil
        scopeVolumeIds = nil
        scopeDateRange = range
        scopeLabel = range.name()
        savedCorpusName = nil
        model.setScope(dates: range)
    }

    /// Leaves one of the reader's own sets for a scope by dates: stops a search still reading it, and drops the frame the
    /// cross-reference graph still owed it.
    private func leaveReaderSet() {
        guard scopeRecord != nil else { return }
        scopeRecord = nil
        scopeReading = nil
        pendingSetSearch = nil
        seriesModel.dropScopeFrame()
    }

    /// How much of the corpus a scope holds, and at what grain: the kit's sentence
    /// (`SemanticMapColouring.scopeSummary(documents:volumes:ofVolumes:)`), whose note says why it names
    /// whole volumes.
    ///
    /// - Parameters:
    ///   - documents: Documents in scope.
    ///   - volumes: Volumes in scope.
    ///   - ofVolumes: Volumes the artifact places.
    /// - Returns: The sentence.
    static func scopeSummary(documents: Int, volumes: Int, ofVolumes: Int) -> String {
        SemanticMapColouring.scopeSummary(documents: documents, volumes: volumes, ofVolumes: ofVolumes)
    }

    /// The lenses this build can actually draw.
    private var availableLenses: [SemanticMapLens] {
        let byVolume = appState.sourceProvenanceStore.index?.byVolume
        return SemanticMapLens.allCases.filter { $0.isAvailable(volumeProvenance: byVolume) }
    }

    /// What the colours mean.
    ///
    /// **The enum has declared a `legend` since V-4 and nothing has ever drawn it.** That was
    /// survivable while the lenses were regions (named on the map itself), a two-state download flag
    /// and an ordered era ramp; it is not survivable for a categorical lens over eleven archival
    /// vocabularies, where an unlabelled colour is decoration. Drawn from the same
    /// `SemanticMapColouring.palette` the GPU gets, so a swatch cannot drift from its points.
    ///
    /// While one kind is shown alone the key is that kind, and how much of the scope it is (`kindKey(_:inSheet:)`).
    ///
    /// - Parameter inSheet: Whether it stands in the sheet that a folded page opens (row L189), which scrolls, so the key
    ///   needs no scroll of its own and shows every name whole.
    @ViewBuilder
    private func legend(inSheet: Bool) -> some View {
        let entries = Array(zip(lens.keyNames, lens.legend).enumerated())
        if !entries.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                // **Wrapping, not a horizontal scroll.** The first version put eleven entries in a
                // `ScrollView(.horizontal, showsIndicators: false)`, which showed three of them on an
                // iPhone with nothing on screen to say the other eight existed — a key that hides
                // most of the key. An adaptive grid wraps them, and the vertical scroll it sits in
                // shows an indicator when there is more, capped so it can never take the map's space.
                // A name's column is as much wider at an accessibility text size as its words are, where two side by side
                // were both cut on an iPhone. In the sheet it is at every size, and a name has the lines it needs (row L189).
                let grid = LazyVGrid(columns: [GridItem(.adaptive(minimum: inSheet || textSize.isAccessibilitySize ? keyName : 132),
                                                        alignment: .leading)],
                                     alignment: .leading, spacing: 4) {
                    ForEach(entries, id: \.offset) { index, names in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Self.swatch(lens: lens, slot: index))
                                .frame(width: 8, height: 8)
                            Text(verbatim: names.0)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(inSheet ? nil : 1)
                                .accessibilityLabel(Text(verbatim: names.1))
                        }
                    }
                }
                .padding(.horizontal, 1)
                if let kind = model.shownKind {
                    kindKey(kind, inSheet: inSheet)
                } else if inSheet {
                    grid
                } else {
                    // Two whole rows. A height that cuts a row in half reads as a rendering fault rather than
                    // as "there is more" — measured at 54, which clipped the second row's text mid-glyph. At an accessibility text
                    // size a row grows with its words, which 22 points cut in half.
                    ScrollView(.vertical) { grid }.frame(maxHeight: keyHeight(names: entries.count))
                }
                // Only Meaning's map has the regions' names on it: not a slice, and neither series map (row L176).
                if let caption = lens.caption(namesRegions: shownView == .map && model.slice == nil) {
                    Text(verbatim: caption)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The key while one kind of volume is shown alone (row L217, the owner's answer 1126): the kind, and how many documents it has in the
    /// scope or in the whole series. It keeps the room of the whole key, so that a choice in the menu doesn't change the map's size.
    ///
    /// - Parameters:
    ///   - kind: The kind.
    ///   - inSheet: Whether it stands in the sheet that a folded page opens.
    @ViewBuilder
    private func kindKey(_ kind: SemanticMapKind, inSheet: Bool) -> some View {
        if let shown = model.scope {
            let count = SemanticMapColouring.kindCount(shown)
            let layout = isCompactWidth || textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                                                                       : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 6))
            layout {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Self.swatch(lens: kind.lens, slot: Int(kind.slot)))
                        .frame(width: 8, height: 8)
                    Text(verbatim: kind.shortName).font(.caption2.weight(.semibold))
                }
                Text(verbatim: count)
                    .font(.caption2)
                    .foregroundStyle(StatusLineStyle(isWarning: shown.documentCount == 0))
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 1)
            .frame(maxWidth: .infinity, minHeight: inSheet ? nil : keyHeight(names: kind.lens.legend.count), alignment: .topLeading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: kind.name() + ", " + count))
            .accessibilityIdentifier(SemanticMapKindMenu.keyIdentifier)
        }
    }

    /// The most the key takes under a map: two rows, or one for a key of two names.
    /// - Parameter names: How many names the key has.
    /// - Returns: The height, in points.
    private func keyHeight(names: Int) -> CGFloat {
        if textSize.isAccessibilitySize { return keyRow * (names > 2 ? 2 : 1) }
        return names > 2 ? 48 : 22
    }

    /// The colour a legend swatch shows, taken from the renderer's own palette.
    ///
    /// - Parameters:
    ///   - lens: The active lens.
    ///   - slot: The palette index.
    /// - Returns: The colour, opaque — a swatch is read against the surrounding bar rather than the
    ///   map's dark ground, so the palette's own alpha (which exists to let points overlap) would
    ///   make every dot look washed out and the two central-file blues indistinguishable.
    static func swatch(lens: SemanticMapLens, slot: Int) -> Color {
        let palette = SemanticMapColouring.palette(for: lens)
        guard slot >= 0, slot < palette.count else { return .secondary }
        let rgba = palette[slot]
        return Color(.sRGB, red: Double(rgba.x), green: Double(rgba.y), blue: Double(rgba.z),
                     opacity: 1.0)
    }

    /// What the map is colored by: the row's name, the choice beside it, and the menu that shows one of its kinds alone.
    ///
    /// At an accessibility text size the choice stands under the name where one line doesn't hold both. A share of the row broke
    /// *Regions* over three lines there, with room beside it. The menu of the kinds has a line of its own there.
    @ViewBuilder
    private var lensRow: some View {
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { lensName; lensPicker }.fixedSize(horizontal: true, vertical: false)
                    VStack(alignment: .leading, spacing: 0) { lensName; lensPicker }
                }
                kindMenu
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 8) {
                lensName
                // Its own width, or the menu beside it takes some, and a UIKit button breaks its name over two lines.
                lensPicker.fixedSize()
                kindMenu.layoutPriority(-1)
                Spacer(minLength: 0)
            }
        }
    }

    /// The menu that shows one kind of volume alone (row L217, the owner's answer 1126), where the lens tells kinds apart and the scope has
    /// documents of two or more.
    @ViewBuilder
    private var kindMenu: some View {
        let kinds = offeredKinds
        if kinds.count > 1 || model.shownKind != nil {
            SemanticMapKindMenu(lens: lens, kinds: kinds, shown: model.shownKind) { model.show($0) }
        }
    }

    /// The kinds the menu offers: those that the scope has documents of, and the one shown, which a change of scope can leave with none.
    /// No document on the map is in a volume whose source notes name foreign archives most, though the key has that color.
    private var offeredKinds: [SemanticMapKind] {
        guard lens == model.appliedLens, !model.kindCounts.isEmpty else { return [] }
        return lens.kinds.filter { $0 == model.shownKind || model.kindCounts[Int($0.slot)] > 0 }
    }

    /// The row's name.
    private var lensName: some View {
        Text(String(localized: "semanticMap.lens", defaultValue: "Color by"))
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    /// The choice.
    private var lensPicker: some View {
        Picker(String(localized: "semanticMap.lens", defaultValue: "Color by"),
               selection: $lens) {
            ForEach(availableLenses) { option in
                Text(option.displayName).tag(option)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .accessibilityIdentifier(Self.lensIdentifier)
    }

    /// The picker of what colors the map, by which the UI tests find it.
    static let lensIdentifier = "semanticMap.lens.picker"

    /// The controls as the page holds them: as tall as they are, and at an accessibility text size at most half the page,
    /// where they scroll. Taller than the page there, they pushed the header up under the bar and the map off the screen,
    /// on an iPhone from AX4 (R14, 2026-12-25).
    ///
    /// Where the map would keep less than a third of the page they are one line (row L189, #2380), which opens them in a sheet.
    @ViewBuilder
    private var controlsInTheirRoom: some View {
        if foldsControls {
            controlsLine
        } else if textSize.isAccessibilitySize {
            ScrollView {
                pageControls.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { controlsHeight = $0 }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: min(controlsHeight, page.height / 2))
            .background(.bar)
        } else {
            pageControls
        }
    }

    /// Whether what stands under a map is one line (`SeriesMapsRoom`). The answer waits while *Dates* or the controls' own sheet
    /// is open: a range chosen on an iPhone SE folds the controls that *Dates* opened from, and closed it at the first day.
    private var foldsControls: Bool {
        showsControls || (!showsDates && SeriesMapsRoom.foldsControls(at: textSize, in: page, line: controlsTextLine,
                                                                      with: additions))
    }

    /// What stands under the map shown besides its own line and the controls.
    private var additions: SeriesMapsRoom.Additions {
        var additions: SeriesMapsRoom.Additions = []
        if showsScopeLine { additions.insert(.scope) }
        if shownView == .map, axisStandsUnderTheMap { additions.insert(.slice) }
        if hasReaderSets { additions.insert(.sets) }
        return additions
    }

    /// The scope as the folded line names it: by the chip's own name, but a volume by its short one, "FRUS, 1961–1963, vol. XI",
    /// as a slice's ends are named. Its title, which the chip has, begins as every volume's does, and is longer than the line.
    private var foldedScopeName: String {
        guard let scopeLabel else { return AnalyticsScopeBar.wholeLabel(.series) }
        guard let volumeID = scopeVolumeIds?.first, scopeVolumeIds?.count == 1,
              appState.manifestStore.entry(forVolumeId: volumeID)?.displayTitle == scopeLabel else { return scopeLabel }
        return volumeName(volumeID)
    }

    /// The controls folded: a line that says what the maps cover and what colors them, and opens the rest.
    private var controlsLine: some View {
        let scope = foldedScopeName
        let colors = String(localized: "semanticMap.lens", defaultValue: "Color by") + " " + lens.displayName
            + (model.shownKind.map { ", " + $0.shortName } ?? "")
        return SeriesMapsLine(words: scope, second: colors, spoken: scope + ", " + colors, systemImage: "slider.horizontal.3",
                              more: "chevron.up") { showsControls = true }
            .font(.caption)
            .accessibilityHint(String(localized: "seriesMaps.controls.hint",
                                      defaultValue: "Opens the scope, the colors, and their key"))
            .accessibilityIdentifier(Self.controlsLineIdentifier)
    }

    #if os(iOS)
    /// The folded controls in their sheet, whole, with what else the page folds away: the graph's key, and the map's own line.
    private var controlsSheet: some View {
        SeriesMapsSheet(close: { showsControls = false }) {
            controls(inSheet: true)
            if showsSeriesGraph { SeriesGraphKey(isOnGround: false) }
            if let shownLine {
                Text(verbatim: shownLine).font(.caption).foregroundStyle(.secondary)
            }
        }
        .presentationDetents([.medium, .large])
        // A plain ground: through a half-height sheet's glass the map tints the key's colors, and the words are paler.
        .presentationBackground(.background)
        // Sheets do not reliably inherit the scene (#752), which the scope bar's door to Browse posts to.
        .environment(\.sceneID, sceneID)
    }
    #endif

    /// The line's identifier, which the UI tests find it by.
    static let controlsLineIdentifier = "seriesMaps.controlsLine"

    /// The controls under a map.
    private var pageControls: some View {
        controls(inSheet: false)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.bar)
    }

    /// The scope chips, the lens picker, the key, and point size.
    ///
    /// A plain stack rather than a `Form`. A grouped `Form` capped at `maxHeight: 130` is a scroll
    /// view whose section insets consume most of that budget, and on an iPhone it rendered as an
    /// **empty card with both controls below the fold** — the map drew correctly and there was no way
    /// to change the lens.
    ///
    /// The ~100-point measurement that used to be quoted here covered the lens picker and the slider
    /// only; the scope row and its summary line came later and were not re-measured. What is verified
    /// on an iPhone 17 is that all four are on screen with the map above them — the stack has no
    /// fixed height and the map takes the remainder, so the honest claim is the observation rather
    /// than a number nobody has re-taken.
    ///
    /// - Parameter inSheet: Whether they stand in the sheet that a folded page opens (row L189).
    private func controls(inSheet: Bool) -> some View {
        VStack(spacing: 10) {
            scopeControls(inSheet: inSheet)
            // **A menu, not a segmented control, from the fourth lens onward.** Four segments fit an
            // iPhone only by truncating their own names — "Provenance" is the longest and the first
            // that cannot be shortened without lying about what it shows — and the design lists
            // several more lenses to come. A menu costs one tap and holds any number.
            lensRow
            legend(inSheet: inSheet)

            // Folded behind a disclosure at compact width (P-14): a rarely-used control was
            // permanently resident at the platform's scarcest edge, and with the header, scope row,
            // lens row, legend and caveat the canvas got roughly half the sheet. Regular widths
            // keep it inline.
            // In the sheet there is room for it (L189).
            if isCompactWidth, !inSheet {
                DisclosureGroup(String(localized: "semanticMap.options",
                                       defaultValue: "Display options")) {
                    HStack(spacing: 12) {
                        Text(String(localized: "semanticMap.pointSize", defaultValue: "Point size"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Slider(value: $pointSize, in: 1...8, step: 0.5)
                            .onChange(of: pointSize) { _, size in
                                model.renderer?.pointSize = Float(size)
                                seriesModel.graphRenderer?.pointSize = Float(size)
                            }
                    }
                }
                .font(.caption)
            } else {
                HStack(spacing: 12) {
                    Text(String(localized: "semanticMap.pointSize", defaultValue: "Point size"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Slider(value: $pointSize, in: 1...8, step: 0.5)
                        .onChange(of: pointSize) { _, size in
                            model.renderer?.pointSize = Float(size)
                            seriesModel.graphRenderer?.pointSize = Float(size)
                        }
                }
            }
        }
    }

}

// MARK: - SemanticMapKindMenu (row L217)

/// The menu beside *Color by* that shows one kind of volume alone on the three maps (row L217, the owner's answer 1126): *All Sources*, and
/// each kind of source by its whole name, with its color. The rest of the map turns gray, as it does under a scope, so that no one
/// has to tell the kinds apart by their colors.
///
/// It's a `Menu` with a label of its own, as ``ChoiceMenu`` is. The label has a kind's short name, which fits beside the lens's on an iPhone,
/// and the key under it says the rest.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
struct SemanticMapKindMenu: View {

    /// The lens whose kinds they are.
    let lens: SemanticMapLens
    /// The kinds to offer.
    let kinds: [SemanticMapKind]
    /// The one shown alone, or `nil` for all of them.
    let shown: SemanticMapKind?
    /// Shows a kind alone, or all of them.
    let show: (SemanticMapKind?) -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    /// The menu's identifier, which the UI tests find it by.
    static let identifier = "semanticMap.kinds"
    /// The key's, while one kind is shown.
    static let keyIdentifier = "semanticMap.kinds.key"

    var body: some View {
        Menu {
            item(nil)
            Divider()
            ForEach(kinds, id: \.self) { item($0) }
        } label: {
            HStack(spacing: 4) {
                Text(verbatim: shown?.shortName ?? lens.allKindsName)
                    .lineLimit(textSize.isAccessibilitySize ? nil : 1)
                    .multilineTextAlignment(.leading)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .contentShape(Rectangle())
        }
        // The label has an arrow, and the Mac would add its own.
        .menuIndicator(.hidden)
        #if os(macOS)
        // On the Mac a menu takes all the width it's given.
        .fixedSize()
        #endif
        .accessibilityLabel(lens.kindsName)
        .accessibilityValue(shown?.name() ?? lens.allKindsName)
        .accessibilityIdentifier(Self.identifier)
    }

    /// A kind, or all of them, with a check mark where it's what the maps show.
    private func item(_ kind: SemanticMapKind?) -> some View {
        Toggle(isOn: Binding(get: { shown == kind }, set: { _ in show(kind) })) {
            if let kind {
                Label { Text(verbatim: kind.name()) } icon: { Self.dot(kind) }
            } else {
                Text(verbatim: lens.allKindsName)
            }
        }
    }

    /// A kind's color as a dot. A menu draws a symbol in its own text's color, so this one brings its own, as a highlight's does (L207).
    private static func dot(_ kind: SemanticMapKind) -> Image {
        let color = SemanticMapSpikeView.swatch(lens: kind.lens, slot: Int(kind.slot))
        #if os(macOS)
        let shape = NSImage.SymbolConfiguration(pointSize: 11, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [NSColor(color)]))
        let dot = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?.withSymbolConfiguration(shape) ?? NSImage()
        dot.isTemplate = false
        return Image(nsImage: dot)
        #else
        return Image(uiImage: UIImage(systemName: "circle.fill")?.withTintColor(UIColor(color), renderingMode: .alwaysOriginal) ?? UIImage())
        #endif
    }
}

// MARK: - The reader's own sets (L77)

/// The map's menu of the reader's own sets, *Your Research* (row L77 of the plan of record from 2026-11-25, #2120; the
/// owner's answer, decision 354): their tags, collections, working corpora and saved searches, beside *Administration*,
/// shown when the reader has any of them.
///
/// **A menu of its own, not rows of `AnalyticsScopeBar`**, which four charts share and which counted by volume (decision
/// 266): *Administration* set the precedent beside it, "a second menu rather than a row inside the bar", and the owner
/// kept the shared bar as it is. The map can take a set of documents because its scope is a
/// flag for each document already (`SemanticMapColouring.scopeMask(documentKeys:map:index:eraForVolume:)`). Of the
/// charts, Corpus Analytics takes one too since row L194, from a section of its bar's own menu (`ReaderSetsSection`).
///
/// A view of its own, so that its four queries draw this menu again when the reader's research changes, and not the
/// map's whole body. Its lists are named as the word cloud's scope menu names them, *Tag*, *Collection*, *Working
/// Corpus* and *Saved Search* (`SemanticMapScopeReader.kindName(_:)`), in the order the owner's answer gives them, and
/// each list's sets are named and ordered as the word cloud's are: collections by the name their rows print
/// (`CollectionEditorNaming`), working corpora by `CorporaAxis.displayName`, and each saved search once, however many
/// copies sync under its id (`SavedSearch.oneCopyEach`).
///
/// Version history:
///   1.0 — 2026-11-30: L77 — initial implementation
///   1.1 — 2026-12-30 (row L194): its lists are `ReaderSetLists`, which Corpus Analytics' scope menu draws too
struct SemanticMapReaderSetsMenu: View {

    /// The set the map is scoped to, which its item marks.
    let chosen: SemanticMapScopeRecord?
    /// Scopes the map to a set, under the name its item shows.
    let choose: (SemanticMapScopeRecord, String) -> Void

    @Query(sort: \UserTag.name) private var tags: [UserTag]
    @Query(sort: \Collection.name) private var collections: [Collection]
    @Query(sort: \WorkingCorpus.name) private var corpora: [WorkingCorpus]
    @Query(sort: \SavedSearch.createdAt, order: .reverse) private var savedSearchCopies: [SavedSearch]

    /// The menu's identifier, which the UI test finds it by.
    static let identifier = "semanticMap.scope.researchMenu"

    var body: some View {
        let lists = ReaderSetLists(tags: tags, collections: collections, corpora: corpora,
                                   savedSearches: SavedSearch.oneCopyEach(savedSearchCopies), chosen: chosen, choose: choose)
        if !lists.isEmpty {
            Menu {
                lists
            } label: {
                Label(String(localized: "semanticMap.scope.research", defaultValue: "Your Research"),
                      systemImage: "rectangle.stack")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityIdentifier(Self.identifier)
        }
    }
}

/// Bridges `MTKView` into SwiftUI on both platforms.
///
/// Creates no state and owns no renderer: it attaches the one the model already built. That is the
/// whole fix for the blank map — a representable that builds and publishes state during
/// `makeNSView`/`makeUIView` is writing to SwiftUI mid-update, which is undefined behaviour.
///
/// **Every view it creates is attached before it is returned**, because the model builds its renderer
/// in `init`. That is deliberate and it is the macOS fix: SwiftUI may realize a representable more
/// than once — a `.sheet` is where it does — and when connection depended on a later
/// `updateNSView`, the instance that received the update was not the one composited. The visible
/// `MTKView` kept `delegate == nil`, never drew, and showed the window straight through.
///
/// `update*View` still calls `attach(to:)`, now purely as a belt-and-braces re-assert. Those two
/// one-line forwarders are the only part of this file a test cannot drive — `Context` is not
/// constructible — which is precisely why the fix does not rely on them.
#if os(macOS)
/// The map's `MTKView`, with the pointer inputs a Mac expects (MR-12).
///
/// **Pinch was the only zoom input**, which a Magic Mouse or third-party mouse cannot make — the
/// app's only fully gesture-dependent window, on the platform credited for its command system. The
/// overrides forward to the same `SemanticMapModel.zoom(by:)` the pinch uses, so every input moves
/// the one camera.
final class SemanticMapMTKView: MTKView {
    /// Zoom callback; >1 magnifies.
    var onZoom: ((Float) -> Void)?

    override func scrollWheel(with event: NSEvent) {
        // Trackpad scrolls report precise deltas; wheel clicks are coarse. The exponent keeps both
        // smooth and direction-natural (scroll up = zoom in, matching every mapping app).
        let delta = event.hasPreciseScrollingDeltas
            ? Float(event.scrollingDeltaY) * 0.01
            : Float(event.scrollingDeltaY) * 0.05
        guard delta != 0 else { return super.scrollWheel(with: event) }
        onZoom?(exp(delta))
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            onZoom?(1.6)
            return
        }
        super.mouseDown(with: event)
    }
}
#endif

struct SemanticMapSurface {

    /// The model holding the renderer.
    let model: SemanticMapModel

    /// Builds the view and attaches the renderer if one already exists.
    ///
    /// The device is set here even when there is no renderer yet, rather than left to `attach`. An
    /// `MTKView` with no device has no drawable and no layer to configure, and the whole point of
    /// this shape is that the surface is created before the model's `.task` has run.
    @MainActor
    func makeMap() -> MTKView {
        // `init(frame:device:)` rather than the bare `MTKView()` the first version used. This is
        // tidiness, NOT a fix: it was proposed as the cause of the blank macOS surface and that was
        // measured false on macOS 26.6.1 — MTKView's own method list carries `initWithFrame:`, so
        // `MTKView()` lands in MTKView's implementation and its common setup does run. Handing the
        // device in up front is simply possible now that the renderer exists before any view does.
        #if os(macOS)
        let view = SemanticMapMTKView(frame: .zero, device: model.renderer?.device)
        view.onZoom = { [weak model] factor in model?.zoom(by: factor) }
        #else
        let view = MTKView(frame: .zero, device: model.renderer?.device)
        #endif
        configure(view)
        return view
    }

    /// Sets a view up the way the map draws, and attaches the renderer.
    ///
    /// Apart from `makeMap()` so the suite can apply the same set-up to a view of its own — #1700's
    /// regression test uses one whose MetalKit draw notifications produce nothing — and so the two
    /// cannot drift apart.
    ///
    /// - Parameter view: The view to configure.
    @MainActor
    func configure(_ view: MTKView) {
        // **On demand, not on a clock, and drawn by the renderer.** `isPaused` stops the display
        // link, and `enableSetNeedsDisplay = false` is MetalKit's explicit-drawing mode: the view
        // draws only when `draw()` is called, and the renderer calls it for every frame it asks for
        // (`SemanticMapRenderer.setNeedsRedraw()`). The map is a still image unless the camera
        // moves, so the free-running loop this replaces spent 60 identical 314,616-point draw calls a
        // second for as long as a window stayed open — a fair trade for a spike being measured and
        // not one for a window a reader leaves open beside their work.
        //
        // **Not MetalKit's other on-demand mode** (`enableSetNeedsDisplay = true`, where a dirty
        // mark produces the frame), which this used until #1700. On macOS that mode runs through a
        // dispatch source MetalKit cancels when the view's window closes, and SwiftUI reopens the
        // same window, so the map stopped drawing for good after its window had been closed once.
        // The measurement is in `setNeedsRedraw()`'s documentation.
        view.enableSetNeedsDisplay = false
        view.isPaused = true
        view.preferredFramesPerSecond = 60
        // Must equal the format the pipeline was built for. Nothing in the compiler links the two,
        // so both sides read one constant and a test asserts they agree.
        view.colorPixelFormat = SemanticMapRenderer.pixelFormat
        view.clearColor = SemanticMapRenderer.backgroundClearColor
        if view.device == nil { view.device = MTLCreateSystemDefaultDevice() }
        attach(to: view)
    }

    /// Attaches the renderer once the model has one.
    /// - Parameter view: The view to attach to.
    @MainActor
    func attach(to view: MTKView) {
        guard let renderer = model.renderer else { return }
        // Registered before the delegate check rather than after it, so a re-assert that finds the
        // delegate already set still puts the view on the redraw list. Both calls are idempotent —
        // this is belt-and-braces, not a fix for an observed failure — but a surface that is not on
        // the list is never drawn at all, and that failure is total rather than degraded.
        renderer.register(view)
        guard view.delegate !== renderer else { return }
        view.device = renderer.device
        view.delegate = renderer
    }
}

#if os(macOS)
extension SemanticMapSurface: NSViewRepresentable {
    func makeNSView(context: Context) -> MTKView { makeMap() }
    func updateNSView(_ nsView: MTKView, context: Context) { attach(to: nsView) }
}
#else
extension SemanticMapSurface: UIViewRepresentable {
    func makeUIView(context: Context) -> MTKView { makeMap() }
    func updateUIView(_ uiView: MTKView, context: Context) { attach(to: uiView) }
}
#endif


// MARK: - SemanticMapZoomButton (row L189)

/// The way in on most of a scope's documents, where they lie close together, and the way back: over the map's far top corner.
/// A range, a term and a scope of volumes never move the camera by themselves (`SemanticMapModel.setScope(_:)`).
///
/// **A view of its own because it reads the camera.** Read in the page's body, the camera drew the whole page again at each step
/// of a pan, and of its own move.
///
/// Version history:
///   1.0 — 2026-12-28 (row L189): initial implementation
struct SemanticMapZoomButton: View {
    /// The map.
    let model: SemanticMapModel

    /// The button's identifier, which the UI tests find it by.
    static let identifier = "semanticMap.gathering.zoom"

    var body: some View {
        if let gathering = model.gathering {
            Button {
                if model.showsWholeLayout { model.frameGathering() } else { model.frameAll() }
            } label: {
                if model.showsWholeLayout {
                    Label(String(format: String(localized: "semanticMap.gathering.zoom %@ %@",
                                                defaultValue: "Zoom In on %1$@ of %2$@"),
                                 gathering.documentCount.formatted(), gathering.scopedDocumentCount.formatted()),
                          systemImage: "plus.magnifyingglass")
                } else {
                    Label(String(localized: "semanticMap.zoomFit", defaultValue: "Fit the Map"),
                          systemImage: "arrow.down.left.and.arrow.up.right")
                }
            }
            .font(.caption)
            // One line over the map at any text size.
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .buttonStyle(.bordered)
            .controlSize(.small)
            .background(.regularMaterial, in: Capsule())
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .accessibilityIdentifier(Self.identifier)
        }
    }
}

// MARK: - SemanticMapSliceYears (row L189)

/// The years along a slice's near side, on the screen and in its saved picture alike (#2392): the kit's round years for the
/// slice's scale, each at the height its documents were laid out at (`SemanticMapSlice.y(forYear:scale:)`), projected
/// through the camera that drew them. At most five, so the side stays a scale rather than a list, and none where no volume
/// is dated (#1986).
///
/// Until row L189 the screen alone drew them, over the map, and a saved picture gave the first year and the last in words.
///
/// Version history:
///   1.0 — 2026-12-28 (row L189, #2392): initial implementation, out of the screen's own scale
struct SemanticMapSliceYears: View {
    /// The slice's scale.
    let scale: SemanticMapSlice.Scale
    /// The camera.
    let camera: SemanticMapCamera
    /// The view's size, or the picture's, in points.
    let size: CGSize

    /// A year, and how far down the view it stands.
    struct Place: Identifiable, Equatable {
        /// The year.
        let year: Int
        /// Its height, in points from the top.
        let y: CGFloat
        /// The year.
        var id: Int { year }
    }

    /// The years with room in a view, each at its height: none within 8 points of the top or the foot, where it would be cut.
    /// - Parameters:
    ///   - scale: The slice's scale.
    ///   - camera: The camera.
    ///   - size: The view's size, in points.
    /// - Returns: The years, the earliest first.
    static func places(scale: SemanticMapSlice.Scale, camera: SemanticMapCamera, size: CGSize) -> [Place] {
        let extent = Float(SemanticAxis.sliceExtent)
        return SemanticMapSlice.tickYears(for: scale).compactMap { year in
            let y = SemanticMapSlice.y(forYear: year, scale: scale) * extent
            let at = SemanticMapLabelLayout.project(SIMD2<Float>(-extent, y), camera: camera, size: size)
            return at.y > 8 && at.y < size.height - 8 ? Place(year: year, y: at.y) : nil
        }
    }

    var body: some View {
        ForEach(Self.places(scale: scale, camera: camera, size: size)) { place in
            Text(verbatim: String(place.year))
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.7))
                .shadow(color: .black.opacity(0.9), radius: 2)
                .position(x: 24, y: place.y)
        }
    }
}

// MARK: - SemanticMapFigureContent (W-3 / #1007)

/// The figure's map area: the offscreen Metal plate with the region labels drawn over it, both
/// derived from the ONE export rectangle `exportMapFigure` chose.
///
/// The label treatment — `caption2` medium, white, double black shadow — is `labelOverlay`'s,
/// verbatim: the figure is a picture of what the reader saw, and a label restyled for print
/// would be a picture of a nearby program. Rendered detached inside `AnalyticsFigureCanvas`,
/// so everything it draws arrives resolved through its stored properties.
///
/// Version history:
///   1.0 — W-3 (#1007): initial implementation
///   1.1 — 2026-12-28 (row L189, #2392): a slice's years along its side
struct SemanticMapFigureContent: View {
    /// The point layer, rendered offscreen at `size × plateScale` pixels.
    let plate: CGImage
    /// The figure raster scale (`AnalyticsFigureExporter.scale`).
    let plateScale: CGFloat
    /// The export rectangle in points — the labels' coordinate space.
    let size: CGSize
    /// The labels at export geometry; empty for a slice.
    let labels: [SemanticMapLabel]
    /// A slice's scale, whose years the figure draws as the screen does (row L189, #2392), or `nil` for the map.
    let sliceScale: SemanticMapSlice.Scale?
    /// The camera the plate was drawn by.
    let camera: SemanticMapCamera

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(decorative: plate, scale: plateScale)
            if let sliceScale {
                SemanticMapSliceYears(scale: sliceScale, camera: camera, size: size)
            }
            ForEach(labels) { label in
                Text(label.text)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.9), radius: 2)
                    .shadow(color: .black.opacity(0.6), radius: 5)
                    .position(label.position)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }
}

// MARK: - A document on every map (row L147, #2272)

/// The request's document, held on all three of the window's views.
///
/// **In an extension at the end of the file, and called from two lines changed in place**, so no line
/// an EditableContent block cites moves.
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2272): the document a request reveals on the map is held on the
///         chronology and the graph too
///   1.1 — 2026-12-18 (row L147, #2272, the owner's answer 674): the window turns to the map a reader chose from a
///         document's On the Map menu, and the same choice again reveals and holds the document again
///         (`takeChosenMap(arriving:)`)
extension SemanticMapSpikeView {

    /// Turns the window to the map a reader chose from a document's *On the Map* menu (row L147, #2272, the owner's
    /// answer 674), when the choice names this window's request, and takes the choice (`AppState.seriesMapChoice`).
    ///
    /// **The same choice again:** a window open already on the request, the Mac's one window or an iPad's, has nothing
    /// new to apply, so it reveals and holds the document again, as a first open does, under the reader's own scope and
    /// colors. A new request is applied by ``applyContinuedRequestIfNeeded()``, the reveal with it. A choice that names
    /// another request is left for its own window.
    ///
    /// - Parameter arriving: Whether the window was just handed its request, rather than hearing the choice while
    ///   open on it.
    private func takeChosenMap(arriving: Bool) {
        guard let choice = appState.seriesMapChoice,
              let take = choice.take(in: continued, arriving: arriving) else { return }
        appState.seriesMapChoice = nil
        shownView = choice.map
        guard take == .turnAndRevealAgain, let continued, let key = continued.focusDocumentKey else { return }
        seriesModel.letGoOfHeldRequest()
        let outcome = revealOnEveryMap(documentKey: key, of: continued)
        revealFailedKey = outcome == .notFound ? key : nil
    }

    /// Reveals a request's document on the map, and holds it on the chronology and the graph, which
    /// show it when the reader turns to them (`SeriesViewsModel.hold(documentKey:of:)`).
    ///
    /// Held whatever the map answers. The map's `.notReady` is asked again, and the series model holds
    /// each request only once.
    ///
    /// - Parameters:
    ///   - key: `"volumeId/documentId"`.
    ///   - request: The request that names it.
    /// - Returns: The map's answer.
    private func revealOnEveryMap(documentKey key: String,
                                  of request: SemanticMapRequest) -> SemanticMapModel.RevealOutcome {
        seriesModel.hold(documentKey: key, of: request)
        return model.reveal(documentKey: key, isReadable: isReadable)
    }

    /// Loads the series maps, then lands a document held for them.
    private func prepareSeriesViews() async {
        await seriesModel.prepare()
        seriesModel.applyHeldDocument()
    }
}

// MARK: - The maps' range of dates (row L179)

/// The two days a reader scopes the three maps to, and what they hold (row L179 of the plan of record from 2026-12-12, the
/// owner's answer 757): the popover *Dates* opens on a Mac and an iPad, and the sheet it opens on an iPhone.
///
/// **A change applies at once**, as a choice in *Administration* or *Your Research* does, so the map behind answers while the
/// reader moves a day. The scope's line stands here as well as under the controls, because an iPhone's sheet covers those.
/// Until a day is changed the maps keep the scope they have, and the text says what the days will do, the rule for a document
/// dated to a span with it: Search's date filter finds such a document when any of its days is in the range, and a map leaves
/// it out unless all of them are (``SemanticMapDateRange``).
///
/// **Neither picker is bounded by the other's day.** Each runs from the series' first day to its last, and a day moved past
/// the other takes the other along, for as long as it has to (`SemanticMapDateChoice`). On the Mac a picker bounded by its
/// partner's day draws a day clamped to the partner's old one when both move in one update (L73, `MacDatePickerScanTests`),
/// and nothing writes that day back.
///
/// **It is one size from the moment it opens**, with room for the longest line and *Clear Dates* dimmed until there is a range,
/// because a popover that changes its size closes the calendar over it (`roomForWords`).
///
/// **The days are the corpus's own**, counted from January 1, 1970, and the pickers are drawn in UTC on the Gregorian calendar
/// the counts are made on, so the day picked is the day applied wherever the reader is, and is the day the line names.
///
/// Version history:
///   1.0 — 2026-12-25: row L179 — initial implementation
///   1.1 — 2026-12-25 (R14): the panel draws its own ground, and its small words take the system's label gray
struct SemanticMapDatesPicker: View {

    /// The range the maps are scoped to, or `nil` for any other scope.
    let range: SemanticMapDateRange?
    /// The range's own line (`SemanticMapColouring.scopeSummary(range:mask:locale:)`), or `nil` with no range.
    let line: String?
    /// Whether the range leaves out documents dated to spans that run past it, which the line counts.
    let leavesSomeOut: Bool
    /// Whether it is a sheet over the map, which then has a title and a button that closes it.
    let isSheet: Bool
    /// Scopes the maps to a range.
    let choose: (SemanticMapDateRange) -> Void
    /// Leaves the range for the whole series.
    let clear: () -> Void

    @Environment(\.dismiss) private var dismiss
    /// The reader's text size: at the largest, a picker's name stands over its day.
    @Environment(\.dynamicTypeSize) private var textSize
    /// The series' first day and its last, once its dates are read.
    @State private var seriesDays: ClosedRange<Int32>?
    /// Whether the dates were refused, as a build whose files don't belong together refuses them.
    @State private var isUnreadable = false
    /// The two days shown, with the day the reader chose in each picker.
    @State private var chosen: SemanticMapDateChoice
    #if os(iOS)
    /// The content's height, which the sheet and the popover take: no taller than they need, so the map shows. At the largest
    /// text sizes the content is taller than there is room for, and scrolls.
    @State private var contentHeight: CGFloat = 260
    #endif

    /// The identifiers the UI tests find the two pickers and the button by.
    static let firstIdentifier = "semanticMap.dates.first"
    /// The last day's picker.
    static let lastIdentifier = "semanticMap.dates.last"
    /// The button that leaves the range.
    static let clearIdentifier = "semanticMap.dates.clear"

    /// Creates the pickers over a range, or over the days a reader starts from.
    init(range: SemanticMapDateRange?, line: String?, leavesSomeOut: Bool, isSheet: Bool,
         choose: @escaping (SemanticMapDateRange) -> Void, clear: @escaping () -> Void) {
        self.range = range
        self.line = line
        self.leavesSomeOut = leavesSomeOut
        self.isSheet = isSheet
        self.choose = choose
        self.clear = clear
        let days = Self.loadedDays()
        _seriesDays = State(initialValue: days)
        _chosen = State(initialValue: SemanticMapDateChoice(range ?? Self.opening(over: days ?? 0...0)))
    }

    var body: some View {
        #if os(iOS)
        let scrolling = ScrollView {
            content.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        // On a solid ground that the panel draws itself. Over the map, the system's glass let the documents' colors through,
        // and in dark appearance on iPadOS 27.2 the panel's small words fell to 3.0:1 on it, where the captions around the
        // panel have 6.3:1. The presentation's own background can't be relied on for a popover: it wasn't solid in dark
        // appearance there, and wasn't drawn at all on 26.5 (R14, 2026-12-25). An iPhone's sheet has both, and they are one.
        .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
        .presentationBackground(.background)
        if isSheet {
            scrolling
                .presentationDetents([.height(contentHeight)])
                .presentationDragIndicator(.visible)
        } else {
            scrolling
                .frame(idealWidth: textSize.isAccessibilitySize ? 480 : 340, maxWidth: 480, idealHeight: contentHeight)
        }
        #else
        content.frame(width: 320)
        #endif
    }

    /// The gray of the panel's small words. On iPhone and iPad it is the system's label gray, as a caption's is under
    /// Increase Contrast (``CaptionStyle``): 3.4:1 on the light ground, as the captions under the map, and 5.9:1 on the dark
    /// one, or 6.0:1 and 7.1:1 with Increase Contrast, on 26.5 and 27.2 alike. SwiftUI's own secondary gray, the level and
    /// the color alike, is drawn paler in a popover, 2.9:1 on the same light ground (R14, 2026-12-25). The Mac draws a
    /// caption's gray, which was as dark either way.
    private static var gray: some ShapeStyle {
        #if os(iOS)
        Color(uiColor: .secondaryLabel)
        #else
        HierarchicalShapeStyle.secondary
        #endif
    }

    /// The title an iPhone's sheet has, the pickers, what the days hold or will do, and the way back to the whole series.
    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isSheet {
                HStack(alignment: .firstTextBaseline) {
                    Text(String(localized: "semanticMap.scope.dates", defaultValue: "Dates")).font(.headline)
                    Spacer(minLength: 12)
                    Button(String(localized: "semanticAnalytics.done", defaultValue: "Done")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            if let seriesDays {
                pickers(over: Self.date(seriesDays.lowerBound)...Self.date(seriesDays.upperBound))
                Button(String(localized: "semanticMap.dates.clear", defaultValue: "Clear Dates")) {
                    chosen = SemanticMapDateChoice(Self.opening(over: seriesDays))
                    clear()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(range == nil)
                .accessibilityIdentifier(Self.clearIdentifier)
                .frame(maxWidth: .infinity, alignment: .trailing)
                ZStack(alignment: .topLeading) {
                    ForEach(Self.roomForWords, id: \.self) { Text(verbatim: $0).hidden() }
                    Text(verbatim: Self.words(line: line, leavesSomeOut: leavesSomeOut))
                }
                .font(.footnote)
                .foregroundStyle(Self.gray)
                .fixedSize(horizontal: false, vertical: true)
            } else if isUnreadable {
                Text(SemanticMapCopy.unreadable)
                    .font(.footnote)
                    .foregroundStyle(Self.gray)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text(String(localized: "semanticMap.scope.term.reading", defaultValue: "Reading the documents’ dates…"))
                        .font(.footnote)
                        .foregroundStyle(Self.gray)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task {
            guard seriesDays == nil else { return }
            await BundledSeriesMaps.prepare()
            guard let days = Self.loadedDays() else {
                isUnreadable = true
                return
            }
            chosen = SemanticMapDateChoice(range ?? Self.opening(over: days))
            seriesDays = days
        }
        // A range that came from elsewhere while this was open, as from another device; its own comes back as it was sent.
        .onChange(of: range) { _, range in
            if let range, range != chosen.range { chosen = SemanticMapDateChoice(range) }
        }
    }

    /// The longest things that can stand under the pickers, which are given room for them from the start, so that the panel
    /// is one size whatever is chosen: **an iPad closes the calendar over a popover whose size changes** (iPadOS 27.2,
    /// measured in a test app: moving the popover doesn't). The wheels of the month and the year each set a day as they stop,
    /// so without this the calendar closed at the month, before a reader reached the year.
    private static let roomForWords: [String] = {
        var mask = SemanticMapColouring.ScopeMask(flags: [], documentCount: 888_888, volumeCount: 888, regionEraCounts: [:],
                                                  unplacedDocumentCount: 0, documentsByVolume: [:])
        mask.leftOutDocumentCount = 88_888
        let longest = SemanticMapDateRange(SeriesMapArtifacts.day(year: 1888, month: 9, day: 28),
                                           SeriesMapArtifacts.day(year: 1988, month: 9, day: 28))
        return [words(line: nil, leavesSomeOut: false),
                words(line: SemanticMapColouring.scopeSummary(range: longest, mask: mask), leavesSomeOut: true)]
    }()

    /// What stands under the pickers: before a choice, what the days will do; after it, the range's own line. Either ends on
    /// why a short range leaves so many out, where it does. Of the 8,468 editorial notes on the map, 8,226 carry the dates
    /// of their whole volume, and they are all but a handful of what a week leaves out: October 16 to 28, 1962, holds 304
    /// documents and leaves out 694, every one of them such a note (measured on the shipped dates, 2026-12-25).
    ///
    /// - Parameters:
    ///   - line: The range's line, or `nil` with no range.
    ///   - leavesSomeOut: Whether the line counts documents left out.
    /// - Returns: The sentences, one after another.
    nonisolated static func words(line: String?, leavesSomeOut: Bool) -> String {
        let notes = String(localized: "semanticMap.dates.notes",
                           defaultValue: "Most editorial notes carry the dates of their whole volume, so a short range leaves them out.")
        guard let line else {
            return String(
                localized: "semanticMap.dates.rule",
                defaultValue: "The three maps will color only the documents dated from the first day to the last. A document dated to a span is colored only when its whole span falls inside those days.")
                + " " + notes
        }
        return leavesSomeOut ? line + " " + notes : line
    }

    /// The two pickers, each over the series' days.
    ///
    /// - Parameter seriesDates: The first day a picker offers, and the last.
    private func pickers(over seriesDates: ClosedRange<Date>) -> some View {
        let from = picker(String(localized: "semanticMap.dates.from", defaultValue: "From"), day: firstDay, over: seriesDates,
                          identifier: Self.firstIdentifier)
        let to = picker(String(localized: "semanticMap.dates.to", defaultValue: "To"), day: lastDay, over: seriesDates,
                        identifier: Self.lastIdentifier)
        return Group {
            #if os(macOS)
            // The Mac draws a day right beside its name, so the two days are put on one edge.
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 8, verticalSpacing: 10) {
                GridRow { from }
                GridRow { to }
            }
            #else
            from
            to
            #endif
        }
        .datePickerStyle(.compact)
        .environment(\.timeZone, Self.utc.timeZone)
        .environment(\.calendar, Self.utc)
    }

    /// One picker: its name beside its day, or, at the accessibility text sizes, over it. Beside it there, a day left so
    /// little room on an iPhone 17 that *From* broke into three lines and *To* into two. On the Mac, the two cells of a row.
    @ViewBuilder
    private func picker(_ name: String, day: Binding<Date>, over seriesDates: ClosedRange<Date>,
                        identifier: String) -> some View {
        #if os(macOS)
        // The picker says its own name to VoiceOver, hidden or not.
        Text(verbatim: name).accessibilityHidden(true)
        DatePicker(name, selection: day, in: seriesDates, displayedComponents: .date)
            .labelsHidden()
            .accessibilityIdentifier(identifier)
        #else
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                // The picker says its own name to VoiceOver.
                Text(verbatim: name).accessibilityHidden(true)
                DatePicker(name, selection: day, in: seriesDates, displayedComponents: .date)
                    .labelsHidden()
                    .accessibilityIdentifier(identifier)
            }
        } else {
            DatePicker(name, selection: day, in: seriesDates, displayedComponents: .date)
                .accessibilityIdentifier(identifier)
        }
        #endif
    }

    /// The first day's picker, which scopes the maps at each day it sets.
    private var firstDay: Binding<Date> {
        Binding(get: { Self.date(chosen.range.firstDay) }, set: { day in
            chosen.setFirst(Self.day(day))
            choose(chosen.range)
        })
    }

    /// The last day's.
    private var lastDay: Binding<Date> {
        Binding(get: { Self.date(chosen.range.lastDay) }, set: { day in
            chosen.setLast(Self.day(day))
            choose(chosen.range)
        })
    }

    // MARK: Days

    /// The Gregorian calendar in UTC, on which the series counts its days.
    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// The series' first day and its last, from its bundled index, or `nil` before the dates are read or where they are refused.
    private static func loadedDays() -> ClosedRange<Int32>? {
        guard let dates = BundledSeriesMaps.maps?.index.dates,
              let first = SeriesSelection.dayNumber(fromISO: dates.firstDay),
              let last = SeriesSelection.dayNumber(fromISO: dates.lastDay), first <= last else { return nil }
        return first...last
    }

    /// The days the pickers open on with no range: from January 1, 1860, where Timeline begins, to the series' last day. The
    /// 455 documents dated before then are a day's change away, and a picker that opened on November 3, 1620, would be
    /// further from every other.
    static func opening(over days: ClosedRange<Int32>) -> SemanticMapDateRange {
        let start = SeriesMapArtifacts.day(year: SeriesChronology.firstDecade, month: 1, day: 1)
        return SemanticMapDateRange(min(max(start, days.lowerBound), days.upperBound), days.upperBound)
    }

    /// A day as a picker holds it: its first moment in UTC.
    static func date(_ day: Int32) -> Date { Date(timeIntervalSince1970: TimeInterval(day) * 86_400) }

    /// The day a picker's date falls on in UTC.
    static func day(_ date: Date) -> Int32 { Int32((date.timeIntervalSince1970 / 86_400).rounded(.down)) }
}
