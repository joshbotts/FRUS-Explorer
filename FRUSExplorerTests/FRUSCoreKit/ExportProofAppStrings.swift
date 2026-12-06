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
// prints, the chart titles and axis labels a dashboard passes to the kit's builders and the strings of the three
// statements a view builds itself, are copied here with their keys. Xcode's run holds the copy to the app
// (`ExportProofAppStringsTests`, below): each value to the app's literal for its key, each call a proof copies to the
// keys it passes, each fact a proof relies on to the source, and each function whose wiring a proof copies to the
// SHA-256 of its source. A failure prints what to paste.
//
// Version history:
//   1.0 — 2026-12-05 (row Copy-1): initial implementation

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
    /// The Word Cloud's view, its lenses' names and its scopes' titles.
    static let wordCloudViews = ["FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                                 "FRUSExplorer/Analytics/WordCloud/WordCloudLens+UI.swift",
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
                          value: "Volumes per administration-year",
                          file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift"),
        ExportProofString(key: "series.export.axis.adminPerYear",
                          value: "By administration, volumes per term-year",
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
                          value: "Divided by kind of archival collection",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.library.bands.title",
                          value: "Citation forms across your volumes",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.export.axis.bands",
                          value: "Divided by coverage era and kind of collection",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.library.collections.title",
                          value: "Your most-cited collections",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.export.axis.collections",
                          value: "Ranked by documents drawn from the collection",
                          file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"),
        ExportProofString(key: "archival.flows.top.title",
                          value: "The heaviest hand-offs in the series",
                          file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift"),
        ExportProofString(key: "archival.flows.top.title.unprinted",
                          value: "The heaviest pointers to unprinted material",
                          file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift"),
        ExportProofString(key: "archival.export.axis.flows.top",
                          value: "Ranked by references between the pair",
                          file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.caveat.excluded.one",
                          value: "Unresolvable references: %@ cross-reference is excluded from this analysis — a reference in the printed volumes that points to a document, page, or volume not present in this corpus.",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.caveat.excluded.many",
                          value: "Unresolvable references: %@ cross-references are excluded from this analysis — references in the printed volumes that point to a document, page, or volume not present in this corpus.",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.caveat.sameVolume",
                          value: "Attribution: the document-level figures count same-volume references, including resolved page references, toward the document’s own volume. The volume heat matrix counts only citations between different volumes, so it leaves same-volume references out.",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.ranking.heading",
                          value: "Most-Referenced Documents",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.axis.inDegree",
                          value: "Ranked by inbound references",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.distribution.heading",
                          value: "Citation Degree Distribution",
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
        ExportProofString(key: "crossRefAnalytics.export.caveat.matrixLimit %lld",
                          value: "Selection: the matrix covers the %lld volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.caveat.matrixAxes",
                          value: "Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.landmarks.heading",
                          value: "Landmark Documents (Influence)",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.axis.pageRank",
                          value: "Ranked by PageRank influence score",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "crossRefAnalytics.export.caveat.pageRank",
                          value: "Score: an offline PageRank over the resolved citation graph — a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.",
                          file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
        ExportProofString(key: "personAnalytics.export.axis.ranking",
                          value: "Ranked by mentions",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "personAnalytics.export.caveat.dated",
                          value: "Population: person mentions are counted in dated documents only. The Corpus Analytics charts fall back to the volume’s start year for undated documents; these charts do not. Counts from the two views are therefore not directly comparable.",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "personAnalytics.export.caveat.identity",
                          value: "Identity: mentions are grouped by the app’s person authority, so spelling variants and name forms for one individual merge into a single identity. The person id column is that grouped identity.",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
        ExportProofString(key: "personAnalytics.export.caveat.decadeShare",
                          value: "Decade shares: the share plotted for a decade is the average of the yearly shares for the years this person was tagged. Years with no tags are dropped from that average rather than counted as zero. The “Dated documents in period” column, by contrast, sums every year of the decade. So dividing this file’s columns gives the decade’s own share, which can be far lower than the plotted value. Someone tagged in one year of a decade plots that single year’s share for the whole decade. Use the columns for the decade’s share and the plotted value for the average across the tagged years. They answer different questions.",
                          file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"),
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
        ExportProofString(key: "wordcloud.export.caveat.population %@ %@ %@",
                          value: "Population: these counts cover the %1$@ in this scope. The share column divides by %2$@, which is every word counted under the “%3$@” lens after the filters below. That is not the scope’s total word count. Shares from two different lenses cannot be compared.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.coverage %@",
                          value: "Coverage: %@.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.coverage.partial %@",
                          value: "Coverage: %@. These counts cover those documents alone. The working corpus’s other documents are in volumes this device has not indexed.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopwords %@ %@",
                          value: "Stopwords: common English words are always removed. FRUS boilerplate (telegram, department, embassy…) is %@; classification markings, months, and weekdays (secret, confidential, january…) are %@.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopwords.excluded",
                          value: "also removed",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopwords.kept",
                          value: "kept",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.tuning %@ %@ %@",
                          value: "Tuning: words shorter than %1$@ and words occurring fewer than %2$@ are excluded; plural folding is %3$@.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.tuning.characters.one",
                          value: "%@ character",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.tuning.characters.many",
                          value: "%@ characters",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.tuning.times.one",
                          value: "%@ time",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.tuning.times.many",
                          value: "%@ times",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "common.on",
                          value: "on",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "common.off",
                          value: "off",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.hidden.one",
                          value: "Hidden words: %@ word was hidden by hand in this cloud and is absent from this export. It was counted before being hidden, so it remains in the denominator above.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.hidden.many",
                          value: "Hidden words: %@ words were hidden by hand in this cloud and are absent from this export. They were counted before being hidden, so they remain in the denominator above.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopLists.global.one",
                          value: "Your stop lists: %@ word from your global hidden-word list was removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopLists.global.many",
                          value: "Your stop lists: %@ words from your global hidden-word list were removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopLists.lens.one %@ %@",
                          value: "Your stop lists: %1$@ word from your list for the “%2$@” lens was removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopLists.lens.many %@ %@",
                          value: "Your stop lists: %1$@ words from your list for the “%2$@” lens were removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopLists.words.one",
                          value: "%@ word",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopLists.words.many",
                          value: "%@ words",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.stopLists.both %@ %@ %@",
                          value: "Your stop lists: %1$@ from your global hidden-word list and %2$@ from your list for the “%3$@” lens were removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.keyness %lld %lld %@",
                          value: "Keyness: each word is scored against a built-in reference for the whole FRUS corpus. That reference covers %lld of the corpus’s %lld distinct words for this lens, and was generated %@. Only words used more here than in the corpus are listed. A word this scope conspicuously avoids is a real finding, and this table does not carry it.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "common.unknown",
                          value: "unknown",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.keyness.truncated %lld",
                          value: "Keyness candidates: only this scope’s %lld most frequent words were scored, so a word that is rare here but unique to it is outside this ranking.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.keyness.complete %lld",
                          value: "Keyness candidates: every word occurring at least %lld times in this scope was scored.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caveat.keyness.cutoff %lld",
                          value: "Reference coverage: the reference counts only words occurring at least %lld times across the corpus. A rarer word is marked unpriced rather than absent. It is scored as though the corpus never used it. Treat a high score on a rare word with care.",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.figureTitle %@",
                          value: "Word Cloud — %@",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.axis.keyness",
                          value: "Ranked by keyness (log-likelihood) against the bundled FRUS corpus reference",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.axis",
                          value: "Ranked by frequency across the scope’s documents",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caption.keyness",
                          value: "sized by keyness vs. the FRUS corpus",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caption.frequency",
                          value: "sized by frequency",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caption.terms %@ %@",
                          value: "%1$@ of %2$@",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caption.terms.one",
                          value: "%@ term drawn",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.export.caption.terms.many",
                          value: "%@ terms drawn",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"),
        ExportProofString(key: "wordcloud.lens.all",
                          value: "All terms",
                          file: "FRUSExplorer/Analytics/WordCloud/WordCloudLens+UI.swift"),
        ExportProofString(key: "wordcloud.scope.corpus",
                          value: "Entire Corpus",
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

    /// The functions whose wiring a proof copies.
    static let builders: [ExportProofBuilder] = [
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var exportProvenance: AnalyticsProvenance {",
                           lines: 22, digest: "cb18298a436174fb68fd07d02064d55bd01a6a1683a83a0be1082483ed6cb6fa"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var exportFigureTitle: String {",
                           lines: 3, digest: "5f9225ac5977b315c8d1d36c89e779899bab227eec45eac0c554b8df81c7a574"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var chartHeadingTerms: String {",
                           lines: 3, digest: "b26b013d0f67501b3d7656843406f3c7c0bea2277160a409603f528a752d94e8"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var normalizationApplies: Bool {",
                           lines: 3, digest: "9ea67b7ccb21de0c56a961eadfda66299737500dd111b48d7c65bd30ab052b28"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var isNormalized: Bool {",
                           lines: 10, digest: "c129fae3d2f31f94deb3923d9119cbc219ab81697aadbbce8b8d5b9627da1799"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var effectiveNormalizationMode: AnalyticsNormalizationMode {",
                           lines: 3, digest: "369581e23a15787be482cdb0e8a59e0952c58c7aeb07edc10ffdd80b61fb206f"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private var valueUnit: AnalyticsValueUnit {",
                           lines: 5, digest: "2c318bd9cb7902a0cc2b62406d65764c47547ec3b2853ceffdf2655b3053fc6a"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/AnalyticsView.swift",
                           opening: "    private func seedDefaultYearRange() {",
                           lines: 5, digest: "0c25cbd2268b98e46238da4c2c711a4074533e2b5a55e0a5f85f754a45af49e5"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                           opening: "    private func crossRefProvenance(figureTitle: String,",
                           lines: 28, digest: "35a89d77f85a3d3f0060ff766d3178c8db569c4040501e74994eab05f8c12168"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                           opening: "    private var matrixCaveats: [String] {",
                           lines: 9, digest: "a6f1b3f231b51876bebaaa203b07539600113691aab73d952926322013f8fc63"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                           opening: "    private func seedDefaultYearRange() {",
                           lines: 5, digest: "0c25cbd2268b98e46238da4c2c711a4074533e2b5a55e0a5f85f754a45af49e5"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                           opening: "    private func personProvenance(figureTitle: String,",
                           lines: 29, digest: "2e9ec122437b49a9b0c8bf164dd2e854d218ad72aebf4de6ddc762b2c49da6e8"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                           opening: "    private var decadeShareCaveat: [String] {",
                           lines: 5, digest: "408f5429f1b204e234c12633aea9dc37ea0c2920c27ff1acb26c73da1cfb8896"),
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
                           lines: 7, digest: "72b2c11c2440760a7c66ac5173ff4bea5f24107ce40b42fddf7275434731782e"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func applyMarkers() {",
                           lines: 4, digest: "3b339d3c417f05860a70a67fae375e64294bd9c1db46b021f7413562b62847d2"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private var readerSetScopeSentence: String? {",
                           lines: 5, digest: "165ac020c9fa5529e2517e5ee1c84f04d90ce2ef67ea451e1e01bcd718db210a"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private var termScopeSentence: String? {",
                           lines: 4, digest: "c4907f37bab0766da7d209df7111b5dfdebe8c22c0b2dbf8051c7e8d3ca91ed3"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private var scopeExportSentence: String? {",
                           lines: 3, digest: "8732ec50f1f7aab91cbdabe8caf968200dd64f819ff108672b6ccf6ae220b2ea"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportRegionsCSV() {",
                           lines: 14, digest: "62cc6decdead4281bc4b8c1276cf0fa5c5897179bee336a0990bbf5aba37bf75"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportMapFigure(_ format: AnalyticsFigureFormat) {",
                           lines: 46, digest: "313ffd92fa5e20631ff7af7d568367d0667e0db7d92f332aff937d95e580610c"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func chronologyProvenance(_ chronology: SeriesChronology, index: SeriesMapArtifacts.Index,",
                           lines: 7, digest: "37b7b009ab18b947374bdd5bbbf097636813dab63e6baa84f12defd3f3abbe9e"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func graphProvenance(_ maps: SeriesBundledMaps, figureTitle: String? = nil,",
                           lines: 9, digest: "9b51fb9b40150c031fc968572cff210d819053b8f7a94b6d133c50d7aa4b15db"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportChronologyCSV() {",
                           lines: 5, digest: "73e024b4f051614e55ff0bf33ccb1ab133de7a04a76816eb0adac3bb694c3ce1"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportChronologyFigure(_ format: AnalyticsFigureFormat) {",
                           lines: 18, digest: "54f1ff04671d8f754c599752536a40c180581d9893e840a422377be5b6ed0008"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportGraphCSV() {",
                           lines: 9, digest: "1d789ca9ff899f4e767a60e2ee89e034c69646ae909d028277c94caa9c3772ad"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                           opening: "    private func exportGraphFigure(_ format: AnalyticsFigureFormat) {",
                           lines: 26, digest: "5333226a9b11fe355b1fc89d8a5788510c6ebf110824454d8bd7202213ad7ddf"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Series/SeriesViewsModel.swift",
                           opening: "    func update(colours: [UInt8], lens: SemanticMapLens, scope: [UInt8]?) {",
                           lines: 10, digest: "bb5bf56fb0d5b6a3896364ec95e66748537986d1027ff47c8802885d7bce3fe4"),
        ExportProofBuilder(file: "FRUSExplorer/Semantic/Series/SeriesViewsModel.swift",
                           opening: "    private func applyToGraph() {",
                           lines: 14, digest: "206e5fcd20488c28506324664608b638729b26c68e47e3e5c7203cb61faa78be"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    private var cloudProvenance: AnalyticsProvenance {",
                           lines: 130, digest: "7da1e353b2180dc74d13868d9469d15551b56d196c12c7258526320d31435914"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    private func cloudFigureCaption(drawnTerms: Int) -> String {",
                           lines: 23, digest: "bb61130a2f697b2408a2a0f16957897af395c5c2a1acf2191ec7acbe38a8b54f"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func populationCaveat(documentCount: Int, totalTokens: Int, lensLabel: String) -> String {",
                           lines: 5, digest: "af466eb2666041ca202dd88dadd213a92958580a28f4e6485062564821b5a61c"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func coverageCaveat(_ coverage: WorkingCorpusResolution?) -> String? {",
                           lines: 10, digest: "9e6715871ed3ab85313f7c30e391800156fad50c2dc95129f52fc8a19f6a8b25"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func stopListsCaveat(globalStops: Int, lensStops: Int, lensLabel: String,",
                           lines: 37, digest: "b580588a01d5e2c09491c141d060d13f1a739f60707cbc23e88a770a0d18027b"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func figureCaptionTerms(drawn: Int, of total: Int) -> String {",
                           lines: 10, digest: "d69c8377f0586c2a393e45709bf44088fab070de41a8424befc6dff28c188f98"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func countedAsPrintedCaveat(_ result: WordCloudResult, lens: WordCloudLens) -> String? {",
                           lines: 5, digest: "42a88ac18f3623328c1d7e2da5c633aacb5aecae0cd88d4d9502218b80383f21"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func comparedAsPrintedCaveat(_ ranking: KeynessCloud.Ranking?) -> String? {",
                           lines: 5, digest: "bc284eeb3a1670b94b7cff217a73bfb670a0fb195394abc5c5ea1c816d4653e9"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func keynessAxisLabel(for ranking: KeynessCloud.Ranking?) -> String {",
                           lines: 7, digest: "bb9d9ec6acc326a13b461641d0a6fa9163224e09643a378eb87859839f858bc7"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    static func printedFormsCaptionSegment(_ result: WordCloudResult, lens: WordCloudLens,",
                           lines: 8, digest: "d4dcdd27e8b2cd50324e1f8c82f5ccc12e471e369f8e9b71aba88aaecf692162"),
        ExportProofBuilder(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                           opening: "    private var layoutInputTerms: [TermCount] {",
                           lines: 4, digest: "90d846608ad350938fc7a95e0aa96551ba228987705042eda346a6119fa3cc66"),
        ExportProofBuilder(file: "FRUSExplorer/Browser/CorpusBrowseView.swift",
                           opening: "    static func displayName(_ corpus: WorkingCorpus) -> String {",
                           lines: 5, digest: "030b239b211c972873629209a28c044a7af401470205a8aecc0193f7cb96e24f")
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
                            keys: [["crossRefAnalytics.export.axis.inDegree"], ["crossRefAnalytics.export.axis.inDegree"], ["crossRefAnalytics.export.axis.degree"], ["crossRefAnalytics.export.axis.degree"], ["crossRefAnalytics.export.axis.matrix"], ["crossRefAnalytics.export.axis.matrix"], ["crossRefAnalytics.export.axis.pageRank", "crossRefAnalytics.export.caveat.pageRank"]])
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
                              text: "@State private var yearRangeStart: Int = 1861"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "private static let matrixVolumeLimit = 15"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift",
                              text: "@State private var yearRangeStart: Int = 1861"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "@State private var yearRangeStart: Int = 1861"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "@State private var byDecade = false"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "private var normalization: PersonTrajectoryNormalization = .raw"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "personProvenance(figureTitle: title, periodGrain: nil, valueMode: nil))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "personProvenance(figureTitle: title, periodGrain: periodGrainLabel, valueMode: normalization.pickerLabel, extra: decadeShareCaveat))"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "provenance: personProvenance(figureTitle: title, periodGrain: nil, valueMode: nil),"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "provenance: personProvenance(figureTitle: title, periodGrain: periodGrainLabel, valueMode: normalization.pickerLabel),"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/PersonAnalyticsView.swift",
                              text: "deliver(table, personProvenance(figureTitle: title, periodGrain: periodGrainLabel, valueMode: nil))"),
        ExportProofSourceFact(file: "FRUSExplorer/Models/Manifest/ManifestStore.swift",
                              text: "let maxYear = source.compactMap { Self.subseriesEndYear($0.subseries) }.max() ?? 1992"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "private static let defaultEnd = SeriesChartKind.productionCeilingYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "@State private var yearStart = SeriesChartKind.floorYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "return store.diffResult?.known ?? store.bundledEntries"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesProductionDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: yearStart...yearEnd, volumeCount: entries.count)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "private static let defaultEnd = SeriesChartKind.coverageCeilingYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "@State private var yearStart = SeriesChartKind.floorYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: yearStart...yearEnd, volumeCount: entries.count)"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/SeriesGeographyDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: nil, volumeCount: entries.count)"),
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
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "private static let defaultEnd = SeriesChartKind.productionCeilingYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "@State private var yearStart = SeriesChartKind.floorYear"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "@State private var includeEditorialNotes = false"),
        ExportProofSourceFact(file: "FRUSExplorer/SeriesAnalytics/AdministrationProfilesDashboard.swift",
                              text: "scopeLabel: scope.label, yearRange: yearStart...yearEnd, volumeCount: data.volumesCovered, includesEditorialNotes: includeEditorialNotes)"),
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
                              text: "hiddenUmbrella: ranking.hiddenUmbrellaValue, unitsReached: ranking.unitsReached, bandVolumeCount: ranking.bandVolumeCount, indexedVolumeCount: appState?.indexedVolumeIds.count ?? 0, noteCount: ranking.bandNoteCount, shownValue: ranking.shownValue, scopeLabel: scopeLabel)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "profile: profile, indexedVolumeCount: appState?.indexedVolumeIds.count ?? 0, corpusVolumeCount: corpusVolumeCount)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "return (store.diffResult?.known ?? store.bundledEntries).count"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift",
                              text: "collections: collections, indexedVolumeCount: appState?.indexedVolumeIds.count ?? 0, usage: CollectionUsageIndexStore.shared,"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "@State private var minimumStrength: Double = 0.25"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "private var measureRaw: String = ArchivalEdgeMeasure.sharedVolumes.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "@State private var expansionRaw: String = ArchivalUmbrellaExpansion.collapsed.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalNetworkView.swift",
                              text: "focusName: graph.focusLabel, measure: measure, drawn: graph.nodes.count, aboveThreshold: graph.nodesAboveThreshold, partnersTotal: graph.partnersTotal, indexedVolumeCount: indexedVolumeCount)"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/ArchivalFlowsView.swift",
                              text: "title: title, axisLabel: axis, data: data, indexedVolumeCount: indexedVolumeCount)"),
        ExportProofSourceFact(file: "FRUSExplorer/SourceExplorer/CollectionDetailView.swift",
                              text: "collectionName: record.name, indexedVolumeCount: appState.indexedVolumeIds.count))"),
        ExportProofSourceFact(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                              text: "renderer.frameAll(extent: Float(map.gridExtent))"),
        ExportProofSourceFact(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                              text: "seriesModel.update(colours: model.colourIndices, lens: model.appliedLens, scope: model.scope?.flags)"),
        ExportProofSourceFact(file: "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift",
                              text: "clusters = BundledSemanticMap.index?.clusters ?? []"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "@AppStorage(WordCloudSettings.Keys.excludeBoilerplate) private var excludeBoilerplate = true"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "@AppStorage(WordCloudSettings.Keys.measure) private var measureRaw = KeynessCloudMeasure.frequency.rawValue"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "@State private var lens: WordCloudLens = .allTerms"),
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
                              text: "report(AnalyticsExportDelivery.deliver(text: table.provenancedCSV(cloudProvenance),"),
        ExportProofSourceFact(file: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
                              text: "provenanceLine: { cloudFigureCaption(drawnTerms: $0) },")
    ]
}

#if !SWIFT_PACKAGE // reads the app's source, which the package's run never does
// MARK: - ExportProofAppStringsTests

/// That the proofs' copy of the app is still the app (row Copy-1).
///
/// The proofs print the app's strings from `ExportProofAppStrings` and copy the wiring of the statements the views
/// build. These read the app's source, so they run in Xcode's target alone, and each failure says what to paste.
/// They are **wiring pins, not behaviour tests**: a change they catch is to be read, and the proof's copy brought to
/// it; the proofs then move, and `swift test --filter ExportProofTests` rewrites them.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1): initial implementation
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
