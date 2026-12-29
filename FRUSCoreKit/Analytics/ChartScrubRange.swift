// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ChartScrubRange

/// Turns an in-chart scrubber drag into a year range (#306).
///
/// Pure arithmetic, deliberately separated from the view: `commitScrub` lives on a SwiftUI `View`
/// where no test can call it, and three sessions of mutation sweeps in this area have all ended
/// the same way — the rule that mattered was the one no test could reach.
///
/// Version history:
///   1.0 — Session 2026-08-10: #306 (F-9)
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
///   1.2 — 2026-12-29 (row L188, #2354): by decade a drag takes the decades whose bars it touches, where it took nine
///         years more than it covered
public enum ChartScrubRange {

    /// The corpus's first year — FRUS begins with the 1861 volume, and it is the lower bound the
    /// year-range control resets to.
    public static let corpusFirstYear = 1861

    /// Resolves a scrubber selection to the year range it should apply.
    ///
    /// - Parameters:
    ///   - selection: The drag's span in the chart's own x units.
    ///   - decadeStride: `true` when the chart plots decade **starts** (1950, 1960, …) rather than
    ///     individual years.
    ///   - corpusMaxYear: The newest year the corpus covers; the upper clamp.
    /// - Returns: The range to apply, or `nil` when it would not change anything.
    ///
    /// Two rules, each of which is a way to get this quietly wrong:
    ///
    /// 1. **By decade, a drag takes the decades whose bars it touches,** each of them whole. A bar stands four years to
    ///    either side of its decade's first year (`WholeDecades.bar(_:)`), so a drag over the 1950s' bar runs from 1946 to
    ///    1954. Until #2354 the rule added nine years to where the drag stopped, which made that 1946–1963: the 1940s and
    ///    the 1960s with it. A drag that stays between two bars touches none, and changes nothing.
    /// 2. **The bounds are clamped to the corpus.** A drag can end past the plotted data at either
    ///    edge; an out-of-corpus bound yields an empty chart whose only escape is Reset.
    /// A right-to-left drag needs no handling and gets none: `chartXSelection(range:)` hands back
    /// a `ClosedRange`, which cannot hold `lower > upper` — constructing one traps. An earlier
    /// version of this ordered the bounds defensively and documented the framework as reporting
    /// them "as drawn"; the test written to prove it crashed on its own literal, which is how the
    /// claim was found to be false rather than merely redundant.
    ///
    /// A single-unit drag is honoured, not discarded: selecting one year is a legitimate
    /// narrowing, and it is what a tap-like drag produces.
    public static func resolve(
        selection: ClosedRange<Int>,
        decadeStride: Bool,
        corpusMaxYear: Int
    ) -> ClosedRange<Int>? {
        guard corpusMaxYear >= corpusFirstYear else { return nil }
        guard decadeStride else {
            let start = max(corpusFirstYear, min(selection.lowerBound, corpusMaxYear))
            return start...min(corpusMaxYear, max(selection.upperBound, start))
        }
        // The corpus's own decades, which are the ones a chart can have a bar for.
        let touched = WholeDecades.firstYears(in: corpusFirstYear...corpusMaxYear)
            .filter { WholeDecades.bar($0).overlaps(selection) }
        guard let first = touched.first, let last = touched.last else { return nil }
        return max(corpusFirstYear, first)...min(corpusMaxYear, last + 9)
    }
}
