// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CorpusAnalyticsCopy

/// Corpus Analytics' sentences that hold a term, a year or a count, or that change with what the chart shows, kept off
/// the view so that a test reads them, as ``PersonAnalyticsCopy`` is for its own.
///
/// The words a saved figure or table prints are the kit's (`CorpusAnalyticsExport`, `AnalyticsProvenance`), and so are
/// a unit's (`AnalyticsValueUnit`). These are the screen's alone.
///
/// Version history:
///   1.0 — 2026-12-23: row L176 (the owner's answer 836)
enum CorpusAnalyticsCopy {

    // MARK: - A chart with nothing to show

    /// A title and the sentence under it, drawn where a chart would be.
    struct Message: Equatable {
        /// The title.
        let title: String
        /// The sentence, or sentences, under it.
        let detail: String
    }

    /// **No Results**: no indexed document matches what the reader typed. In a scope the sentence says so, since
    /// documents outside it may match: 118 match *sputnik*, and none is in the 1945 volumes.
    ///
    /// - Parameters:
    ///   - terms: The committed terms.
    ///   - scoped: Whether a scope narrows the volumes the chart counts.
    /// - Returns: The message.
    static func noResults(terms: [String], scoped: Bool) -> Message {
        let detail: String = if terms.count > 1 {
            scoped
                ? String(localized: "analytics.empty.detail.scope.compare",
                         defaultValue: "No indexed document in this scope matches any of these terms. Choose another scope above the chart.")
                : String(localized: "analytics.empty.detail.compare",
                         defaultValue: "None of these terms match any indexed documents.")
        } else {
            // The mark after the term goes inside its quotation marks (the owner's answer 738).
            SemanticMapPlateScope.insideQuotes(scoped
                ? String(localized: "analytics.empty.detail.scope",
                         defaultValue: "No indexed document in this scope matches “\(quoted(terms))”. Choose another scope above the chart.")
                : String(localized: "analytics.empty.detail",
                         defaultValue: "No indexed documents match “\(quoted(terms))”."))
        }
        return Message(title: String(localized: "analytics.empty.title", defaultValue: "No Results"), detail: detail)
    }

    /// What By Month and By Day say in place of a chart of the years chosen when it has nothing in it.
    ///
    /// They said until row L176 that the documents' dates had no month, or no day. Every date the index stores is a
    /// whole day (#1306), so that was never the reason. The reason is the years, or, where no document that matches has
    /// a date at all, that neither chart has a place for one.
    ///
    /// - Parameters:
    ///   - terms: The committed terms.
    ///   - years: The years chosen.
    ///   - anyDated: Whether any document that matches has a date, in those years or outside them.
    /// - Returns: The message.
    static func nothingInYears(terms: [String], years: ClosedRange<Int>, anyDated: Bool) -> Message {
        let comparing = terms.count > 1
        guard anyDated else {
            return Message(
                title: String(localized: "analytics.undated.title", defaultValue: "No Dates to Chart"),
                detail: comparing
                    ? String(localized: "analytics.undated.detail.compare",
                             defaultValue: "None of the documents that match these terms has a date. By Year and By Decade count each one in the first year its volume covers.")
                    : String(localized: "analytics.undated.detail",
                             defaultValue: "None of the documents that match this term has a date. By Year and By Decade count each one in the first year its volume covers."))
        }
        // Each year is a string: formatted as a number it would be grouped, and read "1,861" (#1382).
        let first = String(years.lowerBound), last = String(years.upperBound)
        let detail: String = switch (comparing, first == last) {
        case (false, false):
            SemanticMapPlateScope.insideQuotes(String(
                format: String(localized: "analytics.years.empty.detail",
                               defaultValue: "No document dated from %1$@ to %2$@ matches “%3$@”. Choose other years above the chart."),
                first, last, quoted(terms)))
        case (false, true):
            SemanticMapPlateScope.insideQuotes(String(
                format: String(localized: "analytics.years.empty.detail.oneYear",
                               defaultValue: "No document dated in %1$@ matches “%2$@”. Choose other years above the chart."),
                first, quoted(terms)))
        case (true, false):
            String(format: String(localized: "analytics.years.empty.detail.compare",
                                  defaultValue: "No document dated from %1$@ to %2$@ matches any of these terms. Choose other years above the chart."),
                   first, last)
        case (true, true):
            String(format: String(localized: "analytics.years.empty.detail.compare.oneYear",
                                  defaultValue: "No document dated in %@ matches any of these terms. Choose other years above the chart."),
                   first)
        }
        return Message(title: String(localized: "analytics.years.empty.title", defaultValue: "No Matches in These Years"),
                       detail: detail)
    }

    /// **This Chart Didn’t Load**: the index threw. The system's own message, a code included, went on screen under
    /// "Error" until row L176; the console has it.
    ///
    /// - Parameter comparing: Whether several terms are compared.
    /// - Returns: The message.
    static func indexDidNotAnswer(comparing: Bool) -> Message {
        Message(
            title: chartNotLoaded,
            detail: comparing
                ? String(localized: "analytics.error.detail.compare",
                         defaultValue: "The app couldn’t count these terms, because the search index didn’t answer. Close Corpus Analytics and open it again.")
                : String(localized: "analytics.error.detail",
                         defaultValue: "The app couldn’t count this term, because the search index didn’t answer. Close Corpus Analytics and open it again."))
    }

    /// The title of that message, which Person Analytics' charts have too where the people can't be read (row L210).
    static var chartNotLoaded: String {
        String(localized: "analytics.error.title", defaultValue: "This Chart Didn’t Load")
    }

    /// The first term as a sentence quotes it: a phrase without its own marks (#1761).
    private static func quoted(_ terms: [String]) -> String {
        PinnedResultBase.quotable(terms.first ?? "")
    }

    // MARK: - Under the chart, and beside it

    /// How many volumes the documents of the link are in, and how many of them the top three hold, where that says
    /// something (`CorpusDispersion.showsConcentration`).
    ///
    /// In a scope the volumes are counted out of the scope's: 20 of the 23 indexed volumes for 1958–1960 is nearly all
    /// of them, where "20 of 553" read as few. A scope of one volume gets no line, since the volume is the scope.
    ///
    /// - Parameters:
    ///   - dispersion: The documents' volumes, out of those the search looked in.
    ///   - scoped: Whether a scope narrows the volumes.
    /// - Returns: The line, or `nil` where there is nothing to say.
    static func volumesLine(_ dispersion: CorpusDispersion, scoped: Bool) -> String? {
        let searched = dispersion.indexedVolumeCount
        if scoped, searched <= 1 { return nil }
        let found = dispersion.volumes.formatted()
        let volumes = scoped
            // Never one: a scope of one volume has returned.
            ? String(format: String(localized: "analytics.dispersion.volumes.scope %@ %@",
                                    defaultValue: "Found in %1$@ of the %2$@ indexed volumes in this scope."),
                     found, searched.formatted())
            : CountCopy.phrase(searched,
                               one: String(localized: "analytics.dispersion.volumes.one",
                                           defaultValue: "Found in %2$@ of %1$@ indexed volume."),
                               many: String(localized: "analytics.dispersion.volumes.many",
                                            defaultValue: "Found in %2$@ of %1$@ indexed volumes."),
                               then: [found])
        guard dispersion.showsConcentration else { return volumes }
        return volumes + " " + String(localized: "analytics.dispersion.concentration",
                                      defaultValue: "Three of them hold \(dispersion.topThreePercent)% of these documents.")
    }

    /// The caption under a chart of shares: what is divided by what.
    ///
    /// It said "a share of your local corpus, not the entire FRUS series" on a device with every volume indexed, and
    /// said nothing of a scope, which narrows both sides of the division.
    ///
    /// - Parameters:
    ///   - byDecade: Whether a period is a decade.
    ///   - scoped: Whether a scope narrows the volumes.
    /// - Returns: The caption.
    static func shareCaption(byDecade: Bool, scoped: Bool) -> String {
        switch (byDecade, scoped) {
        case (false, false):
            String(localized: "analytics.normalize.caption",
                   defaultValue: "The chart divides each year’s matches by all of that year’s documents in the volumes you’ve indexed.")
        case (false, true):
            String(localized: "analytics.normalize.caption.scope",
                   defaultValue: "The chart divides each year’s matches by all of that year’s documents in this scope’s indexed volumes.")
        case (true, false):
            String(localized: "analytics.normalize.caption.decade",
                   defaultValue: "The chart divides each decade’s matches by all of that decade’s documents in the volumes you’ve indexed.")
        case (true, true):
            String(localized: "analytics.normalize.caption.decade.scope",
                   defaultValue: "The chart divides each decade’s matches by all of that decade’s documents in this scope’s indexed volumes.")
        }
    }

    /// Under a chart by decade, or over its table, when the reader's years cut one: *Berlin* in 1953–1961 has bars that
    /// count 5,042 documents from 1950 to 1969, beside a link to the 2,833 of those years.
    ///
    /// - Parameters:
    ///   - years: The years chosen.
    ///   - inTable: Whether it stands over the table.
    /// - Returns: The line.
    static func wholeDecades(outside years: ClosedRange<Int>, inTable: Bool) -> String {
        String(format: inTable
               ? String(localized: "analytics.wholeDecades.table",
                        defaultValue: "By Decade counts whole decades, so this table includes years outside %@.")
               : String(localized: "analytics.wholeDecades.chart",
                        defaultValue: "By Decade counts whole decades, so this chart includes years outside %@."),
               WholeDecades.text(years))
    }

    // MARK: - The bars' colors

    /// A volume's count in the legend, on screen and in the figure, in the unit the bars count: "535 docs", or "3,300
    /// occurrences". It was "mentions" until row L176, one of three words for one thing.
    ///
    /// - Parameters:
    ///   - total: The volume's count over the years shown.
    ///   - unit: What the bars count.
    /// - Returns: The label.
    static func legendCount(_ total: Int, unit: AnalyticsValueUnit) -> String {
        switch unit {
        case .occurrences:
            CountCopy.phrase(total,
                             one: String(localized: "analytics.figure.legend.occurrences.one",
                                         defaultValue: "%@ occurrence"),
                             many: String(localized: "analytics.figure.legend.occurrences.many",
                                          defaultValue: "%@ occurrences"))
        case .documents:
            CountCopy.phrase(total,
                             one: String(localized: "analytics.figure.legend.docs.one", defaultValue: "%@ doc"),
                             many: String(localized: "analytics.figure.legend.docs.many", defaultValue: "%@ docs"))
        }
    }

    /// A legend entry as VoiceOver reads it: "Germany and Austria · 1948 v2, 3,300 occurrences". It said "documents" of
    /// occurrences until row L176.
    ///
    /// - Parameters:
    ///   - volume: The volume's name in the legend.
    ///   - total: Its count over the years shown.
    ///   - unit: What the bars count.
    /// - Returns: The label.
    static func legendAccessibilityLabel(volume: String, total: Int, unit: AnalyticsValueUnit) -> String {
        switch unit {
        case .occurrences:
            CountCopy.phrase(total,
                             one: String(localized: "analytics.chart.source.legend.a11y.occurrences.one",
                                         defaultValue: "%2$@, %1$@ occurrence"),
                             many: String(localized: "analytics.chart.source.legend.a11y.occurrences.many",
                                          defaultValue: "%2$@, %1$@ occurrences"),
                             then: [volume])
        case .documents:
            CountCopy.phrase(total,
                             one: String(localized: "analytics.chart.source.legend.a11y.one",
                                         defaultValue: "%2$@, %1$@ document"),
                             many: String(localized: "analytics.chart.source.legend.a11y.many",
                                          defaultValue: "%2$@, %1$@ documents"),
                             then: [volume])
        }
    }

    // MARK: - The table and the curve

    /// The heading of the table's column of numbers, by what it counts.
    ///
    /// - Parameter unit: What the numbers count.
    /// - Returns: **Documents** or **Occurrences**.
    static func tableHeading(_ unit: AnalyticsValueUnit) -> String {
        switch unit {
        case .documents: String(localized: "analytics.table.header.documents", defaultValue: "Documents")
        case .occurrences: unit.pickerLabel
        }
    }

    /// What the Mac says of the button that draws the curve.
    ///
    /// By Day draws a point for each day, where the other time charts draw bars.
    ///
    /// - Parameter axis: The chart's grouping.
    /// - Returns: The help.
    static func curveHelp(_ axis: AnalyticsChartAxis) -> String {
        axis == .byDay
            ? String(localized: "analytics.fitLine.help.points",
                     defaultValue: "Draw a curve that joins the points. It isn’t a trend line.")
            : String(localized: "analytics.fitLine.help",
                     defaultValue: "Draw a curve that joins the bars’ tops. It isn’t a trend line.")
    }
}
