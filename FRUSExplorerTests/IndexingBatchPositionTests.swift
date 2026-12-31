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

import Testing
import Foundation
import SwiftData
@testable import FRUSExplorer

/// The multi-volume indexing banner's "N of M" position, and the queue-grained presence
/// rule underneath it.
///
/// ## Two defects, one root
/// The position returned `nil` for entire multi-volume batches whenever downloads
/// outpaced indexing — the common case, not an edge case — because the batch-start test
/// consulted the DOWNLOAD queue to decide whether a new batch had begun. A subseries
/// downloads far faster than it indexes, so the queue was already empty, the reset
/// re-fired on every volume, and the total was pinned at 1.
///
/// Fixing that exposed the second defect, which the owner then saw on device: the banner
/// itself was keyed on the per-volume signal, which goes `nil` between volumes. It slid
/// in, ran a second or two, slid out, and slid back in — once per volume. Both are the
/// same mistake at different levels: reading a queue-level fact off a volume-level
/// signal. The position and the banner now both read ``AppState/indexingBatch``.
///
/// Version history:
///   1.0 — initial implementation, after the owner reported no queue banner on a subseries
///   2.0 — queue-grained: `indexingBatch` replaces the two loose counters, and the
///         presence rule (does the banner survive the gap between volumes?) is now
///         directly testable rather than only observable on device
@Suite("Indexing — multi-volume batch position")
@MainActor
struct IndexingBatchPositionTests {

    /// A progress update with the shape the banner cares about.
    private func update(_ volumeId: String = "v") -> IndexingProgressUpdate {
        .init(volumeId: volumeId, stage: .reading,
              completedDocuments: 10, totalDocuments: 100, docsPerSecond: 5)
    }

    @Test("A multi-volume batch reports its position")
    func multiVolumeBatchReportsPosition() {
        let state = AppState()
        state.indexingBatch = IndexingBatch(total: 27, completed: 2,
                                            latest: update("frus1969-76v01"),
                                            volumeIds: ["frus1969-76v01"])

        let position = state.indexingQueuePosition
        #expect(position?.current == 3, "1-based: two finished means we are on the third")
        #expect(position?.total == 27)
    }

    @Test("A genuine single-volume index reports no position, so the compact banner shows")
    func singleVolumeHasNoPosition() {
        let state = AppState()
        state.indexingBatch = IndexingBatch(total: 1, completed: 0, latest: update("frus1861"),
                                            volumeIds: ["frus1861"])
        #expect(state.indexingQueuePosition == nil)
    }

    @Test("No position when no queue exists")
    func idleHasNoPosition() {
        let state = AppState()
        #expect(state.indexingBatch == nil)
        #expect(state.indexingQueuePosition == nil)
    }

    @Test("A total of exactly 2 already qualifies — the threshold is not off by one")
    func twoVolumesQualifies() {
        let state = AppState()
        state.indexingBatch = IndexingBatch(total: 2, completed: 0, latest: update(), volumeIds: ["a", "b"])
        #expect(state.indexingQueuePosition?.total == 2)
    }

    // MARK: - The presence rule

    @Test("The queue survives the gap between volumes — the banner does not strobe")
    func queueSurvivesTheGapBetweenVolumes() {
        let state = AppState()
        state.indexingBatch = IndexingBatch(total: 12, completed: 3, latest: update("frus1969-76v04"),
                                            volumeIds: ["frus1969-76v04"])

        // This is exactly what `connectIndexingProgress` does on `.complete`: the
        // per-volume signal goes away while the queue does not.
        state.currentIndexingProgress = nil

        #expect(state.indexingBatch != nil, "the banner's presence must not follow one volume")
        #expect(state.indexingQueuePosition?.total == 12,
                "and the position must still read, so the banner has something to show")
    }

    @Test("The retained update keeps the banner's content alive across that gap")
    func retainedUpdateOutlivesTheVolume() {
        let state = AppState()
        state.indexingBatch = IndexingBatch(total: 12, completed: 3, latest: update("frus1969-76v04"),
                                            volumeIds: ["frus1969-76v04"])
        state.currentIndexingProgress = nil

        // The banners read `indexingBatch.latest`, never `currentIndexingProgress`. If
        // they read the latter they would render an empty volume name mid-queue.
        #expect(state.indexingBatch?.latest.volumeId == "frus1969-76v04")
    }

    @Test("Position never exceeds the total, even if completion outruns a stale estimate")
    func positionIsClampedToTotal() {
        let state = AppState()
        // The total is only ever revised upward from the backlog, but a completion can
        // land before that query returns. "Volume 13 of 12" must not be reachable.
        state.indexingBatch = IndexingBatch(total: 12, completed: 12, latest: update(), volumeIds: ["a"])
        #expect(state.indexingQueuePosition?.current == 12)
    }
}

// MARK: - IndexingBatchCountTests

/// The queue's count of its volumes, `IndexingBatch.count(_:)` and `uncount(_:)` (#1757).
///
/// ## What broke
/// The total was the download queue's length plus one, taken when the first volume began
/// indexing, and raised afterwards only by the backlog on disk. Measured on an iPhone 17 simulator
/// (iOS 27.0), a 27-volume subseries still being queued opened at "Volume 1 of 20" and read
/// "20 of 20" with seven volumes to come, and the volume that opened a queue, still listed as
/// downloading, was counted twice ("Volume 1 of 12" for eleven). The rule now counts each volume
/// once, by id, whichever list it is met in. These drive the rule with values;
/// `IndexingQueueCountTests` drives the app's own progress path.
///
/// Version history:
///   1.0 — #1757: initial implementation
///   1.1 — 2026-12-23 (row L172, the owner's answer 857): what a queue made searchable, for the card it leaves
@Suite("Indexing — the queue counts each of its volumes once (#1757)")
struct IndexingBatchCountTests {

    /// A queue with nothing counted unless given.
    private static func batch(total: Int = 0, completed: Int = 0, volumeIds: [String] = []) -> IndexingBatch {
        IndexingBatch(total: total, completed: completed,
                      latest: .init(volumeId: "v", stage: .reading, completedDocuments: 0,
                                    totalDocuments: 0, docsPerSecond: 0),
                      volumeIds: volumeIds)
    }

    @Test("Each volume the queue meets adds one, in the order met, and one met again adds nothing")
    func countsEachVolumeOnce() {
        var batch = Self.batch()
        let first = batch.count(["a", "b", "a"])
        #expect(first)
        #expect(batch.total == 2)
        #expect(batch.volumeIds == ["a", "b"])
        // Met again in another list (still downloading, then on disk), it is the same volume.
        let again = batch.count(["b", "a"])
        #expect(!again)
        #expect(batch.total == 2)
        let third = batch.count(["c"])
        #expect(third)
        #expect(batch.total == 3)
        #expect(batch.volumeIds == ["a", "b", "c"])
    }

    @Test("An empty id names no volume and is never counted")
    func anEmptyIdIsNoVolume() {
        var batch = Self.batch()
        let counted = batch.count(["", ""])
        #expect(!counted)
        #expect(batch.total == 0)
        #expect(batch.volumeIds.isEmpty)
    }

    @Test("A volume met for the first time adds one to whatever the total already holds")
    func aNewVolumeAddsToTheTotal() {
        // A volume that finished without being counted first raised the total through the
        // `.complete` floor and never joined `volumeIds`; a new volume still adds one.
        var batch = Self.batch(total: 3, completed: 3, volumeIds: ["a", "b"])
        let counted = batch.count(["c"])
        #expect(counted)
        #expect(batch.total == 4)
    }

    @Test("A download cancelled or failed for good takes its volume out of the count, until it is queued again")
    func aCancelledVolumeLeavesTheCount() {
        var batch = Self.batch()
        batch.count(["a", "b", "c"])
        let dropped = batch.uncount("b")
        #expect(dropped)
        #expect(batch.total == 2)
        #expect(batch.volumeIds == ["a", "c"])
        let requeued = batch.count(["b"])
        #expect(requeued, "queued again, it is counted again")
        #expect(batch.total == 3)
    }

    @Test("A volume the queue never counted, or whose pass already finished in it, stays as it is")
    func uncountLeavesTheRest() {
        var batch = Self.batch()
        batch.count(["a", "b"])
        let droppedUnknown = batch.uncount("z")
        #expect(!droppedUnknown)
        #expect(batch.total == 2)
        batch.completed = 1
        batch.completedVolumeIds = ["a"]
        let droppedFinished = batch.uncount("a")
        #expect(!droppedFinished, "its pass is among the finished, whatever a later download of it does")
        #expect(batch.total == 2)
        #expect(batch.volumeIds == ["a", "b"])
    }

    @Test("What a queue made searchable is its finished volumes in order, with their own documents added up (row L172)")
    func whatTheQueueMadeSearchable() {
        var batch = Self.batch()
        batch.count(["c", "a", "b"])
        #expect(batch.finished == nil, "nothing has finished")
        batch.completedVolumeIds = ["a"]
        batch.documentCounts = ["a": 123]
        #expect(batch.finished == nil, "one volume's card gives the volume's own figures")
        // “b” couldn't be indexed, so it's neither counted nor searched.
        batch.failedVolumeIds = ["b"]
        batch.completedVolumeIds = ["a", "c"]
        batch.documentCounts = ["a": 123, "c": 336]
        #expect(batch.finished == FinishedIndexingQueue(volumeIds: ["c", "a"], documentCount: 459))
        // A volume indexed again by hand meanwhile is ready too, though the queue never met it.
        batch.completedVolumeIds.insert("z")
        batch.documentCounts["z"] = 10
        #expect(batch.finished == FinishedIndexingQueue(volumeIds: ["c", "a", "z"], documentCount: 469))
        // A pass over the whole index ends once, and names no volume.
        var whole = Self.batch(total: 3, completed: 1, volumeIds: ["a", "b", "c"])
        whole.completedVolumeIds = [""]
        whole.documentCounts = ["": 900]
        #expect(whole.finished == nil)
    }

    @Test("The total never falls below the volumes already finished")
    func theTotalKeepsTheFinished() {
        // Two passes finished, one of a volume the queue never counted; the counted one is cancelled.
        var batch = Self.batch(total: 2, completed: 2, volumeIds: ["a"])
        let moved = batch.uncount("a")
        #expect(!moved)
        #expect(batch.total == 2)
        #expect(batch.volumeIds.isEmpty)
    }
}

// MARK: - IndexingGuideClaimTests

/// Which window opens the FRUS Research Guide for the session's first queue, and when the
/// session's introduction counts as spent (#1757).
///
/// ## What broke
/// The queue banner set the session's flag as it asked for the Guide, and hung the Guide on
/// itself, so the queue's end took the Guide down while the flag stayed spent: measured on an
/// iPhone 17 simulator (iOS 27.0), the launch's first 27-volume queue opened the Guide and it closed
/// by itself 13 s later, as the queue ended. The tab shell presents it now
/// (`IndexingGuideSheetModifier`), asks `AppState` for the request, and spends the flag when the
/// sheet appears. The claim and the flag are driven here with values; the presentation was looked
/// at on a simulator (the session entry of 2026-10-22 in `Planning/DEVELOPMENT-PLAN.md`).
///
/// Version history:
///   1.0 — #1757: initial implementation
///   1.1 — 2026-12-31 (row L200): in a UI test it opens by itself only for one that asks
@Suite("The FRUS Research Guide's first-queue sheet is claimed by one window and spent when it shows (#1757)")
@MainActor
struct IndexingGuideClaimTests {

    private static let windowA = SceneID("window-a")
    private static let windowB = SceneID("window-b")

    /// An `AppState` holding a queue of `total` volumes, or none.
    private static func appState(queueOf total: Int?) -> AppState {
        let state = AppState()
        if let total {
            state.indexingBatch = IndexingBatch(
                total: total, completed: 0,
                latest: .init(volumeId: "frus1969-76v01", stage: .reading, completedDocuments: 0,
                              totalDocuments: 0, docsPerSecond: 0),
                volumeIds: ["frus1969-76v01"])
        }
        return state
    }

    @Test("A window may ask only while a queue of two or more is in flight, the Guide unseen and the keyboard down")
    func whenAWindowMayAsk() {
        #expect(!Self.appState(queueOf: nil).claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false),
                "no queue")
        #expect(!Self.appState(queueOf: 1).claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false),
                "a single volume shows the compact banner and no Guide")
        #expect(!Self.appState(queueOf: 2).claimIndexingGuide(for: Self.windowA, keyboardIsVisible: true),
                "the Guide waits out a typing session, as the banner does")
        let seen = Self.appState(queueOf: 2)
        seen.hasShownIndexingEducationThisSession = true
        #expect(!seen.claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false), "already seen this session")

        let state = Self.appState(queueOf: 2)
        #expect(state.claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false))
        #expect(state.indexingGuideRequester == Self.windowA)
    }

    @Test("One window holds the request; another is refused until the first lets go")
    func oneWindowAtATime() {
        let state = Self.appState(queueOf: 27)
        #expect(state.claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false))
        #expect(!state.claimIndexingGuide(for: Self.windowB, keyboardIsVisible: false),
                "two iPad windows open one Guide between them")
        #expect(state.claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false),
                "the holder may ask again, as its countdown restarts")
        #expect(!state.releaseIndexingGuideClaim(for: Self.windowB), "a window that holds nothing withdraws nothing")
        #expect(state.indexingGuideRequester == Self.windowA)
        #expect(state.releaseIndexingGuideClaim(for: Self.windowA), "the holder withdraws its request")
        #expect(state.claimIndexingGuide(for: Self.windowB, keyboardIsVisible: false),
                "and the next queue may ask from any window")
    }

    @Test("Asking spends nothing; the Guide on screen spends the session's introduction")
    func theFlagIsSpentWhenTheGuideShows() {
        let state = Self.appState(queueOf: 27)
        #expect(state.claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false))
        #expect(!state.hasShownIndexingEducationThisSession,
                "a request that never reaches the screen leaves the next queue free to ask")
        // The request went unanswered and its queue ended: the claim goes, the session's
        // introduction stays.
        #expect(state.releaseIndexingGuideClaim(for: Self.windowA))
        #expect(state.claimIndexingGuide(for: Self.windowA, keyboardIsVisible: false))

        state.indexingGuideDidAppear()
        #expect(state.hasShownIndexingEducationThisSession)
        #expect(state.indexingGuideRequester == nil)
        #expect(!state.claimIndexingGuide(for: Self.windowB, keyboardIsVisible: false), "once a session")
        #expect(!state.releaseIndexingGuideClaim(for: Self.windowA),
                "a Guide on screen is not withdrawn when its queue ends")
    }

    #if DEBUG
    /// Row L200: the first launch on a new simulator indexes a UI suite's volume, and the Guide then opened over the suite's first
    /// test. It opens there only for a test that asks for it, and it opens for a reader as it did.
    @Test("In a UI test the Guide doesn't open by itself unless the test asks for it")
    func theGuideStaysClosedInAUITest() throws {
        let asks = UITestBrowseSeams.showGuideKey
        #expect(asks == "FRUS_UI_TEST_SHOW_GUIDE")
        #expect(!UITestBrowseSeams.keepsTheGuideClosed(in: [:]), "a reader's own launch")
        #expect(!UITestBrowseSeams.keepsTheGuideClosed(in: [asks: "1"]))
        #expect(UITestBrowseSeams.keepsTheGuideClosed(in: ["FRUS_UI_TEST_MODE": "1"]))
        #expect(UITestBrowseSeams.keepsTheGuideClosed(in: ["FRUS_UI_TEST_MODE": "1", asks: "0"]))
        #expect(!UITestBrowseSeams.keepsTheGuideClosed(in: ["FRUS_UI_TEST_MODE": "1", asks: "1"]))
        #expect(!UITestBrowseSeams.keepsTheGuideClosed(), "these tests' own process is no UI test's")

        // The shell asks before it counts down to the Guide, in a debug build alone. The banners' own link still opens it.
        let shell = try Self.code("MainTabView.swift")
        let due = try #require(shell.firstIndex(of: "private var isDue: Bool {"), "the shell no longer decides when the Guide is due")
        #expect(shell[(due + 1)...(due + 3)].joined(separator: "\n") == """
            #if DEBUG
            if UITestBrowseSeams.keepsTheGuideClosed() { return false }
            #endif
            """)
    }
    #endif

    // MARK: Where the Guide hangs

    private static let appRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("FRUSExplorer/App")

    /// `file`'s lines that are code, not comment.
    private static func code(_ file: String) throws -> [String] {
        try String(contentsOf: appRoot.appendingPathComponent(file), encoding: .utf8)
            .split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.hasPrefix("//") }
    }

    @Test("The Guide hangs on the tab shell, which the queue's end leaves in place, and on no banner")
    func theGuideHangsOnTheShell() throws {
        // A sheet goes with the view it hangs on, and the queue's end removes the banners.
        for banner in ["IndexingQueueBannerView.swift", "IndexingBannerView.swift"] {
            let lines = try Self.code(banner)
            #expect(!lines.contains { $0.contains(".sheet(") || $0.contains("WhileIndexingSheet(") },
                    "\(banner) presents a sheet again")
            #expect(lines.contains { $0.contains("onLearnAboutFRUS()") }, "\(banner)'s link no longer asks the shell")
        }
        let shell = try Self.code("MainTabView.swift")
        #expect(shell.contains { $0.hasPrefix(".indexingGuideSheet(isPresented: $showsIndexingGuide") })
        #expect(shell.filter { $0 == "WhileIndexingSheet()" }.count == 1, "the shell presents the Guide once")
        #expect(shell.filter { $0.contains("onLearnAboutFRUS: { showsIndexingGuide = true }") }.count == 2,
                "both banners' links open the shell's sheet")
    }
}

// MARK: - PeopleGatheringTests

/// When an empty list of people is one that the app is still working to fill (row L176, the owner's answer 866).
///
/// A volume's people are stored as it's indexed, and grouped into the persons that a list shows once its whole queue is done.
/// For a first download of the series that's hours, and all that while Browse ▸ People said "No People Indexed".
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("People — still being gathered")
@MainActor
struct PeopleGatheringTests {

    private static func queue() -> IndexingBatch {
        IndexingBatch(total: 27, completed: 2,
                      latest: .init(volumeId: "frus1969-76v01", stage: .reading, completedDocuments: 10, totalDocuments: 100,
                                    docsPerSecond: 5),
                      volumeIds: ["frus1969-76v01"])
    }

    @Test("While a queue runs, and from its end until its people are grouped, they're being gathered, and never after that")
    func aQueueAndItsGrouping() {
        let state = AppState()
        #expect(!state.isGatheringPeople, "an app at rest is gathering no one")
        state.indexingBatch = Self.queue()
        #expect(state.isGatheringPeople)
        let grouping = state.beginGatheringPeople()
        state.indexingBatch = nil
        #expect(state.isGatheringPeople, "the queue is done and its people aren't grouped")
        grouping.end()
        #expect(!state.isGatheringPeople)
        // The task around a grouping ends it again on its way out.
        grouping.end()
        #expect(!state.isGatheringPeople && state.peopleGatherings == 0)
    }

    @Test("Of two groupings at once, the second keeps the lists waiting until it's over too")
    func twoGroupings() {
        let state = AppState()
        let first = state.beginGatheringPeople(), second = state.beginGatheringPeople()
        first.end(); first.end()
        #expect(state.isGatheringPeople)
        second.end()
        #expect(!state.isGatheringPeople)
    }

    /// The real grouping, over a real index with one person in it.
    @Test("A corpus change counts its grouping from the turn that asked for it, and stops when the people are grouped")
    func aCorpusChange() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("L176-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let volumes = folder.appendingPathComponent("volumes"), database = folder.appendingPathComponent("frus.sqlite")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data("""
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>People</title></titleStmt><publicationStmt><date>1970</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text>
                <front><div type="section" subtype="index" xml:id="persons"><head>Persons</head>
                  <list><item><persName xml:id="p_NRM1">Nixon, Richard M.</persName>, President of the United States</item></list></div></front>
                <body><div type="document" xml:id="d1" n="1"><head>1. Letter</head>
                  <p><persName corresp="#p_NRM1">Nixon</persName> wrote.</p></div></body>
              </text>
            </TEI>
            """.utf8).write(to: volumes.appendingPathComponent("frus1970vpeople.xml"))
        let pipeline = try IndexingPipeline(fts5Store: FTS5Store(databaseURL: database), databaseURL: database,
                                            volumesDirectory: volumes, resources: .none, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume("frus1970vpeople")
        try #require(await pipeline.hasUngroupedPeople())

        let state = AppState(), container = try ModelContainer.makeTestContainer()
        state.indexingPipeline = pipeline
        let generation = state.personRollupGeneration
        state.refreshAfterCorpusChange(context: container.mainContext)
        #expect(state.isGatheringPeople, "a list drawn before the grouping's task has run would say that there's no one")
        for _ in 0..<600 where state.isGatheringPeople { try await Task.sleep(for: .milliseconds(50)) }
        #expect(!state.isGatheringPeople, "the grouping ended and the lists still wait for it")
        #expect(state.personRollupGeneration == generation + 1)
        #expect(await !pipeline.hasUngroupedPeople())
    }

    /// What the state can't show: that the launch counts its grouping too, and ends it on every way out; and that both lists
    /// ask, each only where it has no one to list.
    @Test("The launch's three index tasks end their grouping when it returns and when they do, and both lists of people ask")
    func whoCountsAndWhoAsks() throws {
        func source(_ path: String) throws -> String {
            try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/\(path)"), encoding: .utf8)
        }
        let app = try source("App/FRUSExplorerApp.swift")
        #expect(app.contains("let gathering = await pipeline.hasUngroupedPeople() ? appState.beginGatheringPeople() : nil"))
        for text in ["appState.indexWorkInFlight.start {\n                    defer { gathering?.end() }\n",
                     "} afterRollup: { @MainActor in\n"] {
            #expect(app.components(separatedBy: text).count - 1 == 3, "\(text)")
        }
        let list = try source("Browser/PersonIndexView.swift")
        #expect(list.contains("if searchText.isEmpty, appState.isGatheringPeople {\n                    StillGatheringPeople()"))
        #expect(list.contains("if isLoading || isBehind {"))
        let analytics = try source("Analytics/PersonAnalyticsView.swift")
        #expect(analytics.contains("} else if ranking.isEmpty, listsNoOne, appState.isGatheringPeople {\n                StillGatheringPeople()"))
        #expect(analytics.contains("rankedGeneration != appState.personRollupGeneration"))
    }
}
