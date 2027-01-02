// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// Linux's Foundation declares the geometry types itself; on Apple platforms a package module needs
// CoreGraphics for their Equatable and their members.
#if canImport(CoreGraphics)
import CoreGraphics
#endif
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app
// target (project.yml), where its types are already in this module and the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - SemanticMapExport

/// The semantic map's exit: the regions table and the methods statement that rides above it
/// (UI review M-20 / F-28).
///
/// ## Why a table of regions and not a table of documents
/// The map draws 314,616 points, and "the data behind it" read literally is 314,616 coordinate
/// rows — a file nobody can check against anything. The regions table is the one the reader can
/// audit: every row is a label they can see on screen, with the count the map itself drew it
/// from. It is also the only grain at which the artifact has something to say beyond position.
///
/// ## The identity ceiling, enforced here rather than remembered
/// The map artifact carries **ids only** — `Placement` is six bytes of int16 x, int16 y and a
/// uint16 cluster, and `SemanticVectorIndex.document(at:)` returns `(volumeID, documentID)`. It
/// has no document titles and no dates. So this table names regions and counts, and the only
/// prose in it is the cluster's own terms, which are corpus tokens. `SemanticMapSpikeView` states
/// the same ceiling at its selection card ("the artifact carries no per-document titles, so
/// `volume title · Doc id` is the honest ceiling"), and CLAUDE.md writes the same posture for
/// `resolved-edge-index.json`. A table that invented a title would be inventing evidence.
///
/// ## The figure, and how it is assembled (W-3 / #1007 — this section replaces the old
/// "No figure, deliberately" refusal, whose justification expired when the offscreen pass shipped)
/// Manual §13.9 promises every analytics chart a figure *or* its data; this surface now ships
/// both. `ImageRenderer` still cannot capture a `CAMetalLayer` drawable — that fact did not
/// change. What changed is that `SemanticMapRenderer.renderOffscreen` renders the SAME corpus
/// through the SAME pipeline into a private texture and hands back a `CGImage`. The figure is
/// then a composite: the point layer is Metal, the region labels and plate chrome are SwiftUI
/// (`SemanticMapFigureContent` inside `AnalyticsFigureCanvas`), and the two are composited
/// rather than one being reimplemented in the other — text shaping stays out of shaders, and
/// the point pass stays out of `Canvas`. Both layers derive their geometry from ONE export
/// rectangle, which is what keeps a label on its region at every plate size. The plate is a
/// dark map inset in the light figure canvas, deliberately: the shader's scope treatment was
/// tuned against the dark ground, and a light-background map would be a design change wearing
/// an export option's clothes.
///
/// Version history:
///   1.0 — CW-7a (UI review M-20 / F-28): regions CSV + provenance
///   1.3 — Visual-marketing gap 5: `FigureFrame` — a figure states what was in frame and how many
///         regions it names, neither of which was recoverable from the plate
///   1.2 — Visual-marketing step 1: `lens` replaces `lensLabel`, so the lens's own caveat reaches
///         both export halves; four table-only phrasings reworded to stay true on a figure
///   1.1 — W-3 (#1007): the figure — `figureTitle`/`sliceDescription` parameters on
///         ``provenance(index:scopeLabel:scopedDocumentCount:lens:indexedVolumeCount:figureTitle:sliceDescription:)``,
///         and the refusal section above rewritten as the assembly description
///   1.4 — 2026-11-24: FRUS Explorer Light's S28a — moved into FRUSCoreKit with the region card's rows,
///         public, CoreGraphics behind `canImport`; `FigureFrame`'s initialiser spelt out for a host
///   1.5 — 2026-11-30: row L77 of the plan of record from 2026-11-25 (#2120) — `scopeDescription`, the sentence of
///         a scope of the reader's own documents, which the corpus statement carries after the scope's count
///   1.6 — 2026-12-04: row L97 (#2157) — `scopeDescription` carries a president's term's sentence as well
///   1.7 — 2026-12-05: row Copy-1 — `locale`, the locale the device's volumes are counted in, the reader's own by
///         default, so an export's proof writes them under its fixed host
///   1.8 — 2026-12-07: row Copy-3 (D1, the owner's answer 284) — a figure's short plate (`AnalyticsProvenance.Plate`);
///         the corpus statement names the day the map counted its documents (decision 566) and says the scope's count
///         once, and the regions' and the frame's counts are grouped. On the owner's answer 287 the plate is the
///         owner's text, and a scope adds its sentences (``SemanticMapPlateScope``)
///   1.9 — 2026-12-08: row Copy-5 (decision 632) — a slice's figure prints a short plate of its own, the kit writes
///         its method's lead sentence (``sliceCaveat(from:to:)``, rewritten to the guide), and its method leaves out
///         the map's position and frame lines, which are false of a slice; `sliceDescription` became `slice`. On the
///         owner's answer 351, a scope's second sentence reads "It names only their regions."
///   1.10 — 2026-12-13: row L126 (#2213, the owner's answer 567) — a figure of part of the map says so, on its plate
///         and in its method, with the documents in view (``FigureFrame/inView``); and a figure of the whole map says
///         that the entire map is in frame, which it never did
///   1.11 — 2026-12-13: row L126 — under a scope, the statement no longer says that every count in the export is taken
///         inside the scope: the regions table says what it counts, and a figure gives the scope's count alone
///   1.12 — 2026-12-19 (#2197): `provenance(…place:locale:)`, the statement where the host's volumes are: on a server,
///         as the web edition's are, the corpus sentence, the lens's name and a figure's facts line say "this server"
///   1.13 — 2026-12-21 (row L169, the owner's answer 728): the method's line on a figure's frame says which part of the
///         map the figure shows, in the graph's form, and no longer that the numbers can restore the view, which the app
///         has nowhere to enter; and a slice's plate counts what the figure shows, without "part of the layout"
///   1.14 — 2026-12-23 (row L176, the owner's answer 831): the regions table is grouped by region; the line on region
///         names says how many fit the figure, in the reader's words; the regions' lens says that its colors go round,
///         by the names on the map where the figure has them; and a slice's two sentences are the screen's as well
///   1.15 — 2026-12-25 (row L179, the owner's answer 758): `sliceScale`, the scale a slice's figure was laid out at, by
///         which its plate and its method say that up and down is each document's own date, over which years, and what the
///         strip below them holds
public enum SemanticMapExport {

    // MARK: - The figure's frame

    /// What was in frame when a FIGURE was rendered — the facts a plate cannot otherwise state.
    ///
    /// A figure is a photograph of a view, and the view is not the reader's. The export builds its
    /// uniforms from its own plate rectangle, so its field of view differs from a wide Mac window's;
    /// and `SemanticMapLabelLayout` re-runs its spacing rule against that rectangle, so **the figure
    /// can name regions the on-screen reader never saw named, and omit ones they did**. Neither
    /// fact was recoverable from the plate.
    ///
    /// Figure-only, and `nil` everywhere else on purpose. The regions CSV lists every region
    /// regardless of what was on screen, so a frame sentence there would describe a framing the
    /// table does not depend on. The frame sequence is a moving camera; one frame's numbers would
    /// be false of the other 553.
    ///
    /// **It counts what the figure shows itself** (#2213), from the places the figure is drawn from, so a plate cannot
    /// give a count that its picture does not hold. Until then a plate opened "The figure covers all 314,616 documents"
    /// at any zoom. The series' cross-reference graph is framed the same way
    /// (``SeriesMapsExport/graphProvenance(index:mask:linkedDocuments:links:scopeLabel:scopedDocumentCount:lens:scopeDescription:figureTitle:labelledDocumentCount:labelledRanks:coloringLens:plateScope:frame:locale:)``).
    public struct FigureFrame: Equatable, Sendable {
        /// The camera the plate was rendered through.
        public let camera: SemanticMapCamera
        /// The plate rectangle, in points.
        public let size: CGSize
        /// How many regions this figure actually names; 0 for the graph, which names documents.
        public let labelledRegionCount: Int
        /// What the figure shows of its layout, and of the scope.
        public let inView: SemanticMapFraming.InView

        /// Creates a figure's frame.
        /// - Parameters:
        ///   - camera: The camera the plate was rendered through.
        ///   - size: The plate rectangle, in points.
        ///   - labelledRegionCount: How many regions the figure names.
        ///   - positions: Each row's place in the layout the figure draws: the map's plane, a slice or the graph's.
        ///   - scopeFlags: The scope's mask, one byte per row, `0` in scope, or `nil` with none.
        public init(camera: SemanticMapCamera, size: CGSize, labelledRegionCount: Int = 0,
                    positions: [SIMD2<Int16>], scopeFlags: [UInt8]?) {
            self.camera = camera
            self.size = size
            self.labelledRegionCount = labelledRegionCount
            inView = SemanticMapFraming.inView(positions: positions, scopeFlags: scopeFlags, camera: camera,
                                               aspect: Self.aspect(of: size))
        }

        /// The plate's width divided by its height, or 1 for a plate with no height.
        static func aspect(of size: CGSize) -> Float {
            size.height > 0 ? Float(size.width / size.height) : 1
        }

        /// The documents in view, as a sentence says them before "of the 314,616 documents".
        ///
        /// - Parameter locale: The locale that groups the count.
        /// - Returns: The count, or "none".
        func documentsShown(locale: Locale) -> String {
            guard inView.documentCount > 0 else {
                return String(localized: "semanticMap.plate.coverage.none", defaultValue: "none")
            }
            return inView.documentCount.formatted(.number.locale(locale))
        }

        /// Whether the figure reaches a height of its layout, in grid units: a slice's strip, which a figure of part of a
        /// slice may leave out, and then has nothing to say of (row L179).
        ///
        /// - Parameter y: The height.
        /// - Returns: Whether it is in the figure.
        func reaches(height y: Float) -> Bool {
            abs(y - camera.centre.y) <= camera.scale(aspect: Self.aspect(of: size)).y
        }
    }

    // MARK: - Provenance

    /// The methods statement printed above the regions CSV.
    ///
    /// **`corpusStatement` is supplied and must stay supplied.** `AnalyticsProvenance`'s default
    /// corpus caveat says counts "cover only the N volume(s) indexed on this device" — which is
    /// false here and would be a false methods statement in a file written to outlive the screen.
    /// The map is a bundled whole-series artifact: it draws all 314,616 documents with zero
    /// volumes downloaded. That is precisely the case `corpusStatement` was added for.
    ///
    /// - Parameters:
    ///   - index: The bundled map index, for the layout parameters and the generation stamp.
    ///   - scopeLabel: The scope bar's current label, or `nil` for the whole corpus.
    ///   - scopedDocumentCount: Documents inside the current scope, or `nil` when unscoped.
    ///   - lens: The colour lens in effect. **The lens itself, not its label** — a lens that
    ///     carries a `caption` carries it because the colouring is not self-explanatory, and
    ///     `provenance` is the one place that caveat can reach both export halves. Passing a label
    ///     made the caption structurally unreachable, which is how the `.provenance` lens shipped
    ///     an export that never said its categories are a plurality.
    ///   - indexedVolumeCount: Volumes this device can actually open, or **`nil` when the export
    ///     has no such affordance**. A film is the case: nobody opens a document out of a video, so
    ///     "only the N volume(s) indexed on this device can be opened from it" is not a caveat
    ///     there, it is a sentence about a thing the artifact cannot do. The frame-sequence sidecar
    ///     shipped it reading "the 0 volume(s)", which is worse than saying nothing.
    /// - Returns: The provenance block.
    /// - Parameters (figure additions, W-3):
    ///   - figureTitle: Overrides the default regions-table title — the FIGURE passes
    ///     "Semantic map", because it is a picture of the map, not of the table.
    ///   - slice: The two volumes a slice runs between, as the screen names them, when the figure shows a slice and
    ///     not the map (row Copy-5, decision 632). Its sentence, ``sliceCaveat(from:to:)``, leads the method, because a
    ///     slice figure omits its region names (a region's centre belongs to the map's plane, not the slice) and
    ///     without it the reader has no way to know why; the method then leaves out the two lines that are false of a
    ///     slice, how to read the map's position and the map's frame. The figure prints a slice's own short plate.
    ///   - sliceScale: The scale that slice was laid out at (row L179), by which its sentences say what up and down is.
    ///     `nil`, for a host that lays a slice out by its volumes' years and gives no scale, says that.
    ///   - frame: Non-nil for a FIGURE. Adds the frame and label-selection caveats, and a plate of part of the map says
    ///     so (#2213) — see ``FigureFrame``.
    ///   - scopeDescription: Non-nil for a scope of the reader's own documents (L77): the sentence under the map,
    ///     ``SemanticMapColouring/scopeSummary(reading:mask:indexedVolumeIDs:locale:)``, which says the scope is a set's own documents
    ///     and not whole volumes, how many of them have no point on the map, and, for a search, the volumes it ran
    ///     over; and for a president's term (L97), ``SemanticMapColouring/scopeSummary(term:mask:locale:)``, which
    ///     names the documents dated in it. The corpus statement carries it after the scope's count, so a file says
    ///     what the screen said.
    ///   - plateScope: Under a scope, what the figure's short plate calls it (row Copy-3, the owner's answer 287): a
    ///     set by its kind and name, a term with its successor, or a scope of volumes; `nil` states a scope by its
    ///     label as a scope of volumes. A table has no plate and needs none.
    ///   - locale: The locale the device's volumes are counted in, the reader's own by default (row Copy-1).
    public static func provenance(index: SemanticMapArtifacts.MapIndex,
                                  scopeLabel: String?,
                                  scopedDocumentCount: Int?,
                                  lens: SemanticMapLens,
                                  indexedVolumeCount: Int?,
                                  figureTitle: String? = nil,
                                  slice: (from: String, to: String)? = nil,
                                  sliceScale: SemanticMapSlice.Scale? = nil,
                                  frame: FigureFrame? = nil,
                                  scopeDescription: String? = nil,
                                  plateScope: SemanticMapPlateScope? = nil,
                                  locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        provenance(index: index, scopeLabel: scopeLabel, scopedDocumentCount: scopedDocumentCount, lens: lens,
                   indexedVolumeCount: indexedVolumeCount, figureTitle: figureTitle, slice: slice,
                   sliceScale: sliceScale, frame: frame, scopeDescription: scopeDescription, plateScope: plateScope,
                   place: .device, locale: locale)
    }

    /// The methods statement above, where the host's volumes are (#2197). On a server, which holds every volume it
    /// serves, as the web edition's does, the corpus sentence says the map draws every document whether or not a volume
    /// is on this server, and that only the volumes indexed on this server can be opened from it; and under the
    /// availability lens, the lens's name and a figure's facts line say whether a volume is on this server
    /// (`SemanticMapLens.displayName(for:)`, `plateColoring(for:)`). The rest of the statement is the device's.
    ///
    /// - Parameters:
    ///   - place: Where the host's volumes are. `.device` gives the device's statement, as the form without a place
    ///     does.
    ///   - index, scopeLabel, scopedDocumentCount, lens, indexedVolumeCount, figureTitle, slice, sliceScale, frame,
    ///     scopeDescription, plateScope, locale: As the form without a place takes them.
    public static func provenance(index: SemanticMapArtifacts.MapIndex,
                                  scopeLabel: String?,
                                  scopedDocumentCount: Int?,
                                  lens: SemanticMapLens,
                                  indexedVolumeCount: Int?,
                                  figureTitle: String? = nil,
                                  slice: (from: String, to: String)? = nil,
                                  sliceScale: SemanticMapSlice.Scale? = nil,
                                  frame: FigureFrame? = nil,
                                  scopeDescription: String? = nil,
                                  plateScope: SemanticMapPlateScope? = nil,
                                  place: LibraryPlace,
                                  locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: figureTitle ?? String(localized: "semanticMap.export.title",
                                defaultValue: "Semantic map regions"),
            // A row of the table is a region (row L176). A figure has no rows, and keeps the noun it draws.
            axisLabel: slice == nil && frame == nil
                ? String(localized: "semanticMap.export.axis.table", defaultValue: "Region")
                : String(localized: "semanticMap.export.axis", defaultValue: "Documents"),
            scopeLabel: scopeLabel,
            // Unused here — `corpusStatement` is always supplied below, so the default
            // device-limited caveat this feeds never renders. Zero is the neutral filler.
            indexedVolumeCount: indexedVolumeCount ?? 0,
            yearRange: nil,
            // The map has no date axis at all: position is projected similarity, not time.
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "semanticMap.export.unit", defaultValue: "Documents"),
            corpusStatement: corpusStatement(index: index,
                                             scopedDocumentCount: scopedDocumentCount,
                                             indexedVolumeCount: indexedVolumeCount,
                                             scopeDescription: scopeDescription,
                                             // A frame is a figure's; the regions table has none.
                                             isTable: frame == nil,
                                             place: place,
                                             locale: locale),
            extraCaveats: (slice.map { [sliceCaveat(from: $0.from, to: $0.to, scale: sliceScale, locale: locale)] } ?? [])
                + caveats(index: index, lens: lens, isSlice: slice != nil, isTable: slice == nil && frame == nil,
                          namesRegions: slice == nil && (frame?.labelledRegionCount ?? 0) > 0, place: place, locale: locale)
                // A slice is laid out on a plane of its own, and the frame's line gives a part of the map and a place on
                // the map's grid.
                + (slice == nil ? frameCaveats(index: index, frame: frame, locale: locale) : []),
            // PV-1: the volumes' documents, placed and grouped by this app's model (`semantic-map-index.json`).
            sources: [.frusText, .appModel],
            // Row Copy-3 (D1): the short plate a figure prints in place of the method above. A slice prints its own
            // (row Copy-5, decision 632), because the map's sentence on position, a map with no axis, is false of a
            // slice, whose axes are two volumes' meaning and time.
            plate: { () -> AnalyticsProvenance.Plate in
                let scope = SemanticMapPlateScope.counted(plateScope, scopeLabel: scopeLabel,
                                                          documents: scopedDocumentCount)
                guard let slice else {
                    return plate(index: index, scope: scope, lens: lens, frame: frame, place: place, locale: locale)
                }
                return slicePlate(index: index, from: slice.from, to: slice.to, scale: sliceScale, scope: scope, lens: lens,
                                  frame: frame, place: place, locale: locale)
            }())
    }

    /// The slice's two volumes as its plate and CSV name them (the owner's ruling in row *1.1's copy pass*, answer 382):
    /// each by its short citation, "FRUS, 1961–1963, vol. V", the second by its locator alone where the two share
    /// their years, "vol. XIV", since whoever reads an exported figure hasn't seen the screen's volume ids. A volume
    /// the catalogue does not know is named by its id, as the screen names it.
    ///
    /// - Parameters:
    ///   - negative: The left end's id, and its catalogue entry where the catalogue knows it.
    ///   - positive: The right end's id and entry.
    /// - Returns: The two names, for ``provenance(index:scopeLabel:scopedDocumentCount:lens:indexedVolumeCount:figureTitle:slice:frame:scopeDescription:plateScope:locale:)``'s `slice`.
    public static func sliceVolumeNames(negative: (id: String, entry: VolumeManifestEntry?),
                                        positive: (id: String, entry: VolumeManifestEntry?)) -> (from: String, to: String) {
        let left = negative.entry.map(FRUSShortCitation.init)
        let right = positive.entry.map(FRUSShortCitation.init)
        func named(_ short: FRUSShortCitation?, id: String) -> String {
            short.map { CitationPlainText.plain($0.volume(in: .historyAtState)) } ?? id
        }
        var to = named(right, id: positive.id)
        if let left, let right, !right.names.isEmpty, left.names == right.names {
            let shared = (["FRUS"] + right.names).joined(separator: ", ") + ", "
            if to.hasPrefix(shared) { to.removeFirst(shared.count) }
        }
        return (named(left, id: negative.id), to)
    }

    /// A volume's name before the rest of a sentence: a short citation, whose commas set its parts apart, takes one
    /// after it too, "from FRUS, 1961–1963, vol. V, toward vol. XIV" (the owner's ruling, answer 382), as a date with its
    /// year does; an id takes none.
    public static func closed(_ name: String) -> String { name.contains(", ") ? name + "," : name }

    /// How to read a place on the map, on a figure's plate, and since row L176 under the map on screen and in what
    /// VoiceOver says of it, where it spoke of a layout that preserves local similarity.
    public static var mapPosition: String {
        String(localized: "semanticMap.plate.position",
               defaultValue: "Documents near each other are alike in meaning, but distance between far-apart regions means nothing.")
    }

    /// What left to right is on a slice, on its figure's plate and under it on screen (row L176).
    ///
    /// - Parameters:
    ///   - negative: The volume at the left end, by ``sliceVolumeNames(negative:positive:)``.
    ///   - positive: The volume at the right end.
    /// - Returns: The sentence.
    static func sliceAcross(from negative: String, to positive: String) -> String {
        String(format: String(localized: "semanticMap.plate.slice.across %@ %@",
                              defaultValue: "Left to right is how far each document leans in meaning from %1$@ toward %2$@."),
               closed(negative), positive)
    }

    /// How far to trust a place on a slice, beside ``sliceAcross(from:to:)``. On a slice by each document's own date it
    /// speaks of left to right alone, which it follows, since a date is not approximate (row L179).
    ///
    /// - Parameter height: What up and down is.
    /// - Returns: The sentence.
    static func sliceApproximate(_ height: SemanticMapSlice.Scale.Height) -> String {
        switch height {
        case .documentDates:
            return String(localized: "semanticMap.plate.slice.approximate.dates",
                          defaultValue: "That distance is approximate, so a small gap means little.")
        case .volumeYears:
            return String(localized: "semanticMap.plate.slice.approximate",
                          defaultValue: "Positions are approximate, so a small gap means little.")
        }
    }

    /// What a slice's strip holds, as a sentence for its figure, for VoiceOver and for an iPhone's line: "The strip at the
    /// bottom holds the 455 dated before 1860." (row L179), or `nil` when it is empty. The strip's label counts the same
    /// documents (``SemanticMapSlice/stripContents(_:locale:)``).
    ///
    /// - Parameters:
    ///   - scale: The slice's scale.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The sentence.
    public static func sliceStrip(_ scale: SemanticMapSlice.Scale, locale: Locale = .autoupdatingCurrent) -> String? {
        guard case .documentDates(let days) = scale.height,
              let holds = SemanticMapSlice.stripContents(scale, locale: locale) else { return nil }
        switch (scale.earlyCount, scale.undatedCount) {
        case (1, 0):
            return String(format: String(localized: "semanticMap.plate.slice.strip.early.one %@",
                                         defaultValue: "The strip at the bottom holds the one dated before %@."),
                          String(SeriesMapArtifacts.civil(days.lowerBound).year))
        case (0, 1):
            return String(localized: "semanticMap.plate.slice.strip.undated.one",
                          defaultValue: "The strip at the bottom holds the one with no date.")
        default:
            return String(format: String(localized: "semanticMap.plate.slice.strip %@",
                                         defaultValue: "The strip at the bottom holds the %@."), holds)
        }
    }

    /// The sentence that leads a slice figure's method (row Copy-5, decision 632): what a slice is, what its two
    /// directions show, and why the map's region names are not on it. Until Copy-5 the app wrote it, as "This figure
    /// shows a SLICE (… → …), not a map: the horizontal axis is the slice projection and the vertical axis is time", and
    /// the figure printed the whole method in place of a plate.
    ///
    /// - Parameters:
    ///   - negative: The volume at the left end, by ``sliceVolumeNames(negative:positive:)``.
    ///   - positive: The volume at the right end.
    ///   - scale: The scale the slice was laid out at (row L179): by the documents' own dates, the sentences give the first
    ///     and the last day of the axis, since a figure has no ticks, and what the strip holds. `nil` is a slice by the
    ///     volumes' years.
    ///   - locale: The locale that writes the days and groups the counts.
    /// - Returns: The sentences.
    public static func sliceCaveat(from negative: String, to positive: String, scale: SemanticMapSlice.Scale? = nil,
                                   locale: Locale = .autoupdatingCurrent) -> String {
        if let scale, case .documentDates(let days) = scale.height {
            return [
                String(format: String(
                    localized: "semanticMap.export.caveat.slice.dates %@ %@ %@ %@",
                    defaultValue: "Slice: in place of the map, this figure lays the documents out between two volumes. Left to right is how far each document leans in meaning from %1$@ toward %2$@. Up and down is the date its editors gave it, from %3$@ to %4$@, with later dates higher. A document dated to a span sits at the middle of its span."),
                    closed(negative), positive, SeriesMapsExport.openingDayName(days.lowerBound, locale: locale),
                    // The sentence's own comma follows it.
                    SeriesMapsExport.dayName(days.upperBound, locale: locale)),
                sliceStrip(scale, locale: locale),
                String(localized: "semanticMap.export.caveat.slice.names",
                       defaultValue: "The map’s region names are left out, because a region’s place is on the map and not on the slice."),
            ].compactMap { $0 }.joined(separator: " ")
        }
        return String(format: String(
            localized: "semanticMap.export.caveat.slice %@ %@",
            defaultValue: "Slice: in place of the map, this figure lays the documents out between two volumes. Left to right is how far each document leans in meaning from %1$@ toward %2$@. Up and down is the middle year its volume covers, with later years higher, not the document’s own date. The map’s region names are left out, because a region’s place is on the map and not on the slice."),
            closed(negative), positive)
    }

    /// The short plate under a slice's figure (row Copy-5, decision 632, written to the guide rather than copied from
    /// the map's): what the figure covers, then what decides where a document sits, left to right and up and down, and
    /// how far to trust it; then who measured it, and under the regions' lens what the colors are. The map's sentence
    /// that it has no axis is false here, and a slice names no region, so the scope's sentence says what it colors and
    /// not which regions it names. The volumes are named by ``sliceVolumeNames(negative:positive:)``.
    ///
    /// **Up and down by the slice's own scale** (row L179): by the documents' own dates it gives the years the axis covers,
    /// since a figure draws no ticks, and what the strip holds, where the figure reaches it.
    private static func slicePlate(index: SemanticMapArtifacts.MapIndex, from negative: String, to positive: String,
                                   scale: SemanticMapSlice.Scale?, scope: (SemanticMapPlateScope, Int)?,
                                   lens: SemanticMapLens, frame: FigureFrame?, place: LibraryPlace,
                                   locale: Locale) -> AnalyticsProvenance.Plate {
        let height = scale?.height ?? .volumeYears
        var reading = [
            coverageSentence(index: index, frame: frame, isSlice: true, locale: locale),
            sliceAcross(from: negative, to: positive),
        ]
        switch height {
        case .documentDates:
            reading += [
                sliceApproximate(height),
                String(format: String(
                    localized: "semanticMap.plate.slice.height.dates %@ %@",
                    defaultValue: "Up and down is each document’s date, from %1$@ to %2$@, with later dates higher."),
                    String(scale?.minYear ?? 0), String(scale?.maxYear ?? 0)),
                String(localized: "semanticMap.plate.slice.spans",
                       defaultValue: "A document dated to a span sits at the middle of its span."),
            ]
            let strip = SemanticMapSlice.gutterY * Float(SemanticAxis.sliceExtent)
            if let scale, frame?.reaches(height: strip) ?? true, let holds = sliceStrip(scale, locale: locale) {
                reading.append(holds)
            }
        case .volumeYears:
            reading += [
                String(localized: "semanticMap.plate.slice.height",
                       defaultValue: "Up and down is the middle year its volume covers, with later years higher, not its own date."),
                sliceApproximate(height),
            ]
        }
        var making = [String(localized: "semanticMap.plate.slice.measured",
                             defaultValue: "An AI model measured each document’s meaning, and FRUS Explorer placed the documents by it.")]
        if lens == .cluster {
            making.append(String(localized: "semanticMap.plate.slice.colors",
                                 defaultValue: "The colors show the semantic map’s regions: similarity clusters that an AI model and a clustering algorithm measured."))
        }
        // The scope's sentence alone: a slice names no region, so the map's "It names only their regions" is not said.
        return AnalyticsProvenance.Plate(
            paragraphs: [reading.joined(separator: " "), making.joined(separator: " ")],
            scope: scopeSentences(scope, namesRegions: false, frame: frame, locale: locale),
            coloring: lens.plateColoring(for: place))
    }

    /// What every plate of the map's figure opens with (row Copy-3): the documents the map counted, and the day; and,
    /// for a figure of part of the map, that it is a part, and how many of them it shows (#2213, the owner's answer
    /// 567). A part of a slice says only how many it shows (row L169, the owner's answer 728): it said "part of the
    /// layout", and a reader has no other name for what a slice is a part of.
    ///
    /// - Parameters:
    ///   - index: The map's index.
    ///   - frame: The figure's frame, or `nil` for a host that gives none, whose figure is taken to show the whole map.
    ///   - isSlice: Whether the figure shows a slice, which is a layout of its own and not the map.
    ///   - locale: The locale that groups the counts and writes the day.
    /// - Returns: The sentence.
    private static func coverageSentence(index: SemanticMapArtifacts.MapIndex, frame: FigureFrame?,
                                         isSlice: Bool = false, locale: Locale) -> String {
        let counted = AnalyticsProvenance.dayText(ofStamp: index.generated, locale: locale) ?? index.generated
        let documents = CountCopy.documents(index.documentCount, locale: locale)
        guard let frame, !frame.inView.isWhole else {
            return String(format: String(
                localized: "semanticMap.plate.coverage.whole %@ %@",
                defaultValue: "The figure covers all %1$@ FRUS Explorer counted in the series on %2$@."),
                documents, counted)
        }
        let part = isSlice
            ? String(localized: "semanticMap.plate.coverage.part.slice %@ %@ %@",
                     defaultValue: "The figure shows %1$@ of the %2$@ FRUS Explorer counted in the series on %3$@.")
            : String(localized: "semanticMap.plate.coverage.part %@ %@ %@",
                     defaultValue: "The figure shows part of the map, with %1$@ of the %2$@ FRUS Explorer counted in the series on %3$@.")
        return String(format: part, frame.documentsShown(locale: locale), documents, counted)
    }

    /// The scope's sentences on a plate of the map's figure (row Copy-3): what the figure colors of the scope, and,
    /// where the figure names regions and the scope holds enough documents for one to be named, that it names only
    /// theirs. Where part of the scope lies outside the figure, the first sentence says how much of it is shown, and
    /// where all of it does, that the figure does not show it (#2213, the owner's answer 567).
    ///
    /// - Parameters:
    ///   - scope: The scope and its count, or `nil` for none.
    ///   - namesRegions: Whether the figure names regions at all; a slice's does not.
    ///   - frame: The figure's frame, or `nil` for a host that gives none.
    ///   - locale: The locale that writes the scope's count and days.
    /// - Returns: The sentences, or none without a scope.
    private static func scopeSentences(_ scope: (SemanticMapPlateScope, Int)?, namesRegions: Bool,
                                       frame: FigureFrame?, locale: Locale) -> [String] {
        guard case let (scope, count)? = scope else { return [] }
        if count == 0 {
            return [SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "semanticMap.plate.scope.none %@",
                defaultValue: "None of the documents is %@, so this figure colors none."),
                scope.phrase(locale: locale)))]
        }
        let documents = scope.documents(count, locale: locale)
        let shown = frame?.inView.scopedDocumentCount ?? count
        guard shown > 0 else {
            return [SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "semanticMap.plate.scope.outside %@",
                defaultValue: "This figure does not show the %@, so it colors none."), documents))]
        }
        var sentences = [colorsSentence(documents, count: count, shown: shown, locale: locale)]
        // A region is named under a scope only where it holds five of the scope's documents (the labels' rule), so a
        // smaller scope's figure names none and the sentence would mislead; and so would it on a figure zoomed in to
        // where no region is named (#2213).
        if namesRegions && count >= SemanticMapLabelLayout.minimumLabelledInScope
            && (frame?.labelledRegionCount ?? 1) > 0 {
            sentences.append(String(localized: "semanticMap.plate.scope.regions",
                                    defaultValue: "It names only their regions."))
        }
        return sentences
    }

    /// What a plate says of a scope its figure colors, and names nothing of: that it only colors the scope's documents,
    /// and, where some of them lie outside the figure, how many it shows. The map's figure and a slice's say it, and so
    /// does the cross-references' where it shows no label (row L169, the owner's answer 728).
    ///
    /// - Parameters:
    ///   - documents: The scope's documents, counted (``SemanticMapPlateScope/documents(_:locale:)``).
    ///   - count: How many they are.
    ///   - shown: How many of them the figure shows, at least one.
    ///   - locale: The locale that groups the count shown.
    /// - Returns: The sentence.
    static func colorsSentence(_ documents: String, count: Int, shown: Int, locale: Locale) -> String {
        guard shown < count else {
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "semanticMap.plate.scope %@",
                defaultValue: "This figure only colors the %@."), documents))
        }
        return SemanticMapPlateScope.insideQuotes(String(format: String(
            localized: "semanticMap.plate.scope.part %@ %@",
            defaultValue: "This figure only colors the %1$@, and shows %2$@ of them."),
            documents, shown.formatted(.number.locale(locale))))
    }

    /// The short plate under a figure of the map (row Copy-3; D1 and the owner's answer 287, whose text it is): what the
    /// figure covers and how to read position; then who placed the documents in regions and who named them; and under
    /// a scope, what the figure colors of it and which regions it names. The lens is in the facts line, and under any
    /// lens but the regions' the map's regions are named, not colored.
    ///
    /// The method block's sentence that the map is experimental is not here (decision 597, kept by the owner's answer
    /// 287), and the CSV keeps it.
    private static func plate(index: SemanticMapArtifacts.MapIndex, scope: (SemanticMapPlateScope, Int)?,
                              lens: SemanticMapLens, frame: FigureFrame?, place: LibraryPlace,
                              locale: Locale) -> AnalyticsProvenance.Plate {
        let clustered = CountCopy.documents(index.documentCount - index.layout.unclusteredCount, locale: locale)
        let covers = coverageSentence(index: index, frame: frame, locale: locale)
        let regions = lens == .cluster
            ? String(format: String(
                localized: "semanticMap.plate.regions %@",
                defaultValue: "An AI model and a clustering algorithm measured the entire FRUS corpus and placed %@ in similarity clusters, represented on the map as colored regions."),
                clustered)
            : String(format: String(
                localized: "semanticMap.plate.regions.named %@",
                defaultValue: "An AI model and a clustering algorithm measured the entire FRUS corpus and placed %@ in similarity clusters, represented on the map as named regions."),
                clustered)
        return AnalyticsProvenance.Plate(
            paragraphs: [
                [covers,
                 String(localized: "semanticMap.plate.axis", defaultValue: "The map has no axis, scale, or origin."),
                 mapPosition,
                ].joined(separator: " "),
                [regions,
                 String(localized: "semanticMap.plate.measurement",
                        defaultValue: "These clusters reflect a computational measurement, not any editor’s judgment."),
                 String(localized: "semanticMap.plate.names",
                        defaultValue: "FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents."),
                ].joined(separator: " "),
            ],
            scope: scopeSentences(scope, namesRegions: true, frame: frame, locale: locale),
            coloring: lens.plateColoring(for: place))
    }

    /// The corpus sentence, which has to say two different numbers that are easy to conflate: what
    /// the map draws (the whole series, from the bundle) and what this device could open (the
    /// volumes actually indexed here).
    ///
    /// **Under a scope it claims no more than is true** (row L126). Until L126 it said that every count in the export was
    /// taken inside the scope, over a line that counts the whole map's regions and, on a figure, one that gives the
    /// documents in view out of the map's. The regions table's own counts are the scope's
    /// (``SemanticMapLabelLayout/listedClusters(_:scope:)``), so a table says that of itself; a figure gives the scope's
    /// count, or the scope's own sentence, and nothing more.
    private static func corpusStatement(index: SemanticMapArtifacts.MapIndex,
                                        scopedDocumentCount: Int?,
                                        indexedVolumeCount: Int?,
                                        scopeDescription: String?,
                                        isTable: Bool,
                                        place: LibraryPlace,
                                        locale: Locale) -> String {
        // Row Copy-3: the day the map counted its documents (decision 566), and the count grouped, where the sentence
        // said "a bundled artifact covering all 314616 documents in the published series". On a server (#2197), which
        // holds every volume it serves, a volume is on it or not, and none is downloaded.
        let counted = switch place {
        case .device: String(localized: "semanticMap.export.caveat.corpus.counted %@ %@",
                             defaultValue: "Corpus: the map covers all %1$@ FRUS Explorer counted in the published series on %2$@, and draws them whether or not a volume has been downloaded.")
        case .server: String(localized: "semanticMap.export.caveat.corpus.counted.server %@ %@",
                             defaultValue: "Corpus: the map covers all %1$@ FRUS Explorer counted in the published series on %2$@, and draws them whether or not a volume is on this server.")
        }
        let whole = String(format: counted,
            CountCopy.documents(index.documentCount, locale: locale),
            AnalyticsProvenance.dayText(ofStamp: index.generated, locale: locale) ?? index.generated)
        // The device-reach clause only where the reader can act on it.
        let base = indexedVolumeCount.map { count in
            // #1374 review, round 1: "(s)" read "1 volume(s)" and the count went ungrouped.
            let reach = switch place {
            case .device: String(localized: "semanticMap.export.caveat.corpus.reach %@",
                                 defaultValue: "Only the %@ indexed on this device can be opened from it.")
            case .server: String(localized: "semanticMap.export.caveat.corpus.reach.server %@",
                                 defaultValue: "Only the %@ indexed on this server can be opened from it.")
            }
            return whole + " " + String(format: reach, CountCopy.volumes(count, locale: locale))
        } ?? whole
        guard let scopedDocumentCount else { return base }
        // A scope of the reader's own documents says what the screen said of it (L77): the set's documents and not
        // whole volumes, those with no point, and a search's reach; and so does a president's term (L97). Each of those
        // sentences counts the scope's documents, so the statement before it no longer does (row Copy-3).
        if let scopeDescription {
            let sentences = isTable
                ? [base, String(localized: "semanticMap.export.caveat.scoped.table.described",
                                defaultValue: "This table counts only documents inside the current scope."), scopeDescription]
                : [base, scopeDescription]
            return sentences.joined(separator: " ")
        }
        let count = scopedDocumentCount.formatted(.number.locale(locale))
        guard isTable else {
            return base + " " + String(format: String(
                localized: "semanticMap.export.caveat.scoped.figure %@",
                defaultValue: "The current scope covers %@ of those documents."), count)
        }
        return base + " " + String(format: String(
            localized: "semanticMap.export.caveat.scoped.table %@",
            defaultValue: "The current scope covers %@ of those documents, and this table counts only documents inside it."),
            count)
    }

    /// What the series' chronology says of a scope whose own sentence follows it and counts its documents (row Copy-3), so
    /// that the count is said once. The map's statement said it too until row L126, when it was not true of the map.
    static var scopedDescribedSentence: String {
        String(localized: "semanticMap.export.caveat.scoped.described",
               defaultValue: "Every count in this export is taken inside the current scope.")
    }

    /// The method line (the owner's ruling in row *1.1's copy pass*, answer 386): how the map was made, in two sentences
    /// whose figures are read from the index's notes (``MethodSteps``). Where a note is not in the form
    /// `SemanticVectorsGenerator` writes, the line gives the notes as written, so it never states a step the map did not
    /// take; `SemanticMapHostTests` holds the bundled index to the form. The algorithms' names stay, since in the
    /// method they answer the reader's question (rule 7).
    ///
    /// - Parameters:
    ///   - layout: The map index's layout record.
    ///   - locale: The locale that groups the figures.
    /// - Returns: The line.
    static func methodLine(_ layout: SemanticMapArtifacts.MapIndex.Layout, locale: Locale) -> String {
        func number(_ value: Int) -> String { value.formatted(.number.locale(locale)) }
        guard let steps = MethodSteps(layout) else {
            return String(format: String(
                localized: "semanticMap.export.caveat.method.notes %@ %@ %@ %@ %@",
                defaultValue: "Method: %1$@ from %2$@ dimensions (neighbors %3$@), clustered with %4$@. Labels: %5$@."),
                layout.method, number(layout.sourceDims), number(layout.neighbors), layout.clustering,
                layout.labelSampling)
        }
        // Two sentences, joined with a space into one line of the CSV.
        let reduced = String(format: String(
            localized: "semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@",
            defaultValue: "Method: each document’s %1$@-dimension embedding was reduced to %2$@ dimensions (PCA) and then to the map’s two (UMAP, %3$@ distance, %4$@ neighbors), and clustered with HDBSCAN, at least %5$@ documents to a cluster."),
            number(layout.sourceDims), number(steps.pcaDimensions), steps.metric, number(layout.neighbors),
            number(steps.minimumClusterSize))
        let named = String(format: String(
            localized: "semanticMap.export.caveat.method.labels %@ %@ %@",
            defaultValue: "Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to %1$@ of its documents, sampled evenly: %2$@ of the %3$@ clustered."),
            number(steps.sampleLimit), number(steps.sampled), number(steps.clustered))
        return reduced + " " + named
    }

    /// The figures ``methodLine(_:locale:)`` states, read from the three notes `SemanticVectorsGenerator`'s packer writes
    /// into the map index: `"PCA-50 -> UMAP-2 (cosine)"`, `"HDBSCAN(min_cluster_size=250) over the 2-D embedding"` and
    /// `"c-TF-IDF over up to 300 stride-sampled documents per cluster (41670 read of 226557 clustered)"`.
    struct MethodSteps: Equatable {
        /// The dimensions PCA reduced each embedding to.
        let pcaDimensions: Int
        /// The distance UMAP measured, "cosine".
        let metric: String
        /// HDBSCAN's smallest cluster.
        let minimumClusterSize: Int
        /// The most documents of a cluster read to name it.
        let sampleLimit: Int
        /// The documents read to name the clusters.
        let sampled: Int
        /// The documents in a cluster.
        let clustered: Int

        /// The figures of `layout`, or `nil` where a note is not in the packer's form.
        ///
        /// - Parameter layout: The map index's layout record.
        init?(_ layout: SemanticMapArtifacts.MapIndex.Layout) {
            guard let method = Self.captures(#"^PCA-(\d+) -> UMAP-2 \(([a-z]+)\)$"#, in: layout.method),
                  let clustering = Self.captures(#"^HDBSCAN\(min_cluster_size=(\d+)\) over the 2-D embedding$"#,
                                                 in: layout.clustering),
                  let labels = Self.captures(
                    #"^c-TF-IDF over up to (\d+) stride-sampled documents per cluster \((\d+) read of (\d+) clustered\)$"#,
                    in: layout.labelSampling),
                  let pcaDimensions = Int(method[0]), let minimumClusterSize = Int(clustering[0]),
                  let sampleLimit = Int(labels[0]), let sampled = Int(labels[1]), let clustered = Int(labels[2])
            else { return nil }
            self.pcaDimensions = pcaDimensions
            metric = method[1]
            self.minimumClusterSize = minimumClusterSize
            self.sampleLimit = sampleLimit
            self.sampled = sampled
            self.clustered = clustered
        }

        /// The groups `pattern` captures in the whole of `text`, or `nil` where it does not match.
        private static func captures(_ pattern: String, in text: String) -> [String]? {
            guard let expression = try? NSRegularExpression(pattern: pattern),
                  let match = expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
            else { return nil }
            return (1..<match.numberOfRanges).compactMap { Range(match.range(at: $0), in: text).map { String(text[$0]) } }
        }
    }

    /// The caveats, every one of which is a fact the reader can otherwise only get off the screen.
    ///
    /// - Parameters:
    ///   - index: The map's index.
    ///   - lens: The lens in effect.
    ///   - isSlice: Whether the figure shows a slice, whose own sentence says how to read position (row Copy-5).
    ///   - isTable: Whether this is the regions table, whose rows count each region's documents in four eras, and which
    ///     says how a document gets its era (row L176, the owner's answer 831). A figure prints no era counts.
    ///   - namesRegions: Whether it is a figure with region names on it, which the regions' lens sends a reader to
    ///     (``SemanticMapLens/caption(namesRegions:)``).
    ///   - locale: The locale that groups the counts.
    /// - Returns: The caveats.
    private static func caveats(index: SemanticMapArtifacts.MapIndex,
                                lens: SemanticMapLens, isSlice: Bool = false, isTable: Bool = false,
                                namesRegions: Bool = false, place: LibraryPlace, locale: Locale) -> [String] {
        let layout = index.layout
        // The sentence the map already prints under itself. An export that dropped it would let a reader treat the
        // distance between two rows' centres as a measurement. A slice's figure leaves it out (row Copy-5): its "no
        // axis, no scale and no origin" is false of a slice, whose own sentence leads the method.
        // The owner's wording (row 1.1's copy pass, answer 384), the plate's own for the same fact.
        let position = String(localized: "semanticMap.export.caveat.layout",
                              defaultValue: "How to read position: documents near each other are alike in meaning, but the distance and direction between far-apart regions mean nothing. The map has no axis, scale, or origin.")
        var lines: [String] = (isSlice ? [] : [position]) + [
            // The owner's wording (row 1.1's copy pass, answer 383), after the plate's (answer 287). The next line
            // counts the clustered documents, so this one doesn't.
            String(localized: "semanticMap.export.caveat.experimental",
                   defaultValue: "The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents."),
            // Row Copy-3: the counts grouped, where they read "140 regions cover 226557 documents".
            String(format: String(
                localized: "semanticMap.export.caveat.unclustered.v2 %@ %@ %@",
                defaultValue: "Coverage: %1$@ regions cover %2$@. The other %3$@ sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name."),
                index.clusters.count.formatted(.number.locale(locale)),
                CountCopy.documents(index.documentCount - layout.unclusteredCount, locale: locale),
                layout.unclusteredCount.formatted(.number.locale(locale))),
        ] + (isTable ? [
            String(localized: "semanticMap.export.caveat.eras",
                   defaultValue: "Eras: a document counts in the era its volume covers, by the years in the volume’s title, not by its own date."),
        ] : []) + [
            methodLine(layout, locale: locale),
            // The owner's wording (row 1.1's copy pass, answer 387): the day month first, and no digest, which the
            // reader can't use (rule 14).
            String(format: String(
                localized: "semanticMap.export.caveat.artifact.v2 %@",
                defaultValue: "Map data: made on %@, from a fixed random seed, so the same data always draws the same map."),
                AnalyticsProvenance.dayText(ofStamp: index.generated, locale: locale) ?? index.generated),
            String(format: String(
                localized: "semanticMap.export.caveat.lens %@",
                defaultValue: "Color lens in effect when this export was taken: %1$@. The lens changes only what the points are colored by, never where they sit."),
                lens.displayName(for: place)),
            // The owner's wording (row 1.1's copy pass, answer 385), which said "no titles or dates" until row L179: a slice is
            // laid out by the documents' dates, and a scope can be a range of them, from the app's other files.
            String(localized: "semanticMap.export.caveat.identity",
                   defaultValue: "The map’s data holds each document’s position and region, but no titles. So an export from it can name regions and counts, but not a document."),
        ]
        // The lens's OWN caveat, which until now reached only the on-screen legend. A lens carries
        // a caption exactly when its colouring would otherwise overstate the evidence — the
        // provenance lens's categories are a plurality, not a majority, for 76 of the 478 volumes it
        // colours (the caption carries the measured figures) — so
        // an export without it is an export that overstates. Appended last, beside the lens line
        // it qualifies.
        if let caption = lens.caption(namesRegions: namesRegions) { lines.append(caption) }
        return lines
    }

    /// What a figure can say about its own framing, and nothing when there is no figure.
    ///
    /// Two lines, because they answer two different questions a reader of a published plate
    /// will have: *what am I looking at*, and *why are these the names on it*.
    ///
    /// - Parameters:
    ///   - index: The map's index.
    ///   - frame: The figure's frame, or `nil` where there is no figure.
    ///   - locale: The locale that groups the numbers.
    /// - Returns: The lines.
    private static func frameCaveats(index: SemanticMapArtifacts.MapIndex,
                                     frame: FigureFrame?, locale: Locale) -> [String] {
        guard let frame else { return [] }
        var lines = [frameSentence(frame, index: index, locale: locale)]
        // Only when the figure carries names at all. A slice's figure has none, and prints no frame line (row Copy-5).
        if frame.labelledRegionCount > 0 {
            let regions = index.clusters.count
            lines.append(frame.labelledRegionCount >= regions
                ? String(format: String(localized: "semanticMap.export.caveat.frame.labels.all %@",
                                        defaultValue: "Region names shown: all %@."),
                         frame.labelledRegionCount.formatted(.number.locale(locale)))
                : CountCopy.phrase(
                    frame.labelledRegionCount,
                    one: String(localized: "semanticMap.export.caveat.frame.labels.some.one",
                                defaultValue: "Region names shown: the %1$@ of %2$@ that fits this figure. FRUS Explorer’s own window may show others."),
                    many: String(localized: "semanticMap.export.caveat.frame.labels.some.many",
                                 defaultValue: "Region names shown: the %1$@ of %2$@ that fit this figure. FRUS Explorer’s own window may show others."),
                    then: [regions.formatted(.number.locale(locale))], locale: locale))
        }
        return lines
    }

    /// The method's line on how much of the map a figure shows (row L169, the owner's answer 728), in the form of the
    /// cross-references' own (``SeriesMapsExport``'s frame line, row L126). A part gives its count of documents, since an
    /// image's metadata holds this line and not the plate, and its place on the map's own grid, by which two figures can
    /// be told to show the same part, and says the numbers do no more. Until L169 the line gave the same numbers as
    /// "recorded so this exact view can be restored", which nothing in the app can do.
    ///
    /// **A figure shows the whole map where every document is in view** (#2213). That was read off the camera, which had
    /// to reach 32,768 grid units each way, the whole of the grid's int16 plane; but the map is laid out to 30,000 and the
    /// app frames it at that (`frameAll`), so no figure the app made ever said it.
    ///
    /// - Parameters:
    ///   - frame: The figure's frame.
    ///   - index: The map's index.
    ///   - locale: The locale that groups the numbers.
    /// - Returns: The line.
    private static func frameSentence(_ frame: FigureFrame, index: SemanticMapArtifacts.MapIndex,
                                      locale: Locale) -> String {
        func number(_ value: Int) -> String { value.formatted(.number.locale(locale)) }
        guard !frame.inView.isWhole else {
            return String(localized: "semanticMap.export.frame.whole",
                          defaultValue: "Frame: the figure shows the whole map.")
        }
        let visible = frame.camera.scale(aspect: FigureFrame.aspect(of: frame.size))
        let shows = String(format: String(
            localized: "semanticMap.export.frame.part %@ %@",
            defaultValue: "Frame: the figure shows part of the map, with %1$@ of its %2$@."),
            frame.documentsShown(locale: locale), CountCopy.documents(index.documentCount, locale: locale))
        // Three sentences after the first, joined into one line of the method.
        let place = String(format: String(
            localized: "semanticMap.export.frame.place %@ %@ %@ %@ %@ %@",
            defaultValue: "The figure is centered at %1$@ across and %2$@ up on the map’s own grid, which runs from %3$@ to %4$@ each way. It is %5$@ units wide and %6$@ high. These numbers only record which part of the map is shown."),
            number(Int(frame.camera.centre.x)), number(Int(frame.camera.centre.y)),
            number(-index.gridExtent), number(index.gridExtent),
            number(Int(visible.x * 2)), number(Int(visible.y * 2)))
        return shows + " " + place
    }

    // MARK: - Table

    /// One row per region, in the order the map ranks them.
    ///
    /// The ranking is document count descending with an id tiebreak — the same comparator
    /// `SemanticMapLabelLayout` uses to decide which labels get drawn, so the top of this table is
    /// the set of names a reader actually sees. Every region is listed, not just the ~22 the
    /// canvas has room for: the drawing cap is a space compromise, not a fact about the data, and
    /// the cross-reference graph's accessibility list sets the same precedent.
    ///
    /// Under a scope, every region with a document in scope, its documents and their four eras both counted in the
    /// scope (row L126).
    ///
    /// - Parameters:
    ///   - clusters: The regions to list: ``SemanticMapLabelLayout/listedClusters(_:scope:)``, which counts them in the
    ///     scope when one is on.
    ///   - termCount: How many of each region's terms to name.
    /// - Returns: The table, ready for `provenancedCSV`.
    public static func regionsTable(clusters: [SemanticMapArtifacts.Cluster],
                                    termCount: Int = 4) -> ChartInspectorData {
        let ranked = clusters.sorted {
            $0.documentCount == $1.documentCount ? $0.id < $1.id
                                                 : $0.documentCount > $1.documentCount
        }
        let eras = CoverageEra.allCases
        let columns = [
            String(localized: "semanticMap.export.column.region", defaultValue: "Region"),
            String(localized: "semanticMap.export.column.terms", defaultValue: "Terms"),
            String(localized: "semanticMap.export.column.documents", defaultValue: "Documents"),
            String(localized: "semanticMap.export.column.x", defaultValue: "Center X"),
            String(localized: "semanticMap.export.column.y", defaultValue: "Center Y"),
        ] + eras.map(\.label)
        let rows = ranked.map { cluster -> [String] in
            // `eraCounts` is keyed by CoverageEra's raw value as a string — the artifact's own
            // note says it is stored that way so a reader can say *when* as well as *what*. This
            // is that reader: until now nothing in the app read the field.
            let eraCells = eras.map { era in String(cluster.eraCounts["\(era.rawValue)"] ?? 0) }
            return [
                String(cluster.id),
                cluster.terms.prefix(termCount).joined(separator: " "),
                String(cluster.documentCount),
                String(cluster.centreX),
                String(cluster.centreY),
            ] + eraCells
        }
        return ChartInspectorData(
            id: "semanticMap.regions",
            title: String(localized: "semanticMap.export.table.title",
                          defaultValue: "Semantic map regions"),
            columns: columns,
            rowCells: rows)
    }
}

// MARK: - SemanticMapPlateScope

/// What a figure's short plate says of its scope (row Copy-3, the owner's answer 287): which documents the scope
/// holds, named as the reader chose them, so that one sentence can say what the map's figure or a series map's colors,
/// labels or draws of them.
///
/// **A term names its successor**, since the day it ends on is the day the successor took office (rows L97 and L168,
/// ``SemanticMapColouring/scopeSummary(term:mask:locale:)``): "dated in the Kennedy administration, from January 20,
/// 1961, to November 22, 1963, the day Johnson took office". A plate names a president by surname, as the
/// owner's lines do, and the days that follow tell the two Johnsons, Roosevelts and Bushes apart.
///
/// Version history:
///   1.0 — 2026-12-07: row Copy-3 (the owner's answer 287) — initial implementation
///   1.1 — 2026-12-08: row Copy-4 (the owner's answer 307) — a name that ends in a question mark, an exclamation mark
///         or a period takes no mark after it, and a comma after a name still goes inside (`insideQuotes`)
///   1.2 — 2026-12-21: row L169 (the owner's answer 728) — `insideQuotes` sets the marks of the app's sentences on
///         screen that quote a name the reader gave, as it does an export's
///   1.3 — 2026-12-21: row L169 (the owner's answer 738) — `quotedList(_:locale:)`, which sets the commas of a list of
///         names; a map's capture names its scope by `phrase(locale:)`
///   1.4 — 2026-12-22: row L168 (the owner's answer 743) — a term ends on the day the successor took office, where it
///         ended the day before
///   1.5 — 2026-12-25: row L179 (the owner's answer 757) — a range of dates (`range(_:)`)
///   1.6 — 2026-12-26 (#2432): `insideQuotes(_:)` and `quotedList(_:locale:)` public, for the web edition's own sentences
///         that quote a name
///   1.7 — 2026-12-31: row L217 (the owner's answer 1126) — one kind of volume shown alone, of a scope or of the whole series
///         (`kind(_:within:place:)`)
public enum SemanticMapPlateScope: Sendable, Equatable {
    /// One of the reader's own sets, by its kind and its name.
    case set(SemanticMapScopeRecord.Kind, name: String)
    /// A president's term, with the name of the president who succeeded as the profiles give it, or `nil` for the
    /// sitting administration.
    case term(SemanticMapTerm, successor: String?)
    /// A range of dates the reader chose (row L179).
    case range(SemanticMapDateRange)
    /// A scope of volumes (a subseries, a topic's volumes, a saved scope, or an administration's volumes where the
    /// series' dates cannot be read), by the name the scope bar gives it and its count of volumes, either `nil`
    /// where the host has none.
    case volumes(name: String?, volumeCount: Int?)
    /// One kind of volume that the maps show alone (row L217), of the scope within, or of the whole series where that is `nil`.
    /// `place` is where the host's volumes are, which whether a volume is downloaded is a matter of.
    indirect case kind(SemanticMapKind, within: SemanticMapPlateScope?, place: LibraryPlace = .device)

    /// The scope a plate states with the count of its documents, or `nil` for the whole series: a host that gives a
    /// count and no scope of its own is stated as a scope of volumes, by the scope's label.
    ///
    /// - Parameters:
    ///   - scope: The host's scope, or `nil`.
    ///   - scopeLabel: The scope's label, the facts line's.
    ///   - documents: The scope's documents on the map, or `nil` for the whole series.
    /// - Returns: The scope and its count, or `nil`.
    static func counted(_ scope: SemanticMapPlateScope?, scopeLabel: String?,
                        documents: Int?) -> (SemanticMapPlateScope, Int)? {
        guard let documents else { return nil }
        return (scope ?? .volumes(name: scopeLabel, volumeCount: nil), documents)
    }

    /// The successor of an administration: the president whose term begins on the day the administration's ends.
    ///
    /// - Parameters:
    ///   - administrationID: The administration's id in the profiles index.
    ///   - profiles: The profiles index's administrations.
    /// - Returns: The successor's name as the profiles give it, or `nil` for the sitting administration or an id the
    ///   profiles lack.
    public static func successor(of administrationID: String, in profiles: [AdministrationProfile]) -> String? {
        guard let profile = profiles.first(where: { $0.id == administrationID }), let end = profile.end else {
            return nil
        }
        return profiles.first { $0.start == end }?.president
    }

    /// A president's surname, as a plate names a president: the last word of the name the profiles give, after a
    /// generational suffix ("Joseph R. Biden Jr." is Biden).
    ///
    /// - Parameter president: The name, as the profiles give it.
    /// - Returns: The surname.
    public static func surname(_ president: String) -> String {
        var words = president.split(separator: " ").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ",")) }
        if words.count > 1, let last = words.last, ["Jr.", "Sr.", "II", "III", "IV"].contains(last) {
            words.removeLast()
        }
        return words.last ?? president
    }

    /// Where the scope's documents are, as the words that follow their count: "in the working corpus “…”", "tagged
    /// “…”", "dated in the Kennedy administration, from …, the day Johnson took office", "dated from October 16 to 28, 1962",
    /// "in the 26 volumes of “…”", "in volumes whose source notes name lot files most often", "in those of the 26 volumes of “…” whose
    /// source notes name lot files most often".
    ///
    /// - Parameter locale: The locale that writes the days and groups a count of volumes.
    /// - Returns: The phrase.
    func phrase(locale: Locale) -> String {
        switch self {
        case let .set(kind, name):
            switch kind {
            case .workingCorpus:
                return String(format: String(localized: "semanticMap.plate.scope.workingCorpus %@",
                                             defaultValue: "in the working corpus “%@”"), name)
            case .collection:
                return String(format: String(localized: "semanticMap.plate.scope.collection %@",
                                             defaultValue: "in the collection “%@”"), name)
            case .tag:
                return String(format: String(localized: "semanticMap.plate.scope.tag %@",
                                             defaultValue: "tagged “%@”"), name)
            case .savedSearch:
                return String(format: String(localized: "semanticMap.plate.scope.savedSearch %@",
                                             defaultValue: "found by the saved search “%@”"), name)
            }
        case let .term(term, successor):
            let president = Self.surname(term.president)
            let first = SeriesMapsExport.dayName(term.firstDay, locale: locale)
            guard let endDay = term.endDay else {
                return String(format: String(localized: "semanticMap.plate.scope.term.sitting %@ %@",
                                             defaultValue: "dated in the %1$@ administration, from %2$@"),
                              president, first)
            }
            let last = SeriesMapsExport.dayName(endDay, locale: locale)
            guard let successor else {
                return String(format: String(localized: "semanticMap.plate.scope.term.days %@ %@ %@",
                                             defaultValue: "dated in the %1$@ administration, from %2$@, to %3$@"),
                              president, first, last)
            }
            return String(format: String(
                localized: "semanticMap.plate.scope.term %@ %@ %@ %@",
                defaultValue: "dated in the %1$@ administration, from %2$@, to %3$@, the day %4$@ took office"),
                president, first, last, Self.surname(successor))
        case let .range(range):
            return range.phrase(locale: locale)
        case let .volumes(name, volumeCount):
            switch (name, volumeCount) {
            case let (name?, count?) where count > 1:
                return String(format: String(localized: "semanticMap.plate.scope.volumes %@ %@",
                                             defaultValue: "in the %1$@ of “%2$@”"),
                              CountCopy.volumes(count, locale: locale), name)
            case let (name?, _):
                return String(format: String(localized: "semanticMap.plate.scope.volumes.named %@",
                                             defaultValue: "in “%@”"), name)
            case let (nil, count?):
                return String(format: String(localized: "semanticMap.plate.scope.volumes.unnamed %@",
                                             defaultValue: "in %@"), CountCopy.volumes(count, locale: locale))
            case (nil, nil):
                return String(localized: "semanticMap.plate.scope.volumes.unknown", defaultValue: "in its volumes")
            }
        case let .kind(kind, scope, place):
            guard let scope else { return kind.phrase(for: place) }
            // Of a scope of volumes, the kind is some of them (the owner's answer 1135), where its words by themselves would say "in
            // volumes" a second time. One volume by its name has no "those", and is followed by the kind's own words.
            guard case let .volumes(name, count?) = scope, count > 1 else {
                return SemanticMapKind.joined(scope.phrase(locale: locale), kind.phrase(for: place))
            }
            let volumes = CountCopy.volumes(count, locale: locale), which = kind.whichVolumes(for: place)
            guard let name else {
                return String(format: String(localized: "semanticMap.plate.scope.kind.volumes.unnamed %@ %@",
                                             defaultValue: "in those of the %1$@ %2$@"), volumes, which)
            }
            return String(format: String(localized: "semanticMap.plate.scope.kind.volumes %@ %@ %@",
                                         defaultValue: "in those of the %1$@ of “%2$@” %3$@"), volumes, name, which)
        }
    }

    /// The scope's documents, counted, as the plate's sentences say them after "the": "963 documents in the working
    /// corpus “…”".
    ///
    /// - Parameters:
    ///   - count: The scope's documents.
    ///   - locale: The locale that groups the counts and writes the days.
    /// - Returns: The phrase.
    func documents(_ count: Int, locale: Locale) -> String {
        CountCopy.documents(count, locale: locale) + " " + phrase(locale: locale)
    }

    /// A sentence with a period or a comma that follows a closing quotation mark set inside it, as American usage
    /// sets them: a scope's name is quoted, and its sentence may end or go on after it. Since row L169 (the owner's answer
    /// 728) the sentences on screen that quote a name the reader gave go through it too: a collection's, a tag's, a
    /// project's, a corpus's or the words they typed. A name the app gives has its mark in the sentence itself, and
    /// `CodingStandardsAuditTests`' closing-mark scan fails on one that doesn't.
    ///
    /// Only the sentence's last closing quotation mark is read, which is the name's own: none of the sentences quotes
    /// anything after the name, and a quotation mark inside the name stays as the reader wrote it.
    /// After a name that ends in a question mark or an exclamation point, no period or comma is added; after one that
    /// ends in a period, no second period, while a comma goes inside as usual (row Copy-4, the owner's answer 307).
    /// Until then every `”.` and `”,` was rewritten, giving “Who Lost China?.” and “Relations with the U.S.S.R..”.
    ///
    /// - Parameter sentence: The sentence.
    /// - Returns: The sentence, punctuated.
    public static func insideQuotes(_ sentence: String) -> String {
        guard let close = sentence.range(of: "”", options: .backwards), close.upperBound < sentence.endIndex
        else { return sentence }
        let mark = sentence[close.upperBound]
        guard mark == "." || mark == "," else { return sentence }
        let name = String(sentence[..<close.lowerBound])
        let rest = String(sentence[sentence.index(after: close.upperBound)...])
        switch name.last {
        case "?", "!":
            return name + "”" + rest
        case "." where mark == ".":
            return name + "”" + rest
        default:
            return name + String(mark) + "”" + rest
        }
    }

    /// Names in quotation marks, joined as a list, each comma inside the closing mark it follows: “Berlin,” “Cuba,” and
    /// “Laos” (row L169, the owner's answer 738). `Foundation` joins them with the commas outside.
    ///
    /// The list keeps its comma after a name that ends in a question mark, “Who lost China?,” “Cuba,” and “Laos”, where
    /// `insideQuotes(_:)` adds none for the sentence: without it, two names would run together.
    ///
    /// - Parameters:
    ///   - quoted: The names, each already in its quotation marks.
    ///   - locale: The locale that joins them.
    /// - Returns: The list.
    public static func quotedList(_ quoted: [String], locale: Locale) -> String {
        var rest = Substring(quoted.formatted(.list(type: .and).locale(locale)))
        var list = ""
        // Name by name, so that a mark inside a name stays as the reader wrote it.
        for name in quoted {
            guard let found = rest.range(of: name) else { break }
            list += rest[..<found.upperBound]
            rest = rest[found.upperBound...]
            // `Foundation` puts a name with a right-to-left letter between two isolates, the second before the comma (issue
            // 2435, row L198).
            let isolate = rest.hasPrefix("\u{2069}") ? "\u{2069}" : ""
            if rest.dropFirst(isolate.count).first == ",", list.hasSuffix("”") {
                list = String(list.dropLast()) + ",”" + isolate
                rest = rest.dropFirst(isolate.count + 1)
            }
        }
        return list + rest
    }
}

// MARK: - SemanticMapRegionRows

/// The region card's era rows (UI review F-29 / M-21).
///
/// A separate type from the view for one reason: a rule that only exists inside a `private var`
/// cannot be tested, and both of these rules fail *silently* — a dropped era key makes the rows
/// stop summing to the headline, and an iterated `allCases` prints a zero row that reads as a
/// claim about the corpus. This repo's standard is that a test drives the real emitter, so the
/// emitter has to be reachable.
///
/// Version history:
///   1.0 — CW-7b: extracted from `SemanticMapSpikeView.regionEraRows`
///   1.1 — 2026-09-25: #1374 review, round 1 — `countSummary(documentCount:inScope:)`, moved off
///         the view for the same reason
///   1.2 — 2026-09-30: #1478 — the era rows' counts are grouped ("3,803"), like the headline
///         above them, where `String(Int)` printed them bare
///   1.3 — 2026-11-24: FRUS Explorer Light's S28a — moved into FRUSCoreKit with the export, public
///   1.4 — 2026-12-13: row L126 — ``eraOfMost(_:)``, out of `SemanticMapSpikeView`'s VoiceOver list
public enum SemanticMapRegionRows {

    /// The era that more than half of a region's documents fall in, by their volumes, for a line that says "mostly"
    /// (row L126).
    ///
    /// `nil` where no era holds more than half, and for one document, which is not "mostly" anything. The list took the
    /// largest count until L126, and between two equal counts the answer was the dictionary's order, which changes from
    /// one launch to the next. Over the whole series every region has such an era; under a scope a region may hold two
    /// documents of two eras.
    ///
    /// - Parameter cluster: The region, counted in the scope when one is on.
    /// - Returns: The era, or `nil`.
    public static func eraOfMost(_ cluster: SemanticMapArtifacts.Cluster) -> CoverageEra? {
        guard cluster.documentCount > 1 else { return nil }
        return CoverageEra.allCases.first { (cluster.eraCounts[String($0.rawValue)] ?? 0) * 2 > cluster.documentCount }
    }

    /// The region card's headline: "3,803 documents in the series · 1,204 in scope".
    ///
    /// The two counts come from different places on purpose — see
    /// `SemanticMapSpikeView.regionCountSummary`. Both went through a `%lld` (#1374): 57 of the 171
    /// regions carry 1,000 documents or more, and region 29 read "3803 documents in the series".
    /// The in-scope figure has no noun after it, so no count scan can see it; this is its guard.
    ///
    /// - Parameters:
    ///   - documentCount: The artifact's whole-corpus count for the region.
    ///   - inScope: The region's count in the current scope, when a scope is applied.
    /// - Returns: The headline.
    public static func countSummary(documentCount: Int, inScope: Int?) -> String {
        let total = String(format: String(localized: "semanticMap.region.count %@",
                                          defaultValue: "%@ in the series"),
                           CountCopy.documents(documentCount))
        guard let inScope else { return total }
        return total + " · " + String(format: String(
            localized: "semanticMap.region.inScope %@",
            defaultValue: "%@ in scope"), inScope.formatted())
    }

    /// One era's label and count, as the card prints them.
    public struct Row {
        /// The era's name, or the fallback for a key this app has no case for.
        public let label: String
        /// The document count, already a string for display.
        public let count: String
    }

    /// The rows for a region, oldest era first, keeping every key. Each count is grouped for the
    /// reader's locale, as the headline's is (#1478).
    ///
    /// - Parameters:
    ///   - cluster: The region, straight from the artifact.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: Rows that account for every document in `cluster.documentCount`.
    public static func eraRows(_ cluster: SemanticMapArtifacts.Cluster,
                               locale: Locale = .autoupdatingCurrent) -> [Row] {
        let known = cluster.eraCounts
            .compactMap { key, value -> (Int, String, Int)? in
                guard let raw = Int(key), let era = CoverageEra(rawValue: raw) else { return nil }
                return (raw, era.label, value)
            }
            .sorted { $0.0 < $1.0 }
            .map { Row(label: $0.1, count: $0.2.formatted(.number.locale(locale))) }
        // Anything that is not a CoverageEra raw value — "unknown" today, which the generator
        // emits for a volume with no parseable coverage year — is pooled into one row rather than
        // dropped, so the rows still account for the headline count.
        let unrecognised = cluster.eraCounts
            .filter { Int($0.key).flatMap(CoverageEra.init(rawValue:)) == nil }
            .map(\.value)
            .reduce(0, +)
        guard unrecognised > 0 else { return known }
        return known + [Row(label: String(localized: "semanticMap.region.era.unknown",
                                          defaultValue: "Undated volumes"),
                            count: unrecognised.formatted(.number.locale(locale)))]
    }
}
