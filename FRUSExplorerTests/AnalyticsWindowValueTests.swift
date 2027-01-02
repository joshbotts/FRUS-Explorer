// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Charts
import Foundation
import SQLite3
import SwiftUI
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
///   1.2 — L102: a Chronology request names two days, and a string that names no day is no hand-off
///   1.3 — L106: Chronology's chart across a change of the device's zone (`ChronologyChartZoneTests`), which draws a
///          chart, so the file imports Charts and SwiftUI
///   1.4 — L117: a point over Chronology's chart picks the bar it is over (`ChronologyChartPickTests`), which reads the
///          drawn bars as `ChronologyChartZoneTests` does, through its bar reader, now file-private, and reads the rule's
///          cases over values
///   1.5 — L117 (answer 242): the Mac's magnifier card, centred on its bar, in the same suite
///   1.6 — L131 (#2222, #2237): where a bar or a chip takes the Mac's list, and the card's colours and its place over
///          what follows the chart (`ChronologyMacListAndCardTests`)
///   1.7 — L148 (answer 623): over the list's cap, each of the two sections the list sets apart holds every document of
///          its kind in the range (`ChronologyCappedSectionsTests`), over an index written straight to SQLite, so the
///          file imports SQLite3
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
        let params = ChronologyParameters(startDay: "1961-08-13", endDay: "1961-10-27")
        let restored = try roundTrip(params)
        #expect(restored == params)
        #expect(restored.startDay == "1961-08-13")
        #expect(restored.endDay == "1961-10-27")
    }

    @Test("two different ranges are two windows")
    func chronologyDistinctRangesDiffer() {
        let a = ChronologyParameters(startDay: "1961-01-01")
        let b = ChronologyParameters(startDay: "1962-01-01")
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
        for params in [ChronologyParameters(startDay: "1962-10-01", endDay: "1962-10-31"),
                       ChronologyParameters(startDay: "1962-10-01"),
                       ChronologyParameters(endDay: "1962-10-31"),
                       ChronologyParameters(startDay: "1962-02-30", endDay: "1962-10-31")] {
            #expect(ChronologyView.handOffRange(from: params) == params)
        }
        // A string that names no day names none here either, since the range would keep its own (L102): such a
        // value opens the screen as no value does.
        for params in [ChronologyParameters(startDay: "1962-02-30"),
                       ChronologyParameters(startDay: "1962-10-1", endDay: ""),
                       ChronologyParameters(endDay: "October 1962")] {
            #expect(ChronologyView.handOffRange(from: params) == nil, "\(params)")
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
///   1.1 — L102: the range is two days, which `setRange(startDay:endDay:)` sets; `setRange(start:end:)` sets the days its
///          dates fall on
@Suite("Chronology's range set by code")
@MainActor
struct ChronologyRangeRevisionTests {

    /// The first moment of `year`-`month`-`day` in the device's zone, as the screen makes its days.
    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day)))
    }

    @Test("Code's sets of the range raise the count where a day moves, and a reader's edit does not")
    func codesSetsRaiseTheCount() throws {
        let vm = ChronologyViewModel(startDay: "1969-01-01", endDay: "1969-12-31")
        #expect(vm.rangeRevision == 0)
        let placeholderStart = try day(1969, 1, 1)
        #expect(vm.rangeStart == placeholderStart)
        // The seed: the corpus's latest year, a year back from its last day.
        let seedStart = try day(1991, 12, 31), seedEnd = try day(1992, 12, 31)
        vm.setRange(start: seedStart, end: seedEnd)
        #expect(vm.rangeStart == seedStart)
        #expect(vm.rangeEnd == seedEnd)
        #expect(vm.rangeStartDay == "1991-12-31")
        #expect(vm.rangeEndDay == "1992-12-31")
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

    /// A hand-off's value names two days (L102), which the range takes as they are.
    @Test("A hand-off's days set the range as they are; a day it leaves out, or a string that names no day, keeps the day held")
    func aHandOffsDaysSetTheRange() {
        let vm = ChronologyViewModel(startDay: "1969-01-01", endDay: "1969-12-31")
        vm.setRange(startDay: "1962-10-22", endDay: "1962-10-31")
        #expect(vm.rangeStartDay == "1962-10-22")
        #expect(vm.rangeEndDay == "1962-10-31")
        #expect(vm.rangeRevision == 1)
        // The same days again move nothing.
        vm.setRange(startDay: "1962-10-22", endDay: "1962-10-31")
        #expect(vm.rangeRevision == 1)
        // One day named keeps the other.
        vm.setRange(startDay: nil, endDay: "1962-11-20")
        #expect(vm.rangeStartDay == "1962-10-22")
        #expect(vm.rangeEndDay == "1962-11-20")
        #expect(vm.rangeRevision == 2)
        // A string that names no day is kept out, as `nil` is.
        for notADay in ["1962-02-30", "1962-10-1", "", "October 1962"] {
            vm.setRange(startDay: notADay, endDay: notADay)
            #expect(vm.rangeStartDay == "1962-10-22", "\(notADay)")
            #expect(vm.rangeEndDay == "1962-11-20", "\(notADay)")
        }
        #expect(vm.rangeRevision == 2)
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
/// ## The fix
/// The range holds two days (`rangeStartDay`, `rangeEndDay`), and a hand-off's value names two days. The pickers' dates
/// are made from the days in the device's zone at each read, and a change of the system's zone makes the pickers again.
///
/// Version history:
///   1.0 — L102: initial implementation, three tests that change the zone under a live view model: a range picked, the
///          first range, which code sets from two dates, and a range handed over in a window's value
///   1.1 — L102: the fix. The handed value names two days, as the hand-offs now make it; a change of zone makes the
///          pickers again and moves no day; a day the zone skips whole is held; the UI test's range is two days; and the
///          range bar's wiring is read from the source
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
        let vm = ChronologyViewModel(startDay: "1969-01-01", endDay: "1969-12-31")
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
            #expect(!vm.loadFailed)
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
        #expect(!vm.loadFailed)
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
        // The value as the two hand-offs make it: the two days of the word cloud's scope, or of the map's window.
        let handed = ChronologyParameters(startDay: "1962-10-22", endDay: "1962-10-31")
        // The window as it was first opened, in the zone the device was in then.
        let (firstDir, first) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: firstDir) }
        let firstRange = try #require(ChronologyView.handOffRange(from: handed), "the value names no day")
        first.setRange(startDay: firstRange.startDay, endDay: firstRange.endDay)
        #expect(shownDay(first.rangeStart, in: from) == "1962-10-22", "From, handed over in \(fromID)")
        #expect(shownDay(first.rangeEnd, in: from) == "1962-10-31", "To, handed over in \(fromID)")
        // The window made again from the value the system kept, after the device's zone changed.
        let kept = try JSONDecoder().decode(ChronologyParameters.self, from: JSONEncoder().encode(handed))
        let (dir, vm) = try makeViewModel(in: to)
        defer { try? FileManager.default.removeItem(at: dir) }
        let range = try #require(ChronologyView.handOffRange(from: kept), "the kept value names no day")
        vm.setRange(startDay: range.startDay, endDay: range.endDay)
        #expect(shownDay(vm.rangeStart, in: to) == "1962-10-22", "From, handed over in \(fromID), read in \(toID)")
        #expect(shownDay(vm.rangeEnd, in: to) == "1962-10-31", "To, handed over in \(fromID), read in \(toID)")
        await vm.reload()
        #expect(!vm.loadFailed)
        #expect(vm.loadedRange == DateRange(earliest: "1962-10-22", latest: "1962-10-31"),
                "Show, handed over in \(fromID), read in \(toID)")
    }

    /// A change of the system's zone calls `deviceTimeZoneChanged()` (`ChronologyView.rangeBar`), which raises the count
    /// the pickers are keyed by, so each is made again with the date that stands for its day in the new zone.
    @Test("A change of the device's zone makes the pickers again and moves no day",
          arguments: SearchDateFilterZoneTests.zoneChanges)
    func aChangeOfZoneMakesThePickersAgain(_ fromID: String, _ toID: String) throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.setRange(startDay: "1962-10-22", endDay: "1962-10-31")
        let revision = vm.rangeRevision
        vm.rangeTimeZone = to
        vm.deviceTimeZoneChanged()
        #expect(vm.rangeRevision == revision + 1)
        #expect(vm.rangeStartDay == "1962-10-22")
        #expect(vm.rangeEndDay == "1962-10-31")
        #expect(vm.rangeStart == DateRange.firstMoment(ofDay: "1962-10-22", in: to))
        #expect(vm.rangeEnd == DateRange.firstMoment(ofDay: "1962-10-31", in: to))
    }

    /// Samoa's clocks skipped 30 December 2011 whole, from the 29th to the 31st. A day held is a day in every zone, so the
    /// range holds it, and loads it, in a zone that has no moment of it; its picker stands at its first moment in GMT,
    /// which skips no day, as Search's filter's does (#2160).
    @Test("A day the device's zone skips whole is held, and loaded, as any other")
    func aDayTheZoneSkipsWhole() async throws {
        let apia = try #require(TimeZone(identifier: "Pacific/Apia"))
        #expect(DateRange.firstMoment(ofDay: "2011-12-30", in: apia) == nil, "Samoa has a moment of the day it skipped")
        let firstMomentInGMT = try #require(DateRange.firstMoment(ofDay: "2011-12-30", in: .gmt))
        let (dir, vm) = try makeViewModel(in: apia)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.setRange(startDay: "2011-12-30", endDay: "2011-12-31")
        #expect(vm.rangeStartDay == "2011-12-30")
        #expect(vm.rangeStart == firstMomentInGMT)
        await vm.reload()
        #expect(!vm.loadFailed)
        #expect(vm.loadedRange == DateRange(earliest: "2011-12-30", latest: "2011-12-31"))
    }

    /// The UI tests' range (`FRUS_UI_TEST_CHRONOLOGY_RANGE`), which the UI suites run in Tokyo's and New York's zones, is
    /// the two days written.
    @Test("The UI tests' range is the two days written, and a value that does not name two days is none")
    func theUITestsRangeIsTwoDays() {
        #expect(UITestBrowseSeams.chronologyParameters(from: "1962-01-01/1962-03-31")
                == ChronologyParameters(startDay: "1962-01-01", endDay: "1962-03-31"))
        for value in ["1962-01-01", "1962-01-01/1962-02-30", "1962-1-1/1962-3-31", "1962-01-01/1962-03-31/1962-04-30"] {
            #expect(UITestBrowseSeams.chronologyParameters(from: value) == nil, "\(value)")
        }
    }

    /// The range bar is a view no unit test makes, so its wiring is read from the source: the pickers show and set their
    /// days in the zone the view model makes their dates in, and a change of the system's zone makes them again.
    @Test("The range bar is in the view model's zone, and a change of the system's zone makes its pickers again")
    func theRangeBarFollowsTheDevicesZone() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Chronology/ChronologyView.swift"),
                                encoding: .utf8)
        let start = try #require(source.range(of: "private var rangeStartPicker"), "the From picker moved")
        let end = try #require(source.range(of: "private var summaryLine", range: start.upperBound..<source.endIndex))
        let bar = source[start.lowerBound..<end.lowerBound]
        #expect(bar.contains("selection: $vm.rangeStart"), "From does not hold the view model's date for its day")
        #expect(bar.contains("selection: $vm.rangeEnd"), "To does not hold the view model's date for its day")
        #expect(bar.contains(".environment(\\.timeZone, vm.rangeTimeZone)"),
                "the pickers show their days in a zone the view model does not make their dates in")
        #expect(bar.contains("publisher(for: .NSSystemTimeZoneDidChange)"), "nothing hears a change of the system's zone")
        #expect(bar.contains("vm.deviceTimeZoneChanged()"), "a change of the system's zone leaves the pickers as they were")
        #expect(bar.contains(".id(\"from \\(vm.rangeRevision)\")"), "From is not keyed by the revision")
        #expect(bar.contains(".id(\"to \\(vm.rangeRevision)\")"), "To is not keyed by the revision")
    }
}

// MARK: - ChronologyChartZoneTests (L106)

/// L106: Chronology's chart stays where its range is when the device's time zone changes: each bar over its own day,
/// month or year, and the chart's two ends at the range's first and last buckets, until the next *Show* and after it.
///
/// ## The defect
/// A bar stands at the first moment of its bucket (`ChronologyChartBucket.date`, and a section's
/// `ChronologyDateGroup.sortDate`, which the uncapped chart's bars take), which the kit made in the process's zone at the
/// load, and the chart's two ends (`chartDomainStart`, `chartDomainEnd`) were made at the load too. Swift Charts draws a
/// bar of a date and a unit over the unit of its calendar that holds the date, and the calendar SwiftUI draws with is
/// the device's, made again when the device's zone changes (`Calendar.autoupdatingCurrent`). So after a change to a
/// zone further west, a bucket's first moment in the old zone fell in the bucket before, and each bar stood a day, a
/// month or a year early; and after any change, the chart's ends cut off its first or last bar, or showed part of a
/// bucket outside the range. L102 found it beside the range's pickers.
///
/// ## How a change of zone is made here
/// As `ChronologyRangeZoneTests` makes it: the view model reads in `rangeTimeZone`, which a test sets to the zone before
/// and then to the zone after, and `deviceTimeZoneChanged()` is what the screen calls when the system's zone changes.
/// The process's own zone does not change, so before the fix the kit's bars stood at their first moments in the
/// simulator's zone throughout. What a test expects is made here, by a calendar in the zone, and not by the code under
/// test. The chart is drawn as `ChronologyView.distributionChart` draws its bars, each binned in the view model's chart
/// calendar (`chartCalendar`), in an environment whose calendar is the new zone's.
///
/// Version history:
///   1.0 — L106: initial implementation, the defect first (decision 183): the bars, the sections and the chart's two
///          ends after a change of zone, a *Show* after it, and the chart drawn in the new zone's calendar
///   1.1 — L106, with the fix: the drawing passes each bar the view model's chart calendar, as the screen now does, where
///          it left the bar to the calendar Swift Charts reads by default, which the environment's did not decide; and
///          the screen's wiring, read from its source (`theChartBinsInTheViewModelsCalendar`)
///   1.2 — L106 (answer 214): the unit the screen draws its bars at, read from its source (`theChartDrawsAtTheLoadedUnit`),
///          the defect first (decision 183)
///   1.3 — L106 (answer 214), with the fix: the view model's unit, read by behaviour (`theChartKeepsTheLoadedUnitUntilShow`)
///   1.4 — 2026-12-31 (row L217): what VoiceOver reads along the chart (`theStopsAreTheSameInEveryZone`)
@Suite("Chronology's chart across a change of the device's zone (L106)")
@MainActor
struct ChronologyChartZoneTests {

    /// A range, the unit Chronology groups it by, and the keys of the buckets the fixture's documents fill in it.
    struct ChartRange: Sendable, CustomStringConvertible {
        let start: String
        let end: String
        let unit: Calendar.Component
        let keys: [String]
        var description: String { "\(start)…\(end) by \(unit)" }
    }

    /// The fixture's volume.
    private static let volumeId = "frus1961-63v10"

    /// The fixture's documents, one a day each.
    private static let days = ["1950-03-01", "1962-01-15", "1962-10-01", "1962-10-15", "1962-10-31", "1963-12-31",
                               "1975-06-30"]

    /// A month of days, two years of months and twenty-six years, the three units the chart draws by.
    private static let ranges = [
        ChartRange(start: "1962-10-01", end: "1962-10-31", unit: .day, keys: ["1962-10-01", "1962-10-15", "1962-10-31"]),
        ChartRange(start: "1962-01-01", end: "1963-12-31", unit: .month, keys: ["1962-01", "1962-10", "1963-12"]),
        ChartRange(start: "1950-01-01", end: "1975-12-31", unit: .year, keys: ["1950", "1962", "1963", "1975"]),
    ]

    /// The width the chart is drawn at, in points and, at a scale of 1, in pixels.
    private static let chartWidth: CGFloat = 1240

    /// `body` over an index of the fixture's volume, its seven documents dated by their datelines.
    private func withDatedIndex(_ body: @MainActor (IndexingPipeline) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSChronologyChartZone-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let documents = Self.days.enumerated().map { index, day in
            "<div type=\"document\" xml:id=\"d\(index + 1)\"><dateline><date when=\"\(day)\">\(day)</date></dateline>"
                + "<head>\(index + 1). Memorandum</head><p>Body.</p></div>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(Self.volumeId)</title></titleStmt>
          <publicationStmt><date>2003</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
        \(documents)
          </div></body></text>
        </TEI>
        """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(Self.volumeId).xml"))
        let databaseURL = dir.appendingPathComponent("chart.sqlite")
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        try await pipeline.indexVolume(Self.volumeId)
        try await body(pipeline)
    }

    /// A view model that has loaded `range`, reading it in `zone`.
    private func loaded(_ range: ChartRange, in zone: TimeZone,
                        pipeline: IndexingPipeline) async throws -> ChronologyViewModel {
        let vm = ChronologyViewModel(startDay: range.start, endDay: range.end)
        vm.rangeTimeZone = zone
        vm.pipeline = pipeline
        await vm.reload()
        #expect(!vm.loadFailed)
        #expect(vm.chartBuckets.map(\.bucketKey) == range.keys, "\(range)")
        #expect(vm.groups.map(\.bucketKey) == range.keys, "\(range)")
        return vm
    }

    /// A Gregorian calendar in `zone`.
    private static func calendar(in zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    /// The key of the bucket at `unit` that holds `day` (`yyyy-MM-dd`).
    private static func key(of day: String, at unit: Calendar.Component) -> String {
        String(day.prefix(unit == .day ? 10 : unit == .month ? 7 : 4))
    }

    /// The first moment of the bucket `key` names (`1962`, `1962-10` or `1962-10-15`) in `zone`.
    private static func firstMoment(of key: String, in zone: TimeZone) throws -> Date {
        let fields = key.split(separator: "-").compactMap { Int($0) }
        return try #require(calendar(in: zone).date(from: DateComponents(
            year: fields[0], month: fields.count > 1 ? fields[1] : 1, day: fields.count > 2 ? fields[2] : 1)))
    }

    /// The first moment of the bucket after `key`'s at `unit`, in `zone`: where `key`'s bucket ends.
    private static func firstMoment(after key: String, unit: Calendar.Component, in zone: TimeZone) throws -> Date {
        try #require(calendar(in: zone).date(byAdding: unit, value: 1, to: try firstMoment(of: key, in: zone)))
    }

    /// The chart as a reader sees it: each bar's key, name and date, and the chart's two ends.
    private static func drawn(_ vm: ChronologyViewModel) -> [String] {
        vm.chartBuckets.map { "\($0.bucketKey) \($0.label) \($0.date.timeIntervalSince1970)" }
            + ["\(vm.chartDomainStart.timeIntervalSince1970)…\(vm.chartDomainEnd.timeIntervalSince1970)"]
    }

    /// Expects each bar and each section of `vm` at its bucket's first moment in `zone`, and the chart's two ends at
    /// the first moment of `range`'s first bucket and the last second of its last.
    private func expectChart(of vm: ChronologyViewModel, _ range: ChartRange, in zone: TimeZone,
                             _ context: String) throws {
        #expect(vm.chartBuckets.map(\.bucketKey) == range.keys, "\(context)")
        for bucket in vm.chartBuckets {
            #expect(bucket.date == (try Self.firstMoment(of: bucket.bucketKey, in: zone)),
                    "the bar of \(bucket.bucketKey) stands at \(bucket.date), \(context)")
        }
        for group in vm.groups {
            #expect(group.sortDate == (try Self.firstMoment(of: group.bucketKey, in: zone)),
                    "the section of \(group.bucketKey) stands at \(group.sortDate), \(context)")
        }
        let start = try Self.firstMoment(of: Self.key(of: range.start, at: range.unit), in: zone)
        let end = try Self.firstMoment(after: Self.key(of: range.end, at: range.unit), unit: range.unit, in: zone)
            .addingTimeInterval(-1)
        #expect(vm.chartDomainStart == start, "the chart begins at \(vm.chartDomainStart), \(context)")
        #expect(vm.chartDomainEnd == end, "the chart ends at \(vm.chartDomainEnd), \(context)")
    }

    /// VoiceOver's stops go by days (row L217), and the bars by moments: midnight in Tokyo is the day before in New York.
    @Test("VoiceOver hears the same days of the chart, with the same documents, in every zone",
          arguments: SearchDateFilterZoneTests.zoneChanges)
    func theStopsAreTheSameInEveryZone(_ fromID: String, _ toID: String) async throws {
        let zones = [try #require(TimeZone(identifier: fromID)), try #require(TimeZone(identifier: toID))]
        let expected = [
            ["October 1 to 7, 1962: 1 document", "October 15 to 21, 1962: 1 document", "October 29 to 31, 1962: 1 document"],
            ["January to March 1962: 1 document", "October to December 1962: 3 documents", "October to December 1963: 1 document"],
            ["1950s: 1 document", "1960s: 5 documents", "1970 to 1975: 1 document"],
        ]
        try await withDatedIndex { pipeline in
            for (range, stops) in zip(Self.ranges, expected) {
                let vm = try await loaded(range, in: zones[0], pipeline: pipeline)
                for zone in zones {
                    vm.rangeTimeZone = zone
                    vm.deviceTimeZoneChanged()
                    #expect(vm.chartStops.map { "\($0.name): \($0.value)" } == stops, "\(range), read in \(zone.identifier)")
                }
            }
        }
    }

    /// Swift Charts gave the chart's audio graph a series for each volume, by its id, and the chart lost that graph with stops of its
    /// own (row L217; both on an iPhone under iOS 27.0).
    @Test("VoiceOver's audio graph plays all the documents of each bar, and then each volume's, with the days in their order")
    func theAudioGraphHasEachVolume() throws {
        let vm = ChronologyViewModel(startDay: "1961-04-01", endDay: "1961-04-03")
        func bar(_ day: Int, _ counts: [(String, Int)]) -> ChronologyChartBucket {
            ChronologyChartBucket(bucketKey: "1961-04-0\(day)", label: "April \(day), 1961", date: Date(timeIntervalSince1970: Double(day) * 86_400),
                                  segments: counts.map { ChronologyChartSegment(seriesKey: $0.0, count: $0.1) })
        }
        vm.chartSeries = [ChronologyChartSeries(key: "v10", total: 9), ChronologyChartSeries(key: "v01", total: 3)]
        vm.chartBuckets = [bar(1, [("v01", 1)]), bar(2, [("v10", 4), ("v01", 2)]), bar(3, [("v10", 5)])]
        func played() throws -> (days: [String]?, series: [String]) {
            let graph = vm.chartGraph(xLabel: "Date", yLabel: "Documents") { "the legend's \($0)" }
            let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: "Chronology", graph: graph))
            return ((descriptor.xAxis as? AXCategoricalDataAxisDescriptor)?.categoryOrder, descriptor.series.map { series in
                "\(series.name ?? "?"): " + series.dataPoints.map { "\($0.xValue.__category) \(Int($0.yValue?.__number ?? -1))" }.joined(separator: ", ")
            })
        }
        let both = try played()
        #expect(both.days == ["April 1, 1961", "April 2, 1961", "April 3, 1961"], "the largest volume has nothing on the first day, which comes first all the same")
        #expect(both.series == ["Documents: April 1, 1961 1, April 2, 1961 6, April 3, 1961 5",
                                "the legend's v10: April 2, 1961 4, April 3, 1961 5", "the legend's v01: April 1, 1961 1, April 2, 1961 2"])
        vm.chartSeries = [ChronologyChartSeries(key: "v10", total: 9)]
        vm.chartBuckets = [bar(2, [("v10", 4)]), bar(3, [("v10", 5)])]
        let one = try played()
        #expect(one.series == ["the legend's v10: April 2, 1961 4, April 3, 1961 5"], "a chart of one volume plays it twice")
    }

    /// The device's zone changes under a loaded chart. A bucket's first moment differs from zone to zone, so each bar and
    /// each section is dated again in the new zone, and the chart's ends are made again for the range loaded; the keys
    /// and the names (`October 15, 1962`) are the same in every zone. A *Show* in the new zone draws that chart again,
    /// and so does a change of the legend's colours, which builds the bars again from the sections.
    @Test("A change of the device's zone puts each bar, each section and the chart's two ends in the new zone",
          arguments: SearchDateFilterZoneTests.zoneChanges)
    func aChangeOfZoneDatesTheChartAgain(_ fromID: String, _ toID: String) async throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        try await withDatedIndex { pipeline in
            for range in Self.ranges {
                let vm = try await loaded(range, in: from, pipeline: pipeline)
                // The control: at the load, the chart's ends are made in the zone the range is read in.
                let start = try Self.firstMoment(of: Self.key(of: range.start, at: range.unit), in: from)
                #expect(vm.chartDomainStart == start, "\(range), loaded in \(fromID)")
                let names = vm.chartBuckets.map(\.label)
                let sections = vm.groups.map(\.displayLabel)

                // The device's zone changes, and the screen hears it (`ChronologyView.rangeBar`).
                vm.rangeTimeZone = to
                vm.deviceTimeZoneChanged()
                let context = "\(range), loaded in \(fromID), read in \(toID)"
                try expectChart(of: vm, range, in: to, context)
                #expect(vm.chartBuckets.map(\.label) == names, "a bar's name changed, \(context)")
                #expect(vm.groups.map(\.displayLabel) == sections, "a section's name changed, \(context)")

                // The legend's colours, which build the bars again from the sections.
                vm.applySeriesCount(vm.seriesCount + 1)
                try expectChart(of: vm, range, in: to, "after the legend's colours changed, \(context)")

                // Show, in the new zone, draws the chart the change left.
                let left = Self.drawn(vm)
                await vm.reload()
                #expect(!vm.loadFailed)
                #expect(Self.drawn(vm) == left, "Show drew another chart, \(context)")
            }
        }
    }

    // MARK: Drawn

    /// The plot a chart drew and where each bucket's slot lies across it, read from the chart's proxy as it draws.
    @MainActor
    private final class PlotProbe {
        /// Each bucket's slot, from its first moment to the next bucket's.
        let slots: [(start: Date, end: Date)]
        /// The plot's frame in the drawing.
        var plot: CGRect?
        /// Each slot's span across the drawing, in points.
        var slotSpans: [ClosedRange<CGFloat>] = []

        init(slots: [(start: Date, end: Date)]) { self.slots = slots }

        /// Reads the plot's frame and the slots' positions from the chart's proxy. Returns nothing a view draws.
        func record(_ proxy: ChartProxy, _ geometry: GeometryProxy) -> Bool {
            guard let anchor = proxy.plotFrame else { return false }
            let frame = geometry[anchor]
            plot = frame
            slotSpans = slots.compactMap { slot in
                guard let start = proxy.position(forX: slot.start), let end = proxy.position(forX: slot.end) else {
                    return nil
                }
                return (frame.minX + start)...(frame.minX + end)
            }
            return true
        }
    }

    /// The bars as `ChronologyView.distributionChart` draws them, a date of a unit each, over `domain`; black and red in
    /// turn, so that two bars side by side are told apart; with no axes and no legend.
    private struct DrawnChart: View {
        let buckets: [ChronologyChartBucket]
        let domain: ClosedRange<Date>
        let unit: Calendar.Component
        /// The calendar each bar is binned in, as the screen passes `ChronologyViewModel.chartCalendar`.
        let calendar: Calendar
        let probe: PlotProbe

        var body: some View {
            Chart(Array(buckets.enumerated()), id: \.element.bucketKey) { index, bucket in
                BarMark(x: .value("Date", bucket.date, unit: unit, calendar: calendar), y: .value("Documents", 1))
                    .foregroundStyle(index.isMultiple(of: 2) ? Color.black : Color.red)
            }
            .chartXScale(domain: domain)
            .chartYScale(domain: 0...1)
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    let _ = probe.record(proxy, geometry)
                    Color.clear
                }
            }
            .frame(width: ChronologyChartZoneTests.chartWidth, height: 60)
        }
    }

    /// A run of a bar's colour across one row of a drawing. File-private, for `ChronologyChartPickTests` too (L117).
    fileprivate struct BarRun: CustomStringConvertible {
        let isBlack: Bool
        let minX: CGFloat
        let maxX: CGFloat
        var description: String { "\(isBlack ? "black" : "red") \(minX)…\(maxX)" }
    }

    /// The runs of black and of red across row `y` of `image`, left to right. A pixel that blends a bar into the white
    /// around it is neither. File-private, for `ChronologyChartPickTests` too (L117).
    fileprivate static func barRuns(in image: CGImage, atY y: Int) throws -> [BarRun] {
        let pixels = try RenderedText.pixels(of: image)
        var runs: [BarRun] = []
        var current: (isBlack: Bool, start: Int)?
        for x in 0...image.width {
            var colour: Bool?
            if x < image.width {
                let offset = (y * image.width + x) * 4
                let (r, g, b) = (pixels[offset], pixels[offset + 1], pixels[offset + 2])
                if r < 80 && g < 80 && b < 80 { colour = true } else if r > 180 && g < 110 && b < 110 { colour = false }
            }
            if let run = current, colour != run.isBlack {
                runs.append(BarRun(isBlack: run.isBlack, minX: CGFloat(run.start), maxX: CGFloat(x)))
                current = nil
            }
            if current == nil, let colour { current = (colour, x) }
        }
        return runs
    }

    /// What a reader sees after the change: the chart drawn, as the screen draws it, in a calendar of the new zone, as
    /// the device's calendar is once its zone has changed. Each bar must stand inside its own bucket's slot, and each
    /// slot inside the plot, so that no bar is drawn over another bucket or cut off at either end.
    @Test("Drawn in the new zone's calendar, each bar stands whole over its own day, month or year",
          arguments: SearchDateFilterZoneTests.zoneChanges)
    func theBarsAreDrawnOverTheirBuckets(_ fromID: String, _ toID: String) async throws {
        // The premise: the calendar SwiftUI draws with, unless a view sets one, is the device's, which follows its zone.
        #expect(EnvironmentValues().calendar == Calendar.autoupdatingCurrent)
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        try await withDatedIndex { pipeline in
            for range in Self.ranges {
                let vm = try await loaded(range, in: from, pipeline: pipeline)
                vm.rangeTimeZone = to
                vm.deviceTimeZoneChanged()
                let context = "\(range), loaded in \(fromID), drawn in \(toID)"
                #expect(vm.chartCalendar.timeZone == to, "the chart's calendar is not the new zone's, \(context)")
                let probe = PlotProbe(slots: try range.keys.map { key in
                    (try Self.firstMoment(of: key, in: to), try Self.firstMoment(after: key, unit: range.unit, in: to))
                })
                let image = try RenderedText.image(
                    of: DrawnChart(buckets: vm.chartBuckets, domain: vm.chartDomainStart...vm.chartDomainEnd,
                                   unit: range.unit, calendar: vm.chartCalendar, probe: probe)
                        .environment(\.calendar, Self.calendar(in: to))
                        .environment(\.timeZone, to),
                    width: Self.chartWidth, scale: 1)
                let plot = try #require(probe.plot, "the chart drew no plot, \(context)")
                try #require(probe.slotSpans.count == range.keys.count, "a slot has no place on the chart, \(context)")
                let runs = try Self.barRuns(in: image, atY: Int(plot.midY))
                #expect(runs.count == range.keys.count, "\(runs.count) bars drawn, \(runs), \(context)")
                for (index, key) in range.keys.enumerated() {
                    let slot = probe.slotSpans[index]
                    #expect(slot.lowerBound >= plot.minX - 1.5 && slot.upperBound <= plot.maxX + 1.5,
                            "the slot of \(key), \(slot), runs off the plot, \(plot.minX)…\(plot.maxX), \(context)")
                    guard index < runs.count else { continue }
                    let run = runs[index]
                    #expect(run.isBlack == index.isMultiple(of: 2), "bar \(index) is \(run), \(runs), \(context)")
                    #expect(run.minX >= slot.lowerBound - 1.5 && run.maxX <= slot.upperBound + 1.5,
                            "the bar of \(key) is drawn at \(run.minX)…\(run.maxX), its slot is \(slot), \(context)")
                }
            }
        }
    }

    /// The chart is a view no unit test makes, so its wiring is read from the source, as `theRangeBarFollowsTheDevicesZone`
    /// reads the range bar's: each bar is binned in the view model's chart calendar, the zone its date is made in.
    @Test("The screen's chart bins each bar in the view model's chart calendar")
    func theChartBinsInTheViewModelsCalendar() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Chronology/ChronologyView.swift"),
                                encoding: .utf8)
        let start = try #require(source.range(of: "private func distributionChart"), "the chart moved")
        let end = try #require(source.range(of: ".chartXScale(domain: chartXDomain)",
                                            range: start.upperBound..<source.endIndex))
        let marks = source[start.lowerBound..<end.lowerBound]
        #expect(marks.contains("bucket.date, unit: chartUnit, calendar: vm.chartCalendar"),
                "a bar is binned in a calendar the view model does not make its date in")
        #expect(marks.components(separatedBy: "BarMark(").count == 2, "the chart draws another kind of bar")
    }

    /// The bars are bucketed at the granularity the last *Show* loaded, so the screen draws them at that unit until the
    /// next *Show*, whatever the pickers hold meanwhile (L106's finding (b), answer 214). The unit is chosen in the view,
    /// which no unit test makes, so its rule is read from the source, as the bars' calendar is above.
    @Test("The screen draws its bars at the unit they were loaded at, not at the unit of the pickers' range")
    func theChartDrawsAtTheLoadedUnit() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Chronology/ChronologyView.swift"),
                                encoding: .utf8)
        let start = try #require(source.range(of: "private var chartUnit: Calendar.Component {"), "the chart's unit moved")
        let end = try #require(source.range(of: "\n    }\n", range: start.upperBound..<source.endIndex))
        let rule = source[start.upperBound..<end.lowerBound]
        #expect(!rule.contains("vm.rangeStart") && !rule.contains("vm.rangeEnd"),
                "the chart's unit is read from the pickers' dates, which a reader moves before Show: \(rule)")
        #expect(rule.contains("vm.chartUnit"), "the chart's unit is not the one the view model loaded: \(rule)")
    }

    /// The rule the screen reads (L106, answer 214): the chart's unit is the granularity of the last load, which the
    /// pickers do not change until *Show*. A month loaded by day, then two years set in the pickers, whose sections and
    /// bars would be months.
    @Test("The chart's unit is the last load's until Show loads the pickers' range")
    func theChartKeepsTheLoadedUnitUntilShow() async throws {
        // Before a load there are no bars, and the unit is the pickers' range's: a year, by day.
        #expect(ChronologyViewModel(startDay: "1969-01-01", endDay: "1969-12-31").chartUnit == .day)
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        try await withDatedIndex { pipeline in
            let vm = try await loaded(Self.ranges[0], in: zone, pipeline: pipeline)
            #expect(vm.chartUnit == .day)
            vm.setRange(startDay: "1962-01-01", endDay: "1963-12-31")
            #expect(vm.chartUnit == .day, "the pickers' two years redrew the loaded days")
            #expect(vm.chartBuckets.map(\.bucketKey) == Self.ranges[0].keys, "the bars changed without Show")
            await vm.reload()
            #expect(!vm.loadFailed)
            #expect(vm.chartUnit == .month)
            #expect(vm.chartBuckets.map(\.bucketKey) == Self.ranges[1].keys)
        }
    }
}

// MARK: - ChronologyChartPickTests (L117)

/// L117 (L106's finding (d), the owner's answer 225): a point anywhere over a bar of Chronology's chart picks that bar's
/// bucket, at every unit the chart draws by. A tap there scrolls the list to the bucket's section, and on the Mac a hover
/// there shows the bucket's breakdown in the magnifier. Both read the bucket from the date the chart reads at the point
/// (`ChronologyView.bucket(near:proxy:geo:)`), by the view model's rule (`ChronologyViewModel.chartBucket(at:)`).
///
/// ## The defect
/// The rule took the bucket whose first moment is nearest the point's date. Swift Charts draws a bar of a date and a unit
/// over the whole of the unit that holds the date (`ChronologyChartZoneTests.theBarsAreDrawnOverTheirBuckets`), so the
/// bar stands in the middle of its bucket's slot, and past the slot's middle the next bucket's first moment is nearer.
/// Where the next bucket has a bar of its own, a tap on the right half of a bar scrolled the list to the next section,
/// and the magnifier showed the next bucket's breakdown. L106 read it from the code; nobody had seen it in the app.
///
/// ## How it is shown
/// The chart is drawn as the screen draws it: each bar binned in the view model's chart calendar at the loaded unit, over
/// the chart's domain. As it draws, the chart's own proxy gives the date at the middle of each column of the plot, read
/// as the screen reads a tap there: the point's x less the plot's origin. Every column inside a bar's slot, a pixel clear
/// of each edge, must pick that bar. Only a bar with another in the next slot can be mistaken, so the fixture's documents
/// fall on neighbouring days, months and years.
///
/// ## The rule
/// A date picks the bar whose slot holds it, from its bucket's first moment to the next bucket's, in the calendar the
/// bars are binned in (`ChronologyViewModel.chartBucket(at:among:unit:calendar:)`); over the space between bars, the
/// bar whose slot is nearest, the earlier on a tie. Its cases are read over values: the last instant of a slot, a day
/// whose midnight was skipped, a tie across an empty month, and the bars in either order.
///
/// ## The magnifier's card (answer 242)
/// On the Mac the card a hover shows is centred on a date the view model gives for the bar
/// (`ChronologyViewModel.magnifierAnchor(for:)`). It was the bucket's first moment, the start of the bar's slot, so the
/// card's middle stood over the bar's left edge. The same drawing reads where that date stands, which must be the
/// middle of the bar; the Mac's placing of the card is read from its source.
///
/// Version history:
///   1.0 — L117: initial implementation, the defect first (decision 183), with the screen's wiring read from its source
///   1.1 — L117 (answer 225): the rule's cases over values, after the fix
///   1.2 — L117 (answer 242): the magnifier's card, drawn and read from the source, the defect first
@Suite("A point over Chronology's chart picks the bar it is over (L117)")
@MainActor
struct ChronologyChartPickTests {

    private typealias ChartRange = ChronologyChartZoneTests.ChartRange

    /// The fixture's volume.
    private static let volumeId = "frus1961-63v11"

    /// The fixture's documents, one a day each, on neighbouring days, months and years.
    private static let days = ["1961-12-31", "1962-09-30", "1962-10-01", "1962-10-02", "1962-10-31", "1962-11-01",
                               "1963-01-01"]

    /// A month by day, two years by month and twenty-six years by year, each with bars side by side.
    private static let ranges = [
        ChartRange(start: "1962-10-01", end: "1962-10-31", unit: .day, keys: ["1962-10-01", "1962-10-02", "1962-10-31"]),
        ChartRange(start: "1962-01-01", end: "1963-12-31", unit: .month,
                   keys: ["1962-09", "1962-10", "1962-11", "1963-01"]),
        ChartRange(start: "1950-01-01", end: "1975-12-31", unit: .year, keys: ["1961", "1962", "1963"]),
    ]

    /// The width the chart is drawn at, in points and, at a scale of 1, in pixels.
    private static let chartWidth: CGFloat = 1240

    /// `body` over an index of the fixture's volume, its documents dated by their datelines.
    private func withIndex(_ body: @MainActor (IndexingPipeline) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSChronologyChartPick-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let documents = Self.days.enumerated().map { index, day in
            "<div type=\"document\" xml:id=\"d\(index + 1)\"><dateline><date when=\"\(day)\">\(day)</date></dateline>"
                + "<head>\(index + 1). Memorandum</head><p>Body.</p></div>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(Self.volumeId)</title></titleStmt>
          <publicationStmt><date>2003</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
        \(documents)
          </div></body></text>
        </TEI>
        """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(Self.volumeId).xml"))
        let databaseURL = dir.appendingPathComponent("chart.sqlite")
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        try await pipeline.indexVolume(Self.volumeId)
        try await body(pipeline)
    }

    /// A view model that has loaded `range`, reading it in `zone`.
    private func loaded(_ range: ChartRange, in zone: TimeZone,
                        pipeline: IndexingPipeline) async throws -> ChronologyViewModel {
        let vm = ChronologyViewModel(startDay: range.start, endDay: range.end)
        vm.rangeTimeZone = zone
        vm.pipeline = pipeline
        await vm.reload()
        #expect(!vm.loadFailed)
        #expect(vm.chartBuckets.map(\.bucketKey) == range.keys, "\(range)")
        #expect(vm.chartUnit == range.unit, "\(range)")
        return vm
    }

    /// The slot of the bucket `key` names at `unit` in `zone`: from its first moment to the next bucket's, which a
    /// calendar in the zone makes, not the code under test.
    private static func slot(of key: String, unit: Calendar.Component,
                             in zone: TimeZone) throws -> (start: Date, end: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let fields = key.split(separator: "-").compactMap { Int($0) }
        let start = try #require(calendar.date(from: DateComponents(
            year: fields[0], month: fields.count > 1 ? fields[1] : 1, day: fields.count > 2 ? fields[2] : 1)))
        return (start, try #require(calendar.date(byAdding: unit, value: 1, to: start)))
    }

    /// What a chart drew, read from its proxy as it drew: the plot's frame, each slot's span across the drawing, and the
    /// date the chart reads at the middle of each whole column of the plot, as the screen reads a tap there.
    @MainActor
    private final class PickProbe {
        /// Each bucket's slot, from its first moment to the next bucket's.
        let slots: [(start: Date, end: Date)]
        /// The plot's frame in the drawing.
        var plot: CGRect?
        /// Each slot's span across the drawing, in points.
        var slotSpans: [ClosedRange<CGFloat>] = []
        /// The date at the middle of each whole column of the plot, by the column's x in the drawing.
        var dates: [Int: Date] = [:]
        /// The dates the Mac's magnifier card is centred on, one a bar (answer 242).
        let cardDates: [Date]
        /// Where each of ``cardDates`` stands across the drawing, in points.
        var cardXs: [CGFloat] = []

        init(slots: [(start: Date, end: Date)], cardDates: [Date] = []) {
            self.slots = slots
            self.cardDates = cardDates
        }

        /// Reads the plot, the slots, the cards' places and the columns' dates from the chart's proxy. Returns nothing a
        /// view draws.
        func record(_ proxy: ChartProxy, _ geometry: GeometryProxy) -> Bool {
            guard let anchor = proxy.plotFrame else { return false }
            let frame = geometry[anchor]
            plot = frame
            slotSpans = slots.compactMap { slot in
                guard let start = proxy.position(forX: slot.start), let end = proxy.position(forX: slot.end) else {
                    return nil
                }
                return (frame.minX + start)...(frame.minX + end)
            }
            // As `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)` places the card: the date's x, plus the plot's.
            cardXs = cardDates.compactMap { date in proxy.position(forX: date).map { frame.minX + $0 } }
            dates = [:]
            var column = Int(frame.minX.rounded(.up))
            while CGFloat(column) + 1 <= frame.maxX {
                // As `ChronologyView.bucket(near:proxy:geo:)` reads a tap: the point's x less the plot's origin.
                if let date = proxy.value(atX: CGFloat(column) + 0.5 - frame.origin.x, as: Date.self) {
                    dates[column] = date
                }
                column += 1
            }
            return true
        }
    }

    /// The bars as `ChronologyView.distributionChart` draws them, a date of a unit each in the view model's chart
    /// calendar, over its domain; black and red in turn, so that two bars side by side are told apart.
    private struct DrawnChart: View {
        let buckets: [ChronologyChartBucket]
        let domain: ClosedRange<Date>
        let unit: Calendar.Component
        let calendar: Calendar
        let probe: PickProbe

        var body: some View {
            Chart(Array(buckets.enumerated()), id: \.element.bucketKey) { index, bucket in
                BarMark(x: .value("Date", bucket.date, unit: unit, calendar: calendar), y: .value("Documents", 1))
                    .foregroundStyle(index.isMultiple(of: 2) ? Color.black : Color.red)
            }
            .chartXScale(domain: domain)
            .chartYScale(domain: 0...1)
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    let _ = probe.record(proxy, geometry)
                    Color.clear
                }
            }
            .frame(width: ChronologyChartPickTests.chartWidth, height: 60)
        }
    }

    /// `columns` as runs of neighbouring columns: `431…448`.
    private static func runs(of columns: [Int]) -> String {
        var runs: [ClosedRange<Int>] = []
        for column in columns.sorted() {
            if let last = runs.last, last.upperBound + 1 == column {
                runs[runs.count - 1] = last.lowerBound...column
            } else {
                runs.append(column...column)
            }
        }
        return runs.map { "\($0.lowerBound)…\($0.upperBound)" }.joined(separator: ", ")
    }

    /// Each column over a bar's slot, a pixel clear of either edge, picks that bar: the left half and the right, at a
    /// day, a month and a year, in a zone west of GMT and one east of it.
    @Test("A point anywhere over a bar's slot picks that bar, by day, by month and by year",
          arguments: ["America/New_York", "Asia/Kolkata"])
    func aPointOverABarPicksItsBucket(_ zoneID: String) async throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        try await withIndex { pipeline in
            for range in Self.ranges {
                let vm = try await loaded(range, in: zone, pipeline: pipeline)
                let context = "\(range), in \(zoneID)"
                let probe = PickProbe(slots: try range.keys.map { try Self.slot(of: $0, unit: range.unit, in: zone) })
                let image = try RenderedText.image(
                    of: DrawnChart(buckets: vm.chartBuckets, domain: vm.chartDomainStart...vm.chartDomainEnd,
                                   unit: vm.chartUnit, calendar: vm.chartCalendar, probe: probe)
                        .environment(\.calendar, vm.chartCalendar)
                        .environment(\.timeZone, zone),
                    width: Self.chartWidth, scale: 1)
                let plot = try #require(probe.plot, "the chart drew no plot, \(context)")
                try #require(probe.slotSpans.count == range.keys.count, "a slot has no place on the chart, \(context)")
                let bars = try ChronologyChartZoneTests.barRuns(in: image, atY: Int(plot.midY))
                try #require(bars.count == range.keys.count, "\(bars.count) bars drawn, \(bars), \(context)")
                for (index, key) in range.keys.enumerated() {
                    let slot = probe.slotSpans[index]
                    let bar = bars[index]
                    // The premise: the bar stands inside its slot (L106's `theBarsAreDrawnOverTheirBuckets`).
                    #expect(bar.minX >= slot.lowerBound - 1.5 && bar.maxX <= slot.upperBound + 1.5,
                            "the bar of \(key) is drawn at \(bar), its slot is \(slot), \(context)")
                    var columns = 0
                    var others: [String: [Int]] = [:]
                    for (column, date) in probe.dates
                    where CGFloat(column) + 0.5 > slot.lowerBound + 1 && CGFloat(column) + 0.5 < slot.upperBound - 1 {
                        columns += 1
                        let picked = vm.chartBucket(at: date)
                        let pickedKey = picked?.bucketKey ?? "no bar"
                        if pickedKey != key { others[pickedKey, default: []].append(column) }
                    }
                    #expect(columns > 20, "only \(columns) columns lie over the slot of \(key), \(slot), \(context)")
                    // Bound before the expectation: the macros take no key path or closure among their arguments.
                    let wrongCount = others.values.reduce(0) { $0 + $1.count }
                    let wrong = others.keys.sorted()
                        .map { "\($0) at x = \(Self.runs(of: others[$0] ?? []))" }
                        .joined(separator: "; ")
                    #expect(others.isEmpty,
                            """
                            of the \(columns) columns over the slot of \(key), \(slot), whose bar is drawn at \(bar), \
                            \(wrongCount) picked another bar: \(wrong), \(context)
                            """)
                }
            }
        }
    }

    /// The chart is a view no unit test makes, so its wiring is read from the source, as `ChronologyChartZoneTests`
    /// reads the bars' calendar: the tap and the Mac's hover each pick through `bucket(near:proxy:geo:)`, which reads the
    /// date at the point and asks the view model's rule, with no rule of its own.
    @Test("The screen's tap and hover pick a bar by the view model's rule")
    func theScreenPicksByTheViewModelsRule() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = NaturalLanguageReadinessScanTests.code(try String(
            contentsOf: root.appending(path: "FRUSExplorer/Chronology/ChronologyView.swift"), encoding: .utf8))
        let chart = try #require(source.range(of: "private func distributionChart("), "the chart moved")
        let chartBody = source[try #require(NaturalLanguageReadinessScanTests.braceBody(in: source,
                                                                                        after: chart.upperBound))]
        #expect(chartBody.components(separatedBy: "bucket(near: location, proxy: proxy, geo: geo)").count == 3,
                "the tap and the hover no longer both pick through bucket(near:proxy:geo:)")
        let pick = try #require(source.range(
            of: "private func bucket(near location: CGPoint, proxy: ChartProxy, geo: GeometryProxy)"), "the pick moved")
        let pickBody = source[try #require(NaturalLanguageReadinessScanTests.braceBody(in: source,
                                                                                       after: pick.upperBound))]
        #expect(pickBody.contains("let xInPlot = location.x - geo[plotAnchor].origin.x"),
                "the point is no longer read in the plot's space: \(pickBody)")
        #expect(pickBody.contains("return vm.chartBucket(at: target)"),
                "the point's date is not handed to the view model's rule: \(pickBody)")
        #expect(!pickBody.contains("chartBuckets"), "the screen picks a bar by a rule of its own: \(pickBody)")
    }

    // MARK: The magnifier's card (answer 242)

    /// On the Mac a hover shows its bar's breakdown in a card centred on the date the view model gives
    /// (`ChronologyViewModel.magnifierAnchor(for:)`). Drawn as the screen draws the chart, that date must stand at the
    /// middle of its bar, within a pixel and a half, at a day, a month and a year, in a zone west of GMT and one east of
    /// it. No test target runs on the Mac; the card is placed at this date alone (`theMagnifierIsPlacedByTheViewModelsDate`).
    @Test("The magnifier's card is centred on the middle of its bar, by day, by month and by year",
          arguments: ["America/New_York", "Asia/Kolkata"])
    func theMagnifierCentresOnItsBar(_ zoneID: String) async throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        try await withIndex { pipeline in
            for range in Self.ranges {
                let vm = try await loaded(range, in: zone, pipeline: pipeline)
                let context = "\(range), in \(zoneID)"
                let probe = PickProbe(slots: [], cardDates: vm.chartBuckets.map { vm.magnifierAnchor(for: $0) })
                let image = try RenderedText.image(
                    of: DrawnChart(buckets: vm.chartBuckets, domain: vm.chartDomainStart...vm.chartDomainEnd,
                                   unit: vm.chartUnit, calendar: vm.chartCalendar, probe: probe)
                        .environment(\.calendar, vm.chartCalendar)
                        .environment(\.timeZone, zone),
                    width: Self.chartWidth, scale: 1)
                let plot = try #require(probe.plot, "the chart drew no plot, \(context)")
                let bars = try ChronologyChartZoneTests.barRuns(in: image, atY: Int(plot.midY))
                try #require(bars.count == range.keys.count, "\(bars.count) bars drawn, \(bars), \(context)")
                try #require(probe.cardXs.count == bars.count, "a card's date has no place on the chart, \(context)")
                for (index, key) in range.keys.enumerated() {
                    let bar = bars[index]
                    let middle = (bar.minX + bar.maxX) / 2
                    let cardX = probe.cardXs[index]
                    #expect(abs(cardX - middle) <= 1.5,
                            """
                            the card over \(key) is centred at x = \(cardX), and its bar is drawn at \(bar), whose \
                            middle is \(middle), \(context)
                            """)
                }
            }
        }
    }

    /// The card's place is read from the source, as the pick's is: the Mac's `magnifierOffsetX(forBucketKey:proxy:geo:)`
    /// centres the card on the view model's date for its bar, and takes no date of its own.
    @Test("The Mac's magnifier card is placed at the view model's date for its bar")
    func theMagnifierIsPlacedByTheViewModelsDate() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = NaturalLanguageReadinessScanTests.code(try String(
            contentsOf: root.appending(path: "FRUSExplorer/Chronology/ChronologyView.swift"), encoding: .utf8))
        let offset = try #require(source.range(of: "private func magnifierOffsetX(forBucketKey key: String"),
                                  "the card's placing moved")
        let body = source[try #require(NaturalLanguageReadinessScanTests.braceBody(in: source,
                                                                                   after: offset.upperBound))]
        #expect(body.contains("proxy.position(forX: vm.magnifierAnchor(for: bucket))"),
                "the card is not placed at the view model's date: \(body)")
        #expect(!body.contains("position(forX: bucket.date)"), "the card is placed at its bar's first moment: \(body)")
    }

    // MARK: The rule, over values

    /// A Gregorian calendar in the zone `zoneID` names.
    private static func calendar(_ zoneID: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zoneID))
        return calendar
    }

    /// A bar of the bucket `key` names at `unit`, dated at the bucket's first moment in `calendar`, as the view model
    /// dates its bars. The first moment is the calendar's (`dateInterval(of:for:)` of the bucket's noon), so a day whose
    /// midnight was skipped begins when the calendar says it does.
    private static func bar(_ key: String, _ unit: Calendar.Component,
                            in calendar: Calendar) throws -> ChronologyChartBucket {
        let fields = key.split(separator: "-").compactMap { Int($0) }
        let noon = try #require(calendar.date(from: DateComponents(
            year: fields[0], month: fields.count > 1 ? fields[1] : 1, day: fields.count > 2 ? fields[2] : 1, hour: 12)))
        let start = try #require(calendar.dateInterval(of: unit, for: noon)).start
        return ChronologyChartBucket(bucketKey: key, label: key, date: start, segments: [])
    }

    /// The key of the bar `date` picks among `bars`, in their order and reversed, which must agree.
    private static func pick(_ date: Date, among bars: [ChronologyChartBucket], _ unit: Calendar.Component,
                             in calendar: Calendar) -> String {
        let forward = ChronologyViewModel.chartBucket(at: date, among: bars, unit: unit, calendar: calendar)
        let backward = ChronologyViewModel.chartBucket(at: date, among: Array(bars.reversed()), unit: unit,
                                                       calendar: calendar)
        let keys = [forward?.bucketKey ?? "no bar", backward?.bucketKey ?? "no bar"]
        return keys[0] == keys[1] ? keys[0] : "\(keys[0]) forward, \(keys[1]) reversed"
    }

    @Test("A date picks the bar whose slot holds it, to the last instant before the next bar's")
    func aDatePicksTheSlotThatHoldsIt() throws {
        let calendar = try Self.calendar("America/New_York")
        let bars = try ["1962-10-01", "1962-10-02"].map { try Self.bar($0, .day, in: calendar) }
        let first = bars[0].date
        let second = bars[1].date
        #expect(Self.pick(first, among: bars, .day, in: calendar) == "1962-10-01")
        #expect(Self.pick(first.addingTimeInterval(18 * 3600), among: bars, .day, in: calendar) == "1962-10-01",
                "six in the evening is past the bar's middle, and the bar is still its day's")
        #expect(Self.pick(second.addingTimeInterval(-1), among: bars, .day, in: calendar) == "1962-10-01")
        #expect(Self.pick(second, among: bars, .day, in: calendar) == "1962-10-02",
                "the first instant of a slot is that slot's")
        #expect(Self.pick(second.addingTimeInterval(23 * 3600), among: bars, .day, in: calendar) == "1962-10-02")
    }

    @Test("A day whose midnight was skipped is as long as the bar drawn over it")
    func aDayWithoutItsMidnight() throws {
        // São Paulo moved its clocks from midnight to one on 4 November 2018, so that day had 23 hours, from 1 a.m.
        let calendar = try Self.calendar("America/Sao_Paulo")
        let bars = try ["2018-11-03", "2018-11-04", "2018-11-05"].map { try Self.bar($0, .day, in: calendar) }
        let short = try #require(calendar.dateInterval(of: .day, for: bars[1].date))
        try #require(short.duration == 23 * 3600, "the fixture's day is to have lost its midnight: \(short)")
        #expect(Self.pick(bars[1].date.addingTimeInterval(-1), among: bars, .day, in: calendar) == "2018-11-03")
        #expect(Self.pick(bars[1].date, among: bars, .day, in: calendar) == "2018-11-04")
        #expect(Self.pick(bars[1].date.addingTimeInterval(12 * 3600), among: bars, .day, in: calendar) == "2018-11-04",
                "1 p.m. on the short day is nearer the next day's first moment, and is still its own day's")
        #expect(Self.pick(bars[2].date.addingTimeInterval(-1), among: bars, .day, in: calendar) == "2018-11-04")
    }

    @Test("Between two bars a date picks the nearer slot's bar, and the earlier on a tie")
    func betweenTwoBars() throws {
        // February 1962 has no bar: its slot runs 28 days, from the end of January's to the start of March's.
        let calendar = try Self.calendar("America/New_York")
        let bars = try ["1962-01", "1962-03"].map { try Self.bar($0, .month, in: calendar) }
        let february = try #require(calendar.dateInterval(of: .month, for: bars[0].date.addingTimeInterval(40 * 86_400)))
        let middle = february.start.addingTimeInterval(february.duration / 2)
        #expect(Self.pick(february.start, among: bars, .month, in: calendar) == "1962-01")
        #expect(Self.pick(middle.addingTimeInterval(-1), among: bars, .month, in: calendar) == "1962-01")
        #expect(Self.pick(middle, among: bars, .month, in: calendar) == "1962-01", "a tie goes to the earlier bar")
        #expect(Self.pick(middle.addingTimeInterval(1), among: bars, .month, in: calendar) == "1962-03")
        // Before the first bar and after the last, the bar at that end.
        #expect(Self.pick(bars[0].date.addingTimeInterval(-86_400), among: bars, .month, in: calendar) == "1962-01")
        #expect(Self.pick(bars[1].date.addingTimeInterval(40 * 86_400), among: bars, .month, in: calendar) == "1962-03")
        #expect(Self.pick(middle, among: [], .month, in: calendar) == "no bar")
    }
}

// MARK: - ChronologyMacListAndCardTests (L131)

/// L131 (#2222, #2236, #2237): on the Mac, a bar of Chronology's chart and the two chips under it take the list to their
/// day or section, and the card a hover shows can be read to its foot, in the colours the chart draws, and still follows
/// the pointer after a date is typed.
///
/// ## The defects
/// - **#2222, the jump.** A Mac `List` counts each row it hasn't drawn as 24 pt, and Chronology's rows are about 62. A bar
///   scrolled the list with an animation, which sets out for the place that count gives and stops short: in the release
///   candidate's check copy, October 24, 1962's bar took the list to October 19, and five more clicks crept on to the
///   24th. Each chip asked for its scroll in the action that showed its section, before the list held the section, so
///   the list didn't move. The Cross-Reference graph's reference list scrolled to a pinned node's row the same way.
/// - **#2237, the card.** The card hangs from the 150-pt chart, the first item of a column whose later items draw over
///   it: the chips' lines printed over the card, and the list covered the rest. A volume the chart folds into *Other
///   volumes*, which the chart draws gray, took the accent colour on the card.
/// - **#2236, the card after a typed date.** A key typed in a date field hides the pointer until it moves (AppKit's
///   `NSCursor.setHiddenUntilMouseMoves(_:)`). Once the pointer had come back that way, the chart's `.onContinuousHover`
///   followed it no more, until the app was left and returned to, so the card stayed on the bar it showed.
///
/// ## How it is shown
/// No test target runs on the Mac, and the list and the card are views no unit test makes. The scroll was measured in a
/// self-driving harness with October 1962's 525 documents in Chronology's rows, sections and chips, on macOS 27.3: an
/// animated scroll stopped short of each bar's day until the second or third click, and a scroll at once landed on the
/// day at the first click, in either direction; a chip's scroll landed once its section was in the list. Here the
/// screens' wiring is read from their source, and the card's colour rule is read over values. The rule is the view
/// model's (`ChronologyViewModel.magnifierSeriesKey(for:among:)`), moved there unchanged from the view first, so that
/// its test failed on the old rule (decision 183). #2236 was found with the real pointer in a test app of one date field
/// and one hover area, plain or a chart like Chronology's, on macOS 27.3: a typed digit stopped the hover each time, and
/// telling AppKit at once after the key that the pointer is shown kept it following, after a digit and after Tab; told
/// at the first move after, or with every view's tracking areas made again, the hover stayed stopped. The check copy
/// shows each, before and after.
///
/// Version history:
///   1.0 — L131: initial implementation, the defects first
///   1.1 — L148: the card after a key typed in another window, the defect first
@Suite("Chronology on the Mac: a bar or a chip takes the list where it says, and the card reads whole (L131)")
@MainActor
struct ChronologyMacListAndCardTests {

    /// A day's ten documents in four volumes, `vA` the most, which a chart of two series draws as `vA` and *Other
    /// volumes*.
    private static func day() -> ChronologyDateGroup {
        let rows = [("vA", 4), ("vB", 3), ("vC", 2), ("vD", 1)].flatMap { volume, count in
            (1...count).map { number in
                ChronologyRow(volumeId: volume, documentId: "d\(number)", header: "Header", dateline: nil, summary: nil,
                              dateISO: "1962-10-24", dateISOMax: "1962-10-24", precision: .day, certainty: .exact,
                              isEditorialNote: false, isFrontMatter: false, documentNumber: nil)
            }
        }
        return ChronologyDateGroup(bucketKey: "1962-10-24", granularity: .day, sortDate: .now,
                                   displayLabel: "October 24, 1962", rows: rows, volumeCount: 4, subseriesCount: 1,
                                   editorialNoteCount: 0)
    }

    // MARK: The card's colours (#2237)

    /// A day's card breaks the day down by volume. A volume with a series of its own takes that series' colour, and one
    /// the chart folds into *Other volumes* takes Other's, which the chart and the legend draw gray.
    @Test("#2237: on the card, a volume the chart folds into Other volumes takes Other's colour, as on the chart")
    func aFoldedVolumeTakesOthersColour() throws {
        let group = Self.day()
        let chart = ChronologyViewModel.makeChart(from: [group], maxSeries: 2)
        try #require(chart.series.map(\.key) == ["vA", chronologyOtherSeriesKey],
                     "the fixture's chart is to fold three volumes: \(chart.series.map(\.key))")
        let bars = ChronologyViewModel.magnifierBreakdown(for: group)
        try #require(bars.map(\.seriesKey) == ["vA", "vB", "vC", "vD"], "the card's bars: \(bars)")
        let keys = bars.map { ChronologyViewModel.magnifierSeriesKey(for: $0, among: chart.series) }
        #expect(keys == ["vA", chronologyOtherSeriesKey, chronologyOtherSeriesKey, chronologyOtherSeriesKey],
                "the card takes \(keys) for vA to vD, where the chart draws vB, vC and vD as Other volumes")

        let vm = ChronologyViewModel(startDay: "1962-10-01", endDay: "1962-10-31")
        vm.chartSeries = chart.series
        #expect(bars.map { vm.magnifierSeriesKey(for: $0) } == keys, "the view model reads its own chart's series")
    }

    /// A month's or a year's card breaks it down by day or by month, whose bars stand for no volume and take the accent
    /// colour, whatever the chart's series.
    @Test("#2237: on the card, a day's or a month's bar takes the accent colour")
    func aDatesBarTakesTheAccent() throws {
        let rows = ["1962-10-01", "1962-10-24", "1962-10-24"].enumerated().map { index, day in
            ChronologyRow(volumeId: index == 0 ? "vA" : "vB", documentId: "d\(index)", header: "Header", dateline: nil,
                          summary: nil, dateISO: day, dateISOMax: day, precision: .day, certainty: .exact,
                          isEditorialNote: false, isFrontMatter: false, documentNumber: nil)
        }
        let month = ChronologyDateGroup(bucketKey: "1962-10", granularity: .month, sortDate: .now,
                                        displayLabel: "October 1962", rows: rows, volumeCount: 2, subseriesCount: 1,
                                        editorialNoteCount: 0)
        let chart = ChronologyViewModel.makeChart(from: [month], maxSeries: 1)
        let bars = ChronologyViewModel.magnifierBreakdown(for: month)
        try #require(bars.count == 2 && bars.allSatisfy { $0.seriesKey == nil }, "a month's bars are its days': \(bars)")
        #expect(bars.allSatisfy { ChronologyViewModel.magnifierSeriesKey(for: $0, among: chart.series) == nil })
    }

    /// The card is a Mac view no unit test makes, so its wiring is read from the source: each bar takes the colour of
    /// the series the view model gives, as the chart's foreground scale and the legend draw that series.
    @Test("#2237: the Mac's card colours each bar by the view model's rule and the chart's own colours")
    func theCardColoursByTheViewModelsRule() throws {
        let body = try Self.collapsed(Self.body(of: "private func magnifierBarColor(", in: Self.chronologyView))
        #expect(body.contains("guard let key = vm.magnifierSeriesKey(for: bar) else { return Color.accentColor }"),
                "the card does not ask the view model which series colours a bar: \(body)")
        #expect(body.contains("return seriesColor(key, index:"), "the card colours a bar its own way: \(body)")
        #expect(!body.contains("bar.seriesKey"), "the card reads the bar's own key, where the chart may fold it: \(body)")
    }

    // MARK: The card over what follows the chart (#2237)

    /// The chart is the first item of a column whose later items, the chips and the list, draw over the ones before
    /// them. Raised above them, the chart draws its card over them, to its foot.
    @Test("#2237: the chart is drawn over the chips and the list, so its card reads to its foot")
    func theChartIsDrawnOverWhatFollowsIt() throws {
        let content = try Self.collapsed(Self.body(of: "private var loadedContent: some View", in: Self.chronologyView))
        #expect(content.contains("chartPane(scrollProxy: proxy) .zIndex(1)"),
                "the chart is drawn under what follows it, which hides its card's foot: \(content)")
    }

    // MARK: Where a bar or a chip takes the list (#2222)

    /// A bar scrolls the list through `ScrollViewProxy.scrollList(to:anchor:)`, which scrolls a Mac list at once
    /// (`MacListScrollSourceTests` pins that), and no longer animates the scroll itself.
    @Test("#2222: a bar takes the list to its day through scrollList(to:anchor:)")
    func aBarScrollsThroughTheHelper() throws {
        let chart = try Self.collapsed(Self.body(of: "private func distributionChart(", in: Self.chronologyView))
        #expect(chart.contains("scrollProxy.scrollList(to: nearest.bucketKey, anchor: .top)"),
                "a bar does not take the list to its day through scrollList(to:anchor:): \(chart)")
        #expect(!chart.contains("scrollTo("), "the chart scrolls the list itself: \(chart)")
    }

    /// A chip shows its section, and the list goes there from an `onChange` of the state that shows it, once the
    /// section is in the list. Asked in the chip's own action, the scroll came before the section was there.
    @Test("#2222: a chip shows its section, and the list goes to it once the section is in the list")
    func aChipScrollsOnceItsSectionIsInTheList() throws {
        let source = try Self.source(Self.chronologyView)
        for chip in ["spanningChip", "overflowChip"] {
            let declaration = try #require(
                source.range(of: "private func \(chip)(") ?? source.range(of: "private var \(chip):"),
                "\(chip) moved")
            let body = Self.collapsed(String(source[try #require(
                NaturalLanguageReadinessScanTests.braceBody(in: source, after: declaration.upperBound))]))
            #expect(!body.contains("scrollTo(") && !body.contains("scrollList("),
                    "\(chip) scrolls in its own action, before its section is in the list: \(body)")
        }
        let content = try Self.collapsed(Self.body(of: "private var loadedContent: some View", in: Self.chronologyView))
        for (state, section) in [("showSpanning", "spanningSectionID"), ("showOverflow", "overflowSectionID")] {
            #expect(content.contains(
                ".onChange(of: \(state)) { _, shown in if shown { proxy.scrollList(to: Self.\(section), anchor: .top) } }"),
                    "the list does not go to the section \(state) shows once it is in the list: \(content)")
        }
    }

    /// The reference list beside the Cross-Reference graph goes to a pinned node's row the same way, on the Mac and the
    /// iPad.
    @Test("#2222: the reference list goes to a pinned node's row through scrollList(to:anchor:)")
    func theReferenceListScrollsThroughTheHelper() throws {
        let list = try Self.collapsed(Self.body(of: "private var referenceList: some View",
                                                in: "FRUSExplorer/CrossReference/ReferenceListPanel.swift"))
        #expect(list.contains("proxy.scrollList(to: newKey, anchor: .center)"),
                "the list does not go to a pinned node's row through scrollList(to:anchor:): \(list)")
        #expect(!list.contains("scrollTo("), "the list scrolls to a row itself: \(list)")
    }

    // MARK: The card after a typed date (#2236)

    /// The range bar carries, on the Mac, a view whose key monitor tells AppKit the pointer is shown once a key typed in a
    /// date field of its own window has been handled, and lets every key through; it takes its monitor out when it leaves
    /// the window. The keeper is a Mac view no unit test makes, so its wiring is read from the source.
    @Test("#2236: on the Mac, a key typed in a date field of Chronology's window leaves the pointer shown, so the card follows it")
    func aTypedDateLeavesThePointerShown() throws {
        let bar = try Self.collapsed(Self.body(of: "private var rangeBar: some View", in: Self.chronologyView))
        #expect(bar.contains("#if os(macOS) .background(PointerStaysShownWhileTyping()) #endif"),
                "the range bar does not keep the pointer shown while a date is typed: \(bar)")
        let keeper = try Self.collapsed(Self.body(of: "override func viewDidMoveToWindow()", in: Self.chronologyView))
        for part in ["NSEvent.addLocalMonitorForEvents(matching: .keyDown)", "event.window === window",
                     "window.firstResponder is NSDatePicker",
                     "DispatchQueue.main.async { NSCursor.setHiddenUntilMouseMoves(false) }", "return event",
                     "NSEvent.removeMonitor(monitor)"] {
            #expect(keeper.contains(part), "the keeper's monitor lacks `\(part)`: \(keeper)")
        }
    }

    // MARK: The card after a key typed in another window (L148)

    /// On the Mac the chart's overlay follows the pointer with a tracking area of its own, where SwiftUI's
    /// `.onContinuousHover` stopped after a letter typed in another window, such as the Search window's field, until
    /// the app was left and returned to. The tracking view is a Mac view no unit test makes, so its wiring is read from
    /// the source: the overlay takes the hovered bar from the area's place and clears it when the pointer leaves, and
    /// the view tracks the pointer over its visible rect while the app is active, in SwiftUI's coordinates, leaving
    /// every click to the chart's tap.
    @Test("L148: on the Mac the chart follows the pointer with a tracking area, where SwiftUI's hover stopped")
    func theCardFollowsWithATrackingArea() throws {
        let overlay = try Self.collapsed(Self.body(of: ".chartOverlay", in: Self.chronologyView))
        #expect(!overlay.contains(".onContinuousHover"),
                "the chart's overlay still follows with SwiftUI's hover: \(overlay)")
        #expect(overlay.contains("PointerTrackingArea { point in if let location = point { hoveredBucketKey = "
                                 + "bucket(near: location, proxy: proxy, geo: geo)?.bucketKey } else { "
                                 + "hoveredBucketKey = nil } }"),
                "the chart's overlay does not take the hovered bar from a tracking area: \(overlay)")
        let tracker = try Self.collapsed(Self.body(of: "final class TrackingAreaView: NSView", in: Self.chronologyView))
        for part in ["override var isFlipped: Bool { true }", "NSTrackingArea(rect: .zero", ".mouseMoved",
                     ".mouseEnteredAndExited", ".activeInActiveApp", ".inVisibleRect", "onChange?(nil)",
                     "override func hitTest(_ point: NSPoint) -> NSView? { nil }"] {
            #expect(tracker.contains(part), "the tracking view lacks `\(part)`: \(tracker)")
        }
    }

    // MARK: Reading the source

    /// The Chronology screen's file, from the repository's root.
    private static let chronologyView = "FRUSExplorer/Chronology/ChronologyView.swift"

    /// The file at `path` from the repository's root, its `//` comments taken out.
    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return NaturalLanguageReadinessScanTests.code(try String(contentsOf: root.appending(path: path), encoding: .utf8))
    }

    /// The body of the declaration that `signature` starts, in the file at `path`.
    private static func body(of signature: String, in path: String) throws -> String {
        let source = try source(path)
        let start = try #require(source.range(of: signature), "\(signature) moved")
        return String(source[try #require(NaturalLanguageReadinessScanTests.braceBody(in: source,
                                                                                      after: start.upperBound))])
    }

    /// `text` with each run of white space one space, so that a call split over lines reads as one.
    private static func collapsed(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

// MARK: - Over the cap (L148, answer 623)

/// Over the list's cap, each of the two kinds the list sets apart holds every document of that kind in the range, under
/// its chip, in either order (L148, answer 623).
///
/// The list loads at most `ChronologyViewModel.loadLimit` rows: the range's first by date, or its last with *Newest
/// first*. Until answer 623 the two sections held what of their kinds those rows held. From March 15, 1961, to June 15,
/// 1963, over a 553-volume index, the range holds 760 documents that span more than a year and 42 that extend beyond
/// it; *Oldest first* listed 721 and 40 of them, and *Newest first* 53 and 2.
///
/// The fixture writes straight to SQLite the two tables Chronology reads, since the cap takes 5,000 documents: one
/// volume's document dated inside 1962 is indexed, 4,999 more are written beside it, and on either side of them, by
/// first day, one document of each kind the list sets apart. Each order's load reaches the side it begins on and
/// leaves the other out.
///
/// Version history:
///   1.0 — L148 (answer 623): initial implementation
@Suite("Chronology over its cap: each section holds every document of its kind (L148, answer 623)")
@MainActor
struct ChronologyCappedSectionsTests {

    /// The fixture's volume.
    private static let volumeId = "frus1961-63v10"

    /// The range the fixture fills.
    private static let range = (start: "1962-01-01", end: "1962-12-31")

    /// The documents set apart, in date order: one of each kind before, by first day, the 5,000 dated inside the range,
    /// and one of each after them.
    private static let setApart = [
        (id: "spans-early", from: "1960-01-01", to: "1964-12-31"),
        (id: "beyond-early", from: "1961-12-20", to: "1962-01-05"),
        (id: "spans-late", from: "1962-12-20", to: "1965-06-30"),
        (id: "beyond-late", from: "1962-12-28", to: "1963-01-10"),
    ]

    @Test("Over the cap the two sections hold every document of their kinds in the range, in either order",
          arguments: [true, false])
    func eachSectionHoldsItsWholeKind(oldestFirst: Bool) async throws {
        try await withIndexOverTheCap { pipeline in
            let vm = ChronologyViewModel(startDay: Self.range.start, endDay: Self.range.end)
            vm.ascending = oldestFirst
            vm.pipeline = pipeline
            await vm.reload()
            let order = oldestFirst ? "Oldest first" : "Newest first"
            #expect(!vm.loadFailed)
            #expect(vm.isCapped, "\(order): the range holds more documents than the list loads")
            #expect(vm.totalShown == ChronologyViewModel.loadLimit, "\(order): the headline counts those dated inside")
            #expect(vm.spanningRows.map(\.documentId) == ["spans-early", "spans-late"],
                    "\(order): the documents that span more than a year")
            #expect(vm.overflowRows.map(\.documentId) == ["beyond-early", "beyond-late"],
                    "\(order): the documents that extend beyond the range")
        }
    }

    /// `body` over the fixture's index: the volume indexed, its one document dated June 15, 1962, and the rest
    /// written to `document_dates` and `document_cache`, the two tables Chronology's reads join. The inside
    /// documents' days run from January 1 to November 26, 1962, between the two sides' first days.
    private func withIndexOverTheCap(_ body: @MainActor (IndexingPipeline) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSChronologyCapped-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(Self.volumeId)</title></titleStmt>
          <publicationStmt><date>2003</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
            <div type="document" xml:id="d1"><dateline><date when="1962-06-15">June 15, 1962</date></dateline>
              <head>1. Memorandum</head><p>Body.</p></div>
          </div></body></text>
        </TEI>
        """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(Self.volumeId).xml"))
        let databaseURL = dir.appendingPathComponent("capped.sqlite")
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        try await pipeline.indexVolume(Self.volumeId)

        var db: OpaquePointer?
        try #require(sqlite3_open(databaseURL.path, &db) == SQLITE_OK)
        defer { sqlite3_close(db) }
        let setApart = Self.setApart.map { "('\(Self.volumeId)', '\($0.id)', '\($0.from)', '\($0.to)', 'day')" }
        let inside = ChronologyViewModel.loadLimit - 1
        let rows = """
            BEGIN;
            WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < \(inside))
            INSERT INTO document_dates (volume_id, document_id, date_iso, date_iso_max, date_precision)
            SELECT '\(Self.volumeId)', 'inside-' || i, date('1962-01-01', '+' || (i % 330) || ' days'),
                   date('1962-01-01', '+' || (i % 330) || ' days'), 'day' FROM n;
            INSERT INTO document_dates (volume_id, document_id, date_iso, date_iso_max, date_precision)
            VALUES \(setApart.joined(separator: ", "));
            INSERT INTO document_cache (volume_id, document_id, header, body_text)
            SELECT dd.volume_id, dd.document_id, dd.document_id, '' FROM document_dates dd
            WHERE NOT EXISTS (SELECT 1 FROM document_cache dc
                              WHERE dc.volume_id = dd.volume_id AND dc.document_id = dd.document_id);
            COMMIT;
            """
        try #require(sqlite3_exec(db, rows, nil, nil, nil) == SQLITE_OK, "\(String(cString: sqlite3_errmsg(db)))")
        try await body(pipeline)
    }
}
