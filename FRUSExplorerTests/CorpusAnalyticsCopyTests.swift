// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - CorpusAnalyticsCopyTests

/// Corpus Analytics' own sentences, with the values the owner read them with (row L176, the owner's answer 836): *Berlin*
/// in Eisenhower's years, and *sputnik*, which no document before 1954 uses.
///
/// The words are language pins: a good reason to reword one is enough, with the test brought to the new text in the
/// same change (decision 9 of the plan of record from 2026-10-14). What they hold is which sentence shows when.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("Corpus Analytics says what isn't there, and what its numbers are of (L176)")
struct CorpusAnalyticsCopyTests {

    /// The view's source, for the calls that only it makes.
    private static func view() throws -> String {
        try String(contentsOf: NaturalLanguageReadinessScanTests.repoRoot
            .appending(path: "FRUSExplorer/Analytics/AnalyticsView.swift"), encoding: .utf8)
    }

    // MARK: - Nothing to show

    @Test("No Results names the scope when there is one, since documents outside it may match")
    func noResults() {
        #expect(CorpusAnalyticsCopy.noResults(terms: ["sputnik"], scoped: true) == .init(
            title: "No Results",
            detail: "No indexed document in this scope matches “sputnik.” Choose another scope above the chart."))
        #expect(CorpusAnalyticsCopy.noResults(terms: ["sputnik", "Berlin"], scoped: true).detail
            == "No indexed document in this scope matches any of these terms. Choose another scope above the chart.")
        // With no scope there is no other scope to choose.
        #expect(CorpusAnalyticsCopy.noResults(terms: ["sputnik"], scoped: false).detail
            == "No indexed documents match “sputnik.”")
        #expect(CorpusAnalyticsCopy.noResults(terms: ["sputnik", "Berlin"], scoped: false).detail
            == "None of these terms match any indexed documents.")
        // A phrase is quoted once (#1761), and a question mark takes no period.
        #expect(CorpusAnalyticsCopy.noResults(terms: ["\"missile crisis\""], scoped: true).detail
            .hasPrefix("No indexed document in this scope matches “missile crisis.” Choose"))
        #expect(CorpusAnalyticsCopy.noResults(terms: ["who?"], scoped: false).detail
            == "No indexed documents match “who?”")
    }

    @Test("A chart by month or day with nothing in it blames the years, never the dates' precision")
    func nothingInYears() {
        func message(_ terms: [String], _ years: ClosedRange<Int>, dated: Bool = true) -> CorpusAnalyticsCopy.Message {
            CorpusAnalyticsCopy.nothingInYears(terms: terms, years: years, anyDated: dated)
        }
        #expect(message(["sputnik"], 1861...1900) == .init(
            title: "No Matches in These Years",
            detail: "No document dated from 1861 to 1900 matches “sputnik.” Choose other years above the chart."))
        #expect(message(["sputnik"], 1861...1861).detail
            == "No document dated in 1861 matches “sputnik.” Choose other years above the chart.")
        #expect(message(["sputnik", "missile gap"], 1861...1900).detail
            == "No document dated from 1861 to 1900 matches any of these terms. Choose other years above the chart.")
        #expect(message(["sputnik", "missile gap"], 1861...1861).detail
            == "No document dated in 1861 matches any of these terms. Choose other years above the chart.")
        // The years would read "1,861" as interpolated numbers (#1382).
        #expect(String(localized: "test.year.grouped", defaultValue: "\(1861)") != "1861",
                "if this ever equals 1861 the platform stopped grouping and the check is moot")

        #expect(message(["errata"], 1861...1992, dated: false) == .init(
            title: "No Dates to Chart",
            detail: "None of the documents that match this term has a date. By Year and By Decade count each one in the "
                + "first year its volume covers."))
        #expect(message(["errata", "corrigenda"], 1861...1992, dated: false).detail
            .hasPrefix("None of the documents that match these terms has a date."))
    }

    @Test("An index that didn't answer gets a sentence, and its own error goes to the console")
    func indexDidNotAnswer() throws {
        #expect(CorpusAnalyticsCopy.indexDidNotAnswer(comparing: false) == .init(
            title: "This Chart Didn’t Load",
            detail: "The app couldn’t count this term, because the search index didn’t answer. Close Corpus Analytics "
                + "and open it again."))
        #expect(CorpusAnalyticsCopy.indexDidNotAnswer(comparing: true).detail
            .hasPrefix("The app couldn’t count these terms, because"))
        #expect(!(try Self.view()).contains("error.localizedDescription"), "the system's own message is on screen again")
    }

    // MARK: - What the numbers are of

    @Test("The line on volumes counts them out of the scope's, and says what the top three hold a share of")
    func volumesLine() throws {
        // Berlin, 1953–1961: 99 volumes, the top three with 34% of 2,833 documents.
        let wide = try #require(CorpusDispersion.make(volumeCounts: [400, 300, 252] + Array(repeating: 19, count: 95) + [76],
                                                      indexedVolumeCount: 553))
        #expect(wide.volumes == 99 && wide.topThreePercent == 34)
        #expect(CorpusAnalyticsCopy.volumesLine(wide, scoped: false)
            == "Found in 99 of 553 indexed volumes. Three of them hold 34% of these documents.")
        // The volumes for 1958–1960: 20 of 23, where "20 of 553" read as few.
        let narrow = try #require(CorpusDispersion.make(volumeCounts: [300, 230, 200] + Array(repeating: 13, count: 17),
                                                        indexedVolumeCount: 23))
        #expect(CorpusAnalyticsCopy.volumesLine(narrow, scoped: true)
            == "Found in 20 of the 23 indexed volumes in this scope. Three of them hold \(narrow.topThreePercent)% of these documents.")
        // One volume holds every match: no share to give.
        let one = try #require(CorpusDispersion.make(volumeCounts: [4], indexedVolumeCount: 553))
        #expect(CorpusAnalyticsCopy.volumesLine(one, scoped: false) == "Found in 1 of 553 indexed volumes.")
        // A scope of one volume is the volume; a device with one volume has no scope to name.
        let alone = try #require(CorpusDispersion.make(volumeCounts: [4], indexedVolumeCount: 1))
        #expect(CorpusAnalyticsCopy.volumesLine(alone, scoped: true) == nil)
        #expect(CorpusAnalyticsCopy.volumesLine(alone, scoped: false) == "Found in 1 of 1 indexed volume.")
        // The view hands it the volumes the search looked in.
        let view = try Self.view()
        #expect(view.contains("scopeVolumeIds.map { appState.indexedVolumeIds.intersection($0) } ?? appState.indexedVolumeIds"),
                "the volumes are no longer counted out of the scope's")
    }

    @Test("The caption under shares names the period divided and the volumes counted")
    func shareCaption() {
        #expect(CorpusAnalyticsCopy.shareCaption(byDecade: false, scoped: false)
            == "The chart divides each year’s matches by all of that year’s documents in the volumes you’ve indexed.")
        #expect(CorpusAnalyticsCopy.shareCaption(byDecade: false, scoped: true)
            == "The chart divides each year’s matches by all of that year’s documents in this scope’s indexed volumes.")
        #expect(CorpusAnalyticsCopy.shareCaption(byDecade: true, scoped: false)
            == "The chart divides each decade’s matches by all of that decade’s documents in the volumes you’ve indexed.")
        #expect(CorpusAnalyticsCopy.shareCaption(byDecade: true, scoped: true)
            == "The chart divides each decade’s matches by all of that decade’s documents in this scope’s indexed volumes.")
    }

    /// *Berlin* by decade in 1953–1961: bars that count 5,042 documents, beside a link to 2,833.
    @Test("By Decade says that it counts whole decades, under the chart and over the table, when the years cut one")
    func wholeDecades() throws {
        #expect(CorpusAnalyticsCopy.wholeDecades(outside: 1953...1961, inTable: false)
            == "By Decade counts whole decades, so this chart includes years outside 1953–1961.")
        #expect(CorpusAnalyticsCopy.wholeDecades(outside: 1953...1961, inTable: true)
            == "By Decade counts whole decades, so this table includes years outside 1953–1961.")
        #expect(CorpusAnalyticsCopy.wholeDecades(outside: 1955...1955, inTable: false).hasSuffix("years outside 1955."))
        let view = try Self.view()
        #expect(view.contains("chartAxis == .byDecade && yearRangeIsCustom && WholeDecades.areCut(by: chosenYears)"),
                "the line is for years the reader chose")
        #expect(view.components(separatedBy: "wholeDecadesNote(inTable: false)").count - 1 == 2, "one term, and a comparison")
        #expect(view.components(separatedBy: "wholeDecadesNote(inTable: true)").count - 1 == 1)
        #expect(view.contains("decadesAreCut: decadesAreCut"), "a saved file no longer says it")
    }

    /// On macOS 27.3 a bar whose width is a share of the step isn't drawn on an axis of plain numbers, and By Decade
    /// asked for one, so a single term's chart was its gray curve alone. The bars take their width in years.
    @Test("No bar asks for a share of a step the axis doesn't have, and no curve rises over the bars it joins")
    func barsAreDrawn() throws {
        let view = try Self.view()
        #expect(!view.contains(".ratio("), "By Decade's bars would vanish again")
        #expect(view.contains("BarMark(x: .value(xLabel, WholeDecades.bar(period)), y: .value(valueAxisLabel, value))"))
        #expect(!view.contains("interpolationMethod(.catmullRom)"), "a curve would dip below zero between two years")
    }

    @Test("Occurrences are called occurrences in the legend, by VoiceOver, in the table and in the file")
    func oneWordForOneThing() {
        #expect(CorpusAnalyticsCopy.legendCount(3_300, unit: .occurrences) == "\(3_300.formatted()) occurrences")
        #expect(CorpusAnalyticsCopy.legendCount(1, unit: .occurrences) == "1 occurrence")
        #expect(CorpusAnalyticsCopy.legendCount(535, unit: .documents) == "535 docs")
        #expect(CorpusAnalyticsCopy.legendCount(1, unit: .documents) == "1 doc")
        let volume = "Germany and Austria · 1948 v2"
        #expect(CorpusAnalyticsCopy.legendAccessibilityLabel(volume: volume, total: 3_300, unit: .occurrences)
            == "Germany and Austria · 1948 v2, \(3_300.formatted()) occurrences")
        #expect(CorpusAnalyticsCopy.legendAccessibilityLabel(volume: volume, total: 1, unit: .occurrences)
            == "Germany and Austria · 1948 v2, 1 occurrence")
        #expect(CorpusAnalyticsCopy.legendAccessibilityLabel(volume: volume, total: 535, unit: .documents)
            == "Germany and Austria · 1948 v2, 535 documents")
        #expect(CorpusAnalyticsCopy.tableHeading(.occurrences) == "Occurrences")
        #expect(CorpusAnalyticsCopy.tableHeading(.documents) == "Documents")
        #expect(AnalyticsValueUnit.occurrences.axisLabel == "Occurrences (every form)")
        #expect(AnalyticsValueUnit.occurrences.exportColumnHeader == AnalyticsValueUnit.occurrences.axisLabel)
    }

    @Test("The curve's help says what it joins, on a chart of bars and on one of points")
    func curveHelp() {
        for axis in [AnalyticsChartAxis.byYear, .byDecade, .byMonth] {
            #expect(CorpusAnalyticsCopy.curveHelp(axis) == "Draw a curve that joins the bars’ tops. It isn’t a trend line.")
        }
        #expect(CorpusAnalyticsCopy.curveHelp(.byDay) == "Draw a curve that joins the points. It isn’t a trend line.")
    }

    @Test("While terms are compared the view gives the comparison's own reason for counting documents")
    func comparisonHasItsOwnReason() throws {
        #expect(OccurrenceAvailability.Reason.comparison.explanation == "A comparison counts documents, not occurrences.")
        let view = try Self.view()
        #expect(view.contains(": OccurrenceAvailability.unavailable(reason: .comparison)"))
        #expect(!view.contains(".compositeQuery"), "a comparison is given the reason for a query of several terms")
    }
}
