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
import CryptoKit
#endif

// MARK: - The app's strings and wiring, as the export proofs copy them (row Copy-1)
//
// The package's run reads no app source (CLAUDE.md, FRUSCoreKit's entry), so the strings of the app's own that a proof
// prints, the chart titles and axis labels a view or a dashboard passes to the kit's builders, are copied here with
// their keys. Every statement a proof prints is built by the kit, the four views' since row Copy-1b, so what is copied
// beyond the strings is what a view decides before it calls a builder: its defaults, the arguments of its calls, and
// the few functions that turn the screen's state into those arguments. Xcode's run holds the copy to the app
// (`ExportProofAppStringsTests`, below): each value to the app's literal for its key, each call a proof copies to the
// keys it passes, each fact a proof relies on to the source, and each of those functions to the SHA-256 of its source.
// A failure prints what to paste.
//
// Version history:
//   1.0 — 2026-12-05 (row Copy-1): initial implementation
//   1.1 — 2026-12-05 (row Copy-1b): the strings and the functions of the statements Corpus, Cross-Reference and Person
//          Analytics and the Word Cloud built in their views are gone with the move of those statements into the kit
//          (the owner's answer 232); the facts pin each view's call of its kit builder instead
//   1.2 — 2026-12-06 (row L118): the facts follow the calls that pass the device's volumes set against the catalog,
//          and the catalog's rule (`AppState.catalogedVolumeIds`), which the proofs' device mirrors; the archival
//          whole-series builders take no count of the device's, so no fact pins one
//   1.3 — 2026-12-06 (row L118, the owner's answer 260): the archival whole-series calls pass the count and the day
//          of the file each was read from, and two facts pin where the app reads the authority's
//   1.4 — 2026-12-06 (row L118, the owner's answers 261 and 263): the facts follow the calls that pass the series as
//          FRUS Explorer last checked it online (the catalog, the live listing and when it was read) and About the
//          Series' files' own counts and days
//   1.5 — 2026-12-06 (row Copy-2a, the owner's answer 266): the Word Cloud's corpus scope is
//          `wordcloud.scope.corpus.v2`, "All Indexed Volumes"
//   1.6 — 2026-12-06 (row L119, the owner's answer 238): `exportGraphCSV()`'s digest re-taken. Its table names a
//          volume by `displayTitle`, the title a screen shows; the proof prints the CSV's preamble and not its rows,
//          so its copy and the proof are unchanged
//   1.7 — 2026-12-07 (row Copy-3, the owner's answer 284): four digests re-taken. `exportMapFigure` and
//          `exportGraphFigure` put a figure's markers on its short plate as well as in its CSV, and
//          `chronologyProvenance` and `graphProvenance` pass the lens's fragment for the facts line
//          (`SemanticMapLens.plateColoring`); ExportProofTests' copy does the same. On the owner's answer 287 the
//          same four again: the figures pass what the plate calls the scope (`plateScope`) and the lens itself
//          (`coloringLens`), and a small scope's markers join the scope's paragraph (`plate.scope`)
//   1.8 — 2026-12-10 (row 1.1's copy pass, the owner's answer 382): `exportMapFigure`'s digest re-taken. It names a
//          slice's two volumes by their short citations (`SemanticMapExport.sliceVolumeNames`), as ExportProofTests'
//          copy already does
//   1.9 — 2026-12-13 (row L126, #2213): three digests re-taken. `exportMapFigure` and `exportGraphFigure` measure how
//          much of the map or the graph the figure shows, and explain a small scope's markers only where one is in
//          view (`SemanticMapMarkers.explainedCount`), and `graphProvenance` passes that frame on. ExportProofTests'
//          copy does the same, and prints a figure of a part for each
//   1.10 — 2026-12-22 (row L169, the owner's answer 728): one digest re-taken. `exportGraphFigure` asks for the
//          markers' line of the graph (`figureCaveat(markedDocumentCount:on:locale:)`), which said they were on the
//          map. ExportProofTests' copy asks for the same one
//   1.11 — 2026-12-23 (row L176): two digests re-taken, and the facts of the calls the row changed. `exportMapFigure`
//          asks `sliceNames` for a slice's two volumes, as the screen does; the network's statement takes the graph
//          whole; and the word cloud's caption takes the lens's name and how many words the reader hid.
//          ExportProofTests' copies do the same. Both functions also say in new words that a figure couldn't be
//          drawn, which no proof prints
//   1.12 — 2026-12-25 (row L179): three digests and one fact re-taken, and one function added. `exportMapFigure` passes the
//          scale a slice was laid out at, `scopeExportSentence` reads a range of dates' line after a set's and a term's
//          (`dateRangeScopeSentence`, new here), and the series maps' `update` takes the range's first day, which
//          only scrolls Timeline. ExportProofTests' copy passes the scale and prints a range for each map
//   1.13 — 2026-12-29 (row L189, #2380 and #2392): two digests re-taken. `exportMapFigure` measures each region's name, and
//          passes a slice's scale on for the years down its side, and `exportGraphFigure` measures its labels at the
//          standard text size. ExportProofTests' copy measures the regions' names too, and three of its figures name one
//          region fewer: a president's term and a scope of volumes 11, and a range of dates 5
//   1.14 — 2026-12-30 (row L194): one digest and two facts re-taken. Corpus Analytics keeps its years as one value, which
//          opens on the same ones, and its statement is given the set it counts
//   1.15 — 2026-12-31 (row L195): one digest re-taken. `CorporaAxis.displayName(_:)` has the words for a corpus with no name
//          from `untitled`, since a file of its citations is named with them too. A proof's corpus has a name
//   1.16 — 2026-12-31 (row L209, the owner's answer 985): one fact re-taken. The ranking's call says when its rows have what a
//          file's number means, which its table has written since
//   1.17 — 2026-12-31 (row L217, the owner's answer 1126): nine digests re-taken, all the map's. What a scope comes to is read from the
//          reader's scope by itself, and what an export counts from what is in color, which one kind of volume shown alone narrows. An
//          export's scope line names the kind, and its sentence follows the scope's. `ExportProofSituations` makes both as the app does

#if canImport(Darwin)

// MARK: - ExportProofBuilder

/// One of the app's functions whose wiring a proof copies: its file, the line that opens it, its length in lines, and
/// the SHA-256 of its source from that line to the brace that closes it.
struct ExportProofBuilder: Sendable, Equatable {
    /// The file, by its path in the repository.
    let file: String
    /// The line that opens the function, from its first character.
    let opening: String
    /// Its length in lines.
    let lines: Int
    /// The SHA-256 of its lines, joined by newlines, in lowercase hexadecimal.
    let digest: String
}

// MARK: - ExportProofSourceFact

/// A line or a call of the app's that a proof relies on, read with each run of white space as one space.
struct ExportProofSourceFact: Sendable, Equatable {
    /// The file, by its path in the repository.
    let file: String
    /// The text.
    let text: String
}

// MARK: - ExportProofCallSite

/// The calls of one builder in one file, each by the keys of the strings it passes, in order.
struct ExportProofCallSite: Sendable, Equatable {
    /// The file, by its path in the repository.
    let file: String
    /// The call's name, through its opening parenthesis.
    let callee: String
    /// Each call's keys, in the order the calls stand in the file.
    let keys: [[String]]
}

// MARK: - ExportProofAppStrings

/// The app's strings a proof prints, and what Xcode's run holds them and the copied wiring to.
enum ExportProofAppStrings {

    /// The semantic map's view, which builds the map's and the series maps' exports.
    static let mapView = "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift"
    /// About the Series' four dashboards.
    static let seriesDashboards = ["FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                                   "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                                   "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                                   "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift"]
    /// Archival Analytics' views that pass strings to its builders.
    static let archivalViews = ["FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                                "FRUSExplorer/Analytics/ArchivalFlowsView.swift"]
    /// Cross-Reference Analytics' view.
    static let crossReferenceView = "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"
    /// Person Analytics' view.
    static let personView = "FRUSExplorer/Analytics/PersonAnalyticsView.swift"
    /// The Word Cloud's lenses' names and its scopes' titles.
    static let wordCloudViews = ["FRUSExplorer/Analytics/WordCloud/WordCloudLens+UI.swift",
                                 "FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift"]

    /// Each string, with its key and its file.
    static let entries: [ExportProofString] = [
        ExportProofString(key: "semanticMap.export.figureTitle",
                          value: "Semantic map",
                          file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift"),
        ExportProofString(key: "seriesMaps.chronology.export.title",
                          value: "The series’ chronology",
                          file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift"),
        ExportProofString(key: "seriesMaps.graph.export.title",
                          value: "The series’ cross-references",
                          file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift"),
        ExportProofString(key: "series.chart.lag.title",
                          value: "Publication lag over time",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift"),
        ExportProofString(key: "series.export.axis.lag",
                          value: "By print year, lag in years",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift"),
        ExportProofString(key: "series.chart.peryear.title",
                          value: "Volumes published per year",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift"),
        ExportProofString(key: "series.export.axis.perYear",
                          value: "By print year",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift"),
        ExportProofString(key: "series.chart.cumulative.title",
                          value: "Cumulative volumes published",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift"),
        ExportProofString(key: "series.export.axis.cumulative",
                          value: "By print year, running total",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift"),
        ExportProofString(key: "series.geography.trend.title",
                          value: "Regional emphasis over time",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift"),
        ExportProofString(key: "series.export.axis.regionTrend",
                          value: "By coverage decade, share of volumes",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift"),
        ExportProofString(key: "series.geography.totals.title",
                          value: "Overall regional emphasis",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift"),
        ExportProofString(key: "series.export.axis.regionTotals",
                          value: "By region, across the whole span",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift"),
        ExportProofString(key: "series.geography.countries.title",
                          value: "Most-covered countries",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift"),
        ExportProofString(key: "series.export.axis.topCountries",
                          value: "By country, volumes tagged",
                          file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift"),
        ExportProofString(key: "series.provenance.trend.title",
                          value: "Archival provenance over time",
                          file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift"),
        ExportProofString(key: "series.export.axis.provenanceMix",
                          value: "By coverage decade, share of source notes",
                          file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift"),
        ExportProofString(key: "series.provenance.composition.title",
                          value: "Overall provenance composition",
                          file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift"),
        ExportProofString(key: "series.export.axis.composition",
                          value: "By provenance, across the whole span",
                          file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift"),
        ExportProofString(key: "series.provenance.density.title",
                          value: "The documentary base by decade",
                          file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift"),
        ExportProofString(key: "series.export.axis.density",
                          value: "By coverage decade, source notes",
                          file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift"),
        ExportProofString(key: "series.admin.docs.title",
                          value: "Documents per administration",
                          file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift"),
        ExportProofString(key: "series.export.axis.adminDocuments",
                          value: "By administration, documents",
                          file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift"),
        ExportProofString(key: "series.admin.perYear.title",
                          value: "Volumes per Year in Office",
                          file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift"),
        ExportProofString(key: "series.export.axis.adminPerYear",
                          value: "By administration, volumes per year in office",
                          file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift"),
        ExportProofString(key: "archival.ranking.title.collections",
                          value: "Top collections by era",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.ranking.title.classes",
                          value: "Top central-file classes by era",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.library.composition.title",
                          value: "Where your documents come from",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.export.axis.composition",
                          value: "Kind of source",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.library.bands.title",
                          value: "Citation forms across your volumes",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.export.axis.bands",
                          value: "Era and kind of source",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.library.collections.title",
                          value: "Your most-cited collections",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.export.axis.collections",
                          value: "Collection",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.flows.top.title",
                          value: "The pairs with the most references",
                          file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift"),
        ExportProofString(key: "archival.flows.top.title.files",
                          value: "The pairs of central files with the most references",
                          file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift"),
        ExportProofString(key: "archival.flows.top.title.unprinted",
                          value: "The pairs with the most citations to unprinted material",
                          file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift"),
        ExportProofString(key: "archival.export.axis.flows.top",
                          value: "Pair of collections",
                          file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift"),
        ExportProofString(key: "crossRefAnalytics.ranking.heading",
                          value: "Most-Referenced Documents",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.axis.inDegree",
                          value: "Ranked by references received",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.distribution.heading",
                          value: "References per Document",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.axis.degree",
                          value: "Grouped by references received",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.matrix.heading",
                          value: "Volume Citation Heat Matrix",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.axis.matrix",
                          value: "Cross-volume citation counts",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.landmarks.heading",
                          value: "Landmark Documents (Influence)",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.axis.pageRank",
                          value: "Ranked by PageRank influence score",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "analytics.axis.decade",
                          value: "Decade",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "analytics.axis.year",
                          value: "Year",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "personAnalytics.ranking.heading",
                          value: "Most-Mentioned People",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "personAnalytics.comparison.heading",
                          value: "Mention Trajectories",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "personAnalytics.relationship.heading",
                          value: "Relationship Dynamics",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "wordcloud.lens.all",
                          value: "All terms",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudLens+UI.swift"),
        ExportProofString(key: "wordcloud.scope.corpus.v2",
                          value: "All Indexed Volumes",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift")
    ]

    /// The strings declared in `files`.
    /// - Parameter files: Paths in the repository.
    /// - Returns: Their entries, in the table's order.
    static func strings(in files: [String]) -> [ExportProofString] {
        entries.filter { files.contains($0.file) }
    }

    /// The value of `key`, or the key itself, with an issue recorded, when the table lacks it.
    /// - Parameter key: The key.
    /// - Returns: Its default value.
    static func value(_ key: String) -> String {
        guard let entry = entries.first(where: { $0.key == key }) else {
            Issue.record("\(key) is not in ExportProofAppStrings.entries: add it, with its file and the app's default value.")
            return key
        }
        return entry.value
    }

    /// The functions that turn a screen's state into the arguments a proof passes a builder.
    static let builders: [ExportProofBuilder] = [
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var effectiveNormalizationMode: AnalyticsNormalizationMode {",
                           lines: 3, digest: "369581e23a15787be482cdb0e8a59e0952c58c7aeb07edc10ffdd80b61fb206f"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var valueUnit: AnalyticsValueUnit {",
                           lines: 5, digest: "2c318bd9cb7902a0cc2b62406d65764c47547ec3b2853ceffdf2655b3053fc6a"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private func seedDefaultYearRange() {",
                           lines: 5, digest: "438f03b27eae71228ae2f81573ac75232417fcb5f9d7bb82d8922abf8bdfb476"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                           opening: "    private func seedDefaultYearRange() {",
                           lines: 5, digest: "0c25cbd2268b98e46238da4c2c711a4074533e2b5a55e0a5f85f754a45af49e5"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                           opening: "    private var periodGrainLabel: String {",
                           lines: 5, digest: "60d63b3b8524d63389a347e490b8063a4dccd416e438c506e7b490f6623c852b"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                           opening: "    private func seedDefaultYearRange() {",
                           lines: 5, digest: "0c25cbd2268b98e46238da4c2c711a4074533e2b5a55e0a5f85f754a45af49e5"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    var labelledClusters: [SemanticMapArtifacts.Cluster] {",
                           lines: 3, digest: "f9975fef8486bdd4a24c6283b4134f235b99c03643a7a769a1251e5e2eef8df5"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func payOwedScopeFrame() {",
                           lines: 7, digest: "cb26457c9832acf22fd4bed253b7d7452b022c5c991d3a4e511614cd0f4a4f90"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func applyMarkers() {",
                           lines: 4, digest: "3b339d3c417f05860a70a67fae375e64294bd9c1db46b021f7413562b62847d2"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private var readerSetScopeSentence: String? {",
                           lines: 5, digest: "287e916d360224e8fe8e66cda98d4e4cebd7a4d9a0fa632e47680f6fd61adf21"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private var termScopeSentence: String? {",
                           lines: 4, digest: "16bd3e94edf584dfda6031c2ec7e1581f0b951a6ea36fd44d4ed13d02b53cda3"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private var scopeExportSentence: String? {",
                           lines: 8, digest: "f077c290ab15593774c07ad35e4bc3160b35d1a3aa4da7d80be394982eddf2a4"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private var dateRangeScopeSentence: String? {",
                           lines: 4, digest: "9dc1572ad6a7203541e212541af7f4e3dca74812387bb1d7294eba85a6b24459"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportRegionsCSV() {",
                           lines: 14, digest: "89d7100e255d8d5592cd4a45b2f02d36dde920458f36b8717858f2c638d4ed8b"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportMapFigure(_ format: AnalyticsFigureFormat) {",
                           lines: 53, digest: "66801d634aabdc0874c665c2a8c6fa688cc4c485a0da81491e006fbc04070226"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func chronologyProvenance(_ chronology: SeriesChronology, index: SeriesMapArtifacts.Index,",
                           lines: 7, digest: "63cf0d925dea1f3ad46f96b01920e6d08d7f2c2d7e6c7fc4c3e444f1c53fd123"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func graphProvenance(_ maps: SeriesBundledMaps, figureTitle: String? = nil,",
                           lines: 9, digest: "ce9ac80fcbe04c6de581459d00e566e1b9b50e9da0cb98526270b5cf3c8a83d1"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportChronologyCSV() {",
                           lines: 5, digest: "73e024b4f051614e55ff0bf33ccb1ab133de7a04a76816eb0adac3bb694c3ce1"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportChronologyFigure(_ format: AnalyticsFigureFormat) {",
                           lines: 18, digest: "54f1ff04671d8f754c599752536a40c180581d9893e840a422377be5b6ed0008"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportGraphCSV() {",
                           lines: 9, digest: "0e1deaf7bbc403d7a26049774715dbe3eed48529a45ba7a29320d521c343e660"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportGraphFigure(_ format: AnalyticsFigureFormat) {",
                           lines: 35, digest: "65f278d94690fe2f01cf899e462c93bd10211e78543a9f3bc2fe8fff03428fcd"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Series/SeriesViewsModel.swift",
                           opening: "    func update(colours: [UInt8], lens: SemanticMapLens, scope: [UInt8]?, rangeFirstDay: Int32? = nil) {",
                           lines: 11, digest: "3be5b89f599ef34e84917f11a53137ff41eb1921de561a7447997413a77a5675"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Series/SeriesViewsModel.swift",
                           opening: "    private func applyToGraph() {",
                           lines: 14, digest: "206e5fcd20488c28506324664608b638729b26c68e47e3e5c7203cb61faa78be"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    private var layoutInputTerms: [TermCount] {",
                           lines: 4, digest: "90d846608ad350938fc7a95e0aa96551ba228987705042eda346a6119fa3cc66"),
        ExportProofBuilder(file: "FRUSExplorer/Browser/CorpusBrowseView.swift",
                           opening: "    static func displayName(_ corpus: WorkingCorpus) -> String {",
                           lines: 3, digest: "f1c7d9c0eef625cd93f82930e5e462c1dc20627819d2b57323cd266fd9adb46f")
    ]

    /// The calls whose keys a proof passes.
    static let callSites: [ExportProofCallSite] = [
        ExportProofCallSite(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                            callee: "SeriesAnalyticsExport.production(",
                            keys: [["series.chart.lag.title", "series.export.axis.lag"], ["series.chart.peryear.title", "series.export.axis.perYear"], ["series.chart.cumulative.title", "series.export.axis.cumulative"]]),
        ExportProofCallSite(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                            callee: "SeriesAnalyticsExport.geography(",
                            keys: [["series.geography.trend.title", "series.export.axis.regionTrend"], ["series.geography.totals.title", "series.export.axis.regionTotals"], ["series.geography.countries.title", "series.export.axis.topCountries"]]),
        ExportProofCallSite(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                            callee: "provenance: provenanceStatement(",
                            keys: [["series.provenance.trend.title", "series.export.axis.provenanceMix"], ["series.provenance.composition.title", "series.export.axis.composition"], ["series.provenance.density.title", "series.export.axis.density"]]),
        ExportProofCallSite(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                            callee: "SeriesAnalyticsExport.administration(",
                            keys: [["series.admin.docs.title", "series.export.axis.adminDocuments"], ["series.admin.perYear.title", "series.export.axis.adminPerYear"]]),
        ExportProofCallSite(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                            callee: "ArchivalAnalyticsExport.ranking(",
                            keys: [[]]),
        ExportProofCallSite(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                            callee: "ArchivalAnalyticsExport.library(",
                            keys: [["archival.library.composition.title", "archival.export.axis.composition"], ["archival.library.bands.title", "archival.export.axis.bands"], ["archival.library.collections.title", "archival.export.axis.collections"]]),
        ExportProofCallSite(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                            callee: "ArchivalAnalyticsExport.network(",
                            keys: [[]]),
        ExportProofCallSite(file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift",
                            callee: "ArchivalAnalyticsExport.flows(",
                            keys: [[]]),
        ExportProofCallSite(file: "FRUSExplorer/SourceExplorer/CollectionDetailView.swift",
                            callee: "ArchivalAnalyticsExport.collectionTimeline(",
                            keys: [[]]),
        ExportProofCallSite(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                            callee: "crossRefProvenance(",
                            keys: [["crossRefAnalytics.export.axis.inDegree"], ["crossRefAnalytics.export.axis.inDegree"], ["crossRefAnalytics.export.axis.degree"], ["crossRefAnalytics.export.axis.degree"], ["crossRefAnalytics.export.axis.matrix"], ["crossRefAnalytics.export.axis.matrix"], ["crossRefAnalytics.export.axis.pageRank"]])
    ]

    /// The lines and calls a proof relies on: the screens' defaults, and the arguments of the calls it copies.
    static let facts: [ExportProofSourceFact] = [
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                              text: "@State private var chartAxis: AnalyticsChartAxis = .byYear"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                              text: "@State private var compareNormalizationMode: AnalyticsNormalizationMode = .percentOfDocuments"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                              text: "private var normalizationMode: AnalyticsNormalizationMode = .raw"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                              text: "@State private var years = AnalyticsYears(bounds: ChartScrubRange.corpusFirstYear...Calendar.current.component(.year, from: Date()))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                              text: "terms: committedTerms, axis: chartAxis, scopeLabel: chartScope.set == nil ? chartScope.label : nil, set: chartScope.countedSet(resources: .bundled), indexedVolumes: appState.indexedVolumes, yearRange: yearRangeStart...yearRangeEnd, isNormalized: isNormalized, normalizationMode: effectiveNormalizationMode, unit: valueUnit, showsFitLine: showFitLine, decadesAreCut: decadesAreCut)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "private static let matrixVolumeLimit = 15"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "@State private var yearRangeStart: Int = 1861"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "figureTitle: figureTitle, axisLabel: axisLabel, counting: population ?? .documents(unmatched: unmatchedCount), excludedCount: excludedBrokenCount, scopeLabel: scopeLabel, indexedVolumes: appState.indexedVolumes, yearRange: effectiveYearRange, extra: extra, figure: figure)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "yearRangeIsCustom ? yearRange : nil"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "CrossReferenceAnalyticsExport.matrixCaveats(volumeLimit: Self.matrixVolumeLimit)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "counting: .volumes, extra: matrixCaveats)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "extra: [CrossReferenceAnalyticsExport.pageRankCaveat]))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "@State private var yearRangeStart: Int = 1861"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "@State private var byDecade = false"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "private var normalization: PersonTrajectoryNormalization = .raw"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "personProvenance(figureTitle: title, periodGrain: nil, valueMode: nil, figure: .ranking))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "personProvenance(figureTitle: title, periodGrain: periodGrainLabel, valueMode: normalization.pickerLabel, figure: trajectoryFigure))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "provenance: personProvenance(figureTitle: title, periodGrain: nil, valueMode: nil, figure: .ranking),"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "provenance: personProvenance(figureTitle: title, periodGrain: periodGrainLabel, valueMode: normalization.pickerLabel, figure: trajectoryFigure),"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: ".trajectories(byDecade: byDecade, isNormalized: isNormalized, leavesOutShares: leavesOutShares)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "deliver(table, personProvenance(figureTitle: title, periodGrain: periodGrainLabel, valueMode: nil))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "figureTitle: figureTitle, periodGrain: periodGrain, valueMode: valueMode, scopeLabel: scopeLabel, indexedVolumes: appState.indexedVolumes, yearRange: yearRangeStart...yearRangeEnd, decadesAreCut: cut, figure: figure)"),
        ExportProofSourceFact(file: "FRUSExplorer/Models/Manifest/ManifestStore.swift",
                              text: "let maxYear = source.compactMap { Self.subseriesEndYear($0.subseries) }.max() ?? 1992"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "private static let defaultEnd = SeriesChartKind.productionCeilingYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "@State private var yearStart = SeriesChartKind.floorYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "return store.catalogueEntries"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: yearStart...yearEnd, catalog: seriesCatalog, figure:"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: Set(entries.map(\\.volumeId)), listing: appState?.seriesListing)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "private static let defaultEnd = SeriesChartKind.coverageCeilingYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "@State private var yearStart = SeriesChartKind.floorYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: yearStart...yearEnd, catalog: seriesCatalog, figure: .regionTrend, lastDecade: lastDecade, decadesAreCut: decades.holdYearsOutside)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "let lastDecade = data.lastDecade(in: domain), decades = SeriesDecades(shares.map(\\.decade), for: domain)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: nil, catalog: seriesCatalog, figure:"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: Set(entries.map(\\.volumeId)), listing: appState?.seriesListing)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "private static let defaultEnd = SeriesChartKind.coverageCeilingYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "@State private var yearStart = SeriesChartKind.floorYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "@State private var hiddenCategories: Set<SourceProvenanceCategory> = []"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "SourceProvenanceData(index: appState?.sourceProvenanceStore.index, scopeVolumeIds: scope.volumeIds)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "let domain = effectiveDomain(userStart: yearStart, userEnd: yearEnd, kind: .coverage)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "counted: data.seriesCount, noteCount: data.totalSourceNotes, hiddenCategories: hiddenCategories.map(\\.displayName), figure: figure, lastDecade: lastDecade, decadesAreCut: decadesAreCut)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "figure: .provenanceTrend, lastDecade: lastDecade, decadesAreCut: decades.holdYearsOutside)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "figure: .density, decadesAreCut: decades.holdYearsOutside)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SourceProvenanceDashboard.swift",
                              text: "let lastDecade = data.lastDecade(in: domain), decades = SeriesDecades(shares.map(\\.decade), for: domain)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "private static let defaultEnd = SeriesChartKind.productionCeilingYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "@State private var yearStart = SeriesChartKind.floorYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "@State private var includeEditorialNotes = false"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: yearStart...yearEnd, counted: data.seriesCount, includesEditorialNotes: includeEditorialNotes, figure:"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesScopeBar.swift",
                              text: "setScope(SeriesScope(volumeIds: bucket.volumeIds, label: bucket.subseries))"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesScopeBar.swift",
                              text: "setScope(SeriesScope(volumeIds: subIds, label: \"\\(sub.category) · \\(sub.subcategory)\"))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "@State private var band: ArchivalEraBand = ArchivalEraBand.all[1]"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "private var unitLensRaw: String = ArchivalUnitLens.namedCollections.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "private var weightRaw: String = ArchivalWeight.documents.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "@State private var hidesUmbrella = true"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "let ranking = data.ranking(band: band, lens: unitLens, weight: weight, hidingUmbrella: hidesUmbrella)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "hiddenUmbrella: ranking.hiddenUmbrellaValue, unitsReached: ranking.unitsReached, bandVolumeCount: ranking.bandVolumeCount, noteCount: ranking.bandNoteCount, shownValue: ranking.shownValue, scopeLabel: scopeLabel, glossesWritten: ranking.rows.contains { $0.gloss != nil }, counted: ranking.seriesCount, umbrellaFlattensScale: ranking.hiddenUmbrellaFlattensScale)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "profile: profile, indexedVolumes: indexedVolumes)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "appState?.indexedVolumes ?? AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: [], catalog: .init(offeredVolumeIds: [], listing: nil))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/Export/AnalyticsProvenance+App.swift",
                              text: "let source = manifestStore.catalogueEntries return Set(source.filter { $0.sizeBytes >= 20_000 }.map(\\.volumeId))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/Export/AnalyticsProvenance+App.swift",
                              text: "AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: indexedVolumeIds, catalog: seriesCatalog)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/Export/AnalyticsProvenance+App.swift",
                              text: "AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: catalogedVolumeIds, listing: seriesListing)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/Export/AnalyticsProvenance+App.swift",
                              text: "guard let published = manifestStore.publishedVolumeIds, let readAt = manifestStore.listingReadAt else { return nil } return AnalyticsProvenance.SeriesCatalog.Listing(publishedVolumeIds: published, readAt: readAt)"),
        ExportProofSourceFact(file: "FRUSExplorer/Models/Manifest/ManifestStore.swift",
                              text: "diffResult.map { $0.listedVolumeIds.subtracting(newVolumeCatalog.waiting(at: now())) }"),
        ExportProofSourceFact(file: "FRUSExplorer/Models/Manifest/ManifestStore.swift",
                              text: "listedFiles = liveEntries relist() listingReadAt = now()"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "collections: collections, usage: CollectionUsageIndexStore.shared,"),
        ExportProofSourceFact(file: "FRUSExplorer/SourceExplorer/CollectionAuthorityStore.swift",
                              text: "shared?.seriesCount(countedWith: CollectionUsageIndexStore.shared?.seriesCount)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalCollectionsData+App.swift",
                              text: "authorityCount: AnalyticsProvenance.SeriesCount? = CollectionAuthorityStore.seriesCount, renumbered: [String: [ClosedRange<Int>]] = ProvenanceFlowIndexStore.shared?.renumbered ?? [:])"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "@State private var minimumStrength: Double = 0.25"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "private var measureRaw: String = ArchivalEdgeMeasure.sharedVolumes.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "@State private var expansionRaw: String = ArchivalUmbrellaExpansion.collapsed.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "ArchivalAnalyticsExport.network(graph, counted: CollectionAuthorityStore.seriesCount)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift",
                              text: "title: title, axisLabel: axis, data: data)"),
        ExportProofSourceFact(file: "FRUSExplorer/SourceExplorer/CollectionDetailView.swift",
                              text: "ArchivalAnalyticsExport.collectionTimeline( collectionName: record.name, counted: CollectionAuthorityStore.seriesCount))"),
        ExportProofSourceFact(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                              text: "renderer.frameAll(extent: Float(map.gridExtent))"),
        ExportProofSourceFact(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                              text: "seriesModel.update(colours: model.colourIndices, lens: model.appliedLens, scope: model.scope?.flags, rangeFirstDay: scopeDateRange?.firstDay)"),
        ExportProofSourceFact(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                              text: "clusters = BundledSemanticMap.index?.clusters ?? []"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "@AppStorage(WordCloudSettings.Keys.excludeBoilerplate) private var excludeBoilerplate = true"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "@AppStorage(WordCloudSettings.Keys.measure) private var measureRaw = KeynessCloudMeasure.frequency.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "@State private var lens: WordCloudLens = .allTerms"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "title: title, result: result, lens: lens, lensLabel: lens.label, coverage: coverage, searchCut: searchCut, tuning: WordCloudSettings.tuning, excludeBoilerplate: excludeBoilerplate, hiddenByHand: hiddenWords.union(sessionHiddenWords).count, globalStops: WordCloudSettings.globalStopwords.count, lensStops: WordCloudSettings.lensStopwords(lens).count, ranking: ranking, indexedVolumes: appState.indexedVolumes)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "statement: statement, result: result, lens: lens, lensLabel: lens.label, hiddenByHand: hiddenWords.union(sessionHiddenWords).count, coverage: coverage, searchCut: searchCut, drawnTerms: drawnTerms, offeredTerms: layoutInputTerms.count, ranking: ranking, host: .app)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "private static let termLimit = WordCloudLoader.standardTermLimit"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudLoader.swift",
                              text: "static let standardTermLimit = 1_000"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudExport.swift",
                              text: "static let maxDrawnWords = 140"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudSettings.swift",
                              text: "WordCloudTuning.minimumLength(fromSetting: store.object(forKey: Keys.minLength) as? Int)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudSettings.swift",
                              text: "WordCloudTuning.minimumCount(fromSetting: store.object(forKey: Keys.minCount) as? Int)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudSettings.swift",
                              text: "WordCloudTuning.foldPlurals(fromSetting: store.object(forKey: Keys.foldPlurals) as? Bool)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudSettings.swift",
                              text: "WordCloudTuning.filterMarkings(fromSetting: store.object(forKey: Keys.filterMarkings) as? Bool)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift",
                              text: "return Resolved(scope: scope, title: CorporaAxis.displayName(record),"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "report(AnalyticsExportDelivery.deliver(text: table.provenancedCSV(statement),"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "provenanceLine: { cloudFigureCaption(statement: statement, drawnTerms: $0) },")
    ]
}

#if !SWIFT_PACKAGE // reads the app's source, which the package's run never does
// MARK: - ExportProofAppStringsTests

/// That the proofs' copy of the app is still the app (row Copy-1).
///
/// The proofs print the app's strings from `ExportProofAppStrings` and pass the kit's builders what the views pass
/// them. These read the app's source, so they run in Xcode's target alone, and each failure says what to paste.
/// They are **wiring pins, not behaviour tests**: a change they catch is to be read, and the proof's copy brought to
/// it; the proofs then move, and `swift test --filter ExportProofTests` rewrites them.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1): initial implementation
///   1.1 — 2026-12-05 (row Copy-1b): the four views' statements are the kit's, so nothing here holds their wiring
///          by digest; the facts hold each view's call of its builder
///   1.2 — 2026-12-08 (row Copy-4, the owner's answer 308): the map's and the graph's figure builders re-taken, since
///          a figure's markers are said on its plate in sentences of their own and its caveat goes to its method alone
///   1.3 — 2026-12-09 (row Copy-5): the map's figure builder re-taken, and the facts of ten calls brought to the app,
///          each view's call now naming the figure its short plate is for (`figure:`) and Corpus Analytics' its fit
///          line; where one dashboard's figures share a call, the fact holds the arguments up to `figure:`
@Suite("The export proofs' copy of the app's strings and wiring is the app's")
struct ExportProofAppStringsTests {

    /// A file of the app's, by its path in the repository.
    private static func source(_ file: String) throws -> String {
        try String(contentsOf: ExportProof.repository.appendingPathComponent(file), encoding: .utf8)
    }

    /// A Swift literal of `text`.
    private static func literal(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    @Test("Each app string a proof prints is the app's value for its key")
    func entriesAreTheAppsValues() throws {
        var corrected: [String] = []
        for entry in ExportProofAppStrings.entries {
            let values = Set(ExportProofStrings.pairs(in: try Self.source(entry.file), file: entry.file)
                .filter { $0.key == entry.key }.map(\.value))
            guard values.count == 1, let value = values.first else {
                Issue.record("\(entry.file) has \(values.count) values for \(entry.key), where a proof needs one: \(values.sorted())")
                continue
            }
            if value != entry.value {
                corrected.append("ExportProofString(key: \(Self.literal(entry.key)), value: \(Self.literal(value)), file: \(Self.literal(entry.file))),")
            }
        }
        #expect(corrected.isEmpty, """
            The app's text has changed under these keys. Paste each line over its entry in ExportProofAppStrings, then run \
            `\(ExportProof.rewriteCommand)` and read the proofs' diff:
            \(corrected.joined(separator: "\n"))
            """)
    }

    @Test("Each function whose wiring a proof copies is the source it copied")
    func buildersAreUnchanged() throws {
        var corrected: [String] = []
        for builder in ExportProofAppStrings.builders {
            let lines = try Self.source(builder.file).components(separatedBy: "\n")
            let starts = lines.indices.filter { lines[$0].hasPrefix(builder.opening) }
            guard starts.count == 1, let start = starts.first else {
                Issue.record("\(builder.file) has \(starts.count) lines opening “\(builder.opening)”, where a proof copies one function: find it, bring the proof's copy to it, and record its opening line.")
                continue
            }
            let indent = lines[start].prefix { $0 == " " }.count
            let close = String(repeating: " ", count: indent) + "}"
            guard let end = lines.indices.first(where: { $0 > start && lines[$0] == close }) else {
                Issue.record("\(builder.file): no brace closes “\(builder.opening)” at its indentation.")
                continue
            }
            let span = lines[start...end].joined(separator: "\n")
            let digest = SHA256.hash(data: Data(span.utf8)).map { String(format: "%02x", $0) }.joined()
            if digest != builder.digest || end - start + 1 != builder.lines {
                corrected.append("ExportProofBuilder(file: \(Self.literal(builder.file)), opening: \(Self.literal(builder.opening)), lines: \(end - start + 1), digest: \(Self.literal(digest))),")
            }
        }
        #expect(corrected.isEmpty, """
            The app's export wiring has changed where a proof copies it. Read each change in the app, bring \
            ExportProofTests' copy to it, run `\(ExportProof.rewriteCommand)` and read the proofs' diff, then paste each \
            line over its entry in ExportProofAppStrings.builders:
            \(corrected.joined(separator: "\n"))
            """)
    }

    @Test("Each call a proof copies passes the keys the proof gives it")
    func callsPassTheirKeys() throws {
        for site in ExportProofAppStrings.callSites {
            let source = try Self.source(site.file)
            let keys = Self.calls(of: site.callee, in: source).map { call in
                ExportProofStrings.pairs(in: call, file: site.file).map(\.key)
            }
            #expect(keys == site.keys, """
                The calls of \(site.callee) in \(site.file) now pass \(keys), where the proofs give them \(site.keys). \
                Bring the proofs to the calls, then record their keys in ExportProofAppStrings.callSites.
                """)
        }
    }

    @Test("Each line and call a proof relies on is in the app's source")
    func factsHold() throws {
        for fact in ExportProofAppStrings.facts {
            let source = try Self.source(fact.file).split(whereSeparator: \.isWhitespace).joined(separator: " ")
            let text = fact.text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            #expect(source.contains(text), """
                \(fact.file) no longer reads “\(fact.text)”. A proof relies on it: bring the proof to what the app does \
                now, then record the new text in ExportProofAppStrings.facts.
                """)
        }
    }

    // The exporter is the app's, and main-actor isolated.
    @Test("A map figure's plate is the size the proofs give it")
    @MainActor
    func figureSizeIsTheApps() {
        #expect(AnalyticsFigureExporter.defaultWidth - 56 == 1_144)
    }

    /// The text inside the parentheses of each call of `callee` in `source`, a declaration's aside.
    private static func calls(of callee: String, in source: String) -> [String] {
        var calls: [String] = []
        var from = source.startIndex
        while let range = source.range(of: callee, range: from..<source.endIndex) {
            from = range.upperBound
            let before = source[(source.index(range.lowerBound, offsetBy: -5, limitedBy: source.startIndex)
                                 ?? source.startIndex)..<range.lowerBound]
            if before.hasSuffix("func ") { continue }
            var depth = 1
            var index = range.upperBound
            while index < source.endIndex, depth > 0 {
                if source[index] == "(" { depth += 1 } else if source[index] == ")" { depth -= 1 }
                index = source.index(after: index)
            }
            calls.append(String(source[range.upperBound..<source.index(before: index)]))
        }
        return calls
    }
}
#endif

#endif
