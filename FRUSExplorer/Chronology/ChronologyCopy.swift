// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ChronologyCopy

/// Chronology's sentences that hold a count, and what it says when its dates don't load, kept off the view so that a test
/// reads them (row L176, the owner's answer 839). The chips' own counts are the kit's (`ChronologyGrouping`).
///
/// Version history:
///   1.0 — 2026-12-23: row L176, from `ChronologyView`
enum ChronologyCopy {

    /// The line over the chart: how many documents are dated inside the range, and, for a range of more than the list holds,
    /// what the chart and the list show of them.
    ///
    /// - Parameters:
    ///   - documents: The documents dated inside the range.
    ///   - chartShowsAll: Whether the chart counts them all while the list stops short.
    ///   - isCapped: Whether the list stops short.
    ///   - locale: The locale the counts are grouped in, the reader's own by default.
    /// - Returns: The line.
    static func summary(_ documents: Int, chartShowsAll: Bool, isCapped: Bool, locale: Locale = .autoupdatingCurrent) -> String {
        let count = CountCopy.documents(documents, locale: locale)
        guard chartShowsAll || isCapped else { return count }
        let limit = ChronologyGrouping.loadLimit.formatted(.number.locale(locale))
        return String(format: chartShowsAll
                        ? String(localized: "chronology.summary.chartFull.v2 %@ %@",
                                 defaultValue: "%1$@. The chart shows them all, and the list the first %2$@. Choose fewer days to see the rest.")
                        : String(localized: "chronology.summary.capped.v2 %@ %@",
                                 defaultValue: "%1$@. The list shows the first %2$@. Choose fewer days to see the rest."),
                      count, limit)
    }

    /// The ⓘ's paragraph on wide ranges.
    static func wideRanges(locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "chronology.info.cap.detail.v2 %@",
                              defaultValue: "The list stops at %@ documents. The chart and the count above it cover the whole range."),
               ChronologyGrouping.loadLimit.formatted(.number.locale(locale)))
    }

    /// The title where the dates couldn't be read.
    static var failedTitle: String {
        String(localized: "chronology.error.title", defaultValue: "These Dates Didn’t Load")
    }

    /// What to do about it. It was the system's own message, under "Error".
    static var failedDetail: String {
        String(localized: "chronology.error.detail",
               defaultValue: "The app couldn’t read these dates, because the search index didn’t answer. Close Chronology and open it again.")
    }
}
