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

// MARK: - CorpusAnalyticsExport

/// The methods statement Corpus Analytics stamps on a chart's export, and the two rules the chart on screen shares
/// with it: whether a share of documents applies to the axis, and whether the chart is drawn as one.
///
/// The screen, the figure and the CSV read the same rules, so a chart cannot be drawn in one unit and exported as
/// another. The view passes what its screen holds: the committed terms, the axis, the mode in effect (a comparison's
/// own, or the reader's stored one), the unit its numbers count, and the answer `isNormalized` gave it for what is on
/// screen, the one property its chart and its table read too.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1b): moved out of `AnalyticsView` (`exportProvenance`, `exportFigureTitle`,
///          `chartHeadingTerms`, `normalizationApplies` and `isNormalized`) into FRUSCoreKit, public, so the export
///          proofs call the builder the view calls (the owner's answer 232)
///   1.1 — 2026-12-06 (row L118, the owner's answer 237): takes the device's volumes set against the catalog
///          (`AnalyticsProvenance.IndexedVolumes`) where it took their count, so the corpus caveat says the counts
///          cover the whole series on a device that has indexed every cataloged volume
///   1.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): passes what the device's volumes
///          cover of the series (`AnalyticsProvenance.IndexedVolumes.coverage`), so the corpus caveat claims the whole
///          series only with the day the app checked it online, and otherwise names the volumes this version offers
///   1.3 — 2026-12-08 (row Copy-5; D1): a figure on a date axis prints a short plate (`plate(...)`) in place of the
///          method block, which the CSV keeps; `provenance` takes whether the Fit line is shown, and the locale and
///          time zone the plate writes in
///   1.4 — 2026-12-21 (row L169, the owner's answer 738): a figure's plate sets the commas of its terms inside their
///          quotation marks, and its scope line gives a name that ends in a period no second one
///   1.5 — 2026-12-22 (row L172, the owner's answer 836): under Occurrences the statement leaves out what a share is,
///          since the table has none
///   1.6 — 2026-12-23 (row L176, the owner's answer 836): the terms in a heading stand in curly marks and join as a list,
///          “Berlin” and “Moscow”, where they stood in straight ones with commas; and ``figureTitle(terms:axis:locale:)``
///          is the heading over the chart as well, so a file's title ends "by Year" as the screen's does. A chart by
///          decade whose years cut one says that it counts whole decades (`decadesAreCut`)
///   1.7 — 2026-12-30 (row L194, the owner's answer 1023): a chart of one of the reader's sets, or of the documents a search
///          looked in, names it in its scope, its corpus line and its figure (``CountedSet``), and says that a share is of
///          the scope's documents
public enum CorpusAnalyticsExport {

    /// Whether the share-of-documents mode applies to `axis`: the date-based By Year and By Decade axes, which have a
    /// per-period corpus denominator.
    ///
    /// The categorical and sub-year axes (month, day, subseries, volume) have no meaningful per-period corpus total, so
    /// the toggle is hidden and ignored for them (CA-4 is scoped to Year and Decade).
    ///
    /// - Parameter axis: The chart's axis.
    /// - Returns: Whether a share of documents can be plotted on it.
    public static func normalizationApplies(to axis: AnalyticsChartAxis) -> Bool {
        axis == .byYear || axis == .byDecade
    }

    /// Whether the chart is drawn as a share of documents: the mode in effect is a share, the axis supports it, the
    /// numbers count documents, **and** a chart is what is on screen.
    ///
    /// `showsChart` is load-bearing. The table renders raw counts unconditionally, while the toolbar picker was
    /// merely disabled, so a greyed-out "% of documents" sat above a column of raw counts, and the export stamped the
    /// CSV "% of documents" while its table wrote those same raw counts. The screen, the statement and the table read
    /// this one rule, which fixes all three together. The mode on screen is the one drawn, not the control's stored
    /// value (#1583): a comparison begun from the table is a chart, and is drawn in its default, % of documents.
    ///
    /// `unit == .documents` is load-bearing too, not defensive. A share divides by the period's DOCUMENT total and
    /// every consumer calls the result a percentage; occurrences divided by documents is a rate that runs freely past
    /// 100% and is not a share of anything. So the combination is made unreachable here rather than clamped or
    /// relabelled later, and the Measure picker is what the researcher reaches for, so occurrences win and the share
    /// mode yields.
    ///
    /// - Parameters:
    ///   - axis: The chart's axis.
    ///   - showsChart: Whether the chart, rather than the table, is on screen.
    ///   - unit: What the numbers count.
    ///   - mode: The mode in effect: a comparison's own, or the reader's stored mode for one term.
    /// - Returns: Whether the plotted values are shares of documents.
    public static func isNormalized(axis: AnalyticsChartAxis, showsChart: Bool, unit: AnalyticsValueUnit,
                                    mode: AnalyticsNormalizationMode) -> Bool {
        normalizationApplies(to: axis) && showsChart && unit == .documents && mode == .percentOfDocuments
    }

    /// A heading's terms: “Berlin” for one, “Berlin” and “Moscow” for a comparison, and “Berlin,” “Moscow,” and
    /// “Warsaw” for three, each comma inside its marks (answer 738). A term that is one phrase is quoted once, without
    /// its own marks (`PinnedResultBase.quotable(_:)`, #1761).
    ///
    /// - Parameters:
    ///   - terms: The committed terms, in the order of their chips.
    ///   - locale: The locale that joins them.
    /// - Returns: The terms, quoted and joined.
    public static func headingTerms(_ terms: [String], locale: Locale = .autoupdatingCurrent) -> String {
        SemanticMapPlateScope.quotedList(terms.map { "“\(PinnedResultBase.quotable($0))”" }, locale: locale)
    }

    /// The heading over the chart, and the title of the figure and the table it saves: the terms and the grouping.
    ///
    /// One function since row L176: each section wrote its own heading, and the file took the grouping's name from its
    /// menu, so a chart headed "by Year" was saved as "By Year".
    ///
    /// - Parameters:
    ///   - terms: The committed terms.
    ///   - axis: The chart's axis.
    ///   - locale: The locale that joins the terms.
    /// - Returns: The heading: “Berlin” — by Year.
    public static func figureTitle(terms: [String], axis: AnalyticsChartAxis,
                                   locale: Locale = .autoupdatingCurrent) -> String {
        let format: String = switch axis {
        case .byYear: String(localized: "analytics.chart.year.heading %@", defaultValue: "%@ — by Year")
        case .byDecade: String(localized: "analytics.chart.decade.heading %@", defaultValue: "%@ — by Decade")
        case .byMonth: String(localized: "analytics.chart.month.heading %@", defaultValue: "%@ — by Month")
        case .byDay: String(localized: "analytics.chart.day.heading %@", defaultValue: "%@ — by Day")
        case .bySubseries: String(localized: "analytics.chart.subseries.heading %@", defaultValue: "%@ — by Subseries")
        case .byVolume: String(localized: "analytics.chart.volume.heading %@", defaultValue: "%@ — by Volume")
        }
        return String(format: format, headingTerms(terms, locale: locale))
    }

    /// The methods statement stamped onto a chart's export: what was counted, over which corpus, with which value
    /// mode, and the caveats the view shows on screen only conditionally.
    ///
    /// - Parameters:
    ///   - terms: The committed terms.
    ///   - axis: The chart's axis.
    ///   - scopeLabel: The volumes the counts are narrowed to, or `nil` for the whole index, or for a set.
    ///   - set: The set of documents that the counts are narrowed to, or `nil`. The corpus caveat is then the set's.
    ///   - indexedVolumes: The volumes indexed on the device, set against the series as the host last checked it:
    ///     the corpus caveat names their count, or says they cover the whole series as checked online, with the
    ///     reader's day of the check, or every volume this version offers when the host has not checked (row L118).
    ///   - yearRange: The year range set on screen. A categorical axis ignores it, and the statement says so.
    ///   - isNormalized: Whether the values are shares of documents: what `isNormalized(axis:showsChart:unit:mode:)`
    ///     answered for the screen, as the view's chart and table read it.
    ///   - normalizationMode: The mode in effect: a comparison's own, or the reader's stored mode for one term.
    ///   - unit: What the numbers count: the EFFECTIVE unit, not the preference. A figure exported from an axis that
    ///     cannot serve occurrences contains document counts, whatever the picker still says.
    ///   - showsFitLine: Whether a single term's bars carry the gray curve through their tops (the screen's Curve),
    ///     which the short plate then explains. The screen opens with it on.
    ///   - decadesAreCut: Whether the reader chose years that start or end partway through a decade
    ///     (`WholeDecades.areCut(by:)`). A chart by decade counts all ten years of each, and the statement then says so.
    ///     Any other axis ignores it.
    ///   - locale: The locale the short plate writes its counts and the day of the online check in.
    ///   - timeZone: The reader's time zone, in which the short plate names the day of the online check.
    /// - Returns: The statement, with a short plate on the date axes, which draw a figure (row Copy-5).
    public static func provenance(terms: [String], axis: AnalyticsChartAxis, scopeLabel: String?,
                                  set: CountedSet? = nil,
                                  indexedVolumes: AnalyticsProvenance.IndexedVolumes, yearRange: ClosedRange<Int>,
                                  isNormalized: Bool,
                                  normalizationMode: AnalyticsNormalizationMode,
                                  unit: AnalyticsValueUnit,
                                  showsFitLine: Bool = true,
                                  decadesAreCut: Bool = false,
                                  locale: Locale = .autoupdatingCurrent,
                                  timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        let cut = decadesAreCut && axis == .byDecade ? yearRange : nil
        var statement = AnalyticsProvenance(
            figureTitle: figureTitle(terms: terms, axis: axis, locale: locale),
            terms: terms,
            axisLabel: axis.pickerLabel,
            scopeLabel: set?.factsName ?? scopeLabel,
            indexedVolumeCount: indexedVolumes.count,
            seriesCoverage: indexedVolumes.coverage,
            // The categorical breakdowns ignore the range entirely — say so rather than implying it applied.
            yearRange: axis.isCategorical ? nil : yearRange,
            // `isNormalized`, not `normalizationApplies && mode`: exporting from the table writes raw counts, and
            // this line is the methods block that claims what they are. The two must read the same property or the
            // CSV documents a normalisation it does not contain.
            valueMode: normalizationApplies(to: axis)
                ? (isNormalized ? normalizationMode.pickerLabel : AnalyticsNormalizationMode.raw.pickerLabel)
                : nil,
            countingUnit: unit.axisLabel,
            corpusStatement: set?.corpusStatement(indexedVolumeCount: indexedVolumes.count, locale: locale),
            // Row Copy-5 (D1): the short plate a figure prints in place of the method, which the CSV keeps.
            plate: plate(terms: terms, axis: axis, scopeLabel: scopeLabel, set: set, indexedVolumes: indexedVolumes,
                         isNormalized: isNormalized, showsFitLine: showsFitLine, unit: unit, cutYears: cut,
                         locale: locale, timeZone: timeZone),
            // The table gives no share of occurrences, so the statement explains none (row L172).
            explainsShares: unit == .documents
        )
        statement.wholeDecades = cut.map(WholeDecades.covering)
        if let set {
            statement.scopeStatement = set.scopeStatement
            // Of the set's documents, and not of all those in the volumes they are in.
            statement.valuesStatement = statement.valueMode.map {
                String(format: String(localized: "analytics.export.caveat.values.set %@",
                                      defaultValue: "Values: %@. A share is the period’s matching documents divided by all of its documents in this scope, so a term does not seem to rise only because there are more documents."), $0)
            }
        }
        return statement
    }

    /// The short plate under a chart's figure (row Copy-5; D1, written to the guide), or `nil` on the categorical
    /// axes, which draw no figure (`AnalyticsView.canExportFigure`).
    ///
    /// The first paragraph says what the figure counts and in which volumes, that a term counts in every form search
    /// matches, and how to read the marks the view draws: a single term's bars, colored by the volumes its documents
    /// come from, with the gray curve through their tops when it is shown; a comparison's line for each term; a single
    /// term's one line by month or day. The second says how a document is dated, which is how the editors placed it on
    /// the axis. A scope adds what it counts of the scope. By decade, a figure whose years cut a decade (`cutYears`) says
    /// after the height of its marks that it counts whole decades.
    ///
    /// The volumes are named as ``AnalyticsProvenance/corpusCaveat(for:)`` names them
    /// (``AnalyticsProvenance/plateVolumes(_:locale:timeZone:)``).
    static func plate(terms: [String], axis: AnalyticsChartAxis, scopeLabel: String?, set: CountedSet? = nil,
                      indexedVolumes: AnalyticsProvenance.IndexedVolumes, isNormalized: Bool, showsFitLine: Bool,
                      unit: AnalyticsValueUnit, cutYears: ClosedRange<Int>? = nil, locale: Locale,
                      timeZone: TimeZone) -> AnalyticsProvenance.Plate? {
        let period: String
        switch axis {
        case .byYear: period = String(localized: "analytics.plate.corpus.period.year", defaultValue: "year")
        case .byDecade: period = String(localized: "analytics.plate.corpus.period.decade", defaultValue: "decade")
        case .byMonth: period = String(localized: "analytics.plate.corpus.period.month", defaultValue: "month")
        case .byDay: period = String(localized: "analytics.plate.corpus.period.day", defaultValue: "day")
        case .bySubseries, .byVolume: return nil
        }
        let volumes = AnalyticsProvenance.plateVolumes(indexedVolumes, locale: locale, timeZone: timeZone)
        let comparing = terms.count > 1
        // A comma goes inside a term's quotation marks, in the list and after it (the owner's answer 738).
        let named = headingTerms(terms, locale: locale)
        let counts: String = switch (unit, comparing) {
        case (.occurrences, false):
            String(format: String(localized: "analytics.plate.corpus.counts.occurrences %@ %@",
                                  defaultValue: "The figure counts each time %1$@ occurs %2$@."), named, volumes)
        case (.occurrences, true):
            SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "analytics.plate.corpus.counts.occurrences.each %@ %@",
                defaultValue: "For each of %1$@, the figure counts each time it occurs %2$@."), named, volumes))
        case (.documents, false):
            String(format: String(localized: "analytics.plate.corpus.counts.documents %@ %@",
                                  defaultValue: "The figure counts the documents that contain %1$@ %2$@."), named, volumes)
        case (.documents, true):
            SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "analytics.plate.corpus.counts.documents.each %@ %@",
                defaultValue: "For each of %1$@, the figure counts the documents that contain it %2$@."), named, volumes))
        }
        let forms = String(localized: "analytics.plate.corpus.forms",
                           defaultValue: "A term counts in every form FRUS Explorer’s search matches, such as a plural.")
        let share = isNormalized && normalizationApplies(to: axis)
        let whole = cutYears.map { [AnalyticsProvenance.plateWholeDecades($0)] } ?? []
        var reading: [String]
        var coloring: String?
        if comparing {
            let height: String = if share {
                String(format: String(localized: "analytics.plate.corpus.line.share %@",
                                      defaultValue: "A line’s height is the share of each %@’s documents that contain its term."),
                       period)
            } else if unit == .occurrences {
                String(format: String(localized: "analytics.plate.corpus.line.occurrences %@",
                                      defaultValue: "A line’s height is the number of times its term occurs in each %@’s documents."),
                       period)
            } else {
                String(format: String(localized: "analytics.plate.corpus.line.documents %@",
                                      defaultValue: "A line’s height is the number of each %@’s documents that contain its term."),
                       period)
            }
            reading = [String(localized: "analytics.plate.corpus.lines",
                              defaultValue: "Each term has its own line, colored as the legend shows."), height] + whole
            coloring = String(localized: "analytics.plate.corpus.coloring.term", defaultValue: "Colored by term")
        } else if axis == .byYear || axis == .byDecade {
            let height: String = if share {
                String(format: String(localized: "analytics.plate.corpus.bar.share %@",
                                      defaultValue: "Each bar’s height is the share of its %@’s documents that contain the term."),
                       period)
            } else if unit == .occurrences {
                String(format: String(localized: "analytics.plate.corpus.bar.occurrences %@",
                                      defaultValue: "Each bar’s height is the number of times the term occurs in its %@’s documents."),
                       period)
            } else {
                String(format: String(localized: "analytics.plate.corpus.bar.documents %@",
                                      defaultValue: "Each bar’s height is the number of those documents dated in its %@."),
                       period)
            }
            reading = [height] + whole
                + [String(localized: "analytics.plate.corpus.bar.colors",
                          defaultValue: "Its colors show the volumes those documents come from, as the legend names them.")]
            if showsFitLine {
                reading.append(String(localized: "analytics.plate.corpus.bar.curve",
                                      defaultValue: "A gray curve joins the bars’ tops."))
            }
            coloring = String(localized: "analytics.plate.corpus.coloring.volume", defaultValue: "Colored by volume")
        } else {
            reading = [unit == .occurrences
                ? String(format: String(localized: "analytics.plate.corpus.line.one.occurrences %@",
                                        defaultValue: "The line’s height is the number of times the term occurs in each %@’s documents."),
                         period)
                : String(format: String(localized: "analytics.plate.corpus.line.one.documents %@",
                                        defaultValue: "The line’s height is the number of those documents dated in each %@."),
                         period)]
        }
        let dated = String(localized: "analytics.plate.corpus.dated",
                           defaultValue: "Each document sits at the date its editors gave it, or at the first day of a range.")
        let undated = axis == .byYear || axis == .byDecade
            ? String(localized: "analytics.plate.corpus.undated.volume",
                     defaultValue: "A document with no date counts in the first year its volume covers.")
            : String(localized: "analytics.plate.corpus.undated.left", defaultValue: "A document with no date is left out.")
        let scope = set.map { [$0.plateSentence(locale: locale)] } ?? scopeLabel.flatMap { $0.isEmpty ? nil : $0 }.map {
            // A name that ends in a period takes no second one (the owner's answer 738).
            [SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "analytics.plate.corpus.scope %@",
                defaultValue: "This figure only counts the documents in “%@”."), $0))]
        } ?? []
        return AnalyticsProvenance.Plate(paragraphs: [([counts, forms] + reading).joined(separator: " "),
                                                      [dated, undated].joined(separator: " ")],
                                         scope: scope, coloring: coloring)
    }
}
