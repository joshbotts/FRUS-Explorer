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
// The package builds SemanticVectorsKit and WordCloudKit as modules of their own; Xcode compiles them into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif
#if canImport(WordCloudKit)
import WordCloudKit
#endif

// MARK: - ExportLocaleTests

/// An export's counts are written in its host's locale (row Copy-1).
///
/// A proof (`ExportProofTests`) writes an export's finished text under a fixed host, so it must not depend on the
/// locale of the machine it runs on. These are the counts that did: the semantic map's "can be opened from it"
/// clause, and the archival ranking's and flows' counts and shares, which the builders formatted in the reader's
/// own locale with no way for a host to pass another. Each builder takes a `locale:` now, the reader's own by
/// default, so the app writes what it wrote; called without one, as before, these three tests failed with seven
/// issues (the session log's entry for row Copy-1 has the run).
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1): initial implementation
///   1.1 — 2026-12-06 (row L118, the owner's answer 260): the archival corpus line's count and day
///   1.2 — 2026-12-07 (row Copy-3; D1, the owner's answer 284): the three maps' figures print the short plate, the
///          series maps' with the lens in their facts line, and a figure that draws markers says so on it, as the app's do
@Suite("An export's counts are written in its host's locale")
struct ExportLocaleTests {

    /// A locale whose grouping and decimal marks differ from the United States'.
    private static let german = Locale(identifier: "de_DE")

    @Test("The map's corpus statement writes the device's volumes in the host's locale")
    func mapReachFollowsTheHost() throws {
        let loaded = try SemanticMapFixture.load()
        let statement = SemanticMapExport.provenance(
            index: loaded.mapIndex, scopeLabel: nil, scopedDocumentCount: nil, lens: .cluster,
            indexedVolumeCount: 1_234, locale: Self.german)
        let corpus = statement.corpusCaveat(for: AnalyticsProvenance.Host(appVersion: "1.1", locale: Self.german))
        #expect(corpus.contains(CountCopy.volumes(1_234, locale: Self.german)), "\(corpus)")
    }

    @Test("The archival ranking writes its counts in the host's locale")
    func rankingFollowsTheHost() {
        let statement = ArchivalAnalyticsExport.ranking(
            band: ArchivalEraBand.all[2], lens: .namedCollections, weight: .documents,
            hiddenUmbrella: 12_345, unitsReached: 2_345, bandVolumeCount: 1_064,
            noteCount: 59_973, shownValue: 41_002, locale: Self.german)
        let caveats = statement.extraCaveats.joined(separator: "\n")
        for count in [12_345, 2_345, 1_064, 59_973, 41_002] {
            let german = count.formatted(.number.locale(Self.german))
            #expect(caveats.contains(german), "\(german) is not in:\n\(caveats)")
        }
    }

    @Test("The archival flows write their shares in the host's locale")
    func flowsFollowTheHost() throws {
        let flows = try ProvenanceFlowIndex(contentsOf: try sourceExplorerShippedFile("provenance-flow-index"))
        let authority = try CollectionAuthorityIndex(contentsOf: try sourceExplorerShippedFile("collection-authority"))
        let data = ArchivalFlowsData.corpusWide(index: flows, authority: authority)
        let statement = ArchivalAnalyticsExport.flows(title: "Flows", axisLabel: "Axis", data: data,
                                                      locale: Self.german)
        let share = data.footnoteShare.formatted(.percent.precision(.fractionLength(1)).locale(Self.german))
        #expect(statement.extraCaveats.contains { $0.contains(share) },
                "\(share) is not in:\n\(statement.extraCaveats.joined(separator: "\n"))")
    }

    @Test("An archival export writes the volumes its file counted, and the day, in the host's locale")
    func archivalCountedDayFollowsTheHost() throws {
        let counted = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 1_234))
        let statement = ArchivalAnalyticsExport.collectionTimeline(collectionName: "Whitman File", counted: counted,
                                                                   locale: Self.german)
        let corpus = statement.corpusCaveat(for: AnalyticsProvenance.Host(appVersion: "1.1", locale: Self.german))
        #expect(corpus.contains(CountCopy.volumes(1_234, locale: Self.german)), "\(corpus)")
        #expect(corpus.contains("20. Oktober 2026"), "\(corpus)")
    }
}

// MARK: - ExportCorpusStatementTests

/// An export says which volumes its counts cover (row L118, the owner's answer 237).
///
/// Copy-1's proofs showed two corpus statements that claimed a scope their counts do not have (findings 1 and 3 of
/// `Planning/app-copy-strategy/Baseline-2026-12-05.md`). Archival Analytics' exports drawn from the bundled indexes
/// of the whole series said "Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS
/// series", because no builder passed a corpus statement and `AnalyticsProvenance.corpusCaveat(for:)` fell back to the
/// device's count. And that fallback said "only the 553 volumes indexed on this device, not the entire FRUS series" on
/// a device that had indexed every cataloged volume.
///
/// The first two tests were shown failing on `v2` at `58ed26ed`, written against its API (decision 183): 2 tests in
/// 1 suite failed with 20 issues, ten for each finding. With the fix they call the new API and assert what they
/// asserted, and the rest hold the rule at its edges.
///
/// Version history:
///   1.0 — 2026-12-06 (row L118): initial implementation, failing on the base
///   1.1 — 2026-12-06 (row L118): the fix's API — the whole-series archival builders take no count of the device's,
///          and the device's builders take `AnalyticsProvenance.IndexedVolumes` — and the rule's edges
///   1.2 — 2026-12-06 (row L118, the owner's answer 260): the whole-series archival exports pass the count and the
///          day of the file each was read from, which their sentence names (`ArchivalCountedDayTests`)
///   1.3 — 2026-12-06 (row L118, the owner's answer 263): a device's export claims the whole series only with the day
///          FRUS Explorer read the live listing, so the complete library is checked online, and the rule's edges are
///          held online and offline; the host writes in UTC, so the day of the check is the same on every machine
@Suite("An export says which volumes its counts cover")
struct ExportCorpusStatementTests {

    /// A host in English, in UTC, so the sentences read as the proofs print them.
    private static let host = AnalyticsProvenance.Host(appVersion: "1.1", locale: Locale(identifier: "en_US"),
                                                       timeZone: TimeZone(identifier: "UTC") ?? .current)

    /// When FRUS Explorer read the live listing, where a test has it read: noon UTC on December 6, 2026.
    static let checked = Date(timeIntervalSince1970: 1_796_558_400)

    /// A reader's archival profile, for the Your Library export.
    private static let profile = ArchivalLibraryProfile(
        noteCount: 1_200, volumeCount: 3, composition: [], bands: [], collections: [], centralFileNoteCount: 300,
        unresolvedCollectionNoteCount: 40)

    /// The sentence on a device that lacks a cataloged volume, as it was before L118.
    private static func deviceSentence(_ count: Int) -> String {
        "Corpus: counts cover only the \(count.formatted(.number.locale(host.locale))) volumes indexed on this device, not the entire FRUS series."
    }

    @Test("An archival export drawn from the whole series says so, and names no count of the device's")
    func wholeSeriesArchivalExports() throws {
        let band = ArchivalEraBand.all[1]
        // The count and the day of the file each export was read from; `ArchivalCountedDayTests` reads the shipped ones.
        let counted = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 553))
        var flows = ArchivalFlowsData(
            focus: nil, focusCategory: nil, endpoints: [], allEndpoints: [], totalReferences: 100,
            sameUnitReferences: 0, topPairs: [], footnoteShare: 0.953, volumesWithEdges: 254, volumesScanned: 553,
            classBetweenReferences: 4_663, classBetweenPairs: 2_730, volumesBetweenCollections: 240)
        flows.seriesCount = counted
        let locale = Self.host.locale
        let statements = [
            ArchivalAnalyticsExport.ranking(band: band, lens: .namedCollections, weight: .documents,
                                            hiddenUmbrella: 12_076, unitsReached: 753, bandVolumeCount: 120,
                                            counted: counted, locale: locale),
            ArchivalAnalyticsExport.ranking(band: band, lens: .centralFileClasses, weight: .volumes,
                                            hiddenUmbrella: nil, unitsReached: 75, bandVolumeCount: 27,
                                            scopeLabel: "1961-63", counted: counted, locale: locale),
            ArchivalAnalyticsExport.network(.byCounts(drawn: 6, strong: 20, partners: 40), counted: counted, locale: locale),
            ArchivalAnalyticsExport.flows(title: "Flows", axisLabel: "Axis", data: flows, locale: locale),
            ArchivalAnalyticsExport.collectionTimeline(collectionName: "Whitman File", counted: counted,
                                                       locale: locale),
        ]
        for statement in statements {
            let corpus = statement.corpusCaveat(for: Self.host)
            #expect(corpus.contains("the whole published FRUS series"), "\(statement.figureTitle): \(corpus)")
            // "553 volumes" ends in "3 volumes", so the device's sentence is looked for by its words.
            #expect(!corpus.contains("only the") && !corpus.contains("volumes indexed on this device"),
                    "\(statement.figureTitle) names the device's volumes: \(corpus)")
            #expect(corpus == "Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.",
                    "\(statement.figureTitle): \(corpus)")
        }
        // The reader's own library is counted from the device's index, and says so.
        let library = ArchivalAnalyticsExport.library(title: "Where your documents come from", axisLabel: "A",
                                                      profile: Self.profile, indexedVolumes: .device(indexed: 3, of: 553))
        #expect(library.corpusCaveat(for: Self.host)
                == "Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.")
    }

    /// The five exports counted from the device's own index: Corpus, Cross-Reference and Person Analytics', the word
    /// cloud's and the reader's archival library's, each built as its view builds it. `WholeSeriesDayTests` reads them
    /// too.
    static func deviceStatements(_ indexedVolumes: AnalyticsProvenance.IndexedVolumes) -> [AnalyticsProvenance] {
        let tuning = WordCloudTuning(
            minimumLength: WordCloudTuning.minimumLength(fromSetting: nil),
            minimumCount: WordCloudTuning.minimumCount(fromSetting: nil),
            foldPlurals: WordCloudTuning.foldPlurals(fromSetting: nil),
            filterMarkings: WordCloudTuning.filterMarkings(fromSetting: nil))
        let cloud = WordCloudResult(terms: [], documentCount: 314_616, totalTokenCount: 98_765_432, lens: .allTerms,
                                    languageAnalysis: .fullyWorking)
        return [
            CorpusAnalyticsExport.provenance(terms: ["Berlin"], axis: .byYear, scopeLabel: nil,
                                             indexedVolumes: indexedVolumes, yearRange: 1861...1992,
                                             isNormalized: false, normalizationMode: .raw, unit: .documents),
            CrossReferenceAnalyticsExport.provenance(figureTitle: "Most-cited documents", axisLabel: "Axis",
                                                     counting: .documents(unmatched: 27_053),
                                                     excludedCount: 1_214, scopeLabel: nil,
                                                     indexedVolumes: indexedVolumes, yearRange: 1861...1992),
            PersonAnalyticsExport.provenance(figureTitle: "Most-mentioned people", periodGrain: nil, valueMode: nil,
                                             scopeLabel: nil, indexedVolumes: indexedVolumes,
                                             yearRange: 1861...1992),
            WordCloudAnalyticsExport.provenance(title: "All Indexed Volumes", result: cloud, lens: .allTerms,
                                                lensLabel: "All terms", coverage: nil, tuning: tuning,
                                                excludeBoilerplate: true, hiddenByHand: 0, globalStops: 0,
                                                lensStops: 0, ranking: nil, indexedVolumes: indexedVolumes),
            ArchivalAnalyticsExport.library(title: "Where your documents come from", axisLabel: "A",
                                            profile: profile, indexedVolumes: indexedVolumes),
        ]
    }

    @Test("An export counted from the device says it covers the whole series, with the day FRUS Explorer checked it online, once every published volume is indexed")
    func completeLibraryCoversTheSeries() {
        // The device has indexed all 553 volumes this version offers, and FRUS Explorer read the live listing at noon
        // UTC on December 6, 2026, when it named those 553.
        for statement in Self.deviceStatements(.device(indexed: 553, of: 553, checkedAt: Self.checked)) {
            let corpus = statement.corpusCaveat(for: Self.host)
            #expect(corpus.contains("the whole FRUS series"), "\(statement.figureTitle): \(corpus)")
            #expect(!corpus.contains("not the entire FRUS series"), "\(statement.figureTitle): \(corpus)")
            #expect(corpus == "Corpus: counts cover the whole FRUS series as checked online on December 6, 2026. All 553 published volumes are indexed on this device.")
            // The plate keeps the corpus line whatever it trims (`plateCaveatLines(for:)`).
            #expect(statement.plateCaveatLines(for: Self.host).contains(corpus), "\(statement.figureTitle)")
        }
    }

    @Test("A device that lacks one cataloged volume says how many it has indexed, as before, checked online or not")
    func oneVolumeShortSaysWhatItHolds() {
        for indexedVolumes in [AnalyticsProvenance.IndexedVolumes.device(indexed: 552, of: 553),
                               .device(indexed: 552, of: 553, checkedAt: Self.checked)] {
            for statement in Self.deviceStatements(indexedVolumes) {
                #expect(statement.corpusCaveat(for: Self.host) == Self.deviceSentence(552), "\(statement.figureTitle)")
            }
        }
    }

    @Test("Coverage compares the volumes, not their counts")
    func coverageComparesSets() {
        let catalog = Set((1...553).map { "v\($0)" })
        let offline = AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: catalog, listing: nil)
        let online = AnalyticsProvenance.SeriesCatalog(
            offeredVolumeIds: catalog, listing: .init(publishedVolumeIds: catalog, readAt: Self.checked))
        // As many volumes as the catalog holds, one of them added from a file in place of a cataloged one.
        let swapped = catalog.subtracting(["v553"]).union(["side-loaded"])
        for seriesCatalog in [offline, online] {
            let device = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: swapped, catalog: seriesCatalog)
            #expect(device.count == 553 && device.catalogedCount == 553 && device.coverage == nil)
            for statement in Self.deviceStatements(device) {
                #expect(statement.corpusCaveat(for: Self.host) == Self.deviceSentence(553), "\(statement.figureTitle)")
            }
        }
        // Every cataloged volume and two added from files: the sentence names the catalog's count or the listing's,
        // never the device's.
        let extra = catalog.union(["a", "b"])
        let offered = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: extra, catalog: offline)
        #expect(offered.count == 555 && offered.coverage == .offeredByThisVersion(volumes: 553))
        let checked = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: extra, catalog: online)
        #expect(checked.coverage == .wholeSeries(volumes: 553, checkedAt: Self.checked))
        for statement in Self.deviceStatements(offered) + Self.deviceStatements(checked) {
            let corpus = statement.corpusCaveat(for: Self.host)
            #expect((corpus.contains("all 553 volumes this version") || corpus.contains("All 553 published volumes"))
                    && !corpus.contains("555"), "\(corpus)")
        }
    }

    @Test("A catalog or a listing that names no volume covers nothing")
    func emptyCatalogCoversNothing() {
        let nothingOffered = AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: [], listing: nil)
        let none = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: ["v1", "v2"], catalog: nothingOffered)
        #expect(none.coverage == nil && none.count == 2 && none.catalogedCount == 0)
        let empty = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: [], catalog: nothingOffered)
        #expect(empty.coverage == nil && empty.count == 0)
        // A listing read that named no published volume claims nothing, whatever the device holds.
        let emptyListing = AnalyticsProvenance.SeriesCatalog(
            offeredVolumeIds: ["v1"], listing: .init(publishedVolumeIds: [], readAt: Self.checked))
        #expect(AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: ["v1"], catalog: emptyListing).coverage == nil)
    }

    @Test("A series of one volume reads in the singular, and a count in the host's locale")
    func countForms() {
        let oneChecked = AnalyticsProvenance(figureTitle: "F", axisLabel: "A", indexedVolumeCount: 1,
                                             seriesCoverage: .wholeSeries(volumes: 1, checkedAt: Self.checked))
        #expect(oneChecked.corpusCaveat(for: Self.host)
                == "Corpus: counts cover the whole FRUS series as checked online on December 6, 2026. Its 1 published volume is indexed on this device.")
        let oneOffered = AnalyticsProvenance(figureTitle: "F", axisLabel: "A", indexedVolumeCount: 1,
                                             seriesCoverage: .offeredByThisVersion(volumes: 1))
        #expect(oneOffered.corpusCaveat(for: Self.host)
                == "Corpus: counts cover the 1 volume this version of FRUS Explorer offers, and it is indexed on this device. FRUS Explorer could not check online for volumes published since this version.")
        let german = Locale(identifier: "de_DE")
        let grouped = AnalyticsProvenance(figureTitle: "F", axisLabel: "A", indexedVolumeCount: 1_234,
                                          seriesCoverage: .offeredByThisVersion(volumes: 1_234))
        #expect(grouped.corpusCaveat(for: AnalyticsProvenance.Host(appVersion: "1.1", locale: german))
                    .contains("all \(1_234.formatted(.number.locale(german))) volumes"))
    }

    @Test("A surface's own corpus statement still wins")
    func ownStatementWins() {
        let statement = AnalyticsProvenance(figureTitle: "F", axisLabel: "A", indexedVolumeCount: 553,
                                            seriesCoverage: .offeredByThisVersion(volumes: 553),
                                            corpusStatement: "Corpus: the bundled map.")
        #expect(statement.corpusCaveat(for: Self.host) == "Corpus: the bundled map.")
    }
}

// MARK: - ArchivalCountedDayTests

/// A claim that an archival export covers the whole series names how many volumes its data counted, and the day it
/// counted them (row L118, the owner's answer 260).
///
/// The owner's rule, in their words: "Because the scope of the series evolves as new volumes are published, claims to
/// represent "the whole series" are only valid when accompanied with a date." Each bundled index says when it was
/// counted (`generated`, the day its generator ran, in UTC) and, but for the collection authority, how many volumes it
/// read (`coverage.volumesScanned`). An export names the file its figures came from: the usage index for the ranking's
/// documents and its central-file classes; the collection authority, counted with the usage index, for the named
/// collections' volumes, the network and a collection's timeline; the external-citation index for the unprinted
/// pointers; and the flow index for the flows between printed documents.
///
/// The first two tests were shown failing at `cb200cfa`, written against its API (decision 183): 2 tests in 1 suite
/// failed with 20 issues. With the fix they read each export's count and day where the app's views read them, off the
/// ranking, off the flows and from the authority's store, and assert what they asserted; two rankings were added, the
/// class lens's volumes and its pointers, so every lens and weight is held. The rest hold the day, which no reader's
/// time zone may move (#1326), a stamp that names nothing, the export that then claims no whole series, the file each
/// ranking names, and the authority's rule.
///
/// Version history:
///   1.0 — 2026-12-06 (row L118, answer 260): initial implementation, failing at `cb200cfa`
///   1.1 — 2026-12-06 (row L118, answer 260): the fix's API, two rankings more, and the day's and the rule's edges
@Suite("A whole-series archival export names the day its data was counted")
struct ArchivalCountedDayTests {

    /// A host in American English, as the proofs are written.
    private static let host = AnalyticsProvenance.Host(appVersion: "1.1", locale: Locale(identifier: "en_US"))

    /// The corpus line of a whole-series export whose file names no count or no day.
    private static let undated = "Corpus: these figures come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device."

    /// What a bundled index says of its own counting, read from its JSON here rather than through the kit, so the test
    /// does not take the kit's word for it.
    private struct Stamp {
        /// The `generated` day, `yyyy-MM-dd`.
        let generated: String
        /// `coverage.volumesScanned`, which the collection authority does not record.
        let volumes: Int?
    }

    /// A bundled index's stamp.
    private static func stamp(_ name: String) throws -> Stamp {
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: try sourceExplorerShippedFile(name)))
        let file = try #require(object as? [String: Any], "\(name).json is not an object")
        let generated = try #require(file["generated"] as? String, "\(name).json has no generated day")
        let coverage = file["coverage"] as? [String: Any]
        return Stamp(generated: generated, volumes: coverage?["volumesScanned"] as? Int)
    }

    /// The day as an American reader reads it, built from the stamp's own digits, so no time zone can move it.
    private static func day(_ generated: String) throws -> String {
        let parts = generated.split(separator: "-").compactMap { Int($0) }
        try #require(parts.count == 3 && (1...12).contains(parts[1]), "\(generated) is not yyyy-MM-dd")
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
                      "October", "November", "December"]
        return "\(months[parts[1] - 1]) \(parts[2]), \(parts[0])"
    }

    /// The archival exports drawn from the whole series, each built as its view builds it, with the stamp of the file
    /// its figures came from.
    private static func exports() throws -> [(statement: AnalyticsProvenance, counted: Stamp)] {
        let entries = try testManifestEntries()
        let authority = try CollectionAuthorityIndex(contentsOf: try sourceExplorerShippedFile("collection-authority"))
        let usageIndex = try CollectionUsageIndex(contentsOf: try sourceExplorerShippedFile("collection-usage-index"))
        let external = try ExternalCitationIndex(contentsOf: try sourceExplorerShippedFile("external-citation-index"))
        let flowIndex = try ProvenanceFlowIndex(contentsOf: try sourceExplorerShippedFile("provenance-flow-index"))
        let usage = try stamp("collection-usage-index")
        let authorityDay = try stamp("collection-authority").generated
        // The authority records no count. Its generator runs before the usage index's, which reads it, and on their
        // shared day the usage index's count is the authority's too.
        let authorityStamp = Stamp(generated: authorityDay,
                                   volumes: authorityDay == usage.generated ? usage.volumes : nil)
        let externalStamp = try stamp("external-citation-index")
        let flowStamp = try stamp("provenance-flow-index")
        // As the app reads it: `CollectionAuthorityStore.seriesCount`.
        let authorityCount = authority.seriesCount(countedWith: usageIndex.seriesCount)
        let data = ArchivalCollectionsData.make(
            authority: authority.collections, usage: usageIndex, coverage: ArchivalVolumeCoverage.map(from: entries),
            external: external, labels: nil, subjectNumericLabels: nil, authorityCount: authorityCount)
        let band = ArchivalEraBand.all[1]
        let entriesById = Dictionary(entries.map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
        // As `ArchivalAnalyticsView.rankingCard` calls it, with the ranking's own count and day.
        let ranking = { (lens: ArchivalUnitLens, weight: ArchivalWeight) -> AnalyticsProvenance in
            let ranked = data.ranking(band: band, lens: lens, weight: weight, hidingUmbrella: true)
            return ArchivalAnalyticsExport.ranking(
                band: band, lens: lens, weight: weight, hiddenUmbrella: ranked.hiddenUmbrellaValue,
                unitsReached: ranked.unitsReached, bandVolumeCount: ranked.bandVolumeCount,
                noteCount: ranked.bandNoteCount, shownValue: ranked.shownValue,
                glossesWritten: ranked.rows.contains { $0.gloss != nil }, counted: ranked.seriesCount,
                umbrellaFlattensScale: ranked.hiddenUmbrellaFlattensScale, locale: host.locale)
        }
        return [
            (ranking(.namedCollections, .documents), usage),
            (ranking(.namedCollections, .volumes), authorityStamp),
            (ranking(.centralFileClasses, .documents), usage),
            (ranking(.centralFileClasses, .volumes), usage),
            (ranking(.namedCollections, .unprintedPointers), externalStamp),
            (ranking(.centralFileClasses, .unprintedPointers), externalStamp),
            (ArchivalAnalyticsExport.network(.byCounts(drawn: 6, strong: 20, partners: 40), counted: authorityCount,
                                             locale: host.locale), authorityStamp),
            (ArchivalAnalyticsExport.flows(title: "Flows", axisLabel: "Axis",
                                           data: ArchivalFlowsData.corpusWide(index: flowIndex, authority: authority),
                                           locale: host.locale), flowStamp),
            (ArchivalAnalyticsExport.flows(title: "Unprinted", axisLabel: "Axis",
                                           data: ArchivalFlowsData.corpusWideExternal(
                                            index: external, authority: authority, entriesById: entriesById),
                                           locale: host.locale), externalStamp),
            (ArchivalAnalyticsExport.collectionTimeline(collectionName: "Whitman File", counted: authorityCount,
                                                        locale: host.locale), authorityStamp),
        ]
    }

    @Test("Each names how many volumes its data file counted, and the day it counted them")
    func namesTheCountAndTheDay() throws {
        for (statement, counted) in try Self.exports() {
            let corpus = statement.corpusCaveat(for: Self.host)
            let volumes = try #require(counted.volumes, "\(statement.figureTitle): the file names no count")
            let day = try Self.day(counted.generated)
            #expect(corpus.contains(CountCopy.volumes(volumes, locale: Self.host.locale)),
                    "\(statement.figureTitle) does not name the volumes counted: \(corpus)")
            #expect(corpus.contains("counted on \(day)"), "\(statement.figureTitle) does not name \(day): \(corpus)")
            #expect(corpus.contains("whole published FRUS series"), "\(statement.figureTitle): \(corpus)")
        }
    }

    @Test("No other line of them claims the whole series without the day")
    func noUndatedClaimElsewhere() throws {
        for (statement, _) in try Self.exports() {
            for caveat in statement.extraCaveats {
                for phrase in ["whole series", "whole published series", "volumes in the series"] {
                    #expect(!caveat.contains(phrase), "\(statement.figureTitle) says \"\(phrase)\": \(caveat)")
                }
            }
        }
    }

    @Test("The day is the file's own calendar day in every time zone")
    func theDayHoldsInEveryZone() throws {
        let counted = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 553))
        for identifier in ["Pacific/Honolulu", "America/Los_Angeles", "America/New_York", "UTC", "Europe/London",
                           "Asia/Tokyo", "Pacific/Kiritimati"] {
            let zone = try #require(TimeZone(identifier: identifier))
            #expect(counted.dayText(locale: Self.host.locale, timeZone: zone) == "October 20, 2026", "\(identifier)")
        }
        // The trap the rule is written against (#1326): the stamp read as an instant, midnight in UTC, is the 19th
        // in Honolulu.
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withFullDate]
        let instant = try #require(parser.date(from: "2026-10-20"))
        let honolulu = try #require(TimeZone(identifier: "Pacific/Honolulu"))
        let naive = Date.FormatStyle(date: .long, time: .omitted, locale: Self.host.locale,
                                     calendar: Calendar(identifier: .gregorian), timeZone: honolulu).format(instant)
        #expect(naive == "October 19, 2026")
    }

    @Test("A stamp that is not a calendar day, or counts no volume, names nothing")
    func aStampThatIsNotADayNamesNothing() throws {
        for generated in ["", "2026-1-5", "20261020", "2026-10-20T00:00:00Z", "2026-02-30", "2026-13-01",
                          "2026-00-10", "2026-10-00", "-2026-10-20", "\u{FF12}\u{FF10}\u{FF12}\u{FF16}-10-20"] {
            #expect(AnalyticsProvenance.SeriesCount(generated: generated, volumes: 553) == nil, "\(generated)")
        }
        #expect(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 0) == nil)
        #expect(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: -1) == nil)
        let leapDay = try #require(AnalyticsProvenance.SeriesCount(generated: "2028-02-29", volumes: 1))
        #expect(leapDay.dayText(locale: Self.host.locale) == "February 29, 2028")
    }

    @Test("With no count and day, a whole-series archival export claims no whole series")
    func undatedClaimsNoWholeSeries() {
        let band = ArchivalEraBand.all[1]
        let flows = ArchivalFlowsData(
            focus: nil, focusCategory: nil, endpoints: [], allEndpoints: [], totalReferences: 100,
            sameUnitReferences: 0, topPairs: [], footnoteShare: 0.953, volumesWithEdges: 254, volumesScanned: 553,
            classBetweenReferences: 4_663, classBetweenPairs: 2_730, volumesBetweenCollections: 240)
        let statements = [
            ArchivalAnalyticsExport.ranking(band: band, lens: .namedCollections, weight: .volumes, hiddenUmbrella: nil,
                                            unitsReached: 753, bandVolumeCount: 120, locale: Self.host.locale),
            ArchivalAnalyticsExport.network(.byCounts(drawn: 6, strong: 20, partners: 40), locale: Self.host.locale),
            ArchivalAnalyticsExport.flows(title: "Flows", axisLabel: "Axis", data: flows, locale: Self.host.locale),
            ArchivalAnalyticsExport.collectionTimeline(collectionName: "Whitman File", locale: Self.host.locale),
        ]
        for statement in statements {
            let corpus = statement.corpusCaveat(for: Self.host)
            #expect(corpus == Self.undated, "\(statement.figureTitle): \(corpus)")
            #expect(!corpus.contains("whole") && !corpus.contains("only the"), "\(statement.figureTitle): \(corpus)")
        }
    }

    @Test("A ranking names the file its lens and weight read")
    func aRankingNamesItsFile() throws {
        let usageIndex = try CollectionUsageIndex(contentsOf: try sourceExplorerShippedFile("collection-usage-index"))
        let external = try ExternalCitationIndex(contentsOf: try sourceExplorerShippedFile("external-citation-index"))
        let usage = try #require(usageIndex.seriesCount)
        let pointers = try #require(external.seriesCount)
        // A count no shipped file holds, so the authority's is told from the usage index's.
        let authority = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-19", volumes: 551))
        let data = ArchivalCollectionsData.make(authority: [], usage: usageIndex, coverage: [:], external: external,
                                                labels: nil, subjectNumericLabels: nil, authorityCount: authority)
        #expect(data.seriesCount(lens: .namedCollections, weight: .documents) == usage)
        #expect(data.seriesCount(lens: .namedCollections, weight: .volumes) == authority)
        #expect(data.seriesCount(lens: .namedCollections, weight: .unprintedPointers) == pointers)
        #expect(data.seriesCount(lens: .centralFileClasses, weight: .documents) == usage)
        #expect(data.seriesCount(lens: .centralFileClasses, weight: .volumes) == usage)
        #expect(data.seriesCount(lens: .centralFileClasses, weight: .unprintedPointers) == pointers)
        for weight in ArchivalWeight.allCases {
            let ranked = data.ranking(band: ArchivalEraBand.all[1], lens: .namedCollections, weight: weight,
                                      hidingUmbrella: true)
            #expect(ranked.seriesCount == data.seriesCount(lens: .namedCollections, weight: weight), "\(weight)")
        }
        // With no files, no ranking names one.
        let none = ArchivalCollectionsData.make(authority: [], usage: nil, coverage: [:], external: nil, labels: nil,
                                                subjectNumericLabels: nil)
        for lens in ArchivalUnitLens.allCases {
            for weight in ArchivalWeight.allCases {
                #expect(none.seriesCount(lens: lens, weight: weight) == nil, "\(lens), \(weight)")
            }
        }
    }

    @Test("The authority takes the usage index's count only when the two were counted on the same day")
    func theAuthorityNeedsTheUsageIndexsDay() throws {
        let authority = try CollectionAuthorityIndex(contentsOf: try sourceExplorerShippedFile("collection-authority"))
        let day = try Self.stamp("collection-authority").generated
        let sameDay = try #require(AnalyticsProvenance.SeriesCount(generated: day, volumes: 553))
        #expect(authority.seriesCount(countedWith: sameDay) == sameDay)
        let otherDay = try #require(AnalyticsProvenance.SeriesCount(
            generated: day == "2000-01-01" ? "2000-01-02" : "2000-01-01", volumes: 553))
        #expect(authority.seriesCount(countedWith: otherDay) == nil)
        #expect(authority.seriesCount(countedWith: nil) == nil)
    }
}

// MARK: - WholeSeriesDayTests

/// An export that says its figures cover the whole series names the day that was so (row L118, the owner's answers 261
/// and 263, under answer 260's rule).
///
/// The owner's rule (answer 260): "Because the scope of the series evolves as new volumes are published, claims to
/// represent "the whole series" are only valid when accompanied with a date." Answer 261 ("Fix in L118") brings About
/// the Series under it, with the right count; answer 263 ("Date online check") dates a count of the volumes FRUS
/// Explorer offers by the day it read the live listing of published volumes.
///
/// - The four exports counted from the device's index, and Your library, claim the whole series only with the day FRUS
///   Explorer checked online. A device that holds every volume this version offers, and has not checked, names those
///   volumes; Your library's Scope names them where it named "the series".
/// - About the Series' production and geography count the volumes FRUS Explorer offers, under the same rule. Its
///   administration profiles and source provenance name the count and the day of their own bundled files, and source
///   provenance names that day once, and calls no scope's volumes with source notes the whole catalog (Copy-1's
///   finding 2: "all 523", "all 27" and "all 327 cataloged volumes of the series").
///
/// The first five tests were shown failing at `83eed64e`, written against its API (decision 183): 5 tests in 1 suite
/// failed with 48 issues. With the fix they call the new API and assert what they asserted. The cases that need the
/// time FRUS Explorer read the live listing could not be shown failing first, since the base kept none: checked online
/// and complete, checked online with a published volume this version does not offer, and the reader's day of the
/// check. The rest hold every case answer 263 names, a placeholder under 20,000 bytes, and a file with no day.
///
/// Version history:
///   1.0 — 2026-12-06 (row L118, answers 261 and 263): initial implementation, failing at `83eed64e`
///   1.1 — 2026-12-06 (row L118, answers 261 and 263): the fix's API — production and geography take the catalog and
///          the live listing, administration profiles and source provenance their file's count and day — and every
///          case answer 263 names, checked online or not, complete or not
@Suite("An export that claims the whole series names the day")
struct WholeSeriesDayTests {

    /// A host in American English, in UTC, as the proofs are written.
    private static let host: AnalyticsProvenance.Host = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return AnalyticsProvenance.Host(appVersion: "1.1", locale: Locale(identifier: "en_US"), calendar: calendar,
                                        timeZone: calendar.timeZone)
    }()

    /// A reader's archival profile, for the Your Library export.
    private static let profile = ArchivalLibraryProfile(
        noteCount: 1_200, volumeCount: 3, composition: [], bands: [], collections: [], centralFileNoteCount: 300,
        unresolvedCollectionNoteCount: 40)

    /// The months as an American reader reads them.
    private static let months = ["January", "February", "March", "April", "May", "June", "July", "August",
                                 "September", "October", "November", "December"]

    /// Whether a line claims to cover the whole series, or all of its volumes.
    private static func claimsTheSeries(_ line: String) -> Bool {
        ["whole FRUS series", "whole published FRUS series", "volumes of the series", "volumes in the series"]
            .contains { line.contains($0) }
    }

    /// Whether a line names the day the series was checked online or counted, written for an American reader.
    private static func namesItsDay(_ line: String) -> Bool {
        ["as checked online on ", "as counted on "].contains { lead in months.contains { line.contains(lead + $0 + " ") } }
    }

    /// A bundled file's `generated` day as an American reader reads it, built from the stamp's own digits, so no time
    /// zone can move it.
    private static func day(_ generated: String) throws -> String {
        let parts = generated.split(separator: "-").compactMap { Int($0) }
        try #require(parts.count == 3 && (1...12).contains(parts[1]), "\(generated) is not yyyy-MM-dd")
        return "\(months[parts[1] - 1]) \(parts[2]), \(parts[0])"
    }

    /// A bundled file of About the Series, by name.
    private static func seriesFile(_ name: String) throws -> URL {
        try #require(appBundledURL(forResource: name, withExtension: "json"), "\(name).json is not bundled")
    }

    /// When FRUS Explorer read the live listing, where a test has it read: noon UTC on December 6, 2026.
    private static let checked = ExportCorpusStatementTests.checked

    /// The sentence a device's export prints when its volumes cover neither the series as checked nor every volume this
    /// version offers, as it did before L118.
    private static func deviceSentence(_ count: Int) -> String {
        "Corpus: counts cover only the \(count.formatted(.number.locale(host.locale))) volumes indexed on this device, not the entire FRUS series."
    }

    /// How FRUS Explorer last read the live listing, for production's and geography's exports.
    private enum ListingRead {
        /// Not read: offline since launch, or every read failed.
        case notRead
        /// Read at ``checked``: it named every volume this version offers, and `since` published since this version.
        case read(since: Set<String>)
    }

    /// One of About the Series' exports: its dashboard, its scope and its statement.
    private struct SeriesExport {
        /// "production", "geography", "provenance" or "administration".
        let dashboard: String
        /// The scope's label, or `nil` for the whole series.
        let scope: String?
        /// The statement, as the dashboard builds it.
        let statement: AnalyticsProvenance
    }

    /// The first chart of each of About the Series' four dashboards, for the whole series and the proofs' two scopes,
    /// built from the bundled files as the dashboards and the proofs build them.
    private static func seriesExports(_ read: ListingRead = .notRead) throws -> [SeriesExport] {
        let entries = try testManifestEntries()
        let provenanceIndex = try SourceProvenanceIndex(contentsOf: try seriesFile("source-provenance-index"))
        let administrations = try AdministrationProfilesIndex(contentsOf: try seriesFile("administration-profiles-index"))
        let subjects = try JSONDecoder().decode(DocumentSubjectIndex.self,
                                                from: Data(contentsOf: try seriesFile("document-subject-index")))
        let catalogued = Set(entries.map(\.volumeId))
        let listing: AnalyticsProvenance.SeriesCatalog.Listing? = switch read {
        case .notRead: nil
        case let .read(since): .init(publishedVolumeIds: catalogued.union(since), readAt: checked)
        }
        let catalog = AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: catalogued, listing: listing)
        let kennedy = Set(entries.filter { $0.subseries == "1961-63" }.map(\.volumeId))
        let subject = ScopeFacets.volumeIds(forCategory: "Arms Control and Disarmament", subcategory: "Nuclear Weapons",
                                            resolvedByVolume: subjects.subjectsByVolume).intersection(catalogued)
        let scopes: [(label: String?, ids: Set<String>?)] = [(nil, nil), ("1961-63", kennedy),
                                                              ("Arms Control and Disarmament · Nuclear Weapons", subject)]
        var exports: [SeriesExport] = []
        for scope in scopes {
            exports.append(SeriesExport(dashboard: "production", scope: scope.label, statement:
                SeriesAnalyticsExport.production(figureTitle: "Publication lag over time", axisLabel: "A",
                                                 scopeLabel: scope.label, yearRange: 1861...2026,
                                                 catalog: catalog, locale: host.locale, timeZone: host.timeZone)))
            exports.append(SeriesExport(dashboard: "geography", scope: scope.label, statement:
                SeriesAnalyticsExport.geography(figureTitle: "Regional emphasis over time", axisLabel: "A",
                                                scopeLabel: scope.label, yearRange: 1861...1993,
                                                catalog: catalog, locale: host.locale, timeZone: host.timeZone)))
            let provenance = SourceProvenanceData(index: provenanceIndex, scopeVolumeIds: scope.ids)
            exports.append(SeriesExport(dashboard: "provenance", scope: scope.label, statement:
                SeriesAnalyticsExport.provenance(figureTitle: "Archival provenance over time", axisLabel: "A",
                                                 scopeLabel: scope.label, yearRange: nil,
                                                 counted: provenance.seriesCount,
                                                 noteCount: provenance.totalSourceNotes, hiddenCategories: [],
                                                 locale: host.locale)))
            let administration = AdministrationProfilesData(index: administrations, includeEditorialNotes: false,
                                                            scopeVolumeIds: scope.ids)
            exports.append(SeriesExport(dashboard: "administration", scope: scope.label, statement:
                SeriesAnalyticsExport.administration(figureTitle: "Documents per administration", axisLabel: "A",
                                                     scopeLabel: scope.label, yearRange: 1861...2026,
                                                     counted: administration.seriesCount,
                                                     includesEditorialNotes: false, locale: host.locale)))
        }
        return exports
    }

    @Test("A device export claims the whole series only with the day it checked online, and otherwise names what this version offers")
    func deviceExportsDateTheirClaim() {
        // Every volume this version offers is indexed, and FRUS Explorer has not read the live listing.
        for statement in ExportCorpusStatementTests.deviceStatements(.device(indexed: 553, of: 553)) {
            let corpus = statement.corpusCaveat(for: Self.host)
            #expect(!Self.claimsTheSeries(corpus) || Self.namesItsDay(corpus), "\(statement.figureTitle): \(corpus)")
            #expect(corpus.contains("all 553 volumes this version of FRUS Explorer offers"),
                    "\(statement.figureTitle): \(corpus)")
        }
    }

    @Test("Your library's Scope names the volumes FRUS Explorer offers, not the series")
    func libraryScopeNamesWhatFRUSExplorerOffers() {
        let library = ArchivalAnalyticsExport.library(title: "Where your documents come from", axisLabel: "A",
                                                      profile: Self.profile, indexedVolumes: .device(indexed: 3, of: 553))
        let scope = library.extraCaveats.first { $0.hasPrefix("Scope:") } ?? ""
        #expect(scope.contains("out of the 553 volumes FRUS Explorer offers"), "\(scope)")
        #expect(!Self.claimsTheSeries(scope), "\(scope)")
    }

    @Test("About the Series claims the whole series only with a day")
    func aboutTheSeriesDatesItsClaims() throws {
        for export in try Self.seriesExports() {
            for line in [export.statement.corpusCaveat(for: Self.host)] + export.statement.extraCaveats {
                #expect(!Self.claimsTheSeries(line) || Self.namesItsDay(line),
                        "\(export.dashboard), \(export.scope ?? "the whole series"): \(line)")
            }
        }
    }

    @Test("Production and geography say they come from the volumes FRUS Explorer offers, not a data file")
    func productionAndGeographyNameWhatTheyCount() throws {
        for export in try Self.seriesExports() where ["production", "geography"].contains(export.dashboard) {
            let corpus = export.statement.corpusCaveat(for: Self.host)
            #expect(!corpus.contains("data file"), "\(export.dashboard), \(export.scope ?? "the whole series"): \(corpus)")
            #expect(corpus.contains("553 volumes") && corpus.contains("FRUS Explorer offers"),
                    "\(export.dashboard), \(export.scope ?? "the whole series"): \(corpus)")
        }
    }

    @Test("Administration profiles and source provenance name their file's count and day once, and the right count")
    func seriesFilesNameTheirCountAndDay() throws {
        let administrationDay = try Self.day(
            try AdministrationProfilesIndex(contentsOf: try Self.seriesFile("administration-profiles-index")).generated)
        let provenanceIndex = try SourceProvenanceIndex(contentsOf: try Self.seriesFile("source-provenance-index"))
        let provenanceDay = try Self.day(provenanceIndex.generated)
        let withNotes = CountCopy.volumes(provenanceIndex.volumesCovered, locale: Self.host.locale)
        for export in try Self.seriesExports() {
            let corpus = export.statement.corpusCaveat(for: Self.host)
            let lines = [corpus] + export.statement.extraCaveats
            let situation = "\(export.dashboard), \(export.scope ?? "the whole series")"
            switch export.dashboard {
            case "administration":
                #expect(corpus.contains("553 volumes") && corpus.contains("as counted on \(administrationDay)"),
                        "\(situation): \(corpus)")
            case "provenance":
                // The file's day, once: in the corpus line, and in no other line in any form.
                #expect(corpus.contains("as counted on \(provenanceDay)"), "\(situation): \(corpus)")
                #expect(lines.filter { $0.contains(provenanceDay) || $0.contains(provenanceIndex.generated) }.count == 1,
                        "\(situation): \(lines.joined(separator: "\n"))")
                // The volumes whose documents carry source notes, the file's, named as what they are.
                #expect(corpus.contains(withNotes) && corpus.contains("source notes"), "\(situation): \(corpus)")
                #expect(!lines.contains { $0.contains("cataloged volumes of the series") },
                        "\(situation): \(lines.joined(separator: "\n"))")
            default:
                break
            }
        }
    }

    // MARK: Every case of answer 263

    @Test("Checked online and complete: the whole series, with the reader's day of the check")
    func checkedOnlineAndComplete() {
        let device = AnalyticsProvenance.IndexedVolumes.device(indexed: 553, of: 553, checkedAt: Self.checked)
        for statement in ExportCorpusStatementTests.deviceStatements(device) {
            let corpus = statement.corpusCaveat(for: Self.host)
            #expect(Self.claimsTheSeries(corpus) && Self.namesItsDay(corpus), "\(statement.figureTitle): \(corpus)")
            #expect(corpus == "Corpus: counts cover the whole FRUS series as checked online on December 6, 2026. All 553 published volumes are indexed on this device.",
                    "\(statement.figureTitle)")
        }
        // Your library's Scope names the volumes FRUS Explorer offers whether it checked or not.
        let checkedLibrary = ArchivalAnalyticsExport.library(title: "Where your documents come from", axisLabel: "A",
                                                             profile: Self.profile, indexedVolumes: device,
                                                             locale: Self.host.locale)
        #expect(checkedLibrary.extraCaveats.contains("Scope: counted from what you have indexed on this device. That is 1,200 source notes across the 3 indexed volumes that carry them, out of the 553 volumes FRUS Explorer offers."),
                "\(checkedLibrary.extraCaveats)")
    }

    @Test("Checked online and incomplete, a published volume this version does not offer included: only the device's volumes")
    func checkedOnlineAndIncomplete() {
        let cases: [(AnalyticsProvenance.IndexedVolumes, Int)] = [
            // One volume this version offers is not indexed.
            (.device(indexed: 552, of: 553, checkedAt: Self.checked), 552),
            // Every volume this version offers is indexed, and the listing names one published since this version,
            // which it cannot download.
            (.device(indexed: 553, of: 553, checkedAt: Self.checked, published: 554), 553),
        ]
        for (device, held) in cases {
            for statement in ExportCorpusStatementTests.deviceStatements(device) {
                #expect(statement.corpusCaveat(for: Self.host) == Self.deviceSentence(held), "\(statement.figureTitle)")
            }
        }
    }

    @Test("Offline and complete: every volume this version offers, and that FRUS Explorer could not check online")
    func offlineAndComplete() {
        for statement in ExportCorpusStatementTests.deviceStatements(.device(indexed: 553, of: 553)) {
            #expect(statement.corpusCaveat(for: Self.host)
                    == "Corpus: counts cover all 553 volumes this version of FRUS Explorer offers, and every one is indexed on this device. FRUS Explorer could not check online for volumes published since this version.",
                    "\(statement.figureTitle)")
        }
    }

    @Test("Offline and incomplete: only the device's volumes")
    func offlineAndIncomplete() {
        for statement in ExportCorpusStatementTests.deviceStatements(.device(indexed: 552, of: 553)) {
            #expect(statement.corpusCaveat(for: Self.host) == Self.deviceSentence(552), "\(statement.figureTitle)")
        }
    }

    @Test("A listing file under 20,000 bytes is a placeholder, not a published volume")
    func placeholderIsNotPublished() throws {
        let entries = try testManifestEntries()
        let offered = Set(entries.map(\.volumeId))
        // The listing as GitHub's contents API answers it: every volume this version offers, a placeholder for a volume
        // not yet published, and a file that is not a volume.
        func listing(placeholderBytes: Int) throws -> [GitHubLiveEntry] {
            var files: [[String: Any]] = entries.map {
                ["name": $0.filename, "size": $0.sizeBytes, "download_url": "https://example.invalid/\($0.filename)",
                 "sha": "0"]
            }
            files.append(["name": "frus2099-01.xml", "size": placeholderBytes,
                          "download_url": "https://example.invalid/frus2099-01.xml", "sha": "0"])
            files.append(["name": "README.md", "size": 50_000, "download_url": "https://example.invalid/README.md",
                          "sha": "0"])
            return try GitHubLiveEntry.volumes(inListing: try JSONSerialization.data(withJSONObject: files))
        }
        func coverage(placeholderBytes: Int) throws -> AnalyticsProvenance.SeriesCoverage? {
            let listed = ManifestDiffResult.diff(bundled: entries, live: try listing(placeholderBytes: placeholderBytes))
                .listedVolumeIds
            return AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: offered,
                                                     listing: .init(publishedVolumeIds: listed, readAt: Self.checked))
                .coverage(of: offered)
        }
        // A placeholder under the floor is no published volume, so a device holding every volume offered is complete.
        #expect(try coverage(placeholderBytes: 4_213) == .wholeSeries(volumes: offered.count, checkedAt: Self.checked))
        #expect(try coverage(placeholderBytes: 19_999) == .wholeSeries(volumes: offered.count, checkedAt: Self.checked))
        // The limit: a placeholder that grew to the floor reads as published, and the complete device as incomplete,
        // never the reverse.
        #expect(try coverage(placeholderBytes: 20_000) == nil)
    }

    @Test("The day of the check is the reader's calendar day of the moment, with no time")
    func theCheckedDayIsTheReadersDay() throws {
        // 03:00 UTC on December 6, 2026: the evening of December 5 in Honolulu.
        let early = Date(timeIntervalSince1970: 1_796_526_000)
        let statement = AnalyticsProvenance(figureTitle: "F", axisLabel: "A", indexedVolumeCount: 553,
                                            seriesCoverage: .wholeSeries(volumes: 553, checkedAt: early))
        for (identifier, day) in [("Pacific/Honolulu", "December 5, 2026"), ("UTC", "December 6, 2026"),
                                  ("Asia/Tokyo", "December 6, 2026")] {
            let zone = try #require(TimeZone(identifier: identifier))
            let host = AnalyticsProvenance.Host(appVersion: "1.1", locale: Locale(identifier: "en_US"), timeZone: zone)
            #expect(statement.corpusCaveat(for: host).contains("as checked online on \(day)."), "\(identifier)")
            #expect(AnalyticsProvenance.dayText(of: early, locale: host.locale, timeZone: zone) == day, "\(identifier)")
        }
    }

    @Test("Production and geography claim the whole series only with the day FRUS Explorer checked it online")
    func productionAndGeographyFollowTheCheck() throws {
        let tail = "They do not depend on which volumes you have indexed on this device, and they are available before you download anything."
        let cases: [(ListingRead, String)] = [
            (.notRead, "Corpus: these figures come from all 553 volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. \(tail)"),
            (.read(since: []), "Corpus: these figures come from the whole FRUS series as checked online on December 6, 2026, all 553 published volumes. \(tail)"),
            (.read(since: ["frus2099-01"]), "Corpus: these figures come from only the 553 volumes this version of FRUS Explorer offers, not the entire FRUS series as checked online on December 6, 2026. \(tail)"),
        ]
        for (read, sentence) in cases {
            for export in try Self.seriesExports(read) where ["production", "geography"].contains(export.dashboard) {
                #expect(export.statement.corpusCaveat(for: Self.host) == sentence,
                        "\(export.dashboard), \(export.scope ?? "the whole series")")
            }
        }
    }

    @Test("A series file with no count or no day claims no whole series")
    func undatedSeriesFileClaimsNothing() {
        let statements = [
            SeriesAnalyticsExport.provenance(figureTitle: "F", axisLabel: "A", scopeLabel: nil, yearRange: nil,
                                             counted: nil, noteCount: 0, hiddenCategories: [], locale: Self.host.locale),
            SeriesAnalyticsExport.administration(figureTitle: "F", axisLabel: "A", scopeLabel: nil,
                                                 yearRange: 1861...2026, counted: nil, includesEditorialNotes: false,
                                                 locale: Self.host.locale),
        ]
        for statement in statements {
            let corpus = statement.corpusCaveat(for: Self.host)
            #expect(corpus == SeriesAnalyticsExport.undatedCorpusStatement)
            #expect(!Self.claimsTheSeries(corpus), "\(corpus)")
        }
        // No file names nothing; a stamp that is not a calendar day names nothing, and nor does no count.
        #expect(SourceProvenanceData(index: nil).seriesCount == nil)
        #expect(AnalyticsProvenance.SeriesCount(generated: "2026-10-10T00:00:00Z", volumes: 523) == nil)
        #expect(AnalyticsProvenance.SeriesCount(generated: "2026-10-10", volumes: 0) == nil)
    }

    @Test("About the Series' counted day is its file's calendar day in every zone")
    func countedDayIsTheFilesInEveryZone() throws {
        let provenance = try SourceProvenanceIndex(contentsOf: try Self.seriesFile("source-provenance-index"))
        let administrations = try AdministrationProfilesIndex(
            contentsOf: try Self.seriesFile("administration-profiles-index"))
        let counts = [
            (try #require(SourceProvenanceData(index: provenance).seriesCount), provenance.generated),
            (try #require(AdministrationProfilesData(index: administrations, includeEditorialNotes: false).seriesCount),
             administrations.generated),
        ]
        for (counted, generated) in counts {
            let day = try Self.day(generated)
            for identifier in ["Pacific/Honolulu", "UTC", "Pacific/Kiritimati"] {
                let zone = try #require(TimeZone(identifier: identifier))
                #expect(counted.dayText(locale: Self.host.locale, timeZone: zone) == day, "\(generated) in \(identifier)")
            }
        }
    }
}

#if canImport(Darwin)

// MARK: - ExportProofTests

/// The export proofs (row Copy-1): each export built on `AnalyticsProvenance`, written as a reader gets it, under a
/// fixed host, to `Docs/EditableContent/Proofs/`.
///
/// A test per proof file builds that file's situations from the bundled files, calls the builders the app calls with
/// what the screen passes them, and compares the text with the committed proof (`ExportProof.check`). Every builder is
/// the kit's and is called directly, the four views' since row Copy-1b. The titles and axis labels a view passes a
/// builder are the app's strings, which come from `ExportProofAppStrings`; Xcode's run holds that table to the app's
/// literals (`ExportProofAppStringsTests`).
///
/// What a test cannot read from a bundled file it takes as given, and its proof's head says so: the counts the
/// device's own index answers, the ranks the graph's figure names, which the app picks by measuring its font, the width
/// of a region's name on the map's figure, for the same reason, and the reader's choices on screen.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1): initial implementation
///   1.1 — 2026-12-05 (row Copy-1b): Corpus, Cross-Reference and Person Analytics' statements and the Word Cloud's
///          statement and caption are the kit's builders (`CorpusAnalyticsExport`, `CrossReferenceAnalyticsExport`,
///          `PersonAnalyticsExport`, `WordCloudAnalyticsExport`), which the tests call where they copied the views'
///          wiring (the owner's answer 232); each proof reads its builder's file for its strings
///   1.2 — 2026-12-06 (row L118): the proofs' device is its volumes set against the catalog the app reads
///          (`indexedVolumes`), so the Word Cloud's complete library says it covers the whole series, and the archival
///          whole-series exports pass no count of the device's
///   1.3 — 2026-12-06 (row L118, the owner's answer 260): the archival whole-series exports pass the count and the
///          day of the file each was read from, as the views do
///   1.4 — 2026-12-06 (row L118, the owner's answers 261 and 263): the proofs' device read the live listing on the day
///          of the export (`seriesCatalog`), and the Word Cloud and About the Series' production each show a device
///          that could not check online beside it; administration profiles and source provenance pass their file's
///          count and day
///   1.5 — 2026-12-06 (row Copy-2a, the owner's answer 266): the Word Cloud's corpus scope is titled "All Indexed
///          Volumes", where "Entire Corpus" read as the whole series
///   1.6 — 2026-12-08 (row Copy-4, the owner's answers 306 and 308): a fourth situation for the three maps, a
///          collection of 24 documents, drawn as markers on both figures, with the chronology under the era lens
///   1.7 — 2026-12-09 (row Copy-5, decision 637): proofs of two surfaces that are not figures, the trip packet and
///          a collection's generated blocks
///   1.8 — 2026-12-13 (row L126, the owner's answer 567): figures of part of the map and of part of the graph, each
///          framed as the app frames it, with the lines that only a figure's method holds
///   1.9 — 2026-12-17 (row L134, #2228): an eighth situation of the generated blocks, the Persons Index's row where its
///          rule leaves no one, over R12's collection of four documents
///   1.10 — 2026-12-21 (row L169, the owner's answer 728): the cross-references' method says its markers are on the
///         graph
///   1.11 — 2026-12-28 (row L182, the owner's answer 930): a third situation of the trip packet, the National Archives' records by
///         series, with their boxes
///   1.12 — 2026-12-29 (row L189, #2380): the map's figure measures its regions' names, as the app's does, so a president's
///         term, a scope of volumes and a range of dates each name one region fewer
///   1.13 — 2026-12-31 (row L193, the owner's answers 1044 to 1049): a ninth situation of the generated blocks, a collection
///         across volumes, without numbers of its own and with them; and the Note's four telegrams have the contents list's
///         numbers, 1 to 4, as the app gives them, where they had their volume's
@Suite("Export proofs: an export's finished text under a fixed host")
struct ExportProofTests {

    // Each proof reads the strings of the files its export is built from, and no others: a value two features share,
    // such as "Documents", is then listed with its own feature's keys alone.

    /// The kit's files every export's strings come from: the statement, the sources and the counts.
    private static let statementFiles = ["FRUSCoreKit/Analytics/Export/AnalyticsProvenance.swift",
                                         "FRUSCoreKit/Provenance/", "FRUSCoreKit/Models/CountCopy.swift"]
    /// The semantic map's own files, which the series' maps share for their scopes and lenses.
    private static let semanticMapOwnFiles = ["FRUSCoreKit/Semantic/SemanticMapCapture.swift",
                                              "FRUSCoreKit/Semantic/SemanticMapLens.swift",
                                              "FRUSCoreKit/Semantic/SemanticMapMarkers.swift",
                                              "FRUSCoreKit/Semantic/SemanticMapSlice.swift"]
    /// The kit's files the semantic map's strings come from.
    private static let semanticMapFiles = statementFiles + semanticMapOwnFiles
        + ["FRUSCoreKit/Semantic/SemanticMapExport.swift"]
    /// The kit's files the series' two maps' strings come from.
    private static let seriesMapFiles = statementFiles + semanticMapOwnFiles
        + ["FRUSCoreKit/Semantic/SeriesMapsExport.swift", "FRUSCoreKit/Semantic/SemanticMapExport.swift"]
    /// The kit's files About the Series' strings come from.
    private static let seriesFiles = statementFiles
        + ["FRUSCoreKit/Analytics/Export/ChartInspectorAdapters.swift",
           "FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift", "FRUSCoreKit/Analytics/Series/"]
    /// The kit's files Archival Analytics' strings come from.
    private static let archivalFiles = statementFiles
        + ["FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift", "FRUSCoreKit/Analytics/Archival/",
           "FRUSCoreKit/Analytics/DecimalClassLabelTable.swift", "FRUSCoreKit/Analytics/DecimalFileNames.swift",
           "FRUSCoreKit/Analytics/SubjectNumericLabelTable.swift"]
    /// The kit's files the strings of Corpus, Cross-Reference and Person Analytics' charts come from.
    private static let analyticsFiles = statementFiles
        + ["FRUSCoreKit/Analytics/Export/AnalyticsChartTables.swift", "FRUSCoreKit/Analytics/AnalyticsChartAxis.swift",
           "FRUSCoreKit/Analytics/AnalyticsValueUnit.swift", "FRUSCoreKit/Analytics/OccurrenceAvailability.swift"]
    /// The kit's files Corpus Analytics' strings come from.
    private static let corpusFiles = analyticsFiles
        + ["FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport.swift", "FRUSCoreKit/Analytics/Export/CorpusAnalyticsExport+CountedSet.swift",
           "FRUSCoreKit/Semantic/SemanticMapExport.swift", "FRUSCoreKit/Search/SearchScopeSignature.swift"]
    /// The kit's files Cross-Reference Analytics' strings come from.
    private static let crossReferenceFiles = analyticsFiles
        + ["FRUSCoreKit/Analytics/Export/CrossReferenceAnalyticsExport.swift"]
    /// The kit's files Person Analytics' strings come from.
    private static let personFiles = analyticsFiles
        + ["FRUSCoreKit/Analytics/PersonAnalyticsMath.swift", "FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift"]

    /// A map figure's plate in points: the figure canvas's width less its margins, by 900
    /// (`AnalyticsFigureExporter.defaultWidth - 56`, which Xcode's run checks).
    private static let figureSize = CGSize(width: 1_144, height: 900)

    /// The volumes the proofs' device has indexed: the working corpus's three.
    private static var indexedVolumeCount: Int { ExportProofSituations.indexedVolumeIDs.count }

    /// The catalog the app sets a device against, read as the app reads it before the live listing: the bundled
    /// manifest's volumes of 20,000 bytes or more (`AppState.catalogedVolumeIds`, which `ExportProofAppStrings.facts`
    /// holds), all 553 of them. Row L118.
    private static let catalogedVolumeIds: Set<String> =
        Set(((try? testManifestEntries()) ?? []).filter { $0.sizeBytes >= 20_000 }.map(\.volumeId))

    /// The series as the proofs' device last checked it: the catalog, and the live listing read on the day of the
    /// export, when it named every cataloged volume (`AppState.seriesCatalog`, the owner's answer 263).
    private static var seriesCatalog: AnalyticsProvenance.SeriesCatalog {
        AnalyticsProvenance.SeriesCatalog(
            offeredVolumeIds: catalogedVolumeIds,
            listing: .init(publishedVolumeIds: catalogedVolumeIds, readAt: ExportProof.exportDate))
    }

    /// The catalog on a device that has not read the live listing since it launched: offline, or every read failed.
    private static var offlineCatalog: AnalyticsProvenance.SeriesCatalog {
        AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: catalogedVolumeIds, listing: nil)
    }

    /// The proofs' device, its three volumes set against the series as it last checked it, as a view passes
    /// `appState.indexedVolumes`.
    private static var indexedVolumes: AnalyticsProvenance.IndexedVolumes {
        AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: ExportProofSituations.indexedVolumeIDs,
                                           catalog: seriesCatalog)
    }

    /// The year range Corpus, Cross-Reference and Person Analytics open with: the series' first year to the last
    /// year of its last subseries, 1989–92 (`seedDefaultYearRange()`, `ManifestStore.corpusDateRange`).
    private static let analyticsYears = 1861...1992

    // MARK: The map family

    @Test("The semantic map: its figure and its regions CSV")
    func semanticMap() throws {
        let shared = try ExportProofSituations()
        let index = shared.map.mapIndex
        let vectors = shared.map.map
        let positions = (0..<vectors.documentCount).map { row -> SIMD2<Int16> in
            let placement = vectors.placement(at: row)
            return SIMD2<Int16>(placement?.x ?? 0, placement?.y ?? 0)
        }
        let whole = SemanticMapCamera(centre: SIMD2<Float>(0, 0), halfExtent: Float(vectors.gridExtent))
        var document = ExportProofDocument(
            title: "the semantic map",
            intro: [
                "What a reader gets from the semantic map's Export menu: the figure, whose plate is the text printed under the picture, and the regions CSV, whose preamble heads the file. Each is shown in four situations, with the map colored by region, as it opens, a slice's figure in a fifth, figures of part of the map in a sixth, a scope of volumes in a seventh, and a range of dates in an eighth.",
                shared.filesRead,
                "Taken as given, as the screen sets them: the figure's map is 1,144 by 900 points; the camera shows the whole map, as it opens, except for the working corpus and the collection, which the map frames as it frames any set of the reader's own; the region names are the kit's choice for that camera, each taken as 5.6 points a letter where the app measures its font; and the device has indexed the working corpus's three volumes.",
            ],
            strings: ExportProofStrings.kit(in: Self.semanticMapFiles)
                + ExportProofAppStrings.strings(in: [ExportProofAppStrings.mapView]))
        // L189 (#2380): the app's figure measures each region's name, and leaves out one that would touch a larger
        // region's. A proof reads the same from the package and from Xcode, so here a name is 5.6 points a letter, and
        // 14 high, with the app's 8 beside it. In each of these situations that places the names the app's own font
        // does, on an iPhone, an iPad and a Mac, and so does any width from 5.4 to 5.8.
        func size(ofName name: String) -> CGSize { CGSize(width: CGFloat(name.count) * 5.6 + 8, height: 14) }
        // A situation's figure through `camera` and its regions table, as the app makes both, and what the figure shows.
        func exports(_ situation: ExportProofSituations.Situation, through camera: SemanticMapCamera, lens: SemanticMapLens = .cluster)
            -> (figure: AnalyticsProvenance, table: AnalyticsProvenance, inView: SemanticMapFraming.InView) {
            let labels = SemanticMapLabelLayout.labels(
                for: SemanticMapLabelLayout.labelledClusters(index.clusters, scope: situation.mask),
                camera: camera, size: Self.figureSize, measure: size(ofName:))
            let frame = SemanticMapExport.FigureFrame(camera: camera, size: Self.figureSize,
                                                      labelledRegionCount: labels.count, positions: positions,
                                                      scopeFlags: situation.mask?.flags)
            let marked = SemanticMapMarkers.explainedCount(
                SemanticMapMarkers.rows(scopeFlags: situation.mask?.flags ?? []).count, in: frame)
            let table = SemanticMapExport.provenance(
                index: index, scopeLabel: situation.scopeLabel, scopedDocumentCount: situation.mask?.documentCount,
                lens: lens, indexedVolumeCount: Self.indexedVolumeCount,
                scopeDescription: situation.scopeDescription, locale: ExportProof.locale)
            var figure = SemanticMapExport.provenance(
                index: index, scopeLabel: situation.scopeLabel, scopedDocumentCount: situation.mask?.documentCount,
                lens: lens, indexedVolumeCount: Self.indexedVolumeCount,
                figureTitle: ExportProofAppStrings.value("semanticMap.export.figureTitle"), frame: frame,
                scopeDescription: situation.scopeDescription, plateScope: situation.plateScope,
                locale: ExportProof.locale)
            if let markers = SemanticMapMarkers.figureCaveat(markedDocumentCount: marked, locale: ExportProof.locale) {
                figure.extraCaveats.append(markers)
            }
            if let markers = SemanticMapMarkers.plateSentence(markedDocumentCount: marked) {
                figure.plate?.scope.append(markers)
            }
            return (figure, table, frame.inView)
        }
        for situation in shared.situations {
            document.situation(situation.title, [situation.description])
            let framed = situation.framesTheMap
                ? situation.mask.flatMap { mask in
                    SemanticMapFraming.camera(positions: positions, scopeFlags: mask.flags,
                                              wholeExtent: Float(vectors.gridExtent))
                }
                : nil
            let (figure, table, _) = exports(situation, through: framed ?? whole)
            document.export("The figure and the regions CSV")
            let plate = document.plate(figure)
            document.csv(table, plate: plate)
            document.figureMethod(figure, beyond: table)
        }
        // Row Copy-5 (decision 632): a slice's figure, which prints a plate of its own. Its regions CSV is the map's,
        // with no slice in it, so the proof shows the figure's method where the image's metadata holds it.
        document.situation("5. A slice", [
            "The map sliced from frus1961-63v05 to frus1961-63v14, two of the device's volumes, with no scope: the figure lays every document out between the two and names no region.",
        ])
        // The two volumes by their short citations, from the bundled manifest, as the app names them (row 1.1's copy
        // pass, answer 382). Laid out by the documents' own dates since row L179.
        let manifest = Dictionary(try testManifestEntries().map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
        let layout = try SemanticMapFixture.slice(shared.map, from: "frus1961-63v05", to: "frus1961-63v14",
                                                  dates: shared.maps.dates)
        func slice(through camera: SemanticMapCamera) -> AnalyticsProvenance {
            SemanticMapExport.provenance(
                index: index, scopeLabel: nil, scopedDocumentCount: nil, lens: .cluster,
                indexedVolumeCount: Self.indexedVolumeCount,
                figureTitle: ExportProofAppStrings.value("semanticMap.export.figureTitle"),
                slice: SemanticMapExport.sliceVolumeNames(negative: ("frus1961-63v05", manifest["frus1961-63v05"]),
                                                          positive: ("frus1961-63v14", manifest["frus1961-63v14"])),
                sliceScale: layout.scale,
                frame: SemanticMapExport.FigureFrame(camera: camera, size: Self.figureSize,
                                                     positions: layout.positions, scopeFlags: nil),
                locale: ExportProof.locale)
        }
        document.export("The figure")
        let plate = document.plate(slice(through: whole))
        document.csv(slice(through: whole), plate: plate, heading: "The method, as the image's metadata holds it")

        // Row L126 (the owner's answer 567): a figure follows the zoom, so it says when it shows a part.
        let near = try #require(index.clusters.first { $0.id == 115 }), away = try #require(index.clusters.first { $0.id == 104 })
        func reveal(_ region: SemanticMapArtifacts.Cluster) -> SemanticMapCamera {
            SemanticMapCamera(centre: SIMD2(Float(region.centreX), Float(region.centreY)),
                              halfExtent: SemanticMapReveal.regionHalfExtent)
        }
        func name(_ region: SemanticMapArtifacts.Cluster) -> String { region.terms.prefix(3).joined(separator: " ") }
        document.situation("6. Part of the map", [
            "The map moved to one region, as the region's list moves it, so that most documents fall outside the figure: to “\(name(near))”, with no scope and with the working corpus; to “\(name(away))”, where none of the collection's documents is; and the slice, zoomed in four times. The regions CSV is the same at any zoom.",
        ])
        for (title, situation, region) in [("The figure, with no scope", 0, near), ("The figure, with the working corpus", 1, near),
                                           ("The figure, with the collection", 3, away)] {
            let (figure, table, inView) = exports(shared.situations[situation], through: reveal(region))
            #expect(!inView.isWhole && (situation != 3 || inView.scopedDocumentCount == 0), "\(title): \(inView)")
            document.export(title)
            document.plate(figure)
            document.figureMethod(figure, beyond: table)
        }
        document.export("The figure of the slice")
        document.plate(slice(through: SemanticMapCamera(centre: .zero, halfExtent: whole.halfExtent / 4)))
        // Row L126: a scope of volumes has no sentence of its own, so each export counts it.
        document.situation("7. \(shared.volumes.title)", [shared.volumes.description])
        let (figure, table, _) = exports(shared.volumes, through: whole)
        document.export("The figure and the regions CSV")
        let volumesPlate = document.plate(figure)
        document.csv(table, plate: volumesPlate)
        document.figureMethod(figure, beyond: table)
        // Row L179 (the owner's answer 757): a range of dates, which names its days and counts what it leaves out.
        document.situation("8. \(shared.range.title)", [shared.range.description])
        let (rangeFigure, rangeTable, _) = exports(shared.range, through: whole)
        document.export("The figure and the regions CSV")
        let rangePlate = document.plate(rangeFigure)
        document.csv(rangeTable, plate: rangePlate)
        document.figureMethod(rangeFigure, beyond: rangeTable)
        // Row L217 (the owner's answer 1126): one kind of source shown alone, of the whole series and of a scope.
        for (number, situation) in [(9, shared.kind), (10, shared.kindInScope)] {
            document.situation("\(number). \(situation.title)", [situation.description])
            let (figure, table, _) = exports(situation, through: whole, lens: .provenance)
            document.export("The figure and the regions CSV")
            let plate = document.plate(figure)
            document.csv(table, plate: plate)
            document.figureMethod(figure, beyond: table)
        }
        ExportProof.check(document.text, file: "semantic-map.md")
    }

    @Test("The series' chronology: its figure and its table")
    func seriesChronology() throws {
        let shared = try ExportProofSituations()
        var document = ExportProofDocument(
            title: "the series' chronology",
            intro: [
                "What a reader gets from the chronology beside the semantic map: the figure and its table, a row a decade, in the map's four situations, with the map colored by region, and by era over the collection, so that a lens other than the regions' is read in place, and over a range of dates in a fifth.",
                shared.filesRead,
                "Taken as given: the device has indexed the working corpus's three volumes. The chronology's counts read no color, so none is passed.",
            ],
            strings: ExportProofStrings.kit(in: Self.seriesMapFiles)
                + ExportProofAppStrings.strings(in: [ExportProofAppStrings.mapView]))
        let others = [("5. \(shared.range.title)", shared.range), ("6. \(shared.kind.title)", shared.kind),
                      ("7. \(shared.kindInScope.title)", shared.kindInScope)]
        for (title, situation) in shared.situations.map({ ($0.title, $0) }) + others {
            document.situation(title, [situation.description])
            let chronology = SeriesChronology(dates: shared.maps.dates, colours: nil, scope: situation.mask?.flags)
            let statement = { (title: String?) in
                SeriesMapsExport.chronologyProvenance(
                    index: shared.maps.index, chronology: chronology, scopeLabel: situation.scopeLabel,
                    scopedDocumentCount: situation.mask?.documentCount, lens: situation.chronologyLens.displayName,
                    scopeDescription: situation.scopeDescription, figureTitle: title,
                    coloringLens: situation.chronologyLens, plateScope: situation.plateScope,
                    locale: ExportProof.locale)
            }
            document.export("The figure and the table")
            let plate = document.plate(statement(ExportProofAppStrings.value("seriesMaps.chronology.export.title")))
            document.csv(statement(nil), plate: plate)
        }
        ExportProof.check(document.text, file: "series-chronology.md")
    }

    @Test("The series' cross-references: the graph's figure and its most-cited table")
    func seriesCrossReferences() throws {
        let shared = try ExportProofSituations()
        let links = shared.maps.links
        let groups = SeriesGraph.groups(links: links)
        let ranks = [Array(1...10), [1, 2, 5], Array(1...10), Array(1...3)]
        var document = ExportProofDocument(
            title: "the series' cross-references",
            intro: [
                "What a reader gets from the cross-reference graph beside the semantic map: the figure and the table of the most-cited documents in scope, in the map's four situations, with the map colored by region, figures of part of the graph in a fifth, a scope of volumes in a sixth, and a range of dates in a seventh.",
                shared.filesRead,
                "Taken as given: the ranks of the documents the figure names, which the app picks by measuring its labels' font. Here they are ranks 1 to 10, for the working corpus ranks 1, 2 and 5, to show the sentence a figure writes when it skips a rank, and for the collection ranks 1 to 3. The figure is 1,144 by 900 points and shows the whole graph, as it opens, except for the working corpus and the collection, which the graph frames as the map does. The device has indexed the working corpus's three volumes.",
            ],
            strings: ExportProofStrings.kit(in: Self.seriesMapFiles)
                + ExportProofAppStrings.strings(in: [ExportProofAppStrings.mapView]))
        var places = [SIMD2<Int16>]()
        places.reserveCapacity(shared.maps.layout.rowCount)
        for row in 0..<shared.maps.layout.rowCount {
            let place = try #require(shared.maps.layout.position(at: row))
            places.append(SIMD2(place.x, place.y))
        }
        let whole = SemanticMapCamera(centre: .zero, halfExtent: Float(shared.maps.layout.gridExtent))
        // A situation's figure through `camera`, naming `labelled`, and its table, as the app makes both, and what the
        // figure shows.
        func exports(_ situation: ExportProofSituations.Situation, through camera: SemanticMapCamera, labelled: [Int],
                     lens: SemanticMapLens = .cluster)
            -> (figure: AnalyticsProvenance, table: AnalyticsProvenance, inView: SemanticMapFraming.InView) {
            let flags = situation.mask?.flags
            let mask = SeriesGraph.linkMask(links: links, scope: flags)
            let frame = SemanticMapExport.FigureFrame(camera: camera, size: Self.figureSize, positions: places,
                                                      scopeFlags: flags)
            let statement = { (title: String?, labelledRanks: [Int]?, frame: SemanticMapExport.FigureFrame?) in
                SeriesMapsExport.graphProvenance(
                    index: shared.maps.index, mask: mask, linkedDocuments: groups.linkedDocuments, links: links,
                    scopeLabel: situation.scopeLabel, scopedDocumentCount: situation.mask?.documentCount,
                    lens: lens.displayName, scopeDescription: situation.scopeDescription,
                    figureTitle: title, labelledRanks: labelledRanks, coloringLens: lens,
                    plateScope: situation.plateScope, frame: frame,
                    locale: ExportProof.locale)
            }
            var figure = statement(ExportProofAppStrings.value("seriesMaps.graph.export.title"), labelled, frame)
            let marked = SemanticMapMarkers.explainedCount(SemanticMapMarkers.rows(scopeFlags: flags ?? []).count, in: frame)
            if let markers = SemanticMapMarkers.figureCaveat(markedDocumentCount: marked, on: .graph,
                                                             locale: ExportProof.locale) {
                figure.extraCaveats.append(markers)
            }
            if let markers = SemanticMapMarkers.plateSentence(markedDocumentCount: marked) {
                figure.plate?.scope.append(markers)
            }
            return (figure, statement(nil, nil, nil), frame.inView)
        }
        for (situation, labelled) in zip(shared.situations, ranks) {
            document.situation(situation.title, [situation.description])
            let framed = situation.framesTheMap
                ? situation.mask.flatMap { mask in
                    SemanticMapFraming.camera(positions: places, scopeFlags: mask.flags, wholeExtent: whole.halfExtent)
                }
                : nil
            let (figure, table, _) = exports(situation, through: framed ?? whole, labelled: labelled)
            document.export("The figure and the most-cited table")
            let plate = document.plate(figure)
            document.csv(table, plate: plate)
            document.figureMethod(figure, beyond: table)
        }
        // Row L126 (the owner's answer 567): a figure follows the zoom, so it says when it shows a part.
        document.situation("5. Part of the graph", [
            "The graph zoomed in, so that most documents fall outside the figure: with no scope, near the most cited documents of 1945, where ranks 2, 3 and 7 are named; with the working corpus, near its middle, where ranks 1 and 2 are named; and with the collection, where none of its documents is. The table is the same at any zoom.",
        ])
        let parts: [(title: String, situation: Int, camera: SemanticMapCamera, labelled: [Int])] = [
            ("The figure, with no scope", 0, SemanticMapCamera(centre: SIMD2(5_555, -1_000), halfExtent: 900), [2, 3, 7]),
            ("The figure, with the working corpus", 1, SemanticMapCamera(centre: SIMD2(-8_588, 1_351), halfExtent: 6_000), [1, 2]),
            ("The figure, with the collection", 3, SemanticMapCamera(centre: SIMD2(-17_000, 6_600), halfExtent: 3_000), []),
        ]
        for (title, situation, camera, labelled) in parts {
            let (figure, table, inView) = exports(shared.situations[situation], through: camera, labelled: labelled)
            #expect(!inView.isWhole && (situation != 3 || inView.scopedDocumentCount == 0), "\(title): \(inView)")
            document.export(title)
            document.plate(figure)
            document.figureMethod(figure, beyond: table)
        }
        // Row L126: a scope of volumes has no sentence of its own, so each export counts it.
        document.situation("6. \(shared.volumes.title)", [shared.volumes.description])
        let (figure, table, _) = exports(shared.volumes, through: whole, labelled: Array(1...10))
        document.export("The figure and the most-cited table")
        let plate = document.plate(figure)
        document.csv(table, plate: plate)
        document.figureMethod(figure, beyond: table)
        // Row L179 (the owner's answer 757): a range of dates.
        document.situation("7. \(shared.range.title)", [shared.range.description])
        let (rangeFigure, rangeTable, _) = exports(shared.range, through: whole, labelled: Array(1...10))
        document.export("The figure and the most-cited table")
        let rangePlate = document.plate(rangeFigure)
        document.csv(rangeTable, plate: rangePlate)
        document.figureMethod(rangeFigure, beyond: rangeTable)
        // Row L217: one kind of source shown alone.
        document.situation("8. \(shared.kind.title)", [shared.kind.description])
        let (kindFigure, kindTable, _) = exports(shared.kind, through: whole, labelled: Array(1...10), lens: .provenance)
        document.export("The figure and the most-cited table")
        let kindPlate = document.plate(kindFigure)
        document.csv(kindTable, plate: kindPlate)
        document.figureMethod(kindFigure, beyond: kindTable)
        ExportProof.check(document.text, file: "series-cross-references.md")
    }

    // MARK: About the Series

    @Test("About the Series: its four dashboards' figures and CSVs")
    func aboutTheSeries() throws {
        let entries = try testManifestEntries()
        let provenanceIndex = try SourceProvenanceIndex(contentsOf: try #require(
            appBundledURL(forResource: "source-provenance-index", withExtension: "json")))
        let administrations = try AdministrationProfilesIndex(contentsOf: try #require(
            appBundledURL(forResource: "administration-profiles-index", withExtension: "json")))
        let subjects = try JSONDecoder().decode(DocumentSubjectIndex.self, from: Data(contentsOf: try #require(
            appBundledURL(forResource: "document-subject-index", withExtension: "json"))))
        let tags = try JSONDecoder().decode([TagTaxonomyEntry].self, from: Data(contentsOf: try #require(
            appBundledURL(forResource: "volume-tag-taxonomy", withExtension: "json"))))
        let placeRegions = Dictionary(tags.filter { $0.category == "places" }
            .map { ($0.slug, GeographicRegion.from(subcategory: $0.subcategory)) }, uniquingKeysWith: { first, _ in first })
        let catalogued = Set(entries.map(\.volumeId))
        let kennedy = Set(entries.filter { $0.subseries == "1961-63" }.map(\.volumeId))
        let category = "Arms Control and Disarmament", subcategory = "Nuclear Weapons"
        let subject = ScopeFacets.volumeIds(forCategory: category, subcategory: subcategory,
                                            resolvedByVolume: subjects.subjectsByVolume).intersection(catalogued)
        struct Situation {
            let title: String
            let description: String
            let label: String?
            let volumeIDs: Set<String>?
            let years: ClosedRange<Int>?
        }
        let situations = [
            Situation(title: "1. The whole series",
                      description: "No scope, and each dashboard's own year range, as it opens.",
                      label: nil, volumeIDs: nil, years: nil),
            Situation(title: "2. A subseries and its years",
                      description: "Scoped to the 1961-63 subseries (\(kennedy.count) volumes), the Kennedy administration's, with each year range narrowed to 1961–1963.",
                      label: "1961-63", volumeIDs: kennedy, years: 1961...1963),
            Situation(title: "3. A subject",
                      description: "Scoped By Subject to \(category) ▸ \(subcategory) (\(subject.count) volumes), from the bundled document subject index, with each dashboard's own year range.",
                      label: "\(category) · \(subcategory)", volumeIDs: subject, years: nil),
        ]
        let app = ExportProofAppStrings.value
        var document = ExportProofDocument(
            title: "About the Series",
            intro: [
                "What a reader gets from the four dashboards of About the Series: each chart's figure and CSV. In each situation the first chart of a dashboard is written in full, and its other charts by what differs.",
                "Read from the bundled files: manifest.json (\(entries.count) volumes), source-provenance-index.json (generated \(provenanceIndex.generated)), administration-profiles-index.json (generated \(administrations.generated)), document-subject-index.json and volume-tag-taxonomy.json.",
                "Taken as given: FRUS Explorer read the live listing of published volumes on the day of the export, when it named the \(entries.count) volumes this version offers.",
            ],
            strings: ExportProofStrings.kit(in: Self.seriesFiles)
                + ExportProofAppStrings.strings(in: ExportProofAppStrings.seriesDashboards))
        for situation in situations {
            document.situation(situation.title, [situation.description])
            let ids = situation.volumeIDs
            let productionYears = situation.years ?? SeriesChartKind.floorYear...SeriesChartKind.productionCeilingYear
            let coverageYears = situation.years ?? SeriesChartKind.floorYear...SeriesChartKind.coverageCeilingYear

            // Production & Timeliness: every chart counts the catalogue whole, as the dashboard passes it, against the
            // live listing read on the day of the export (`seriesCatalog`).
            let production = { (title: String, axis: String, catalog: AnalyticsProvenance.SeriesCatalog,
                                figure: SeriesAnalyticsExport.Figure) in
                SeriesAnalyticsExport.production(figureTitle: app(title), axisLabel: app(axis),
                                                 scopeLabel: situation.label, yearRange: productionYears,
                                                 catalog: catalog, figure: figure, locale: ExportProof.locale,
                                                 timeZone: ExportProof.timeZone)
            }
            let lag = production("series.chart.lag.title", "series.export.axis.lag", Self.seriesCatalog, .lag)
            document.export("Production and timeliness: \(app("series.chart.lag.title"))")
            let lagPlate = document.plate(lag)
            document.csv(lag, plate: lagPlate)
            document.variant("Production and timeliness: \(app("series.chart.peryear.title"))",
                             production("series.chart.peryear.title", "series.export.axis.perYear",
                                        Self.seriesCatalog, .perYear),
                             of: lag)
            document.variant("Production and timeliness: \(app("series.chart.cumulative.title"))",
                             production("series.chart.cumulative.title", "series.export.axis.cumulative",
                                        Self.seriesCatalog, .cumulative),
                             of: lag)
            if situation.volumeIDs == nil {
                document.variant("Production and timeliness: \(app("series.chart.lag.title")), on a device that could not check online",
                                 production("series.chart.lag.title", "series.export.axis.lag", Self.offlineCatalog, .lag),
                                 of: lag,
                                 note: "The same chart on a device that has not read the live listing of published volumes since it launched: offline, or every read failed. Geography's corpus line moves the same way.")
            }

            // Both charts of shares by decade say how few volumes their last decade has.
            let domain = effectiveDomain(userStart: coverageYears.lowerBound, userEnd: coverageYears.upperBound,
                                         kind: .coverage)

            // Geography.
            let geographyData = SeriesGeographyData(entries: entries.filter { ids?.contains($0.volumeId) ?? true },
                                                    placeRegions: placeRegions)
            let geography = { (title: String, axis: String, years: ClosedRange<Int>?, figure: SeriesAnalyticsExport.Figure) in
                SeriesAnalyticsExport.geography(figureTitle: app(title), axisLabel: app(axis),
                                                scopeLabel: situation.label, yearRange: years,
                                                catalog: Self.seriesCatalog, figure: figure,
                                                lastDecade: figure == .regionTrend ? geographyData.lastDecade(in: domain) : nil,
                                                decadesAreCut: figure == .regionTrend && SeriesDecades(
                                                    geographyData.regionShareByDecade(in: domain).map(\.decade),
                                                    for: domain).holdYearsOutside,
                                                locale: ExportProof.locale, timeZone: ExportProof.timeZone)
            }
            let trend = geography("series.geography.trend.title", "series.export.axis.regionTrend", coverageYears,
                                  .regionTrend)
            document.export("Geography: \(app("series.geography.trend.title"))")
            let trendPlate = document.plate(trend)
            document.csv(trend, plate: trendPlate)
            document.variant("Geography: \(app("series.geography.totals.title"))",
                             geography("series.geography.totals.title", "series.export.axis.regionTotals", nil,
                                       .regionTotals),
                             of: trend)
            document.variant("Geography: \(app("series.geography.countries.title"))",
                             geography("series.geography.countries.title", "series.export.axis.topCountries", nil,
                                       .topCountries),
                             of: trend)

            // Source provenance, with no category hidden.
            let provenanceData = SourceProvenanceData(index: provenanceIndex, scopeVolumeIds: ids)
            let provenance = { (title: String, axis: String, years: ClosedRange<Int>?, figure: SeriesAnalyticsExport.Figure) in
                SeriesAnalyticsExport.provenance(
                    figureTitle: app(title), axisLabel: app(axis), scopeLabel: situation.label, yearRange: years,
                    counted: provenanceData.seriesCount, noteCount: provenanceData.totalSourceNotes,
                    hiddenCategories: [], figure: figure,
                    lastDecade: figure == .provenanceTrend ? provenanceData.lastDecade(in: domain) : nil,
                    decadesAreCut: figure != .composition && SeriesDecades(
                        provenanceData.notesByDecade(in: domain).map(\.decade), for: domain).holdYearsOutside,
                    locale: ExportProof.locale)
            }
            let mix = provenance("series.provenance.trend.title", "series.export.axis.provenanceMix", domain,
                                 .provenanceTrend)
            document.export("Source provenance: \(app("series.provenance.trend.title"))")
            let mixPlate = document.plate(mix)
            document.csv(mix, plate: mixPlate)
            document.variant("Source provenance: \(app("series.provenance.composition.title"))",
                             provenance("series.provenance.composition.title", "series.export.axis.composition", nil,
                                        .composition),
                             of: mix)
            document.variant("Source provenance: \(app("series.provenance.density.title"))",
                             provenance("series.provenance.density.title", "series.export.axis.density", domain, .density),
                             of: mix)

            // Administrations, with documents dated to a span left out, as the dashboard opens.
            let administrationData = AdministrationProfilesData(index: administrations, includeEditorialNotes: false,
                                                                scopeVolumeIds: ids)
            let administration = { (title: String, axis: String, figure: SeriesAnalyticsExport.Figure) in
                SeriesAnalyticsExport.administration(
                    figureTitle: app(title), axisLabel: app(axis), scopeLabel: situation.label,
                    yearRange: productionYears, counted: administrationData.seriesCount,
                    includesEditorialNotes: false, figure: figure, locale: ExportProof.locale)
            }
            let documents = administration("series.admin.docs.title", "series.export.axis.adminDocuments",
                                            .adminDocuments)
            document.export("Administrations: \(app("series.admin.docs.title"))")
            let documentsPlate = document.plate(documents)
            document.csv(documents, plate: documentsPlate)
            document.variant("Administrations: \(app("series.admin.perYear.title"))",
                             administration("series.admin.perYear.title", "series.export.axis.adminPerYear", .adminPerYear),
                             of: documents)
        }
        ExportProof.check(document.text, file: "about-the-series.md")
    }

    // MARK: Archival Analytics

    @Test("Archival Analytics: the ranking's figure, and the library's, the network's, the flows' and a timeline's CSVs")
    func archivalAnalytics() throws {
        let entries = try testManifestEntries()
        let authority = try CollectionAuthorityIndex(contentsOf: try sourceExplorerShippedFile("collection-authority"))
        let usage = try CollectionUsageIndex(contentsOf: try sourceExplorerShippedFile("collection-usage-index"))
        let external = try ExternalCitationIndex(contentsOf: try sourceExplorerShippedFile("external-citation-index"))
        let flows = try ProvenanceFlowIndex(contentsOf: try sourceExplorerShippedFile("provenance-flow-index"))
        let labels = try DecimalClassLabelTable(contentsOf: try sourceExplorerShippedFile("decimal-class-labels"))
        let subjectNumeric = try SubjectNumericLabelTable(
            contentsOf: try sourceExplorerShippedFile("subject-numeric-labels"))
        let provenanceIndex = try SourceProvenanceIndex(contentsOf: try #require(
            appBundledURL(forResource: "source-provenance-index", withExtension: "json")))
        // The authority's count and day, as `CollectionAuthorityStore.seriesCount` reads them.
        let authorityCount = authority.seriesCount(countedWith: usage.seriesCount)
        let data = ArchivalCollectionsData.make(
            authority: authority.collections, usage: usage, coverage: ArchivalVolumeCoverage.map(from: entries),
            external: external, labels: labels, subjectNumericLabels: subjectNumeric, authorityCount: authorityCount,
            renumbered: flows.renumbered)
        let device = Self.indexedVolumes
        let app = ExportProofAppStrings.value
        var document = ExportProofDocument(
            title: "Archival Analytics",
            intro: [
                "What a reader gets from Archival Analytics: the ranking's figure and CSV, and the CSVs of the reader's library, the network, the flows and a collection's timeline, which draw no figure.",
                "Read from the bundled files: manifest.json, collection-authority.json, collection-usage-index.json, external-citation-index.json, provenance-flow-index.json, decimal-class-labels.json, subject-numeric-labels.json and source-provenance-index.json.",
                "Taken as given: the device has indexed the working corpus's three volumes, \(ExportProofSituations.workingCorpusVolumes.joined(separator: ", ")); and the library's two counts, which the device's index answers, are the bundled source-provenance index's for those volumes.",
            ],
            strings: ExportProofStrings.kit(in: Self.archivalFiles)
                + ExportProofAppStrings.strings(in: ExportProofAppStrings.archivalViews))

        let rankings: [(title: String, description: String, band: ArchivalEraBand, lens: ArchivalUnitLens,
                        weight: ArchivalWeight)] = [
            ("1. The ranking as it opens", "Collections and Documents, in the 1948–1960 era, with Central Files hidden.",
             ArchivalEraBand.all[1], .namedCollections, .documents),
            ("2. Another era", "The same, in the 1961–1968 era.", ArchivalEraBand.all[2], .namedCollections, .documents),
            ("3. Central-file classes by volumes", "Central-file classes weighted by volumes, in the 1961–1968 era.",
             ArchivalEraBand.all[2], .centralFileClasses, .volumes),
        ]
        for entry in rankings {
            document.situation(entry.title, [entry.description])
            let ranking = data.ranking(band: entry.band, lens: entry.lens, weight: entry.weight, hidingUmbrella: true)
            let statement = ArchivalAnalyticsExport.ranking(
                band: entry.band, lens: entry.lens, weight: entry.weight,
                hiddenUmbrella: ranking.hiddenUmbrellaValue, unitsReached: ranking.unitsReached,
                bandVolumeCount: ranking.bandVolumeCount,
                noteCount: ranking.bandNoteCount, shownValue: ranking.shownValue, scopeLabel: nil,
                glossesWritten: ranking.rows.contains { $0.gloss != nil },
                counted: ranking.seriesCount, umbrellaFlattensScale: ranking.hiddenUmbrellaFlattensScale,
                locale: ExportProof.locale)
            document.export(entry.lens == .namedCollections
                            ? app("archival.ranking.title.collections") : app("archival.ranking.title.classes"))
            let statementPlate = document.plate(statement)
            document.csv(statement, plate: statementPlate)
        }

        document.situation("4. Your library", ["The Library mode's three charts, over the device's three volumes."])
        let notes = (provenanceIndex.byVolume ?? [])
            .filter { ExportProofSituations.indexedVolumeIDs.contains($0.volumeId) }
            .map(\.totalNotes)
        let profile = ArchivalLibraryProfile(noteCount: notes.reduce(0, +), volumeCount: notes.filter { $0 > 0 }.count,
                                             composition: [], bands: [], collections: [], centralFileNoteCount: 0,
                                             unresolvedCollectionNoteCount: 0)
        let library = { (title: String, axis: String) in
            ArchivalAnalyticsExport.library(title: app(title), axisLabel: app(axis), profile: profile,
                                            indexedVolumes: device, locale: ExportProof.locale)
        }
        let composition = library("archival.library.composition.title", "archival.export.axis.composition")
        document.export(app("archival.library.composition.title"))
        document.csv(composition)
        document.variant(app("archival.library.bands.title"),
                         library("archival.library.bands.title", "archival.export.axis.bands"),
                         of: composition, hasFigure: false)
        document.variant(app("archival.library.collections.title"),
                         library("archival.library.collections.title", "archival.export.axis.collections"),
                         of: composition, hasFigure: false)

        let whitman = try #require(authority.collections.first { $0.id == "txt:eisenhower library|whitman file" })
        document.situation("5. A collection's network",
                           ["The Network mode focused on the \(whitman.name), linked by shared volumes above a quarter of its strongest link, with Central Files collapsed, as it opens."])
        let graph = ArchivalNetworkBuilder.graph(focus: whitman, in: authority.collections, usage: usage,
                                                 measure: .sharedVolumes, minimumRelativeStrength: 0.25,
                                                 expansion: .collapsed)
        document.export("The network's CSV")
        document.csv(ArchivalAnalyticsExport.network(graph, counted: authorityCount, locale: ExportProof.locale))

        document.situation("6. The flows", ["The Flows mode across the series, on its four layers, one central file's, and one collection's central files."])
        let handOffs = ArchivalAnalyticsExport.flows(
            title: app("archival.flows.top.title"), axisLabel: app("archival.export.axis.flows.top"),
            data: ArchivalFlowsData.corpusWide(index: flows, authority: authority), locale: ExportProof.locale)
        document.export(app("archival.flows.top.title"))
        document.csv(handOffs)
        let entriesByID = Dictionary(entries.map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
        document.variant(app("archival.flows.top.title.unprinted"), ArchivalAnalyticsExport.flows(
            title: app("archival.flows.top.title.unprinted"), axisLabel: app("archival.export.axis.flows.top"),
            data: ArchivalFlowsData.corpusWideExternal(index: external, authority: authority, entriesById: entriesByID),
            locale: ExportProof.locale), of: handOffs, hasFigure: false)
        // Between central files (row L188, the owner's answer 947): the whole series' pairs, and one file's destinations.
        let names = CentralFileNames(usage: usage, coverage: ArchivalVolumeCoverage.map(from: entries), labels: labels,
                                     subjectNumericLabels: subjectNumeric)
        let betweenFiles = ArchivalAnalyticsExport.flows(
            title: app("archival.flows.top.title.files"), axisLabel: ArchivalAnalyticsExport.centralFilePairAxis,
            data: ArchivalFlowsData.corpusWideFiles(index: flows, names: names), locale: ExportProof.locale)
        document.export(app("archival.flows.top.title.files"))
        document.csv(betweenFiles)
        let direction = ArchivalFlowDirection.outgoing
        let oneFile = ArchivalFlowsData.focused(onFile: "793.94", direction: direction, index: flows, names: names)
        let title = "\(try #require(oneFile.focusTitle)) — \(direction.title)"
        document.variant(title, ArchivalAnalyticsExport.flows(
            title: title, axisLabel: ArchivalAnalyticsExport.centralFileAxis, data: oneFile, locale: ExportProof.locale),
            of: betweenFiles, hasFigure: false)
        // Between collections and central files (row L208, the owner's answer 1013): the whole series' pairs, and the files that one
        // collection's documents point to.
        let crossing = ArchivalAnalyticsExport.flows(
            title: app("archival.flows.top.title"), axisLabel: ArchivalAnalyticsExport.collectionAndFilePairAxis,
            data: ArchivalFlowsData.corpusWideCrossing(index: flows, authority: authority, names: names), locale: ExportProof.locale)
        document.export("\(app("archival.flows.top.title")), \(ArchivalFlowLayer.betweenCollectionsAndFiles.title.lowercased())")
        document.csv(crossing)
        let johnson = try #require(authority.collections.first { $0.id == "txt:johnson library|national security file" })
        let itsFiles = ArchivalFlowsData.focusedCrossing(on: johnson, direction: direction, index: flows, names: names)
        let filesTitle = "\(try #require(itsFiles.focusTitle)) — \(direction.title)"
        document.variant(filesTitle, ArchivalAnalyticsExport.flows(
            title: filesTitle, axisLabel: ArchivalAnalyticsExport.centralFileAxis, data: itsFiles, locale: ExportProof.locale),
            of: crossing, hasFigure: false)

        document.situation("7. A collection's timeline", ["The \(whitman.name)'s page, its citations over time."])
        document.export("The timeline's CSV")
        document.csv(ArchivalAnalyticsExport.collectionTimeline(collectionName: whitman.name, counted: authorityCount,
                                                                locale: ExportProof.locale))
        ExportProof.check(document.text, file: "archival-analytics.md")
    }

    // MARK: The analytics

    /// Corpus Analytics' statement, as `AnalyticsView.exportProvenance` calls the kit's builder for a chart exported
    /// from its chart, not its table, counting documents unless `unit` says otherwise. `normalization` is the mode in
    /// force, the view's `effectiveNormalizationMode`: a single term's, or a comparison's own, which opens on a share of
    /// documents.
    private static func corpusStatement(terms: [String], axis: AnalyticsChartAxis,
                                        normalization: AnalyticsNormalizationMode,
                                        scopeLabel: String? = nil,
                                        set: CorpusAnalyticsExport.CountedSet? = nil,
                                        years: ClosedRange<Int> = analyticsYears,
                                        unit: AnalyticsValueUnit = .documents) -> AnalyticsProvenance {
        CorpusAnalyticsExport.provenance(
            terms: terms, axis: axis, scopeLabel: scopeLabel, set: set, indexedVolumes: indexedVolumes,
            yearRange: years,
            isNormalized: CorpusAnalyticsExport.isNormalized(axis: axis, showsChart: true, unit: unit,
                                                             mode: normalization),
            normalizationMode: normalization, unit: unit, showsFitLine: true, locale: ExportProof.locale,
            timeZone: ExportProof.timeZone)
    }

    /// A set of `count` documents, the first `indexed` of them in a volume the device has indexed, as the chart's reader hands
    /// it over (`CorpusChartScope.countedSet(resources:)`, row L194).
    private static func countedSet(_ kind: ReaderSetRecord.Kind, _ name: String, _ count: Int, indexed: Int? = nil) -> CorpusAnalyticsExport.CountedSet {
        let here = indexed ?? count
        return CorpusAnalyticsExport.CountedSet(CorpusAnalyticsSetReading(
            kind: kind, documentKeys: (1...count).map { $0 <= here ? "indexed/d\($0)" : "elsewhere/d\($0)" }, source: .record,
            indexedVolumeIds: ["indexed"]), name: name)
    }

    @Test("Corpus Analytics: a chart's figure and CSV")
    func corpusAnalytics() {
        var document = ExportProofDocument(
            title: "Corpus Analytics",
            intro: [
                "What a reader gets from a Corpus Analytics chart: its figure, under a short plate, and its CSV, which carries the full method. A chart by subseries or by volume exports a CSV and no figure.",
                "Corpus Analytics builds its statement in the kit (`CorpusAnalyticsExport.provenance`), and this proof calls that builder as the view does.",
                "Taken as given: the reader's terms and choices below, and the device's three indexed volumes. The year range is the one the screen opens with, 1861–1992, or for a set or a search the years of its documents.",
            ],
            strings: ExportProofStrings.kit(in: Self.corpusFiles))
        let name = ExportProofSituations.workingCorpusName
        let charts: [(title: String, description: String, statement: AnalyticsProvenance)] = [
            ("1. One term, by year", "“Berlin” by year, counting documents, as the screen opens.",
             Self.corpusStatement(terms: ["Berlin"], axis: .byYear, normalization: .raw, scopeLabel: nil)),
            ("2. Two terms compared, by decade", "“Berlin” and “Khrushchev” by decade; a comparison plots each decade's share of documents.",
             Self.corpusStatement(terms: ["Berlin", "Khrushchev"], axis: .byDecade, normalization: .percentOfDocuments,
                                  scopeLabel: nil)),
            ("3. One of the reader's volume scopes, by month", "“Berlin” by month, in the volumes of a scope named “Kennedy and Berlin”.",
             Self.corpusStatement(terms: ["Berlin"], axis: .byMonth, normalization: .raw, scopeLabel: "Kennedy and Berlin", years: 1961...1963)),
            ("4. A working corpus, by year", "“Berlin” by year, in the 963 documents of the working corpus “\(name)”.",
             Self.corpusStatement(terms: ["Berlin"], axis: .byYear, normalization: .raw, set: Self.countedSet(.workingCorpus, name, 963),
                                  years: 1961...1963)),
        ]
        for chart in charts {
            document.situation(chart.title, [chart.description])
            document.export("The figure and the CSV")
            let chartPlate = document.plate(chart.statement)
            document.csv(chart.statement, plate: chartPlate)
            if chart.statement == charts[0].statement {
                document.variant("Counting occurrences",
                                 Self.corpusStatement(terms: ["Berlin"], axis: .byYear, normalization: .raw,
                                                      scopeLabel: nil, unit: .occurrences),
                                 of: chart.statement,
                                 note: "The same chart with Measure set to Occurrences. Its table has no column for a share of documents, so its method doesn't say what one is.")
            }
            // Row L194: the reader's other sets, and one that isn't all indexed.
            if chart.statement == charts[3].statement {
                func inSet(_ set: CorpusAnalyticsExport.CountedSet) -> AnalyticsProvenance {
                    Self.corpusStatement(terms: ["Berlin"], axis: .byYear, normalization: .raw, set: set, years: 1961...1963)
                }
                document.variant("Where the device hasn't indexed all of it", inSet(Self.countedSet(.workingCorpus, name, 963, indexed: 412)),
                                 of: chart.statement)
                document.variant("Where the device hasn't indexed one of its documents", inSet(Self.countedSet(.workingCorpus, name, 963, indexed: 962)),
                                 of: chart.statement)
                document.variant("A tag", inSet(Self.countedSet(.tag, "Containment", 41)), of: chart.statement)
                document.variant("A tag on one document", inSet(Self.countedSet(.tag, "To read next", 1)), of: chart.statement)
                document.variant("A collection", inSet(Self.countedSet(.collection, "The Long Telegram and Its Readers", 6)), of: chart.statement)
                document.variant("A saved search, as a share of its documents", Self.corpusStatement(
                    terms: ["Berlin"], axis: .byYear, normalization: .percentOfDocuments, set: Self.countedSet(.savedSearch, "Berlin blockade", 900),
                    years: 1961...1963), of: chart.statement)
            }
        }
        // A chart opened from a search with other filters counts what the search looked in (the owner's answer 1019).
        let record = NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: UUID()), name: "Berlin airlift",
                                      documentKeys: (1...282).map { "indexed/d\($0)" })
        let blockade = SearchParameters(keywords: "withdraw", dateRange: DateRange(earliest: "1948-06-24", latest: "1949-05-12"),
                                        documentIds: record.documentKeys)
        func ofASearch(_ parameters: SearchParameters, inside set: NamedDocumentSet?, _ count: Int) -> AnalyticsProvenance {
            Self.corpusStatement(terms: ["withdraw"], axis: .byYear, normalization: .raw, set: CorpusAnalyticsExport.CountedSet(
                search: AnalyticsSearchScope(parameters, inside: set),
                reading: CorpusAnalyticsSetReading(kind: nil, documentKeys: (1...count).map { "indexed/d\($0)" },
                                                   source: .search(searchedVolumes: 3, keptFirst: nil), indexedVolumeIds: ["indexed"]),
                resources: .none, locale: ExportProof.locale), years: 1948...1949)
        }
        let search = ofASearch(blockade, inside: record, 35)
        document.situation("5. A search with two filters, by year", ["“withdraw” by year, opened from a search inside the working corpus “Berlin airlift”, from June 24, 1948, to May 12, 1949, which looked in 35 documents."])
        document.export("The figure and the CSV")
        let searchPlate = document.plate(search)
        document.csv(search, plate: searchPlate)
        var held = blockade
        held.dateRange = nil
        held.documentIds = (1...100).map { "indexed/d\($0)" }
        document.variant("Inside a held list", ofASearch(held, inside: nil, 100), of: search)
        // The categorical axes draw no figure (`AnalyticsView.canExportFigure`), so their statement has no plate.
        let byVolume = Self.corpusStatement(terms: ["Berlin"], axis: .byVolume, normalization: .raw,
                                            set: Self.countedSet(.workingCorpus, name, 963))
        #expect(byVolume.plate == nil)
        document.situation("6. A working corpus, by volume", ["“Berlin” by volume, in the 963 documents of the working corpus “\(name)”. This axis exports a CSV and no figure."])
        document.export("The CSV")
        document.csv(byVolume)
        ExportProof.check(document.text, file: "corpus-analytics.md")
    }

    @Test("Cross-Reference Analytics: its charts' figures and CSVs")
    func crossReferenceAnalytics() {
        let app = ExportProofAppStrings.value
        var document = ExportProofDocument(
            title: "Cross-Reference Analytics",
            intro: [
                "What a reader gets from Cross-Reference Analytics: the ranking's figure and CSV written in full, then what the distribution's, the matrix's and the landmarks' differ by. The landmarks draw no figure.",
                "Cross-Reference Analytics builds its statement in the kit (`CrossReferenceAnalyticsExport.provenance`), and this proof calls that builder as the view does.",
                "Taken as given: the device's three indexed volumes, and the two counts its index answers of the references left out: 34 that point to what these volumes don't hold, and 27,053 that name no one document, and 1 of each to show the singular.",
            ],
            strings: ExportProofStrings.kit(in: Self.crossReferenceFiles)
                + ExportProofAppStrings.strings(in: [ExportProofAppStrings.crossReferenceView]))
        let situations: [(title: String, description: String, excluded: Int, unmatched: Int, years: ClosedRange<Int>?,
                          scope: String?)] = [
            ("1. As it opens", "No scope, and the years as they open, which the counts don't read.", 34, 27_053, nil, nil),
            ("2. A working corpus and its years", "Scoped to the working corpus “\(ExportProofSituations.workingCorpusName)”, over 1961–1963.",
             1, 1, 1961...1963, ExportProofSituations.workingCorpusName),
        ]
        // The heat matrix's volumes (`CrossReferenceAnalyticsView.matrixVolumeLimit`, which Xcode's run checks).
        let matrixCaveats = CrossReferenceAnalyticsExport.matrixCaveats(volumeLimit: 15)
        for situation in situations {
            document.situation(situation.title, [situation.description])
            // As `CrossReferenceAnalyticsView.crossRefProvenance` calls the kit's builder.
            let statement = { (title: String, axis: String, extra: [String],
                               figure: CrossReferenceAnalyticsExport.Figure?,
                               population: CrossReferenceAnalyticsExport.Population?) in
                CrossReferenceAnalyticsExport.provenance(
                    figureTitle: app(title), axisLabel: app(axis),
                    counting: population ?? .documents(unmatched: situation.unmatched), excludedCount: situation.excluded,
                    scopeLabel: situation.scope, indexedVolumes: Self.indexedVolumes,
                    yearRange: situation.years, extra: extra, locale: ExportProof.locale, figure: figure,
                    timeZone: ExportProof.timeZone)
            }
            let ranking = statement("crossRefAnalytics.ranking.heading", "crossRefAnalytics.export.axis.inDegree", [],
                                    .ranking, nil)
            document.export(app("crossRefAnalytics.ranking.heading"))
            let rankingPlate = document.plate(ranking)
            document.csv(ranking, plate: rankingPlate)
            document.variant(app("crossRefAnalytics.distribution.heading"),
                             statement("crossRefAnalytics.distribution.heading", "crossRefAnalytics.export.axis.degree",
                                       [], .distribution(showsOutbound: true), nil), of: ranking)
            document.variant(app("crossRefAnalytics.matrix.heading"),
                             statement("crossRefAnalytics.matrix.heading", "crossRefAnalytics.export.axis.matrix",
                                       matrixCaveats, .matrix(volumes: 15), .volumes), of: ranking)
            document.variant(app("crossRefAnalytics.landmarks.heading"),
                             statement("crossRefAnalytics.landmarks.heading", "crossRefAnalytics.export.axis.pageRank",
                                       [CrossReferenceAnalyticsExport.pageRankCaveat], nil, nil),
                             of: ranking, hasFigure: false)
        }
        ExportProof.check(document.text, file: "cross-reference-analytics.md")
    }

    /// Person Analytics' statement, as `PersonAnalyticsView.personProvenance` calls the kit's builder, with no scope unless
    /// one is given.
    private static func personStatement(title: String, periodGrain: String?, valueMode: String?,
                                        figure: PersonAnalyticsExport.Figure? = nil, scope: String? = nil,
                                        years: ClosedRange<Int> = analyticsYears) -> AnalyticsProvenance {
        PersonAnalyticsExport.provenance(figureTitle: title, periodGrain: periodGrain, valueMode: valueMode,
                                         scopeLabel: scope, indexedVolumes: indexedVolumes,
                                         yearRange: years, figure: figure,
                                         locale: ExportProof.locale, timeZone: ExportProof.timeZone)
    }

    @Test("Person Analytics: its charts' figures and CSVs")
    func personAnalytics() {
        let app = ExportProofAppStrings.value
        var document = ExportProofDocument(
            title: "Person Analytics",
            intro: [
                "What a reader gets from Person Analytics: the ranking's figure and CSV written in full, then what the trajectories' and the relationship's differ by. The relationship draws no figure.",
                "Person Analytics builds its statement in the kit (`PersonAnalyticsExport.provenance`), and this proof calls that builder as the view does.",
                "Taken as given: the device's three indexed volumes, no scope, and the year range the screen opens with, 1861–1992.",
            ],
            strings: ExportProofStrings.kit(in: Self.personFiles)
                + ExportProofAppStrings.strings(in: [ExportProofAppStrings.personView]))
        let rankingTitle = app("personAnalytics.ranking.heading")
        let trajectoriesTitle = app("personAnalytics.comparison.heading")
        let relationshipTitle = app("personAnalytics.relationship.heading")

        document.situation("1. As it opens", ["By year, in raw counts."])
        let ranking = Self.personStatement(title: rankingTitle, periodGrain: nil, valueMode: nil, figure: .ranking)
        document.export(rankingTitle)
        let rankingPlate = document.plate(ranking)
        document.csv(ranking, plate: rankingPlate)
        let year = app("analytics.axis.year")
        document.variant(trajectoriesTitle, Self.personStatement(
            title: trajectoriesTitle, periodGrain: year, valueMode: PersonTrajectoryNormalization.raw.pickerLabel,
            figure: .trajectories(byDecade: false, isNormalized: false)),
            of: ranking)
        document.variant(relationshipTitle, Self.personStatement(title: relationshipTitle, periodGrain: year,
                                                                 valueMode: nil),
                         of: ranking, hasFigure: false)

        document.situation("2. By decade, as a share of documents",
                           ["The trajectories by decade, as a percentage of documents."])
        let percent = PersonTrajectoryNormalization.percentOfDocuments.pickerLabel
        let decade = app("analytics.axis.decade")
        func shares(byDecade: Bool, leavesOut: Bool = false, scope: String? = nil,
                    years: ClosedRange<Int> = Self.analyticsYears) -> AnalyticsProvenance {
            Self.personStatement(title: trajectoriesTitle, periodGrain: byDecade ? decade : year, valueMode: percent,
                                 figure: .trajectories(byDecade: byDecade, isNormalized: true, leavesOutShares: leavesOut),
                                 scope: scope, years: years)
        }
        let byDecade = shares(byDecade: true)
        document.export(trajectoriesTitle)
        let plate = document.plate(byDecade)
        document.csv(byDecade, plate: plate)

        document.situation("3. As a share of documents, with one left out (row L206)", [
            "Someone chosen is named in a year, or a decade, with fewer than 15 dated documents in volumes whose editors tagged people, as Robert Lansing is in 1920: 3 of 7.",
            "The second is a scope of one small volume. Its years all come after 1952, so the sentence on a year left out follows the one on what a share is of.",
        ])
        document.variant(trajectoriesTitle + ", by year", shares(byDecade: false, leavesOut: true), of: byDecade)
        document.variant(trajectoriesTitle + ", by year, in a scope of later years",
                         shares(byDecade: false, leavesOut: true,
                                scope: "Foreign Relations of the United States, 1981–1988, Volume XVI, South America",
                                years: 1981...1988),
                         of: byDecade)
        document.variant(trajectoriesTitle + ", by decade", shares(byDecade: true, leavesOut: true), of: byDecade)
        ExportProof.check(document.text, file: "person-analytics.md")
    }

    // MARK: The word cloud

    /// The kit's files the word cloud's export prints from: the statement, the sources, the counts' nouns, a working
    /// corpus's coverage, the cloud's own scopes and its export's builders.
    private static let wordCloudFiles = statementFiles
        + ["FRUSCoreKit/Models/WorkingCorpusResolver.swift", "FRUSCoreKit/Analytics/WordCloud/",
           "FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift"]

    /// What the word cloud's export is built from, as the screen holds it.
    private struct CloudState {
        /// The scope's title, which heads the image and is the CSV's scope.
        var title: String
        /// The documents counted.
        var documentCount: Int
        /// Every word counted under the lens after the filters: the share column's denominator.
        var totalTokens: Int
        /// A working corpus's coverage on the device, or `nil` for any other scope.
        var coverage: WorkingCorpusResolution?
        /// How much of a saved search is counted, or `nil` for any other scope and for a search counted whole.
        var searchCut: SavedSearchCut?
        /// The Distinctive ranking, or `nil` under Frequency.
        var ranking: KeynessCloud.Ranking?
        /// The words the image's layout was offered: the cloud's words under Frequency, the over-represented ones
        /// under Distinctive.
        var offeredTerms: Int
        /// Words hidden by hand in this cloud.
        var hidden = 0
        /// Words on the reader's global stop list.
        var globalStops = 0
        /// Words on the reader's stop list for the lens.
        var lensStops = 0
        /// The volumes the device has indexed, set against the catalog (row L118).
        var indexedVolumes: AnalyticsProvenance.IndexedVolumes

        /// The loaded result, as the builders read it: its counts, under "All terms", counted in dictionary forms. Its
        /// words are left out, since no sentence of the export names one.
        var result: WordCloudResult {
            WordCloudResult(terms: [], documentCount: documentCount, totalTokenCount: totalTokens, lens: .allTerms,
                            languageAnalysis: .fullyWorking)
        }
    }

    /// The Word Cloud's settings as a reader who never changed them has them: the kit's defaults, which
    /// `WordCloudSettings` reads where nothing is stored.
    private static let cloudTuning = WordCloudTuning(
        minimumLength: WordCloudTuning.minimumLength(fromSetting: nil),
        minimumCount: WordCloudTuning.minimumCount(fromSetting: nil),
        foldPlurals: WordCloudTuning.foldPlurals(fromSetting: nil),
        filterMarkings: WordCloudTuning.filterMarkings(fromSetting: nil))

    /// The word cloud's statement, as `WordCloudView.cloudProvenance` calls the kit's builder under the "All terms"
    /// lens, with FRUS boilerplate removed (the switch's default) and the counts grouped in the fixed host's locale,
    /// where the view groups them in the reader's.
    private static func cloudStatement(_ cloud: CloudState) -> AnalyticsProvenance {
        WordCloudAnalyticsExport.provenance(
            title: cloud.title, result: cloud.result, lens: .allTerms,
            lensLabel: ExportProofAppStrings.value("wordcloud.lens.all"), coverage: cloud.coverage,
            searchCut: cloud.searchCut, tuning: cloudTuning, excludeBoilerplate: true, hiddenByHand: cloud.hidden,
            globalStops: cloud.globalStops, lensStops: cloud.lensStops, ranking: cloud.ranking,
            indexedVolumes: cloud.indexedVolumes, locale: ExportProof.locale)
    }

    /// The caption under an exported image's title, as `WordCloudView.cloudFigureCaption(statement:drawnTerms:)` calls the kit's
    /// builder, for the fixed host.
    private static func cloudCaption(_ cloud: CloudState, drawn: Int) -> String {
        WordCloudAnalyticsExport.figureCaption(
            statement: ExportProof.stamped(cloudStatement(cloud)), result: cloud.result, lens: .allTerms,
            lensLabel: ExportProofAppStrings.value("wordcloud.lens.all"), hiddenByHand: cloud.hidden,
            coverage: cloud.coverage, searchCut: cloud.searchCut, drawnTerms: drawn,
            offeredTerms: cloud.offeredTerms, ranking: cloud.ranking, host: ExportProof.host)
    }

    @Test("The word cloud: its image's caption and its CSV, by frequency and by keyness")
    func wordCloud() throws {
        let app = ExportProofAppStrings.value
        let locale = ExportProof.locale
        let situations = try ExportProofSituations()
        let url = try #require(appBundledURL(forResource: "keyness-baseline", withExtension: "json"))
        let baseline = try KeynessBaselineFile(contentsOf: url)
        let reference = try #require(baseline.lenses[WordCloudLens.allTerms.rawValue])
        let library = baseline.provenance.volumeCount
        // The device has indexed every cataloged volume (row L118), and read the live listing on the day of the export,
        // when it named them all (the owner's answer 263).
        let catalog = Self.catalogedVolumeIds
        let everyVolume = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: catalog, catalog: Self.seriesCatalog)
        let corpusDocuments = baseline.provenance.documentCount
        // A scope's word total is the device's own count, which no bundled file holds: the corpus's mean per
        // document, times the scope's documents.
        let perDocument = Double(reference.totalTokens) / Double(corpusDocuments)
        let words = { (documents: Int) in Int((Double(documents) * perDocument).rounded()) }
        var corpusKeys: [String] = []
        for volume in ExportProofSituations.workingCorpusVolumes {
            let documents = try #require(situations.map.index.documentIDs(forVolume: volume))
            corpusKeys += documents.map { "\(volume)/\($0)" }
        }
        let unindexed = "frus1961-63v05"
        let indexedKeys = corpusKeys.filter { !$0.hasPrefix(unindexed + "/") }
        // The cloud's term limit (`WordCloudLoader.standardTermLimit`) and the most words an image places
        // (`WordCloudExporter.maxDrawnWords`); the layout is taken to place all it may.
        let termLimit = 1_000
        let drawn = 140
        // Taken as given: how many of a Distinctive ranking's scored words were used more here than in the corpus.
        let overRepresented = 412
        let number = { (value: Int) in value.formatted(.number.locale(locale)) }

        var document = ExportProofDocument(
            title: "The word cloud",
            intro: [
                "What a reader gets from the Word Cloud's export: the caption under the title of its image (PNG or PDF) and the preamble of its CSV. The caption is one line; the CSV carries the method. Every export here is at the Word Cloud's default settings, under the “All terms” lens, counted in dictionary forms.",
                "The Word Cloud builds both in the kit (`WordCloudAnalyticsExport.provenance` and `figureCaption`), and this proof calls those builders as the view does.",
                "This proof's device has indexed every volume, \(number(library)) of them, and FRUS Explorer read the live listing of published volumes on the day of the export, when it named the same volumes. The whole corpus's figures are the bundled keyness reference's (keyness-baseline.json, generated \(baseline.generated)), which counted every volume under these settings: \(number(corpusDocuments)) documents and \(number(reference.totalTokens)) words. A working corpus's word total is the device's own count, which no bundled file holds, so this proof takes the corpus's mean per document, \(String(format: "%.1f", perDocument)) words, times the scope's documents.",
                "Taken as given: the image places \(number(drawn)) words, the most it can; and a Distinctive ranking scores the scope's \(number(termLimit)) most frequent words, of which \(number(overRepresented)) are used more here than in the corpus.",
            ],
            strings: ExportProofStrings.kit(in: Self.wordCloudFiles)
                + ExportProofAppStrings.strings(in: ExportProofAppStrings.wordCloudViews))

        let whole = CloudState(title: app("wordcloud.scope.corpus.v2"), documentCount: corpusDocuments,
                               totalTokens: reference.totalTokens, offeredTerms: termLimit,
                               indexedVolumes: everyVolume)
        document.situation("1. All indexed volumes",
                           ["The Word Cloud of every volume the device has indexed, which here is every volume, ranked by frequency."])
        document.export("The image and the CSV")
        document.caption(Self.cloudCaption(whole, drawn: drawn))
        document.csv(Self.cloudStatement(whole))
        var curated = whole
        curated.hidden = 2
        curated.globalStops = 12
        curated.lensStops = 3
        curated.offeredTerms = termLimit - curated.hidden
        document.variant("With words hidden by hand and the reader's own stop lists",
                         Self.cloudStatement(curated), of: Self.cloudStatement(whole), hasFigure: false,
                         caption: Self.cloudCaption(curated, drawn: drawn),
                         baseCaption: Self.cloudCaption(whole, drawn: drawn),
                         note: "Two words hidden by hand, twelve on the reader's global stop list and three on the list for “All terms”. Its figures are taken to be those above.")
        var offline = whole
        offline.indexedVolumes = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: catalog,
                                                                    catalog: Self.offlineCatalog)
        document.variant("On a device that could not check online", Self.cloudStatement(offline),
                         of: Self.cloudStatement(whole), hasFigure: false,
                         caption: Self.cloudCaption(offline, drawn: drawn),
                         baseCaption: Self.cloudCaption(whole, drawn: drawn),
                         note: "Every volume indexed, as above, on a device that has not read the live listing of published volumes since it launched: offline, or every read failed.")

        let complete = WorkingCorpusResolution(indexedKeys: corpusKeys, totalCount: corpusKeys.count,
                                               missingVolumeIds: [])
        let corpus = CloudState(title: ExportProofSituations.workingCorpusName, documentCount: corpusKeys.count,
                                totalTokens: words(corpusKeys.count), coverage: complete, offeredTerms: termLimit,
                                indexedVolumes: everyVolume)
        document.situation("2. A working corpus of three volumes",
                           ["The Word Cloud of the working corpus “\(ExportProofSituations.workingCorpusName)”, which holds every document of \(ExportProofSituations.workingCorpusVolumes.joined(separator: ", "))."])
        document.export("The image and the CSV, by frequency")
        document.caption(Self.cloudCaption(corpus, drawn: drawn))
        document.csv(Self.cloudStatement(corpus))
        // The floor the app's ranking states (`KeynessCloud.minimumScopeCount(for:)`, L106's rule for #2080): the
        // measure's own or the count's minimum, whichever is higher, 3 at the defaults.
        var distinctive = corpus
        distinctive.ranking = KeynessCloud.Ranking(
            scores: [], candidateCount: termLimit, rankedAmongTopFrequent: true,
            minimumScopeCount: KeynessCloud.minimumScopeCount(for: Self.cloudTuning),
            referenceRetained: reference.terms.count, referenceDistinct: reference.distinctTerms,
            referenceTotal: reference.totalTokens,
            referenceCutoffCount: reference.cutoffCount, generated: baseline.generated, wordForm: .dictionary)
        distinctive.offeredTerms = overRepresented
        document.variant("By keyness (Distinctive)", Self.cloudStatement(distinctive),
                         of: Self.cloudStatement(corpus), hasFigure: false,
                         caption: Self.cloudCaption(distinctive, drawn: drawn),
                         baseCaption: Self.cloudCaption(corpus, drawn: drawn))
        var partial = corpus
        partial.coverage = WorkingCorpusResolution(indexedKeys: indexedKeys, totalCount: corpusKeys.count,
                                                   missingVolumeIds: [unindexed])
        partial.documentCount = indexedKeys.count
        partial.totalTokens = words(indexedKeys.count)
        partial.indexedVolumes = AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: catalog.subtracting([unindexed]),
                                                                    catalog: Self.seriesCatalog)
        document.variant("On a device that has not indexed one of its volumes", Self.cloudStatement(partial),
                         of: Self.cloudStatement(corpus), hasFigure: false,
                         caption: Self.cloudCaption(partial, drawn: drawn),
                         baseCaption: Self.cloudCaption(corpus, drawn: drawn),
                         note: "By frequency, on a device that has indexed every volume but \(unindexed).")

        // A saved search with more results than its cloud counts (row L172, the owner's answer 786): the owner's example,
        // *armistice* over the whole series.
        let searchLimit = 1_000, results = 6_987
        let search = CloudState(title: "Armistice", documentCount: searchLimit, totalTokens: words(searchLimit),
                                searchCut: SavedSearchCut(counted: searchLimit, total: results), offeredTerms: termLimit,
                                indexedVolumes: everyVolume)
        document.situation("3. A saved search",
                           ["The Word Cloud of the saved search “\(search.title),” which finds \(number(results)) documents. The cloud counts the search's first \(number(searchLimit)) results."])
        document.export("The image and the CSV, by frequency")
        document.caption(Self.cloudCaption(search, drawn: drawn))
        document.csv(Self.cloudStatement(search))
        ExportProof.check(document.text, file: "word-cloud.md")
    }

    // MARK: The trip packet

    /// The kit's files the trip packet's strings come from. Its own folder alone: the packet counts in its own English
    /// (`TripPacketEnglish`), not through `CountCopy`, whose "%@ documents" would claim a line it never wrote.
    private static let tripPacketFiles = ["FRUSCoreKit/TripPacket/"]

    @MainActor
    @Test("The trip packet: a plan's whole packet, one repository's slice, and records listed with their boxes")
    func tripPacket() async throws {
        let whole = TripPacketExporter(
            model: TripPacketExporterTests.oracleModel(), projectName: "Berlin, 1948",
            deliverables: ArchiveVisitDeliverables(includeCitationCrib: true),
            generatedOn: ExportProof.exportDate, seededDocumentCount: 57, resolvedDocumentCount: 55,
            timeZone: ExportProof.timeZone)
        var slice = whole
        slice.facilityScope = whole.includedRepositories.first
        var document = ExportProofDocument(
            title: "the trip packet",
            intro: [
                "What a researcher gets from an Archives Visit plan: its packet, which the app shows on its sheet and draws as a PDF, in three situations. The first two situations' plan is the exporter's own (`TripPacketExporterTests.oracleModel`): a central-file class; three lot files, one resolved to a series whose access is restricted and which NARA divides across two series, one that resolves to none, and one that footnotes cite without printing from it; a presidential library's collection; and a foreign archive that no repository serves. One document has a filmed substitute.",
                "Each paragraph is a block of the packet's text between blank lines, as the exporter writes it. The PDF's fonts, page breaks and links are not shown.",
                "Taken as given: the plan's 57 seeding documents, 55 of them indexed on this device; its documents, which the fixture numbers from 1 in each volume and cites as \"FRUS 1948 II\"; the reader's choice of deliverables, all four of them, the citation crib included; and the repository table and series facts the plan was built against.",
            ],
            strings: ExportProofStrings.kit(in: Self.tripPacketFiles))
        document.situation("1. A plan's whole packet", ["Every repository, with every deliverable."])
        document.export("The packet")
        document.blocks(whole.export())
        document.situation("2. One repository's slice", ["The same plan, scoped to \(slice.facilityScope ?? "")."])
        document.export("The packet")
        document.blocks(slice.export())
        let visit = await ArchiveVisitSeriesTests.visitForTheProof(), documents = visit.model.targets.reduce(0) { $0 + $1.drawnFrom.count }
        let bySeries = TripPacketExporter(
            model: visit.model, projectName: "Iran, 1951–1954", overlay: visit.overlay, generatedOn: ExportProof.exportDate,
            seededDocumentCount: documents, resolvedDocumentCount: documents, timeZone: ExportProof.timeZone)
        document.situation("3. Records with their boxes", [
            "A plan of \(documents) documents, each with its volume's own source note: seven of *Tehran Embassy Files*, one of which cites a lot; two of *GTI Files*, one of whose notes prints no box; two of the Defense Department's, whose notes print an accession number and no series, and place it at the Washington National Records Center; three of a central file, one of whose notes prints a box; two whose notes name only a record group; six of the Carter Library's *National Security Affairs*; two of the Johnson Library's *National Security File*, one of whose notes prints no box; four of a lot cited through the Department of State; three more of the Defense Department's, two from one shipment, whose number one note prints with its record group and the other without, and one from another, whose note prints no record group; three of the Mutual Security Agency's, whose notes print a shipment's number and name no place for it; and five of the Central Intelligence Agency's, three of them from two jobs and two whose notes print no job number. The plan keeps a tier and a note that were set on Tehran Embassy Files' box 29, and a tier that was set on \"Box 70,\" when each box was a target of its own. It was built without the app's catalog files, so no target has a records line.",
        ])
        document.export("The packet")
        document.blocks(bySeries.export())
        ExportProof.check(document.text, file: "trip-packet.md")
    }

    // MARK: The method appendix

    /// The kit's files the method appendix's strings come from: its own, the scope's prose, the coverage lines and
    /// the counts.
    private static let methodAppendixFiles = ["FRUSCoreKit/Export/QueryMethodAppendix.swift",
                                              "FRUSCoreKit/Search/SearchScopeSignature.swift",
                                              "FRUSCoreKit/Models/DocumentEngagement.swift",
                                              "FRUSCoreKit/Models/CountCopy.swift"]

    @Test("The method appendix: the research export's query log, and a collection's appendix")
    func methodAppendix() throws {
        let host = QueryMethodAppendix.Host(appVersion: "1.1", resources: .none, locale: ExportProof.locale,
                                            calendar: ExportProof.calendar, timeZone: ExportProof.timeZone)
        let appendix = QueryMethodAppendixFixtureTests.appendix()
        var document = ExportProofDocument(
            title: "the method appendix",
            intro: [
                "What a researcher gets when an export lists the searches behind it, in the three places it prints: the research export's query log, as Markdown and as CSV, and the appendix that a collection's PDF and Word exports print. The trail is the appendix suite's own fixture (`QueryMethodAppendixFixtureTests.appendix()`): a project's searches, among them one over a working corpus of 1,200 documents and three by meaning, the last of them as FRUS Explorer 1.0 and 1.1 recorded it.",
                "Each paragraph is a block of the text between blank lines. The collection's appendix prints one line to a paragraph, and the CSV prints as one block.",
                "Taken as given: the searches the trail records, with their counts and times, and the day the fixture made the appendix (October 25, 2026, not the proofs' export day); the subject vocabulary, which the package's run does not read, so a scope prints its subject as recorded.",
            ],
            strings: ExportProofStrings.kit(in: Self.methodAppendixFiles))
        document.situation("1. A project's trail", ["Every search the fixture records, in one export."])
        document.export("The query log, as Markdown (frus-query-log.md)")
        document.blocks(appendix.markdown(for: host))
        document.export("The query log, as CSV (frus-query-log.csv)")
        document.blocks(appendix.csv(for: host))
        document.export("A collection's method appendix (PDF and Word)")
        document.blocks(appendix.plainTextLines(for: host).joined(separator: "\n\n"))
        ExportProof.check(document.text, file: "method-appendix.md")
    }

    // MARK: A collection's generated blocks

    /// The kit's files the generated blocks' strings come from.
    private static let collectionBlockFiles = ["FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift",
                                               "FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift",
                                               "FRUSCoreKit/Collections/CollectionDocumentPlan.swift",
                                               "FRUSCoreKit/Collections/CollectionExporter.swift",
                                               "FRUSCoreKit/Models/CountCopy.swift"]

    /// A generated block as an export prints it: its title, its line, and its rows, each indented by its level and
    /// followed by its second text after two spaces, as Word prints it; the Note on the Text's rows are its paragraphs.
    private static func blockText(_ block: CollectionGeneratedBlock) -> String {
        var parts = [block.title]
        if let line = block.coverageLine { parts.append(line) }
        if block.type == .noteOnTheText {
            parts += block.rows.map(\.text)
        } else if !block.rows.isEmpty {
            parts.append(block.rows.map { row in
                let second = row.secondaryText.flatMap { $0.isEmpty ? nil : "  " + $0 } ?? ""
                return String(repeating: "  ", count: row.indentLevel) + "- " + row.text + second
            }.joined(separator: "\n"))
        }
        return parts.joined(separator: "\n\n")
    }

    /// The block of `type` among a collection's resolved items.
    private static func generated(_ type: CollectionGeneratedBlockType,
                                  in items: [CollectionExportItem]) -> CollectionGeneratedBlock? {
        for case .generated(let block) in items where block.type == type { return block }
        return nil
    }

    @Test("A collection's generated blocks: the sentences each prints, where it prints them")
    @MainActor
    func collectionBlocks() async throws {
        var document = ExportProofDocument(
            title: "a collection's generated blocks",
            intro: [
                "What a reader gets from the blocks a collection's author adds after its documents, in each of its exports: a block's title, its line, and its rows, in situations where the blocks print their sentences. A row's second text follows it after two spaces, as Word prints it; the web page sets it in a smaller, gray type.",
                "Taken as given: the eight telegrams of 1946, vol. VI, that Run 1 of Wave 6 prep read (documents 470, 473 to 477, 480 and 486), with what the index at version 76 stores for them; the bundled file of what each volume's editors annotated (`volume-annotations-index.json`); in the Chronology, documents that its fixture cites as \"v1 d1.\", whose dates and presidents are the app's; and, in the Persons Index's rule, the ten people the index at version 78 tags in document 19 of 1955–1957, vol. VI. The last situation's collection is laid out as one of 24 documents was, and its tag is made up.",
                "Not shown: the Bibliography, whose rows are citations alone, and the rows of Sources & Archives, which list what the source notes give. The Persons Index's rows are in the last situation.",
            ],
            strings: ExportProofStrings.kit(in: Self.collectionBlockFiles))
        let telegrams = CollectionCoverageGapTests.telegrams
        let shipped = try CoverageFixtures.shippedAnnotations()

        // 1. What the telegrams cite that the collection does not hold.
        let cited = try await DocumentsCitedGapTests.items(
            DocumentsCitedGapTests.collection(telegrams, blocks: [DocumentsCitedGapTests.blockType]),
            source: try CitedReferencesFixtureSource(references: DocumentsCitedGapTests.telegramReferences))
        document.situation("1. Documents Cited, Not Included, over the eight telegrams",
                           ["The documents and pages the telegrams cite, each followed by the telegram citing it."])
        document.export("The block")
        document.blocks(Self.blockText(try #require(Self.generated(.documentsCited, in: cited))))

        // 2. A page that several documents begin on (L51's page fixture: the index's rows at version 76).
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("export-proof-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let page = try await DocumentsCitedGapTests.items(
            DocumentsCitedGapTests.collection([("frus1946v06", "d669")], blocks: [DocumentsCitedGapTests.blockType]),
            source: try CitedReferencesFixtureSource(store: try CitedPageFixtures.store(in: folder)))
        document.situation("2. A page that several documents begin on",
                           ["A collection of document 669 of 1946, vol. VI, whose note cites page 931, where documents 659 and 660 begin."])
        document.export("The block")
        document.blocks(Self.blockText(try #require(Self.generated(.documentsCited, in: page))))

        // 3. The line of coverage, where the volumes give a block nothing (L50).
        let coverage = CoverageBlockSource(volumeAnnotations: shipped)
        document.situation("3. The line of coverage",
                           ["Blocks whose volumes' editors annotated nothing they list: the line says so in place of a row."])
        document.export("The Persons Index over the eight telegrams")
        document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: telegrams, dataSource: coverage, locale: ExportProof.locale)))
        document.export("The Persons Index over the telegrams and a document of 1952–1954, vol. I, part 1")
        document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: telegrams + [("frus1952-54v01p1", "d1")], dataSource: coverage,
            locale: ExportProof.locale)))
        document.export("Sources & Archives over two documents of 1898")
        document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
            type: .archivalSources, documents: [("frus1898", "d1"), ("frus1898", "d2")], dataSource: coverage,
            locale: ExportProof.locale)))

        // 4. The telegrams' abbreviations and terms (L52: the index's rows at version 76).
        document.situation("4. Abbreviations & Terms over the eight telegrams",
                           ["Each term the telegrams link, in the volume's own words, with the documents that use it."])
        document.export("The block")
        document.blocks(Self.blockText(await AbbreviationsTermsTests.block(
            telegrams, TermsBlockSource(terms: AbbreviationsTermsTests.telegrams))))

        // 5. A block with nothing to list.
        document.situation("5. A block with nothing to list",
                           ["A collection of one telegram, whose notes name no archival file and which carries none of your tags."])
        document.export("Archival Files Cited")
        document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
            type: .archivalFilesCited, documents: [("frus1946v06", "d470")], dataSource: ArchivalFilesBlockSource(),
            locale: ExportProof.locale)))
        document.export("The Thematic Index")
        document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
            type: .thematicIndex, documents: [("frus1946v06", "d470")], dataSource: CoverageBlockSource(),
            locale: ExportProof.locale)))

        // 6. The Chronology across presidents (L54), its documents the fixture's.
        var chronology = ThreeBlocksBlockSource()
        chronology.terms = try ThreeBlocksTests.administrations()
        chronology.handovers = try PresidentialHandoversTests.bundled()
        chronology.dates = [
            "v1/d1": ThreeBlocksTests.day("1860-12-01"),
            "v1/d2": DocumentDateMetadata(dateISO: "1881-03-01", dateISOMax: "1881-09-30", precision: .month, certainty: nil),
            "v1/d3": ThreeBlocksTests.day("1881-07-02"),
            "v1/d4": ThreeBlocksTests.day("1881-09-19"),
            "v1/d5": ThreeBlocksTests.day("1881-09-20"),
        ]
        document.situation("6. The Chronology across presidents",
                           ["Six documents: one of December 1860, four of 1881, one of them dated on the day Garfield died, and one undated."])
        document.export("The block")
        document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
            type: .chronology, documents: (1...6).map { ("v1", "d\($0)") }, dataSource: chronology,
            locale: ExportProof.locale)))

        // 7. The Note on the Text, over four of the telegrams as their author set them. A document's number here is the
        // contents list's, 1 to 4. Until L193 the proof gave the Note the volume's (470, 473…), which the app never does.
        typealias Note = CollectionNoteOnTheText
        let four = [
            Note.Document(number: 1, hasTitle: true, hasDateLine: true, headnote: .appleIntelligence),
            Note.Document(number: 2, bodyDepth: .summaryOnly),
            Note.Document(number: 3, hasTitle: true, includesFootnotes: false, headnote: .person(name: "Jane Doe")),
            Note.Document(number: 4, bodyDepth: .index, includesSourceNote: false),
        ]
        let note = Note(documents: four, quotedPassageCount: 2,
                        wording: CollectionWording(json: #"{"bibliography":"Works Cited","researchNote":"Commentary"}"#))
        document.situation("7. The Note on the Text",
                           ["Four telegrams as their author set them: two retitled, one summarized, one listed by its citation, two with headnotes, two quoted passages, and two labels reworded."])
        document.export("The block")
        document.blocks(Self.blockText(try #require(note.block())))

        // 8. The Persons Index's rule, where it leaves no one (L134, #2228): R12's collection *R12 L112*.
        document.situation("8. The Persons Index's rule, where it leaves no one",
                           ["Four documents: three of 1946, vol. VI, whose editors tagged no one, and document 19 of 1955–1957, vol. VI, in which the editors tagged ten people, each of them once."])
        document.export("The block")
        document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
            type: .personsIndex, documents: CollectionBlocksPrintAndLinkGapTests.r12Documents,
            dataSource: CoverageBlockSource(volumeAnnotations: shipped,
                                            mentions: CollectionBlocksPrintAndLinkGapTests.documentNineteenMentions),
            locale: ExportProof.locale)))

        // 9. A collection across volumes, without numbers of its own and with them (L193; the owner's answers 1044 to 1049).
        typealias Lists = CollectionNumberedListTests
        var lists = try NumberedListSource.shipped()
        lists.mentions = Lists.carter.map { NumberedListSource.mention("Carter, Jimmy", $0.volumeId, $0.documentId, "President") }
        lists.tags = [.init(name: "Summits", documents: Array(Lists.carter.prefix(2)))]
        document.situation("9. A collection across volumes, without numbers of its own and with them",
                           ["A collection of 24 documents, in five of which the editors tagged Jimmy Carter: the collection's 10th to 12th, its 23rd and its 24th. Two of them carry a tag of its author's. First the lists name each document by its volume's number; then the collection numbers its documents itself, and its Note on the Text is the four telegrams' again."])
        for numbered in [false, true] {
            lists.documentNumbering = numbered ? CollectionDocumentNumbering(documents: Lists.collection) : nil
            for (type, name) in [(CollectionGeneratedBlockType.personsIndex, "The Persons Index"), (.thematicIndex, "The Thematic Index")] {
                document.export(numbered ? "\(name), the documents numbered" : name)
                document.blocks(Self.blockText(await CollectionGeneratedBlocks.resolve(
                    type: type, documents: Lists.collection, dataSource: lists, locale: ExportProof.locale)))
            }
        }
        document.export("The Note on the Text, the documents numbered")
        document.blocks(Self.blockText(try #require(Note(documents: four, numbersDocuments: true).block())))
        ExportProof.check(document.text, file: "collection-blocks.md")
    }

    // MARK: The folder

    /// The proofs this suite writes.
    static let proofFiles = ["semantic-map.md", "series-chronology.md", "series-cross-references.md",
                             "about-the-series.md", "archival-analytics.md", "corpus-analytics.md",
                             "cross-reference-analytics.md", "person-analytics.md", "word-cloud.md",
                             "trip-packet.md", "collection-blocks.md", "method-appendix.md"]

    @Test("Every proof in the folder is one this suite writes")
    func everyProofIsWritten() throws {
        let names = try FileManager.default.contentsOfDirectory(atPath: ExportProof.folder.path)
            .filter { $0.hasSuffix(".md") && $0 != "README.md" }
        #expect(Set(names).subtracting(Self.proofFiles).isEmpty,
                "No test writes \(Set(names).subtracting(Self.proofFiles).sorted()): remove it, or add its test.")
    }
}

// MARK: - ExportProofKeyMatcherTests

/// The proofs name the strings a paragraph was built from by matching their words to it, so a string can fit a sentence
/// that another wrote. These hold the rule for a string whose words all stand in a longer one's (row L126), in the
/// sentences that showed it was needed.
///
/// Version history:
///   1.0 — 2026-12-13 (row L126): initial implementation
///   1.1 — 2026-12-17 (row L129): a string whose value closes a quotation mark itself, with a period or a comma after it
@Suite("The proofs name the strings a paragraph was built from")
struct ExportProofKeyMatcherTests {

    /// The keys found in a paragraph made of `segments`, by a matcher that knows `values` alone.
    private static func keys(_ values: KeyValuePairs<String, String>, in segments: String...) -> [String] {
        ExportProofKeyMatcher(strings: values.map { ExportProofString(key: $0.key, value: $0.value, file: "") })
            .keys(in: segments.joined(separator: " · "), segments: segments)
    }

    @Test("A string is not named for a longer string's sentence")
    func longerStringWroteTheSentence() {
        let scope: KeyValuePairs = ["scope": "This figure only colors the %@.",
                                    "scope.part": "This figure only colors the %1$@, and shows %2$@ of them."]
        #expect(Self.keys(scope, in: "This figure only colors the 963 documents in the working corpus “Berlin,” and shows 874 of them.")
            == ["scope.part"])
        #expect(Self.keys(scope, in: "This figure only colors the 963 documents in the working corpus “Berlin.”") == ["scope"])
    }

    /// Search's last line for a working corpus closes the quotation mark in its own value, and the app sets the period
    /// inside it, or drops it after a name that ends in a mark (`SemanticMapPlateScope.insideQuotes`). Until row L129 the
    /// proof found no key for it.
    @Test("A string whose value closes a quotation mark is found where the mark after it is set inside, or dropped")
    func markInsideAQuotationMarkTheValueCloses() {
        let line: KeyValuePairs = ["corpus": "None in what you searched: the working corpus “%@”."]
        for printed in ["None in what you searched: the working corpus “Berlin.”",
                        "None in what you searched: the working corpus “Berlin, the blockade, etc.”",
                        "None in what you searched: the working corpus “Who Lost China?”",
                        "None in what you searched: the working corpus “Berlin”."] {
            #expect(Self.keys(line, in: printed) == ["corpus"], "\(printed)")
        }
        // The period is dropped only after a name that ends in a mark.
        #expect(Self.keys(line, in: "None in what you searched: the working corpus “Berlin”").isEmpty)

        let clause: KeyValuePairs = ["saved": "It was saved as the working corpus “%@”, which can scope a search."]
        #expect(Self.keys(clause, in: "It was saved as the working corpus “Berlin,” which can scope a search.") == ["saved"])
        #expect(Self.keys(clause, in: "It was saved as the working corpus “Who Lost China?” which can scope a search.")
            == ["saved"])
        #expect(Self.keys(clause, in: "It was saved as the working corpus “U.S.S.R.,” which can scope a search.") == ["saved"])
    }

    @Test("A string that fits two places is named for the one it wrote")
    func eachPlaceIsJudgedByItself() {
        let caption: KeyValuePairs = ["terms": "%1$@ of %2$@", "coverage": "%2$@ of %1$@ documents indexed on this device"]
        #expect(Self.keys(caption, in: "963 of 963 documents indexed on this device", "140 of 1,000 terms drawn")
            == ["coverage", "terms"])
        #expect(Self.keys(caption, in: "963 of 963 documents indexed on this device") == ["coverage"])

        // Both fit the paragraph whole, so the second sentence is found only by looking inside it.
        let headnotes: KeyValuePairs = ["person": "%1$@ wrote the headnote to %2$@.",
                                        "appleIntelligence": "Apple Intelligence wrote the headnote to %@."]
        let first = "Apple Intelligence wrote the headnote to document 470."
        #expect(Self.keys(headnotes, in: first) == ["appleIntelligence"])
        #expect(Self.keys(headnotes, in: first + " Jane Doe wrote the headnote to document 474.")
            == ["appleIntelligence", "person"])
    }

    /// The screens' proofs had a rule of their own for these three (row Copy-6m).
    @Test("A count's string is not named inside a longer string's text")
    func countInsideALongerText() {
        let results: KeyValuePairs = ["ofTotal": "%1$@ of %2$@ results", "page": "%1$@–%2$@ of %3$@ results"]
        #expect(Self.keys(results, in: "1–20 of 412 results") == ["page"])
        #expect(Self.keys(results, in: "100 of 412 results") == ["ofTotal"])
        let people: KeyValuePairs = ["documents": "%@ documents", "mentions": "Mentioned in %@ indexed documents"]
        #expect(Self.keys(people, in: "Mentioned in 37 indexed documents") == ["mentions"])
        let citations: KeyValuePairs = ["one": "A citation for %@ document", "many": "A citation for each of %@ documents"]
        #expect(Self.keys(citations, in: "A citation for each of 24 documents") == ["many"])
    }
}

#endif
