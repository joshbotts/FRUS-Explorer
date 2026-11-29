// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

/// The values that key the iOS analytics windows (UI review F-11 / F-25, CW-9a and CW-9b).
///
/// ## Why these properties and not the views
/// A `WindowGroup(for:)` is not a view you can instantiate in a test — but its *behaviour* is
/// almost entirely a property of the value, and that part is testable. Two things matter and both
/// fail silently:
///
/// 1. **Equality decides window count.** `openWindow(value:)` focuses the existing window for an
///    equal request and opens a new one otherwise. So a value whose equality is too *loose* merges
///    two charts the reader wanted side by side, and one too *strict* — say, one carrying a
///    timestamp — opens a new window on every invocation until the screen is full. Neither throws.
/// 2. **Codable decides restoration.** SwiftUI persists the value and rebuilds the scene from it
///    after relaunch. A field that does not survive the round trip comes back as a different chart
///    than the one the reader left open, which looks like data loss rather than a coding bug.
///
/// Version history:
///   1.0 — CW-9b
///   1.1 — #2047 (L71): the empty Chronology request hands the screen no range
@Suite("Analytics window values")
struct AnalyticsWindowValueTests {

    /// Round-trips a value through the same coder SwiftUI uses for scene storage.
    private func roundTrip<V: Codable & Hashable>(_ value: V) throws -> V {
        try JSONDecoder().decode(V.self, from: JSONEncoder().encode(value))
    }

    // MARK: - Corpus Analytics

    @Test("a corpus-analytics request survives scene restoration intact")
    func analyticsRoundTrips() throws {
        let params = AnalyticsParameters(term: "Berlin crisis",
                                         yearRangeStart: 1958,
                                         yearRangeEnd: 1963,
                                         scopeVolumeIds: ["frus1958-60v08", "frus1961-63v14"],
                                         scopeLabel: "Berlin 1958–63")
        #expect(try roundTrip(params) == params)
    }

    @Test("two different queries are two windows, not one")
    func analyticsDistinctQueriesDiffer() {
        // The comparative workflow the review asks for: two Berlin ranges side by side. If these
        // compared equal, the second open would focus the first window and silently replace the
        // chart the reader was looking at.
        let a = AnalyticsParameters(term: "Berlin", yearRangeStart: 1958, yearRangeEnd: 1960)
        let b = AnalyticsParameters(term: "Berlin", yearRangeStart: 1961, yearRangeEnd: 1963)
        #expect(a != b)
        // Deliberately NOT asserting the hashes differ. Unequal values are permitted to collide,
        // so such an assertion would be testing the hasher's luck rather than this type's
        // contract — and `openWindow(value:)` keys on equality. (A first draft wrote
        // `hashValue != hashValue || a != b`, which cannot fail and only looked like coverage.)
    }

    @Test("the same query re-opened focuses one window rather than stacking duplicates")
    func analyticsSameQueryIsOneWindow() {
        let a = AnalyticsParameters(term: "Berlin", yearRangeStart: 1958, yearRangeEnd: 1960)
        let b = AnalyticsParameters(term: "Berlin", yearRangeStart: 1958, yearRangeEnd: 1960)
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
    }

    @Test("scope is part of the identity")
    func analyticsScopeDistinguishes() {
        // Same term, different corpus scope, is a different chart — and must therefore be a
        // different window, or scoping one would retarget the other.
        let unscoped = AnalyticsParameters(term: "Berlin")
        let scoped = AnalyticsParameters(term: "Berlin",
                                         scopeVolumeIds: ["frus1958-60v08"],
                                         scopeLabel: "One volume")
        #expect(unscoped != scoped)
    }

    // MARK: - Chronology

    @Test("a chronology range survives scene restoration intact")
    func chronologyRoundTrips() throws {
        let cal = Calendar(identifier: .gregorian)
        let params = ChronologyParameters(
            rangeStart: cal.date(from: DateComponents(year: 1961, month: 8, day: 13)),
            rangeEnd: cal.date(from: DateComponents(year: 1961, month: 10, day: 27)))
        let restored = try roundTrip(params)
        #expect(restored == params)
    }

    @Test("two different ranges are two windows")
    func chronologyDistinctRangesDiffer() {
        let cal = Calendar(identifier: .gregorian)
        let a = ChronologyParameters(rangeStart: cal.date(from: DateComponents(year: 1961, month: 1, day: 1)))
        let b = ChronologyParameters(rangeStart: cal.date(from: DateComponents(year: 1962, month: 1, day: 1)))
        #expect(a != b)
    }

    @Test("the empty request hands no range, so its window opens as the iPhone's sheet does (#2047)")
    func emptyChronologyRequestHandsNoRange() throws {
        // Analysis Tools opens the iPad's window with `ChronologyParameters()`, and a window rebuilt from its stored
        // value, as one left open at a quit is, decodes the same value. Taken as a hand-off's range, it loaded the
        // placeholder year, 1969, at once, where the sheet, given no value, opens on the corpus's latest year and waits
        // for Show (#2047, L71).
        let restored = try roundTrip(ChronologyParameters())
        #expect(ChronologyView.handOffRange(from: ChronologyParameters()) == nil)
        #expect(ChronologyView.handOffRange(from: restored) == nil)
        #expect(ChronologyView.handOffRange(from: nil) == nil)
        // A value that names either day is a hand-off's, as the word cloud's View in Chronology passes one.
        let cal = Calendar(identifier: .gregorian)
        let first = cal.date(from: DateComponents(year: 1962, month: 10, day: 1))
        let last = cal.date(from: DateComponents(year: 1962, month: 10, day: 31))
        for params in [ChronologyParameters(rangeStart: first, rangeEnd: last),
                       ChronologyParameters(rangeStart: first),
                       ChronologyParameters(rangeEnd: last)] {
            #expect(ChronologyView.handOffRange(from: params) == params)
        }
    }

    @Test("the empty request is stable, so the menu always reaches one window")
    func emptyRequestsAreStable() {
        // The Browse menu opens the unscoped surface, and `BrowserView.presentAnalytics(nil)`
        // synthesises the value. Two invocations must produce the SAME value or the menu opens a
        // second identical window every time it is used — the failure `SemanticMapRequest`
        // .wholeCorpus exists to prevent, restated for these two.
        #expect(AnalyticsParameters(term: "") == AnalyticsParameters(term: ""))
        #expect(ChronologyParameters() == ChronologyParameters())
        #expect(SemanticMapRequest.wholeCorpus == SemanticMapRequest.wholeCorpus)
    }

    // MARK: - Archival Analytics (CW-9c)

    @Test("an archival scope survives scene restoration intact")
    func archivalRoundTrips() throws {
        let request = ArchivalScopeRequest(volumeIds: ["frus1969-76v20", "frus1961-63v14"],
                                           label: "Two volumes")
        #expect(try roundTrip(request) == request)
    }

    @Test("the same volume set in any order is ONE window")
    func archivalOrderDoesNotSplitWindows() {
        // `ArchivalScopeRequest.init` sorts `volumeIds`, and that sort is what makes this work:
        // two topic doors producing the same set in different orders must focus one window, not
        // open two charts of identical data. This is the property `openWindow(value:)` keys on,
        // and it is why the sort is in the initialiser rather than at a call site.
        let a = ArchivalScopeRequest(volumeIds: ["b", "a", "c"], label: "Set")
        let b = ArchivalScopeRequest(volumeIds: ["c", "b", "a"], label: "Set")
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
    }

    @Test("different scopes are different windows, and unscoped is stable")
    func archivalScopesDiffer() {
        let scoped = ArchivalScopeRequest(volumeIds: ["frus1969-76v20"], label: "One")
        #expect(scoped != ArchivalScopeRequest.unscoped)
        // The menu button's value, which must be identical on every invocation.
        #expect(ArchivalScopeRequest.unscoped == ArchivalScopeRequest.unscoped)
    }

    // MARK: - Person Analytics (CW-9d, owner decision: mode-carrying)

    @Test("Trends and Network are two windows")
    func personModesAreDistinctWindows() {
        // The whole point of the owner's choice: the rankings dashboard and the co-mention
        // network are two readings of the same evidence and should sit side by side. If these
        // compared equal, asking for Network would focus the Trends window and silently replace
        // what the reader was looking at — which is precisely what the empty-marker alternative
        // would have done, deliberately.
        #expect(PersonAnalyticsRequest(mode: .trends) != PersonAnalyticsRequest(mode: .network))
    }

    @Test("asking twice for the same half focuses one window")
    func personSameModeIsOneWindow() {
        #expect(PersonAnalyticsRequest(mode: .network) == PersonAnalyticsRequest(mode: .network))
        #expect(PersonAnalyticsRequest(mode: .network).hashValue
                == PersonAnalyticsRequest(mode: .network).hashValue)
    }

    @Test("the default request is Trends, and is stable")
    func personDefaultIsStable() {
        #expect(PersonAnalyticsRequest().mode == .trends)
        #expect(PersonAnalyticsRequest() == PersonAnalyticsRequest())
    }

    @Test("a person request survives scene restoration")
    func personRoundTrips() throws {
        let request = PersonAnalyticsRequest(mode: .network)
        #expect(try roundTrip(request) == request)
    }

    @Test("every mode can key a window, so the submenu cannot offer an unopenable one")
    func everyModeIsRequestable() throws {
        // The Browse submenu iterates `allCases`. A mode that failed to round-trip would render
        // in the menu and then restore as a different window after relaunch.
        for mode in PersonAnalyticsMode.allCases {
            let request = PersonAnalyticsRequest(mode: mode)
            #expect(try roundTrip(request) == request)
        }
        #expect(PersonAnalyticsMode.allCases.count == 2)
    }

    // MARK: - Cross-Reference Analytics (CW-9e, empty marker)

    @Test("the empty marker means exactly one window")
    func crossRefIsOneWindow() {
        // Every value equal is the CORRECT semantics for a parameterless surface: asking twice
        // focuses the window already open rather than stacking an identical second one.
        #expect(CrossReferenceAnalyticsRequest() == CrossReferenceAnalyticsRequest())
        #expect(CrossReferenceAnalyticsRequest().hashValue
                == CrossReferenceAnalyticsRequest().hashValue)
    }

    @Test("it survives scene restoration")
    func crossRefRoundTrips() throws {
        let request = CrossReferenceAnalyticsRequest()
        #expect(try roundTrip(request) == request)
    }

    @Test("the window does not close itself on the first landmark tap")
    func crossRefWindowKeepsItsNavigateCallbackNil() throws {
        // **The gate that makes this window worth having.** The view's row taps used to call
        // `dismiss()` unconditionally — necessary in the sheet, because its presenter also
        // consumes the hand-off, but fatal in a window, where dismiss CLOSES THE SCENE. A window
        // that shut itself the moment the reader followed a citation would be worse than the
        // sheet it replaced.
        //
        // Asserted from source because the asymmetry is the contract: the sheet passes a
        // dismisser, the scene passes nothing.
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let scene = try String(contentsOf: root.appending(path: "FRUSExplorer/App/FRUSExplorerApp.swift"),
                               encoding: .utf8)
        let browser = try String(contentsOf: root.appending(path: "FRUSExplorer/Browser/BrowserView.swift"),
                                 encoding: .utf8)
        let view = try String(contentsOf: root.appending(path: "FRUSExplorer/Analytics/CrossReferenceAnalyticsView.swift"),
                              encoding: .utf8)

        #expect(browser.contains("CrossReferenceAnalyticsView(onNavigate:"),
                "the SHEET must pass a dismisser, or a row tap lands on the stack underneath it")
        // Bounded to the scene's own body. `FRUSExplorerApp.swift` constructs this view TWICE —
        // the new iOS scene and a pre-existing macOS window — so a whole-file `contains` is
        // satisfied by the other one and passes with this scene mutated. That is the same
        // wrong-match trap #909's "Projects" label fell into; caught here by mutation.
        let sceneStart = try #require(scene.range(of: "private var crossReferenceAnalyticsScene"),
                                      "the Cross-Reference window scene is gone")
        let sceneRest = scene[sceneStart.upperBound...]
        let sceneEnd = try #require(sceneRest.range(of: "\n    }"), "no end to the scene body")
        let sceneBody = String(sceneRest[..<sceneEnd.lowerBound])

        #expect(sceneBody.contains("CrossReferenceAnalyticsView()"),
                "the WINDOW must construct the view without onNavigate, or it closes on the first landmark tap")
        #expect(!view.contains("        dismiss()\n        appState.openBrowseDocument"),
                "the view calls dismiss() directly again — that is the window-closing defect")
    }

    // MARK: - The semantic map's value (CW-9a)

    @Test("a map request survives scene restoration and keys by scope")
    func semanticMapValue() throws {
        let scoped = SemanticMapRequest(volumeIDs: ["frus1969-76v20"],
                                        scopeLabel: "Soviet Union",
                                        lensRawValue: SemanticMapLens.cluster.rawValue)
        #expect(try roundTrip(scoped) == scoped)
        #expect(scoped != SemanticMapRequest.wholeCorpus)
    }
}

// MARK: - ChronologyRangeRevisionTests (L73)

/// L73: the count that code's sets of Chronology's range raise, which keys the screen's two date pickers, so that each is
/// made again with its day and its bound together. On the Mac a compact picker bounded by its partner's day drew the day
/// clamped to the partner's old one when the seed moved both, *12/31/1969* on every fresh open.
///
/// Version history:
///   1.0 — L73: initial implementation
@Suite("Chronology's range set by code")
@MainActor
struct ChronologyRangeRevisionTests {

    /// The first moment of `year`-`month`-`day` in the device's zone, as the screen makes its days.
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day)))
    }

    @Test("Code's sets of the range raise the count where a day moves, and a reader's edit does not")
    func codesSetsRaiseTheCount() throws {
        let vm = ChronologyViewModel(rangeStart: try day(1969, 1, 1), rangeEnd: try day(1969, 12, 31))
        #expect(vm.rangeRevision == 0)
        // The seed: the corpus's latest year, a year back from its last day.
        let seedStart = try day(1991, 12, 31), seedEnd = try day(1992, 12, 31)
        vm.setRange(start: seedStart, end: seedEnd)
        #expect(vm.rangeStart == seedStart)
        #expect(vm.rangeEnd == seedEnd)
        #expect(vm.rangeRevision == 1)
        // The same days again move nothing.
        vm.setRange(start: seedStart, end: seedEnd)
        #expect(vm.rangeRevision == 1)
        // A reader's edit, through the picker's binding.
        vm.rangeStart = try day(1992, 6, 1)
        #expect(vm.rangeRevision == 1)
        // A hand-off that names one day keeps the other.
        let october1 = try day(1962, 10, 1)
        vm.setRange(start: october1, end: nil)
        #expect(vm.rangeStart == october1)
        #expect(vm.rangeEnd == seedEnd)
        #expect(vm.rangeRevision == 2)
        // A hand-off of both days, to an earlier range.
        vm.setRange(start: october1, end: try day(1962, 10, 31))
        #expect(vm.rangeRevision == 3)
        // A value that names neither day sets nothing.
        vm.setRange(start: nil, end: nil)
        #expect(vm.rangeRevision == 3)
    }
}
