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

// MARK: - SemanticMapFixture

/// The bundled files the map's suites read, loaded through the kits by URL in both builds.
///
/// The repository's `FRUSExplorer/Resources` in the package, where `Bundle.main` is the test runner;
/// the app's bundle in Xcode. Loading through the kit's `SemanticBundledMap` rather than the app's
/// `BundledSemanticMap` keeps a suite off the app's shared static state, which one of its own tests
/// resets (S26a's lesson with `BundledSemanticVectors`), and is the load a host makes.
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S28a — the map's suites moved into the kit's
///   1.1 — 2026-11-27: row L32 of the plan of record from 2026-11-25 — `slice(_:yearForVolume:)`, the
///          series' first-to-last slice the slice's suites stand on
///   1.2 — 2026-12-25: row L179 — `slice(_:dates:)`, the same slice by each document's own date
enum SemanticMapFixture {

    /// The bundled map with the vectors it is held to.
    struct Loaded {
        /// The bundled vectors' index, which keys every row.
        let index: SemanticVectorIndex
        /// The bundled corpus tier: the sign bits and the centroids.
        let corpus: SemanticCorpusVectors
        /// The map's index: its regions and its layout.
        let mapIndex: SemanticMapArtifacts.MapIndex
        /// The mapped placements.
        let map: SemanticMapVectors
    }

    /// A bundled file's address.
    ///
    /// - Parameters:
    ///   - name: The resource's name.
    ///   - ext: Its extension.
    /// - Returns: Its URL.
    static func resource(_ name: String, _ ext: String) throws -> URL {
        #if SWIFT_PACKAGE
        // `FRUSExplorer/Resources`, from this file's place in the repository.
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/\(name).\(ext)")
        try #require(FileManager.default.fileExists(atPath: url.path), "\(name).\(ext) is not in Resources")
        return url
        #else
        return try #require(Bundle.main.url(forResource: name, withExtension: ext))
        #endif
    }

    /// The bundled map and its vectors, through the kit's loaders.
    static func load() throws -> Loaded {
        let tiers = try BundledTiersFixture.tiers()
        let bundled = try SemanticBundledMap(
            indexAt: resource("semantic-map-index", "json"),
            binaryAt: resource("semantic-map", "bin"),
            vectorIndex: tiers.index)
        return Loaded(index: tiers.index, corpus: tiers.corpus, mapIndex: bundled.index, map: bundled.vectors)
    }

    /// A slice between two volumes, by default the series' first and last, laid out with the years a host gives.
    ///
    /// The axis `SemanticMapHostTests.sliceLaysTheCorpusOut` draws, for the tests that need a slice
    /// to stand on: two volumes far apart in the series, so every row has a place along the axis
    /// between them.
    ///
    /// - Parameters:
    ///   - loaded: The bundled map and vectors.
    ///   - low: The volume at the axis's low end, or `nil` for the series' first.
    ///   - high: The volume at its high end, or `nil` for the series' last.
    ///   - yearForVolume: A volume's coverage year, as ``SemanticMapVolumes/coverageYear(of:)`` gives
    ///     it, or none.
    /// - Returns: The layout.
    static func slice(_ loaded: Loaded, from low: String? = nil, to high: String? = nil,
                      yearForVolume: (String) -> Int?) throws -> SemanticMapSlice.Layout {
        SemanticMapSlice.layout(along: try axis(loaded, from: low, to: high), map: loaded.map, index: loaded.index,
                                corpus: loaded.corpus, yearForVolume: yearForVolume)
    }

    /// The same slice laid out by each document's own date (row L179), as the app draws it.
    ///
    /// - Parameters:
    ///   - loaded: The bundled map and vectors.
    ///   - low: The low pole, by default the first volume.
    ///   - high: The high pole, by default the last volume.
    ///   - dates: Each row's days.
    /// - Returns: The layout.
    static func slice(_ loaded: Loaded, from low: String? = nil, to high: String? = nil,
                      dates: SeriesDates) throws -> SemanticMapSlice.Layout {
        SemanticMapSlice.layout(along: try axis(loaded, from: low, to: high), map: loaded.map, corpus: loaded.corpus,
                                dates: dates)
    }

    /// The axis between two volumes, by default the series' first and last.
    private static func axis(_ loaded: Loaded, from low: String?, to high: String?) throws -> SemanticAxis {
        let low = try #require(low ?? loaded.index.volumes.first?.volumeID)
        let high = try #require(high ?? loaded.index.volumes.last?.volumeID)
        let lowCentroid = try #require(
            SemanticAxis.centroid(forVolume: low, index: loaded.index, corpus: loaded.corpus))
        let highCentroid = try #require(
            SemanticAxis.centroid(forVolume: high, index: loaded.index, corpus: loaded.corpus))
        return try #require(SemanticAxis.between(negative: lowCentroid, negativeLabel: low,
                                                 positive: highCentroid, positiveLabel: high),
                            "the series' first and last volumes made no axis")
    }

    /// The bundled source-provenance aggregate's per-volume table, as the app's store decodes it.
    static func provenanceByVolume() throws -> [VolumeProvenance] {
        let index = try SourceProvenanceIndex(contentsOf: resource("source-provenance-index", "json"))
        return try #require(index.byVolume, "the bundled aggregate has no per-volume table")
    }
}
