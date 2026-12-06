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

    /// The chart heading's quoted terms: `"term"` for one, `"a", "b"` for a comparison. A term that is one phrase is
    /// quoted once, without its own marks (`PinnedResultBase.quotable(_:)`, #1761).
    ///
    /// - Parameter terms: The committed terms, in the order of their chips.
    /// - Returns: The terms, quoted and joined.
    public static func headingTerms(_ terms: [String]) -> String {
        terms.map { "\"\(PinnedResultBase.quotable($0))\"" }.joined(separator: ", ")
    }

    /// The export's figure title: the quoted terms and the grouping, as the heading above the chart reads.
    ///
    /// - Parameters:
    ///   - terms: The committed terms.
    ///   - axis: The chart's axis.
    /// - Returns: The title.
    public static func figureTitle(terms: [String], axis: AnalyticsChartAxis) -> String {
        "\(headingTerms(terms)) — \(axis.pickerLabel)"
    }

    /// The methods statement stamped onto a chart's export: what was counted, over which corpus, with which value
    /// mode, and the caveats the view shows on screen only conditionally.
    ///
    /// - Parameters:
    ///   - terms: The committed terms.
    ///   - axis: The chart's axis.
    ///   - scopeLabel: The scope the counts are narrowed to, or `nil` for the whole index.
    ///   - indexedVolumes: The volumes indexed on the device, set against the series as the host last checked it:
    ///     the corpus caveat names their count, or says they cover the whole series as checked online, with the
    ///     reader's day of the check, or every volume this version offers when the host has not checked (row L118).
    ///   - yearRange: The year range set on screen. A categorical axis ignores it, and the statement says so.
    ///   - isNormalized: Whether the values are shares of documents: what `isNormalized(axis:showsChart:unit:mode:)`
    ///     answered for the screen, as the view's chart and table read it.
    ///   - normalizationMode: The mode in effect: a comparison's own, or the reader's stored mode for one term.
    ///   - unit: What the numbers count: the EFFECTIVE unit, not the preference. A figure exported from an axis that
    ///     cannot serve occurrences contains document counts, whatever the picker still says.
    /// - Returns: The statement.
    public static func provenance(terms: [String], axis: AnalyticsChartAxis, scopeLabel: String?,
                                  indexedVolumes: AnalyticsProvenance.IndexedVolumes, yearRange: ClosedRange<Int>,
                                  isNormalized: Bool,
                                  normalizationMode: AnalyticsNormalizationMode,
                                  unit: AnalyticsValueUnit) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: figureTitle(terms: terms, axis: axis),
            terms: terms,
            axisLabel: axis.pickerLabel,
            scopeLabel: scopeLabel,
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
            countingUnit: unit.axisLabel
        )
    }
}
