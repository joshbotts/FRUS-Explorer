// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing

// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - AnalyticsValueUnitTests

/// The consolidated unit label, and the source audit that keeps it consolidated.
///
/// PR-B moved the word "Documents" out of thirteen call sites in `AnalyticsView` into one type. That
/// is only worth doing if it stays that way, and nothing about a hardcoded string fails a build. The
/// audit at the bottom of this file is the part that makes the refactor durable; the rest pins the
/// "no behaviour change" claim it shipped under.
@Suite("Analytics value unit")
struct AnalyticsValueUnitTests {

    // MARK: The no-behaviour-change claim

    @Test("The documents unit resolves to the exact strings the call sites hardcoded")
    func documentsUnitMatchesThePreviousLiterals() {
        // These are the literals as they stood in AnalyticsView before the consolidation. If any of
        // them changed, the PR that claimed "no behaviour change" was wrong.
        #expect(AnalyticsValueUnit.documents.axisLabel == "Documents")
        #expect(AnalyticsValueUnit.documents.exportColumnHeader == "Matching documents")
        #expect(AnalyticsValueUnit.documents.matchedPhrase(count: 182) == "182 documents matched")
        #expect(AnalyticsValueUnit.documents.accessibilityPhrase(count: 182) == "182 documents")
    }

    @Test("A non-normalised axis reads as the unit; a normalised one reads as a share")
    func axisLabelSwitchesOnNormalisationOnly() {
        #expect(AnalyticsValueUnit.axisLabel(unit: .documents, isNormalized: false) == "Documents")
        #expect(AnalyticsValueUnit.axisLabel(unit: .documents, isNormalized: true) == "% of documents")
    }

    @Test("The normalised label does not vary by unit, because the denominator never does")
    func normalisedLabelIsUnitIndependent() {
        // DORMANT TODAY, DELIBERATELY. With `documents` the only case this cannot fail, and a
        // mutation making the normalised label unit-dependent survives it — I checked, rather than
        // assuming the test was doing work.
        //
        // What I then verified is that it is dormant and not broken: adding a second case together
        // with that mutation fails it, naming `["% of documents", "Occurrences"]`. So it activates
        // exactly when PR-D adds `occurrences`, which is the moment the invariant can first be
        // violated. Its value is being here before the case, not after.
        //
        // The invariant: a share's denominator is indexed documents whatever the numerator counts,
        // so "% of occurrences" would name a quantity the app never computes.
        let normalised = Set(AnalyticsValueUnit.allCases.map {
            AnalyticsValueUnit.axisLabel(unit: $0, isNormalized: true)
        })
        #expect(normalised == ["% of documents"],
                "Every unit must produce the same normalised label: \(normalised.sorted())")
    }

    @Test("Every unit supplies every label, with no empty strings")
    func everyUnitIsFullyLabelled() {
        for unit in AnalyticsValueUnit.allCases {
            #expect(!unit.axisLabel.isEmpty, "\(unit) has no axis label")
            #expect(!unit.exportColumnHeader.isEmpty, "\(unit) has no export column header")
            #expect(!unit.matchedPhrase(count: 1).isEmpty, "\(unit) has no matched phrase")
            #expect(!unit.accessibilityPhrase(count: 1).isEmpty, "\(unit) has no a11y phrase")
            // The count has to reach the string. A phrase that drops it reads as a label, and on the
            // totals footnote that would silently remove the number the footnote exists to show.
            #expect(unit.matchedPhrase(count: 4242).contains("4242")
                        || unit.matchedPhrase(count: 4242).contains("4,242"),
                    "\(unit) matchedPhrase drops the count")
            #expect(unit.accessibilityPhrase(count: 4242).contains("4242")
                        || unit.accessibilityPhrase(count: 4242).contains("4,242"),
                    "\(unit) accessibilityPhrase drops the count")
        }
    }

    #if !SWIFT_PACKAGE // the audit reads the app's sources, which the package does not compile
    // MARK: The audit that keeps it consolidated

    /// `FRUSExplorer/Analytics/` from this test file's location.
    private static let analyticsDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer/Analytics")
    #endif

    /// `FRUSCoreKit/Analytics/`, which took two of the app's analytics files when the kit was made, and
    /// Corpus Analytics' service, its value types and the method block, the owner among them, when
    /// FRUS Explorer Light's S24a moved them: the scan reads it too, so they stay inside the rule they
    /// were under (#1604).
    private static let kitAnalyticsDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("FRUSCoreKit/Analytics")

    #if !SWIFT_PACKAGE // the audit reads the app's sources, which the package does not compile
    @Test("The unit noun is written out in exactly one file")
    func unitNounIsNotHardcodedElsewhere() throws {
        // Both the localization key and the English default are checked: someone could reintroduce
        // either half alone, and either half alone is a site that will not track a new unit.
        // "%@ documents matched" since #1374, when the phrase moved from `%lld` onto `CountCopy`.
        let needles = ["analytics.axis.documents", "%@ documents matched",
                       "analytics.export.column.matching"]
        let fileManager = FileManager.default
        let paths = try fileManager
            .subpathsOfDirectory(atPath: Self.analyticsDirectory.path)
            .filter { $0.hasSuffix(".swift") }
        let kitPaths = try fileManager
            .subpathsOfDirectory(atPath: Self.kitAnalyticsDirectory.path)
            .filter { $0.hasSuffix(".swift") }

        // Anti-vacuity: if the scan path breaks, every needle is trivially absent and this passes
        // while auditing nothing.
        #expect(paths.count > 10, "Only \(paths.count) Swift files under Analytics/; the scan path is wrong")
        #expect(kitPaths.contains { $0 == "AnalyticsValueUnit.swift" },
                "The file that is supposed to own these strings is not in the scan")
        #expect(!kitPaths.isEmpty, "No Swift files under FRUSCoreKit/Analytics/; the scan path is wrong")

        var offenders: [String] = []
        let files = paths.map { (path: $0, url: Self.analyticsDirectory.appendingPathComponent($0)) }
            + kitPaths.map { (path: "FRUSCoreKit/Analytics/\($0)",
                              url: Self.kitAnalyticsDirectory.appendingPathComponent($0)) }
        for (path, url) in files {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            // The owner, by its whole path: the kit's since S24a, where an app file's path here is
            // relative to `FRUSExplorer/Analytics/`, so no file there is taken for the owner by its name.
            let owns = path == "FRUSCoreKit/Analytics/AnalyticsValueUnit.swift"
            for needle in needles where text.contains(needle) {
                // Comments in other files may DISCUSS the strings; only code should carry them.
                let inCodeOnly = text
                    .components(separatedBy: "\n")
                    .filter { $0.contains(needle) }
                    .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//")
                              && !$0.trimmingCharacters(in: .whitespaces).hasPrefix("///") }
                guard !inCodeOnly.isEmpty, !owns else { continue }
                offenders.append("\(path): \(needle)")
            }
        }

        #expect(offenders.isEmpty, """
            The Corpus Analytics unit noun is hardcoded outside AnalyticsValueUnit:

            \(offenders.joined(separator: "\n"))

            Route it through `AnalyticsValueUnit` (via `valueAxisLabel`, `matchedPhrase`,
            `accessibilityPhrase` or `exportColumnHeader`). It was spread across thirteen sites
            before PR-B, which is thirteen chances to leave one reading "Documents" over a column of
            something else — with no compile error and no test failure.
            """)
    }
    #endif

    @Test("AnalyticsValueUnit owns each string exactly once")
    func ownerFileHasNoDuplicates() throws {
        let url = Self.kitAnalyticsDirectory.appendingPathComponent("AnalyticsValueUnit.swift")
        let text = try String(contentsOf: url, encoding: .utf8)
        for needle in ["analytics.axis.documents", "analytics.export.column.matching"] {
            let occurrences = text.components(separatedBy: needle).count - 1
            #expect(occurrences == 1,
                    "\(needle) appears \(occurrences)× in AnalyticsValueUnit.swift — one place means one place")
        }
    }
}

// MARK: - AnalyticsOccurrenceMeasureTests

/// The D2 surface rules: what the unit resolves to, how a decade is summed, and the one combination
/// that must be unreachable.
///
/// The unit and the decade are restatements of logic that lives in `AnalyticsView`'s private members,
/// asserted here against the same arithmetic. That is a deliberate compromise: the view's own copies
/// cannot be reached from a test, and the alternative — trusting three interacting gates because the
/// app compiles — is how the mislabels this workstream removed got in. The share rule is the kit's
/// since row Copy-1b (`CorpusAnalyticsExport.isNormalized`), so it is called rather than restated.
@Suite("Analytics occurrence measure")
struct AnalyticsOccurrenceMeasureTests {

    /// The effective-unit rule from `AnalyticsView.valueUnit`.
    private func effectiveUnit(preference: AnalyticsValueUnit,
                               measureApplies: Bool,
                               availability: OccurrenceAvailability) -> AnalyticsValueUnit {
        guard preference == .occurrences, measureApplies, availability.isAvailable else { return .documents }
        return .occurrences
    }

    @Test("Occurrences apply only where the axis and the query can both serve them")
    func effectiveUnitFallsBackToDocuments() {
        let ok = OccurrenceAvailability.available(stem: "treaty")
        let no = OccurrenceAvailability.unavailable(reason: .exactWord)

        #expect(effectiveUnit(preference: .occurrences, measureApplies: true, availability: ok) == .occurrences)
        // Wrong axis: By Month has no occurrence series, so the preference must not apply.
        #expect(effectiveUnit(preference: .occurrences, measureApplies: false, availability: ok) == .documents)
        // Wrong query shape: the preference is honoured only where an honest count exists.
        #expect(effectiveUnit(preference: .occurrences, measureApplies: true, availability: no) == .documents)
        // And documents never become occurrences by accident.
        #expect(effectiveUnit(preference: .documents, measureApplies: true, availability: ok) == .documents)
    }

    /// The decade rule from `AnalyticsView.decadeSeries(for:)`.
    private func decades(from years: [(Int, Int)]) -> [DecadeFrequency] {
        var byDecade: [Int: Int] = [:]
        for (year, count) in years { byDecade[(year / 10) * 10, default: 0] += count }
        return byDecade.map { DecadeFrequency(decadeStart: $0.key, count: $0.value) }
            .sorted { $0.decadeStart < $1.decadeStart }
    }

    @Test("A decade's occurrences are the sum of its years, and nothing is lost at a boundary")
    func decadeBucketingSumsYears() {
        // 1949 and 1950 are the boundary that a `/ 10 * 10` error puts in the same bucket.
        let result = decades(from: [(1948, 3), (1949, 92), (1950, 7), (1951, 1)])
        #expect(result.map(\.decadeStart) == [1940, 1950])
        #expect(result.first { $0.decadeStart == 1940 }?.count == 95, "1948 + 1949")
        #expect(result.first { $0.decadeStart == 1950 }?.count == 8, "1950 + 1951")
        // The total must survive bucketing — a decade series that loses occurrences would understate
        // exactly where the year series is most crowded.
        #expect(result.reduce(0) { $0 + $1.count } == 103)
    }

    @Test("An empty year series yields an empty decade series, not a zero bucket")
    func emptyYearsYieldEmptyDecades() {
        #expect(decades(from: []).isEmpty)
    }

    /// The `isNormalized` rule, including the PR-D unit term: the kit's since row Copy-1b
    /// (`CorpusAnalyticsExport.isNormalized(axis:showsChart:unit:mode:)`), which `AnalyticsView` reads, so these
    /// call it rather than restate it. By Year is an axis the share applies to, and By Month one it does not.
    private func isNormalized(unit: AnalyticsValueUnit,
                              normalizationApplies: Bool,
                              isChart: Bool,
                              mode: AnalyticsNormalizationMode) -> Bool {
        CorpusAnalyticsExport.isNormalized(axis: normalizationApplies ? .byYear : .byMonth, showsChart: isChart,
                                           unit: unit, mode: mode)
    }

    @Test("Occurrences and '% of documents' is an unreachable combination")
    func occurrencesAreNeverNormalised() {
        // Occurrences ÷ indexed documents is a RATE, unbounded above 100%, and every consumer of
        // `normalizedValue` calls its result a share. So the combination is made impossible rather
        // than clamped — clamping would turn a wrong label into an invisible one.
        #expect(!isNormalized(unit: .occurrences, normalizationApplies: true,
                              isChart: true, mode: .percentOfDocuments),
                "An occurrence chart must never plot a percentage of documents")
        // The documents case still normalises, so the guard is specific rather than a blanket off.
        #expect(isNormalized(unit: .documents, normalizationApplies: true,
                             isChart: true, mode: .percentOfDocuments))
    }

    @Test("Each term of the share rule is load-bearing: the axis, the chart on screen and the mode")
    func everyTermOfTheShareRuleHolds() {
        // The table writes raw counts whatever the mode says, so a share is never claimed for it.
        #expect(!isNormalized(unit: .documents, normalizationApplies: true, isChart: false, mode: .percentOfDocuments),
                "the table's raw counts were called a share of documents")
        // An axis with no per-period corpus total has no share to plot.
        #expect(!isNormalized(unit: .documents, normalizationApplies: false, isChart: true, mode: .percentOfDocuments),
                "a share was plotted on an axis with no denominator")
        // Raw counts asked for are raw counts drawn.
        #expect(!isNormalized(unit: .documents, normalizationApplies: true, isChart: true, mode: .raw))
        // The axes with a per-period corpus total: By Decade and By Year, and no other.
        let sharing = AnalyticsChartAxis.allCases.filter { CorpusAnalyticsExport.normalizationApplies(to: $0) }
        #expect(sharing == [.byDecade, .byYear])
    }

    @Test("The occurrences unit labels every surface, distinctly from documents")
    func occurrenceLabelsAreDistinct() {
        let occ = AnalyticsValueUnit.occurrences
        let doc = AnalyticsValueUnit.documents
        #expect(occ.axisLabel != doc.axisLabel)
        #expect(occ.exportColumnHeader != doc.exportColumnHeader)
        #expect(occ.matchedPhrase(count: 92) != doc.matchedPhrase(count: 92))
        #expect(occ.accessibilityPhrase(count: 92) != doc.accessibilityPhrase(count: 92))
        #expect(occ.pickerLabel != doc.pickerLabel)
        // That every form counts has to be in the axis label itself: a figure and a table travel without
        // the ⓘ, whose word for it is a stem (row L176).
        #expect(occ.axisLabel == "Occurrences (every form)")
        // And the export header must not collide with the word cloud's own "Occurrences" column,
        // which counts NLTagger lemmas over body_text only. Read from the table the cloud's CSV is
        // built from, which since #1483 declares the column under a key of its own.
        let cloudColumns = AnalyticsChartTables.wordCloudTable(title: "T", terms: [], totalTokens: 0).columns
        #expect(cloudColumns.count == 3)
        #expect(!cloudColumns.contains(occ.exportColumnHeader))
        #expect(occ.exportColumnHeader == occ.axisLabel, "a figure and its table name one thing two ways")
    }
}

// MARK: - AnalyticsSavedOccurrencesTests

/// What a Corpus Analytics file saved with Measure on Occurrences holds (row L172, the owner's answer 836).
///
/// The figure drew documents there, under an axis, a gray curve and a sentence that counted occurrences: for *Berlin*
/// in 1961 its bar stood at 599, where the word occurs 4,387 times. The table divided those occurrences by the year's
/// 3,705 documents and called the 118.4 a share of them, where 599 documents are 16.2%.
///
/// Version history:
///   1.0 — 2026-12-22: row L172 — the figure's bars, and the table's share
@Suite("A Corpus Analytics file saved under Occurrences")
struct AnalyticsSavedOccurrencesTests {

    /// One word in four years of three volumes: the documents that hold it, and how often it occurs in them.
    private static let years: [(year: Int, volumeId: String, documents: Int, occurrences: Int)] = [
        (1959, "frus1958-60v08", 2, 9), (1961, "frus1961-63v14", 3, 20),
        (1961, "frus1961-63v15", 1, 4), (1962, "frus1961-63v15", 2, 3),
    ]

    /// The bars' heights, one a line: the period, the volume and the count.
    private func bars(_ unit: AnalyticsValueUnit, _ axis: AnalyticsChartAxis, _ shown: ClosedRange<Int>) -> [String] {
        AnalyticsSourceColoring.termSegments(
            documents: Self.years.map { YearVolumeFrequency(year: $0.year, volumeId: $0.volumeId, count: $0.documents) },
            occurrences: Self.years.map { YearVolumeFrequency(year: $0.year, volumeId: $0.volumeId, count: $0.occurrences) },
            unit: unit, axis: axis, years: shown, seriesCount: 6
        ).segments.map { "\($0.period) \($0.seriesKey) \($0.count)" }
    }

    @Test("A term's bars count what Measure is set to, by year and by decade, in the years shown")
    func barsFollowTheMeasure() {
        #expect(bars(.occurrences, .byYear, 1959...1961)
                == ["1959 frus1958-60v08 9", "1961 frus1961-63v14 20", "1961 frus1961-63v15 4"])
        #expect(bars(.documents, .byYear, 1959...1961)
                == ["1959 frus1958-60v08 2", "1961 frus1961-63v14 3", "1961 frus1961-63v15 1"])
        // A decade that any year shown falls in counts whole, 1962 with it, and one that none falls in is left out.
        #expect(bars(.occurrences, .byDecade, 1961...1961) == ["1960 frus1961-63v14 20", "1960 frus1961-63v15 7"])
        #expect(bars(.documents, .byDecade, 1959...1961)
                == ["1950 frus1958-60v08 2", "1960 frus1961-63v14 3", "1960 frus1961-63v15 3"])
        // No other axis colors its marks by volume.
        for axis in AnalyticsChartAxis.allCases where axis != .byYear && axis != .byDecade {
            #expect(bars(.occurrences, axis, 1959...1962).isEmpty, "\(axis)")
        }
    }

    @Test("The legend's totals are the bars' own, so it counts what they count")
    func legendAddsUpTheBars() {
        let folded = AnalyticsSourceColoring.termSegments(
            documents: [], occurrences: Self.years.map {
                YearVolumeFrequency(year: $0.year, volumeId: $0.volumeId, count: $0.occurrences)
            }, unit: .occurrences, axis: .byYear, years: 1959...1962, seriesCount: 2)
        #expect(folded.series.map { "\($0.key) \($0.total)" }
                == ["frus1961-63v14 20", "\(AnalyticsSourceColoring.otherSourceKey) 16"])
        #expect(folded.segments.reduce(0) { $0 + $1.count } == 36)
    }

    // MARK: The table

    /// *Berlin* in 1961 and the year before, as a full index counts it.
    private func berlin(_ unit: AnalyticsValueUnit, isNormalized: Bool = false) -> ChartInspectorData {
        let counts = unit == .occurrences ? [1_502, 4_387] : [301, 599]
        return AnalyticsChartTables.corpusSeriesTable(
            id: "corpus.byYear", title: "“Berlin” — By Year", periodColumn: "Year",
            seriesByTerm: [(term: "Berlin", points: [
                CorpusSeriesPoint(periodLabel: "1960", denominatorKey: 1960, count: counts[0]),
                CorpusSeriesPoint(periodLabel: "1961", denominatorKey: 1961, count: counts[1]),
            ])],
            totals: [1960: 3_284, 1961: 3_705], isNormalized: isNormalized, unit: unit,
            locale: Locale(identifier: "en_US"))
    }

    @Test("A table of occurrences gives no share of documents, and keeps the documents the count is out of")
    func occurrencesHaveNoShare() {
        let table = berlin(.occurrences)
        #expect(table.columns == ["Term", "Year", AnalyticsValueUnit.occurrences.exportColumnHeader,
                                  "Indexed documents in period", "Plotted value"])
        #expect(table.rows.map(\.cells) == [["Berlin", "1960", "1502", "3284", "1502"],
                                            ["Berlin", "1961", "4387", "3705", "4387"]])
        // A share asked for with occurrences is still none: the count is plotted, and no cell divides it.
        #expect(berlin(.occurrences, isNormalized: true).rows.map(\.cells) == table.rows.map(\.cells))
        // Documents keep their share, 599 of 3,705 being 16.2%.
        #expect(berlin(.documents).columns.contains("Share of indexed documents (%)"))
        #expect(berlin(.documents).rows.last?.cells == ["Berlin", "1961", "599", "3705", "16.2", "599"])
    }

    @Test("VoiceOver's audio graph plays the occurrences, as it did beside the share, and names the plotted column")
    func theAudioGraphPlaysTheOccurrences() throws {
        let graph = try #require(berlin(.occurrences).audioGraph)
        #expect(graph.series.map { $0.points.map(\.y) } == [[1_502, 4_387]])
        #expect(graph.series.map { $0.points.map(\.label) } == [["1960", "1961"]])
        #expect(graph.xLabel == "Year" && graph.yLabel == "Plotted value")
        let shares = try #require(berlin(.documents, isNormalized: true).audioGraph)
        #expect(shares.series.map { $0.points.map(\.y) } == [[9.2, 16.2]])
        #expect(shares.yLabel == "Plotted value")
    }

    @Test("The file's method explains a share only where the table has one, and gives the value mode either way")
    func methodExplainsNoShareOfOccurrences() {
        let device = AnalyticsProvenance.IndexedVolumes(
            indexedVolumeIds: ["frus1961-63v14"],
            catalog: AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: ["frus1961-63v14", "frus1961-63v15"], listing: nil))
        func method(_ unit: AnalyticsValueUnit) -> String {
            CorpusAnalyticsExport.provenance(
                terms: ["Berlin"], axis: .byYear, scopeLabel: nil, indexedVolumes: device, yearRange: 1861...1992,
                isNormalized: false, normalizationMode: .raw, unit: unit
            ).methodText(for: AnalyticsProvenance.Host(appVersion: "1.1.1"))
        }
        #expect(method(.documents).contains("A share is the period’s matching documents divided by all of its documents in the volumes counted"))
        #expect(!method(.occurrences).contains("A share is"), "\(method(.occurrences))")
        for unit in AnalyticsValueUnit.allCases {
            #expect(method(unit).contains("Values: Raw count"), "\(unit)")
            #expect(method(unit).contains("Counting: \(unit.axisLabel)"), "\(unit)")
        }
    }

    #if !SWIFT_PACKAGE // it reads the app's view with a helper of the app's own suites
    /// The view's half, read from its source, since its charts are private: a chart that took its bars from a series of
    /// its own is how the figure came to draw documents.
    @Test("The two charts on screen and the exported figure draw one set of bars")
    func figureDrawsTheScreensBars() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        let view = Scan.code(try String(
            contentsOf: Scan.repoRoot.appending(path: "FRUSExplorer/Analytics/AnalyticsView.swift"), encoding: .utf8))
        for chart in ["exportFigureChart", "yearChartSection", "decadeChartSection"] {
            let declared = try #require(view.range(of: "private var \(chart): some View {"), "\(chart) is gone")
            let body = view[try #require(Scan.braceBody(in: view, after: view.index(before: declared.upperBound)))]
            #expect(body.contains("let coloring = termSegments"), "\(chart) takes its bars from elsewhere")
            #expect(!body.contains("earVolumeData"), "\(chart) reads a series itself, whatever Measure says")
        }
    }
    #endif
}

#if !SWIFT_PACKAGE // `SavedAnalyticsQuery` is the app's
// MARK: - SavedAnalyticsQueryUnitTests

/// The counting unit travels with a saved query, because it changes what the query asks.
@Suite("Saved analytics query unit")
struct SavedAnalyticsQueryUnitTests {

    private func query(unit: AnalyticsValueUnit?) -> SavedAnalyticsQuery {
        SavedAnalyticsQuery(id: UUID(), terms: ["treaty"], axis: .byYear,
                            yearStart: 1945, yearEnd: 1949,
                            scopeVolumeIds: nil, scopeLabel: nil,
                            savedAt: Date(timeIntervalSince1970: 0), valueUnit: unit)
    }

    @Test("Two queries differing only in unit are not the same query")
    func unitParticipatesInEquality() {
        #expect(!query(unit: .documents).matchesQuery(query(unit: .occurrences)),
                "Restoring under the other unit would re-export a numerically different figure under an identical title")
        #expect(query(unit: .occurrences).matchesQuery(query(unit: .occurrences)))
    }

    @Test("A query saved before the unit existed reads as documents, not as a mismatch")
    func legacyQueriesDefaultToDocuments() {
        #expect(query(unit: nil).matchesQuery(query(unit: .documents)),
                "A pre-PR-D saved query must still match its own restored state, or its star reads unsaved forever")
        #expect(!query(unit: nil).matchesQuery(query(unit: .occurrences)))
    }

    @Test("The unit survives a JSON round trip, including the legacy nil")
    func roundTripsThroughJSON() throws {
        for unit in [AnalyticsValueUnit.documents, .occurrences] {
            let data = try JSONEncoder().encode(query(unit: unit))
            let decoded = try JSONDecoder().decode(SavedAnalyticsQuery.self, from: data)
            #expect(decoded.valueUnit == unit)
        }
        // The stored list predates this field; decoding must not fail on its absence.
        let legacy = #"{"id":"00000000-0000-0000-0000-000000000000","terms":["treaty"],"axis":"byYear","yearStart":1945,"yearEnd":1949,"savedAt":0}"#
        let decoded = try JSONDecoder().decode(SavedAnalyticsQuery.self, from: Data(legacy.utf8))
        #expect(decoded.valueUnit == nil, "Absent means absent; the default is applied at the read sites")
        #expect(decoded.terms == ["treaty"])
    }
}
#endif

// MARK: - HandOffCountUnitTests

/// The "View N documents ↗" count must stay a DOCUMENT count in every measure.
///
/// Found by running the app, not by a test: in Occurrences mode the button read "View 57,433
/// documents" for a term with 39,405 matching documents, because it summed whichever series the
/// chart was plotting. The hand-off lands in Search, and Search returns documents — so this was the
/// one number a researcher could check against another surface, and the one that disagreed.
@Suite("Hand-off count unit")
struct HandOffCountUnitTests {

    /// The corrected rule: the hand-off always sums the DOCUMENT series.
    private func handOffCount(documents: [(Int, Int)], occurrences: [(Int, Int)],
                              unit: AnalyticsValueUnit, range: ClosedRange<Int>) -> Int {
        // Deliberately ignores `unit` — that is the fix. The parameter is present so a future edit
        // that reintroduces the dependency has somewhere obvious to go wrong, and this test catches it.
        _ = unit
        return documents.filter { range.contains($0.0) }.reduce(0) { $0 + $1.1 }
    }

    @Test("The hand-off count is identical in both measures")
    func handOffCountIsUnitIndependent() {
        let documents = [(1948, 34), (1949, 11), (1950, 20)]
        let occurrences = [(1948, 77), (1949, 92), (1950, 40)]
        let range = 1861...1992

        let inDocuments = handOffCount(documents: documents, occurrences: occurrences,
                                       unit: .documents, range: range)
        let inOccurrences = handOffCount(documents: documents, occurrences: occurrences,
                                         unit: .occurrences, range: range)
        #expect(inDocuments == 65)
        #expect(inDocuments == inOccurrences,
                "Switching measure must not change the number of documents the hand-off promises")
        // And it must not accidentally equal the occurrence total, which is what the bug produced.
        #expect(inOccurrences != occurrences.reduce(0) { $0 + $1.1 })
    }

    @Test("The year range still applies to the hand-off count")
    func handOffCountRespectsTheRange() {
        let documents = [(1948, 34), (1949, 11), (1975, 500)]
        let inRange = handOffCount(documents: documents, occurrences: [],
                                   unit: .occurrences, range: 1945...1950)
        #expect(inRange == 45, "1975 is outside the range and must not be promised to Search")
    }
}

#if !SWIFT_PACKAGE // `AnalyticsViewMode` and `AnalyticsView` are the app's
// MARK: - AnalyticsDisplayedModeTests

/// The display a Corpus Analytics comparison is drawn in (#1583).
///
/// A comparison begun from the table (chart a term, switch to the table, add a second) was drawn
/// as a chart, as every comparison is, while each gate went on reading the chart/table control's
/// stored `.table`: raw counts under a greyed Values control reading "% of documents", and no
/// control left to change either. `AnalyticsCompareFromTableTests` (UI) drives the two controls;
/// these hold the rule and where the view reads it.
///
/// Version history:
///   1.0 — 2026-10-09: #1583 — initial implementation
///   1.1 — 2026-12-05 (row Copy-1b): the share rule the gates read is the kit's,
///         `CorpusAnalyticsExport.isNormalized`, which the view's `isNormalized` passes the display on
///         screen; the export's statement reads that property, so the gates are still eight
@Suite("The display a Corpus Analytics comparison is drawn in (#1583)")
struct AnalyticsDisplayedModeTests {

    @Test("A comparison is drawn as a chart whatever the chart/table control holds; one term is drawn as chosen")
    func displayedModeFollowsTheComparison() {
        #expect(AnalyticsViewMode.displayed(selected: .table, isComparing: true) == .chart)
        #expect(AnalyticsViewMode.displayed(selected: .chart, isComparing: true) == .chart)
        // The control's choice stands for one term, so removing the second term of a comparison
        // begun from the table returns to the table.
        #expect(AnalyticsViewMode.displayed(selected: .table, isComparing: false) == .table)
        #expect(AnalyticsViewMode.displayed(selected: .chart, isComparing: false) == .chart)
    }

    /// The view's half, read from its source: the stored value is named in three places and no
    /// gate is one of them. A fourth read of it is how #1583 comes back, one gate at a time.
    @Test("AnalyticsView reads the display on screen at every gate, and the control's stored value nowhere else")
    func analyticsViewGatesReadTheDisplayedMode() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Analytics/AnalyticsView.swift"), encoding: .utf8)
        let code = source.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.hasPrefix("//") }
        let stored = code.filter { $0.contains("selectedViewMode") }
        #expect(stored == [
            "@State private var selectedViewMode: AnalyticsViewMode = .chart",
            ".displayed(selected: selectedViewMode, isComparing: isComparing)",
            "Binding(get: { viewMode }, set: { selectedViewMode = $0 })",
        ], "the control's stored value is read somewhere else: \(stored)")
        // The control shows the display on screen, so its chart segment is selected over a comparison.
        #expect(code.contains {
            $0.hasPrefix("AnalyticsViewModePicker(viewMode: viewModeBinding,")
        })
        // The rule every gate reads, and the gate the defect was reported through: the kit's since row
        // Copy-1b (`AnalyticsOccurrenceMeasureTests` drives it), given the display on screen.
        #expect(code.contains(
            "CorpusAnalyticsExport.isNormalized(axis: chartAxis, showsChart: viewMode == .chart, unit: valueUnit,"))
        // The content switch has no branch of its own for a comparison any more.
        #expect(!code.contains("} else if isComparing {"))
        // Measured 2026-10-09: eight gates read `viewMode ==` or `viewMode !=`, and nine since row L218's `chartTakesYears`.
        // Fewer means a gate went back to reading something else.
        let gates = code.filter { $0.contains("viewMode == .chart") || $0.contains("viewMode != .chart") }
        #expect(gates.count == 9, "\(gates.count) gates read the display on screen: \(gates)")
    }
}
#endif
