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

// MARK: - SemanticMapMarkersTests

/// Which of a scope's documents the map draws as markers (row L81 of the plan of record from 2026-11-25, decision 383),
/// and what a figure says of them: a scope of a hundred documents on the map or fewer has each drawn as a ringed
/// marker, since L80's frame left L77's three-document tag at 6 coloured pixels on an iPad (§5, *Found by L80*).
///
/// The rule is worked on small masks made here, then over the bundled map: L77's UI-test tag, a whole volume of
/// hundreds, and the series' smallest volume. The drawing itself, a ring and a core, is the renderer's, which
/// `SemanticMapOffscreenTests` reads pixel by pixel.
///
/// Version history:
///   1.0 — 2026-12-01: row L81 of the plan of record from 2026-11-25: initial implementation
///   1.1 — 2026-12-08: row Copy-4 (the owner's answer 308): the plate's own sentences
///   1.2 — 2026-12-21 (row L169, the owner's answer 728): the method's line on the markers, word for word, on the map
///         and on the graph
@Suite("Semantic map — a small scope's markers")
struct SemanticMapMarkersTests {

    /// A mask of `count` rows with the given rows in scope.
    private func mask(_ count: Int, inScope: [Int]) -> [UInt8] {
        var flags = [UInt8](repeating: 1, count: count)
        for row in inScope { flags[row] = 0 }
        return flags
    }

    // MARK: The rule

    /// The rows in scope, in row order, as indices a renderer can draw by.
    @Test("A small scope's documents are its markers, in row order")
    func aSmallScopesDocumentsAreItsMarkers() {
        #expect(SemanticMapMarkers.rows(scopeFlags: mask(12, inScope: [9, 2, 5])) == [2, 5, 9])
        #expect(SemanticMapMarkers.rows(scopeFlags: mask(12, inScope: [11])) == [11])
        #expect(SemanticMapMarkers.documentLimit == 100)
        #expect(SemanticMapMarkers.diameter == 12)
    }

    /// The limit is a count of documents on the map: at it a scope is marked whole; one past it, not at all, so that a
    /// reader never sees part of a scope marked and the rest not.
    @Test("A scope is marked whole up to the limit, and not at all past it")
    func theLimitIsAll() {
        let atLimit = mask(500, inScope: Array(stride(from: 0, to: 400, by: 4)))
        #expect(SemanticMapMarkers.rows(scopeFlags: atLimit).count == 100)
        let pastLimit = mask(500, inScope: Array(stride(from: 0, to: 404, by: 4)))
        #expect(SemanticMapMarkers.rows(scopeFlags: pastLimit).isEmpty)
        // A host's own limit.
        #expect(SemanticMapMarkers.rows(scopeFlags: mask(12, inScope: [1, 2, 3]), limit: 2).isEmpty)
        #expect(SemanticMapMarkers.rows(scopeFlags: mask(12, inScope: [1, 2]), limit: 2) == [1, 2])
    }

    /// No scope, a scope with nothing on the map, and a limit of none all mark nothing.
    @Test("No scope, nothing in scope, or no limit marks nothing")
    func nothingToMark() {
        #expect(SemanticMapMarkers.rows(scopeFlags: []).isEmpty)
        #expect(SemanticMapMarkers.rows(scopeFlags: mask(12, inScope: [])).isEmpty)
        #expect(SemanticMapMarkers.rows(scopeFlags: mask(12, inScope: [3]), limit: 0).isEmpty)
    }

    /// A figure that draws markers says so among its caveats, by the count it draws, and one that draws none says
    /// nothing.
    @Test("A figure's sentence names its markers, one or many, and none says nothing")
    func theFiguresSentence() throws {
        let english = Locale(identifier: "en_US")
        #expect(SemanticMapMarkers.figureCaveat(markedDocumentCount: 0, locale: english) == nil)
        // The plate's clause, "enlarged only so that", where a semicolon joined a second claim to it, and the figure by its
        // own name (row L169; the owner's answer 728).
        #expect(SemanticMapMarkers.figureCaveat(markedDocumentCount: 1, locale: english)
            == "The scope’s one document on the map is drawn as a ringed marker, enlarged only so that it can be seen.")
        #expect(SemanticMapMarkers.figureCaveat(markedDocumentCount: 24, locale: english)
            == "The scope’s 24 documents on the map are drawn as ringed markers, enlarged only so that they can be seen.")
    }

    /// The cross-references' figure draws the same markers, and its method said that they were "on the map" (found by row
    /// Copy-4, whose plate's sentence fits either figure).
    @Test("The cross-references' figure says its markers are on the graph")
    func theGraphsSentence() {
        let english = Locale(identifier: "en_US")
        #expect(SemanticMapMarkers.figureCaveat(markedDocumentCount: 0, on: .graph, locale: english) == nil)
        #expect(SemanticMapMarkers.figureCaveat(markedDocumentCount: 1, on: .graph, locale: english)
            == "The scope’s one document on the graph is drawn as a ringed marker, enlarged only so that it can be seen.")
        #expect(SemanticMapMarkers.figureCaveat(markedDocumentCount: 24, on: .graph, locale: english)
            == "The scope’s 24 documents on the graph are drawn as ringed markers, enlarged only so that they can be seen.")
    }

    /// The short plate's own sentences (row Copy-4, the owner's answer 308), which follow the scope's sentence: none
    /// for a figure that draws no marker, and no count, since the scope's sentence has just given it.
    @Test("A plate's sentences on its markers, one or many, and none says nothing")
    func thePlatesSentence() {
        #expect(SemanticMapMarkers.plateSentence(markedDocumentCount: 0) == nil)
        #expect(SemanticMapMarkers.plateSentence(markedDocumentCount: 1)
            == "This document is drawn as a ringed marker, enlarged only so that it can be seen.")
        #expect(SemanticMapMarkers.plateSentence(markedDocumentCount: 3)
            == "These documents are drawn as ringed markers, enlarged only so that they can be seen.")
    }

    // MARK: Over the bundled map

    /// L77's UI-test tag is marked whole; a whole volume of hundreds is not; the series' smallest volume, two mapped
    /// documents, is: the rule is a scope's count on the map, whatever its kind.
    @Test("Over the bundled map: L77's tag and the smallest volume are marked, a volume of hundreds is not")
    func overTheBundledMap() throws {
        let loaded = try SemanticMapFixture.load()
        let keys = ["frus1961-63v06/d1", "frus1961-63v06/d2", "frus1969-76v12/d5", "frus-uitest-absent/d1"]
        let tag = SemanticMapColouring.scopeMask(documentKeys: keys, map: loaded.map, index: loaded.index,
                                                 eraForVolume: { _ in nil })
        let tagRows = SemanticMapMarkers.rows(scopeFlags: tag.flags)
        #expect(tagRows.count == 3, "the tag's three documents on the map, and not its key with no row")
        #expect(tagRows.allSatisfy { tag.flags[Int($0)] == 0 })

        let volume = try #require(SemanticMapColouring.scopeMask(volumeIDs: ["frus1961-63v06"], map: loaded.map,
                                                                index: loaded.index, eraForVolume: { _ in nil }))
        try #require(volume.documentCount > SemanticMapMarkers.documentLimit)
        #expect(SemanticMapMarkers.rows(scopeFlags: volume.flags).isEmpty)

        let smallest = try #require(loaded.index.volumes.min { $0.documentCount < $1.documentCount })
        let small = try #require(SemanticMapColouring.scopeMask(volumeIDs: [smallest.volumeID], map: loaded.map,
                                                               index: loaded.index, eraForVolume: { _ in nil }))
        #expect(SemanticMapMarkers.rows(scopeFlags: small.flags).count == small.documentCount)
    }
}
