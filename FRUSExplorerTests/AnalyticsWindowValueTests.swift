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

// MARK: - ChronologyRangeZoneTests (L102)

/// L102: Chronology's range stays the days picked when the device's time zone changes, in both pickers, in what *Show*
/// loads, and so in what the range's hand-offs pass on.
///
/// ## The defect
/// Chronology held its range as two moments (`ChronologyViewModel.rangeStart`, `rangeEnd`) and read their days in the
/// device's zone at the time of the read, as Search's date filter did until #2160 (L99). A picker shows the day its
/// moment falls on in the device's zone, so after a change of zone From and To showed the day before or after the day
/// picked, and *Show* loaded the moved days. The value that hands Chronology a range (`ChronologyParameters`) held two
/// moments too, and on the iPad it keys Chronology's window, which the system keeps to make the window again.
///
/// ## How a change of zone is made here
/// As `SearchDateFilterZoneTests` makes it: the view model reads in `rangeTimeZone`, which is `.autoupdatingCurrent`
/// otherwise and which a test sets to the zone before and then the zone after, so the same view model reads in the new
/// one. The changes, the times of day and the two helpers that read a picker's day are that suite's, so the two
/// screens are held to the same cases. A picker's day is read by a formatter in the zone, not by the code under test.
///
/// Version history:
///   1.0 — L102: initial implementation, three tests that change the zone under a live view model: a range picked, the
///          first range, which code sets from two dates, and a range handed over in a window's value
@Suite("Chronology's range across a change of the device's zone (L102)")
@MainActor
struct ChronologyRangeZoneTests {

    /// A view model over an empty index, reading its range's days in `zone`, on the screen's placeholder year.
    private func makeViewModel(in zone: TimeZone) throws -> (dir: URL, vm: ChronologyViewModel) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSChronologyZone-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("zone.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
                                            concurrencyLimit: 1)
        let vm = ChronologyViewModel(rangeStart: try SearchDateFilterZoneTests.date(1969, 1, 1, in: zone),
                                     rangeEnd: try SearchDateFilterZoneTests.date(1969, 12, 31, in: zone))
        vm.rangeTimeZone = zone
        vm.pipeline = pipeline
        return (dir, vm)
    }

    /// The day the picker for `date` shows in `zone`.
    private func shownDay(_ date: Date, in zone: TimeZone) -> String {
        SearchDateFilterZoneTests.shownDay(date, in: zone)
    }

    /// #2160's case on Chronology's screen, at five times of day: a pick keeps the time of day of the date the picker
    /// held (L57), so a day picked is a moment at some time of that day, which a zone further west puts on the day
    /// before and one further east on the day after.
    @Test("A day picked stays the day picked when the device's zone changes: both pickers and what Show loads",
          arguments: SearchDateFilterZoneTests.zoneChanges)
    func aPickedRangeAcrossAChangeOfZone(_ fromID: String, _ toID: String) async throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        for (hour, minute) in SearchDateFilterZoneTests.timesOfDay {
            vm.rangeTimeZone = from
            // A reader's picks, through the pickers' bindings.
            vm.rangeStart = try SearchDateFilterZoneTests.date(1962, 10, 22, at: hour, minute, in: from)
            vm.rangeEnd = try SearchDateFilterZoneTests.date(1962, 10, 31, at: hour, minute, in: from)
            // What `.autoupdatingCurrent` does when the device's zone changes: the same view model reads in the new one.
            vm.rangeTimeZone = to
            let pick = "picked at \(hour):\(minute) in \(fromID), read in \(toID)"
            #expect(shownDay(vm.rangeStart, in: to) == "1962-10-22", "From, \(pick)")
            #expect(shownDay(vm.rangeEnd, in: to) == "1962-10-31", "To, \(pick)")
            // Show, whose two days are the ones the list, its chips and the range's three hand-offs read.
            await vm.reload()
            #expect(vm.errorMessage == nil)
            #expect(vm.loadedRange == DateRange(earliest: "1962-10-22", latest: "1962-10-31"), "Show, \(pick)")
            // A pick in the new zone is held as the day the picker there shows.
            vm.rangeStart = try SearchDateFilterZoneTests.date(1962, 10, 5, at: hour, minute, in: to)
            await vm.reload()
            #expect(vm.loadedRange == DateRange(earliest: "1962-10-05", latest: "1962-10-31"),
                    "Show after a pick at \(hour):\(minute) in \(toID)")
        }
    }

    /// `ChronologyView` seeds the screen with the corpus's latest year, from the manifest's last day and a year before
    /// it, two dates made in the device's zone (`ManifestStore.corpusYearEnd(_:)`), through `setRange(start:end:)`.
    @Test("The first range, which code sets from two dates, stays its days when the device's zone changes",
          arguments: SearchDateFilterZoneTests.zoneChanges)
    func theFirstRangeAcrossAChangeOfZone(_ fromID: String, _ toID: String) async throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.setRange(start: try SearchDateFilterZoneTests.date(1991, 12, 31, in: from),
                    end: try SearchDateFilterZoneTests.date(1992, 12, 31, in: from))
        vm.rangeTimeZone = to
        #expect(shownDay(vm.rangeStart, in: to) == "1991-12-31", "From, set in \(fromID), read in \(toID)")
        #expect(shownDay(vm.rangeEnd, in: to) == "1992-12-31", "To, set in \(fromID), read in \(toID)")
        await vm.reload()
        #expect(vm.errorMessage == nil)
        #expect(vm.loadedRange == DateRange(earliest: "1991-12-31", latest: "1992-12-31"),
                "Show, set in \(fromID), read in \(toID)")
    }

    /// The word cloud's *View in Chronology* and the map's *Open in Chronology* hand Chronology a range in a
    /// `ChronologyParameters`. On the iPad that value keys Chronology's window, and the system keeps it to make the window
    /// again, as for a window left open at a quit; the window's screen applies it as `ChronologyView.apply(_:)` does. A
    /// value encoded and decoded is that value kept.
    @Test("A range handed over in a window's value is its days when the window is made again in another zone",
          arguments: SearchDateFilterZoneTests.zoneChanges)
    func aHandedRangeAcrossAChangeOfZone(_ fromID: String, _ toID: String) async throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        // The value as the two hand-offs make it, in the device's zone then.
        let handed = ChronologyParameters(rangeStart: WordCloudScope.day(fromISO: "1962-10-22", in: from),
                                          rangeEnd: WordCloudScope.day(fromISO: "1962-10-31", in: from))
        let kept = try JSONDecoder().decode(ChronologyParameters.self, from: JSONEncoder().encode(handed))
        // The window made again after the device's zone changed.
        let (dir, vm) = try makeViewModel(in: to)
        defer { try? FileManager.default.removeItem(at: dir) }
        let range = try #require(ChronologyView.handOffRange(from: kept), "the kept value names no day")
        vm.setRange(start: range.rangeStart, end: range.rangeEnd)
        #expect(shownDay(vm.rangeStart, in: to) == "1962-10-22", "From, handed over in \(fromID), read in \(toID)")
        #expect(shownDay(vm.rangeEnd, in: to) == "1962-10-31", "To, handed over in \(fromID), read in \(toID)")
        await vm.reload()
        #expect(vm.errorMessage == nil)
        #expect(vm.loadedRange == DateRange(earliest: "1962-10-22", latest: "1962-10-31"),
                "Show, handed over in \(fromID), read in \(toID)")
    }
}
