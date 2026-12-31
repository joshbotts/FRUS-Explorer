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
///   1.1 — 2026-12-30 (row L194, the owner's answers 1018 and 1023): what it says of a chart of one of the reader's sets,
///         or of a search: how many of its documents are counted, and why none is
///   1.2 — 2026-12-31 (row L218, the owner's answer 1100): that the chart takes its years too, where they're chosen
enum CorpusAnalyticsCopy {

    // MARK: - Choosing the years on the chart

    /// The line under the years' own fields that says that the chart takes them too: with two fingers on an iPhone and an iPad,
    /// where one finger does nothing however long it rests, and with a drag on the Mac.
    static var yearsOnTheChart: String {
        #if os(macOS)
        String(localized: "analytics.yearRange.onTheChart.mac",
               defaultValue: "You can also drag across the chart to choose its years.")
        #else
        String(localized: "analytics.yearRange.onTheChart",
               defaultValue: "You can also spread two fingers over the chart to choose its years.")
        #endif
    }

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

    // MARK: - A set of documents (row L194)

    /// What the scope's button reads for volumes that a search was limited to: the volume's title, the subseries whose volumes
    /// on this device they all are, or how many there are. They have no name of their own, as one of the menu's scopes does.
    ///
    /// - Parameters:
    ///   - volumeIds: The volumes.
    ///   - indexed: The volumes this device has indexed.
    ///   - title: A volume's title.
    /// - Returns: The name.
    static func scopeName(ofVolumes volumeIds: [String], indexed: Set<String>, title: (String) -> String) -> String {
        if volumeIds.count == 1, let only = volumeIds.first { return title(only) }
        let subseries = Set(volumeIds.map { CorpusAnalyticsService.subseries(fromVolumeId: $0) })
        if subseries.count == 1, let name = subseries.first ?? nil,
           Set(volumeIds) == indexed.filter({ CorpusAnalyticsService.subseries(fromVolumeId: $0) == name }) {
            return name
        }
        return CountCopy.volumes(Set(volumeIds).count)
    }

    /// What a sentence calls a set whose documents or volumes it counts: "the working corpus’s". It joins ``countedSet(_:)``,
    /// "Counts … 282 documents.", and ``volumesLine(_:of:)``, "Found in 22 of … 66 volumes."
    ///
    /// - Parameter kind: The kind of set, or `nil` for the documents a search looked in.
    /// - Returns: The words.
    private static func possessive(_ kind: ReaderSetRecord.Kind?) -> String {
        switch kind {
        case .workingCorpus: String(localized: "analytics.set.of.workingCorpus", defaultValue: "the working corpus’s")
        case .collection: String(localized: "analytics.set.of.collection", defaultValue: "the collection’s")
        case .tag: String(localized: "analytics.set.of.tag", defaultValue: "the tag’s")
        case .savedSearch: String(localized: "analytics.set.of.savedSearch", defaultValue: "the saved search’s")
        case nil: String(localized: "analytics.set.of.search", defaultValue: "your search’s")
        }
    }

    /// Under the scope's button, while the chart counts a set of documents: how many it counts, and of how many where this
    /// device hasn't indexed them all.
    ///
    /// - Parameter reading: The set, as it was read.
    /// - Returns: The line, or `nil` for a set with nothing to count, which ``nothingToCount(_:)`` speaks of in the chart's place.
    static func countedSet(_ reading: CorpusAnalyticsSetReading) -> String? {
        let counted = reading.documents.count
        guard counted > 0 else { return nil }
        guard let kind = reading.kind else {
            return CountCopy.phrase(counted,
                                    one: String(localized: "analytics.set.counts.search.one",
                                                defaultValue: "Counts the %@ document your search looked in."),
                                    many: String(localized: "analytics.set.counts.search.many",
                                                 defaultValue: "Counts the %@ documents your search looked in."))
        }
        let total = CountCopy.documents(reading.total)
        guard reading.notIndexed > 0 else {
            return String(format: String(localized: "analytics.set.counts %@ %@", defaultValue: "Counts %1$@ %2$@."),
                          possessive(kind), total)
        }
        return String(format: reading.notIndexed == 1
            ? String(localized: "analytics.set.counts.partial.one %@ %@ %@",
                     defaultValue: "Counts %1$@ of %2$@ %3$@. The other one is in a volume you haven’t indexed.")
            : String(localized: "analytics.set.counts.partial %@ %@ %@",
                     defaultValue: "Counts %1$@ of %2$@ %3$@. The rest are in volumes you haven’t indexed."),
            counted.formatted(), possessive(kind), total)
    }

    /// In the chart's place, where the set it counts has no document to count: why (``whyNothing(in:)``), and what to do.
    ///
    /// The chart never goes back to all the indexed volumes by itself. One saved as *Berlin airlift* would then show other
    /// numbers under the same name (the owner's answer 1018).
    ///
    /// - Parameter reading: The set, as it was read.
    /// - Returns: The message, or `nil` for a set with documents, and for a search that looked in none, of which *No Results*
    ///   says as much.
    static func nothingToCount(_ reading: CorpusAnalyticsSetReading) -> Message? {
        guard let why = whyNothing(in: reading) else { return nil }
        if case .searchFailed = reading.source {
            // A chart that didn't load, and not a set with nothing in it.
            return Message(title: String(localized: "analytics.error.title", defaultValue: "This Chart Didn’t Load"),
                           detail: why + " " + String(localized: "analytics.set.searchFailed.again",
                                                      defaultValue: "Close Corpus Analytics and open it again."))
        }
        let next = switch reading.total {
        case 0: String(localized: "analytics.set.chooseAnother", defaultValue: "Choose another scope above the chart.")
        case 1: String(localized: "analytics.set.indexThat",
                       defaultValue: "Index that volume, or choose another scope above the chart.")
        default: String(localized: "analytics.set.indexThose",
                        defaultValue: "Index those volumes, or choose another scope above the chart.")
        }
        return Message(title: String(localized: "analytics.set.nothing.title", defaultValue: "Nothing to Count"),
                       detail: why + " " + next)
    }

    /// Why a set has no document on this device to count, or to look in, in a sentence. A word cloud says it too, of a set that
    /// *Search within…* can't look in (`CloudWordPlace.handover(of:reader:title:)`), and what to do about it is each screen's own.
    ///
    /// - Parameter reading: The set, as it was read.
    /// - Returns: The sentence, or `nil` for a set with documents, and for the documents a search looked in.
    static func whyNothing(in reading: CorpusAnalyticsSetReading) -> String? {
        guard reading.documents.isEmpty, let kind = reading.kind else { return nil }
        switch reading.source {
        case .searchFailed:
            return String(localized: "analytics.set.searchFailed",
                          defaultValue: "The saved search couldn’t run, because the search index didn’t answer.")
        case .linkedSearchGone:
            return String(localized: "analytics.set.linkedSearchGone",
                          defaultValue: "The saved search this collection follows has been deleted.")
        case .gone:
            return switch kind {
            case .workingCorpus: String(localized: "analytics.set.gone.workingCorpus",
                                        defaultValue: "This working corpus has been deleted, here or on another device.")
            case .collection: String(localized: "analytics.set.gone.collection",
                                     defaultValue: "This collection has been deleted, here or on another device.")
            case .tag: String(localized: "analytics.set.gone.tag",
                              defaultValue: "This tag has been deleted, here or on another device.")
            case .savedSearch: String(localized: "analytics.set.gone.savedSearch",
                                      defaultValue: "This saved search has been deleted, here or on another device.")
            }
        case .record, .search:
            guard reading.total == 0 else { return noneIndexed(kind, total: reading.total) }
            return switch kind {
            case .workingCorpus: String(localized: "analytics.set.empty.workingCorpus",
                                        defaultValue: "This working corpus has no documents.")
            case .collection: String(localized: "analytics.set.empty.collection", defaultValue: "This collection has no documents.")
            case .tag: String(localized: "analytics.set.empty.tag", defaultValue: "This tag isn’t on any document.")
            case .savedSearch: String(localized: "analytics.set.empty.savedSearch",
                                      defaultValue: "This saved search finds nothing in the volumes you’ve indexed.")
            }
        }
    }

    /// Of a set whose volumes are all missing here: "This collection’s 6 documents are in volumes you haven’t indexed."
    private static func noneIndexed(_ kind: ReaderSetRecord.Kind, total: Int) -> String {
        let set = switch kind {
        case .workingCorpus: String(localized: "analytics.set.this.workingCorpus", defaultValue: "This working corpus’s")
        case .collection: String(localized: "analytics.set.this.collection", defaultValue: "This collection’s")
        case .tag: String(localized: "analytics.set.this.tag", defaultValue: "This tag’s")
        case .savedSearch: String(localized: "analytics.set.this.savedSearch", defaultValue: "This saved search’s")
        }
        return String(format: total == 1
            ? String(localized: "analytics.set.noneIndexed.one %@ %@",
                     defaultValue: "%1$@ %2$@ is in a volume you haven’t indexed.")
            : String(localized: "analytics.set.noneIndexed %@ %@",
                     defaultValue: "%1$@ %2$@ are in volumes you haven’t indexed."),
            set, CountCopy.documents(total))
    }

    /// While a saved search runs, under the scope's button, as over the maps.
    static var runningTheSearch: String {
        String(localized: "semanticMap.scope.set.searching", defaultValue: "Running the saved search…")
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
        return volumes + concentration(dispersion)
    }

    /// The same line for a chart of a set, whose documents are only some of each volume's: "Found in 22 of the working
    /// corpus’s 66 volumes."
    ///
    /// - Parameters:
    ///   - dispersion: The documents' volumes, out of those that the set's counted documents are in.
    ///   - set: The set. Where this device hasn't indexed all of it, the line says that these are its indexed volumes.
    /// - Returns: The line, or `nil` for a set in one volume.
    static func volumesLine(_ dispersion: CorpusDispersion, of set: CorpusAnalyticsSetReading) -> String? {
        let searched = dispersion.indexedVolumeCount
        guard searched > 1 else { return nil }
        return String(format: set.notIndexed == 0
            ? String(localized: "analytics.dispersion.volumes.set %@ %@ %@", defaultValue: "Found in %1$@ of %2$@ %3$@ volumes.")
            : String(localized: "analytics.dispersion.volumes.set.indexed %@ %@ %@",
                     defaultValue: "Found in %1$@ of %2$@ %3$@ indexed volumes."),
            dispersion.volumes.formatted(), possessive(set.kind), searched.formatted()) + concentration(dispersion)
    }

    /// What follows the volumes where a few of them hold much of the match, or nothing.
    private static func concentration(_ dispersion: CorpusDispersion) -> String {
        guard dispersion.showsConcentration else { return "" }
        return " " + String(localized: "analytics.dispersion.concentration",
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
    ///   - inSet: Whether the scope is a set of documents, and not all those of some volumes.
    /// - Returns: The caption.
    static func shareCaption(byDecade: Bool, scoped: Bool, inSet: Bool = false) -> String {
        if inSet {
            return byDecade
                ? String(localized: "analytics.normalize.caption.decade.set",
                         defaultValue: "The chart divides each decade’s matches by all of that decade’s documents in this scope.")
                : String(localized: "analytics.normalize.caption.set",
                         defaultValue: "The chart divides each year’s matches by all of that year’s documents in this scope.")
        }
        return switch (byDecade, scoped) {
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
