// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - The timeline by days (row L217)

/// The timeline of a document's cross-references by days (row L217, the owner's answer 1127): the days *Dates* offers, the stretch of the
/// timeline that some of them take, how many of the graph's documents are dated in it, and what *Dates* says of it. Until then the timeline
/// was narrowed only by a drag across the strip under it, which no keyboard makes and nobody can stop at a day.
///
/// **The timeline keeps moments, and a reader chooses days.** A document's date is the first moment of its day in the process's time zone, and a
/// span's is its middle (``buildDateValues(for:)``), so a range of days runs from the first one's first moment to the last one's last, in that
/// zone. The days themselves are counted from January 1, 1970, as the series' are, so that the three maps' pickers and their words for a range
/// (``SemanticMapDateRange``) serve the graph too.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
extension CrossReferenceGraphDisplay {

    /// The day that a moment of the timeline falls on.
    ///
    /// - Parameter time: The moment, as the timeline keeps it.
    /// - Returns: The day, counted from January 1, 1970.
    static func day(at time: TimeInterval) -> Int32 {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: Date(timeIntervalSinceReferenceDate: time))
        return SeriesMapArtifacts.day(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    /// The first moment of a day.
    private static func start(of day: Int32) -> TimeInterval {
        let civil = SeriesMapArtifacts.civil(day)
        let date = Calendar(identifier: .gregorian).date(from: DateComponents(year: civil.year, month: civil.month, day: civil.day))
        return (date ?? Date(timeIntervalSince1970: TimeInterval(day) * 86_400)).timeIntervalSinceReferenceDate
    }

    /// The days a graph's dates run over, from its first document's to its last one's: those *Dates* offers.
    ///
    /// - Parameter dateValues: Each node's date value (``buildDateValues(for:)``).
    /// - Returns: The days, or `nil` for a graph with no date.
    public static func days(of dateValues: [String: TimeInterval]) -> ClosedRange<Int32>? {
        guard let first = dateValues.values.min(), let last = dateValues.values.max() else { return nil }
        return day(at: first)...day(at: last)
    }

    /// The stretch of the timeline that some days take, the first and the last included.
    ///
    /// - Parameter range: The days.
    /// - Returns: The stretch, from the first day's first moment to a second before the day after the last.
    public static func window(of range: SemanticMapDateRange) -> ClosedRange<TimeInterval> {
        let first = start(of: range.firstDay)
        return first...max(start(of: range.lastDay + 1) - 1, first)
    }

    /// The days whose documents a stretch of the timeline holds: those that begin in it. A drag across the strip ends at moments, and a stretch
    /// that begins at noon has none of that day's documents, which stand at its start.
    ///
    /// - Parameter window: The stretch.
    /// - Returns: The days, and for a stretch in which no day begins, the one it lies in.
    public static func days(within window: ClosedRange<TimeInterval>) -> SemanticMapDateRange {
        let first = day(at: window.lowerBound), last = day(at: window.upperBound)
        return SemanticMapDateRange(min(start(of: first) >= window.lowerBound ? first : first + 1, last), last)
    }

    /// How many of a graph's documents are dated in a stretch of the timeline, and how many it has. A page of a volume is no document, and
    /// neither is a collection or a file that a footnote cites.
    ///
    /// - Parameters:
    ///   - nodes: The graph's nodes as built, before any stand in groups.
    ///   - dateValues: Each node's date value.
    ///   - window: The stretch.
    /// - Returns: The two counts.
    public static func documentCounts(nodes: [DisplayNode], dateValues: [String: TimeInterval],
                                      in window: ClosedRange<TimeInterval>) -> (dated: Int, all: Int) {
        let documents = nodes.filter { !$0.terminatesWalk && !$0.isPageNode && $0.group == nil }
        let dated = documents.count { node in dateValues[node.id].map { window.contains($0) } ?? false }
        return (dated, documents.count)
    }

    // MARK: What Dates says

    /// What *Dates* says under its two days before a reader has chosen either.
    public static var datesRule: String {
        String(localized: "graph.dates.rule", defaultValue: "The timeline will show only the documents dated from the first day to the last.")
    }

    /// What it says once they have: "The timeline shows the 79 of its 260 documents dated from October 16 to November 20, 1962."
    ///
    /// - Parameters:
    ///   - dated: How many of the graph's documents are dated in the range.
    ///   - all: How many documents it has.
    ///   - range: The range.
    ///   - locale: The locale that groups the counts and names the days.
    /// - Returns: The sentence.
    public static func datesSentence(dated: Int, of all: Int, in range: SemanticMapDateRange, locale: Locale = .autoupdatingCurrent) -> String {
        let documents = all.formatted(.number.locale(locale)), days = range.phrase(locale: locale)
        switch dated {
        case 0:
            return String(format: String(localized: "graph.dates.none %@ %@", defaultValue: "None of the timeline’s %1$@ documents is %2$@."),
                          documents, days)
        case 1:
            return String(format: String(localized: "graph.dates.one %@ %@", defaultValue: "The timeline shows the one of its %1$@ documents %2$@."),
                          documents, days)
        default:
            return String(format: String(localized: "graph.dates.many %@ %@ %@",
                                         defaultValue: "The timeline shows the %1$@ of its %2$@ documents %3$@."),
                          dated.formatted(.number.locale(locale)), documents, days)
        }
    }
}
