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
