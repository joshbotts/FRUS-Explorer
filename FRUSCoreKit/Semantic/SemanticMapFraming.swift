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

// MARK: - SemanticMapFraming

/// The camera that brings every document of a scope into view: what the map does when the reader chooses one of
/// their own sets (row L80 of the plan of record from 2026-11-25, the owner's decision 376).
///
/// A scope greys what it leaves out and keeps its own documents in the lens's colours, which shows a subseries'
/// thousands at the whole map's zoom and a tag's three hardly at all: L77 measured a tag of three documents as 3
/// coloured pixels on an iPad's whole map (§5, *Found by L77*). So the map frames a set's documents when it is
/// chosen, as a reveal frames a document and Browse's *See on the semantic map* a region.
///
/// **A rule over positions and a mask, and nothing else**, so that every layout the app draws frames by it: the map's
/// plane, a slice (`SemanticMapSlice`), which lays the same rows out again, and the series' cross-reference graph,
/// whose layout is its own but whose rows are the map's, so the map's mask applies to it as it stands.
///
/// ## The frame
///
/// - **Every document of the scope stays in view.** The camera centres on the box that holds them all (the box's
///   centre, not their mean, which a far document would leave off the screen), at the half-extent that fits the box
///   with ``margin`` to spare.
/// - **It fits the square every view contains.** A camera's `halfExtent` is half the shorter side of whatever view
///   draws it (`SemanticMapCamera.scale(aspect:)`), so a frame that fits the box's longer half-size within it holds
///   the set in a window of any shape: turned, resized, or exported as a figure, whose plate is not the window's
///   shape. Fitting the window's own shape would zoom a little closer on a wide window, and then cut a tall set's
///   ends off when an iPad turns or a figure is exported, so it is not done.
/// - **No closer than a reveal** (``closestHalfExtent``): one document, or a few at one place, are framed as the
///   reader's rail's *On the Map* frames a document, close enough to read the neighbourhood.
/// - **No wider than the whole map.** A frame that would reach the layout's own half-extent is the whole map, centred
///   on the grid's origin, which is how `frameAll` frames every layout the app draws (⌘0, *Fit the Map*): a set spread
///   across the series is shown as the series.
/// - **Nothing in scope, nothing to frame**: a scope none of whose documents has a place in the layout gives `nil`,
///   and the camera stays where it is. The line under the map says why (`scopeSummary(reading:mask:indexedVolumeIDs:locale:)`).
///
/// The pinch has no limits of its own; ``closestHalfExtent`` and the whole map are the two frames the app already
/// brings the camera to by itself, and a frame stays between them.
///
/// Version history:
///   1.0 — 2026-12-01: row L80 of the plan of record from 2026-11-25 (decision 376): initial implementation
///   1.1 — 2026-12-13: row L126 (#2213) — `inView(positions:scopeFlags:camera:aspect:)`, what a camera shows of a
///         layout, by which a figure says whether it shows the whole of it
///   1.2 — 2026-12-28: row L189 — `gathering(positions:scopeFlags:wholeExtent:)`, where most of a scope's documents lie
///         close together
public enum SemanticMapFraming {

    /// The room left around a set, as a share of its box: the frame's half-extent is the box's longer half-size times
    /// `1 + margin`, so the box spans four fifths of the view's shorter side, a tenth of it left on either side.
    public static let margin: Float = 0.25

    /// The closest a frame brings the camera, in grid units: a document reveal's
    /// (`SemanticMapReveal.documentHalfExtent`), "close enough to read the neighbourhood, not so close the surrounding
    /// language is off screen". A set of one document is framed exactly as a reveal frames it.
    public static let closestHalfExtent: Float = SemanticMapReveal.documentHalfExtent

    /// Where a scope's documents lie in a layout: the box that holds every one of them, in grid units.
    public struct Bounds: Equatable, Sendable {
        /// The box's lower corner: the least x and the least y of any document in it.
        public let minimum: SIMD2<Float>
        /// The box's upper corner: the greatest x and the greatest y.
        public let maximum: SIMD2<Float>
        /// How many documents it holds.
        public let documentCount: Int

        /// Creates a box.
        /// - Parameters:
        ///   - minimum: The lower corner.
        ///   - maximum: The upper corner.
        ///   - documentCount: How many documents it holds.
        public init(minimum: SIMD2<Float>, maximum: SIMD2<Float>, documentCount: Int) {
            self.minimum = minimum
            self.maximum = maximum
            self.documentCount = documentCount
        }

        /// The box's centre, where a frame looks.
        public var centre: SIMD2<Float> { (minimum + maximum) / 2 }

        /// Half the box's width and half its height.
        public var halfSize: SIMD2<Float> { (maximum - minimum) / 2 }
    }

    /// The box that holds a scope's documents in a layout.
    ///
    /// - Parameters:
    ///   - positions: Each row's place in the layout drawn, one per row: the map's plane or a slice
    ///     (`SemanticMapModel.positions`), or the series graph's layout.
    ///   - scopeFlags: The scope's mask, one byte per row, `0` in scope (`SemanticMapColouring.ScopeMask.flags`).
    /// - Returns: The box, or `nil` when no row is in scope, or when the mask is not one byte per row of this layout,
    ///   since a mask made for other rows names other documents.
    public static func bounds(positions: [SIMD2<Int16>], scopeFlags: [UInt8]) -> Bounds? {
        guard !positions.isEmpty, positions.count == scopeFlags.count else { return nil }
        var minX = Int16.max, minY = Int16.max, maxX = Int16.min, maxY = Int16.min
        var count = 0
        for row in positions.indices where scopeFlags[row] == 0 {
            let place = positions[row]
            minX = min(minX, place.x)
            minY = min(minY, place.y)
            maxX = max(maxX, place.x)
            maxY = max(maxY, place.y)
            count += 1
        }
        guard count > 0 else { return nil }
        return Bounds(minimum: SIMD2(Float(minX), Float(minY)), maximum: SIMD2(Float(maxX), Float(maxY)),
                      documentCount: count)
    }

    /// The camera that frames a box: centred on it, fitting its longer half-size with ``margin`` to spare, no closer
    /// than ``closestHalfExtent``, and the whole map once it would reach the layout's own half-extent.
    ///
    /// - Parameters:
    ///   - bounds: The box.
    ///   - wholeExtent: The layout's half-extent, the one `frameAll` frames it at: the map's grid, a slice's plane or
    ///     the series graph's grid.
    /// - Returns: The camera.
    public static func camera(framing bounds: Bounds, wholeExtent: Float) -> SemanticMapCamera {
        let whole = wholeExtent.isFinite && wholeExtent > 0 ? wholeExtent : closestHalfExtent
        let fitted = max(bounds.halfSize.x, bounds.halfSize.y) * (1 + margin)
        guard fitted < whole, closestHalfExtent < whole else {
            return SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: whole)
        }
        return SemanticMapCamera(centre: bounds.centre, halfExtent: max(fitted, closestHalfExtent))
    }

    /// The camera that frames a scope's documents in a layout, or `nil` when none of them has a place in it.
    ///
    /// - Parameters:
    ///   - positions: Each row's place in the layout drawn.
    ///   - scopeFlags: The scope's mask, one byte per row, `0` in scope.
    ///   - wholeExtent: The layout's half-extent.
    /// - Returns: The camera, or `nil`, and then the camera stays where it is.
    public static func camera(positions: [SIMD2<Int16>], scopeFlags: [UInt8],
                              wholeExtent: Float) -> SemanticMapCamera? {
        bounds(positions: positions, scopeFlags: scopeFlags).map { camera(framing: $0, wholeExtent: wholeExtent) }
    }

    // MARK: - Where most of a scope lies (row L189)

    /// The share of a scope's documents that a frame of its gathering holds: two thirds.
    public static let gatheringShare = 2.0 / 3.0
    /// The widest a gathering's frame can be, as a share of the whole layout: a quarter, so that it comes four times closer
    /// at least. A wider one would hide a third of the scope to show little that the whole layout doesn't.
    public static let widestGathering: Float = 0.25
    /// The side of a cell of the grid the search counts in, in grid units.
    private static let cell = 150

    /// Where most of a scope's documents lie close together: a frame that holds two thirds of them, and how many it holds.
    public struct Gathering: Equatable, Sendable {
        /// The frame.
        public let camera: SemanticMapCamera
        /// The scope's documents inside the square the frame fits.
        public let documentCount: Int
        /// The scope's documents.
        public let scopedDocumentCount: Int
    }

    /// The smallest square window that holds two thirds of a scope's documents, framed as a set is, or `nil` where they lie
    /// too far apart for its frame to be within ``widestGathering``, or nothing is in scope.
    ///
    /// **A set of the reader's own is framed whole (``camera(positions:scopeFlags:wholeExtent:)``), and a range of dates
    /// can't be.** The 304 documents of October 16 to 28, 1962 reach over 43% of the map's width and 82% of its height, so
    /// the frame that holds every one is the whole map, while two thirds of them lie within 3% of its width. So do most
    /// volumes' documents: 514 of the 553 volumes have a gathering, 62 of the 107 subseries, and every president's term from
    /// Lincoln to Taft. Truman's has none: two thirds of his documents reach over 39% of the width.
    ///
    /// - Parameters:
    ///   - positions: Each row's place in the layout drawn.
    ///   - scopeFlags: The scope's mask, one byte per row, `0` in scope.
    ///   - wholeExtent: The layout's half-extent.
    /// - Returns: The gathering, or `nil`.
    public static func gathering(positions: [SIMD2<Int16>], scopeFlags: [UInt8], wholeExtent: Float) -> Gathering? {
        guard positions.count == scopeFlags.count, wholeExtent.isFinite, wholeExtent > 0 else { return nil }
        let low = Int(Int16.min)
        let bins = (Int(Int16.max) - low) / cell + 1
        // Running totals over the grid: the count of any window is four look-ups.
        var totals = [Int32](repeating: 0, count: (bins + 1) * (bins + 1))
        var count = 0
        for row in positions.indices where scopeFlags[row] == 0 {
            let x = (Int(positions[row].x) - low) / cell, y = (Int(positions[row].y) - low) / cell
            totals[(y + 1) * (bins + 1) + x + 1] += 1
            count += 1
        }
        guard count > 0 else { return nil }
        for y in 1...bins {
            var line: Int32 = 0
            for x in 1...bins {
                line += totals[y * (bins + 1) + x]
                totals[y * (bins + 1) + x] = totals[(y - 1) * (bins + 1) + x] + line
            }
        }
        let wanted = Int((Double(count) * gatheringShare).rounded(.up))
        /// The fullest window of a side, in cells: where it starts and what it holds.
        func fullest(_ side: Int) -> (x: Int, y: Int, held: Int) {
            var best = (x: 0, y: 0, held: -1)
            for y in 0...(bins - side) {
                let top = y * (bins + 1), bottom = (y + side) * (bins + 1)
                for x in 0...(bins - side) {
                    let held = Int(totals[bottom + x + side] - totals[top + x + side] - totals[bottom + x] + totals[top + x])
                    if held > best.held { best = (x, y, held) }
                }
            }
            return best
        }
        var least = 1, most = bins
        while least < most {
            let side = (least + most) / 2
            if fullest(side).held >= wanted { most = side } else { least = side + 1 }
        }
        let window = fullest(least)
        let half = Float(least * cell) / 2
        let framed = camera(
            framing: Bounds(minimum: SIMD2(Float(low + window.x * cell), Float(low + window.y * cell)),
                            maximum: SIMD2(Float(low + window.x * cell) + half * 2, Float(low + window.y * cell) + half * 2),
                            documentCount: window.held),
            wholeExtent: wholeExtent)
        guard framed.halfExtent <= wholeExtent * widestGathering else { return nil }
        return Gathering(camera: framed, documentCount: window.held, scopedDocumentCount: count)
    }

    // MARK: - What a camera shows

    /// What a camera shows of a layout (#2213): how many of its documents are in view, and how many of a scope's.
    public struct InView: Equatable, Sendable {
        /// The documents in view.
        public let documentCount: Int
        /// The documents the layout places, in view or not.
        public let placedDocumentCount: Int
        /// The scope's documents in view, or `nil` with no scope.
        public let scopedDocumentCount: Int?

        /// Creates a count.
        /// - Parameters:
        ///   - documentCount: The documents in view.
        ///   - placedDocumentCount: The documents the layout places.
        ///   - scopedDocumentCount: The scope's documents in view, or `nil` with no scope.
        public init(documentCount: Int, placedDocumentCount: Int, scopedDocumentCount: Int?) {
            self.documentCount = documentCount
            self.placedDocumentCount = placedDocumentCount
            self.scopedDocumentCount = scopedDocumentCount
        }

        /// Whether the whole layout is in view: every document it places, however far the camera has been moved or
        /// zoomed. Counted rather than read off the camera, since a layout need not fill its grid: the map reaches
        /// 30,000 grid units to either side and 21,722 up and down.
        public var isWhole: Bool { documentCount == placedDocumentCount }
    }

    /// Counts what a camera shows of a layout, in a view of a given shape: the documents whose places fall inside the
    /// view or on its edge, by the scale the points are drawn at (`SemanticMapCamera.scale(aspect:)`).
    ///
    /// - Parameters:
    ///   - positions: Each row's place in the layout drawn.
    ///   - scopeFlags: The scope's mask, one byte per row, `0` in scope, or `nil` with none. A mask that is not one
    ///     byte per row of this layout names other documents (``bounds(positions:scopeFlags:)``) and counts as none.
    ///   - camera: The camera.
    ///   - aspect: The view's width divided by its height.
    /// - Returns: The counts.
    public static func inView(positions: [SIMD2<Int16>], scopeFlags: [UInt8]?, camera: SemanticMapCamera,
                              aspect: Float) -> InView {
        let reach = camera.scale(aspect: aspect)
        let mask = scopeFlags.flatMap { $0.count == positions.count ? $0 : nil }
        var documents = 0, scoped = 0
        for row in positions.indices {
            let place = positions[row]
            guard abs(Float(place.x) - camera.centre.x) <= reach.x,
                  abs(Float(place.y) - camera.centre.y) <= reach.y else { continue }
            documents += 1
            if let mask, mask[row] == 0 { scoped += 1 }
        }
        return InView(documentCount: documents, placedDocumentCount: positions.count,
                      scopedDocumentCount: mask == nil ? nil : scoped)
    }
}
