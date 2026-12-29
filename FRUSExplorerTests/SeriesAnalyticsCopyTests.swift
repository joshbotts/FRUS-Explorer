// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - SeriesAnalyticsCopyTests

/// About the Series' and Chronology's own sentences, with the values the owner read them with (row L176, the owner's answer
/// 839). The words are language pins (decision 9 of the plan of record from 2026-10-14): a good reason to reword one is
/// enough, with the test brought to the new text in the same change.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("About the Series and Chronology say what they count, and what to do when they can't (L176)")
struct SeriesAnalyticsCopyTests {

    private static let english = Locale(identifier: "en_US")

    /// A file's source, for the wiring that no value shows.
    private static func source(_ path: String) throws -> String {
        try String(contentsOf: NaturalLanguageReadinessScanTests.repoRoot.appending(path: path), encoding: .utf8)
    }

    // MARK: - A scope

    @Test("A scope is called a scope, with its name's closing mark after the period")
    func scopeLines() throws {
        #expect(SeriesAnalyticsCopy.scopeLine("Kennedy’s Soviet volumes")
            == "These charts count only the volumes in your scope, “Kennedy’s Soviet volumes.” To see the rest, choose Whole "
            + "series above.")
        #expect(SeriesAnalyticsCopy.administrationsScopeLine("1961–63")
            == "These charts count only the volumes in your scope, “1961–63.” An administration’s coverage span isn’t shown, "
            + "because the app has it only for the whole series. To see the rest, choose Whole series above.")
        #expect(SeriesAnalyticsCopy.scopeLine("Relations with the U.S.S.R.").contains("“Relations with the U.S.S.R.” To see"))
        // The menu item the sentences name.
        #expect(try Self.source("FRUSExplorer/SeriesAnalytics/SeriesScopeBar.swift").contains("defaultValue: \"Whole series\""))
        for page in ["SeriesProductionDashboard", "SeriesGeographyDashboard", "AdministrationProfilesDashboard"] {
            let source = try Self.source("FRUSExplorer/SeriesAnalytics/\(page).swift")
            #expect(!source.contains("Scoped to the"), "\(page)")
        }
    }

    @Test("The running total counts volumes by the year each was printed, and in a scope says that it is the scope's")
    func runningTotal() throws {
        #expect(SeriesAnalyticsCopy.cumulativeCaption(553, isScoped: false, locale: Self.english)
            == "The series has grown to the 553 volumes in the app’s catalog. Each is counted from the year it was printed.")
        #expect(SeriesAnalyticsCopy.cumulativeCaption(27, isScoped: true, locale: Self.english)
            == "The 27 volumes in this scope, each counted from the year it was printed.")
        #expect(SeriesAnalyticsCopy.cumulativeCaption(1, isScoped: true, locale: Self.english)
            == "The 1 volume in this scope, counted from the year it was printed.")
        // The foot's count is the catalog's, on both pages that give it: a scope's 27 were "the 27 cataloged volumes".
        let production = try Self.source("FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift")
        #expect(production.contains("Text(CountCopy.phrase(entries.count,"))
        let geography = try Self.source("FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift")
        #expect(geography.contains("Text(CountCopy.phrase(catalog.volumesWithAnyRegion,"))
        #expect(geography.contains("then: [CountCopy.phrase(catalog.totalVolumes,"))
    }

    // MARK: - Regions

    @Test("The chart of regions draws a row for every region in every decade, and its table and VoiceOver leave the zeros out")
    func regionsChart() throws {
        let page = try Self.source("FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift")
        #expect(page.contains("Self.regionalEmphasisChart(shares, domain: domain)"))
        #expect(page.contains("ForEach(SeriesGeographyData.stacked(shares)) { point in"))
        #expect(page.contains("SeriesDecadeChart.stops(shares.map {"), "VoiceOver's stops are made from the rows without the zeros (L188)")
        #expect(page.contains("inspector: ChartInspectorAdapters.regionTrendTable(shares),"))
    }

    /// Row L176, the owner's answer 865: the same line under each of the two charts of shares by decade, and in what it saves.
    @Test("Both charts of shares by decade say under them how few volumes the last decade has, and pass it to their files")
    func aLastDecadeWithFewVolumes() throws {
        for (name, files) in [("SeriesGeographyDashboard", "figure: .regionTrend, lastDecade: lastDecade,"),
                              ("SourceProvenanceDashboard", "figure: .provenanceTrend, lastDecade: lastDecade,")] {
            let page = try Self.source("FRUSExplorer/SeriesAnalytics/\(name).swift")
            #expect(page.contains("let lastDecade = data.lastDecade(in: domain), decades = SeriesDecades("), "\(name)")
            #expect(page.contains("lastDecade?.note(isScoped: scope.isNarrowed)].compactMap { $0 },"), "\(name)")
            #expect(page.contains(files), "\(name)")
            #expect(page.contains("            notes: notes,\n"), "\(name): its card helper hands the lines on")
        }
        // Under the chart, and not in it: the chart is drawn again in the saved figure, whose plate has the line.
        let card = try Self.source("FRUSExplorer/SeriesAnalytics/SeriesChartCard.swift")
        let chart = try #require(card.range(of: "            content()\n")), line = try #require(card.range(of: "Text(note)"))
        #expect(chart.upperBound < line.lowerBound)
    }

    /// Row L176, the owner's answer 866, in Person Analytics' words (answer 838).
    @Test("Each of the three charts by decade says that it counts whole decades where the reader's own years cut one, and its files say so")
    func wholeDecades() throws {
        #expect(PersonAnalyticsCopy.wholeDecadesNote(outside: 1933...1945)
                == "By decade, this chart counts whole decades, so it includes years outside 1933–1945.")
        for (name, charts) in [("SeriesGeographyDashboard", 1), ("SourceProvenanceDashboard", 2)] {
            let page = try Self.source("FRUSExplorer/SeriesAnalytics/\(name).swift")
            for text in ["PersonAnalyticsCopy.wholeDecadesNote(outside: domain)", "decadesAreCut: decades.holdYearsOutside)"] {
                #expect(page.components(separatedBy: text).count - 1 == charts, "\(name): \(text)")
            }
        }
    }

    /// Row L176, the owner's answer 866. Both charts count a scope's volumes, over a note that says so, and both captions said
    /// "across the whole series" all the same.
    @Test("The captions of the two charts that a scope narrows don't say that they count the whole series")
    func captionsUnderAScope() throws {
        let regions = try Self.source("FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift")
        #expect(regions.contains("\"How many volumes touch each region. A volume that covers several regions counts once in each, so these totals overlap.\""))
        let notes = try Self.source("FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift")
        #expect(notes.contains("\"How many source notes, from 1900 on, cite each kind of archival collection. In the whole series, the Central Decimal File dwarfs the rest. "))
        for page in [regions, notes] { #expect(!page.contains("each region across the whole series") && !page.contains("source notes across the whole series,")) }
    }

    /// What the second caption says of the whole series is read from the file that ships.
    @Test("bundled source notes: in the whole series the Central Decimal File dwarfs the rest, and in the volumes for 1969-76 it doesn't")
    func theDecimalFilesLead() throws {
        let index = try SourceProvenanceIndex(contentsOf: try #require(
            appBundledURL(forResource: "source-provenance-index", withExtension: "json")))
        func lead(_ data: SourceProvenanceData) -> Double {
            let shares = Dictionary(uniqueKeysWithValues: data.overallComposition.map { ($0.category, $0.share) })
            let others = shares.filter { $0.key != .centralDecimalFile }.values.max() ?? 0
            return (shares[.centralDecimalFile] ?? 0) / max(others, 0.000_1)
        }
        #expect(lead(SourceProvenanceData(index: index)) > 3)
        let nixon = Set(try testManifestEntries().filter { $0.subseries == "1969-76" }.map(\.volumeId))
        #expect(lead(SourceProvenanceData(index: index, scopeVolumeIds: nixon)) < 1)
    }

    // MARK: - Larger text

    /// The axis's labels and the legend are text inside the chart's height. At the largest size they took all of it, and the
    /// legend was drawn on over the line under the chart, which couldn't be read. Seen on an iPhone 17 (row L176).
    @Test("Each of the eleven charts gets more height where the reader's text is larger")
    func chartHeights() throws {
        var charts = 0
        for name in ["SeriesProductionDashboard", "SeriesGeographyDashboard", "SourceProvenanceDashboard",
                     "AdministrationProfilesDashboard"] {
            let page = try Self.source("FRUSExplorer/SeriesAnalytics/\(name).swift")
            #expect(!page.contains(".frame(height:"), "\(name) gives a chart a height of fixed points")
            charts += page.components(separatedBy: ".seriesChartHeight(").count - 1
        }
        #expect(charts == 11, "\(charts)")
    }

    #if os(iOS)
    @Test("The height is the chart's own at the standard text size and below it, and about three times that at the largest")
    @MainActor func chartHeightFollowsTheText() {
        func height(_ size: DynamicTypeSize) -> CGFloat {
            UIHostingController(rootView: Color.clear.seriesChartHeight(280).environment(\.dynamicTypeSize, size))
                .sizeThatFits(in: CGSize(width: 320, height: 5_000)).height
        }
        #expect(height(.large) == 280)
        #expect(height(.xSmall) == 280)
        #expect((280 * 2.5...280 * 4).contains(height(.accessibility5)), "\(height(.accessibility5))")
    }
    #endif

    // MARK: - An administration

    /// Kennedy's documents in the file that ships, as row L168 counted them.
    @Test("With documents dated to a span counted, the card says how many of them there are and how many have one day")
    @MainActor
    func kennedysDocuments() throws {
        let index = try #require(AdministrationProfilesStore().index)
        let kennedy = try #require(AdministrationProfilesData(index: index, includeEditorialNotes: true)
            .profiles.first { $0.id == "kennedy" })
        #expect(SeriesAnalyticsCopy.documents(kennedy.documentCount, oneDay: kennedy.pointDocCount, span: kennedy.rangeDocCount,
                                              locale: Self.english)
            == "10,376 (9,431 dated to one day, and 945 to a span)")
    }

    /// The owner's words (answer 861), and that they are true wherever they can stand.
    @Test("An empty list of a president's volumes says why, and it is so in each of the ten places where one can be empty")
    @MainActor
    func anEmptyListOfVolumes() throws {
        #expect(SeriesAnalyticsCopy.noVolumeToList == "In this scope, this administration’s documents are all dated to a span of "
            + "days. To list their volumes, turn on **Include documents dated to a span**.")
        let index = try #require(AdministrationProfilesStore().index)
        let subseries = Dictionary(grouping: try testManifestEntries(), by: \.subseries).mapValues { Set($0.map(\.volumeId)) }
        var empty: [String: Int] = [:]
        for (name, volumes) in subseries {
            let off = AdministrationProfilesData(index: index, includeEditorialNotes: false, scopeVolumeIds: volumes)
            let on = AdministrationProfilesData(index: index, includeEditorialNotes: true, scopeVolumeIds: volumes)
            for profile in off.profiles where off.volumeShares(for: profile.id).isEmpty {
                empty["\(profile.id) \(name)"] = profile.rangeDocCount
                #expect(profile.pointDocCount == 0 && profile.rangeDocCount > 0, "\(profile.id), \(name)")
            }
            #expect(on.profiles.allSatisfy { !on.volumeShares(for: $0.id).isEmpty }, "\(name), with the switch on")
        }
        #expect(empty.count == 10 && empty["kennedy 1952-54"] == 12, "\(empty)")
        // With no scope chosen no list is empty, so "in this scope" always has one.
        let whole = AdministrationProfilesData(index: index, includeEditorialNotes: false)
        #expect(whole.profiles.allSatisfy { !whole.volumeShares(for: $0.id).isEmpty })
        // The switch has that name, on the same page.
        #expect(try Self.source("FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift")
            .contains("defaultValue: \"Include documents dated to a span\""))
    }

    // MARK: - No data

    @Test("A page whose data can't be read says what to do, and each says which data")
    func noData() {
        let titles = SeriesAnalyticsCopy.Page.allCases.map(SeriesAnalyticsCopy.noDataTitle)
        #expect(titles == ["No Data on Volumes", "No Data on Regions", "No Data on Source Notes", "No Data on Administrations"])
        let subjects = ["volumes", "the places volumes cover", "source notes", "administrations"]
        for (page, subject) in zip(SeriesAnalyticsCopy.Page.allCases, subjects) {
            #expect(SeriesAnalyticsCopy.noData(page) == "The app couldn’t read its data on \(subject). Quit the app and open it "
                + "again. If this page still doesn’t load, check for an update to the app.")
        }
    }

    /// 45 of the 107 subseries are of a year before 1907, whose volumes print no source notes. The page asked whether the
    /// scope had any, so choosing one said that the data was unavailable, and took the scope menu away.
    @Test("The page about source notes says that its data can't be read only when it can't, and keeps its scope menu")
    @MainActor
    func aScopeWithNoSourceNotes() throws {
        let index = try #require(SourceProvenanceStore().index)
        let entries = try testManifestEntries()
        let volumes = { (subseries: String) in Set(entries.filter { $0.subseries == subseries }.map(\.volumeId)) }
        #expect(SourceProvenanceData(index: index, scopeVolumeIds: volumes("1861")).shareByDecade.isEmpty)
        #expect(!SourceProvenanceData(index: index, scopeVolumeIds: volumes("1961-63")).shareByDecade.isEmpty)
        let noted = Set((index.byVolume ?? []).map(\.volumeId))
        let without = Dictionary(grouping: entries, by: \.subseries).filter { $0.value.allSatisfy { !noted.contains($0.volumeId) } }
        #expect(without.count == 45 && without.keys.allSatisfy { (Int($0) ?? 9_999) <= 1906 }, "\(without.keys.sorted())")

        let page = try Self.source("FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift")
        let body = try #require(page.range(of: "var body: some View {").map { String(page[$0.upperBound...]) })
        let guarded = try #require(body.range(of: "if !indexHasData {\n                emptyState"))
        let menu = try #require(body.range(of: "SeriesScopeBar("))
        let none = try #require(body.range(of: "if data.shareByDecade.isEmpty {\n                    noNotesInScope"))
        #expect(guarded.lowerBound < menu.lowerBound && menu.lowerBound < none.lowerBound)
        #expect(page.contains("!(appState?.sourceProvenanceStore.index?.byDecade.isEmpty ?? true)"))
    }

    // MARK: - The collections

    /// A ranking of `rows` bars whose largest has `largest`, of `reached` collections, over `volumes` volumes.
    private static func ranking(rows: Int, of reached: Int, largest: Int = 1_640, withheld: Int? = nil,
                                volumes: Int = 122) -> ArchivalRanking {
        ArchivalRanking(rows: (0..<rows).map {
            ArchivalRankingRow(id: "\($0)", label: "\($0)", name: "\($0)", category: .presidentialLibrary, value: largest - $0)
        }, hiddenUmbrellaValue: withheld, unitsReached: reached, bandVolumeCount: volumes)
    }

    private typealias Volumes = TopCollectionsCopy.Volumes

    @Test("How many of how many collections, whose, and what share of whose source notes")
    func howManyCollections() throws {
        let eras = ArchivalEraBand.all
        func line(_ ranking: ArchivalRanking, share: Double?, eras: [ArchivalEraBand], scoped: Bool = false) -> String {
            TopCollectionsCopy.howMany(ranking, share: share,
                                       of: Volumes(count: ranking.bandVolumeCount, eras: eras, isScoped: scoped),
                                       locale: Self.english)
        }
        #expect(eras.map(\.title) == ["Through 1947", "1948–1960", "1961–1968", "1969–1976", "1977–1992"])
        #expect(line(Self.ranking(rows: 12, of: 753), share: 0.30, eras: [eras[1]])
            == "The list shows 12 of the 753 collections that the volumes for 1948–1960 draw on. Together they account for 30% of "
            + "those volumes’ source notes.")
        #expect(line(Self.ranking(rows: 12, of: 1_833, volumes: 553), share: 0.108, eras: [])
            == "The list shows 12 of the 1,833 collections that the whole series draws on. Together they account for 11% of its "
            + "source notes.")
        #expect(line(Self.ranking(rows: 9, of: 9), share: 0.45, eras: [eras[1]])
            == "The list shows all 9 collections that the volumes for 1948–1960 draw on. Together they account for 45% of those "
            + "volumes’ source notes.")
        #expect(line(Self.ranking(rows: 1, of: 1), share: 0.002, eras: [eras[1]])
            == "The list shows the 1 collection that the volumes for 1948–1960 draw on. It accounts for under 1% of those volumes’ "
            + "source notes.")
        #expect(line(Self.ranking(rows: 12, of: 753), share: nil, eras: [eras[1]])
            == "The list shows 12 of the 753 collections that the volumes for 1948–1960 draw on.", "it counts volumes")
        // The page's years pick eras that adjoin, so several read as one stretch.
        #expect(line(Self.ranking(rows: 12, of: 900), share: nil, eras: Array(eras[1...2])).contains("the volumes for 1948–1968 draw on"))
        #expect(line(Self.ranking(rows: 12, of: 900), share: nil, eras: Array(eras[0...1])).contains("the volumes for 1960 or earlier draw on"))
        #expect(line(Self.ranking(rows: 12, of: 40), share: nil, eras: [eras[0]]).contains("the volumes for 1947 or earlier draw on"))
        // In a scope it said "across the whole series".
        #expect(line(Self.ranking(rows: 12, of: 300, volumes: 27), share: 0.4, eras: [], scoped: true)
            == "The list shows 12 of the 300 collections that the volumes in this scope draw on. Together they account for 40% of "
            + "those volumes’ source notes.")
        #expect(line(Self.ranking(rows: 5, of: 5, volumes: 1), share: 0.4, eras: [], scoped: true)
            == "The list shows all 5 collections that the volume in this scope draws on. Together they account for 40% of that "
            + "volume’s source notes.")
        #expect(line(Self.ranking(rows: 12, of: 300), share: nil, eras: [eras[1]], scoped: true)
            .contains("that this scope’s volumes for 1948–1960 draw on."))
        #expect(line(Self.ranking(rows: 5, of: 5, volumes: 1), share: nil, eras: [eras[1]], scoped: true)
            .contains("that this scope’s volume for 1948–1960 draws on."))
    }

    @Test("The Central Files the list leaves out, against its largest collection, and none where they have no document")
    func centralFiles() {
        #expect(TopCollectionsCopy.centralFiles(Self.ranking(rows: 12, of: 753, withheld: 12_076), weight: .documents, locale: Self.english)
            == "The ranking leaves out the Central Files cited without years, which 12,076 documents name. The largest collection "
            + "here has 1,640. To see both, open Archival Analytics.")
        #expect(TopCollectionsCopy.centralFiles(Self.ranking(rows: 12, of: 753), weight: .documents) == nil)
        #expect(TopCollectionsCopy.method.hasPrefix("The colors show who holds the records, not the eleven kinds of source note above"))
        #expect(SourceProvenanceCategory.ordered.count == 11, "the kinds the paragraph counts")
        #expect(ArchivalEraBand.all.first?.startYear == 1861 && SourceProvenanceData.trendStartDecade == 1900,
                "the list's first era takes in years the charts leave out")
    }

    // MARK: - Chronology

    @Test("Chronology's count says what the chart and the list show of a long range, and how to see the rest")
    func chronologysCount() throws {
        func summary(_ documents: Int, chart: Bool = false, capped: Bool = false) -> String {
            ChronologyCopy.summary(documents, chartShowsAll: chart, isCapped: capped, locale: Self.english)
        }
        #expect(summary(6_938, chart: true, capped: true)
            == "6,938 documents. The chart shows them all, and the list the first 5,000. Choose fewer days to see the rest.")
        #expect(summary(4_990, capped: true)
            == "4,990 documents. The list shows the first 5,000. Choose fewer days to see the rest.")
        #expect(summary(1) == "1 document")
        #expect(ChronologyCopy.wideRanges(locale: Self.english)
            == "The list stops at 5,000 documents. The chart and the count above it cover the whole range.")
        let view = try Self.source("FRUSExplorer/Chronology/ChronologyView.swift")
        #expect(view.contains("defaultValue: \"Documents with no date aren’t shown.\""))
        #expect(view.contains("These documents are dated to a span that starts before your range or ends after it, so they’re listed "
                              + "here, not on the chart."))
    }

    @Test("When the dates don't load, Chronology says what to do, and never the system's own message")
    func chronologysFailure() throws {
        #expect(ChronologyCopy.failedTitle == "These Dates Didn’t Load")
        #expect(ChronologyCopy.failedDetail == "The app couldn’t read these dates, because the search index didn’t answer. Close "
            + "Chronology and open it again.")
        #expect(try Self.source("FRUSExplorer/Chronology/ChronologyView.swift").contains("description: Text(ChronologyCopy.failedDetail)"))
        #expect(!(try Self.source("FRUSExplorer/Chronology/ChronologyViewModel.swift")).contains("localizedDescription"))
    }
}
