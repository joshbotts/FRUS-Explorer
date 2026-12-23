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
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif
#if canImport(WordCloudKit)
import WordCloudKit
#endif

// MARK: - The defect

/// A host whose volumes are on a server, as the web edition's are, could take only the device's sentences (#2197): its
/// readers were told of volumes "downloaded on this device", or "indexed on this device", by a server. The issue's four
/// places, made as a server host makes them (``LibraryPlace``).
///
/// Version history:
///   1.0 — 2026-12-19 (#2197): initial implementation
@Suite("A server host is told of this server, not of a device (#2197)")
struct LibraryPlaceDefectTests {

    /// The locale the counts and days are written in.
    private static let english = Locale(identifier: "en_US")

    /// What reads as a device's: a device, a download, or the reader's own library.
    private static func speaksOfADevice(_ text: String) -> Bool {
        ["device", "download"].contains { text.localizedCaseInsensitiveContains($0) }
    }

    @Test("Related, the semantic map, its availability lens and the packet say this server on a server")
    func aServerHostIsNotToldOfADevice() throws {
        // 1. Beyond your library, on Related Documents.
        let related = RelatedDocumentsCounts.offIndexCaption(documents: 94, volumes: 19, isCapped: false,
                                                             place: .server, locale: Self.english)
        #expect(related == "94 documents in 19 volumes this server does not serve read as close to this one as the matches ranked above.")

        // 2. The semantic map's export, colored by the availability lens.
        let loaded = try SemanticMapFixture.load()
        let map = SemanticMapExport.provenance(
            index: loaded.mapIndex, scopeLabel: nil, scopedDocumentCount: nil, lens: .availability,
            indexedVolumeCount: 4, figureTitle: "Semantic map", place: .server, locale: Self.english)
        let corpus = try #require(map.corpusStatement)
        #expect(corpus.hasSuffix("whether or not a volume is on this server. Only the 4 volumes indexed on this server can be opened from it."),
                "\(corpus)")
        #expect(map.extraCaveats.contains { $0.hasPrefix("Color lens in effect when this export was taken: On This Server.") },
                "\(map.extraCaveats)")
        #expect(map.plate?.coloring == "Colored by whether each volume is on this server")

        // 3. The availability lens itself, as the map's screen, its key and the series maps' plates name it.
        let lens = SemanticMapLens.availability
        #expect(lens.displayName(for: .server) == "On This Server")
        #expect(lens.legend(for: .server) == ["Not on this server", "On this server"])
        #expect(lens.plateColorSentence(for: .server) == "The colors show whether each document’s volume is on this server.")

        // 4. The Archives Visit packet's coverage report.
        let packet = TripPacketExporter(model: TripPacketExporterTests.oracleModel(), projectName: "Berlin, 1948",
                                        seededDocumentCount: 57, resolvedDocumentCount: 55, place: .server)
        #expect(packet.coverageReport.contains(
            "Of the 57 documents this plan is built from, 55 are indexed on this server. Targets from the other 2 may be missing."),
                "\(packet.coverageReport)")

        // None of it speaks of a device or a download.
        let said = [related, corpus, map.plate?.coloring ?? ""] + map.extraCaveats
            + [lens.displayName(for: .server), lens.plateColoring(for: .server), lens.plateColorSentence(for: .server)]
            + lens.legend(for: .server) + [packet.coverageReport]
        for text in said {
            #expect(!Self.speaksOfADevice(text), "A server host is told of a device: \(text)")
        }
    }
}

// MARK: - Each sentence, in the server's words

/// Each of the kit's sentences that speak of where the host's volumes are, in a server's words where a host says its
/// volumes are on one (#2197), and the device's, unchanged, where it says nothing or says `.device`: Related's caption,
/// the semantic map's statement and lens, the series maps', the analytics' corpus caveat and plates, About the Series'
/// and the archival exports' corpus lines, a working corpus's coverage, the method appendix, a citation-only card, a
/// collection's word cloud, and the packet's coverage line. The device's texts are pinned by their own suites and the
/// export proofs (`Docs/EditableContent/Proofs/`), and here where neither prints one beside the server's: the method
/// appendix's coverage preamble, its meaning caveat for one search and its caveat for searches that found nothing, and
/// the archival ranking's sentence for a scope. These hold the server's, and that `.device` is the form without a
/// place.
///
/// Version history:
///   1.0 — 2026-12-19 (#2197): initial implementation
@Suite("A server host's sentences, in its own words (#2197)")
struct LibraryPlaceSentenceTests {

    /// The locale the counts and days are written in, and the zone the days fall in.
    private static let english = Locale(identifier: "en_US")
    private static let utc = TimeZone(identifier: "UTC") ?? .current

    /// A statement's host on a server, and the same host as the app makes it, which names no place.
    private static let server = AnalyticsProvenance.Host(appVersion: "1.1", place: .server, locale: english,
                                                         timeZone: utc)
    private static let device = AnalyticsProvenance.Host(appVersion: "1.1", locale: english, timeZone: utc)

    /// When the host read the live listing: noon UTC on December 6, 2026.
    private static let checked = Date(timeIntervalSince1970: 1_796_558_400)

    /// The first `count` volumes of a catalog, named `v1`, `v2` and on.
    private static func named(_ count: Int) -> Set<String> { Set((0..<count).map { "v\($0 + 1)" }) }

    /// A catalog of `offered` volumes; with `checkedAt`, the live listing read then, naming `published` volumes.
    private static func catalog(_ offered: Int, checkedAt: Date? = nil,
                                published: Int? = nil) -> AnalyticsProvenance.SeriesCatalog {
        AnalyticsProvenance.SeriesCatalog(
            offeredVolumeIds: named(offered),
            listing: checkedAt.map { .init(publishedVolumeIds: named(published ?? offered), readAt: $0) })
    }

    /// The first `indexed` volumes of a catalog of `cataloged`, indexed where `place` says.
    private static func volumes(_ indexed: Int, of cataloged: Int, checkedAt: Date? = nil,
                                place: LibraryPlace = .server) -> AnalyticsProvenance.IndexedVolumes {
        AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: named(indexed),
                                           catalog: catalog(cataloged, checkedAt: checkedAt), place: place)
    }

    /// Whether two statements are the same but for the moment each was made.
    private static func same(_ one: AnalyticsProvenance, _ other: AnalyticsProvenance) -> Bool {
        var other = other
        other.exportDate = one.exportDate
        return one == other
    }

    /// The bundled series maps, over the semantic map's index, as the series maps' suites load them.
    private static func bundledMaps() throws -> (map: SemanticMapFixture.Loaded, maps: SeriesBundledMaps) {
        let map = try SemanticMapFixture.load()
        let maps = try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: map.mapIndex)
        return (map, maps)
    }

    // MARK: Related Documents

    @Test("Beyond your library's sentence, in one, many and the capped form")
    func relatedCaption() {
        let caption = { (documents: Int, volumes: Int, isCapped: Bool, place: LibraryPlace) in
            RelatedDocumentsCounts.offIndexCaption(documents: documents, volumes: volumes, isCapped: isCapped,
                                                   place: place, locale: Self.english)
        }
        #expect(caption(1, 1, false, .server)
                == "1 document in 1 volume this server does not serve reads as close to this one as the matches ranked above.")
        #expect(caption(94, 19, false, .server)
                == "94 documents in 19 volumes this server does not serve read as close to this one as the matches ranked above.")
        #expect(caption(4_096, 300, true, .server)
                == "At least 4,096 documents in 300 volumes this server does not serve read as close to this one as the matches ranked above.")
        for (documents, volumes, isCapped) in [(1, 1, false), (94, 19, false), (4_096, 300, true)] {
            #expect(caption(documents, volumes, isCapped, .device)
                    == RelatedDocumentsCounts.offIndexCaption(documents: documents, volumes: volumes,
                                                              isCapped: isCapped, locale: Self.english))
        }
    }

    // MARK: The semantic map and its lens

    @Test("The availability lens's name, key and plate lines; every other lens is the same on a server")
    func availabilityLens() {
        let lens = SemanticMapLens.availability
        #expect(lens.displayName(for: .server) == "On This Server")
        #expect(lens.legend(for: .server) == ["Not on this server", "On this server"])
        #expect(lens.legend(for: .server).count == lens.legend.count, "the key follows the palette's two indices")
        #expect(lens.plateColoring(for: .server) == "Colored by whether each volume is on this server")
        #expect(lens.plateColorSentence(for: .server) == "The colors show whether each document’s volume is on this server.")
        for lens in SemanticMapLens.allCases {
            #expect(lens.displayName(for: .device) == lens.displayName)
            #expect(lens.legend(for: .device) == lens.legend)
            #expect(lens.plateColoring(for: .device) == lens.plateColoring)
            #expect(lens.plateColorSentence(for: .device) == lens.plateColorSentence)
            guard lens != .availability else { continue }
            #expect(lens.displayName(for: .server) == lens.displayName)
            #expect(lens.legend(for: .server) == lens.legend)
            #expect(lens.plateColoring(for: .server) == lens.plateColoring)
            #expect(lens.plateColorSentence(for: .server) == lens.plateColorSentence)
        }
    }

    @Test("The semantic map's statement: its corpus sentence, its lens and its plate, a slice's too")
    func semanticMapStatement() throws {
        let index = try SemanticMapFixture.load().mapIndex
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: index.generated, locale: Self.english))
        let documents = CountCopy.documents(index.documentCount, locale: Self.english)
        let statement = { (lens: SemanticMapLens, count: Int?, slice: (from: String, to: String)?, place: LibraryPlace) in
            SemanticMapExport.provenance(index: index, scopeLabel: nil, scopedDocumentCount: nil, lens: lens,
                                         indexedVolumeCount: count, figureTitle: "Semantic map", slice: slice,
                                         place: place, locale: Self.english)
        }
        let server = statement(.availability, 4, nil, .server)
        #expect(server.corpusStatement == "Corpus: the map covers all \(documents) FRUS Explorer counted in the published series on \(day), and draws them whether or not a volume is on this server. Only the 4 volumes indexed on this server can be opened from it.")
        // A host that leaves out the count leaves out the sentence on what can be opened, as on a device.
        #expect(statement(.availability, nil, nil, .server).corpusStatement == "Corpus: the map covers all \(documents) FRUS Explorer counted in the published series on \(day), and draws them whether or not a volume is on this server.")
        #expect(server.extraCaveats.contains("Color lens in effect when this export was taken: On This Server. The lens changes only what the points are colored by, never where they sit."))
        #expect(server.plate?.coloring == "Colored by whether each volume is on this server")
        let slice = statement(.availability, 4, (from: "Volume A", to: "Volume B"), .server)
        #expect(slice.plate?.coloring == "Colored by whether each volume is on this server")
        // The corpus caveat prints the map's own statement, on a server too.
        #expect(server.corpusCaveat(for: Self.server) == server.corpusStatement)
        // `.device` is the statement without a place, under each lens and with a slice.
        for lens in SemanticMapLens.allCases {
            for slice in [nil, (from: "Volume A", to: "Volume B")] as [(from: String, to: String)?] {
                #expect(Self.same(statement(lens, 4, slice, .device),
                                  SemanticMapExport.provenance(index: index, scopeLabel: nil, scopedDocumentCount: nil,
                                                               lens: lens, indexedVolumeCount: 4,
                                                               figureTitle: "Semantic map", slice: slice,
                                                               locale: Self.english)),
                        "\(lens), sliced: \(slice != nil)")
            }
        }
    }

    // MARK: The series maps

    @Test("The series maps' statements: the corpus sentence, and the availability lens's plate lines")
    func seriesMapsStatements() throws {
        let (_, maps) = try Self.bundledMaps()
        let index = maps.index
        let day = try #require(AnalyticsProvenance.dayText(ofStamp: SeriesMapsExport.countedOn(index),
                                                           locale: Self.english))
        let corpus = "Corpus: the series maps cover the \(CountCopy.documents(index.rowCount, locale: Self.english)) FRUS Explorer counted in the published series on \(day), as the semantic map does. They are drawn whether or not a volume is on this server."
        let chronology = SeriesChronology(dates: maps.dates, colours: nil, scope: nil)
        let chronologyStatement = { (title: String?, place: LibraryPlace) in
            SeriesMapsExport.chronologyProvenance(
                index: index, chronology: chronology, scopeLabel: nil, scopedDocumentCount: nil,
                lens: SemanticMapLens.availability.displayName(for: place), figureTitle: title,
                coloringLens: .availability, place: place, locale: Self.english)
        }
        let graphStatement = { (title: String?, place: LibraryPlace) in
            SeriesMapsExport.graphProvenance(
                index: index, mask: nil, linkedDocuments: index.links.linkedDocuments, links: maps.links,
                scopeLabel: nil, scopedDocumentCount: nil, lens: SemanticMapLens.availability.displayName(for: place),
                figureTitle: title, labelledRanks: title == nil ? nil : Array(1...3), coloringLens: .availability,
                place: place, locale: Self.english)
        }
        let figure = chronologyStatement("Chronology", .server)
        #expect(figure.corpusStatement == corpus)
        #expect(chronologyStatement(nil, .server).corpusStatement == corpus)
        #expect(figure.plate?.coloring == "Colored by whether each volume is on this server")
        #expect(figure.plate?.paragraphs.contains { $0.contains("The colors show whether each document’s volume is on this server.") } == true,
                "\(figure.plate?.paragraphs ?? [])")
        let graph = graphStatement("Cross-references", .server)
        #expect(graph.corpusStatement?.hasPrefix(corpus) == true, "\(graph.corpusStatement ?? "")")
        #expect(graphStatement(nil, .server).corpusStatement?.hasPrefix(corpus) == true)
        #expect(graph.plate?.coloring == "Colored by whether each volume is on this server")
        for statement in [figure, graph] {
            let lines = statement.csvPreambleLines(for: Self.server) + statement.plateLines(for: Self.server).map(\.text)
            #expect(!lines.contains { $0.contains("downloaded") || $0.contains("this device") }, "\(lines)")
        }
        // `.device` is the statement without a place.
        for title in ["Chronology", nil] as [String?] {
            #expect(Self.same(chronologyStatement(title, .device),
                              SeriesMapsExport.chronologyProvenance(
                                index: index, chronology: chronology, scopeLabel: nil, scopedDocumentCount: nil,
                                lens: SemanticMapLens.availability.displayName, figureTitle: title,
                                coloringLens: .availability, locale: Self.english)))
            #expect(Self.same(graphStatement(title, .device),
                              SeriesMapsExport.graphProvenance(
                                index: index, mask: nil, linkedDocuments: index.links.linkedDocuments,
                                links: maps.links, scopeLabel: nil, scopedDocumentCount: nil,
                                lens: SemanticMapLens.availability.displayName, figureTitle: title,
                                labelledRanks: title == nil ? nil : Array(1...3), coloringLens: .availability,
                                locale: Self.english)))
        }
    }

    // MARK: The analytics' corpus caveat and plates

    @Test("The corpus caveat in its three cases, and a short plate's volumes, on a server")
    func analyticsCorpusCaveat() {
        let statement = { (volumes: AnalyticsProvenance.IndexedVolumes) in
            CorpusAnalyticsExport.provenance(terms: ["Berlin"], axis: .byYear, scopeLabel: nil,
                                             indexedVolumes: volumes, yearRange: 1861...1992, isNormalized: false,
                                             normalizationMode: .raw, unit: .documents)
        }
        let cases: [(AnalyticsProvenance.IndexedVolumes, String)] = [
            (Self.volumes(3, of: 553), "Corpus: counts cover only the 3 volumes indexed on this server, not the entire FRUS series."),
            (Self.volumes(553, of: 553, checkedAt: Self.checked), "Corpus: counts cover the whole FRUS series as checked online on December 6, 2026. All 553 published volumes are indexed on this server."),
            (Self.volumes(1, of: 1, checkedAt: Self.checked), "Corpus: counts cover the whole FRUS series as checked online on December 6, 2026. Its 1 published volume is indexed on this server."),
            (Self.volumes(553, of: 553), "Corpus: counts cover all 553 volumes this version of FRUS Explorer offers, and every one is indexed on this server. FRUS Explorer could not check online for volumes published since this version."),
            (Self.volumes(1, of: 1), "Corpus: counts cover the 1 volume this version of FRUS Explorer offers, and it is indexed on this server. FRUS Explorer could not check online for volumes published since this version."),
        ]
        let deviceHost = AnalyticsProvenance.Host(appVersion: "1.1", place: .device, locale: Self.english,
                                                  timeZone: Self.utc)
        for (volumes, sentence) in cases {
            let made = statement(volumes)
            #expect(made.corpusCaveat(for: Self.server) == sentence)
            // The caveat follows the host's place; a host that names none is the device's.
            #expect(made.corpusCaveat(for: deviceHost) == made.corpusCaveat(for: Self.device))
            #expect(made.corpusCaveat(for: Self.device).contains("indexed on this device"),
                    "\(made.corpusCaveat(for: Self.device))")
        }
        #expect(Self.server.place == .server && Self.device.place == .device)
        // A short plate names the server's volumes only in the case the device's names its own.
        #expect(AnalyticsProvenance.plateVolumes(Self.volumes(3, of: 553), locale: Self.english, timeZone: Self.utc)
                == "in the 3 volumes this server has indexed")
        #expect(AnalyticsProvenance.plateVolumes(Self.volumes(3, of: 553, place: .device), locale: Self.english,
                                                 timeZone: Self.utc)
                == "in the 3 volumes this device has indexed")
        for (indexed, checkedAt) in [(553, Self.checked), (553, nil)] as [(Int, Date?)] {
            #expect(AnalyticsProvenance.plateVolumes(Self.volumes(indexed, of: 553, checkedAt: checkedAt),
                                                     locale: Self.english, timeZone: Self.utc)
                    == AnalyticsProvenance.plateVolumes(Self.volumes(indexed, of: 553, checkedAt: checkedAt,
                                                                     place: .device),
                                                        locale: Self.english, timeZone: Self.utc))
        }
        // The form without a place is the device's.
        let ids = Self.named(3)
        let catalog = Self.catalog(553)
        #expect(AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: ids, catalog: catalog)
                == AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: ids, catalog: catalog, place: .device))
    }

    // MARK: About the Series

    @Test("About the Series' corpus lines and builders on a server")
    func seriesCorpusLines() throws {
        let lines: [(AnalyticsProvenance.SeriesCatalog, String)] = [
            (Self.catalog(553, checkedAt: Self.checked), "Corpus: these figures come from the whole FRUS series as checked online on December 6, 2026, all 553 published volumes. They do not depend on which volumes this server has indexed."),
            (Self.catalog(1, checkedAt: Self.checked), "Corpus: these figures come from the whole FRUS series as checked online on December 6, 2026, its 1 published volume. They do not depend on which volumes this server has indexed."),
            (Self.catalog(553, checkedAt: Self.checked, published: 555), "Corpus: these figures come from only the 553 volumes this version of FRUS Explorer offers, not the entire FRUS series as checked online on December 6, 2026. They do not depend on which volumes this server has indexed."),
            (Self.catalog(553), "Corpus: these figures come from all 553 volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes this server has indexed."),
            (Self.catalog(1), "Corpus: these figures come from the 1 volume this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes this server has indexed."),
        ]
        for (catalog, line) in lines {
            #expect(SeriesAnalyticsExport.corpusStatement(catalog: catalog, place: .server, locale: Self.english,
                                                          timeZone: Self.utc) == line)
            #expect(SeriesAnalyticsExport.corpusStatement(catalog: catalog, place: .device, locale: Self.english,
                                                          timeZone: Self.utc)
                    == SeriesAnalyticsExport.corpusStatement(catalog: catalog, locale: Self.english, timeZone: Self.utc))
        }
        let many = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 553))
        let one = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 1))
        let undated = "Corpus: these figures come from a data file that ships with FRUS Explorer, so they do not depend on which volumes this server has indexed."
        #expect(SeriesAnalyticsExport.corpusStatement(documentsCounted: many, place: .server, locale: Self.english)
                == "Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on October 20, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed.")
        #expect(SeriesAnalyticsExport.corpusStatement(sourceNotesCounted: many, place: .server, locale: Self.english)
                == "Corpus: these figures come from the source notes of the whole published FRUS series, as counted on October 20, 2026: 553 volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed.")
        #expect(SeriesAnalyticsExport.corpusStatement(sourceNotesCounted: one, place: .server, locale: Self.english)
                == "Corpus: these figures come from the source notes of the whole published FRUS series, as counted on October 20, 2026: 1 volume carries them. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed.")
        #expect(SeriesAnalyticsExport.corpusStatement(documentsCounted: nil, place: .server) == undated)
        #expect(SeriesAnalyticsExport.corpusStatement(sourceNotesCounted: nil, place: .server) == undated)
        #expect(SeriesAnalyticsExport.undatedCorpusStatement(for: .server) == undated)
        #expect(SeriesAnalyticsExport.undatedCorpusStatement(for: .device) == SeriesAnalyticsExport.undatedCorpusStatement)
        for counted in [many, one, nil] as [AnalyticsProvenance.SeriesCount?] {
            #expect(SeriesAnalyticsExport.corpusStatement(documentsCounted: counted, place: .device, locale: Self.english)
                    == SeriesAnalyticsExport.corpusStatement(documentsCounted: counted, locale: Self.english))
            #expect(SeriesAnalyticsExport.corpusStatement(sourceNotesCounted: counted, place: .device, locale: Self.english)
                    == SeriesAnalyticsExport.corpusStatement(sourceNotesCounted: counted, locale: Self.english))
        }
        // Each builder prints its corpus line in the server's words, and is the device's statement at `.device`.
        let catalog = Self.catalog(553, checkedAt: Self.checked)
        let builders: [(LibraryPlace) -> AnalyticsProvenance] = [
            { SeriesAnalyticsExport.production(figureTitle: "Timeliness", axisLabel: "Years", scopeLabel: nil,
                                               yearRange: 1861...1992, catalog: catalog, figure: .perYear,
                                               place: $0, locale: Self.english, timeZone: Self.utc) },
            { SeriesAnalyticsExport.geography(figureTitle: "Geography", axisLabel: "Regions", scopeLabel: nil,
                                              yearRange: nil, catalog: catalog, place: $0, locale: Self.english,
                                              timeZone: Self.utc) },
            { SeriesAnalyticsExport.provenance(figureTitle: "Sourcing", axisLabel: "Category", scopeLabel: nil,
                                               yearRange: nil, counted: many, noteCount: 10, hiddenCategories: [],
                                               place: $0, locale: Self.english) },
            { SeriesAnalyticsExport.administration(figureTitle: "Administrations", axisLabel: "Years",
                                                   scopeLabel: "Kennedy", yearRange: 1961...1963, counted: many,
                                                   includesEditorialNotes: false, place: $0, locale: Self.english) },
        ]
        let olds: [AnalyticsProvenance] = [
            SeriesAnalyticsExport.production(figureTitle: "Timeliness", axisLabel: "Years", scopeLabel: nil,
                                             yearRange: 1861...1992, catalog: catalog, figure: .perYear,
                                             locale: Self.english, timeZone: Self.utc),
            SeriesAnalyticsExport.geography(figureTitle: "Geography", axisLabel: "Regions", scopeLabel: nil,
                                            yearRange: nil, catalog: catalog, locale: Self.english,
                                            timeZone: Self.utc),
            SeriesAnalyticsExport.provenance(figureTitle: "Sourcing", axisLabel: "Category", scopeLabel: nil,
                                             yearRange: nil, counted: many, noteCount: 10, hiddenCategories: [],
                                             locale: Self.english),
            SeriesAnalyticsExport.administration(figureTitle: "Administrations", axisLabel: "Years",
                                                 scopeLabel: "Kennedy", yearRange: 1961...1963, counted: many,
                                                 includesEditorialNotes: false, locale: Self.english),
        ]
        let serverLines = [
            lines[0].1, lines[0].1,
            SeriesAnalyticsExport.corpusStatement(sourceNotesCounted: many, place: .server, locale: Self.english),
            SeriesAnalyticsExport.corpusStatement(documentsCounted: many, place: .server, locale: Self.english),
        ]
        for (builder, (old, line)) in zip(builders, zip(olds, serverLines)) {
            let made = builder(.server)
            #expect(made.corpusStatement == line, "\(made.figureTitle)")
            #expect(made.corpusCaveat(for: Self.server) == line, "\(made.figureTitle)")
            #expect(Self.same(builder(.device), old), "\(made.figureTitle)")
        }
    }

    // MARK: The archival exports

    @Test("The archival exports' corpus lines, a scope's sentence and Your Library on a server")
    func archivalExports() throws {
        let counted = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 553))
        let line = "Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes this server has indexed."
        #expect(ArchivalAnalyticsExport.corpusStatement(counted: counted, place: .server, locale: Self.english) == line)
        #expect(ArchivalAnalyticsExport.corpusStatement(counted: nil, place: .server)
                == "Corpus: these figures come from data files that ship with FRUS Explorer, not from the volumes this server has indexed.")
        for counted in [counted, nil] as [AnalyticsProvenance.SeriesCount?] {
            #expect(ArchivalAnalyticsExport.corpusStatement(counted: counted, place: .device, locale: Self.english)
                    == ArchivalAnalyticsExport.corpusStatement(counted: counted, locale: Self.english))
        }
        // The four builders that print it, and the ranking's sentence for a scope.
        let band = ArchivalEraBand.all[1]
        var flows = ArchivalFlowsData(
            focus: nil, focusCategory: nil, endpoints: [], allEndpoints: [], totalReferences: 100,
            sameUnitReferences: 0, topPairs: [], footnoteShare: 0.953, volumesWithEdges: 254, volumesScanned: 553,
            classBetweenReferences: 4_663, classBetweenPairs: 2_730, volumesBetweenCollections: 240)
        flows.seriesCount = counted
        let builders: [(LibraryPlace) -> AnalyticsProvenance] = [
            { ArchivalAnalyticsExport.ranking(band: band, lens: .centralFileClasses, weight: .volumes,
                                              hiddenUmbrella: nil, unitsReached: 75, bandVolumeCount: 27,
                                              scopeLabel: "1961-63", counted: counted, place: $0,
                                              locale: Self.english) },
            { ArchivalAnalyticsExport.network(focusName: "Whitman File", measure: .sharedVolumes, drawn: 6,
                                              aboveThreshold: 20, partnersTotal: 40, counted: counted, place: $0,
                                              locale: Self.english) },
            { ArchivalAnalyticsExport.flows(title: "Flows", axisLabel: "Axis", data: flows, place: $0,
                                            locale: Self.english) },
            { ArchivalAnalyticsExport.collectionTimeline(collectionName: "Whitman File", counted: counted,
                                                         place: $0, locale: Self.english) },
        ]
        let olds: [AnalyticsProvenance] = [
            ArchivalAnalyticsExport.ranking(band: band, lens: .centralFileClasses, weight: .volumes,
                                            hiddenUmbrella: nil, unitsReached: 75, bandVolumeCount: 27,
                                            scopeLabel: "1961-63", counted: counted, locale: Self.english),
            ArchivalAnalyticsExport.network(focusName: "Whitman File", measure: .sharedVolumes, drawn: 6,
                                            aboveThreshold: 20, partnersTotal: 40, counted: counted,
                                            locale: Self.english),
            ArchivalAnalyticsExport.flows(title: "Flows", axisLabel: "Axis", data: flows, locale: Self.english),
            ArchivalAnalyticsExport.collectionTimeline(collectionName: "Whitman File", counted: counted,
                                                       locale: Self.english),
        ]
        for (builder, old) in zip(builders, olds) {
            let made = builder(.server)
            #expect(made.corpusStatement == line, "\(made.figureTitle)")
            #expect(Self.same(builder(.device), old), "\(made.figureTitle)")
        }
        #expect(builders[0](.server).extraCaveats.contains(
            "Scope: only the volumes in “1961-63” are counted. The derivation behind this table is corpus-wide and is not narrowed to the volumes on this server, so the same scope gives the same figures on any server or device."))
        #expect(builders[0](.device).extraCaveats.contains(
            "Scope: only the volumes in “1961-63” are counted. The derivation behind this table is corpus-wide and is not narrowed to what this device has downloaded, so the same scope gives the same figures on any device."),
                "the device's sentence, beside the server's in one switch")
        // Your Library, counted from what the server has indexed.
        let profile = { (volumes: Int) in
            ArchivalLibraryProfile(noteCount: 1_200, volumeCount: volumes, composition: [], bands: [],
                                   collections: [], centralFileNoteCount: 300, unresolvedCollectionNoteCount: 40)
        }
        let library = { (volumes: Int, indexed: AnalyticsProvenance.IndexedVolumes) in
            ArchivalAnalyticsExport.library(title: "Where the documents come from", axisLabel: "A",
                                            profile: profile(volumes), indexedVolumes: indexed, locale: Self.english)
        }
        let partial = library(3, Self.volumes(3, of: 553))
        #expect(partial.scopeLabel == "This server’s indexed volumes")
        #expect(partial.extraCaveats.contains("Scope: counted from what this server has indexed. That is 1,200 source notes across the 3 indexed volumes that carry them, out of the 553 volumes FRUS Explorer offers."))
        #expect(partial.extraCaveats.contains("These figures change as this server indexes more volumes. Do not compare them with the figures for the whole series."))
        #expect(partial.corpusCaveat(for: Self.server)
                == "Corpus: counts cover only the 3 volumes indexed on this server, not the entire FRUS series.")
        #expect(library(1, Self.volumes(1, of: 553)).extraCaveats.contains("Scope: counted from what this server has indexed. That is 1,200 source notes in the 1 indexed volume that carries any, out of the 553 volumes FRUS Explorer offers."))
        let whole = library(553, Self.volumes(553, of: 553))
        #expect(!whole.extraCaveats.contains { $0.hasPrefix("These figures change") }, "\(whole.extraCaveats)")
        for statement in [partial, whole] {
            let lines = statement.csvPreambleLines(for: Self.server)
            #expect(!lines.contains { $0.contains("this device") || $0.contains("you have indexed") || $0.contains("Your indexed") },
                    "\(lines)")
        }
        // A device's library is the form without a place.
        #expect(Self.same(library(3, Self.volumes(3, of: 553, place: .device)),
                          ArchivalAnalyticsExport.library(
                            title: "Where the documents come from", axisLabel: "A", profile: profile(3),
                            indexedVolumes: AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: Self.named(3),
                                                                               catalog: Self.catalog(553)),
                            locale: Self.english)))
    }

    // MARK: A working corpus and the word cloud

    @Test("A working corpus's coverage and its save's statement, the word cloud's caveat, statement and caption on a server")
    func workingCorpusCoverage() {
        let partial = WorkingCorpusResolution(indexedKeys: ["v1/d1", "v1/d2"], totalCount: 5, missingVolumeIds: ["v2"])
        let single = WorkingCorpusResolution(indexedKeys: ["v1/d1"], totalCount: 1, missingVolumeIds: [])
        #expect(partial.coverageDescription(for: .server) == "2 of 5 documents indexed on this server")
        #expect(single.coverageDescription(for: .server) == "1 of 1 document indexed on this server")
        #expect(WordCloudAnalyticsExport.coverageCaveat(partial, place: .server)
                == "Coverage: 2 of 5 documents indexed on this server. These counts cover those documents alone. The working corpus’s other documents are in volumes this server has not indexed.")
        #expect(WordCloudAnalyticsExport.coverageCaveat(single, place: .server)
                == "Coverage: 1 of 1 document indexed on this server.")
        #expect(WordCloudAnalyticsExport.coverageCaveat(nil, place: .server) == nil)
        // The save's statement says it as the coverage does, with the screen's notes after it.
        let capture = WorkingCorpusCapture(name: "Berlin", keys: ["v1/d1", "v1/d2", "v2/d1", "v2/d2", "v2/d3"],
                                           sourceDescription: "From the semantic map, Berlin")
        #expect(capture.statement(coverage: partial, notes: ["Notes are not saved."], place: .server,
                                  locale: Self.english)
                == "From the semantic map, Berlin.\n2 of 5 documents indexed on this server.\nNotes are not saved.")
        for coverage in [partial, single] {
            #expect(capture.statement(coverage: coverage, notes: ["Notes are not saved."], place: .device,
                                      locale: Self.english)
                    == capture.statement(coverage: coverage, notes: ["Notes are not saved."], locale: Self.english))
            #expect(coverage.coverageDescription(for: .device) == coverage.coverageDescription)
            #expect(WordCloudAnalyticsExport.coverageCaveat(coverage, place: .device)
                    == WordCloudAnalyticsExport.coverageCaveat(coverage))
        }
        // The cloud's statement reads its volumes' place, and its caption its host's.
        let tuning = WordCloudTuning(
            minimumLength: WordCloudTuning.minimumLength(fromSetting: nil),
            minimumCount: WordCloudTuning.minimumCount(fromSetting: nil),
            foldPlurals: WordCloudTuning.foldPlurals(fromSetting: nil),
            filterMarkings: WordCloudTuning.filterMarkings(fromSetting: nil))
        let cloud = WordCloudResult(terms: [], documentCount: 2, totalTokenCount: 1_000, lens: .allTerms,
                                    languageAnalysis: .fullyWorking)
        let statement = { (place: LibraryPlace) in
            WordCloudAnalyticsExport.provenance(title: "Berlin", result: cloud, lens: .allTerms,
                                                lensLabel: "All terms", coverage: partial, tuning: tuning,
                                                excludeBoilerplate: true, hiddenByHand: 0, globalStops: 0,
                                                lensStops: 0, ranking: nil,
                                                indexedVolumes: Self.volumes(3, of: 553, place: place),
                                                locale: Self.english)
        }
        let server = statement(.server)
        #expect(server.extraCaveats.contains(WordCloudAnalyticsExport.coverageCaveat(partial, place: .server) ?? "—"),
                "\(server.extraCaveats)")
        #expect(!server.extraCaveats.contains { $0.contains("this device") }, "\(server.extraCaveats)")
        #expect(statement(.device).extraCaveats.contains(WordCloudAnalyticsExport.coverageCaveat(partial) ?? "—"))
        let caption = { (host: AnalyticsProvenance.Host) in
            WordCloudAnalyticsExport.figureCaption(statement: server, result: cloud, lens: .allTerms,
                                                   coverage: partial, drawnTerms: 40, offeredTerms: 1_204,
                                                   ranking: nil, host: host)
        }
        #expect(caption(Self.server).contains(" · 2 of 5 documents indexed on this server · "), "\(caption(Self.server))")
        #expect(caption(Self.device).contains(" · 2 of 5 documents indexed on this device · "), "\(caption(Self.device))")
    }

    // MARK: The method appendix

    @Test("The method appendix's coverage block and caveats on a server, in one and in many")
    func methodAppendix() {
        let corpus = UUID(uuidString: "00000000-0000-0000-0000-000000002197")!
        let coverage = QueryMethodAppendix.CorpusCoverage(
            corpusId: corpus, corpusName: "Berlin",
            coverage: EngagementCoverage(engagements: [:], totalCount: 10, openedCount: 0, annotatedCount: 0,
                                         collectedCount: 0, isOpenedComplete: true))
        let day = Date(timeIntervalSince1970: 1_766_000_000)
        let appendix = { (searches: Int) in
            QueryMethodAppendix(
                generatedAt: day,
                rows: (0..<searches).flatMap { _ in [
                    QueryMethodAppendix.Row(executedAt: day, queryText: "Kennan", count: .exact(match: 0, loaded: 0),
                                            indexedVolumeCount: 3, workingCorpusName: "Berlin",
                                            workingCorpusId: corpus),
                    QueryMethodAppendix.Row(executedAt: day, queryText: "the airlift",
                                            count: .exact(match: 100, loaded: 100),
                                            scopeSignature: SearchScopeSignature.semanticRouteSignature,
                                            indexedVolumeCount: 3),
                ] },
                corpusCoverage: [coverage])
        }
        let server = QueryMethodAppendix.Host(appVersion: "1.1", resources: .none, place: .server,
                                              locale: Self.english, calendar: Calendar(identifier: .gregorian),
                                              timeZone: Self.utc)
        let device = QueryMethodAppendix.Host(appVersion: "1.1", resources: .none, locale: Self.english,
                                              calendar: Calendar(identifier: .gregorian), timeZone: Self.utc)
        let snapshot = "Each count is what the search found when it ran, in the volumes indexed on the server or device that ran it at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count."
        let one = appendix(1).markdown(for: server)
        for sentence in [
            "Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection, as this server records them. It does not count what the searches found.",
            snapshot,
            "One of these searches found nothing. No document in the volumes indexed at the time matched it, which does not mean that the FRUS series holds none.",
            "One search ran by meaning rather than by keywords. An AI model on the server or device that ran it ranked documents by how closely they match the search, so its count is the length of that ranked list, not a number of matches. A zero there does not mean that any term is absent.",
        ] {
            #expect(one.contains(sentence), "No “\(sentence)” in \(one)")
        }
        let two = appendix(2).markdown(for: server)
        for sentence in [
            snapshot,
            "Of these searches, 2 found nothing. No document in the volumes indexed at the time matched them, which does not mean that the FRUS series holds none.",
            "Of these searches, 2 ran by meaning rather than by keywords. An AI model on the server or device that ran each search ranked documents by how closely they match it, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent.",
        ] {
            #expect(two.contains(sentence), "No “\(sentence)” in \(two)")
        }
        // The device's own words, which sit beside the server's in one switch and which no proof prints.
        let deviceOne = appendix(1).markdown(for: device)
        for sentence in [
            "Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection on this device. It does not count what the searches found.",
            "One search ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match the search, so its count is the length of that ranked list, not a number of matches. A zero there does not mean that any term is absent.",
        ] {
            #expect(deviceOne.contains(sentence), "No “\(sentence)” in \(deviceOne)")
        }
        #expect(appendix(2).markdown(for: device).contains(
            "Of these searches, 2 found nothing. No document in the volumes downloaded at the time matched them, which does not mean that the FRUS series holds none."))
        // Every rendering says so, and none speaks of a device or of downloads.
        for searches in [1, 2] {
            let rendered = [appendix(searches).markdown(for: server), appendix(searches).csv(for: server)]
                + appendix(searches).plainTextLines(for: server)
            for text in rendered {
                #expect(!text.contains("this device") && !text.contains("downloaded") && !text.contains("on the device"),
                        "\(text)")
            }
            // A device's host is the form without a place.
            let deviceHost = QueryMethodAppendix.Host(appVersion: "1.1", resources: .none, place: .device,
                                                      locale: Self.english, calendar: Calendar(identifier: .gregorian),
                                                      timeZone: Self.utc)
            #expect(appendix(searches).markdown(for: deviceHost) == appendix(searches).markdown(for: device))
            #expect(appendix(searches).coverageLines(place: .device, locale: Self.english)
                    == appendix(searches).coverageLines(locale: Self.english))
        }
        // A project's coverage line names the project, on a server as on a device.
        var project = appendix(1)
        project.projectName = "Berlin, 1948"
        #expect(project.coverageLines(place: .server, locale: Self.english)
                == project.coverageLines(locale: Self.english))
    }

    // MARK: A collection's preview and word cloud

    @Test("A citation-only card says that the volume is not on this server")
    func citationOnlyCard() {
        let metadata = CollectionExportMetadata(name: "Preview", note: nil,
                                                exportDate: CollectionRenderingFixtures.exportDate)
        let items: [CollectionExportItem] = [
            .document(CollectionExportDocument(
                documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, title: "Cuban Missile Crisis — d7",
                bodyText: "", citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 7.")),
        ]
        let page = { (place: LibraryPlace?) in
            var renderer = CollectionItemHTMLRenderer()
            renderer.citationOnlyVolumeIds = ["frus1961-63v11"]
            if let place { renderer.place = place }
            return renderer.pageHTML(metadata: metadata, items: items)
        }
        #expect(page(.server).contains("<p class=\"citation-card-note\">Volume not on this server — citation only</p>"))
        #expect(!page(.server).contains("Volume not downloaded"))
        #expect(page(nil).contains("<p class=\"citation-card-note\">Volume not downloaded — citation only</p>"))
        #expect(page(.device) == page(nil))
        // An export sets no citation-only volume, so its page is the same wherever it is made.
        let exported = { (place: LibraryPlace) in
            var renderer = CollectionItemHTMLRenderer()
            renderer.place = place
            return renderer.pageHTML(metadata: metadata, items: items)
        }
        #expect(exported(.server) == exported(.device))
    }

    @Test("A collection's word cloud: its counting line and why there are no distinctive terms, on a server")
    func collectionWordCloud() {
        let cloud = { (place: LibraryPlace?, dictionaryForms: Bool, distinctive: CollectionWordCloud.Distinctive?) in
            place.map {
                CollectionWordCloud(png: CollectionRenderingFixtures.cloudPNG, pixelWidth: 4, pixelHeight: 1,
                                    terms: [.init(term: "quarantine", count: 9), .init(term: "line", count: 2)],
                                    counting: .init(documentCount: 3, termCount: 2, dictionaryForms: dictionaryForms),
                                    distinctive: distinctive, place: $0)
            } ?? CollectionWordCloud(png: CollectionRenderingFixtures.cloudPNG, pixelWidth: 4, pixelHeight: 1,
                                     terms: [.init(term: "quarantine", count: 9), .init(term: "line", count: 2)],
                                     counting: .init(documentCount: 3, termCount: 2, dictionaryForms: dictionaryForms),
                                     distinctive: distinctive)
        }
        let notes = { (cloud: CollectionWordCloud) in cloud.tables(locale: Self.english).flatMap(\.notes) }
        let settings = CollectionWordCloud.Distinctive.unavailable(.settingsDiffer)
        let reference = CollectionWordCloud.Distinctive.unavailable(.noReference)
        #expect(notes(cloud(.server, true, settings)) == [
            "Counted in the full text of this collection’s 3 documents, notes included, whatever this export prints: each word in its dictionary form, leaving out common words and those hidden by the user on the server that made the export.",
            "The cloud shows every term counted.",
            "None is listed: the Word Cloud’s settings on the server that made this export count words differently from the FRUS corpus reference, so the two cannot be compared.",
        ])
        #expect(notes(cloud(.server, true, reference)).last
                == "None is listed: the server that made this export could not compare its count with the FRUS corpus reference.")
        // A count as printed keeps the device's line wherever it is made, as every note on words counted as printed
        // does; the other reasons name no place.
        #expect(notes(cloud(.server, false, nil)) == notes(cloud(.device, false, nil)))
        for reason in [CollectionWordCloud.Distinctive.Unavailable.noTermsAboveFloor(minimum: 3), .nothingOverRepresented] {
            #expect(notes(cloud(.server, true, .unavailable(reason))).last == notes(cloud(.device, true, .unavailable(reason))).last)
        }
        // `.device` is the cloud without a place.
        #expect(cloud(nil, true, nil).place == .device)
        for distinctive in [settings, reference, nil] as [CollectionWordCloud.Distinctive?] {
            for dictionaryForms in [true, false] {
                #expect(cloud(.device, dictionaryForms, distinctive).tables(locale: Self.english)
                        == cloud(nil, dictionaryForms, distinctive).tables(locale: Self.english))
            }
        }
    }

    // MARK: The packet

    @Test("The packet's coverage line on a server, in each of its cases")
    func packetCoverageLine() {
        #expect(TripPacketExporter.coverageLine(indexed: 1, of: 1, place: .server)
                == "The one document this plan is built from is indexed on this server.")
        #expect(TripPacketExporter.coverageLine(indexed: 51, of: 51, place: .server)
                == "All 51 documents this plan is built from are indexed on this server.")
        #expect(TripPacketExporter.coverageLine(indexed: 0, of: 1, place: .server)
                == "The one document this plan is built from is not indexed on this server, so its targets may be missing.")
        #expect(TripPacketExporter.coverageLine(indexed: 0, of: 57, place: .server)
                == "None of the 57 documents this plan is built from are indexed on this server, so their targets may be missing.")
        #expect(TripPacketExporter.coverageLine(indexed: 1, of: 2, place: .server)
                == "Of the 2 documents this plan is built from, 1 is indexed on this server. Targets from the other document may be missing.")
        #expect(TripPacketExporter.coverageLine(indexed: 1_055, of: 1_057, place: .server)
                == "Of the 1,057 documents this plan is built from, 1,055 are indexed on this server. Targets from the other 2 may be missing.")
        #expect(TripPacketExporter.coverageLine(indexed: 0, of: 0, place: .server)
                == "This plan is not built from any documents yet.")
        // Every case is the device's with the server named in its place, and `.device` is the device's.
        for seeded in 0...4 {
            for indexed in 0...seeded {
                let device = TripPacketExporter.deviceCoverageLine(indexed: indexed, of: seeded)
                #expect(TripPacketExporter.coverageLine(indexed: indexed, of: seeded, place: .device) == device)
                #expect(TripPacketExporter.coverageLine(indexed: indexed, of: seeded, place: .server)
                        == device.replacingOccurrences(of: "this device", with: "this server"))
            }
        }
        // The exporter reads its place, set on it or passed to it, and its packet names no device.
        let model = TripPacketExporterTests.oracleModel()
        var set = TripPacketExporter(model: model, projectName: "Berlin, 1948", seededDocumentCount: 57,
                                     resolvedDocumentCount: 55)
        #expect(set.place == .device)
        set.place = .server
        let passed = TripPacketExporter(model: model, projectName: "Berlin, 1948", seededDocumentCount: 57,
                                        resolvedDocumentCount: 55, place: .server)
        #expect(set.export() == passed.export())
        #expect(passed.coverageReport.contains(TripPacketExporter.coverageLine(indexed: 55, of: 57, place: .server)))
        #expect(!passed.export().contains("this device"))
        let device = TripPacketExporter(model: model, projectName: "Berlin, 1948", seededDocumentCount: 57,
                                        resolvedDocumentCount: 55, place: .device)
        #expect(device.export() == TripPacketExporter(model: model, projectName: "Berlin, 1948",
                                                      seededDocumentCount: 57, resolvedDocumentCount: 55).export())
    }
}
