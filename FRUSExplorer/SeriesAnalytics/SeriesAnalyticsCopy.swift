// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SeriesAnalyticsCopy

/// The sentences of About the Series' four pages that hold a count or a scope's name, or that two pages share, kept off the
/// views so that a test reads them (row L176, the owner's answer 839).
///
/// The words a saved figure or table prints are the kit's (`SeriesAnalyticsExport`).
///
/// Version history:
///   1.0 — 2026-12-23: row L176
enum SeriesAnalyticsCopy {

    // MARK: - A scope

    /// What the foot of the pages on production and on regions says of a scope. A scope can be a subseries, a subject, or a
    /// volume scope of the reader's own, and it called each of them a subseries.
    ///
    /// - Parameter name: The scope's name (`SeriesScope.label`).
    /// - Returns: The sentences.
    static func scopeLine(_ name: String) -> String {
        SemanticMapPlateScope.insideQuotes(String(
            format: String(localized: "series.caveats.scope %@",
                           defaultValue: "These charts count only the volumes in your scope, “%@”. To see the rest, choose Whole series above."),
            name))
    }

    /// The same on the page about administrations, which has a line fewer in a scope.
    ///
    /// - Parameter name: The scope's name.
    /// - Returns: The sentences.
    static func administrationsScopeLine(_ name: String) -> String {
        SemanticMapPlateScope.insideQuotes(String(
            format: String(localized: "series.admin.caveats.scope %@",
                           defaultValue: "These charts count only the volumes in your scope, “%@”. An administration’s coverage span isn’t shown, because the app has it only for the whole series. To see the rest, choose Whole series above."),
            name))
    }

    /// What stands in place of a president's volumes where the scope has no document of that term dated to one day, in the
    /// owner's words (answer 861). It said "No volumes attributed."
    ///
    /// The page leaves out documents dated to a span until the switch above the list is on. So under 1952–54 Kennedy has a
    /// bar and no volume: 12 documents of his term, all in the volume on Guatemala. Nothing else can empty the list, since a
    /// president with no document at all in the scope has no bar to choose.
    ///
    /// Markdown: the switch's name is bold.
    static var noVolumeToList: String {
        String(localized: "series.admin.volumes.empty",
               defaultValue: "In this scope, this administration’s documents are all dated to a span of days. To list their volumes, turn on **Include documents dated to a span**.")
    }

    // MARK: - How the series grew

    /// The caption under the running total. It said that "the digitized corpus" had grown, over a chart that counts volumes by
    /// the year each was printed; and in a scope, that the corpus had grown to the scope's count.
    ///
    /// - Parameters:
    ///   - volumes: The volumes the chart counts.
    ///   - isScoped: Whether they are a scope's.
    ///   - locale: The locale the count is grouped in, the reader's own by default.
    /// - Returns: The caption.
    static func cumulativeCaption(_ volumes: Int, isScoped: Bool, locale: Locale = .autoupdatingCurrent) -> String {
        isScoped
            ? CountCopy.phrase(volumes,
                               one: String(localized: "series.chart.cumulative.caption.scoped.one",
                                           defaultValue: "The %@ volume in this scope, counted from the year it was printed."),
                               many: String(localized: "series.chart.cumulative.caption.scoped.many",
                                            defaultValue: "The %@ volumes in this scope, each counted from the year it was printed."),
                               locale: locale)
            : CountCopy.phrase(volumes,
                               one: String(localized: "series.chart.cumulative.caption.v2.one",
                                           defaultValue: "The series has grown to the %@ volume in the app’s catalog. It is counted from the year it was printed."),
                               many: String(localized: "series.chart.cumulative.caption.v2.many",
                                            defaultValue: "The series has grown to the %@ volumes in the app’s catalog. Each is counted from the year it was printed."),
                               locale: locale)
    }

    // MARK: - An administration's documents

    /// An administration's documents with those dated to a span counted: "10,376 (9,431 dated to one day, and 945 to a span)".
    /// It called the second "editorial notes", which a quarter of them aren't.
    ///
    /// - Parameters:
    ///   - total: Its documents.
    ///   - oneDay: Those dated to one day.
    ///   - span: Those dated to a span.
    ///   - locale: The locale the counts are grouped in, the reader's own by default.
    /// - Returns: The counts.
    static func documents(_ total: Int, oneDay: Int, span: Int, locale: Locale = .autoupdatingCurrent) -> String {
        func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }
        return String(format: String(localized: "series.admin.docs.dayAndSpan %@ %@ %@",
                                     defaultValue: "%1$@ (%2$@ dated to one day, and %3$@ to a span)"),
                      number(total), number(oneDay), number(span))
    }

    // MARK: - A page with no data

    /// A page of About the Series, for what it says where the bundled file behind it can't be read.
    enum Page: CaseIterable {
        /// How the series is produced.
        case production
        /// Where in the world it looks.
        case geography
        /// Where its documents come from.
        case sourceNotes
        /// Which administrations it covers.
        case administrations
    }

    /// The title over a page whose data can't be read.
    static func noDataTitle(_ page: Page) -> String {
        switch page {
        case .production: String(localized: "series.empty.title", defaultValue: "No Data on Volumes")
        case .geography: String(localized: "series.geography.empty.title", defaultValue: "No Data on Regions")
        case .sourceNotes: String(localized: "series.provenance.empty.title", defaultValue: "No Data on Source Notes")
        case .administrations: String(localized: "series.admin.empty.title", defaultValue: "No Data on Administrations")
        }
    }

    /// What to do about it, in the words the owner approved for Archival Analytics (answer 834), with each page's own subject.
    /// The four said that a bundled index, taxonomy or manifest was "unavailable in this context".
    static func noData(_ page: Page) -> String {
        switch page {
        case .production:
            String(localized: "series.empty.message",
                   defaultValue: "The app couldn’t read its data on volumes. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.")
        case .geography:
            String(localized: "series.geography.empty.message",
                   defaultValue: "The app couldn’t read its data on the places volumes cover. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.")
        case .sourceNotes:
            String(localized: "series.provenance.empty.message",
                   defaultValue: "The app couldn’t read its data on source notes. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.")
        case .administrations:
            String(localized: "series.admin.empty.message",
                   defaultValue: "The app couldn’t read its data on administrations. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.")
        }
    }
}

// MARK: - TopCollectionsCopy

/// The sentences under the list of collections on the page about source notes (row L176, the owner's answer 839).
///
/// Version history:
///   1.0 — 2026-12-23: row L176, from `TopCollectionsCard`
enum TopCollectionsCopy {

    /// Which volumes the list is of: those a scope leaves, in the eras the years above meet.
    struct Volumes: Equatable {
        /// How many of them there are.
        let count: Int
        /// The eras, or empty for all of them. The page's years pick those they overlap, so they always adjoin.
        let eras: [ArchivalEraBand]
        /// Whether a scope is chosen.
        let isScoped: Bool

        /// Whether they are the whole series.
        var isWholeSeries: Bool { eras.isEmpty && !isScoped }

        /// The eras' years, from the first one's to the last one's: "1948–1960", "1948–1968", "1960 or earlier".
        var years: String? {
            guard let first = eras.first, let last = eras.last else { return nil }
            guard eras.count > 1 else { return first.inSentence }
            return first.index == 0
                ? String(format: String(localized: "archival.plate.ranking.era.first %@", defaultValue: "%@ or earlier"),
                         String(last.endYear))
                : "\(first.startYear)–\(last.endYear)"
        }
    }

    /// How many collections the list has, of how many, and what share of the source notes they account for.
    ///
    /// "The list shows 12 of the 753 collections that the volumes for 1948–1960 draw on. Together they account for 30% of
    /// those volumes’ source notes." It read "Showing 12 of 753 collections reached across 1948–1960", and in a scope, "across
    /// the whole series".
    ///
    /// - Parameters:
    ///   - ranking: The list.
    ///   - share: The listed collections' share of the source notes, or `nil` where the list counts volumes, which leaves the
    ///     second sentence out.
    ///   - volumes: The volumes the list is of.
    ///   - locale: The locale the counts are written in, the reader's own by default.
    /// - Returns: The sentences.
    static func howMany(_ ranking: ArchivalRanking, share: Double?, of volumes: Volumes,
                        locale: Locale = .autoupdatingCurrent) -> String {
        func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }
        let (shown, all) = (ranking.rows.count, ranking.unitsReached)
        let list = if shown < all {
            String(format: String(localized: "series.provenance.topCollections.list.some %@ %@ %@",
                                  defaultValue: "The list shows %1$@ of the %2$@ collections that %3$@."),
                   number(shown), number(all), drawing(volumes))
        } else {
            CountCopy.phrase(all,
                             one: String(localized: "series.provenance.topCollections.list.one",
                                         defaultValue: "The list shows the %1$@ collection that %2$@."),
                             many: String(localized: "series.provenance.topCollections.list.all",
                                          defaultValue: "The list shows all %1$@ collections that %2$@."),
                             then: [drawing(volumes)], locale: locale)
        }
        guard let share else { return list }
        let whose = volumes.isWholeSeries
            ? String(localized: "series.provenance.topCollections.whose.series", defaultValue: "its source notes")
            : volumes.count == 1
            ? String(localized: "series.provenance.topCollections.whose.volume", defaultValue: "that volume’s source notes")
            : String(localized: "series.provenance.topCollections.whose.volumes", defaultValue: "those volumes’ source notes")
        let format = shown == 1
            ? String(localized: "series.provenance.topCollections.share.one %@ %@",
                     defaultValue: "It accounts for %1$@ of %2$@.")
            : String(localized: "series.provenance.topCollections.share.many %@ %@",
                     defaultValue: "Together they account for %1$@ of %2$@.")
        return list + " " + String(format: format, ArchivalCounts.shareText(share, locale: locale), whose)
    }

    /// Whose collections they are, with the verb: "the volumes for 1948–1960 draw on", "the whole series draws on".
    private static func drawing(_ volumes: Volumes) -> String {
        let single = volumes.count == 1
        guard let years = volumes.years else {
            guard volumes.isScoped else {
                return String(localized: "series.provenance.topCollections.of.series", defaultValue: "the whole series draws on")
            }
            return single
                ? String(localized: "series.provenance.topCollections.of.scope.one", defaultValue: "the volume in this scope draws on")
                : String(localized: "series.provenance.topCollections.of.scope.many", defaultValue: "the volumes in this scope draw on")
        }
        let format = switch (volumes.isScoped, single) {
        case (false, false): String(localized: "series.provenance.topCollections.of.eras.many %@",
                                    defaultValue: "the volumes for %@ draw on")
        case (false, true): String(localized: "series.provenance.topCollections.of.eras.one %@",
                                   defaultValue: "the volume for %@ draws on")
        case (true, false): String(localized: "series.provenance.topCollections.of.scopeEras.many %@",
                                   defaultValue: "this scope’s volumes for %@ draw on")
        case (true, true): String(localized: "series.provenance.topCollections.of.scopeEras.one %@",
                                  defaultValue: "this scope’s volume for %@ draws on")
        }
        return String(format: format, years)
    }

    /// The Central Files cited without years, which the list leaves out, against the largest collection it has: the
    /// sentence Archival Analytics prints, and where to see both (`nil` where they have no document here).
    ///
    /// The two numbers stand side by side because the list's own reader has no control that shows the bar, and because the
    /// one is not always the larger: 47 against 7,052 in 1969–1976.
    ///
    /// - Parameters:
    ///   - ranking: The list.
    ///   - weight: What it counts.
    ///   - locale: The locale the counts are written in, the reader's own by default.
    /// - Returns: The sentences.
    static func centralFiles(_ ranking: ArchivalRanking, weight: ArchivalWeight,
                             locale: Locale = .autoupdatingCurrent) -> String? {
        guard let hidden = ranking.hiddenUmbrellaValue, let largest = ranking.rows.first?.value else { return nil }
        return ArchivalCounts.umbrellaLeftOut(hidden, weight: weight, flattensScale: false, locale: locale) + " "
            + String(format: String(localized: "series.provenance.topCollections.umbrella.v3 %@",
                                    defaultValue: "The largest collection here has %@. To see both, open Archival Analytics."),
                     largest.formatted(.number.locale(locale)))
    }

    /// How the list counts, and where it parts from the charts above it.
    static var method: String {
        String(localized: "series.provenance.topCollections.method.v5",
               defaultValue: "The colors show who holds the records, not the eleven kinds of source note above, and the Categories menu doesn’t change this list. The list counts whole eras, so years that end partway through an era still count all of it. The first era takes in the volumes for years before 1900, which the charts above leave out.")
    }
}
