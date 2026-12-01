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
import GeneratorKit
import SemanticVectorsKit

/// The series maps' packer's run: reads the tool's data and the bundled map's two indexes, packs,
/// and writes the four bundled files, the index last.
///
/// ```bash
/// swift run -c release SeriesMapsGenerator
/// ```
///
/// Env:
/// - `SERIES_MAPS_DATA`: the tool's data directory (default `.cache/series-maps/data`, where
///   `tools/series-maps/build_series_maps.py` writes it under its default `WORK_DIR`).
/// - `RESOURCES_DIR`: where `semantic-vectors-index.json` and `semantic-map-index.json` are read
///   from and the four files are written (default `FRUSExplorer/Resources`).
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public enum SeriesMapsRunner {

    /// Runs against the process's environment.
    /// - Throws: Whatever the pack or a write throws.
    public static func run() throws {
        try run(environment: ProcessInfo.processInfo.environment)
    }

    /// Runs against an environment.
    /// - Parameter env: The variables the run reads.
    /// - Throws: `SeriesMapsPacker.PackError`, or a read or write error.
    public static func run(environment env: [String: String]) throws {
        let dataDir = URL(fileURLWithPath:
            ((env["SERIES_MAPS_DATA"] ?? ".cache/series-maps/data") as NSString).expandingTildeInPath)
        let resources = URL(fileURLWithPath:
            ((env["RESOURCES_DIR"] ?? "FRUSExplorer/Resources") as NSString).expandingTildeInPath)

        let vectorIndex: SemanticVectorIndex
        let mapIndex: SemanticMapArtifacts.MapIndex
        do {
            vectorIndex = SemanticVectorIndex(file: try JSONDecoder().decode(
                SemanticVectorsArtifacts.Index.self,
                from: Data(contentsOf: resources.appendingPathComponent("semantic-vectors-index.json"))))
            mapIndex = try JSONDecoder().decode(
                SemanticMapArtifacts.MapIndex.self,
                from: Data(contentsOf: resources.appendingPathComponent("semantic-map-index.json")))
        } catch {
            throw SeriesMapsPacker.PackError.unreadable("the bundled map's indexes: \(error)")
        }
        generatorLog("packing \(dataDir.path) against \(vectorIndex.documentCount) rows of the map "
                     + mapIndex.layoutIdentity)
        let output = try SeriesMapsPacker.pack(dataDir: dataDir, vectorIndex: vectorIndex, mapIndex: mapIndex)

        // The binaries first and the index last: an index names the three it was written with, so
        // a pack cut short leaves an index that refuses the new binaries rather than one that
        // vouches for a mixed set.
        let files: [(String, Data)] = [
            (SeriesMapArtifacts.Resource.dates + ".bin", output.dates),
            (SeriesMapArtifacts.Resource.links + ".bin", output.links),
            (SeriesMapArtifacts.Resource.layout + ".bin", output.layout),
            (SeriesMapArtifacts.Resource.index + ".json", try output.indexJSON()),
        ]
        var total = 0
        for (name, data) in files {
            try data.write(to: resources.appendingPathComponent(name), options: .atomic)
            total += data.count
            generatorLog("  wrote \(name): \(data.count) bytes")
        }
        generatorLog("  \(total) bytes in all; \(output.index.links.total) links, "
                     + "\(output.index.dates.singleDay) documents dated to one day, generated "
                     + output.index.generated)
    }
}
