// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - VolumeYearsSurfacesTests

/// Every surface that groups volumes by years puts a volume in the same place (the owner's answer 793).
///
/// Five of them worked out a middle year each for itself, from the volume's earliest and latest documents, and two bundled
/// files hold years that a generator worked out. They read one rule now (`VolumeYears`), and these tests hold them to it over
/// the shipped manifest and the shipped files. The rule's own cases are in the package, in `VolumeYearsTests`.
///
/// Version history:
///   1.0 — Session 2026-12-23 (L176): initial implementation
@Suite("One place in time for each volume")
struct VolumeYearsSurfacesTests {

    @Test("Each surface puts each of the series' volumes at the middle of the years it covers")
    func everySurfaceAgrees() throws {
        let manifest = try testManifestEntries()
        #expect(manifest.count > 500, "read only \(manifest.count) volumes")
        let coverage = ArchivalVolumeCoverage.map(from: manifest)
        for entry in manifest {
            let years = try #require(entry.coveredYears, "\(entry.volumeId) gives no year")
            #expect(SemanticMapVolumes.coverageYear(of: entry) == years.middle, "\(entry.volumeId) on a slice of the map")
            #expect(SemanticMapVolumes.era(of: entry) == CoverageEra.bucket(year: years.middle), "\(entry.volumeId)'s era")
            #expect(SeriesGeographyData.coverageDecade(for: entry) == years.middle / 10 * 10,
                    "\(entry.volumeId) among the regions' decades")
            let span = try #require(coverage[entry.volumeId], "\(entry.volumeId) is in no band")
            #expect(span == ArchivalVolumeCoverage(firstYear: years.first, lastYear: years.last), "\(entry.volumeId)'s span")
            #expect(span.midpointYear == years.middle, "\(entry.volumeId) in Archival Analytics")
        }
    }

    /// The years a reader sees move, each from where its documents' first and last days had put it.
    @Test("A stray date moves no volume")
    func strayDates() throws {
        let manifest = Dictionary(uniqueKeysWithValues: try testManifestEntries().map { ($0.volumeId, $0) })
        for (id, middle) in [("frus1955-57v15", 1956), ("frus1952-54Guat", 1953), ("frus1945Berlinv02", 1945),
                             ("frus1902app2", 1902), ("frus1969-76v37", 1977), ("frus1861", 1861)] {
            #expect(manifest[id]?.coveredYears?.middle == middle, "\(id)")
        }
    }

    @Test("The shipped source-note file counts each volume in the decade the app puts it in")
    func theSourceNoteFileAgrees() throws {
        let url = try #require(appBundledURL(forResource: "source-provenance-index", withExtension: "json"))
        let volumes = try #require(try SourceProvenanceIndex(contentsOf: url).byVolume)
        #expect(volumes.count > 400, "read only \(volumes.count) volumes")
        let manifest = Dictionary(uniqueKeysWithValues: try testManifestEntries().map { ($0.volumeId, $0) })
        let wrong = volumes.filter { row in
            manifest[row.volumeId]?.coveredYears.map { $0.middle / 10 * 10 } != row.decade
        }
        #expect(wrong.isEmpty, """
            \(wrong.count) volumes stand in another decade in source-provenance-index.json than in the app, \
            \(wrong.prefix(6).map(\.volumeId)) among them. Its generator reads the same rule: make the file again.
            """)
    }
}
