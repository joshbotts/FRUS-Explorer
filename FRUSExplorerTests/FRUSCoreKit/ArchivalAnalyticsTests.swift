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
// The package builds SourceNoteKit as a module of its own; Xcode compiles it into the app.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - ArchivalEraBandTests

/// The era-band rollup (#765). Every claim here is about the band axis being a *view of*
/// ``CollectionRelations/coverageEras`` rather than a second set of boundaries — which is the
/// one property that keeps this surface and #762's collection timeline from disagreeing.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
@Suite("Archival analytics — era bands")
struct ArchivalEraBandTests {

    @Test("The bands tile the coverage-era axis exactly once")
    func bandsTileTheAxis() {
        var covered: [Int] = []
        for band in ArchivalEraBand.all {
            #expect(band.eraIndices.lowerBound <= band.eraIndices.upperBound)
            covered.append(contentsOf: band.eraIndices)
        }
        #expect(covered == Array(CollectionRelations.coverageEras.indices), """
            The bands cover \(covered) but the era axis is \
            \(Array(CollectionRelations.coverageEras.indices)). A gap silently drops volumes \
            from every ranking; an overlap counts them twice.
            """)
    }

    @Test("Each band's index is its position, so `all[i].index == i`")
    func indicesMatchPositions() {
        for (position, band) in ArchivalEraBand.all.enumerated() {
            #expect(band.index == position)
        }
    }

    @Test("A band's years are read off its eras, never written twice")
    func yearsComeFromTheEras() {
        for band in ArchivalEraBand.all {
            let first = CollectionRelations.coverageEras[band.eraIndices.lowerBound]
            let last = CollectionRelations.coverageEras[band.eraIndices.upperBound]
            #expect(band.startYear == first.startYear)
            #expect(band.endYear == last.endYear)
        }
        // The rollup exists because the design's own boundaries are not all expressible: three
        // of its four are, and 1946 is not. Pin the three that are, so a future edit that moves
        // an era boundary under them fails here rather than silently re-labelling a chart.
        let titles = ArchivalEraBand.all.map(\.title)
        #expect(titles.contains("1961–1968"))
        #expect(titles.contains("1969–1976"))
        #expect(titles.first == "Through 1947", """
            The first band is \(titles.first ?? "nil"). It is deliberately open-ended: it spans \
            1861–1947, and writing that on a segment would imply an evenly covered span when it \
            actually holds four nineteenth-century decades of retrospective compilations.
            """)
    }

    @Test("Every coverage midpoint lands in exactly one band, including out-of-range years")
    func everyYearResolves() {
        for year in stride(from: 1600, through: 2100, by: 1) {
            let band = ArchivalEraBand.band(forMidpointYear: year)
            #expect(band.contains(midpointYear: year),
                    "year \(year) resolved to a band that does not claim it")
            let claiming = ArchivalEraBand.all.filter { $0.contains(midpointYear: year) }
            #expect(claiming.count == 1, "year \(year) is claimed by \(claiming.count) bands")
        }
        // The clamp is inherited from the era axis. No catalogued volume needs it since a volume stands by the
        // years in its title (answer 793), and a side-loaded one with years of its own can.
        #expect(ArchivalEraBand.band(forMidpointYear: 1746).index == 0)
        #expect(ArchivalEraBand.band(forMidpointYear: 2100).index == ArchivalEraBand.all.count - 1)
    }
}

// MARK: - ArchivalRepositoryCategoryTests

/// The four-way custodian bucket, tested against the shipped authority rather than a fixture —
/// the rule's whole job is to be right about real repository keywords.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
@Suite("Archival analytics — custodian categories")
struct ArchivalRepositoryCategoryTests {

    private func authority() throws -> [AuthorityCollectionRecord] {
        try #require(CollectionAuthorityStore.shared?.collections, """
            collection-authority.json must decode from the app bundle.
            """)
    }

    @Test("Presidential custody wins over the filing system, and Nixon is one of them")
    func presidentialCustodyFirst() {
        let nixon = AuthorityCollectionRecord(id: "txt:nixon|nsc file", name: "NSC Files",
                                              repository: "Nixon")
        #expect(ArchivalRepositoryCategory.from(nixon) == .presidentialLibrary, """
            "Nixon" is how the corpus cites the Nixon presidential materials, and it carries NSC \
            Files — 7,056 documents, the second-largest collection in the series and the biggest \
            single bar of the 1969–1976 era. A suffix-only rule would colour it "other".
            """)
        let library = AuthorityCollectionRecord(id: "txt:johnson library|national security file",
                                                name: "National Security File",
                                                repository: "Johnson Library")
        #expect(ArchivalRepositoryCategory.from(library) == .presidentialLibrary)
        // Custody outranks the lot key, and the order of the tests is what enforces it.
        let libraryHeldLot = AuthorityCollectionRecord(id: "lot:64D199", name: "Some Lot",
                                                       repository: "Ford Library",
                                                       lotFileNorm: "64D199")
        #expect(ArchivalRepositoryCategory.from(libraryHeldLot) == .presidentialLibrary)
    }

    @Test("Library of Congress is not a presidential library")
    func libraryOfCongressIsOther() {
        // It is the one repository in the shipped set that contains the word "Library" without
        // being one — 34 records, including Manuscript Division with 985 documents.
        let loc = AuthorityCollectionRecord(id: "txt:library of congress|manuscript division",
                                            name: "Manuscript Division",
                                            repository: "Library of Congress")
        #expect(ArchivalRepositoryCategory.from(loc) == .otherInstitution)
    }

    @Test("A lot key without presidential custody is a State lot file")
    func lotKeyIsLot() {
        let lot = AuthorityCollectionRecord(id: "lot:63D351", name: "S/S–NSC Files: Lot 63 D 351",
                                            repository: "Department of State",
                                            lotFileNorm: "63D351")
        #expect(ArchivalRepositoryCategory.from(lot) == .lotFile)
    }

    @Test("An unattributed record is other, never State by default")
    func unattributedIsOther() {
        let orphan = AuthorityCollectionRecord(id: "txt:|io file", name: "IO Files")
        #expect(ArchivalRepositoryCategory.from(orphan) == .otherInstitution, """
            661 documents ride "IO Files", which asserts no repository. Defaulting an \
            unattributed record to the Department of State would put words in the corpus's mouth.
            """)
    }

    @Test("Every shipped record classifies, and the four buckets are all populated")
    func shippedDistribution() throws {
        let records = try authority()
        var counts: [ArchivalRepositoryCategory: Int] = [:]
        for record in records {
            counts[ArchivalRepositoryCategory.from(record), default: 0] += 1
        }
        #expect(counts.values.reduce(0, +) == records.count)
        for category in ArchivalRepositoryCategory.ordered {
            #expect((counts[category] ?? 0) > 0, "\(category) is empty on the shipped authority")
        }
        // Measured 2026-08-09 on the 2026-08-06 authority. Pinned as a band rather than exact
        // values, so a re-clustering that shifts a few dozen records does not fail the suite but
        // one that collapses a bucket does.
        #expect((counts[.lotFile] ?? 0) > 1_500, "lot files: \(counts[.lotFile] ?? 0), expected ~1,727")
        #expect((counts[.presidentialLibrary] ?? 0) > 350,
                "libraries: \(counts[.presidentialLibrary] ?? 0), expected ~451")
    }

    @Test("The umbrella record is the one the design names, and it really does dwarf the rest")
    func umbrellaIsTheBiggest() throws {
        let records = try authority()
        let umbrella = try #require(
            records.first { $0.id == ArchivalCollectionsData.umbrellaCollectionId },
            """
            The Central Files umbrella id is not in the shipped authority — the default filter \
            would hide nothing and the disclosure line would never appear.
            """)
        #expect(umbrella.name == "Central Files")
        #expect(umbrella.volumeIds.count > 100,
                "the umbrella cites \(umbrella.volumeIds.count) volumes; the copy says 157")
        let runnerUp = records
            .filter { $0.id != umbrella.id }
            .map(\.volumeIds.count).max() ?? 0
        #expect(umbrella.volumeIds.count > runnerUp,
                "the umbrella is no longer the widest-cited record; the hiding rationale changed")
    }
}

// MARK: - ArchivalCollectionsDataTests

/// The corpus-wide Collections derivation (#765), driven both by synthetic corpora — where the
/// expected answer is arithmetic — and by the shipped artifacts, where the claims the UI copy
/// makes have to actually hold.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1
@Suite("Archival analytics — collections derivation")
struct ArchivalCollectionsDataTests {

    // MARK: - Fixtures

    /// A volume in the given band, spanning one year.
    private func coverage(_ pairs: [(String, Int)]) -> [String: ArchivalVolumeCoverage] {
        var result: [String: ArchivalVolumeCoverage] = [:]
        for (id, year) in pairs {
            result[id] = ArchivalVolumeCoverage(firstYear: year, lastYear: year)
        }
        return result
    }

    private func usage(volumes: [String], collections: [(String, [Int], [Int])],
                       classes: [(String, [Int], [Int])] = []) throws -> CollectionUsageIndex {
        let collectionIds = collections.map(\.0).sorted()
        let classKeys = classes.map(\.0).sorted()
        func rows(_ source: [(String, [Int], [Int])], keys: [String]) -> [[String: Any]] {
            source.compactMap { key, vols, counts in
                guard let index = keys.firstIndex(of: key) else { return nil }
                return ["k": index, "v": vols, "n": counts]
            }
        }
        let payload: [String: Any] = [
            "schemaVersion": 1,
            "generated": "2026-08-09",
            "volumes": volumes,
            "volumeNoteCounts": volumes.map { _ in 0 },
            "collectionIds": collectionIds,
            "classKeys": classKeys,
            "categories": [],
            "collections": rows(collections, keys: collectionIds),
            "classes": rows(classes, keys: classKeys),
            "volumeCategories": [],
            "coverage": [
                "volumesScanned": volumes.count, "volumesWithNotes": volumes.count,
                "noteCount": 0, "notesInACollection": 0, "notesWithAClassKey": 0,
                "authorityCollectionCount": collectionIds.count,
                "authorityCollectionsReached": collectionIds.count,
            ],
        ]
        let data = try JSONSerialization.data(withJSONObject: payload)
        return try JSONDecoder().decode(CollectionUsageIndex.self, from: data)
    }

    // MARK: - Banding

    @Test("Documents and volumes are attributed to the band their volume's midpoint falls in")
    func bandAttribution() throws {
        // v1 covers 1950 (band 1), v2 covers 1970 (band 3). One collection cites both.
        let spans = coverage([("v1", 1950), ("v2", 1970)])
        let record = AuthorityCollectionRecord(id: "lot:1", name: "Lot One",
                                               repository: "Department of State",
                                               lotFileNorm: "1", volumeIds: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [("lot:1", [0, 1], [7, 30])])
        let data = ArchivalCollectionsData.make(authority: [record], usage: index,
                                                coverage: spans)

        let early = data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                                 weight: .documents, hidingUmbrella: true)
        #expect(early.rows.map(\.value) == [7])
        let late = data.ranking(band: ArchivalEraBand.all[3], lens: .namedCollections,
                                weight: .documents, hidingUmbrella: true)
        #expect(late.rows.map(\.value) == [30])
        #expect(early.bandVolumeCount == 1)
        // A band with no volumes at all yields nothing rather than a zero-valued bar.
        let empty = data.ranking(band: ArchivalEraBand.all[0], lens: .namedCollections,
                                 weight: .documents, hidingUmbrella: true)
        #expect(empty.rows.isEmpty)
        #expect(empty.bandVolumeCount == 0)
    }

    /// One manifest entry, for the shared coverage builder's own tests.
    private func manifestEntry(_ id: String, earliest: String, latest: String)
        -> VolumeManifestEntry
    {
        VolumeManifestEntry(
            volumeId: id, filename: "\(id).xml", subseries: "s", title: id,
            dateRange: DateRange(earliest: earliest, latest: latest),
            publicationDate: nil, status: .published, editors: [], generalEditor: nil,
            sizeBytes: 0, tags: [])
    }

    // MARK: - Multi-band ranking (#835)

    @Test("One band through the multi-band path is the single-band ranking, exactly")
    func multiBandPassThroughIsIdentity() throws {
        // The single-band call is now EXPRESSED as `ranking(bands: [band], …)`, so this is what
        // makes that re-expression safe: if the merge changed anything for one band — ordering,
        // labels, denominators — every existing caller would silently shift.
        let spans = coverage([("v1", 1900), ("v2", 1950), ("v3", 1965), ("v4", 1972), ("v5", 1985)])
        let a = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                          volumeIds: ["v1", "v2", "v3", "v4", "v5"])
        let b = AuthorityCollectionRecord(id: "lot:2", name: "Lot Two", lotFileNorm: "2",
                                          volumeIds: ["v2", "v4"])
        let index = try usage(volumes: ["v1", "v2", "v3", "v4", "v5"],
                              collections: [("lot:1", [0, 1, 2, 3, 4], [3, 9, 4, 11, 6]),
                                            ("lot:2", [1, 3], [5, 8])])
        let data = ArchivalCollectionsData.make(authority: [a, b], usage: index, coverage: spans)

        for band in ArchivalEraBand.all {
            for weight in ArchivalWeight.allCases {
                let single = data.ranking(band: band, lens: .namedCollections, weight: weight,
                                          hidingUmbrella: true, limit: .max)
                let viaSet = data.ranking(bands: [band], lens: .namedCollections, weight: weight,
                                          hidingUmbrella: true, limit: .max)
                #expect(single.rows == viaSet.rows, "\(band.title) / \(weight.title) diverged")
                #expect(single.bandVolumeCount == viaSet.bandVolumeCount)
                #expect(single.bandNoteCount == viaSet.bandNoteCount)
                #expect(single.unitsReached == viaSet.unitsReached)
            }
        }
    }

    @Test("Merging every band sums the per-band values, under BOTH weights")
    func multiBandSummationIsExact() throws {
        // The property the whole multi-band API rests on: `make` writes one band per volume, so
        // the bands PARTITION the corpus and a unit's citing volumes in two bands are disjoint.
        // Under Volumes this is the difference between a correct total and the double-count that
        // folding class leaves within one band really does produce.
        let spans = coverage([("v1", 1900), ("v2", 1950), ("v3", 1965), ("v4", 1972), ("v5", 1985)])
        let a = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                          volumeIds: ["v1", "v2", "v3", "v4", "v5"])
        let b = AuthorityCollectionRecord(id: "lot:2", name: "Lot Two", lotFileNorm: "2",
                                          volumeIds: ["v2", "v4"])
        let index = try usage(volumes: ["v1", "v2", "v3", "v4", "v5"],
                              collections: [("lot:1", [0, 1, 2, 3, 4], [3, 9, 4, 11, 6]),
                                            ("lot:2", [1, 3], [5, 8])])
        let data = ArchivalCollectionsData.make(authority: [a, b], usage: index, coverage: spans)

        for weight in ArchivalWeight.allCases {
            // Expected totals accumulated from the FIVE single-band rankings, so the assertion is
            // not the merged method checked against itself.
            var expected: [String: Int] = [:]
            for band in ArchivalEraBand.all {
                for row in data.ranking(band: band, lens: .namedCollections, weight: weight,
                                        hidingUmbrella: true, limit: .max).rows {
                    expected[row.id, default: 0] += row.value
                }
            }
            let merged = data.ranking(bands: ArchivalEraBand.all, lens: .namedCollections,
                                      weight: weight, hidingUmbrella: true, limit: .max)
            #expect(Dictionary(uniqueKeysWithValues: merged.rows.map { ($0.id, $0.value) })
                    == expected, "\(weight.title) did not sum across the bands")
            #expect(merged.bandVolumeCount == 5, "every volume is counted once")
        }

        // Spelled out, so the arithmetic is visible rather than inferred: lot:1 cites all five
        // volumes and lot:2 cites two, in two DIFFERENT bands.
        let volumes = data.ranking(bands: ArchivalEraBand.all, lens: .namedCollections,
                                   weight: .volumes, hidingUmbrella: true, limit: .max)
        #expect(volumes.rows.first(where: { $0.id == "lot:1" })?.value == 5)
        #expect(volumes.rows.first(where: { $0.id == "lot:2" })?.value == 2)
        let documents = data.ranking(bands: ArchivalEraBand.all, lens: .namedCollections,
                                     weight: .documents, hidingUmbrella: true, limit: .max)
        #expect(documents.rows.first(where: { $0.id == "lot:1" })?.value == 33)
        #expect(documents.rows.first(where: { $0.id == "lot:2" })?.value == 13)
    }

    @Test("A duplicated band is not counted twice")
    func multiBandDeduplicates() throws {
        let spans = coverage([("v1", 1950)])
        let record = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                               volumeIds: ["v1"])
        let index = try usage(volumes: ["v1"], collections: [("lot:1", [0], [7])])
        let data = ArchivalCollectionsData.make(authority: [record], usage: index, coverage: spans)
        let band = ArchivalEraBand.all[1]
        let doubled = data.ranking(bands: [band, band], lens: .namedCollections,
                                   weight: .documents, hidingUmbrella: true)
        #expect(doubled.rows.map(\.value) == [7], "a repeated band doubled every figure")
        #expect(doubled.bandVolumeCount == 1)
        #expect(doubled.bandNoteCount == data.ranking(band: band, lens: .namedCollections,
                                                      weight: .documents,
                                                      hidingUmbrella: true).bandNoteCount)
    }

    @Test("Two records sharing a name survive the merge with distinct labels")
    func multiBandDisambiguatesAcrossBands() throws {
        // THE reason the merge lives inside the type. Each record tops a DIFFERENT band, so they
        // never collide in a single-band ranking and only meet once the bands are combined —
        // and Swift Charts draws two bars sharing a label as one.
        let spans = coverage([("v-early", 1950), ("v-late", 1972)])
        let early = AuthorityCollectionRecord(id: "txt:truman library|white house central files",
                                              name: "White House Central Files",
                                              repository: "Truman Library",
                                              volumeIds: ["v-early"])
        let late = AuthorityCollectionRecord(id: "txt:nixon library|white house central files",
                                             name: "White House Central Files",
                                             repository: "Nixon Library",
                                             volumeIds: ["v-late"])
        let data = ArchivalCollectionsData.make(authority: [early, late], usage: nil,
                                                coverage: spans)
        let merged = data.ranking(bands: ArchivalEraBand.all, lens: .namedCollections,
                                  weight: .volumes, hidingUmbrella: true, limit: .max)
        #expect(merged.rows.count == 2, "one of the two collections vanished in the merge")
        #expect(Set(merged.rows.map(\.label)).count == 2, """
            Both rows drew the same label. A chart would silently merge them into one bar, and \
            a reader would see one collection where the corpus has two.
            """)
        for row in merged.rows { #expect(row.name == "White House Central Files") }
    }

    @Test("The umbrella disclosure adds up across the merged bands")
    func multiBandUmbrellaValue() throws {
        let spans = coverage([("v1", 1950), ("v2", 1972)])
        let umbrella = AuthorityCollectionRecord(
            id: "txt:department of state|central file", name: "Central File",
            repository: "Department of State", volumeIds: ["v1", "v2"])
        let other = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                              volumeIds: ["v1"])
        let data = ArchivalCollectionsData.make(authority: [umbrella, other], usage: nil,
                                                coverage: spans)
        let hidden = data.ranking(bands: ArchivalEraBand.all, lens: .namedCollections,
                                  weight: .volumes, hidingUmbrella: true, limit: .max)
        #expect(hidden.hiddenUmbrellaValue == 2, "the withheld figure must cover every band shown")
        #expect(!hidden.rows.contains { $0.id == ArchivalCollectionsData.umbrellaCollectionId })
        let shown = data.ranking(bands: ArchivalEraBand.all, lens: .namedCollections,
                                 weight: .volumes, hidingUmbrella: false, limit: .max)
        #expect(shown.hiddenUmbrellaValue == nil)
        #expect(shown.rows.contains { $0.id == ArchivalCollectionsData.umbrellaCollectionId })
    }

    // MARK: - Guide-card parity (#835)

    @Test("The guide card's ranking is the instrument's ranking, over one real subseries")
    func guideCardMatchesTheInstrument() throws {
        // THE DRIFT GUARD. It is only meaningful because the two surfaces now reach the ranking
        // by DIFFERENT routes: the dashboard calls `ranking(bands:)` with the bands its year
        // range overlaps, the Collections mode calls `ranking(band:)`. Both are re-expressed
        // through one implementation, and this asserts that re-expression holds over the real
        // bundled manifest rather than a fixture.
        let manifest = try #require(Self.bundledManifest(), "manifest.json is not readable")
        let subseries = try #require(
            Dictionary(grouping: manifest, by: \.subseries)
                .filter { $0.value.count >= 4 }
                .max(by: { $0.value.count < $1.value.count })?.value,
            "no subseries with enough volumes to test")
        let ids = Set(subseries.map(\.volumeId))

        let coverage = ArchivalVolumeCoverage.map(from: manifest, limitedTo: ids)
        #expect(!coverage.isEmpty, "the scope resolved to no dated volumes")
        let data = ArchivalCollectionsData.make(
            authority: CollectionAuthorityStore.shared?.collections ?? [],
            usage: CollectionUsageIndexStore.shared, coverage: coverage)

        // The CARD's own rule, called — not a predicate restated in the test, which would pass
        // with the card pinned to one band.
        let bands = ArchivalEraBand.bands(overlapping: 1861, through: 1993)
        #expect(bands.count == ArchivalEraBand.all.count,
                "the default range must cover the whole axis, or the card hides eras silently")

        // Band by band, the card's route and the instrument's must agree exactly.
        for band in ArchivalEraBand.all {
            let instrument = data.ranking(band: band, lens: .namedCollections, weight: .documents,
                                          hidingUmbrella: true, limit: ArchivalCollectionsData.rowCap)
            let card = data.ranking(bands: [band], lens: .namedCollections, weight: .documents,
                                    hidingUmbrella: true, limit: ArchivalCollectionsData.rowCap)
            #expect(instrument.rows == card.rows, """
                \(band.title): the guide card and the Collections mode drew different rows for \
                one scope. They are supposed to be one derivation.
                """)
            #expect(instrument.shownShare(weight: .documents) == card.shownShare(weight: .documents))
        }

        // And the whole-range card is the union, with every label still unique.
        let whole = data.ranking(bands: bands, lens: .namedCollections, weight: .documents,
                                 hidingUmbrella: true, limit: .max)
        #expect(Set(whole.rows.map(\.label)).count == whole.rows.count, """
            Two rows share a label after merging the bands. A chart would draw them as one bar.
            """)
        #expect(whole.bandVolumeCount == coverage.count, """
            The merged denominator must be every dated volume in the scope; otherwise the card's \
            share sentence describes a population it did not rank.
            """)
    }

    @Test("The card's year range selects the bands it OVERLAPS")
    func cardBandSelection() {
        // Containment would drop the first band — 259 of 553 volumes — for any range starting
        // after 1861, which is most of them.
        #expect(ArchivalEraBand.bands(overlapping: 1861, through: 1993).count
                == ArchivalEraBand.all.count, "the default range must cover the whole axis")
        #expect(ArchivalEraBand.bands(overlapping: 1900, through: 1993).contains(
                    where: { $0.index == 0 }), """
            A range starting after 1861 must still include the 1861–1947 band it overlaps; \
            dropping it would silently discard 259 volumes.
            """)

        // A range inside one band selects exactly that band.
        let sixties = ArchivalEraBand.bands(overlapping: 1962, through: 1966)
        #expect(sixties.map(\.index) == [2])

        // A range spanning a boundary selects both.
        #expect(ArchivalEraBand.bands(overlapping: 1966, through: 1970).map(\.index) == [2, 3])

        // Outside the axis entirely: no bands, which the card reports as a range problem rather
        // than as a fact about the scope.
        #expect(ArchivalEraBand.bands(overlapping: 1994, through: 2020).isEmpty)
        #expect(ArchivalEraBand.bands(overlapping: 1700, through: 1800).isEmpty)

        // Reversed endpoints order themselves rather than selecting nothing.
        #expect(ArchivalEraBand.bands(overlapping: 1970, through: 1962).map(\.index) == [2, 3])
    }

    /// The shipped manifest, for the tests that must not run against a fixture.
    private static func bundledManifest() -> [VolumeManifestEntry]? {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/manifest.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode([VolumeManifestEntry].self, from: data)
    }

    @Test("The shipped manifest bands as the axis documents it")
    func shippedManifestBandDistribution() throws {
        // Pins the coverage builder against the real corpus. The distribution is documented on
        // `ArchivalEraBand.all`, so a builder change that silently re-dated volumes would show up
        // here rather than as a quietly different chart.
        let manifest = try #require(Self.bundledManifest())
        let coverage = ArchivalVolumeCoverage.map(from: manifest)
        var counts = [Int](repeating: 0, count: ArchivalEraBand.all.count)
        for span in coverage.values {
            counts[ArchivalEraBand.band(forMidpointYear: span.midpointYear).index] += 1
        }
        // The last band gained one when FRUS 1981–1988 vol. XVI (coverage 1981–1988, midpoint
        // 1985) joined the manifest at OH PR #460. Looked at before updating, as the message asks:
        // the manifest changed, the coverage builder did not. L176 changed the builder: a volume stands by the
        // years in its title (the owner's answer 793), which moved ten volumes between bands. Five of 1948's went
        // from the first band to the second and three others the opposite way, `frus1952-54Guat` from the third to
        // the second, and `frus1961-63v22` from the second to the third.
        #expect(counts == [259, 122, 64, 66, 42], """
            The band distribution moved. Either the manifest changed or the coverage builder \
            re-dated volumes; both need a look before this number is updated.
            """)
        #expect(coverage.count == 553, "every catalogued volume must carry a parseable span")
    }

    // MARK: - The shared coverage-map builder (#835)

    @Test("The shared coverage builder is the one definition of a scope")
    func coverageBuilderRules() throws {
        let entries = [
            manifestEntry("v1", earliest: "1950-01-01", latest: "1952-12-31"),
            manifestEntry("v2", earliest: "1970", latest: "1974"),
            manifestEntry("v3", earliest: "", latest: ""),          // no parseable year
            manifestEntry("v4", earliest: "1980", latest: "1976"),  // reversed endpoints
        ]
        let all = ArchivalVolumeCoverage.map(from: entries)
        #expect(Set(all.keys) == ["v1", "v2", "v4"], """
            A volume with no parseable year must be SKIPPED, not defaulted — an invented year \
            would place it in a band on no evidence.
            """)
        #expect(all["v1"]?.midpointYear == 1951)
        #expect(all["v4"]?.firstYear == 1976, "reversed endpoints must order themselves")

        #expect(ArchivalVolumeCoverage.map(from: entries, limitedTo: ["v2"]).keys.sorted() == ["v2"])
        #expect(ArchivalVolumeCoverage.map(from: entries, limitedTo: []).isEmpty, """
            An empty scope is an empty map, never the whole corpus — the difference between \
            "nothing selected" and "everything".
            """)
        #expect(ArchivalVolumeCoverage.map(from: entries, limitedTo: ["nope"]).isEmpty)
    }

    @Test("Volumes weight counts the authority's citing volumes, documents weight the index's")
    func weightsCountDifferentPopulations() throws {
        // `frontOnly` is named in a volume's front matter and never resolved from a document
        // note — the shipped state of 2,595 of the authority's 4,423 records.
        let spans = coverage([("v1", 1950), ("v2", 1951)])
        let deep = AuthorityCollectionRecord(id: "lot:deep", name: "Deep", lotFileNorm: "deep",
                                             volumeIds: ["v1"])
        let frontOnly = AuthorityCollectionRecord(id: "lot:front", name: "Front Matter Only",
                                                  lotFileNorm: "front", volumeIds: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [("lot:deep", [0], [500])])
        let data = ArchivalCollectionsData.make(authority: [deep, frontOnly], usage: index,
                                                coverage: spans)

        let byDocuments = data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                                       weight: .documents, hidingUmbrella: true)
        #expect(byDocuments.rows.map(\.id) == ["lot:deep"], """
            The front-matter-only record has no documents and must not appear under the document \
            weight as a zero. Got \(byDocuments.rows.map(\.id)).
            """)
        let byVolumes = data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                                     weight: .volumes, hidingUmbrella: true)
        #expect(byVolumes.rows.map(\.id) == ["lot:front", "lot:deep"], """
            Under the volume weight the front-matter record leads on 2 volumes to 1. Switching \
            the weight changes the membership as well as the order, which is what the info \
            copy claims.
            """)
    }

    // MARK: - The files in a group (row L176)

    /// The derivation as the page makes it, over the bundled files.
    private static func shippedData() throws -> ArchivalCollectionsData {
        let url = try #require(appBundledURL(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        return ArchivalCollectionsData.make(
            authority: try #require(CollectionAuthorityStore.shared).collections,
            usage: CollectionUsageIndexStore.shared, coverage: ArchivalVolumeCoverage.map(from: entries))
    }

    /// Under a bar of citations the lines still counted volumes, so `POL 27 VIET S`, which the 1961–1968 volumes' footnotes
    /// cite 481 times, read 16, and a file that only footnotes cite had no line at all (the owner's answer 834).
    @Test("A group's files count what its bar counts, and add up to it under every count but Volumes",
          arguments: ArchivalWeight.allCases)
    func filesCountWhatTheirBarCounts(weight: ArchivalWeight) throws {
        let data = try Self.shippedData()
        var groups = 0
        for band in ArchivalEraBand.all {
            for row in data.ranking(band: band, lens: .centralFileClasses, weight: weight, hidingUmbrella: false,
                                    limit: .max).rows where row.isFamily {
                groups += 1
                let values = row.leaves.map { $0.value(weight: weight) }
                #expect(values.allSatisfy { $0 > 0 }, "\(band.title), \(row.id): a file with nothing to count has a line")
                #expect(values == values.sorted(by: >), "\(band.title), \(row.id): the largest is not first")
                if weight == .volumes {
                    #expect(values.allSatisfy { $0 <= row.value } && values.reduce(0, +) >= row.value, "\(band.title), \(row.id)")
                } else {
                    #expect(values.reduce(0, +) == row.value, "\(band.title), \(row.id): \(values) under a bar of \(row.value)")
                }
            }
        }
        #expect(groups > 20, "only \(groups) groups to read")
        guard weight == .unprintedPointers else { return }
        let row = try #require(data.ranking(band: ArchivalEraBand.all[2], lens: .centralFileClasses, weight: weight,
                                            hidingUmbrella: false).rows.first { $0.id == "POL 27" })
        let south = try #require(row.leaves.first { $0.key == "POL 27 VIET S" })
        #expect(south.pointers > south.volumes * 10, "\(south.pointers) citations in \(south.volumes) volumes")
        #expect(row.leaves.contains { $0.documents == 0 }, "no file that only footnotes cite has a line")
    }

    /// The line that sends a reader to the other kind compared collections with classes, and counted the Central Files as a
    /// collection. Nearly every note that names them gives a file number too, so it said of 1961–1968 that far more notes
    /// name a collection (the owner's answer 834).
    @Test("The Central Files don't count as a collection when the two kinds are compared")
    func reachLeavesTheCentralFilesOut() throws {
        let data = try Self.shippedData()
        // For each era: whether more than twice as many notes name a class, and whether more than twice as many name a
        // collection.
        let far = ArchivalEraBand.all.map { band in
            let collections = data.reach(band: band, lens: .namedCollections)
            let classes = data.reach(band: band, lens: .centralFileClasses)
            return [classes > collections * 2, collections > classes * 2]
        }
        #expect(far == [[true, false], [true, false], [false, false], [false, true], [false, true]], "\(far)")
        let umbrella = data.ranking(band: ArchivalEraBand.all[2], lens: .namedCollections, weight: .documents,
                                    hidingUmbrella: true).hiddenUmbrellaValue ?? 0
        let ranked = data.ranking(band: ArchivalEraBand.all[2], lens: .namedCollections, weight: .documents,
                                  hidingUmbrella: true, limit: .max).rows
        let named = ranked.reduce(0) { $0 + $1.value }
        #expect(data.reach(band: ArchivalEraBand.all[2], lens: .namedCollections) < named, "the years' records are counted")
        #expect(umbrella > 1_000, "the fixture's umbrella has gone")
    }

    /// The screen gave the reason in every era: over the 43 documents of 1969–1976, whose longest bar is 7,398, it said that
    /// the Central Files' bar would flatten the scale (the owner's answer 834).
    @Test("The hidden Central Files would flatten the scale in one era, counted in documents, and nowhere else")
    func umbrellaFlattensOneEra() throws {
        let data = try Self.shippedData()
        var flattened: [String] = []
        var hidden = 0
        for weight in ArchivalWeight.allCases {
            for band in ArchivalEraBand.all {
                let ranking = data.ranking(band: band, lens: .namedCollections, weight: weight, hidingUmbrella: true)
                if ranking.hiddenUmbrellaValue != nil { hidden += 1 }
                if ranking.hiddenUmbrellaFlattensScale { flattened.append("\(band.title), \(weight.title)") }
            }
        }
        #expect(flattened == ["1948–1960, Documents"])
        #expect(hidden == 6, "hidden in \(hidden) rankings: three eras by documents and three by volumes")
    }

    // MARK: - The umbrella filter

    @Test("Hiding the umbrella reports what it hid, per band, and shows it again when off")
    func umbrellaDisclosureIsPerBand() throws {
        let spans = coverage([("v1", 1950), ("v2", 1970)])
        let umbrella = AuthorityCollectionRecord(
            id: ArchivalCollectionsData.umbrellaCollectionId, name: "Central Files",
            repository: "Department of State", volumeIds: ["v1"])
        let other = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                              volumeIds: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [
            (ArchivalCollectionsData.umbrellaCollectionId, [0], [12_060]),
            ("lot:1", [0, 1], [3, 5]),
        ])
        let data = ArchivalCollectionsData.make(authority: [umbrella, other], usage: index,
                                                coverage: spans)

        let hidden = data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                                  weight: .documents, hidingUmbrella: true)
        #expect(hidden.rows.map(\.id) == ["lot:1"])
        #expect(hidden.hiddenUmbrellaValue == 12_060)

        // The umbrella contributes nothing to the 1969–1976 band, so there is nothing to
        // disclose there. A fixed "157 volumes hidden" sentence would be wrong in three of the
        // five shipped bands.
        let laterBand = data.ranking(band: ArchivalEraBand.all[3], lens: .namedCollections,
                                     weight: .documents, hidingUmbrella: true)
        #expect(laterBand.hiddenUmbrellaValue == nil)

        let shown = data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                                 weight: .documents, hidingUmbrella: false)
        #expect(shown.rows.first?.id == ArchivalCollectionsData.umbrellaCollectionId)
        #expect(shown.hiddenUmbrellaValue == nil)
    }

    @Test("The class lens ignores the umbrella filter, because a class has no umbrella")
    func classLensHasNoUmbrella() throws {
        let spans = coverage([("v1", 1930)])
        let index = try usage(volumes: ["v1"], collections: [],
                              classes: [("793.94", [0], [4_956])])
        let data = ArchivalCollectionsData.make(authority: [], usage: index, coverage: spans)
        let ranking = data.ranking(band: ArchivalEraBand.all[0], lens: .centralFileClasses,
                                   weight: .documents, hidingUmbrella: true)
        #expect(ranking.rows.map(\.id) == ["793.94"])
        #expect(ranking.hiddenUmbrellaValue == nil)
        #expect(ranking.rows.first?.category == .stateDepartment, """
            A central-file class is a heading inside the State Department's own filing system. \
            Colouring the whole lens "other" would say the opposite.
            """)
    }

    @Test("The class lens counts citing volumes under the volume weight, not documents again")
    func classLensVolumeWeightCountsVolumes() throws {
        // The class lens is the one place both weights come from the same artifact, so the
        // volume count is derived from the number of stored (class, volume) pairs. Reading the
        // document counts there instead would make the two weights identical and the segmented
        // control a no-op — silently, since the order would rarely change.
        let spans = coverage([("v1", 1930), ("v2", 1935)])
        let index = try usage(volumes: ["v1", "v2"], collections: [],
                              classes: [("793.94", [0, 1], [4_000, 956]),
                                        ("740.0011", [0], [3_985])])
        let data = ArchivalCollectionsData.make(authority: [], usage: index, coverage: spans)

        let byDocuments = data.ranking(band: ArchivalEraBand.all[0], lens: .centralFileClasses,
                                       weight: .documents, hidingUmbrella: false)
        #expect(byDocuments.rows.map(\.id) == ["793.94", "740.0011"])
        #expect(byDocuments.rows.map(\.value) == [4_956, 3_985])

        let byVolumes = data.ranking(band: ArchivalEraBand.all[0], lens: .centralFileClasses,
                                     weight: .volumes, hidingUmbrella: false)
        #expect(byVolumes.rows.map(\.value) == [2, 1], """
            The volume weight returned \(byVolumes.rows.map(\.value)). 793.94 is cited by two \
            volumes and 740.0011 by one, whatever their document counts are.
            """)
    }

    // MARK: - Label disambiguation

    @Test("Two collections sharing a name get distinct labels, or Charts merges their bars")
    func duplicateNamesAreDisambiguated() throws {
        let spans = coverage([("v1", 1980)])
        let ford = AuthorityCollectionRecord(id: "txt:ford library|national security council",
                                             name: "National Security Council",
                                             repository: "Ford Library", volumeIds: ["v1"])
        let nara = AuthorityCollectionRecord(id: "txt:national archives|national security council",
                                             name: "National Security Council",
                                             repository: "National Archives", volumeIds: ["v1"])
        let index = try usage(volumes: ["v1"], collections: [
            (ford.id, [0], [388]), (nara.id, [0], [255]),
        ])
        let data = ArchivalCollectionsData.make(authority: [ford, nara], usage: index,
                                                coverage: spans)
        let rows = data.ranking(band: ArchivalEraBand.all[4], lens: .namedCollections,
                                weight: .documents, hidingUmbrella: true).rows
        #expect(rows.count == 2)
        #expect(Set(rows.map(\.label)).count == 2, """
            Both bars are labelled \(rows.map(\.label)). A Swift Charts categorical axis keys on \
            the label string, so two bars sharing one are drawn as a single bar carrying the sum \
            — 643 documents attributed to whichever record the reader assumes.
            """)
        // The underlying name survives for detail copy; only the axis label is decorated.
        #expect(rows.allSatisfy { $0.name == "National Security Council" })
        #expect(rows.allSatisfy { $0.label.contains("National Security Council") })
    }

    /// The owner's answer 1071. The bar's color still comes from the keyword the authority is built on.
    @Test("A repeated name gains its repository's name, where two of them had the authority's keyword")
    func aRepeatedNameGainsTheRepositorysName() throws {
        let spans = coverage([("v1", 1970)])
        let holders = [("Nixon", "Nixon Library"), ("Naval Historical", "Naval Historical Center"), ("Ford Library", "Ford Library")]
        let records = holders.map { keyword, _ in
            AuthorityCollectionRecord(id: "txt:\(keyword.lowercased())|nsc institutional file", name: "NSC Institutional Files",
                                      repository: keyword, volumeIds: ["v1"])
        }
        let index = try usage(volumes: ["v1"], collections: [(records[0].id, [0], [30]), (records[1].id, [0], [20]), (records[2].id, [0], [10])])
        let rows = ArchivalCollectionsData.make(authority: records, usage: index, coverage: spans)
            .ranking(band: ArchivalEraBand.all[3], lens: .namedCollections, weight: .documents, hidingUmbrella: true).rows
        #expect(rows.map(\.label) == holders.map { "NSC Institutional Files · \($0.1)" })
        #expect(rows.map(\.category) == [.presidentialLibrary, .otherInstitution, .presidentialLibrary])
    }

    @Test("A unique name is left alone")
    func uniqueNamesAreNotDecorated() throws {
        let spans = coverage([("v1", 1950)])
        let record = AuthorityCollectionRecord(id: "txt:eisenhower library|whitman file",
                                               name: "Whitman File",
                                               repository: "Eisenhower Library",
                                               volumeIds: ["v1"])
        let index = try usage(volumes: ["v1"], collections: [(record.id, [0], [1_643])])
        let data = ArchivalCollectionsData.make(authority: [record], usage: index,
                                                coverage: spans)
        let rows = data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                                weight: .documents, hidingUmbrella: true).rows
        #expect(rows.first?.label == "Whitman File")
    }

    // MARK: - Degraded artifacts

    @Test("A missing usage index disables the document weight rather than reporting zeroes")
    func missingUsageIndexIsDisclosed() {
        let spans = ["v1": ArchivalVolumeCoverage(firstYear: 1950, lastYear: 1950)]
        let record = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                               volumeIds: ["v1"])
        let data = ArchivalCollectionsData.make(authority: [record], usage: nil, coverage: spans)
        #expect(!data.supportsDocumentWeight)
        #expect(data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                             weight: .documents, hidingUmbrella: true).rows.isEmpty)
        #expect(data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections,
                             weight: .volumes, hidingUmbrella: true).rows.count == 1, """
            The volume weight comes from the authority and must keep working when the usage \
            index is absent — otherwise a failed decode blanks the whole mode.
            """)
    }

    @Test("Removing the lifecycle card left the Volumes weight's only writer standing (#832c)")
    func volumeWeightSurvivesTheLifecycleRemoval() throws {
        // The loop that used to build the lifecycle spans also fills `collectionVolumes`, which
        // is the SOLE source of the named-collection lens's Volumes weight. Deleting the loop
        // with the card would not have failed a build or thrown — the ranking would simply have
        // gone empty under that weight, in a mode whose other weight needs a bundled artifact
        // this test deliberately withholds. Both bands are asserted because the per-band
        // bookkeeping is what the removed span code was interleaved with.
        let coverage = [
            "v-early": ArchivalVolumeCoverage(firstYear: 1950, lastYear: 1952),
            "v-late": ArchivalVolumeCoverage(firstYear: 1969, lastYear: 1976),
        ]
        let record = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                               volumeIds: ["v-early", "v-late"])
        let data = ArchivalCollectionsData.make(authority: [record], usage: nil,
                                                coverage: coverage)
        for band in ArchivalEraBand.all {
            let rows = data.ranking(band: band, lens: .namedCollections, weight: .volumes,
                                    hidingUmbrella: true).rows
            let expected = coverage.values
                .filter { ArchivalEraBand.band(forMidpointYear: $0.midpointYear).index == band.index }
                .count
            #expect(rows.first?.value ?? 0 == expected, """
                Band \(band.title) counts \(rows.first?.value ?? 0) volumes, not \(expected). \
                `collectionVolumes` has no other writer, so an empty Volumes weight here means \
                the authority loop was removed along with the span bookkeeping it carried.
                """)
        }
    }

    #if !SWIFT_PACKAGE // the copy it reads is the views' and the theme's, the app's
    // MARK: - The central files are three filing systems (#1543)

    /// Five Archival Analytics strings called the Department's central files one filing system:
    /// a class was "a subject heading inside one filing system — 763.72 …, POL 27 VIET S …",
    /// which names a decimal file number and a Subject-Numeric designation as one system's. Each
    /// string is read by its own key, from the key to the `")` that closes its call, so a phrase
    /// in a neighbouring string or a comment cannot satisfy or fail it; `seen` keeps a renamed key
    /// from passing as a clean scan.
    @Test("The Archival Analytics copy names three central filing systems, not one")
    func centralFilesCopyNamesThreeSystems() throws {
        let sites: [(file: String, key: String, has: [String], lacks: [String])] = [
            ("Theme/FRUSTheme.swift", "archival.info.units.detail.v3",
             ["inside one of the State Department’s central filing systems",
              "763.72 in the decimal file for World War I",
              "POL 27 VIET S in the Subject-Numeric File for the war in South Vietnam"],
             ["inside one filing system"]),
            ("Analytics/ArchivalNetworkView.swift", "archival.network.class.caption.v2",
             ["a subject heading inside one of the State Department’s central filing systems, not a collection"],
             ["State Department’s filing system"]),
            // Row L139 (#2229): the caption has a singular, so it is read at one and at many. The kit's since row L176.
            ("../FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift", "archival.library.collections.apart.central.one",
             ["note that cites the central files, which are filing systems, not collections"], ["a filing system"]),
            ("../FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift", "archival.library.collections.apart.central.many",
             ["notes that cite the central files, which are filing systems, not collections"], ["a filing system"]),
            ("Theme/FRUSTheme.swift", "archival.info.library.detail.v2",
             ["notes citing the central files — the decimal file, the Subject-Numeric File and the Central Foreign Policy File — cite a filing system rather than a collection"],
             ["notes citing the central files are a filing system"]),
            ("Theme/FRUSTheme.swift", "archival.info.umbrella.detail.v4",
             ["Central Files cited with their years are always ranked.",
              "Those of 1964–66, 1967–69, and 1970–73 are the Subject-Numeric File’s blocks of years",
              "Your Library counts the same citations under the Subject-Numeric File instead of listing them as collections."],
             []),
        ]
        var seen = 0
        for site in sites {
            let source = try Self.source(site.file)
            guard let keyRange = source.range(of: "\"\(site.key)\"") else {
                Issue.record("key \(site.key) is not in \(site.file)"); continue
            }
            guard let start = source.range(of: "defaultValue:", range: keyRange.upperBound..<source.endIndex),
                  let end = source.range(of: "\")", range: start.upperBound..<source.endIndex) else {
                Issue.record("no defaultValue after \(site.key)"); continue
            }
            let payload = String(source[start.upperBound..<end.lowerBound])
            seen += 1
            for phrase in site.has where !payload.contains(phrase) {
                Issue.record("\(site.key) lacks “\(phrase)”: \(payload)")
            }
            for phrase in site.lacks where payload.contains(phrase) {
                Issue.record("\(site.key) still says “\(phrase)”")
            }
            // The keys it replaced are gone, so no call site can still draw an old sentence: the
            // key with no version, and every version below this one (one of the six is at `.v3`, and one at `.v4`
            // since index version 81). The library's caption took a new stem in row L176, which starts with no version:
            // the old stem is looked for after the loop.
            if site.key.hasPrefix("archival.library.collections.apart.") { continue }
            let version = site.key.firstMatch(of: /\.v(\d+)/).flatMap { Int($0.1) } ?? 1
            #expect(version >= 2, "\(site.key) names no version")
            let unversioned = site.key.replacing(/\.v\d+/, with: "")
            let replaced = [unversioned] + (2..<max(version, 2)).map { site.key.replacing(/\.v\d+/, with: ".v\($0)") }
            for old in replaced {
                #expect(!source.contains("\"\(old)\""), "\(site.file) still declares \(old)")
            }
        }
        #expect(seen == sites.count, "only \(seen) of \(sites.count) strings were found")
        for file in ["Analytics/ArchivalAnalyticsView.swift", "../FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift"] {
            #expect(try !Self.source(file).contains("\"archival.library.collections.caption"),
                    "\(file) still declares the library's caption by its old key")
        }
    }
    #endif

    // MARK: - One class grain (#826 / R-4)

    /// One app source file, for the drift guards that cannot reach the code they protect.
    private static func source(_ relative: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/\(relative)")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// A usage index over a synthetic corpus, built through the decoder because the type is
    /// decode-only by design.
    private static func usage(volumes: [String], noteCounts: [Int], classKeys: [String],
                              rows: [(key: Int, volumes: [Int], counts: [Int])])
        throws -> CollectionUsageIndex {
        let rowJSON = rows.map { "{\"k\":\($0.key),\"v\":\($0.volumes),\"n\":\($0.counts)}" }
            .joined(separator: ",")
        // Swift already quotes String elements when it describes an array, so the vocabularies
        // are interpolated bare — wrapping them again yields keys containing literal quote
        // characters, which decode cleanly and then match nothing.
        let json = """
        {"categories":[],"classKeys":\(classKeys),
         "classes":[\(rowJSON)],"collectionIds":[],"collections":[],
         "coverage":{"authorityCollectionCount":0,"authorityCollectionsReached":0,
           "noteCount":\(noteCounts.reduce(0,+)),"notesInACollection":0,
           "notesWithAClassKey":\(noteCounts.reduce(0,+)),
           "volumesScanned":\(volumes.count),"volumesWithNotes":\(volumes.count)},
         "generated":"2026-08-10","schemaVersion":1,"volumeCategories":[],
         "volumeNoteCounts":\(noteCounts),"volumes":\(volumes)}
        """
        return try JSONDecoder().decode(CollectionUsageIndex.self, from: Data(json.utf8))
    }

    @Test("Two designators in one family are one citing volume, not two")
    func foldingDoesNotDoubleCountVolumes() throws {
        // THE hazard of folding a per-(key, volume) tally: documents ADD across leaves, volumes
        // do not. One volume citing POL 27 VIET S and POL 27 ARAB-ISR is one citing volume of
        // POL 27. Summing the leaf volume counts would report two, and the error is invisible —
        // a plausible number, slightly too large, on every folded row.
        let index = try Self.usage(
            volumes: ["v1"], noteCounts: [40],
            classKeys: ["POL 27 ARAB-ISR", "POL 27 VIET S"],
            rows: [(key: 0, volumes: [0], counts: [7]), (key: 1, volumes: [0], counts: [11])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["v1": ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968)])
        let band = ArchivalEraBand.all[2]

        let byDocuments = data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                                       hidingUmbrella: false).rows
        #expect(byDocuments.count == 1, "the two leaves must rank as one family row")
        #expect(byDocuments.first?.id == "POL 27")
        #expect(byDocuments.first?.value == 18, "documents add across the leaves: 7 + 11")

        let byVolumes = data.ranking(band: band, lens: .centralFileClasses, weight: .volumes,
                                     hidingUmbrella: false).rows
        #expect(byVolumes.first?.value == 1, """
            The family reports \(byVolumes.first?.value ?? -1) citing volumes from a single \
            volume. Volume counts must be a set union across the folded leaves, never a sum.
            """)
    }

    @Test("A folded row keeps its leaves; a decimal file number is not a family")
    func leavesSurviveTheFold() throws {
        let index = try Self.usage(
            volumes: ["v1"], noteCounts: [40],
            classKeys: ["763.72", "POL 27 ARAB-ISR", "POL 27 VIET S"],
            rows: [(key: 0, volumes: [0], counts: [30]),
                   (key: 1, volumes: [0], counts: [7]),
                   (key: 2, volumes: [0], counts: [11])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["v1": ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968)])
        let rows = data.ranking(band: ArchivalEraBand.all[2], lens: .centralFileClasses,
                                weight: .documents, hidingUmbrella: false).rows

        let decimal = try #require(rows.first { $0.id == "763.72" })
        #expect(!decimal.isFamily, """
            A decimal file number is already the unit a pull slip names. Folding it, or drawing \
            it with an expander that reveals only itself, would invent a hierarchy the filing \
            system does not have.
            """)

        let family = try #require(rows.first { $0.id == "POL 27" })
        #expect(family.isFamily)
        // Heaviest leaf first — the reader's next question after "which family" is "which one".
        #expect(family.leaves.map(\.key) == ["POL 27 VIET S", "POL 27 ARAB-ISR"])
        #expect(family.leaves.map(\.documents) == [11, 7])
        #expect(family.leaves.reduce(0) { $0 + $1.documents } == family.value,
                "a family's leaves must account for exactly the row's own value")
        // Each leaf also carries its own citing-volume count, so an expansion read under the
        // volumes weight adds up to the bar above it instead of to a document total.
        #expect(family.leaves.allSatisfy { $0.volumes == 1 })
        #expect(family.leaves.map { $0.value(weight: .volumes) } == [1, 1])
    }

    @Test("Every class row is a fold fixed point, so the two surfaces cannot disagree on a family")
    func classRowsAreFoldedToOneGrain() throws {
        // The two surfaces disagreeing about what `POL 27` means would be worse than either
        // grain alone. They cannot share a call site — the Network folds inside its own
        // co-citation accumulation — so the claim pinned here is the observable one: nothing
        // the ranking draws is a key that the shared rule would fold further. A raw leaf on the
        // chart fails this; so does folding with any rule but `subjectNumericGroup`.
        let data = try #require(Self.shipped)
        var families = 0
        var checked = 0
        for band in ArchivalEraBand.all {
            for weight in ArchivalWeight.allCases {
                let rows = data.ranking(band: band, lens: .centralFileClasses, weight: weight,
                                        hidingUmbrella: false, limit: 200).rows
                for row in rows {
                    let folded = CollectionKeying.subjectNumericGroup(row.id) ?? row.id
                    #expect(folded == row.id, """
                        The ranking drew \(row.id), which the shared fold reduces to \(folded). \
                        A row at leaf grain means the Collections lens is ranking something the \
                        co-citation network would call part of a larger family.
                        """)
                    if row.isFamily { families += 1 }
                    checked += 1
                }
            }
        }
        #expect(checked > 100, "the sweep covered \(checked) rows, which is too few to mean much")
        #expect(families > 0, """
            No drawn row folds anything, so this sweep would pass just as well against the \
            unfolded ranking it exists to rule out.
            """)
    }

    @Test("The shared fold is what both archival surfaces call")
    func bothSurfacesCallTheSharedFold() throws {
        // A source scan because the Network's fold is buried in its own accumulation and cannot
        // be reached from here. It is the drift guard: a second, local fold in either file is
        // how the two grains would part company again.
        for relative in ["../FRUSCoreKit/Analytics/Archival/ArchivalCollectionsData.swift",
                         "../FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift"] {
            let source = try Self.source(relative)
            #expect(source.contains("CollectionKeying.subjectNumericGroup("),
                    "\(relative) no longer routes through the shared fold")
        }
    }

    // MARK: - Opening a row, and every row (#825)

    @Test("A row id resolves to its authority record, and an unknown id opens nothing")
    func rowsResolveToRecordsOrToNothing() {
        let record = AuthorityCollectionRecord(id: "lot:1", name: "Lot One", lotFileNorm: "1",
                                               volumeIds: ["v1"])
        let data = ArchivalCollectionsData.make(
            authority: [record], usage: nil,
            coverage: ["v1": ArchivalVolumeCoverage(firstYear: 1950, lastYear: 1952)])
        #expect(data.record(forId: "lot:1")?.name == "Lot One")
        // The documents table is keyed by the USAGE INDEX, which can name an id the authority
        // does not carry. Such a row draws (the ranking falls back to the raw id for its label)
        // and must simply not open — a navigation target invented for it would be a worse dead
        // end than the one #825 is closing.
        #expect(data.record(forId: "lot:not-in-authority") == nil)
    }

    @Test("The row cap is a display decision the uncapped table can lift")
    func rankingCanBeUncapped() throws {
        // 20 classes in one band, against a cap of 12. The "Show all N units" table asks for the
        // same ranking with the cap lifted, so the two must agree on everything except length —
        // if the cap were baked into the derivation instead, the full list could not exist.
        let keys = (1...20).map { "76\($0).00" }
        let index = try Self.usage(
            volumes: ["v1"], noteCounts: [500], classKeys: keys.sorted(),
            rows: keys.sorted().enumerated().map {
                (key: $0.offset, volumes: [0], counts: [100 - $0.offset])
            })
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["v1": ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968)])
        let band = ArchivalEraBand.all[2]

        let capped = data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                                  hidingUmbrella: false)
        #expect(capped.rows.count == ArchivalCollectionsData.rowCap)
        #expect(capped.unitsReached == 20, "the caption counts every unit, not the drawn ones")

        let all = data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                               hidingUmbrella: false, limit: .max)
        #expect(all.rows.count == 20)
        #expect(all.unitsReached == 20)
        #expect(Array(all.rows.prefix(ArchivalCollectionsData.rowCap)).map(\.id)
                    == capped.rows.map(\.id), """
            The uncapped list must open with exactly the rows the chart drew, in the same order. \
            A reader who taps "show all" and finds a different top twelve has been shown two \
            different rankings of one era.
            """)
    }

    // MARK: - The denominators (#826 / R-5)

    @Test("A band's note total is read from the artifact, and the share is withheld when it would lie")
    func denominatorsComeFromTheArtifact() throws {
        let index = try Self.usage(
            volumes: ["v1", "v2"], noteCounts: [40, 60],
            classKeys: ["763.72"],
            rows: [(key: 0, volumes: [0, 1], counts: [10, 15])])
        let coverage = ["v1": ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968),
                        "v2": ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968)]
        let data = ArchivalCollectionsData.make(authority: [], usage: index, coverage: coverage)
        let band = ArchivalEraBand.all[2]

        #expect(data.noteCount(band: band) == 100, "40 + 60, from volumeNoteCounts")
        let documents = data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                                     hidingUmbrella: false)
        #expect(documents.bandNoteCount == 100)
        #expect(documents.shownValue == 25)
        #expect(documents.shownShare(weight: .documents) == 0.25)

        let volumes = data.ranking(band: band, lens: .centralFileClasses, weight: .volumes,
                                   hidingUmbrella: false)
        #expect(volumes.shownShare(weight: .volumes) == nil, """
            Under the volumes weight the numerator counts volumes and the denominator counts \
            source notes. No share is better than a ratio of two different things.
            """)
    }

    @Test("A missing usage index states no denominator rather than zero")
    func denominatorIsAbsentWithoutTheArtifact() {
        let data = ArchivalCollectionsData.make(
            authority: [], usage: nil,
            coverage: ["v1": ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968)])
        #expect(data.noteCount(band: ArchivalEraBand.all[2]) == nil)
    }

    // MARK: - Volume scoping (#827)

    @Test("A scope is a filter on the coverage map, so every figure narrows together")
    func scopingNarrowsEveryFigure() throws {
        // The derivation is a pure function of (authority, usage, coverage), so scoping is a
        // filter on ONE input. That is what makes the ranking, the denominator, the band volume
        // count and the units-reached caption move together — none of them can be scoped
        // separately, and so none of them can be left describing the wider population.
        let index = try Self.usage(
            volumes: ["v-in", "v-out"], noteCounts: [100, 900],
            classKeys: ["763.72", "764.00"],
            rows: [(key: 0, volumes: [0, 1], counts: [10, 90]),
                   (key: 1, volumes: [1], counts: [200])])
        let span = ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968)
        let band = ArchivalEraBand.all[2]

        let whole = ArchivalCollectionsData.make(
            authority: [], usage: index, coverage: ["v-in": span, "v-out": span])
        let scoped = ArchivalCollectionsData.make(
            authority: [], usage: index, coverage: ["v-in": span])

        #expect(whole.noteCount(band: band) == 1_000)
        #expect(scoped.noteCount(band: band) == 100, """
            The denominator must be the SCOPE's notes. Leaving it corpus-wide would put a \
            scoped numerator over a series-wide denominator — a share of the wrong thing, and \
            wrong in the direction that flatters the scope.
            """)

        let wholeRanking = whole.ranking(band: band, lens: .centralFileClasses,
                                         weight: .documents, hidingUmbrella: false)
        let scopedRanking = scoped.ranking(band: band, lens: .centralFileClasses,
                                           weight: .documents, hidingUmbrella: false)
        #expect(wholeRanking.bandVolumeCount == 2)
        #expect(scopedRanking.bandVolumeCount == 1, "the caption counts the scope's volumes")
        #expect(wholeRanking.unitsReached == 2)
        #expect(scopedRanking.unitsReached == 1, """
            `764.00` exists only in the excluded volume, so a scoped ranking must not reach it — \
            and the "draw on N units" caption must not count it.
            """)
        #expect(scopedRanking.rows.first?.value == 10, "only the in-scope volume's documents")
        #expect(scopedRanking.shownShare(weight: .documents) == 0.1)
    }

    @Test("An empty scope yields an empty derivation rather than the whole corpus")
    func emptyScopeIsNotWholeCorpus() throws {
        // The failure mode worth ruling out: a scope that resolves to no volumes silently
        // falling back to everything, so the reader sees the series while the chip claims a
        // narrow set.
        let index = try Self.usage(
            volumes: ["v1"], noteCounts: [100], classKeys: ["763.72"],
            rows: [(key: 0, volumes: [0], counts: [10])])
        let data = ArchivalCollectionsData.make(authority: [], usage: index, coverage: [:])
        let band = ArchivalEraBand.all[2]
        #expect(data.noteCount(band: band) == nil)
        #expect(data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                             hidingUmbrella: false).rows.isEmpty)
    }

    // MARK: - The shipped artifacts

    /// The derivation over what actually ships, built once for the whole suite.
    ///
    /// The manifest is decoded here rather than read off a `ManifestStore` because that type is
    /// `@MainActor` and this needs to be a plain static.
    private static let shipped: ArchivalCollectionsData? = {
        guard let authority = CollectionAuthorityStore.shared?.collections,
              let url = appBundledURL(forResource: "manifest", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([VolumeManifestEntry].self, from: data)
        else { return nil }
        // The page's own map, which counts a volume by the years in its title (L176). This read the documents' dates itself
        // until then, so its eras were no longer the page's.
        let coverage = ArchivalVolumeCoverage.map(from: entries)
        return ArchivalCollectionsData.make(authority: authority,
                                            usage: CollectionUsageIndexStore.shared,
                                            coverage: coverage)
    }()

    @Test("The default view's denominator is the measured one, end to end")
    func shippedDenominatorReproduces() throws {
        // The mode opens here: 1948–1960, named collections, documents, umbrella hidden. The
        // whole point of R-5 is that this view draws twelve bars accounting for 9.8% of the
        // band's sourced documents, so the number is pinned against the shipped artifacts rather
        // than trusted — it travels through manifest coverage, band attribution, the usage
        // index and the umbrella filter, and a regression in any of them moves it.
        let data = try #require(Self.shipped)
        let band = ArchivalEraBand.all[1]
        // 59,973 → 59,974 at corpus `deb6a04f8` (2026-10-09): `frus1945Berlinv02`, whose dates
        // reach 1960, has one more source note, since its `d710a-83` no longer sits inside
        // another document.
        // 59,974 → 60,019 at corpus `99d851c79` (2026-10-10): the 45 source notes paired with a
        // document among `frus1952-54v09p1`'s restored Documents 900–946 (857 → 902 there).
        // 60,019 → 60,124 at index version 81: the editorial notes that print a source note of their own, which version 76
        // began to read (109 of the series' 138 fall in this band), less four documents of 1948 whose only note is a
        // mark of the book's own (the owner's answer 795).
        // 60,124 → 59,736 when a volume came to count under the years in its title (L176, the owner's answer 793): 122
        // volumes where 120 did.
        #expect(data.noteCount(band: band) == 59_736, """
            The 1948–1960 band's source-note total is \(data.noteCount(band: band) ?? -1), not \
            59,736. That sum comes straight from volumeNoteCounts and the band attribution.
            """)
        let ranking = data.ranking(band: band, lens: .namedCollections, weight: .documents,
                                   hidingUmbrella: true)
        let share = try #require(ranking.shownShare(weight: .documents))
        #expect(abs(share - 0.098) < 0.005, """
            The opening view's twelve rows cover \(share.formatted(.percent)) of the band, not \
            ~9.8%.
            """)
        // With the umbrella shown the same twelve rows cover 29.2%: the share is a function of
        // the chip, so it must be recomputed with it rather than cached per band.
        let shown = data.ranking(band: band, lens: .namedCollections, weight: .documents,
                                 hidingUmbrella: false)
        let shownShare = try #require(shown.shownShare(weight: .documents))
        #expect(shownShare > share * 2)
    }

    /// The pointer weight is a **swap**, not a third column, and this is the assertion that says so:
    /// it must rank a materially different set of collections, not the same ones reordered. The
    /// issue measured 1,014 usage collections dropping out and 181 pointer-only units appearing;
    /// the exact figures move with the artifacts, so this pins the direction rather than a number.
    @Test("The pointer weight replaces the row set rather than reordering it")
    func pointerWeightReplacesTheRowSet() throws {
        let data = try #require(Self.shipped)
        #expect(data.supportsPointerWeight, "the bundled external-citation index did not load")

        var documentIds: Set<String> = []
        var pointerIds: Set<String> = []
        for band in ArchivalEraBand.all {
            documentIds.formUnion(data.ranking(band: band, lens: .namedCollections,
                                               weight: .documents, hidingUmbrella: false,
                                               limit: .max).rows.map(\.id))
            pointerIds.formUnion(data.ranking(band: band, lens: .namedCollections,
                                              weight: .unprintedPointers, hidingUmbrella: false,
                                              limit: .max).rows.map(\.id))
        }
        #expect(!pointerIds.isEmpty, "no collection is pointed at — the pointer table is empty")
        #expect(!pointerIds.subtracting(documentIds).isEmpty, """
            Every pointed-at collection also supplied a printed document. The whole point of this \
            weight is that some collections are only ever pointed AT, so this suggests the pointer \
            table is being filled from the usage index rather than the citation index.
            """)
        #expect(!documentIds.subtracting(pointerIds).isEmpty)
    }

    /// Decision 191 (the artifact built for index version 76): the class lens's pointer weight ranks a
    /// subject-numeric file at its category and number, the grain the documents and volumes weights
    /// rank it at (owner decision D-3). Ranked raw, `POL 27 VIET S` stood beside `POL 27`, a second
    /// grain in one chart, with neither the group's gloss nor its leaves.
    @Test("The class lens's pointer weight ranks subject-numeric files at the documents weight's grain")
    func classPointersFoldSubjectNumericKeys() throws {
        let data = try #require(Self.shipped)
        var pointerKeys: Set<String> = []
        var documentKeys: Set<String> = []
        for band in ArchivalEraBand.all {
            pointerKeys.formUnion(data.ranking(band: band, lens: .centralFileClasses,
                                               weight: .unprintedPointers, hidingUmbrella: false,
                                               limit: .max).rows.map(\.id))
            documentKeys.formUnion(data.ranking(band: band, lens: .centralFileClasses,
                                                weight: .documents, hidingUmbrella: false,
                                                limit: .max).rows.map(\.id))
        }
        let subjectNumeric = pointerKeys.filter { CollectionKeying.isSubjectNumericClass($0) }
        #expect(subjectNumeric.count > 50, """
            The class lens ranks \(subjectNumeric.count) subject-numeric files by pointers; an \
            artifact built without decision 191 gives it none.
            """)
        let leaves = subjectNumeric.filter { CollectionKeying.subjectNumericGroup($0) != $0 }
        #expect(leaves.isEmpty, "ranked at leaf grain: \(leaves.sorted().prefix(5))")
        // One vocabulary with the documents weight, as the fold makes it: measured 2026-11-26, 269 of
        // the 405 rows are ranked by documents too. The other 136 are files the editors cited that
        // FRUS printed no document from (`AGR 12`, `AE 11-1`), as the collections lens has
        // collections that are only pointed at; raw leaves would match almost none.
        let matched = subjectNumeric.intersection(documentKeys)
        #expect(matched.count * 2 > subjectNumeric.count, """
            Only \(matched.count) of \(subjectNumeric.count) subject-numeric pointer rows name a file \
            the documents weight ranks, so the two weights are not keyed alike: \
            \(subjectNumeric.subtracting(documentKeys).sorted().prefix(5))
            """)
    }

    #if !SWIFT_PACKAGE // the popover's text is `FeatureInfoButton`'s, a SwiftUI view's
    /// The two figures About These Figures states in words, held to the bundled indexes (#1588).
    ///
    /// The popover said "a hundred and eighty-one collections appear only under pointers" from
    /// the day it was written, 2026-08-14, when the figure was 181. Four regenerations of the
    /// indexes later it was 189, and nothing compared the sentence with the data: the test above
    /// pins a direction because "the exact figures move with the artifacts". So the sentence now
    /// rounds, as its first figure always has, and this recomputes both through the app's own
    /// derivation. When either leaves its band, reword the sentence
    /// (`archival.info.weights.detail.v2` in `FRUSTheme.swift`), its two blocks in
    /// `Docs/EditableContent/06-Archives.md`, and the Count by paragraph of both manuals, then
    /// move the band here. Measured 2026-10-09: 1,017 and 189.
    @Test("About These Figures' two rounded counts are what the bundled indexes give (#1588)")
    @MainActor
    func infoTextCountsMatchTheIndexes() throws {
        let data = try #require(Self.shipped)
        var documentIds: Set<String> = []
        var pointerIds: Set<String> = []
        for band in ArchivalEraBand.all {
            documentIds.formUnion(data.ranking(band: band, lens: .namedCollections,
                                               weight: .documents, hidingUmbrella: false,
                                               limit: .max).rows.map(\.id))
            pointerIds.formUnion(data.ranking(band: band, lens: .namedCollections,
                                              weight: .unprintedPointers, hidingUmbrella: false,
                                              limit: .max).rows.map(\.id))
        }
        let documentsNoPointers = documentIds.subtracting(pointerIds).count
        let pointersNoDocuments = pointerIds.subtracting(documentIds).count

        let detail = try #require(FeatureInfoButton.archivalAnalytics.items
            .first { $0.title == "The three counts measure different things" }?.detail)
        // The owner's review of 2026-11-20 named the pointers as editorial footnotes in both phrases; the
        // rounded figures, which this test holds to the indexes, did not change.
        #expect(detail.contains("a thousand collections that supplied documents have no editorial footnotes pointing to unpublished documents"))
        #expect((950...1_049).contains(documentsNoPointers), """
            \(documentsNoPointers) collections supplied documents and have no pointers. The \
            popover says "a thousand".
            """)
        #expect(detail.contains("about a hundred and ninety collections appear only under such footnotes"))
        #expect((185...194).contains(pointersNoDocuments), """
            \(pointersNoDocuments) collections are pointed at and supplied no printed document. \
            The popover says "about a hundred and ninety".
            """)
    }
    #endif

    /// The class lens ranks the pointer weight, which it could not do before #834.
    ///
    /// **This test previously asserted the opposite** — that the combination yielded nothing —
    /// because #784's harvest read lot files and presidential libraries and never a decimal class.
    /// #834 gave the lens its own vocabulary, so the assertion is inverted rather than deleted: the
    /// hole it guarded is now a feature, and something has to hold the feature in place.
    @Test("The class lens ranks the pointer weight")
    func classLensRanksPointers() throws {
        let data = try #require(Self.shipped)
        var ranked = 0
        for band in ArchivalEraBand.all {
            let ranking = data.ranking(band: band, lens: .centralFileClasses,
                                       weight: .unprintedPointers, hidingUmbrella: false)
            if !ranking.rows.isEmpty { ranked += 1 }
            // Every row must be a class key, not an authority id that leaked across the axes.
            for row in ranking.rows {
                #expect(SourceNoteParser.decimalClassKey(row.name) != nil, """
                    \(row.name) is ranked on the class lens but is not a class key. The two axes have \
                    separate vocabularies and separate index spaces; a leak here means a collection \
                    id is being ranked as a class.
                    """)
            }
        }
        #expect(ranked > 0, """
            No era band ranks anything under the class lens's pointer weight. Before #834 that was \
            correct — the lens had no pointer vocabulary at all and the weight was withheld in the \
            picker. If it is true again, the decimal channel has stopped reaching the artifact.
            """)
    }

    /// The bands partition the corpus by citing volume, so a multi-band pointer ranking must be the
    /// exact sum of its parts — the same property the other two weights rely on, and the one that
    /// would break if references were banded by the *target's* coverage instead of the citer's.
    @Test("Pointer rankings sum exactly across bands")
    func pointerRankingsSumAcrossBands() throws {
        let data = try #require(Self.shipped)
        var perBand: [String: Int] = [:]
        for band in ArchivalEraBand.all {
            for row in data.ranking(band: band, lens: .namedCollections, weight: .unprintedPointers,
                                    hidingUmbrella: false, limit: .max).rows {
                perBand[row.id, default: 0] += row.value
            }
        }
        let merged = data.ranking(bands: ArchivalEraBand.all, lens: .namedCollections,
                                  weight: .unprintedPointers, hidingUmbrella: false, limit: .max)
        #expect(!merged.rows.isEmpty)
        for row in merged.rows {
            #expect(perBand[row.id] == row.value, """
                \(row.label): the merged ranking says \(row.value) but the bands sum to \
                \(perBand[row.id] ?? 0).
                """)
        }
    }

    @Test("Every ranking the UI can ask for has unique labels")
    func shippedLabelsAreAlwaysUnique() throws {
        let data = try #require(Self.shipped)
        var checked = 0
        for band in ArchivalEraBand.all {
            for lens in ArchivalUnitLens.allCases {
                for weight in ArchivalWeight.allCases {
                    for hiding in [true, false] {
                        let rows = data.ranking(band: band, lens: lens, weight: weight,
                                                hidingUmbrella: hiding).rows
                        #expect(Set(rows.map(\.label)).count == rows.count, """
                            \(band.title) / \(lens.title) / \(weight.title) (hiding: \(hiding)) \
                            has a repeated label: \(rows.map(\.label)).
                            """)
                        checked += 1
                    }
                }
            }
        }
        // 5 bands x 2 lenses x 3 weights x 2 umbrella states. The count is asserted so that a
        // weight or lens added without extending this sweep fails here rather than shipping
        // unswept — which is what it did for the pointer weight (#829c).
        #expect(checked == 60, "the sweep covered \(checked) combinations, not 60")
    }

    @Test("The class lens carries the early series and the collection lens carries the late one")
    func theUnitAsymmetryIsReal() throws {
        // This is the claim the caveat block and the Units chip both rest on. If it ever stops
        // being true, the copy telling readers to switch lenses is wrong.
        let data = try #require(Self.shipped)
        let earlyClasses = data.ranking(band: ArchivalEraBand.all[0], lens: .centralFileClasses,
                                        weight: .documents, hidingUmbrella: true)
        let earlyCollections = data.ranking(band: ArchivalEraBand.all[0],
                                            lens: .namedCollections, weight: .documents,
                                            hidingUmbrella: true)
        #expect((earlyClasses.rows.first?.value ?? 0) > (earlyCollections.rows.first?.value ?? 0),
                """
                Before 1948 the top class supplies \(earlyClasses.rows.first?.value ?? 0) \
                documents and the top collection \(earlyCollections.rows.first?.value ?? 0). \
                The copy says classes carry that era.
                """)

        let lateClasses = data.ranking(band: ArchivalEraBand.all[4], lens: .centralFileClasses,
                                       weight: .documents, hidingUmbrella: true)
        let lateCollections = data.ranking(band: ArchivalEraBand.all[4], lens: .namedCollections,
                                           weight: .documents, hidingUmbrella: true)
        #expect(lateClasses.unitsReached < 20, """
            \(lateClasses.unitsReached) classes reach the 1977–1992 volumes. The copy says they \
            all but disappear.
            """)
        #expect(lateCollections.unitsReached > 100)
    }

    @Test("The record really did move to the White House, and the chart shows it")
    func theWhiteHouseShiftIsVisible() throws {
        // The finding this whole mode exists to render: State's own files lead the 1948–1960
        // ranking and a presidential library leads 1969–1976 and 1977–1992.
        let data = try #require(Self.shipped)
        func topCategory(_ band: ArchivalEraBand) -> ArchivalRepositoryCategory? {
            data.ranking(band: band, lens: .namedCollections, weight: .documents,
                         hidingUmbrella: true).rows.first?.category
        }
        #expect(topCategory(ArchivalEraBand.all[3]) == .presidentialLibrary)
        #expect(topCategory(ArchivalEraBand.all[4]) == .presidentialLibrary)
    }

    @Test("Switching the weight changes the answer, which is why both are offered")
    func weightsDisagreeOnTheShippedData() throws {
        let data = try #require(Self.shipped)
        var disagreements = 0
        for band in ArchivalEraBand.all {
            let byDocuments = data.ranking(band: band, lens: .namedCollections,
                                           weight: .documents, hidingUmbrella: true)
            let byVolumes = data.ranking(band: band, lens: .namedCollections, weight: .volumes,
                                         hidingUmbrella: true)
            if byDocuments.rows.map(\.id) != byVolumes.rows.map(\.id) { disagreements += 1 }
        }
        #expect(disagreements >= 4, """
            The two weights produce the same top twelve in \(5 - disagreements) of 5 bands. The \
            info copy promises they differ; if they stopped differing, one of them is redundant.
            """)
    }

    @Test("A class label follows the volumes citing the key, not the band's own years")
    func perKeyEraAttribution() throws {
        // Band 1 runs 1948–1960 and spans THREE classification schedules, so no schedule can
        // ever speak for it — while `862.00` inside it is cited only by volumes covering
        // 1948–1949, which the 1910–49 schedule states exactly. Asking the band was asking the
        // wrong question: the band is how the chart groups, the volumes are the evidence.
        // The volumes are ordered LATE FIRST, so the straddling key's *last* contributor is the
        // one inside the schedule. A span that overwrote instead of widening would read that
        // last volume and label the key; the ordering is what makes the difference visible.
        let index = try Self.usage(
            volumes: ["a-late", "b-early"], noteCounts: [40, 40],
            classKeys: ["862.00", "893.00"],
            rows: [(key: 0, volumes: [1], counts: [9]),
                   (key: 1, volumes: [0, 1], counts: [5, 5])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            // Both land in band 1 by coverage midpoint; only one sits inside the schedule.
            coverage: ["b-early": ArchivalVolumeCoverage(firstYear: 1948, lastYear: 1949),
                       "a-late": ArchivalVolumeCoverage(firstYear: 1955, lastYear: 1958)])
        let band = ArchivalEraBand.all[1]
        #expect(band.startYear == 1948 && band.endYear == 1960, "the fixture assumes this band")
        let rows = data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                                hidingUmbrella: false).rows

        let labelled = try #require(rows.first { $0.id == "862.00" })
        #expect(labelled.gloss == "Germany — Political affairs", """
            Every volume citing this key covers 1948–1949. Under the band's own 1948–1960 span it \
            rendered bare, and it would still render bare with all three schedules parsed — 1960 \
            falls outside 1951–59 as surely as outside 1910–49.
            """)

        // The other key is cited from both sides of the renumbering, where its digits mean two things. Each side is a file of its own
        // (row L215, the owner's answer 1122). Note the LAST volume citing this key covers 1948–1949 and would name both on its own:
        // every contributor's years have to be kept rather than the most recent's.
        let straddling = rows.filter { $0.name == "893.00" }
        #expect(straddling.map(\.gloss) == ["China — Political affairs (1910–1949)", "China — Economic matters (1950–1963)"],
                "\(straddling.map(\.gloss))")
        #expect(straddling.map(\.value) == [5, 5])
        // A host that has no list of such numbers gives it one row, and what the two schedules agree on (row L188, answer 970).
        let one = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["b-early": ArchivalVolumeCoverage(firstYear: 1948, lastYear: 1949),
                       "a-late": ArchivalVolumeCoverage(firstYear: 1955, lastYear: 1958)], renumbered: [:])
            .ranking(band: band, lens: .centralFileClasses, weight: .documents, hidingUmbrella: false).rows
        #expect(one.first { $0.id == "893.00" }.map { [$0.gloss ?? "", "\($0.value)"] } == ["China", "10"])
    }

    /// `868.00` was Greece's political affairs until 1949, and is Yugoslavia's economic matters from 1950. In the volumes of 1948 to 1960 the
    /// ranking had one row, by the name that most of its documents have (row L215). The figures are another program's too, which read the
    /// same files by the same volumes' years.
    @Test("A number that the Department gave two meanings is two files, each with its own years, name and counts (L215)")
    func aNumberOfTwoFiles() throws {
        let data = try #require(Self.shipped), later = ArchivalEraBand.all[1]
        func rows(_ band: ArchivalEraBand, _ weight: ArchivalWeight = .documents) -> [ArchivalRankingRow] {
            data.ranking(band: band, lens: .centralFileClasses, weight: weight, hidingUmbrella: false, limit: .max).rows
        }
        func greece(_ weight: ArchivalWeight) -> [ArchivalRankingRow] { rows(later, weight).filter { $0.name == "868.00" } }
        for (weight, counts) in [(ArchivalWeight.documents, [107, 18]), (.unprintedPointers, [69, 15]), (.volumes, [5, 4])] {
            #expect(greece(weight).map(\.value) == counts, "\(weight): \(greece(weight).map(\.value))")
        }
        let files = greece(.documents)
        #expect(files.map(\.gloss) == ["Greece — Political affairs (1910–1949)", "Yugoslavia — Economic matters (1950–1963)"])
        #expect(files.map(\.id) == ["868.00|1910-1949", "868.00|1950-1963"] && files.map(\.years) == [1910...1949, 1950...1963])
        #expect(files.map(ArchivalCounts.tableLabel(of:)) == ["868.00 — Greece — Political affairs (1910–1949)",
                                                             "868.00 — Yugoslavia — Economic matters (1950–1963)"])
        // Each is a file of its own, and not a group of files.
        #expect(files.allSatisfy { !$0.isFamily && $0.leaves.map(\.key) == ["868.00"] && $0.leaves.map(\.documents) == [$0.value] })
        // What else the number names goes in with the years.
        #expect(rows(later).filter { $0.name == "861.00" }.map(ArchivalCounts.tableLabel(of:)) == [
            "861.00 — Union of Soviet Socialist Republics — Political affairs (1910–1949; 61 also names Russia)",
            "861.00 — Union of Soviet Socialist Republics — Economic matters (1950–1963)"])

        // Through 1947 it's Greece's alone, so its years go unsaid. It is still that file: its documents are Greece's, and none of them
        // Yugoslavia's.
        let first = rows(ArchivalEraBand.all[0]).filter { $0.name == "868.00" }
        #expect(first.map(\.gloss) == ["Greece — Political affairs"] && first.map(\.years) == [1910...1949] && first.map(\.value) == [540])
        #expect(first.map(ArchivalCounts.tableLabel(of:)) == ["868.00 — Greece — Political affairs"])

        // A volume whose own years reach both says neither, so it counts with most of the others: two of `310`'s 35 are the Secretariat's.
        #expect(rows(later).filter { $0.name == "310" }.map(\.value) == [35])

        // In the whole era: 53 numbers, and no two bars that a chart would draw as one.
        let numbers = Dictionary(grouping: rows(later).filter { $0.years != nil }, by: \.name).filter { $0.value.count > 1 }
        #expect(numbers.count == 53 && numbers.values.joined().reduce(0) { $0 + $1.value } == 4_492)
        for band in ArchivalEraBand.all {
            let all = rows(band)
            #expect(Set(all.map(\.axisValue)).count == all.count && Set(all.map(\.id)).count == all.count, "\(band.title)")
            if band != later { #expect(Set(all.map(\.name)).count == all.count, "\(band.title) has one file of each number") }
        }
    }

    /// `740.00` is Europe's relations with the world until 1949, and Europe's political affairs from 1950. The same five volumes' documents
    /// decide it in each era, and in both together (row L215, the owner's answer 1113), for a host with no list of the numbers that were two
    /// files. With the list, both together are two.
    @Test("A class on both sides of 1950 is named by the years most of its documents are from, in one era and in several (L215)")
    func mostOfItsDocumentsNameARow() throws {
        func years(_ first: Int, _ last: Int) -> ArchivalVolumeCoverage { ArchivalVolumeCoverage(firstYear: first, lastYear: last) }
        func names(_ bands: [Int], counts: [Int] = [20, 30, 2, 9, 12], renumbered: [String: [ClosedRange<Int>]]) throws -> [String?] {
            ArchivalCollectionsData.make(
                authority: [], usage: try Self.usage(
                    volumes: ["v1936", "v1939", "v1948", "v1950", "v1952"], noteCounts: [40, 40, 40, 40, 40],
                    classKeys: ["740.00"], rows: [(key: 0, volumes: [0, 1, 2, 3, 4], counts: counts)]),
                coverage: ["v1936": years(1936, 1936), "v1939": years(1939, 1939), "v1948": years(1948, 1948), "v1950": years(1950, 1950),
                           "v1952": years(1952, 1954)], renumbered: renumbered)
                .ranking(bands: bands.map { ArchivalEraBand.all[$0] }, lens: .centralFileClasses, weight: .documents, hidingUmbrella: false)
                .rows.map(\.gloss)
        }
        #expect(try names([0], renumbered: [:]) == ["Europe and The World"])
        #expect(try names([1], renumbered: [:]) == ["Europe — Political affairs"], "21 of the era's 23 documents")
        #expect(try names([0, 1], renumbered: [:]) == ["Europe and The World"], "52 of the 73")
        #expect(try names([0, 1], counts: [2, 3, 2, 9, 12], renumbered: [:]) == ["Europe — Political affairs"], "21 of the 28: both eras decide, not the first")

        let two = ["740.00": [1910...1949, 1950...1963]]
        #expect(try names([0], renumbered: two) == ["Europe and The World"])
        #expect(try names([1], renumbered: two) == ["Europe — Political affairs (1950–1963)", "Europe and The World (1910–1949)"], "21 and 2")
        #expect(try names([0, 1], renumbered: two) == ["Europe and The World (1910–1949)", "Europe — Political affairs (1950–1963)"], "52 and 21")
    }

    @Test("A merged-band selection labels what its keys support, not nothing at all")
    func mergedBandsUsePerKeySpans() throws {
        // #835's `ranking(bands:)` merges bands. The union of two bands' years is covered by no
        // schedule, so a band-span rule silenced EVERY key in a multi-band scope — including the
        // ones whose own volumes never leave the 1910–49 file.
        let index = try Self.usage(
            volumes: ["v1938", "v1948", "v1955"], noteCounts: [40, 40, 40],
            classKeys: ["812.6363", "893.00"],
            rows: [(key: 0, volumes: [0, 1], counts: [11, 4]),
                   (key: 1, volumes: [0, 2], counts: [6, 6])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["v1938": ArchivalVolumeCoverage(firstYear: 1938, lastYear: 1939),
                       "v1948": ArchivalVolumeCoverage(firstYear: 1948, lastYear: 1949),
                       "v1955": ArchivalVolumeCoverage(firstYear: 1955, lastYear: 1958)])
        let rows = data.ranking(bands: [ArchivalEraBand.all[0], ArchivalEraBand.all[1]],
                                lens: .centralFileClasses, weight: .documents,
                                hidingUmbrella: false).rows
        let row = try #require(rows.first { $0.id == "812.6363" })
        #expect(row.value == 15, "the merge still adds across bands")
        #expect(row.gloss == "Mexico — Petroleum", """
            The merged bands run 1861–1960, which no schedule governs. The key's own volumes run \
            1938–1949, which the 1910–49 schedule governs completely.
            """)

        // The other key reaches band 1's far side, so its contributions across the two bands
        // straddle the renumbering. Reading only the first band's span would label all of it on the
        // strength of evidence the rest contradicts. Each side is a file of its own (row L215, answer 1122).
        let straddling = rows.filter { $0.name == "893.00" }
        #expect(straddling.map(\.value) == [6, 6])
        #expect(straddling.map(\.gloss) == ["China — Political affairs (1910–1949)", "China — Economic matters (1950–1963)"], """
            1938–1958 crosses 1950. The band-0 half alone is China's political affairs, and has no years to say. Ranked with the other \
            era's, it has.
            """)
    }

    @Test("A row says when its country number names more than one place")
    func rowCarriesCoClaimants() throws {
        // `11f` is the Panama Canal Zone AND the four islands in it, so a row reading
        // `Panama Canal Zone — Political affairs` states one of five answers as though it were
        // the answer. `POL 27` beside it is the other filing system, whose country element is a
        // separate table with no claimant question at all (#1257).
        let index = try Self.usage(
            volumes: ["v1938"], noteCounts: [40],
            classKeys: ["811f.00", "893.00", "POL 27 VIET S"],
            rows: [(key: 0, volumes: [0], counts: [9]),
                   (key: 1, volumes: [0], counts: [7]),
                   (key: 2, volumes: [0], counts: [5])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["v1938": ArchivalVolumeCoverage(firstYear: 1938, lastYear: 1939)])
        let rows = data.ranking(bands: [ArchivalEraBand.all[0]], lens: .centralFileClasses,
                                weight: .documents, hidingUmbrella: false).rows

        let shared = try #require(rows.first { $0.id == "811f.00" })
        #expect(shared.gloss?.hasPrefix("Panama Canal Zone") == true)
        #expect(shared.glossAlternates.contains("Naos Island"), """
            The row carries the OTHER claimants, or the line under its name has nothing to open \
            and the disclosure exists only in the artifact.
            """)
        #expect(shared.glossAlternates.contains("Panama Canal Zone") == false)
        #expect(shared.countryNumber == "11F" && ArchivalCounts.alsoNames(shared) == "11F also names 4 other places", "the number is the country's, as a key prints it")

        // A code naming one place has nothing to disclose — the link must be absent, not empty.
        let sole = try #require(rows.first { $0.name == "893.00" })
        #expect(sole.gloss == "China — Political affairs", "the control: this row IS glossed, it simply has no others")
        #expect(sole.glossAlternates.isEmpty && sole.countryNumber == nil && ArchivalCounts.alsoNames(sole) == nil)

        // And the subject-numeric half of the vocabulary is refused outright rather than run
        // through the decimal table, where `POL 27 VIET S` has no country number to look up.
        // Folded to its family, as every subject-numeric key is — the row is `POL 27` and the
        // country lives on its leaves.
        let subjectNumeric = try #require(rows.first { $0.id == "POL 27" })
        #expect(subjectNumeric.glossAlternates.isEmpty)
    }

    /// Nine footnotes of `frus1955-57v21` cite `792.54`, and no document of 1948–1960 is from it. Counted by *Unprinted pointers* it ranked as
    /// a bare number, as 1,518 decimal files did in one era or another: a file was named by the years of its documents' volumes alone, which
    /// such a file has none of. The figure is another program's too, which read the same table by the same volumes' years.
    @Test("A file that only footnotes cite is named by the years of the volumes that do (L214)")
    func aPointersOwnFileHasAName() throws {
        let data = try #require(Self.shipped)
        var named = 0, pointers = 0
        for band in ArchivalEraBand.all {
            func ids(_ weight: ArchivalWeight) -> [ArchivalRankingRow] {
                data.ranking(band: band, lens: .centralFileClasses, weight: weight, hidingUmbrella: false, limit: .max).rows
            }
            let printed = Set(ids(.documents).map(\.id))
            for row in ids(.unprintedPointers) where row.gloss != nil && !printed.contains(row.id) && row.id.first?.isNumber == true {
                named += 1
                pointers += row.value
            }
        }
        #expect(named == 1_765 && pointers == 2_377, "\(named) files with \(pointers) pointers (1,518 with 2,036 until row L215)")
        // Its documents decide where a file has any in the era, so that it has one name whatever is counted. Each of these two is in one era
        // alone: no volume of 1948–1960 has a document from China and Japan's file, or a footnote that cites it.
        for (key, era, name) in [("792.54", 1, "Thailand — Maneuvers. Target practice. Troop movements"), ("793.94", 0, "China and Japan")] {
            for (number, band) in ArchivalEraBand.all.enumerated() {
                let rows = ArchivalWeight.allCases.compactMap { weight in
                    data.ranking(band: band, lens: .centralFileClasses, weight: weight, hidingUmbrella: false, limit: .max).rows.first { $0.id == key }
                }
                #expect(rows.isEmpty == (number != era) && rows.allSatisfy { $0.gloss == name }, "\(key), \(band.title): \(rows.map(\.gloss))")
            }
        }
    }

    @Test("A key's span reaches back to its earliest citing volume, not just its latest")
    func spanWidensBackwards() throws {
        // In a table of two small schedules, so that each number's country is in plain sight.
        let json = """
        {"schemaVersion":1,"generated":"2026-08-11","provenance":"test","schedules":[
          {"id":"1910-1949","startYear":1910,"endYear":1949,"source":"test",
           "classes":{"8":"Internal Affairs of States"},"relationsClasses":["7"],
           "countryArrangedClasses":["8"],"countries":{"91":"Iran"},"subjects":{}},
          {"id":"1951-1959","startYear":1951,"endYear":1959,"source":"test",
           "classes":{"8":"Other Internal Affairs"},"relationsClasses":["6"],
           "countryArrangedClasses":["8"],"countries":{"91":"India"},"subjects":{}}]}
        """
        let table = try JSONDecoder().decode(DecimalClassLabelTable.self, from: Data(json.utf8))
        // 91 was Iran's and is India's, so the two agree on nothing. Both volumes have a coverage MIDPOINT in 1948–1960, so both land in band 1 and one
        // band's own span has to cross the renumbering — the case a per-band union could not
        // otherwise reach.
        let index = try Self.usage(
            volumes: ["v1948", "v1955"], noteCounts: [40, 40],
            classKeys: ["891.00"],
            rows: [(key: 0, volumes: [0, 1], counts: [5, 5])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["v1948": ArchivalVolumeCoverage(firstYear: 1947, lastYear: 1949),
                       "v1955": ArchivalVolumeCoverage(firstYear: 1954, lastYear: 1956)],
            labels: table, renumbered: [:])   // the shipped list has 891.00, by the shipped manuals
        let rows = data.ranking(band: ArchivalEraBand.all[1], lens: .centralFileClasses,
                                weight: .documents, hidingUmbrella: false).rows
        let row = try #require(rows.first { $0.id == "891.00" })
        #expect(row.value == 10, "both volumes are in band 1")
        #expect(row.gloss == nil, """
            The span runs 1947–1956 and crosses 1950. A span that only widened forwards would end \
            at 1954–1956, sit inside the later schedule, and name a country by a number half this \
            key's documents predate.
            """)
    }

    /// The ranking reads a key through the shipped table over the coverage of the volumes citing it, so under the
    /// later schedules a conference's file and a subject heading rank with no place beside them (plan of record row
    /// L158): `396.1-GE`, the Geneva Conference of 1954, read as the Philippines, and `601.6111`, the Soviet Union's
    /// diplomatic representation in the United States, as Outer Space. They had no name from then until row L215, which has the
    /// manuals' own. The Antarctic's own file keeps its place. An export
    /// trade's file, `400.119`, read as the World and then had no name (the owner's answer 708), and ranks by the country
    /// whose exports it's on since row L187 (answer 934).
    @Test("Under the later schedules, a conference's file and a subject heading rank by their own names (L158, L215)")
    func laterSchedulesRankAConferencesFileWithNoPlace() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let labels = try DecimalClassLabelTable(
            contentsOf: root.appendingPathComponent("FRUSExplorer/Resources/decimal-class-labels.json"))
        let index = try Self.usage(
            volumes: ["frus1952-54v02p2", "frus1955-57v11"], noteCounts: [40, 40],
            classKeys: ["396.1-GE", "601.6111", "702.022", "400.119"],
            rows: [(key: 0, volumes: [0], counts: [9]), (key: 1, volumes: [0, 1], counts: [3, 2]),
                   (key: 2, volumes: [1], counts: [7]), (key: 3, volumes: [0], counts: [4])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["frus1952-54v02p2": ArchivalVolumeCoverage(firstYear: 1952, lastYear: 1954),
                       "frus1955-57v11": ArchivalVolumeCoverage(firstYear: 1955, lastYear: 1957)],
            labels: labels)
        let rows = data.ranking(band: ArchivalEraBand.all[1], lens: .centralFileClasses,
                                weight: .documents, hidingUmbrella: false).rows
        for (key, name) in [("396.1-GE", "International conferences at Geneva"),
                            ("601.6111", "Diplomatic representation of the Soviet Union in the United States")] {
            let row = try #require(rows.first { $0.id == key })
            #expect(row.gloss == name, "\(key) ranks beside \(row.gloss ?? "nil")")
            #expect(row.glossAlternates.isEmpty && row.countryNumber == nil, "\(key) lists \(row.glossAlternates), and its name is no one place's")
        }
        #expect(rows.first { $0.id == "702.022" }?.gloss == "Antarctic — Territory")
        let exports = try #require(rows.first { $0.id == "400.119" })
        #expect(exports.gloss == "United States — Export controls")
        #expect(exports.glossAlternates.isEmpty, "400.119 lists \(exports.glossAlternates), and it's on one country's exports")
    }

    /// The ranking reads a head of 00 in a relations class as the World alone (plan of record row L158; the owner's
    /// answer 710): `700.00`, cited in `frus1938v01` and `frus1948v04`, ranked as *The World and The World* in both
    /// bands its volumes sit in. 00 after the point is still a country: `711.00` is the United States' relations with
    /// the world.
    @Test("A head of 00 in a relations class ranks with no second country (L158)")
    func aHeadOfTheWorldRanksWithNoSecondCountry() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let labels = try DecimalClassLabelTable(
            contentsOf: root.appendingPathComponent("FRUSExplorer/Resources/decimal-class-labels.json"))
        let index = try Self.usage(
            volumes: ["frus1938v01", "frus1948v04"], noteCounts: [40, 40],
            classKeys: ["700.00", "711.00"],
            rows: [(key: 0, volumes: [0, 1], counts: [1, 1]), (key: 1, volumes: [1], counts: [6])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["frus1938v01": ArchivalVolumeCoverage(firstYear: 1938, lastYear: 1938),
                       "frus1948v04": ArchivalVolumeCoverage(firstYear: 1948, lastYear: 1948)],
            labels: labels)
        for band in ArchivalEraBand.all.prefix(2) {
            let rows = data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                                    hidingUmbrella: false).rows
            let world = try #require(rows.first { $0.id == "700.00" }, "band \(band.index) ranks no 700.00")
            #expect(world.gloss == "The World", "700.00 ranks beside \(world.gloss ?? "nil") in band \(band.index)")
        }
        let later = data.ranking(band: ArchivalEraBand.all[1], lens: .centralFileClasses, weight: .documents,
                                 hidingUmbrella: false).rows
        #expect(later.first { $0.name == "711.00" }?.gloss == "United States and The World")
    }

    @Test("A key cited only by undated volumes produces no row to label")
    func unplacedKeysStaySilent() throws {
        // The invariant behind `name(forKey:bands:)` treating missing years as unreachable: a
        // volume absent from `coverage` cannot be attributed to a band, so it supplies neither a
        // document count nor a span, and no row exists to be glossed either way. If that stopped
        // holding, a row would reach the label lookup with no evidence behind it.
        let index = try Self.usage(
            volumes: ["known", "undated"], noteCounts: [40, 40],
            classKeys: ["862.00"],
            rows: [(key: 0, volumes: [1], counts: [9])])
        let data = ArchivalCollectionsData.make(
            authority: [], usage: index,
            coverage: ["known": ArchivalVolumeCoverage(firstYear: 1930, lastYear: 1935)])
        for band in ArchivalEraBand.all {
            let rows = data.ranking(band: band, lens: .centralFileClasses, weight: .documents,
                                    hidingUmbrella: false).rows
            #expect(rows.isEmpty, "an undated volume supplies no rows in band \(band.index)")
        }
    }
}
