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

// MARK: - SemanticMapMarkers

/// A small scope's documents drawn as markers, so that each one can be seen (row L81 of the plan of record from
/// 2026-11-25, the owner's decision 383).
///
/// **Framing a set does not make its documents visible** (§5, *Found by L80*). The map draws every point at the
/// reader's *Point size*, two drawable pixels by default at any zoom, so L80's frame brought L77's tag of three
/// documents to the middle of the view and left it 6 coloured pixels on an iPad and 5 on an iPhone; and a document
/// between regions keeps the *Regions* lens's dim slot, as dim as the ground. So a scope of a few documents is drawn
/// again over the map, each document as a marker: a light ring, a gap, and a core in the lens's colour at full
/// opacity, at ``diameter`` points whatever the zoom or the point size. The ring says where a document is whatever
/// its colour; the core keeps what the lens says of it.
///
/// **A rule over a scope's mask, and nothing else,** so the map's plane, a slice and the series' cross-reference graph
/// all mark through it: the rows stay the same documents in every layout, and the host draws each where its layout
/// puts it.
///
/// - **Small is a hundred documents on the map or fewer** (``documentLimit``). A scope of more is drawn as it was, a
///   field of points in the lens's colours; markers over hundreds would bury the map under rings. It is the scope's
///   count on the map, whatever its kind: a tag, a collection, a working corpus or a saved search, and a scope of
///   volumes, of which 18 of the 553 hold a hundred mapped documents or fewer.
/// - **No scope, or a scope with nothing on the map, has no markers.**
///
/// Version history:
///   1.0 — 2026-12-01: row L81 of the plan of record from 2026-11-25 (decision 383): initial implementation
///   1.1 — 2026-12-08: row Copy-4 (the owner's answer 308) — `plateSentence(markedDocumentCount:)`, the short plate's
///         own sentences on the markers, where the plate printed the CSV's caveat
///   1.2 — 2026-12-08: row Copy-5 (the owner's answer 351) — the plate's sentence on the markers is one sentence,
///         "enlarged only so that it can be seen", where it was two
///   1.3 — 2026-12-13: row L126 (#2213) — `explainedCount(_:in:)`: a figure zoomed in past the scope's documents
///         draws no marker, and explains none
///   1.4 — 2026-12-21: row L169 (the owner's answer 728) — the method's line on the markers is the plate's sentence with
///         its count, and says "on the graph" of the cross-references' figure (``Figure``), whose method read "on the map"
public enum SemanticMapMarkers {

    /// The figure whose method explains its markers, which the line names.
    public enum Figure: Sendable {
        /// The semantic map, and a slice of it.
        case map
        /// The series' cross-references.
        case graph
    }

    /// The most documents on the map a scope may hold and still be drawn as markers.
    public static let documentLimit = 100

    /// A marker's diameter, in points, at any zoom: two thirds of the selection's ring (18 points), so that a selected
    /// document still stands out among the markers.
    public static let diameter: Float = 12

    /// The rows a scope's markers stand on: its documents on the map, in row order, when there are at least one and at
    /// most `limit`; otherwise none.
    ///
    /// - Parameters:
    ///   - scopeFlags: The scope's mask, one byte per row, `0` in scope (`SemanticMapColouring.ScopeMask.flags`); empty
    ///     for no scope.
    ///   - limit: The most documents a scope may hold and be marked.
    /// - Returns: The rows, or an empty array.
    public static func rows(scopeFlags: [UInt8], limit: Int = documentLimit) -> [UInt32] {
        guard limit > 0 else { return [] }
        var rows: [UInt32] = []
        for row in scopeFlags.indices where scopeFlags[row] == 0 {
            // One past the limit is a scope too large to mark: none of it is.
            guard rows.count < limit else { return [] }
            rows.append(UInt32(row))
        }
        return rows
    }

    /// The markers a figure's two sentences explain: the scope's, as long as the figure shows any of them, and none where
    /// it was zoomed in to a part that holds none of the scope's documents (#2213), since it then draws no marker.
    ///
    /// - Parameters:
    ///   - markedDocumentCount: How many documents the map or the graph draws as markers.
    ///   - frame: The figure's frame.
    /// - Returns: The count for ``figureCaveat(markedDocumentCount:on:locale:)`` and ``plateSentence(markedDocumentCount:)``.
    public static func explainedCount(_ markedDocumentCount: Int, in frame: SemanticMapExport.FigureFrame) -> Int {
        frame.inView.scopedDocumentCount == 0 ? 0 : markedDocumentCount
    }

    /// What a figure says of its markers, among its caveats: how many of the scope's documents they are, and, in the
    /// plate's own words, that they are enlarged only so that they can be seen (row L169, the owner's answer 728). Until
    /// L169 it was 33 words joined by a semicolon, and it said "on the map" of the cross-references' figure too.
    ///
    /// - Parameters:
    ///   - markedDocumentCount: How many documents the figure draws as markers.
    ///   - figure: The figure that draws them, which the sentence names.
    ///   - locale: The locale that groups the count; the reader's own unless a test passes one.
    /// - Returns: The sentence, or `nil` when the figure marks none.
    public static func figureCaveat(markedDocumentCount: Int, on figure: Figure = .map,
                                    locale: Locale = .autoupdatingCurrent) -> String? {
        guard markedDocumentCount > 0 else { return nil }
        if markedDocumentCount == 1 {
            return switch figure {
            case .map:
                String(localized: "semanticMap.export.caveat.markers.one",
                       defaultValue: "The scope’s one document on the map is drawn as a ringed marker, enlarged only so that it can be seen.")
            case .graph:
                String(localized: "seriesMaps.graph.export.markers.one",
                       defaultValue: "The scope’s one document on the graph is drawn as a ringed marker, enlarged only so that it can be seen.")
            }
        }
        let many = switch figure {
        case .map:
            String(localized: "semanticMap.export.caveat.markers.many %@",
                   defaultValue: "The scope’s %@ documents on the map are drawn as ringed markers, enlarged only so that they can be seen.")
        case .graph:
            String(localized: "seriesMaps.graph.export.markers.many %@",
                   defaultValue: "The scope’s %@ documents on the graph are drawn as ringed markers, enlarged only so that they can be seen.")
        }
        return String(format: many, markedDocumentCount.formatted(.number.locale(locale)))
    }

    /// What a figure's short plate says of its markers: one sentence after the scope's own, which has just named the
    /// set, so it says "these documents" and fits either figure. "Enlarged only so that they can be seen" says in one
    /// clause why a marker is large and that its size means nothing else (row Copy-5, the owner's answer 351, over
    /// Copy-4's two sentences of answer 308). The method's line, ``figureCaveat(markedDocumentCount:on:locale:)``, says
    /// it of the scope's documents by their count, since no sentence before it names the set.
    ///
    /// - Parameter markedDocumentCount: The documents the figure draws as markers.
    /// - Returns: The sentence, or `nil` when the figure draws none.
    public static func plateSentence(markedDocumentCount: Int) -> String? {
        guard markedDocumentCount > 0 else { return nil }
        if markedDocumentCount == 1 {
            return String(localized: "semanticMap.plate.markers.one",
                          defaultValue: "This document is drawn as a ringed marker, enlarged only so that it can be seen.")
        }
        return String(localized: "semanticMap.plate.markers.many",
                      defaultValue: "These documents are drawn as ringed markers, enlarged only so that they can be seen.")
    }
}
