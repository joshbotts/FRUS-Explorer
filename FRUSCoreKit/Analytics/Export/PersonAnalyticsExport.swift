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

// MARK: - PersonAnalyticsExport

/// The methods statement Person Analytics stamps on each chart's export, and the caveat a decade-grained share
/// trajectory adds.
///
/// The view passes each chart's title, the period grain and value mode it shows, and what its screen holds: the scope,
/// the volumes indexed and the year range.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1b): moved out of `PersonAnalyticsView` (`personProvenance` and
///          `decadeShareCaveat`) into FRUSCoreKit, public, so the export proofs call the builder the view calls (the
///          owner's answer 232)
///   1.1 — 2026-12-06 (row L118, the owner's answer 237): takes the device's volumes set against the catalog
///          (`AnalyticsProvenance.IndexedVolumes`) where it took their count, so the corpus caveat says the counts
///          cover the whole series on a device that has indexed every cataloged volume
///   1.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): passes what the device's volumes
///          cover of the series (`AnalyticsProvenance.IndexedVolumes.coverage`), so the corpus caveat claims the whole
///          series only with the day the app checked it online, and otherwise names the volumes this version offers
public enum PersonAnalyticsExport {

    /// The methods statement for a Person Analytics export.
    ///
    /// Carries the caveat that distinguishes this view from Corpus Analytics: person mentions are counted over **dated
    /// documents only**, with no volume-start-year fallback, so a Person figure and a Corpus figure are drawn from
    /// different document populations and their absolute counts are not directly comparable.
    ///
    /// - Parameters:
    ///   - figureTitle: The chart's title.
    ///   - periodGrain: The period grain shown (`Year` or `Decade`), or `nil` for the ranking.
    ///   - valueMode: The value mode, or `nil` where normalization does not apply.
    ///   - scopeLabel: The scope the counts are narrowed to, or `nil` for the whole index.
    ///   - indexedVolumes: The volumes indexed on the device, set against the series as the host last checked it:
    ///     the corpus caveat names their count, or says they cover the whole series as checked online, with the
    ///     reader's day of the check, or every volume this version offers when the host has not checked (row L118).
    ///   - yearRange: The year range set on screen.
    ///   - extra: Any further chart-specific caveats.
    /// - Returns: The provenance to stamp on the export.
    public static func provenance(figureTitle: String, periodGrain: String?, valueMode: String?, scopeLabel: String?,
                                  indexedVolumes: AnalyticsProvenance.IndexedVolumes, yearRange: ClosedRange<Int>,
                                  extra: [String] = []) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: periodGrain ?? String(localized: "personAnalytics.export.axis.ranking",
                                             defaultValue: "Ranked by mentions"),
            scopeLabel: scopeLabel,
            indexedVolumeCount: indexedVolumes.count,
            seriesCoverage: indexedVolumes.coverage,
            yearRange: yearRange,
            // Person mentions are counted over DATED documents only — no volume-start-year fallback.
            // `appliesDocumentDating` defaults to `true`, so every Person export has been carrying
            // `AnalyticsProvenance.datingCaveat`, which describes that fallback as applying here. The
            // very next caveat below then says it does not. A methods block that contradicts itself
            // one line later is worse than one that says nothing.
            appliesDocumentDating: false,
            valueMode: valueMode,
            extraCaveats: [
                String(localized: "personAnalytics.export.caveat.dated",
                       defaultValue: "Population: person mentions are counted in dated documents only. The Corpus Analytics charts fall back to the volume’s start year for undated documents; these charts do not. Counts from the two views are therefore not directly comparable."),
                String(localized: "personAnalytics.export.caveat.identity",
                       defaultValue: "Identity: mentions are grouped by the app’s person authority, so spelling variants and name forms for one individual merge into a single identity. The person id column is that grouped identity."),
            ] + extra,
            // PV-1: a person is a `person_rollup` cluster, consolidated through the Office of the Historian's people
            // register (`person-authority-index.json`) — the join is the app's, as PV-5 badges it on screen.
            sources: [.frusText, .ohPeopleRegister]
        )
    }

    /// The caveat a decade-grained **share** trajectory needs, and only that combination.
    ///
    /// A decade's plotted share is the mean of the yearly shares **for the years this person was mentioned in**. A year
    /// with no mentions produces no point at all (the store's query groups by year and emits no zero row), so it is
    /// dropped from the average rather than entered as a zero — while the file's `Dated documents in period` column
    /// sums every year of the decade. The gap is not a rounding difference: someone mentioned in one year of a decade
    /// plots that single year's share for the whole decade, which against even denominators is ten times the decade's
    /// own share. A reader dividing this file's columns must be told exactly that.
    ///
    /// - Parameters:
    ///   - byDecade: Whether the trajectories are drawn by decade.
    ///   - isNormalized: Whether they are drawn as a share of documents.
    /// - Returns: The caveat, or nothing for any other combination.
    public static func decadeShareCaveat(byDecade: Bool, isNormalized: Bool) -> [String] {
        guard byDecade, isNormalized else { return [] }
        return [String(localized: "personAnalytics.export.caveat.decadeShare",
                       defaultValue: "Decade shares: the share plotted for a decade is the average of the yearly shares for the years this person was tagged. Years with no tags are dropped from that average rather than counted as zero. The “Dated documents in period” column, by contrast, sums every year of the decade. So dividing this file’s columns gives the decade’s own share, which can be far lower than the plotted value. Someone tagged in one year of a decade plots that single year’s share for the whole decade. Use the columns for the decade’s share and the plotted value for the average across the tagged years. They answer different questions.")]
    }
}
