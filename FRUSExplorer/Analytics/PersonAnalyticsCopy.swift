// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - PersonAnalyticsCopy

/// Person Analytics sentences a test reads, kept off the view (#1382).
///
/// A `View`'s statics are main-actor-isolated, so a caption built inside `PersonAnalyticsView`
/// could only be checked by reading the source. Here it is an ordinary function a test calls,
/// the way `PersonLifespan.text` was moved for the Career footer's "1,893–1,971".
///
/// Version history:
///   1.0 — 2026-09-25: #1382 — the Most-Mentioned caption, whose years printed grouped
///   1.1 — 2026-09-25: #1380 — the caption says "Select a person", which reads on the Mac too
///   1.2 — 2026-12-23: row L176 (the owner's answer 838) — the caption counts documents,
///          ``sparseTaggingNote(_:)``, and ``wholeDecadesNote(outside:)``
///   1.3 — 2026-12-29: row L206 (the owner's answers 954, 960 and 961) — ``shareNote(_:byDecade:leavesOutShares:)``,
///          which takes the place of ``sparseTaggingNote(_:)`` under a chart of shares, and ``noShares(byDecade:)``
enum PersonAnalyticsCopy {

    /// "The people tagged in the most dated documents, 1940–1992. …" — the caption under
    /// **Most-Mentioned People**.
    ///
    /// Each year is wrapped in `String(_:)`. `String(localized:)` formats an interpolated `Int` for
    /// the locale, which groups it, so the bare bounds read "1,940–1,992" beside a year chip and
    /// two axes that printed 1940 (#1382). `CodingStandardsAuditTests`' year scan refuses the bare
    /// form in any `defaultValue:`.
    ///
    /// - Parameter years: The ranking's year range.
    /// - Returns: The caption.
    static func rankingSubtitle(_ years: ClosedRange<Int>) -> String {
        String(localized: "personAnalytics.ranking.subtitle",
               defaultValue: "The people tagged in the most dated documents, \(String(years.lowerBound))–\(String(years.upperBound)). Select a person to compare them below.")
    }

    /// The line under both charts of counts whenever the years start before 1952, when few volumes tag the people they
    /// name (`PersonTagging`), or `nil`. A chart of shares has ``shareNote(_:byDecade:leavesOutShares:)`` in its place.
    ///
    /// - Parameter years: The years chosen.
    /// - Returns: The line.
    static func sparseTaggingNote(_ years: ClosedRange<Int>) -> String? {
        guard PersonTagging.isSparse(in: years) else { return nil }
        return String(localized: "personAnalytics.sparseTagging",
                      defaultValue: "The editors tagged people in few volumes for the years before 1952, so people from those years are missing or undercounted.")
    }

    /// The line under a chart of shares: what each is a share of; then, where the years start before 1952, that one can
    /// rest on a volume or two; and, where someone in the chart is named in a year with too few documents, that such a
    /// year has none. Each sentence is a string of its own, and they're read as one line, in this order.
    ///
    /// Shares take the few volumes for the early years as they are, so the line doesn't say that people are undercounted,
    /// as ``sparseTaggingNote(_:)`` says under the counts.
    ///
    /// - Parameters:
    ///   - years: The years chosen.
    ///   - byDecade: Whether a share is a decade's.
    ///   - leavesOutShares: Whether the chart leaves one out (`PersonAnalyticsMath.leavesOutShares`).
    /// - Returns: The line.
    static func shareNote(_ years: ClosedRange<Int>, byDecade: Bool, leavesOutShares: Bool) -> String {
        var sentences = [String(localized: "personAnalytics.normalize.caption",
                                defaultValue: "Each share is of the dated documents in volumes whose editors tagged people.")]
        if PersonTagging.isSparse(in: years) {
            sentences.append(byDecade
                ? String(localized: "personAnalytics.normalize.caption.few.decade",
                         defaultValue: "There are few such volumes for the years before 1952, so a decade’s share can rest on one or two of them.")
                : String(localized: "personAnalytics.normalize.caption.few",
                         defaultValue: "There are few such volumes for the years before 1952, so a year’s share can rest on one or two of them."))
        }
        if leavesOutShares {
            sentences.append(byDecade
                ? String(localized: "personAnalytics.normalize.caption.none.decade",
                         defaultValue: "A decade with fewer than 15 such documents has no share.")
                : String(localized: "personAnalytics.normalize.caption.none",
                         defaultValue: "A year with fewer than 15 such documents has no share."))
        }
        return sentences.joined(separator: " ")
    }

    /// What stands in the chart's place when the people chosen are named only in years, or decades, with too few documents
    /// for a share. Without it the app would say that they have no dated mentions, which isn't so.
    ///
    /// - Parameter byDecade: Whether a share is a decade's.
    /// - Returns: The title and the text.
    static func noShares(byDecade: Bool) -> (title: String, detail: String) {
        byDecade
            ? (String(localized: "personAnalytics.comparison.noShares.title.decade",
                      defaultValue: "No Shares for These Decades"),
               String(localized: "personAnalytics.comparison.noShares.detail.decade",
                      defaultValue: "The people you chose are named only in decades with fewer than 15 dated documents in volumes whose editors tagged people. Choose Raw count to see how many documents name them."))
            : (String(localized: "personAnalytics.comparison.noShares.title",
                      defaultValue: "No Shares for These Years"),
               String(localized: "personAnalytics.comparison.noShares.detail",
                      defaultValue: "The people you chose are named only in years with fewer than 15 dated documents in volumes whose editors tagged people. Choose Raw count to see how many documents name them."))
    }

    /// The line under a chart by decade when the years chosen start or end partway through one.
    ///
    /// - Parameter years: The years chosen.
    /// - Returns: The line.
    static func wholeDecadesNote(outside years: ClosedRange<Int>) -> String {
        String(format: String(localized: "personAnalytics.wholeDecades",
                              defaultValue: "By decade, this chart counts whole decades, so it includes years outside %@."),
               WholeDecades.text(years))
    }
}
