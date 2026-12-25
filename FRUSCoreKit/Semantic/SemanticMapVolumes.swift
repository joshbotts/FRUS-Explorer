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
#if canImport(TEIHeaderKit)
import TEIHeaderKit
#endif

/// What the map reads of a volume: its era, its year, and the archival category its notes name most.
///
/// Three per-volume facts the lenses and the slice are drawn by, out of the app so a host reads them
/// from the same files: the era and the year from the years the volume covers, the category from the
/// bundled `source-provenance-index.json`. Each is a property of the VOLUME, so every point in a volume
/// takes the same colour and the same height.
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S28a — `era(of:)` out of `ManifestStore.eraForVolume(_:)`,
///          and `coverageYear(of:)`, `minimumProvenanceNotes` and `dominantProvenance(byVolume:)` out of
///          `SemanticMapSpikeView`, each of which calls it
///   1.1 — 2026-12-23: row L176 (the owner's answer 793) — both go by the years in the volume's title
///          (`VolumeManifestEntry.coveredYears`), and no longer by its earliest and latest documents
public enum SemanticMapVolumes {

    /// The coverage era a volume falls into, by the middle of the years it covers.
    ///
    /// Uses the app's own `CoverageEra` banding rather than a scheme invented at the call site, so
    /// an era-coloured map, an era-split analytics chart and an era-banded feedback log all mean the
    /// same thing by "before 1900".
    ///
    /// - Parameter entry: The volume's manifest entry.
    /// - Returns: The era, or `nil` when nothing gives the volume a year.
    public static func era(of entry: VolumeManifestEntry?) -> CoverageEra? {
        // The middle year, matching every other era-banding in the app: a volume belongs to exactly one
        // era, and the years it covers are what decides which.
        coverageYear(of: entry).map { CoverageEra.bucket(year: $0) }
    }

    /// The middle year a volume covers: what its era is banded by, and the height of a slice's documents where their own
    /// dates can't be read.
    ///
    /// Until row L179 every slice stood its documents at it, for a reason that had lapsed: a document's date was only known
    /// on a device that had indexed its volume. The series maps' files carry every document's days (``SeriesDates``). A build
    /// whose files don't belong together refuses them, and its slice stands every document at its volume's middle year, so
    /// that the axis means one thing for all of them; the slice's caveat says which it is.
    ///
    /// - Parameter entry: The volume's manifest entry.
    /// - Returns: The year, or `nil` when nothing gives the volume one.
    public static func coverageYear(of entry: VolumeManifestEntry?) -> Int? {
        entry?.coveredYears?.middle
    }

    /// The fewest source notes a volume needs before the lens will colour it.
    ///
    /// **Ten, and the number is a judgement backed by a measurement.** Fifteen of the 523 covered
    /// volumes rest on a single parsed note — `frus1898` carries 1,194 documents on the map and one
    /// note — and the argmax over one note is not a finding about an archive. Twenty-four volumes sit
    /// at ten or fewer and twenty-nine at twenty or fewer, so the curve is flat here and the exact
    /// cut is not load-bearing; what matters is that a volume's colour rests on more than a handful.
    ///
    /// Without it the map drew a boundary a reader could see and could not explain: `frus1898`
    /// (1,194 documents, one note) took the "Other Sources" colour while `frus1899` (810
    /// documents, no notes) took the absence colour, two adjacent volumes of identical editorial
    /// character separated by whether one note happened to parse.
    ///
    /// Since index version 81 no volume the aggregate covers has so few: what `frus1898` had was a mark of the book's own, and a
    /// volume of 1906 or earlier has no source notes (the owner's answer 795). The floor stays for the volumes to come.
    public static let minimumProvenanceNotes = 10

    /// The category a volume's source notes name most often, when there are enough of them.
    ///
    /// **A plurality, not a majority** — it holds under half the notes for 76 of the 478 volumes
    /// this returns, every one that is covered — and the caption under the map
    /// says so. Ties break on the category order in
    /// `SourceProvenanceCategory.allCases` rather than arbitrarily, because a Swift dictionary has no
    /// stable iteration order and a tie broken by iteration would recolour the map between launches.
    ///
    /// - Parameter byVolume: The aggregate's per-volume table.
    /// - Returns: The dominant category per volume, omitting volumes below the evidence floor.
    public static func dominantProvenance(
        byVolume: [VolumeProvenance]
    ) -> [String: SourceProvenanceCategory] {
        var result: [String: SourceProvenanceCategory] = [:]
        result.reserveCapacity(byVolume.count)
        for volume in byVolume where volume.totalNotes >= minimumProvenanceNotes {
            var best: SourceProvenanceCategory?
            var bestCount = 0
            for category in SourceProvenanceCategory.allCases {
                let count = volume.count(for: category)
                if count > bestCount {
                    bestCount = count
                    best = category
                }
            }
            if let best { result[volume.volumeId] = best }
        }
        return result
    }
}
