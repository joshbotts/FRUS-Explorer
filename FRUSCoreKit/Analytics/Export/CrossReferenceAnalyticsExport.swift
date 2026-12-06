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

// MARK: - CrossReferenceAnalyticsExport

/// The methods statement Cross-Reference Analytics stamps on each chart's export, and the caveats two of its charts
/// add: the heat matrix's selection and axes, and the landmarks' score.
///
/// The view passes each chart's title and axis label, which it names on screen, and what its screen holds: the
/// unresolvable references its index excluded, the scope, the volumes indexed and the year range.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1b): moved out of `CrossReferenceAnalyticsView` (`crossRefProvenance`,
///          `matrixCaveats` and the landmarks' score caveat) into FRUSCoreKit, public, so the export proofs call the
///          builder the view calls (the owner's answer 232); the excluded count is grouped in a locale a host passes,
///          the reader's own by default
///   1.1 — 2026-12-06 (row L118, the owner's answer 237): takes the device's volumes set against the catalog
///          (`AnalyticsProvenance.IndexedVolumes`) where it took their count, so the corpus caveat says the counts
///          cover the whole series on a device that has indexed every cataloged volume
///   1.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): passes what the device's volumes
///          cover of the series (`AnalyticsProvenance.IndexedVolumes.coverage`), so the corpus caveat claims the whole
///          series only with the day the app checked it online, and otherwise names the volumes this version offers
public enum CrossReferenceAnalyticsExport {

    /// The methods statement for a Cross-Reference Analytics export.
    ///
    /// Always discloses the unresolvable-reference exclusion: on screen that caption appears only when the count is
    /// non-zero, but "none were excluded" is itself a fact a reader needs.
    ///
    /// - Parameters:
    ///   - figureTitle: The chart's title.
    ///   - axisLabel: What the chart is ranked or grouped by.
    ///   - excludedCount: The cross-references excluded because they point to a document, page or volume not in the
    ///     corpus, over the scope and the year range.
    ///   - scopeLabel: The scope the counts are narrowed to, or `nil` for the whole index.
    ///   - indexedVolumes: The volumes indexed on the device, set against the series as the host last checked it:
    ///     the corpus caveat names their count, or says they cover the whole series as checked online, with the
    ///     reader's day of the check, or every volume this version offers when the host has not checked (row L118).
    ///   - yearRange: The year range set on screen.
    ///   - extra: Any further chart-specific caveats.
    ///   - locale: The locale that groups the excluded count; the reader's own unless a host passes one.
    /// - Returns: The provenance to stamp on the export.
    public static func provenance(figureTitle: String, axisLabel: String, excludedCount: Int, scopeLabel: String?,
                                  indexedVolumes: AnalyticsProvenance.IndexedVolumes, yearRange: ClosedRange<Int>,
                                  extra: [String] = [],
                                  locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        // #1374 review, round 1: the hedged "cross-reference(s) are" went through a `%lld`, so a
        // large count printed ungrouped; the verb agrees with the count, so each form is a sentence.
        let excluded = CountCopy.phrase(
            excludedCount,
            one: String(localized: "crossRefAnalytics.export.caveat.excluded.one",
                        defaultValue: "Unresolvable references: %@ cross-reference is excluded from this analysis — a reference in the printed volumes that points to a document, page, or volume not present in this corpus."),
            many: String(localized: "crossRefAnalytics.export.caveat.excluded.many",
                         defaultValue: "Unresolvable references: %@ cross-references are excluded from this analysis — references in the printed volumes that point to a document, page, or volume not present in this corpus."),
            locale: locale)
        let sameVolume = String(
            localized: "crossRefAnalytics.export.caveat.sameVolume",
            defaultValue: "Attribution: the document-level figures count same-volume references, including resolved page references, toward the document’s own volume. The volume heat matrix counts only citations between different volumes, so it leaves same-volume references out.")
        return AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scopeLabel,
            indexedVolumeCount: indexedVolumes.count,
            seriesCoverage: indexedVolumes.coverage,
            yearRange: yearRange,
            // Cross-reference dating is an inner join with `date_iso IS NOT NULL` — dated documents
            // only, no volume-start-year fallback. Same defaulted-to-true bug as the Person export:
            // these CSVs have been describing a fallback that never ran.
            appliesDocumentDating: false,
            valueMode: nil,
            extraCaveats: [excluded, sameVolume] + extra
        )
    }

    /// The caveats every heat-matrix export carries, CSV and figure alike.
    ///
    /// Shared rather than duplicated because the two artifacts represent the same selection differently — the CSV is
    /// an edge list that simply omits zero pairs, the figure draws the full grid and leaves them blank — and a reader
    /// holding both must not be told two different things. Only `csvPreambleLines` renders these today; the figure's
    /// caption strip is deliberately two lines and points at the CSV for the rest.
    ///
    /// - Parameter volumeLimit: How many volumes the matrix covers: those with the most references in and out.
    /// - Returns: The selection caveat, then the axes caveat.
    public static func matrixCaveats(volumeLimit: Int) -> [String] {
        [
            String(format: String(localized: "crossRefAnalytics.export.caveat.matrixLimit %lld",
                                  defaultValue: "Selection: the matrix covers the %lld volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank."),
                   Int64(volumeLimit)),
            String(localized: "crossRefAnalytics.export.caveat.matrixAxes",
                   defaultValue: "Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.")
        ]
    }

    /// The caveat the landmarks' export carries: what its PageRank score measures, and what it does not claim.
    public static var pageRankCaveat: String {
        String(localized: "crossRefAnalytics.export.caveat.pageRank",
               defaultValue: "Score: an offline PageRank over the resolved citation graph — a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.")
    }
}
