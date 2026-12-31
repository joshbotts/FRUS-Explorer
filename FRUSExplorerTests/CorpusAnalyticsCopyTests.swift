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
///   1.1 — 2026-12-30 (row L194, the owner's answers 1018 and 1023): a chart of one of the reader's sets, or of a search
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
        // The view hands it the volumes the search looked in (`CorpusChartScopeTests` drives the rule).
        let view = try Self.view()
        #expect(view.contains("indexedVolumeCount: chartScope.searchedVolumeCount(indexed: appState.indexedVolumeIds)"),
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

    /// The owner's answer 1023: *3 volumes*, over a chart opened from a search in several.
    @Test("A chart opened from a search in volumes is named by the volume, by the subseries they all are, or by how many")
    func volumesOfASearch() {
        let indexed: Set<String> = ["frus1948v02", "frus1948v03", "frus1949v03"]
        func name(_ ids: String...) -> String { CorpusAnalyticsCopy.scopeName(ofVolumes: ids, indexed: indexed) { "Title of \($0)" } }
        #expect(name("frus1948v02") == "Title of frus1948v02")
        #expect(name("frus1948v03", "frus1948v02") == "1948", "every volume of it that's indexed, as the menu's own item takes")
        #expect(name("frus1948v02", "frus1949v03") == "2 volumes")
        #expect(name("frus1948v02", "frus1948v03", "frus1949v03") == "3 volumes")
        #expect(name("frus1948v02", "frus1948v04") == "2 volumes", "one of them isn't indexed here")
    }

    // MARK: - A chart of a set (L194)

    /// `count` documents in as many volumes, the first `indexed` of them in volumes this device has indexed.
    private static func reading(_ kind: ReaderSetRecord.Kind?, _ count: Int, indexed: Int? = nil,
                                _ source: SemanticMapScopeReading.Source = .record) -> CorpusAnalyticsSetReading {
        CorpusAnalyticsSetReading(kind: kind, documentKeys: (0..<count).map { "v\($0)/d1" }, source: source,
                                  indexedVolumeIds: Set((0..<(indexed ?? count)).map { "v\($0)" }))
    }

    @Test("Under the button, a chart of a set says how many of its documents it counts, and how many it can't")
    func countedSet() {
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.workingCorpus, 282)) == "Counts the working corpus’s 282 documents.")
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.collection, 6)) == "Counts the collection’s 6 documents.")
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.tag, 1)) == "Counts the tag’s 1 document.")
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.savedSearch, 1_900)) == "Counts the saved search’s \(1_900.formatted()) documents.")
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(nil, 35)) == "Counts the 35 documents your search looked in.")
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(nil, 1)) == "Counts the 1 document your search looked in.")
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.workingCorpus, 282, indexed: 119))
            == "Counts 119 of the working corpus’s 282 documents. The rest are in volumes you haven’t indexed.")
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.collection, 6, indexed: 5))
            == "Counts 5 of the collection’s 6 documents. The other one is in a volume you haven’t indexed.")
        // With nothing to count, the chart's place says why, and the line nothing.
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.collection, 6, indexed: 0)) == nil)
        #expect(CorpusAnalyticsCopy.countedSet(Self.reading(.tag, 0)) == nil)
    }

    @Test("A set with nothing to count says why in the chart's place, and what to do")
    func nothingToCount() {
        func said(_ reading: CorpusAnalyticsSetReading) -> CorpusAnalyticsCopy.Message? { CorpusAnalyticsCopy.nothingToCount(reading) }
        func nothing(_ detail: String) -> CorpusAnalyticsCopy.Message { .init(title: "Nothing to Count", detail: detail) }
        let another = " Choose another scope above the chart."
        for (kind, name) in [(ReaderSetRecord.Kind.workingCorpus, "working corpus"), (.collection, "collection"), (.tag, "tag"), (.savedSearch, "saved search")] {
            #expect(said(Self.reading(kind, 0, .gone)) == nothing("This \(name) has been deleted, here or on another device." + another))
        }
        #expect(said(Self.reading(.collection, 6, indexed: 0))
            == nothing("This collection’s 6 documents are in volumes you haven’t indexed. Index those volumes, or choose another scope above the chart."))
        #expect(said(Self.reading(.tag, 1, indexed: 0))
            == nothing("This tag’s 1 document is in a volume you haven’t indexed. Index that volume, or choose another scope above the chart."))
        #expect(said(Self.reading(.tag, 0)) == nothing("This tag isn’t on any document." + another))
        #expect(said(Self.reading(.collection, 0)) == nothing("This collection has no documents." + another))
        #expect(said(Self.reading(.workingCorpus, 0)) == nothing("This working corpus has no documents." + another))
        #expect(said(Self.reading(.savedSearch, 0, .search(searchedVolumes: 3, keptFirst: nil)))
            == nothing("This saved search finds nothing in the volumes you’ve indexed." + another))
        #expect(said(Self.reading(.collection, 0, .linkedSearchGone))
            == nothing("The saved search this collection follows has been deleted." + another))
        #expect(said(Self.reading(.savedSearch, 0, .searchFailed)) == .init(
            title: "This Chart Didn’t Load",
            detail: "The saved search couldn’t run, because the search index didn’t answer. Close Corpus Analytics and open it again."))
        // A set with documents, and a search that looked in none, which No Results speaks of.
        #expect(said(Self.reading(.workingCorpus, 282, indexed: 1)) == nil)
        #expect(said(Self.reading(nil, 0)) == nil)
    }

    @Test("Beside the link and under the shares, a set is called what it is, and its volumes are the ones its documents are in")
    func linesOfASet() throws {
        // “withdraw” in Berlin airlift: 52 documents in 22 of its 66 volumes, the top three with 23 of them.
        let berlin = try #require(CorpusDispersion.make(volumeCounts: [9, 8, 6] + Array(repeating: 2, count: 10) + Array(repeating: 1, count: 9),
                                                        indexedVolumeCount: 66))
        #expect(berlin.volumes == 22)
        #expect(CorpusAnalyticsCopy.volumesLine(berlin, of: Self.reading(.workingCorpus, 66))
            == "Found in 22 of the working corpus’s 66 volumes. Three of them hold \(berlin.topThreePercent)% of these documents.")
        let four = try #require(CorpusDispersion.make(volumeCounts: [1, 1, 1, 1], indexedVolumeCount: 4))
        #expect(CorpusAnalyticsCopy.volumesLine(four, of: Self.reading(.workingCorpus, 9, indexed: 4))
            == "Found in 4 of the working corpus’s 4 indexed volumes. Three of them hold 75% of these documents.")
        let six = try #require(CorpusDispersion.make(volumeCounts: [1, 1], indexedVolumeCount: 10))
        #expect(CorpusAnalyticsCopy.volumesLine(six, of: Self.reading(nil, 10)) == "Found in 2 of your search’s 10 volumes.")
        // A set in one volume, as a scope of one: the volume is all there is.
        let one = try #require(CorpusDispersion.make(volumeCounts: [3], indexedVolumeCount: 1))
        #expect(CorpusAnalyticsCopy.volumesLine(one, of: Self.reading(.tag, 1)) == nil)

        #expect(CorpusAnalyticsCopy.shareCaption(byDecade: false, scoped: true, inSet: true)
            == "The chart divides each year’s matches by all of that year’s documents in this scope.")
        #expect(CorpusAnalyticsCopy.shareCaption(byDecade: true, scoped: true, inSet: true)
            == "The chart divides each decade’s matches by all of that decade’s documents in this scope.")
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
        #expect(view.contains("chartAxis == .byDecade && years.areNarrowed && WholeDecades.areCut(by: chosenYears)"),
                "the line is for years that leave some of the scope's out")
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
