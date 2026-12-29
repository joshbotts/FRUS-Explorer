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
// CGPoint, CGSize and CGRect are CoreGraphics' on Apple platforms and Foundation's elsewhere.
#if canImport(CoreGraphics)
import CoreGraphics
#endif
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app
// target (project.yml), where its types are already in this module and the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// The series' cross-reference graph under a scope (#2119, row L76): which links a view draws
/// bright, which dimmer and which faded, and the counts and groups its statement gives.
///
/// The layout is the whole series' and never changes with a scope, as the semantic map's does not:
/// a scope keeps its documents and its links bright and fades the rest to ground, so the reader
/// sees what the scope holds against what the series holds. Its documents are the map's scope mask
/// as it stands, a byte per row; its links are read from it here, one state per link:
/// - **in scope** when the citing and the cited document both are;
/// - **leaving** when the citing document is in scope and the cited one is not, which is what a
///   subseries cites outside itself, drawn dimmer;
/// - **entering** when the cited document is in scope and the citing one is not;
/// - **out of scope** when neither is.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-03 (row L93): where the graph's names go (``LabelLayout``), each of the most cited named, a label
///          set beside its documents with a line to each where it cannot sit above them
///   1.2 — 2026-12-05 (row L100): a name keeps clear of what the host draws over the graph, its key
public enum SeriesGraph {

    /// A link's place against a scope.
    public enum LinkState: UInt8, Sendable, CaseIterable {
        /// Both documents are in scope.
        case inScope = 0
        /// The citing document is in scope, the cited one is not.
        case leaving = 1
        /// The cited document is in scope, the citing one is not.
        case entering = 2
        /// Neither document is in scope.
        case outOfScope = 3
    }

    /// Every link's state under a scope, and their counts.
    public struct LinkMask: Equatable, Sendable {
        /// One state per link, in the links file's order: the array a renderer reads by link.
        public let states: [UInt8]
        /// Links in scope.
        public let inScope: Int
        /// Of them, links whose reference stands in a footnote.
        public let footnotesInScope: Int
        /// Links leaving the scope.
        public let leaving: Int
        /// Links entering the scope.
        public let entering: Int
        /// Links with neither end in scope.
        public let outOfScope: Int
    }

    /// Reads every link's state from a scope.
    ///
    /// - Parameters:
    ///   - links: The series' links.
    ///   - scope: The map's scope flags, a byte per row, `0` in scope.
    /// - Returns: The mask, or `nil` with no scope, so a caller can tell "no scope" from "a scope
    ///   that holds everything", as `SemanticMapColouring.scopeMask` does.
    public static func linkMask(links: SeriesLinks, scope: [UInt8]?) -> LinkMask? {
        guard let scope else { return nil }
        var states = [UInt8](repeating: LinkState.outOfScope.rawValue, count: links.linkCount)
        var inScope = 0, footnotes = 0, leaving = 0, entering = 0
        links.forEachLink { index, source, target, kind in
            let citing = source < scope.count && scope[source] == 0
            let cited = target < scope.count && scope[target] == 0
            let state: LinkState
            switch (citing, cited) {
            case (true, true):
                state = .inScope
                inScope += 1
                if kind == .footnote { footnotes += 1 }
            case (true, false):
                state = .leaving
                leaving += 1
            case (false, true):
                state = .entering
                entering += 1
            case (false, false):
                state = .outOfScope
            }
            states[index] = state.rawValue
        }
        return LinkMask(states: states, inScope: inScope, footnotesInScope: footnotes,
                        leaving: leaving, entering: entering,
                        outOfScope: links.linkCount - inScope - leaving - entering)
    }

    /// How many documents cite each row: its links in, since a link is one citing document.
    /// - Parameter links: The series' links.
    /// - Returns: A count per row, in row order.
    public static func citedBy(links: SeriesLinks) -> [UInt32] {
        var counts = [UInt32](repeating: 0, count: links.rowCount)
        links.forEachLink { _, _, target, _ in counts[target] += 1 }
        return counts
    }

    /// How many documents a graph names, the most cited first, which its export's line on its labels says too.
    public static let labelledDocumentLimit = 10

    /// The most-cited documents, in scope or in the whole series.
    ///
    /// A document is ranked by the documents that cite it anywhere in the series, not only in the
    /// scope: a scope's treaty is as cited as it is, whoever cites it.
    /// - Parameters:
    ///   - citedBy: ``citedBy(links:)``.
    ///   - scope: The map's scope flags, or `nil` for the whole series.
    ///   - limit: How many to return.
    /// - Returns: Rows cited at least once, most cited first, then by row.
    public static func mostCited(citedBy: [UInt32], scope: [UInt8]?, limit: Int) -> [Int] {
        guard limit > 0 else { return [] }
        var candidates: [(row: Int, count: UInt32)] = []
        for (row, count) in citedBy.enumerated() where count > 0 {
            if let scope, !(row < scope.count && scope[row] == 0) { continue }
            candidates.append((row: row, count: count))
        }
        candidates.sort { $0.count != $1.count ? $0.count > $1.count : $0.row < $1.row }
        return candidates.prefix(limit).map(\.row)
    }

    /// The graph's connected groups, links read without their direction, as the tool's layout reads
    /// them (`maps_graph.py`): the central web, the smaller groups and the unlinked documents.
    public struct Groups: Equatable, Sendable {
        /// Documents with a link, cited or citing.
        public let linkedDocuments: Int
        /// Documents in the largest group: the central web.
        public let centralWeb: Int
        /// Groups of two or more documents besides the central web.
        public let smallerGroups: Int
        /// Documents in those groups.
        public let smallerGroupDocuments: Int
        /// Documents with no link.
        public let unlinked: Int
        /// Each row's group: the central web is `0`, the smaller groups count up from `1` by their
        /// first row, and an unlinked document is `-1`.
        public let groupOfRow: [Int32]
    }

    /// Finds the graph's connected groups, by union-find over the links.
    /// - Parameter links: The series' links.
    /// - Returns: The groups.
    public static func groups(links: SeriesLinks) -> Groups {
        let rows = links.rowCount
        var parent = Array(0..<rows)
        var linked = [Bool](repeating: false, count: rows)
        func root(_ row: Int) -> Int {
            var current = row
            while parent[current] != current {
                parent[current] = parent[parent[current]]
                current = parent[current]
            }
            return current
        }
        links.forEachLink { _, source, target, _ in
            linked[source] = true
            linked[target] = true
            let a = root(source), b = root(target)
            if a != b { parent[max(a, b)] = min(a, b) }
        }
        var size: [Int: Int] = [:]
        for row in 0..<rows where linked[row] { size[root(row), default: 0] += 1 }
        // The largest group is the central web; a tie goes to the group whose first row is first.
        let web = size.max { lhs, rhs in
            lhs.value != rhs.value ? lhs.value < rhs.value : lhs.key > rhs.key
        }
        var number: [Int: Int32] = [:]
        if let web { number[web.key] = 0 }
        var groupOfRow = [Int32](repeating: -1, count: rows)
        for row in 0..<rows where linked[row] {
            let group = root(row)
            if let assigned = number[group] {
                groupOfRow[row] = assigned
            } else {
                let next = Int32(number.count)
                number[group] = next
                groupOfRow[row] = next
            }
        }
        let linkedDocuments = linked.lazy.filter { $0 }.count
        let webSize = web?.value ?? 0
        return Groups(linkedDocuments: linkedDocuments, centralWeb: webSize,
                      smallerGroups: max(0, size.count - (web == nil ? 0 : 1)),
                      smallerGroupDocuments: linkedDocuments - webSize,
                      unlinked: rows - linkedDocuments, groupOfRow: groupOfRow)
    }

    /// How many links stay inside one volume and how many cross from one to another.
    /// - Parameters:
    ///   - links: The series' links.
    ///   - index: The vector index whose rows the links name.
    /// - Returns: The two counts.
    public static func volumeSplit(links: SeriesLinks,
                                   index: SemanticVectorIndex) -> (within: Int, between: Int) {
        var within = 0
        links.forEachLink { _, source, target, _ in
            if let a = index.volumeSlot(containing: source)?.slot,
               let b = index.volumeSlot(containing: target)?.slot, a == b {
                within += 1
            }
        }
        return (within: within, between: links.linkCount - within)
    }
}

// MARK: - Where the graph's names go (row L93)

extension SeriesGraph {

    /// Where the graph's names go (row L93, the sitting's A2): each of the scope's most-cited documents named, as the
    /// website's image of the graph names its own (`tools/series-maps/maps_graph.py`'s `_draw_hubs`), and the ranks
    /// named, so a figure can say which.
    ///
    /// **Until L93 a name sat above its document or was left out**, the less cited of two within 150 by 30 points.
    /// The ten most-cited documents of the whole series are drawn in a patch about 130 points across at a 1,110-point
    /// window, three of them within 4 points of one another, so the graph named three, ranks 1, 2 and 5, and its figure
    /// said "the 3 most cited". Now:
    /// - **Documents drawn on top of one another share a label**, within ``groupRadius`` of the first, the most cited,
    ///   of the group; its entries stack in rank order.
    /// - **A label sits above its documents where it can**, as before, and otherwise is set beside them, the side away
    ///   from the frame's centre first, at the nearest of ``reaches`` where it fits, and **a line joins it to each**.
    /// - **It fits** where it lies inside the frame by ``inset``, keeps ``padding`` from every label placed before it
    ///   and from every box the host draws over the frame, its key among them (row L100), and covers no named document
    ///   by ``clearance``, or by the radius of the marker drawn around it where that is more (row L137); a label that
    ///   fits nowhere is left out, with its ranks.
    /// - The most cited are placed first, so where two labels want the same room the more cited has it. A label left
    ///   out need not be the least cited's: one whose documents are drawn near the frame's edge can find no room that a
    ///   less cited one, drawn elsewhere, finds. A figure names the ranks it draws for that reason
    ///   (`SeriesMapsExport.labelsSentence(ranks:locale:)`).
    ///
    /// Positions are in points, the frame's own; the host projects each document through its camera and measures
    /// each label, since the kit cannot measure text.
    ///
    /// Version history:
    ///   1.0 — 2026-12-03 (row L93): initial implementation
    ///   1.1 — 2026-12-05 (row L100): a label keeps clear of the boxes a host draws over the frame (`avoiding`): the
    ///          graph's key, in its top leading corner, lay on the names placed there, on an iPhone SE (3rd generation)
    ///          two of them at the whole series
    ///   1.2 — 2026-12-17 (row L137, #2265): a label keeps clear of the marker a host draws around each of a small
    ///          scope's documents (`markerDiameter`). A figure made at an iPhone 17's graph draws the screen's 12-point
    ///          marker 28.6 points wide, and the label above a document, 10 points over its centre, lay inside it
    public enum LabelLayout {

        /// A document the graph would name: its rank among the scope's most cited, 1 the most, where it is drawn,
        /// and its label's size.
        public struct Candidate: Equatable {
            /// Its rank among the scope's most cited, from 1.
            public let rank: Int
            /// Where it is drawn, in points.
            public let anchor: CGPoint
            /// Its label's size, in points.
            public let size: CGSize
            /// Its label's size where one of ``size`` finds no place, in points, or `nil` for a label of one size (row L189): a
            /// phone draws a name whole where there is room for it, and cuts it rather than leave it out.
            public let narrower: CGSize?

            /// A candidate.
            /// - Parameters:
            ///   - rank: Its rank, from 1.
            ///   - anchor: Where it is drawn.
            ///   - size: Its label's size.
            ///   - narrower: Its label's size where that finds no place, or `nil`, the default.
            public init(rank: Int, anchor: CGPoint, size: CGSize, narrower: CGSize? = nil) {
                self.rank = rank
                self.anchor = anchor
                self.size = size
                self.narrower = narrower
            }
        }

        /// A label as placed: the documents it names, its box, and where the lines from them meet it. Not `Sendable`, as
        /// the map's own label (`SemanticMapLabel`) is not: the geometry it holds is not `Sendable` in every Foundation.
        public struct Placement: Equatable {
            /// The ranks of the documents it names, the most cited first.
            public let ranks: [Int]
            /// Where each is drawn, in the same order.
            public let anchors: [CGPoint]
            /// Its box, in points; its entries stack down it in rank order.
            public let frame: CGRect
            /// Where the line from each document meets the box, or `nil` for a label above its documents, which no
            /// line joins.
            public let leaderEnd: CGPoint?
        }

        /// How near two documents are drawn, in points, for one label to name both: the website's image's 46 pixels,
        /// at its scale.
        public static let groupRadius: CGFloat = 12
        /// How far inside the frame a label stays, in points.
        public static let inset: CGFloat = 4
        /// The least space between two labels, in points.
        public static let padding: CGFloat = 4
        /// How far a label keeps from every named document, in points.
        public static let clearance: CGFloat = 6
        /// The space between a label above its documents and the documents, in points.
        public static let lift: CGFloat = 10
        /// The space between a label above its documents and the marker drawn around them, in points, where the
        /// marker reaches past ``lift`` (row L137, #2265). At the screen's 12-point marker
        /// (`SemanticMapMarkers.diameter`) the two agree: its edge is 6 points from a document's centre, and 6 and 4
        /// make the 10 of ``lift``.
        public static let markerGap: CGFloat = 4
        /// The space between a shared label's entries, in points.
        public static let entrySpacing: CGFloat = 2
        /// How far beside its documents a label may be set, in points, the nearest tried first.
        public static let reaches: [CGFloat] = [16, 40, 72, 112, 160, 216, 280]

        /// Places the labels of documents in rank order.
        ///
        /// - Parameters:
        ///   - candidates: The documents to name, the most cited first; one drawn outside the frame is not named.
        ///   - size: The frame, in points.
        ///   - reserved: Boxes the host draws over the frame, in its points, which a label keeps ``padding`` from as it
        ///     does from another label: the graph's key (row L100). A document under one is still named where its
        ///     label fits beside it.
        ///   - markerDiameter: The diameter, in the frame's points, of the marker the host draws around each named
        ///     document, or `0`, the default, where it draws none (row L137, #2265). A label above its documents keeps
        ///     ``markerGap`` from the marker's edge where that is higher than ``lift``, and every label keeps out of
        ///     every named document's marker where that is wider than ``clearance``. The app's graph draws a small
        ///     scope's documents as markers 12 points across, and a figure draws them the share of its height the
        ///     screen's are of the graph's: 28.6 points on a 900-point plate made at an iPhone 17's graph, 377.67
        ///     points tall. At 12 points or less nothing moves.
        /// - Returns: The labels placed, in the order placed.
        public static func place(_ candidates: [Candidate], in size: CGSize,
                                 avoiding reserved: [CGRect] = [], markerDiameter: CGFloat = 0) -> [Placement] {
            guard size.width > 0, size.height > 0 else { return [] }
            let spacing = Spacing(markerDiameter: markerDiameter)
            let shown = candidates.filter {
                $0.anchor.x >= 0 && $0.anchor.x <= size.width && $0.anchor.y >= 0 && $0.anchor.y <= size.height
            }
            var groups: [[Candidate]] = []
            for candidate in shown {
                if let index = groups.firstIndex(where: { distance($0[0].anchor, candidate.anchor) <= groupRadius }) {
                    groups[index].append(candidate)
                } else {
                    groups.append([candidate])
                }
            }
            let named = shown.map(\.anchor)
            var placed: [Placement] = []
            for group in groups {
                let centre = CGPoint(x: group.map(\.anchor.x).reduce(0, +) / CGFloat(group.count),
                                     y: group.map(\.anchor.y).reduce(0, +) / CGFloat(group.count))
                /// The first place for the group's label, of these sizes.
                func place(_ sizes: [CGSize]) -> (rect: CGRect, isAbove: Bool)? {
                    let box = CGSize(width: sizes.map(\.width).max() ?? 0,
                                     height: sizes.map(\.height).reduce(0, +) + entrySpacing * CGFloat(sizes.count - 1))
                    return firstFit(box: box, centre: centre, in: size, named: named,
                                    placed: reserved + placed.map(\.frame), spacing: spacing)
                }
                // Whole first, and narrower only where that has no place.
                var found = place(group.map(\.size))
                if found == nil, group.contains(where: { $0.narrower != nil }) {
                    found = place(group.map { $0.narrower ?? $0.size })
                }
                guard let frame = found else { continue }
                placed.append(Placement(ranks: group.map(\.rank), anchors: group.map(\.anchor), frame: frame.rect,
                                        leaderEnd: frame.isAbove ? nil : leaderEnd(of: frame.rect, from: centre)))
            }
            return placed
        }

        /// The ranks named, the most cited first.
        /// - Parameter placements: The labels placed.
        /// - Returns: Their ranks, in order.
        public static func ranks(_ placements: [Placement]) -> [Int] {
            placements.flatMap(\.ranks).sorted()
        }

        /// How far a label keeps from its documents: ``lift`` and ``clearance``, or more where the marker drawn around
        /// each reaches past them (row L137, #2265).
        private struct Spacing {
            /// The space between a label above its documents and their centre, in points.
            let lift: CGFloat
            /// How far a label keeps from every named document's centre, in points.
            let clearance: CGFloat

            /// The spacing around documents each drawn with a marker `markerDiameter` points across.
            /// - Parameter markerDiameter: The marker's diameter, in points; `0` for none.
            init(markerDiameter: CGFloat) {
                let radius = max(markerDiameter, 0) / 2
                lift = max(LabelLayout.lift, radius + markerGap)
                clearance = max(LabelLayout.clearance, radius)
            }
        }

        /// The first place a label fits: above its documents, then beside them.
        private static func firstFit(box: CGSize, centre: CGPoint, in size: CGSize, named: [CGPoint],
                                     placed: [CGRect], spacing: Spacing) -> (rect: CGRect, isAbove: Bool)? {
            // Above, centred, kept inside the frame as the label above a document always was.
            let half = box.width / 2
            let aboveX = min(max(centre.x - half, inset), max(size.width - inset - box.width, inset))
            let above = CGRect(x: aboveX, y: centre.y - spacing.lift - box.height, width: box.width, height: box.height)
            if fits(above, in: size, named: named, placed: placed, clearance: spacing.clearance) {
                return (above, true)
            }
            let outward: CGFloat = centre.x >= size.width / 2 ? 1 : -1
            for reach in reaches {
                for side in [outward, -outward] {
                    let x = side > 0 ? centre.x + reach : centre.x - reach - box.width
                    for top in [centre.y - box.height - 6 - reach * 0.3, centre.y + 6 + reach * 0.3,
                                centre.y - box.height / 2 - reach * 0.9, centre.y - box.height / 2 + reach * 0.9] {
                        let rect = CGRect(x: x, y: top, width: box.width, height: box.height)
                        if fits(rect, in: size, named: named, placed: placed, clearance: spacing.clearance) {
                            return (rect, false)
                        }
                    }
                }
            }
            return nil
        }

        /// Whether a label fits: inside the frame, clear of the labels placed and of every named document by
        /// `clearance`. Written over the rectangles' edges, which every Foundation's geometry has, rather than
        /// `CGRect`'s own tests.
        private static func fits(_ rect: CGRect, in size: CGSize, named: [CGPoint], placed: [CGRect],
                                 clearance: CGFloat) -> Bool {
            guard rect.minX >= inset, rect.minY >= inset,
                  rect.maxX <= size.width - inset, rect.maxY <= size.height - inset else { return false }
            let coversADocument = named.contains { point in
                point.x >= rect.minX - clearance && point.x <= rect.maxX + clearance
                    && point.y >= rect.minY - clearance && point.y <= rect.maxY + clearance
            }
            guard !coversADocument else { return false }
            return !placed.contains { other in
                rect.minX - padding < other.maxX && other.minX < rect.maxX + padding
                    && rect.minY - padding < other.maxY && other.minY < rect.maxY + padding
            }
        }

        /// Where a line from the documents meets a label set beside them: the middle of its near side.
        private static func leaderEnd(of rect: CGRect, from centre: CGPoint) -> CGPoint {
            CGPoint(x: rect.minX >= centre.x ? rect.minX : rect.maxX, y: rect.midY)
        }

        /// The distance between two points.
        private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
            ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
        }
    }
}
