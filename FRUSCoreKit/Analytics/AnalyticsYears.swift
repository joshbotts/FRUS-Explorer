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
/// Every chart opened on 1861–1992 until then, whatever it counted. A volume covers four years or fewer in 354 of the
/// series' 553, so on an iPhone its few bars stood in one corner, each as wide as three years, over one another.
///
/// **Years that the reader set stay,** through a change of scope too, until *Reset*. Setting the scope's own years is the
/// same as setting none, so that they follow the next scope.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public struct AnalyticsYears: Equatable, Sendable {

    /// Every year that a chart can show, which are also the years of a chart that counts everything.
    public let bounds: ClosedRange<Int>
    /// The first and the last year of the documents that the scope counts.
    public private(set) var ofScope: ClosedRange<Int>
    /// The years the reader set, or `nil` for none.
    public private(set) var chosen: ClosedRange<Int>?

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

    /// Whether the reader set years that aren't the scope's, so that there is something for *Reset* to undo.
    public var canReset: Bool { chosen != nil }

    /// Sets the years, as the reader does in the two fields, by an administration, with a drag, or by opening a saved chart.
    ///
    /// - Parameter years: The years.
    public mutating func choose(_ years: ClosedRange<Int>) {
        chosen = years == ofScope ? nil : years
    }

    /// Sets the first year, keeping the last where it can.
    public mutating func choose(first year: Int) {
        choose(year...max(year, shown.upperBound))
    }

    /// Sets the last year, keeping the first where it can.
    public mutating func choose(last year: Int) {
        choose(min(year, shown.lowerBound)...year)
    }

    /// Takes the scope's own years, once they're read. Those that the reader set stay.
    ///
    /// - Parameter years: The years of the documents the scope counts, or `nil` where it has none that a chart can show.
    public mutating func take(scopeYears years: ClosedRange<Int>?) {
        ofScope = years ?? bounds
        if chosen == ofScope { chosen = nil }
    }

    /// Goes back to the scope's own years: *Reset*.
    public mutating func reset() {
        chosen = nil
    }
}
