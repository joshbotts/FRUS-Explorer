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

// MARK: - AnalyticsProvenanceOverrideTests

/// The two overrides #790 added to the shared provenance, and the one field it decoupled.
///
/// Every test here also pins that the four surfaces already using `AnalyticsProvenance` are
/// unaffected — the change is additive or it is a regression in four shipped exports.
///
/// Version history:
///   1.0 — Session 2026-08-09: #790
@Suite("Analytics provenance — surface overrides")
struct AnalyticsProvenanceOverrideTests {

    private func base(dating: Bool = true, yearRange: ClosedRange<Int>? = 1900...2000)
        -> AnalyticsProvenance {
        AnalyticsProvenance(figureTitle: "T", axisLabel: "A", indexedVolumeCount: 12,
                            yearRange: yearRange, appliesDocumentDating: dating)
    }

    @Test("A surface can state its own dating rule instead of the corpus-analytics one")
    func datingRuleOverrides() {
        let standard = base().csvPreambleLines.joined(separator: "\n")
        #expect(standard.contains("editor-annotated date"), "the default rule still ships for its own views")

        var custom = base(dating: false)
        custom.datingRule = "Dating: a volume sits at its print year."
        let text = custom.csvPreambleLines.joined(separator: "\n")
        #expect(text.contains("a volume sits at its print year"))
        #expect(!text.contains("editor-annotated date"), """
            The corpus-analytics dating sentence reached a surface that never reads a document \
            date. That sentence names a volume-start-year fallback and By Month / By Day charts, \
            none of which exist on the About-the-Series dashboards.
            """)
    }

    @Test("A surface can state what corpus it covers instead of the indexed-here caveat")
    func corpusStatementOverrides() {
        let standard = base().csvPreambleLines.joined(separator: "\n")
        #expect(standard.contains("indexed on this device"),
                "the default still ships for the surfaces that really are index-scoped")

        var custom = base()
        custom.corpusStatement = "Corpus: a bundled aggregate covering all 552 volumes."
        let text = custom.csvPreambleLines.joined(separator: "\n")
        #expect(text.contains("all 552 volumes"))
        #expect(!text.contains("indexed on this device"), """
            An export from a bundled corpus-wide aggregate claimed to cover only the volumes on \
            this device. That is not a conservative caveat, it understates every figure — these \
            dashboards render with no index at all.
            """)
    }

    @Test("The year-range line follows the range, not the dating flag")
    func yearRangeIsDecoupled() {
        // Before #790 the line was gated on `appliesDocumentDating`, which conflated two
        // independent facts: a surface can filter by year without placing documents on a
        // timeline, and three of the four Series dashboards do exactly that.
        var ranged = base(dating: false, yearRange: 1945...1976)
        ranged.datingRule = "Dating: volumes, not documents."
        let text = ranged.csvPreambleLines.joined(separator: "\n")
        #expect(text.contains("1945–1976"), "the range the reader set must reach the file")

        // Strictly additive: no range and no dating still prints nothing, as for the word cloud.
        let neither = base(dating: false, yearRange: nil)
        let quiet = neither.csvPreambleLines.joined(separator: "\n")
        #expect(!quiet.contains("Year range"))
    }
}

// MARK: - SeriesAnalyticsExportTests

/// The four About-the-Series methods statements (#790).
///
/// Version history:
///   1.0 — Session 2026-08-09: #790
///   1.1 — 2026-11-26 (#1973): the hidden categories are listed in the locale passed
///   1.2 — 2026-12-06 (row L118, the owner's answers 261 and 263): the builders take the catalog and the live listing,
///          or their file's count and day, and the plate names the generation's day once, in its corpus line
@Suite("Series analytics — export provenance")
struct SeriesAnalyticsExportTests {

    /// The catalog production and geography count, on a device that has not read the live listing.
    private static let catalog = AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: Set((1...552).map { "v\($0)" }),
                                                                   listing: nil)
    /// Source provenance's file: its volumes with source notes, and its day.
    private static let provenanceCount = AnalyticsProvenance.SeriesCount(generated: "2026-08-19", volumes: 522)
    /// Administration profiles' file: its volumes, and its day.
    private static let administrationCount = AnalyticsProvenance.SeriesCount(generated: "2026-12-05", volumes: 552)

    // MARK: - Plate A's four conditions (visual-marketing §4.2)

    private func plateA(hidden: [String] = [],
                        counted: AnalyticsProvenance.SeriesCount? = Self.provenanceCount) -> AnalyticsProvenance {
        SeriesAnalyticsExport.provenance(
            figureTitle: "Where the editors found the documents",
            axisLabel: "Coverage decade", scopeLabel: nil, yearRange: nil,
            counted: counted, noteCount: 268_757,
            hiddenCategories: hidden)
    }

    /// **Condition 4.** Every number on this dashboard comes from one bundled aggregate, so two
    /// plates drawn from different generations are different figures. Without the stamp they carry
    /// identical captions and nothing distinguishes them. Since row L118 the corpus line names the
    /// generation's day, and nothing names it twice: the *Artifact* line that did is gone (the owner's
    /// answer 261).
    @Test("The plate names the day of the artifact generation it was drawn from, once")
    func plateNamesItsArtifact() throws {
        let counted = try #require(Self.provenanceCount)
        let day = counted.dayText(locale: .autoupdatingCurrent)   // the builder's default locale and zone
        let lines = plateA().plateLines.map(\.text)
        #expect(lines.filter { $0.contains(day) }.count == 1, "\(lines)")
        #expect(!lines.contains { $0.contains("Artifact:") || $0.contains("2026-08-19") }, "\(lines)")
        // No stamp names no day, and claims no whole series: an absent stamp beats a fabricated one.
        #expect(plateA(counted: nil).plateLines.map(\.text).contains(SeriesAnalyticsExport.undatedCorpusStatement))
    }

    /// **Condition 2.** Hiding a category re-bases every share, and the natural aesthetic choice —
    /// the one-tap "Hide Other Sources" — is exactly the one that silently changes every
    /// number. The disclosure must reach the IMAGE, not only the CSV.
    @Test("A hidden category is disclosed on the plate, not only in the CSV")
    func hiddenCategoryReachesThePlate() {
        let plain = plateA()
        let filtered = plateA(hidden: ["Other Sources"])
        let onPlate = filtered.plateLines.filter { $0.role == .caveat }.map(\.text)
        #expect(onPlate.contains { $0.contains("Re-based") && $0.contains("Other Sources") })
        #expect(!plain.plateLines.map(\.text).joined().contains("Re-based"),
                "an unfiltered plate must not claim a re-basing that did not happen")
    }

    /// **Condition 3.** Under 1900 the plate is a solid "Other Sources" wall, which reads as
    /// *the editors did not say where these came from* when it means *the parser did not classify
    /// these*. That sentence was CSV-only until the figure canvas began printing every caveat.
    @Test("The parser-not-editors sentence reaches the plate")
    func unclassifiedMeaningReachesThePlate() {
        let onPlate = plateA().plateLines.filter { $0.role == .caveat }.map(\.text)
        #expect(onPlate.contains { $0.contains("could not sort") })
        #expect(onPlate.contains { $0.contains("not a missing one") })
    }

    private var all: [AnalyticsProvenance] {
        [
            SeriesAnalyticsExport.production(
                figureTitle: "Publication lag over time", axisLabel: "A", scopeLabel: nil,
                yearRange: 1861...2026, catalog: Self.catalog),
            SeriesAnalyticsExport.geography(
                figureTitle: "Overall regional emphasis", axisLabel: "A", scopeLabel: nil,
                yearRange: nil, catalog: Self.catalog),
            SeriesAnalyticsExport.provenance(
                figureTitle: "Archival provenance over time", axisLabel: "A", scopeLabel: nil,
                yearRange: 1900...1993, counted: Self.provenanceCount, noteCount: 268_757,
                hiddenCategories: []),
            SeriesAnalyticsExport.administration(
                figureTitle: "Documents per administration", axisLabel: "A", scopeLabel: nil,
                yearRange: 1861...2026, counted: Self.administrationCount, includesEditorialNotes: false),
        ]
    }

    /// The same statement with its overrides removed — i.e. exactly what the shared default
    /// would have printed here.
    ///
    /// Matched against, rather than a quoted phrase from the default. A quoted phrase decays
    /// into a test that passes for the wrong reason the first time anyone rewords the default:
    /// the negative assertion goes on succeeding while no longer guarding anything.
    private func withoutOverrides(_ statement: AnalyticsProvenance) -> AnalyticsProvenance {
        var bare = statement
        bare.datingRule = nil
        bare.corpusStatement = nil
        return bare
    }

    @Test("Not one of the four inherits the corpus-analytics dating sentence")
    func noneInheritsTheDefaultDatingRule() {
        for statement in all {
            let text = statement.csvPreambleLines.joined(separator: "\n")
            #expect(!text.contains(withoutOverrides(statement).datingCaveat), """
                \(statement.figureTitle) inherited the default dating rule. No dashboard here has \
                a volume-start-year fallback, and three of the four never read a document date.
                """)
            #expect(statement.datingRule != nil,
                    "\(statement.figureTitle) states no dating rule at all")
            #expect(text.contains(statement.datingCaveat),
                    "\(statement.figureTitle) states a rule that never reaches the file")
        }
        #expect(all.count == 4, "every builder must be in this sweep")
    }

    @Test("Not one of the four claims to be limited to what this device indexed")
    func noneClaimsTheDeviceCorpus() {
        // Each dashboard's own corpus line (row L118): production's and geography's from the catalog, and the files'.
        let own = [SeriesAnalyticsExport.corpusStatement(catalog: Self.catalog),
                   SeriesAnalyticsExport.corpusStatement(catalog: Self.catalog),
                   SeriesAnalyticsExport.corpusStatement(sourceNotesCounted: Self.provenanceCount),
                   SeriesAnalyticsExport.corpusStatement(documentsCounted: Self.administrationCount)]
        for (statement, corpus) in zip(all, own) {
            let text = statement.csvPreambleLines.joined(separator: "\n")
            #expect(!text.contains(withoutOverrides(statement).corpusCaveat), """
                \(statement.figureTitle) understates its own coverage with the default corpus \
                caveat. These dashboards read bundled aggregates and render before anything is \
                downloaded, and their own statement has to say so instead.
                """)
            #expect(text.contains(corpus), "\(statement.figureTitle) does not carry the Series corpus statement")
        }
    }

    @Test("Only the administration dashboard reads a document's own date")
    func onlyAdministrationIsDocumentDated() {
        let flags = all.map(\.appliesDocumentDating)
        #expect(flags == [false, false, false, true], """
            Dating flags are \(flags). Production charts volumes by print year, Geography counts \
            volumes per region, Provenance buckets by the volume's coverage decade; only the \
            administration profiles attribute a document by its own date bounds.
            """)
    }

    @Test("A scoped export says it is a subset, and an unscoped one does not")
    func scopeIsDisclosed() {
        let scoped = SeriesAnalyticsExport.production(
            figureTitle: "T", axisLabel: "A", scopeLabel: "1969–1976",
            yearRange: 1861...2026, catalog: Self.catalog)
        #expect(scoped.extraCaveats.contains { $0.contains("cannot be compared") }, """
            A subseries-scoped export did not say so. Its numbers are recomputed from that \
            subset alone and read as whole-series figures otherwise.
            """)
        let whole = SeriesAnalyticsExport.production(
            figureTitle: "T", axisLabel: "A", scopeLabel: nil,
            yearRange: 1861...2026, catalog: Self.catalog)
        #expect(!whole.extraCaveats.contains { $0.contains("Scoped to") })
    }

    @Test("A filtered provenance export says its shares are re-based")
    func hiddenCategoriesAreDisclosed() {
        let filtered = SeriesAnalyticsExport.provenance(
            figureTitle: "T", axisLabel: "A", scopeLabel: nil, yearRange: nil,
            counted: Self.provenanceCount, noteCount: 268_757,
            hiddenCategories: ["Other Sources", "Foreign Archives"])
        let text = filtered.extraCaveats.joined(separator: " ")
        #expect(text.contains("Re-based"), """
            Hiding a category re-bases every share over what is left (#236). A table exported \
            under a filter is not a table of shares of all source notes, and only the preamble \
            can say so.
            """)
        #expect(text.contains("Other Sources"), "the hidden categories must be named")

        let unfiltered = SeriesAnalyticsExport.provenance(
            figureTitle: "T", axisLabel: "A", scopeLabel: nil, yearRange: nil,
            counted: Self.provenanceCount, noteCount: 268_757, hiddenCategories: [])
        #expect(!unfiltered.extraCaveats.contains { $0.contains("Re-based") })
    }

    /// #1973: the re-based caveat lists the hidden categories in the locale passed, so a host whose process's locale is
    /// not its readers' can pin theirs: FRUS Explorer Light's server on Linux joins three without the serial comma. With
    /// none passed, as the app calls it, the list is the reader's own, as `.formatted(.list(type: .and))` joined it before.
    @Test("The hidden categories are listed in the locale passed, and in the reader's own with none passed (#1973)")
    func hiddenCategoriesAreListedInTheLocalePassed() {
        let hidden = ["Presidential and Other Libraries", "Lot Files", "Intelligence Records"]
        func reBased(_ locale: Locale?, hiding categories: [String] = hidden) -> [String] {
            let statement = locale.map {
                SeriesAnalyticsExport.provenance(figureTitle: "T", axisLabel: "A", scopeLabel: nil, yearRange: nil,
                                                 counted: Self.provenanceCount, noteCount: 268_757,
                                                 hiddenCategories: categories, locale: $0)
            } ?? SeriesAnalyticsExport.provenance(figureTitle: "T", axisLabel: "A", scopeLabel: nil, yearRange: nil,
                                                  counted: Self.provenanceCount, noteCount: 268_757,
                                                  hiddenCategories: categories)
            return statement.extraCaveats.filter { $0.hasPrefix("Re-based") }
        }
        #expect(reBased(Locale(identifier: "en_US")).first?
            .hasPrefix("Re-based: Intelligence Records, Lot Files, and Presidential and Other Libraries are hidden, and every share") == true,
                "\(reBased(Locale(identifier: "en_US")))")
        #expect(reBased(Locale(identifier: "de_DE")).first?
            .hasPrefix("Re-based: Intelligence Records, Lot Files und Presidential and Other Libraries are hidden, and every share") == true,
                "\(reBased(Locale(identifier: "de_DE")))")
        #expect(reBased(nil) == reBased(.autoupdatingCurrent))
        #expect(reBased(nil).first?.contains(hidden.sorted().formatted(.list(type: .and))) == true,
                "with no locale passed, the list is joined as it was before the parameter")
        // Two are joined by the locale's word alone, and none hidden is no caveat, in any locale.
        #expect(reBased(Locale(identifier: "en_US"), hiding: ["Lot Files", "Intelligence Records"]).first?
            .hasPrefix("Re-based: Intelligence Records and Lot Files are hidden") == true)
        #expect(reBased(Locale(identifier: "de_DE"), hiding: []).isEmpty && reBased(nil, hiding: []).isEmpty)
    }

    @Test("The administration export corrects the two things its own controls imply wrongly")
    func administrationCorrectsItsControls() {
        let statement = SeriesAnalyticsExport.administration(
            figureTitle: "T", axisLabel: "A", scopeLabel: nil, yearRange: 1945...1976,
            counted: Self.administrationCount, includesEditorialNotes: false)
        // The year control filters which presidents appear; it never re-counts documents. A
        // preamble printing "1945–1976" without this reads as "documents in those years".
        #expect(statement.extraCaveats.contains(SeriesAnalyticsExport.adminYearsCaveat))
        // With documents dated to a span left out, as the page opens, each document has one day and counts once. The
        // statement said that they overlap, and add up to more than the series, in either state (row L176, answer 839).
        #expect(statement.extraCaveats.contains(SeriesAnalyticsExport.adminAttributionCaveat(countsSpans: false)))
        let handover = "A document dated on the day the presidency changed counts once, for the president in office when it was "
            + "written. If the document does not show when that was, it counts for the president who held office for most of "
            + "that working day. These counts measure whose foreign policy the documents cover, not when the volumes were published."
        #expect(SeriesAnalyticsExport.adminAttributionCaveat(countsSpans: false)
            == "Attribution: each document counts once, for the administration in office on its date. " + handover)
        #expect(SeriesAnalyticsExport.adminAttributionCaveat(countsSpans: true)
            == "Attribution: a document counts toward every administration its date range overlaps. The counts therefore overlap "
            + "each other and add up to more than the whole series. " + handover)
    }

    @Test("Whether documents dated to a span are counted is stated, in whichever state it is in")
    func toggleStateIsStated() {
        // Until #791 this builder took a second parameter, because the volumes-per-year chart
        // ignored the toggle its own subtitle promised to obey and the export had to say so.
        // With the chart fixed, one sentence is true of both figures — and it now also names the
        // consequence for the volume count, which is the part that had been silently wrong.
        let excluded = SeriesAnalyticsExport.administration(
            figureTitle: "T", axisLabel: "A", scopeLabel: nil, yearRange: 1861...2026,
            counted: Self.administrationCount, includesEditorialNotes: false)
        #expect(excluded.extraCaveats.contains("Documents dated to a span: excluded. Most of them are editorial notes. A "
                                               + "volume whose only tie to an administration is such a document is left out too."),
                "the export must say that leaving these documents out also withholds volumes")

        let included = SeriesAnalyticsExport.administration(
            figureTitle: "T", axisLabel: "A", scopeLabel: nil, yearRange: 1861...2026,
            counted: Self.administrationCount, includesEditorialNotes: true)
        #expect(included.extraCaveats.contains("Documents dated to a span: included. Most of them are editorial notes."))
        #expect(!included.extraCaveats.contains { $0.contains("unaffected by the editorial-notes") },
                "that sentence described a defect #791 fixed and must not survive it")
    }

    @Test("The delivered CSV carries the preamble above the table")
    func endToEnd() {
        let table = ChartInspectorData(
            id: "sa3.mix", title: "Archival provenance over time",
            columns: ["Coverage decade", "Provenance", "Share of source notes"],
            rowCells: [["1950", "Central Decimal File", "62%"]])
        let statement = SeriesAnalyticsExport.provenance(
            figureTitle: "Archival provenance over time", axisLabel: "By coverage decade",
            scopeLabel: nil, yearRange: 1900...1993, counted: Self.provenanceCount, noteCount: 268_757,
            hiddenCategories: [])
        let csv = table.provenancedCSV(statement)
        #expect(csv.hasPrefix("#"))
        #expect(csv.contains("Central Decimal File"))
        #expect(csv.contains("Year range"), "the range applies here and must be stated")
        #expect(!csv.contains(withoutOverrides(statement).corpusCaveat))
        #expect(!csv.contains(withoutOverrides(statement).datingCaveat))
    }

    // MARK: - A last decade with few volumes (row L176, the owner's answer 865)

    /// The two charts of shares by decade, for a scope or for the whole series.
    private static func byDecade(_ scope: String?, _ last: (Int, LastDecade.Counting) -> LastDecade?) -> [AnalyticsProvenance] {
        [SeriesAnalyticsExport.geography(
            figureTitle: "Regional emphasis over time", axisLabel: "A", scopeLabel: scope, yearRange: 1861...1993,
            catalog: catalog, figure: .regionTrend, lastDecade: last(1, .volumes), locale: Locale(identifier: "en_US")),
         SeriesAnalyticsExport.provenance(
            figureTitle: "Archival provenance over time", axisLabel: "A", scopeLabel: scope, yearRange: 1900...1993,
            counted: provenanceCount, noteCount: 268_757, hiddenCategories: ["Lot Files"], figure: .provenanceTrend,
            lastDecade: last(1, .volumesWithSourceNotes), locale: Locale(identifier: "en_US"))]
    }

    @Test("A figure of shares by decade says how few volumes its last decade has at the end of what it covers, and its table in the note on decades")
    func fewVolumesInTheFiles() throws {
        let line = "The 1990s have one volume so far."
        for statement in Self.byDecade(nil, { LastDecade(decade: 1990, volumes: $0, counting: $1, isNewest: true) }) {
            let plate = try #require(statement.plate)
            #expect(plate.paragraphs.first?.hasSuffix(". " + line) == true, "\(plate.paragraphs)")
            #expect(plate.scope.isEmpty)
            #expect(statement.datingRule?.hasPrefix("Dating: ") == true && statement.datingRule?.hasSuffix(". " + line) == true)
            #expect(statement.csvPreambleLines.filter { $0.contains(line) }.count == 1)
        }
    }

    @Test("Under a scope the figure says it after the sentence that names the scope")
    func fewVolumesInAScopesFiles() throws {
        let lines = ["In this scope, the 1980s have one volume.", "In this scope, the 1980s have one volume with source notes."]
        let statements = Self.byDecade("Mexico", { LastDecade(decade: 1980, volumes: $0, counting: $1, isNewest: true) })
        for (statement, line) in zip(statements, lines) {
            let plate = try #require(statement.plate)
            #expect(plate.scope == ["This figure only counts the volumes in “Mexico.”", line])
            #expect(!plate.paragraphs.joined().contains("In this scope"))
            #expect(statement.datingRule?.hasSuffix(". " + line) == true)
            #expect(statement.csvPreambleLines.filter { $0.contains(line) }.count == 1)
        }
    }

    // MARK: - Whole decades (row L176, the owner's answer 866)

    @Test("Where the reader's years cut a decade, the figure and the table of each chart by decade say that they count whole decades")
    func wholeDecadesInTheFiles() throws {
        let line = "The figure counts whole decades, so it includes years outside 1933–1945."
        for cut in [true, false] {
            let statements = [
                SeriesAnalyticsExport.geography(
                    figureTitle: "Regional emphasis over time", axisLabel: "A", scopeLabel: nil, yearRange: 1933...1945,
                    catalog: Self.catalog, figure: .regionTrend, decadesAreCut: cut),
            ] + [SeriesAnalyticsExport.Figure.provenanceTrend, .density].map {
                SeriesAnalyticsExport.provenance(
                    figureTitle: "By decade", axisLabel: "A", scopeLabel: "1933-45", yearRange: 1933...1945,
                    counted: Self.provenanceCount, noteCount: 268_757, hiddenCategories: [], figure: $0, decadesAreCut: cut)
            }
            for statement in statements {
                let plate = try #require(statement.plate)
                #expect((plate.paragraphs.first?.hasSuffix(line) == true) == cut, "\(plate.paragraphs)")
                let years = statement.csvPreambleLines.filter { $0.contains("Year range: ") }
                #expect(years.count == 1 && years[0].contains("1933–1945, counted in whole decades (1930–1949)") == cut, "\(years)")
            }
        }
    }

    @Test("With enough volumes, or with no last decade passed, neither file has the line")
    func enoughVolumesInTheFiles() throws {
        for last in [nil, LastDecade(decade: 1990, volumes: 5, counting: .volumes, isNewest: true)] {
            for statement in Self.byDecade(nil, { _, _ in last }) {
                let text = (try #require(statement.plate).paragraphs + statement.csvPreambleLines).joined(separator: "\n")
                #expect(!text.contains("The 1990s have"), "\(text)")
            }
        }
    }
}

#if !SWIFT_PACKAGE // the four dashboards are the app's views, read from its sources
// MARK: - SeriesExportWiringTests

/// Every Series chart mounts its export (#790).
///
/// Version history:
///   1.0 — Session 2026-08-09: #790
@Suite("Series analytics — export wiring")
struct SeriesExportWiringTests {

    private static let dashboards = [
        "SeriesProductionDashboard", "SeriesGeographyDashboard",
        "SourceProvenanceDashboard", "AdministrationProfilesDashboard",
    ]

    private static func source(_ name: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/SeriesAnalytics/\(name).swift")
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("All eleven charts pass a provenance to their card")
    func everyChartHasProvenance() throws {
        var total = 0
        for name in Self.dashboards {
            let source = try Self.source(name)
            let cards = source.components(separatedBy: "return chartCard(").count - 1
            let provenances = source.components(separatedBy: "\n            provenance:").count - 1
            #expect(cards == provenances, """
                \(name) has \(cards) chart cards and \(provenances) provenance arguments. A card \
                without one would not compile, so a mismatch here means the helper's own default \
                was reintroduced.
                """)
            total += cards
        }
        #expect(total == 11, "the four dashboards carry eleven charts between them, not \(total)")
    }

    @Test("Every dashboard mounts the export presentation exactly once, on its root")
    func presentationIsMountedOnce() throws {
        for name in Self.dashboards {
            let source = try Self.source(name)
            let mounts = source.components(separatedBy: ".seriesExportPresentation(").count - 1
            #expect(mounts == 1, "\(name) mounts the export presentation \(mounts) times")
            // Beside the inspector sheet, which already hangs off the body's root VStack — not
            // on a `Group`, where a presentation modifier is applied once per child.
            let inspector = try #require(source.range(of: ".sheet(item: $inspectorData)"))
            let export = try #require(source.range(of: ".seriesExportPresentation("))
            #expect(export.lowerBound > inspector.lowerBound,
                    "\(name) should mount the export beside the inspector sheet")
        }
    }

    @Test("The shared chartCard helper is the only mount point, in all four copies")
    func helpersAgree() throws {
        for name in Self.dashboards {
            let source = try Self.source(name)
            #expect(source.contains("SeriesChartExportControl("),
                    "\(name) does not mount the export control")
            #expect(source.contains("chart: content"), """
                \(name)'s figure is not built from the card's own content closure. Rendering the \
                chart twice is how an exported figure drifts from the one on screen.
                """)
        }
    }
}
#endif
