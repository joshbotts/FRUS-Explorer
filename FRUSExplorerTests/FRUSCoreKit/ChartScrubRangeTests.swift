// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - ChartScrubRangeTests

/// Turning a scrubber drag into a year range (#306).
///
/// Version history:
///   1.0 — Session 2026-08-10: #306 (F-9)
///   1.1 — 2026-12-29 (row L188, #2354): by decade, the bars a drag touches, and its edges
@Suite("Chart scrub range (#306)")
struct ChartScrubRangeTests {

    private let maxYear = 1988

    private func resolve(_ range: ClosedRange<Int>, decade: Bool = false) -> ClosedRange<Int>? {
        ChartScrubRange.resolve(selection: range, decadeStride: decade, corpusMaxYear: maxYear)
    }

    @Test("A year drag applies verbatim")
    func yearDragIsLiteral() {
        #expect(resolve(1947...1962) == 1947...1962)
    }

    @Test("A decade drag covers the whole last decade, not its first year")
    func decadeDragCoversTenYears() {
        // The By Decade chart plots decade STARTS. A drag from 1950 to 1960 means 1950–1969;
        // committing the raw upper bound would drop nine years the user visibly selected, and the
        // chart would redraw narrower than the gesture that produced it.
        #expect(resolve(1950...1960, decade: true) == 1950...1969)
        #expect(resolve(1950...1950, decade: true) == 1950...1959,
                "a single decade bar is that decade, not a single year")
    }

    /// Dragged over the 1950s' bar alone, the years became 1946–1963: the 1940s and the 1960s with it (#2354).
    @Test("A drag over one decade's bar takes that decade, wherever in the bar it starts and stops")
    func decadeDragTakesTheBarsItTouches() {
        let bar = WholeDecades.bar(1950)
        #expect(bar == 1946..<1954)
        #expect(resolve(1946...1953, decade: true) == 1950...1959, "the whole bar")
        #expect(resolve(1946...1954, decade: true) == 1950...1959, "to its edge")
        #expect(resolve(1951...1952, decade: true) == 1950...1959, "a drag inside it")
        #expect(resolve(1945...1955, decade: true) == 1950...1959, "a little past both edges, in the gaps")
        // Every start and stop over two neighbors' bars gives the two decades.
        for start in WholeDecades.bar(1950) {
            for stop in WholeDecades.bar(1960) {
                #expect(resolve(start...stop, decade: true) == 1950...1969, "\(start)–\(stop)")
            }
        }
    }

    @Test("A decade drag that touches no bar changes nothing, and one that runs past either end keeps to the corpus")
    func decadeDragsAtTheEdges() {
        // Between the 1950s' bar, which ends at 1954, and the 1960s', which begins at 1956.
        #expect(resolve(1954...1955, decade: true) == nil)
        #expect(resolve(1955...1955, decade: true) == nil)
        // The first bar is the 1860s', drawn from 1856, and the corpus begins in 1861.
        #expect(resolve(1855...1862, decade: true) == 1861...1869)
        #expect(resolve(1700...1875, decade: true) == 1861...1879)
        // The last is the 1980s', drawn to 1984, and this corpus ends in 1988.
        #expect(resolve(1977...1990, decade: true) == 1980...maxYear)
        #expect(resolve(1967...2400, decade: true) == 1970...maxYear)
        #expect(resolve(1985...2400, decade: true) == nil, "past the last bar there is nothing to take")
        #expect(resolve(1700...1855, decade: true) == nil, "nor before the first")
        #expect(resolve(2200...2300, decade: true) == nil && resolve(1500...1600, decade: true) == nil)
        #expect(resolve(1700...2400, decade: true) == 1861...maxYear)
    }

    @Test("A descending drag is not a case the framework can produce")
    func descendingRangeIsImpossibleByConstruction() {
        // Worth pinning as a fact rather than leaving as an assumption: `chartXSelection(range:)`
        // yields a `ClosedRange`, and `1962...1947` TRAPS at construction — so `resolve` never
        // sees an inverted span and does not order its bounds. The first version of this file did
        // order them and documented Swift Charts as reporting the range "as drawn"; the test
        // written to prove that crashed on its own literal.
        //
        // Asserting the invariant the type guarantees keeps the reasoning visible to whoever next
        // wonders why there is no min/max here.
        let asDrawn: ClosedRange<Int> = 1947...1962
        #expect(asDrawn.lowerBound <= asDrawn.upperBound)
        #expect(resolve(asDrawn) == 1947...1962)
    }

    @Test("Bounds are clamped to the corpus at both ends")
    func clampsToCorpus() {
        // A drag can end past the plotted data. An out-of-corpus bound yields an empty chart whose
        // only escape is Reset.
        #expect(resolve(1700...1900) == 1861...1900)
        #expect(resolve(1970...2400) == 1970...maxYear)
        #expect(resolve(1700...2400) == 1861...maxYear)
        // …including a decade expansion that would otherwise overshoot.
        #expect(resolve(1980...1980, decade: true) == 1980...1988,
                "1980+9 = 1989 exceeds the corpus; the end clamps rather than inventing a year")
    }

    @Test("A single-year drag narrows to that year rather than being discarded")
    func singleYearIsHonoured() {
        // This is what a tap-like drag produces, and selecting one year is a legitimate narrowing.
        #expect(resolve(1953...1953) == 1953...1953)
    }

    @Test("A selection entirely past the corpus still yields a usable range")
    func fullyOutOfRangeStillUsable() {
        // Both bounds clamp to the top of the corpus rather than producing start > end.
        let r = resolve(2200...2300)
        #expect(r == maxYear...maxYear, "got \(String(describing: r))")
    }

    @Test("A corpus with no span yields nothing rather than an invalid range")
    func degenerateCorpus() {
        // Defensive: `corpusMaxYear` is derived from indexed data and is 0 before any volume is
        // indexed. `start...end` with end < start traps, so this must refuse instead.
        #expect(ChartScrubRange.resolve(selection: 1950...1960, decadeStride: false,
                                        corpusMaxYear: 0) == nil)
    }
}

// MARK: - ChartScrubWiringTests

#if !SWIFT_PACKAGE // the scrub handler is `AnalyticsView`'s, read from the app's sources
/// That the chart hands `resolve` the axis it is actually drawing (#306).
///
/// The rule itself is tested above by calling it. This is the one thing that cannot be: the
/// selection arrives through a SwiftUI `onChange` on a private chart builder, so there is no
/// runtime seam. A mutation replacing the forwarded `decadeStride` with a literal `false` passed
/// every behavioural test — the By Decade chart would silently narrow to a single year on each
/// drag while the By Year chart stayed correct.
///
/// This is a **wiring pin, not a behaviour test**, and it can only catch what the literal spells.
///
/// Version history:
///   1.0 — Session 2026-08-10: #306 (F-9)
@Suite("Chart scrub wiring (#306)")
struct ChartScrubWiringTests {

    @Test("The chart forwards its own decadeStride, not a constant")
    func forwardsTheAxis() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(
            contentsOf: root.appending(path: "FRUSExplorer/Analytics/AnalyticsView.swift"),
            encoding: .utf8)
        #expect(source.contains("commitScrub(range, decadeStride: decadeStride)"), """
            The scrub handler must pass the chart's own `decadeStride`. A literal here makes every \
            By Decade drag select one year instead of ten, and no behavioural test can see it — \
            the handler is a SwiftUI onChange with no runtime seam.
            """)
        // …and the selection must actually be bound, or the modifier is inert.
        #expect(source.contains(".chartXSelection(range: $scrubSelection)"))
    }
}
#endif
