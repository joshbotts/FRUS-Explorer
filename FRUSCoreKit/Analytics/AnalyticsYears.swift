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

// MARK: - AnalyticsYears

/// The years a chart of Corpus Analytics shows (row L194, the owner's answer 1028): those of the documents it counts, until
/// the reader sets others.
///
/// Every chart opened on 1861–1992 until then, whatever it counted. A volume covers four years or fewer in 357 of the
/// series' 553, so on an iPhone its few bars stood in one corner, each as wide as three years, over one another.
///
/// **Years that the reader set stay,** through a change of scope too, until *Reset*. Setting the scope's own years is the
/// same as setting none, so that they follow the next scope.
///
/// **That holds of the scope on the chart and never of the one before it.** A scope's years are read with its counts, so for a
/// moment after a chart is opened, or its scope is changed, they aren't known (``leaveScope()``). Years that come in that
/// moment are kept as they are, and compared once the scope's own are in: a search dated 1961 to 1963, charted over a volume of
/// those very years, was otherwise taken for one with no dates, and opened on 1861–1992.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public struct AnalyticsYears: Equatable, Sendable {

    /// Every year that a chart can show, which are also the years of a chart that counts everything.
    public let bounds: ClosedRange<Int>
    /// The first and the last year of the documents that the scope counts. Until they've been read, every year.
    public private(set) var ofScope: ClosedRange<Int>
    /// The years the reader set, or that the chart came with, or `nil` for none.
    public private(set) var chosen: ClosedRange<Int>?
    /// Whether ``ofScope`` has been read for what the chart counts now.
    private var scopeIsRead = true

    /// The years of a chart that counts everything, with none set.
    ///
    /// - Parameter bounds: Every year that a chart can show.
    public init(bounds: ClosedRange<Int>) {
        self.bounds = bounds
        ofScope = bounds
    }

    /// The years the chart shows.
    public var shown: ClosedRange<Int> { chosen ?? ofScope }

    /// Whether the years shown leave out some that the scope has. Only then does a link of the chart's ask Search for dates: a
    /// date filter also leaves out every page with no date, which the chart counts.
    public var areNarrowed: Bool {
        shown.lowerBound > ofScope.lowerBound || shown.upperBound < ofScope.upperBound
    }

    /// Whether there are years that aren't the scope's, so that there is something for *Reset* to undo.
    public var canReset: Bool { chosen != nil && chosen != ofScope }

    /// Opens a chart, in the place of any that was on screen: with the years it comes with, or on its scope's own.
    ///
    /// - Parameter years: The years that it was saved with, or that a search was dated by, or `nil` for none.
    public mutating func open(on years: ClosedRange<Int>?) {
        leaveScope()
        chosen = years
    }

    /// Opens the chart that another screen hands over. One that gives a single year goes to the end of the series, or begins
    /// where it does.
    public mutating func open(_ chart: AnalyticsParameters) {
        guard chart.yearRangeStart != nil || chart.yearRangeEnd != nil else { return open(on: nil) }
        let first = chart.yearRangeStart ?? bounds.lowerBound
        open(on: first...max(first, chart.yearRangeEnd ?? bounds.upperBound))
    }

    /// Lets go of the scope's own years, because the chart counts something else now. It stands on every year until
    /// ``take(scopeYears:)`` has the new scope's. Years that the reader set stay.
    public mutating func leaveScope() {
        ofScope = bounds
        scopeIsRead = false
    }

    /// Sets the years, as the reader does in the two fields, by an administration, or with a drag.
    ///
    /// - Parameter years: The years.
    public mutating func choose(_ years: ClosedRange<Int>) {
        chosen = scopeIsRead && years == ofScope ? nil : years
    }

    /// Sets the first year, keeping the last where it can.
    public mutating func choose(first year: Int) {
        choose(year...max(year, shown.upperBound))
    }

    /// Sets the last year, keeping the first where it can.
    public mutating func choose(last year: Int) {
        choose(min(year, shown.lowerBound)...year)
    }

    /// Takes the scope's own years, once they're read. Those that the reader set stay, unless they are the same.
    ///
    /// - Parameter years: The years of the documents the scope counts, or `nil` where it has none that a chart can show.
    public mutating func take(scopeYears years: ClosedRange<Int>?) {
        ofScope = years ?? bounds
        scopeIsRead = true
        if chosen == ofScope { chosen = nil }
    }

    /// Goes back to the scope's own years: *Reset*.
    public mutating func reset() {
        chosen = nil
    }
}
