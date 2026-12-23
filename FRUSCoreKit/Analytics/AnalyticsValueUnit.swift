// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - AnalyticsValueUnit

/// What the Corpus Analytics numbers count — the single place that names the unit.
///
/// ## Why this exists before there is a second unit
/// The word "Documents" was written out at **thirteen** separate sites in `AnalyticsView` — six
/// chart builders, the table header, the accessibility phrasing, the totals footnote — plus the
/// export column header in `AnalyticsChartTables`. Every one of them is correct today, because
/// documents are the only thing Corpus Analytics counts.
///
/// The moment a second unit arrives, thirteen sites become thirteen chances to leave one saying
/// "Documents" over a column of occurrence counts. That failure has no compile error, no test
/// failure, and no on-screen symptom on the axes you happen to check — and one of those sites is a
/// rendered figure axis title, which nothing in the build reads at all. So the consolidation lands
/// on its own, ahead of the unit that needs it, where the diff is reviewable as "no behaviour
/// change" rather than buried in new SQL.
///
/// ## Nothing here changes what the app displays
/// `documents` is the only case, and every routed site resolves to the same string it hardcoded.
/// Verified by `AnalyticsValueUnitTests`, which also fails if the literal reappears in
/// `AnalyticsView`.
///
/// ## Unit versus normalisation — deliberately separate
/// These are two different questions and conflating them is how a mislabel gets in:
///
/// - **Unit** (this type) is *what is counted* — documents, later occurrences. It applies to every
///   axis.
/// - **Normalisation** (``AnalyticsNormalizationMode``) is *whether the count is divided by the
///   period's corpus total*. It applies only to By Year and By Decade, because no other axis has a
///   per-period denominator.
///
/// A normalised chart's axis reads "% of documents" whatever the unit, since the denominator is
/// documents either way. ``axisLabel(unit:isNormalized:)`` is the one place that decision is made.
///
/// Version history:
///   1.0 — R-2 PR-B: initial implementation, ahead of the occurrence unit (PR-D)
///   1.1 — 2026-09-25: #1374 review, round 1 — `fullCorpusTotal(_:)`, moved off `AnalyticsView`
///   1.2 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
///   1.3 — 2026-12-23 (row L176, the owner's answer 836): the axis and the saved table's column say "Occurrences (every
///          form)", where they named the index's stems two ways, and `fullCorpusTotal(_:)` is ``allYearsTotal(_:)``:
///          the count is of every year in the volumes and the scope on screen, which may be far from the full corpus
// `Codable` is synthesized from the `String` raw value, which is what makes it safe here: the
// recursion trap recorded for this codebase is a *Codable struct* given a `rawValue` that re-encodes
// `self` for `@AppStorage`. A raw-value enum has a real `rawValue` and needs no such shim, so it
// works with `@AppStorage` and `JSONEncoder` alike.
public enum AnalyticsValueUnit: String, CaseIterable, Codable, Sendable {

    /// Matching documents — one per document that matches, however many times it matches.
    case documents

    /// Total occurrences of the query's word stem — every mention, not every document.
    ///
    /// Available only for a single-word query, and only on By Year / By Decade; see
    /// ``OccurrenceAvailability`` for the shapes it cannot serve honestly and why.
    case occurrences

    /// The axis title and table-column noun, capitalised.
    public var axisLabel: String {
        switch self {
        case .documents:
            return String(localized: "analytics.axis.documents", defaultValue: "Documents")
        case .occurrences:
            // "(every form)" is not decoration. The count is of the STEM's instances, so a query for
            // "containment" counts "contains" and "container" too — the same breadth the document
            // count has always had, but far more visible once you are counting mentions. It said
            // "(stems)" until row L176: the ⓘ explains stems, and a figure travels without the ⓘ.
            return String(localized: "analytics.axis.occurrences", defaultValue: "Occurrences (every form)")
        }
    }

    /// The CSV column header for the matching-count column.
    ///
    /// Distinct from ``axisLabel`` because an export column has room to name the population and a
    /// chart axis does not.
    public var exportColumnHeader: String {
        switch self {
        case .documents:
            return String(localized: "analytics.export.column.matching",
                          defaultValue: "Matching documents")
        case .occurrences:
            // Deliberately distinct from the word cloud's "Occurrences" column, which counts
            // NLTagger lemmas over body_text only. Two exportable tables using one word for two
            // tokenisations would leave a researcher comparing them with no way to learn why they
            // disagree. The axis's words, so a figure and its table name one thing one way (row L176).
            return String(localized: "analytics.export.column.occurrences",
                          defaultValue: "Occurrences (every form)")
        }
    }

    /// The totals footnote beneath a chart: "182 documents matched", "1 document matched".
    ///
    /// Through `CountCopy` since #1374, like `accessibilityPhrase(count:)`: both had carried the
    /// count through a `%lld`, which printed a count of 1,000 or more ungrouped beside the grouped
    /// figures elsewhere on the screen.
    public func matchedPhrase(count: Int) -> String {
        switch self {
        case .documents:
            return CountCopy.phrase(count,
                                    one: String(localized: "analytics.total.one",
                                                defaultValue: "%@ document matched"),
                                    many: String(localized: "analytics.total.many",
                                                 defaultValue: "%@ documents matched"))
        case .occurrences:
            return occurrencesPhrase(count)
        }
    }

    /// VoiceOver phrasing for one raw value: "182 documents".
    public func accessibilityPhrase(count: Int) -> String {
        switch self {
        case .documents:
            return CountCopy.phrase(count,
                                    one: String(localized: "analytics.chart.source.count.a11y.one",
                                                defaultValue: "%@ document"),
                                    many: String(localized: "analytics.chart.source.count.a11y.many",
                                                 defaultValue: "%@ documents"))
        case .occurrences:
            return occurrencesPhrase(count)
        }
    }

    /// The second half of the totals footnote when the range is narrowed: "16,273 in all years", beside the in-range
    /// phrase.
    ///
    /// It went through a `%lld` and read "16227 total in full corpus" beside a grouped in-range count (#1374). Here
    /// rather than on `AnalyticsView` so a test can call it: no scan sees this shape, since the word after the count is
    /// not a noun. It named the full corpus until row L176 (the owner's answer 836), where the count is of the volumes
    /// indexed on the device, and in a scope of the scope's alone.
    ///
    /// - Parameter total: The query's count over every year.
    /// - Returns: The phrase.
    public static func allYearsTotal(_ total: Int) -> String {
        String(format: String(localized: "analytics.total.all %@", defaultValue: "%@ in all years"),
               total.formatted())
    }

    /// "1 occurrence" / "N occurrences" — the occurrences unit's totals footnote and its VoiceOver
    /// value, which have always said the same thing.
    private func occurrencesPhrase(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "analytics.total.occurrences.one",
                                     defaultValue: "%@ occurrence"),
                         many: String(localized: "analytics.total.occurrences.many",
                                      defaultValue: "%@ occurrences"))
    }

    /// Short label for the Measure picker.
    public var pickerLabel: String {
        switch self {
        case .documents:
            return String(localized: "analytics.measure.documents", defaultValue: "Documents")
        case .occurrences:
            return String(localized: "analytics.measure.occurrences", defaultValue: "Occurrences")
        }
    }

    /// `UserDefaults`/`@AppStorage` key for the persisted per-user choice.
    static let storageKey = "frus.analytics.valueUnit"

    /// The value-axis title for a chart, given whether it is plotting normalised shares.
    ///
    /// The normalised label does **not** vary by unit: a share's denominator is indexed documents
    /// whatever the numerator counts, so "% of documents" stays accurate. Keeping that reasoning in
    /// one function is the point — spread across thirteen call sites it would be re-decided
    /// thirteen times.
    public static func axisLabel(unit: AnalyticsValueUnit, isNormalized: Bool) -> String {
        guard isNormalized else { return unit.axisLabel }
        return String(localized: "analytics.axis.percentOfDocuments",
                      defaultValue: "% of documents")
    }
}
