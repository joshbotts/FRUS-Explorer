// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CryptoKit
import Foundation
import Observation
import PDFKit
import SQLite3
import SwiftData
import SwiftUI
import Testing
import TipKit
import UIKit
import WebKit
@testable import FRUSExplorer

// MARK: - CorpusVolumePageFollowTests

/// Where the Mac Corpus Browser's volume page goes when where its volume stands changes (L132, #2230).
///
/// The page is the Mac's alone, and nothing on the Mac runs a unit test, so its rule is a value this target runs, and
/// the page's use of the rule is read from its source (`CorpusBrowserFollowsTheLibraryWiringTests`). The steps are the
/// ones the check copy walked on 89395e4d, where the page stayed as it was through each.
///
/// Version history:
///   1.0 — L132 (#2230): initial implementation
///   1.1 — L162 (#2312, #2313): an update the index has taken in is read again, where the page kept what it had read;
///          a cancelled download takes the page off "Downloading…"; and another volume in the page's place moves nothing
///   1.2 — row L172 (the owner's answer 857): another volume's pass that ends leaves the page's card up
///   1.3 — row L186 (#2378): an update that fails takes the page of a volume never indexed off "Preparing…"
struct CorpusVolumePageFollowTests {

    /// A presence, written short: `passes` indexing passes over the volume finished, and `cancels` downloads of it
    /// cancelled, since launch; and `failed` where the last one failed with its retries spent.
    private static func at(queued: Bool = false, downloaded: Bool = false, indexed: Bool = false,
                           interrupted: Bool = false, passes: Int = 0, cancels: Int = 0, failed: Bool = false,
                           volume: String = "frus1900") -> CorpusVolumePresence {
        CorpusVolumePresence(volumeId: volume, isQueued: queued, isDownloaded: downloaded, isIndexed: indexed,
                             isInterrupted: interrupted, finishedPasses: passes, cancelledDownloads: cancels,
                             hasFailedDownload: failed)
    }

    /// Every phase the page has.
    private static let phases: [CorpusVolumePagePhase] =
        [.notDownloaded, .downloading, .indexing, .loadingStructure, .ready, .error]

    /// The phases that show the volume's contents, or try to.
    private static let contentPhases: [CorpusVolumePagePhase] = [.loadingStructure, .ready, .error]

    @Test("Nothing moves the page when nothing changed")
    func nothingChanged() {
        let states = [Self.at(), Self.at(queued: true), Self.at(downloaded: true, indexed: true),
                      Self.at(downloaded: true, interrupted: true)]
        for phase in Self.phases {
            for state in states {
                #expect(CorpusVolumePageFollow.follow(from: state, to: state, in: phase) == .nothing,
                        "\(phase) moved with nothing changed")
            }
        }
    }

    @Test("A volume removed in another window takes its page from the contents back to the download prompt")
    func aRemovalElsewhereReopens() {
        // Settings' removal: the index lets the volume go, then its file goes.
        let shown = Self.at(downloaded: true, indexed: true)
        let unindexed = Self.at(downloaded: true)
        let removed = Self.at()
        for phase in Self.contentPhases {
            #expect(CorpusVolumePageFollow.follow(from: shown, to: unindexed, in: phase) == .nothing,
                    "the index letting go changes the banner, which the page records itself")
            #expect(CorpusVolumePageFollow.follow(from: unindexed, to: removed, in: phase) == .reopen)
            #expect(CorpusVolumePageFollow.follow(from: shown, to: removed, in: phase) == .reopen,
                    "both steps heard in one update")
        }
    }

    @Test("A file put back and indexed in another window opens the volume from the download prompt")
    func aFileIndexedElsewhereOpensThePrompt() {
        // The file put back by hand, then Index Remaining in Settings.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: Self.at(downloaded: true, indexed: true),
                                              in: .notDownloaded) == .reopen)
        // A file that arrives with no download behind it, not yet indexed: a side-load.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: Self.at(downloaded: true),
                                              in: .notDownloaded) == .reopen)
    }

    @Test("A download another window starts is drawn by the prompt, and leads to its indexing when it lands")
    func aDownloadElsewhereIsFollowed() {
        let waiting = Self.at(queued: true)
        // The prompt draws "Downloading…" from the queue itself, and its phase stays.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: waiting, in: .notDownloaded) == .nothing)
        // The transfer's report reaches AppState before the queue's, so the file is here while the volume is queued.
        let landing = Self.at(queued: true, downloaded: true)
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: landing, in: .notDownloaded) == .nothing)
        #expect(CorpusVolumePageFollow.follow(from: landing, to: Self.at(downloaded: true), in: .notDownloaded)
                == .awaitIndexing)
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(downloaded: true), in: .notDownloaded)
                == .awaitIndexing, "both reports heard in one update")
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(downloaded: true, indexed: true),
                                              in: .notDownloaded) == .reopen,
                "indexed before the page heard the queue let it go: there is no pass left to wait for")
        // Cancelled, or waiting to retry: the queue lets it go with no file, and the prompt is drawn again.
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(), in: .notDownloaded) == .nothing)
    }

    @Test("The page's own download waits for its indexing when it lands, and stays when the queue lets the volume go")
    func theOwnDownloadLands() {
        let waiting = Self.at(queued: true)
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: waiting, in: .downloading) == .nothing)
        let landing = Self.at(queued: true, downloaded: true)
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: landing, in: .downloading) == .nothing)
        #expect(CorpusVolumePageFollow.follow(from: landing, to: Self.at(downloaded: true), in: .downloading)
                == .awaitIndexing)
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(downloaded: true, indexed: true),
                                              in: .downloading) == .reopen)
        // The queue lets a volume go when its download has failed for good. That's the page's `downloadFailures`
        // observer's to show.
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(), in: .downloading) == .nothing)
    }

    @Test("A file already here when Download Volume asks opens the volume, with no wait for an indexing nobody starts")
    func aFileAlreadyHereIsOpened() {
        // A file put back by hand is first read by the redraw that Download Volume's own "Downloading…" causes: the
        // queue never held the volume, and the app indexes a volume only after a download it made.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: Self.at(downloaded: true), in: .downloading)
                == .reopen, "the page showed Indexing… for a pass that never starts")
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: Self.at(downloaded: true, indexed: true),
                                              in: .downloading) == .reopen)
    }

    @Test("A pass the page shows, or waits for, is followed by its progress and not by the presence")
    func theIndexingPhaseIsLeftToItsProgress() {
        let changes: [(old: CorpusVolumePresence, new: CorpusVolumePresence)] = [
            (Self.at(downloaded: true), Self.at(downloaded: true, indexed: true)),
            (Self.at(queued: true), Self.at(downloaded: true)),
            (Self.at(downloaded: true, indexed: true), Self.at()),
        ]
        for change in changes {
            #expect(CorpusVolumePageFollow.follow(from: change.old, to: change.new, in: .indexing) == .nothing)
        }
    }

    @Test("Contents the index takes in from another window are read again; a cut-short pass changes only the banner")
    func theContentsFollowTheIndex() {
        for phase in Self.contentPhases {
            #expect(CorpusVolumePageFollow.follow(from: Self.at(downloaded: true),
                                                  to: Self.at(downloaded: true, indexed: true), in: phase)
                    == .reloadContents, "\(phase)")
            #expect(CorpusVolumePageFollow.follow(from: Self.at(downloaded: true, indexed: true),
                                                  to: Self.at(downloaded: true, indexed: true, interrupted: true),
                                                  in: phase) == .nothing, "\(phase)")
        }
    }

    @Test("An update downloaded over the file is read once the index has taken it in, and not before (#2312)")
    func anUpdateInPlaceIsReadAgain() {
        let shown = Self.at(downloaded: true, indexed: true, passes: 1)
        let updating = Self.at(queued: true, downloaded: true, indexed: true, passes: 1)
        let taken = Self.at(downloaded: true, indexed: true, passes: 2)
        for phase in Self.contentPhases {
            // The file and the volume's rows are here all through, so neither the download nor its landing moves the page.
            #expect(CorpusVolumePageFollow.follow(from: shown, to: updating, in: phase) == .nothing, "\(phase)")
            #expect(CorpusVolumePageFollow.follow(from: updating, to: shown, in: phase) == .nothing,
                    "\(phase): the new file has landed, and the index still holds the old one's documents")
            #expect(CorpusVolumePageFollow.follow(from: shown, to: taken, in: phase) == .reloadContents,
                    "\(phase): the page went on listing the documents of the file before the update")
            #expect(CorpusVolumePageFollow.follow(from: updating, to: taken, in: phase) == .reloadContents,
                    "\(phase): the landing and the pass heard in one update")
        }
        // The count alone says nothing of a volume the index does not hold.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(downloaded: true), to: Self.at(downloaded: true, passes: 1),
                                              in: .ready) == .nothing)
        // The page's own pass is followed by its progress, whose end the summary card shows.
        #expect(CorpusVolumePageFollow.follow(from: shown, to: taken, in: .indexing) == .nothing)
        // An update cancelled before it landed leaves the contents as they are.
        #expect(CorpusVolumePageFollow.follow(from: updating,
                                              to: Self.at(downloaded: true, indexed: true, passes: 1, cancels: 1),
                                              in: .ready) == .nothing)
    }

    @Test("A download cancelled in another window takes the page from Downloading… back to the prompt (#2313)")
    func aCancelledDownloadReopens() {
        let waiting = Self.at(queued: true)
        // Cancel All empties the queue and reports each cancel after it, so the page can hear the two apart.
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(), in: .downloading) == .nothing,
                "the queue alone cannot tell a cancel from a download that has failed for good")
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: Self.at(cancels: 1), in: .downloading) == .reopen,
                "the page stayed on Downloading… with nothing downloading")
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(cancels: 1), in: .downloading) == .reopen,
                "both heard in one update")
        // The next download of the same volume starts from the count as it is.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(cancels: 1), to: Self.at(queued: true, cancels: 1),
                                              in: .downloading) == .nothing)
        // The prompt draws another window's download from the queue, so its end needs no step.
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(cancels: 1), in: .notDownloaded) == .nothing)
    }

    @Test("A cancelled update opens the volume on the file it already had, and never waits for a pass nobody starts")
    func aCancelledUpdateReopens() {
        // An indexed volume whose page was opened while its update was on the way.
        let updating = Self.at(queued: true, downloaded: true, indexed: true)
        #expect(CorpusVolumePageFollow.follow(from: updating, to: Self.at(downloaded: true, indexed: true, cancels: 1),
                                              in: .downloading) == .reopen)
        // One the index has never held. Its file is here all along, so the queue letting it go reads as a landing, and
        // the page waits for the pass that would follow; the cancel, heard next, says that none will.
        let unindexed = Self.at(queued: true, downloaded: true)
        #expect(CorpusVolumePageFollow.follow(from: unindexed, to: Self.at(downloaded: true), in: .downloading)
                == .awaitIndexing)
        #expect(CorpusVolumePageFollow.follow(from: Self.at(downloaded: true), to: Self.at(downloaded: true, cancels: 1),
                                              in: .indexing) == .reopen, "the page stayed on Preparing… for good")
        #expect(CorpusVolumePageFollow.follow(from: unindexed, to: Self.at(downloaded: true, cancels: 1),
                                              in: .downloading) == .reopen)
        // A volume the index holds has a summary card to show, or contents: a cancel takes neither away.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(downloaded: true, indexed: true),
                                              to: Self.at(downloaded: true, indexed: true, cancels: 1),
                                              in: .indexing) == .nothing)
    }

    /// The page of a volume that's here and was never indexed, opened while an update of it is under way. The first attempt
    /// that fails lets the volume go from the queue, which reads as a landing, since the file is here all along.
    @Test("An update that fails opens the volume on the file it already had, and never waits for a pass nobody starts (#2378)")
    func aFailedUpdateReopens() {
        let updating = Self.at(queued: true, downloaded: true), here = Self.at(downloaded: true)
        #expect(CorpusVolumePageFollow.follow(from: updating, to: here, in: .downloading) == .awaitIndexing,
                "precondition: an attempt that failed can't be told from a landing until the last one has")
        #expect(CorpusVolumePageFollow.follow(from: here, to: updating, in: .indexing) == .nothing, "its retry")
        #expect(CorpusVolumePageFollow.follow(from: updating, to: here, in: .indexing) == .nothing)
        let failed = Self.at(downloaded: true, failed: true)
        #expect(CorpusVolumePageFollow.follow(from: here, to: failed, in: .indexing) == .reopen,
                "the page stayed on Preparing… for good")
        #expect(CorpusVolumePageFollow.follow(from: updating, to: failed, in: .indexing) == .reopen, "both heard in one update")
        // The failure can be heard first, or with the queue: then no pass is waited for at all.
        #expect(CorpusVolumePageFollow.follow(from: updating, to: failed, in: .downloading) == .reopen)
        let heardFirst = Self.at(queued: true, downloaded: true, failed: true)
        #expect(CorpusVolumePageFollow.follow(from: updating, to: heardFirst, in: .indexing) == .reopen,
                "it opens on Downloading…, which the queue still says, and the step below takes it off")
        for phase in [CorpusVolumePagePhase.notDownloaded, .downloading] {
            #expect(CorpusVolumePageFollow.follow(from: updating, to: heardFirst, in: phase) == .nothing, "\(phase)")
            #expect(CorpusVolumePageFollow.follow(from: heardFirst, to: failed, in: phase) == .reopen, "\(phase)")
        }
        // Said once: what comes after it, such as the retry the reader asks for, isn't another failure.
        #expect(CorpusVolumePageFollow.follow(from: failed, to: updating, in: .indexing) == .nothing)
        #expect(CorpusVolumePageFollow.follow(from: failed, to: Self.at(downloaded: true, indexed: true, passes: 1, failed: true),
                                              in: .indexing) == .nothing, "a pass the reader began is followed by its progress")
        // A volume the index holds has its card or its contents to show, and one that isn't here has the prompt, which the
        // page's own `downloadFailures` observer brings up.
        #expect(CorpusVolumePageFollow.follow(from: Self.at(downloaded: true, indexed: true),
                                              to: Self.at(downloaded: true, indexed: true, failed: true), in: .indexing) == .nothing)
        #expect(CorpusVolumePageFollow.follow(from: Self.at(queued: true), to: Self.at(failed: true), in: .downloading) == .nothing)
    }

    @Test("Another volume in the page's place is left to the page's own load")
    func anotherVolumeMovesNothing() {
        let first = Self.at(downloaded: true, indexed: true, passes: 1, cancels: 1)
        for phase in Self.phases {
            for second in [Self.at(downloaded: true, indexed: true, volume: "frus1901"), Self.at(volume: "frus1901")] {
                #expect(CorpusVolumePageFollow.follow(from: first, to: second, in: phase) == .nothing,
                        "\(phase): two volumes' counts were read as one volume's change")
                #expect(CorpusVolumePageFollow.follow(from: second, to: first, in: phase) == .nothing, "\(phase)")
            }
        }
    }

    @Test("Download Volume opens the volume when no download is coming")
    func aDownloadThatIsNotComingReopens() {
        #expect(CorpusVolumePageFollow.reopensAfter(.alreadyDownloaded),
                "a file put back from another window left the page on Downloading… for good")
        #expect(CorpusVolumePageFollow.reopensAfter(.noCatalogueURL))
        #expect(!CorpusVolumePageFollow.reopensAfter(.queued))
        #expect(!CorpusVolumePageFollow.reopensAfter(.alreadyQueued))
    }

    /// The app keeps the figures of the last volume to finish. A second one can finish within the first one's six seconds,
    /// and the page of the first took that for a pass that wasn't its own: the check copy's card went at 5.2 seconds.
    @Test("A page's card stays up when another volume finishes, and a page with no card shows its contents (row L172)")
    func anotherVolumesPassLeavesTheCard() {
        for hasCard in [false, true] {
            #expect(CorpusVolumePageFollow.afterAPass(over: "frus1900", onPageOf: "frus1900", withCardUp: hasCard) == .showCard)
        }
        for finished in ["frus1901", nil] {
            #expect(CorpusVolumePageFollow.afterAPass(over: finished, onPageOf: "frus1900", withCardUp: true) == .nothing,
                    "the card goes as another pass ends, before its six seconds are over")
            #expect(CorpusVolumePageFollow.afterAPass(over: finished, onPageOf: "frus1900", withCardUp: false) == .loadContents,
                    "the page waits on Indexing Volume for good")
        }
    }
}

// MARK: - VolumeFilesSignalTests

/// Whether an observed change fired, set from `withObservationTracking`'s `onChange`, which runs on the thread that
/// makes the change, here the main actor.
private final class HeardChange: @unchecked Sendable {
    var fired = false
}

/// Runs `write` while `read`'s properties are observed, and says whether a view body that ran `read` would be drawn
/// again.
@MainActor
private func heard(_ read: () -> Void, during write: () -> Void) -> Bool {
    let change = HeardChange()
    withObservationTracking(read) { change.fired = true }
    write()
    return change.fired
}

/// Polls `condition` on the main actor until it holds or `timeout` passes.
@MainActor
private func eventually(timeout: Duration = .seconds(10), _ condition: @MainActor () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while clock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return condition()
}

/// One volume, with an index, a download manager and an `AppState` that hears both as boot has it hear them
/// (`FRUSExplorerApp.bootDownloadManager()`), so that what a test does reaches a view by the app's own steps.
@MainActor
private struct WiredLibrary {
    static let volumeId = "frus1969-76v01"
    let appState = AppState()
    let database: URL
    let pipeline: IndexingPipeline
    let manager: DownloadManager

    /// The volume's file: one chapter of `documents` documents.
    static func file(documents: Int) -> String {
        let docs = (1...documents).map {
            "<div type=\"document\" xml:id=\"d\($0)\"><head>Document \($0)</head><p>body text</p></div>"
        }.joined()
        return """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt>
              <publicationStmt><p>Test</p></publicationStmt>
              <sourceDesc><p>Test</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="volume" xml:id="\(volumeId)">
              <div type="chapter" xml:id="ch1"><head>Chapter</head>\(docs)</div>
              </div></body></text>
            </TEI>
            """
    }

    /// Runs `body` over a library whose downloads go through `transfer`, holding the volume with `documents` documents,
    /// indexed and heard, or without the volume where `documents` is `nil`.
    static func with(documents: Int?, retryBackoff: Duration = .milliseconds(10),
                     transfer: @escaping DownloadManager.DownloadTask,
                     _ body: (WiredLibrary) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CorpusBrowserFollows-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let database = dir.appendingPathComponent("test.db")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                            volumesDirectory: volumes)
        let library = WiredLibrary(
            database: database, pipeline: pipeline, volumes: volumes, retryBackoff: retryBackoff, transfer: transfer,
            preferences: try #require(UserDefaults(suiteName: "frus.test.corpusBrowserFollows.\(UUID().uuidString)")))
        await library.appState.reseedIndexedVolumeIds(reading: { [] })
        if let documents {
            try file(documents: documents).write(to: library.manager.volumeURL(for: volumeId), atomically: true,
                                                 encoding: .utf8)
            library.appState.volumeFilesDidChange()
            try await pipeline.indexVolume(volumeId)
            try #require(await eventually { library.appState.isVolumeIndexed(volumeId) },
                         "precondition: AppState hears the volume's first pass")
        }
        await library.manager.resumeQueuedDownloads()
        try await body(library)
    }

    private init(database: URL, pipeline: IndexingPipeline, volumes: URL, retryBackoff: Duration,
                 transfer: @escaping DownloadManager.DownloadTask, preferences: UserDefaults) {
        self.database = database
        self.pipeline = pipeline
        manager = DownloadManager(
            volumesDirectory: volumes, downloadTask: transfer,
            onStateChanged: { @MainActor [appState] state in
                appState.downloadQueue = state.allQueuedVolumeIds
                appState.keepingCurrent.downloadStateDidChange(state)
            },
            onVolumeDownloaded: { [appState] volumeId in
                let failure: FailureCause?
                do {
                    try await pipeline.indexVolume(volumeId)
                    failure = nil
                } catch {
                    failure = FailureCause(error)
                }
                await MainActor.run { appState.keepingCurrent.indexingDidFinish(volumeId, failure: failure) }
            },
            onVolumeDeleted: { [appState] volumeId in
                try? await pipeline.removeVolume(volumeId)
                await MainActor.run {
                    appState.markVolumeUnindexed(volumeId)
                    appState.volumeFilesDidChange()
                }
            },
            preferences: preferences,
            onTransferFinished: { @MainActor [appState] volumeId, outcome in
                appState.keepingCurrent.transferDidFinish(volumeId, outcome: outcome)
                appState.recordDownloadOutcome(volumeId, outcome: outcome)
            },
            retryBackoff: retryBackoff)
        appState.indexingPipeline = pipeline
        appState.connectIndexingProgress(pipeline: pipeline)
        appState.downloadManager = manager
    }

    /// Asks for the volume, over the file already here where `force` says so, as Keeping Current's Update does.
    func download(force: Bool = false) async -> DownloadEnqueueOutcome {
        await manager.enqueueDownload(volumeId: Self.volumeId, downloadUrl: "https://example.invalid/volume.xml",
                                      force: force)
    }

    /// How many documents the index's record of the volume lists, which is what the Mac's page draws.
    func documentsListed() async throws -> Int {
        let structure = try await pipeline.cachedVolumeStructure(forVolumeId: Self.volumeId)
        return structure?.sections.flatMap { [$0] + $0.subsections }.reduce(0) { $0 + $1.documentIds.count } ?? 0
    }

    /// A transfer that delivers `content`.
    static func delivering(_ content: String) -> DownloadManager.DownloadTask {
        { request in
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".xml")
            try content.write(to: file, atomically: true, encoding: .utf8)
            guard let url = request.url,
                  let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)
            else { throw URLError(.badURL) }
            return (file, response)
        }
    }

    /// A transfer that goes on until it is cancelled.
    static let held: DownloadManager.DownloadTask = { _ in
        try await Task.sleep(for: .seconds(600))
        throw URLError(.timedOut)
    }
}

/// The Mac page's `onChange(of: presence)`, as far as a unit test can run it: it hears its volume's presence change and
/// takes the step the rule gives, as the page does, keeping each step that is not `.nothing`.
@MainActor
private final class FollowingPage {
    private(set) var steps: [CorpusVolumePageFollow] = []
    private(set) var phase: CorpusVolumePagePhase
    /// How many changes of the presence the page has heard.
    private(set) var changes = 0
    /// What the page last heard of its volume, which its banner is drawn from.
    private(set) var presence: CorpusVolumePresence
    private let appState: AppState

    init(in appState: AppState, phase: CorpusVolumePagePhase) {
        self.appState = appState
        self.phase = phase
        presence = CorpusVolumePresence(of: WiredLibrary.volumeId, in: appState)
        listen()
    }

    private func listen() {
        withObservationTracking { _ = CorpusVolumePresence(of: WiredLibrary.volumeId, in: appState) } onChange: { [weak self] in
            Task { @MainActor [weak self] in self?.hear() }
        }
    }

    private func hear() {
        listen()
        let now = CorpusVolumePresence(of: WiredLibrary.volumeId, in: appState)
        guard now != presence else { return }
        changes += 1
        let step = CorpusVolumePageFollow.follow(from: presence, to: now, in: phase)
        presence = now
        switch step {
        case .nothing: return
        case .awaitIndexing: phase = .indexing
        // Where opening the volume again would put the page (`determinePhase()`).
        case .reopen: phase = now.isQueued ? .downloading : now.isDownloaded ? .ready : .notDownloaded
        case .reloadContents: phase = .ready
        }
        steps.append(step)
    }
}

/// A view that asks `AppState` whether a volume is downloaded, or indexed, is drawn again when the answer may have
/// changed, whichever window changed it (L132, #2230).
///
/// Until L132 the Mac's Corpus Browser asked the download manager and the index directly, which no view hears, so a
/// volume removed in Settings went on reading as downloaded, and one put back and indexed there as not downloaded.
///
/// Version history:
///   1.0 — L132 (#2230): initial implementation
///   1.1 — L162 (#2312, #2313): each volume's finished passes and cancelled downloads, counted and heard, and the Mac
///          page's steps through a real update, a real cancel and a retry's wait
///   1.2 — L167: a pass that fails, which the page's banner follows
///   1.3 — L186 (#2378): an update that fails, through its retries
@Suite("A view that asks AppState about a volume's file or index hears it change (#2230)")
@MainActor
struct VolumeFilesSignalTests {

    @Test("A download that lands is heard; a failure and a cancel are not")
    func aLandedDownloadIsHeard() {
        let appState = AppState()
        let read = { _ = appState.isVolumeDownloaded("frus1900") }
        #expect(heard(read, during: { appState.recordDownloadOutcome("frus1900", outcome: .succeeded) }))
        #expect(!heard(read, during: { appState.recordDownloadOutcome("frus1900", outcome: .cancelled) }))
        #expect(!heard(read, during: {
            appState.recordDownloadOutcome("frus1900",
                                           outcome: .failed(DownloadFailure(URLError(.timedOut))))
        }))
        #expect(heard(read, during: { appState.volumeFilesDidChange() }))
    }

    @Test("A corpus change is heard: a side-load, Index Remaining and every removal end there")
    func aCorpusChangeIsHeard() throws {
        let appState = AppState()
        let container = try ModelContainer(
            for: PersonClusterOverride.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        #expect(heard({ _ = appState.isVolumeDownloaded("frus1900") },
                      during: { appState.refreshAfterCorpusChange(context: container.mainContext) }))
    }

    @Test("A download through the manager reaches a view that asks, by the report the app wires")
    func aManagersDownloadIsHeard() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("CorpusBrowserFollows-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let appState = AppState()
        let transfer: DownloadManager.DownloadTask = { request in
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".xml")
            try "<TEI/>".write(to: file, atomically: true, encoding: .utf8)
            guard let url = request.url,
                  let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)
            else { throw URLError(.badURL) }
            return (file, response)
        }
        let manager = DownloadManager(
            volumesDirectory: dir, downloadTask: transfer,
            onStateChanged: { @MainActor state in appState.downloadQueue = state.allQueuedVolumeIds },
            preferences: try #require(UserDefaults(suiteName: "frus.test.corpusBrowserFollows.\(UUID().uuidString)")),
            onTransferFinished: { @MainActor id, outcome in appState.recordDownloadOutcome(id, outcome: outcome) })
        appState.downloadManager = manager
        #expect(!appState.isVolumeDownloaded("frus1900"))

        let change = HeardChange()
        withObservationTracking { _ = appState.isVolumeDownloaded("frus1900") } onChange: { change.fired = true }
        await manager.resumeQueuedDownloads()
        #expect(await manager.enqueueDownload(volumeId: "frus1900",
                                              downloadUrl: "https://example.invalid/frus1900.xml") == .queued)
        #expect(await eventually { change.fired }, "the download landed, and a view that asked was not drawn again")
        #expect(appState.isVolumeDownloaded("frus1900"))
    }

    @Test("Whether a volume is indexed is read from the set once boot has read it, and a view hears it change")
    func theIndexIsAskedThroughTheSet() async {
        let appState = AppState()
        #expect(!appState.hasReadIndexedVolumeIds)
        #expect(!appState.isVolumeIndexed("frus1900"), "with no index to ask, no volume is indexed")

        // A view drawn before boot's read lands is drawn again when it does.
        let change = HeardChange()
        withObservationTracking { _ = appState.isVolumeIndexed("frus1900") } onChange: { change.fired = true }
        await appState.reseedIndexedVolumeIds(reading: { ["frus1900"] })
        #expect(change.fired, "boot's read landed, and a view that asked before it was not drawn again")
        #expect(appState.isVolumeIndexed("frus1900"))
        #expect(!appState.isVolumeIndexed("frus1901"))

        #expect(heard({ _ = appState.isVolumeIndexed("frus1901") },
                      during: { appState.markVolumeIndexed("frus1901") }))
        #expect(appState.isVolumeIndexed("frus1901"))
        #expect(heard({ _ = appState.isVolumeIndexed("frus1900") },
                      during: { appState.markVolumeUnindexed("frus1900") }))
        #expect(!appState.isVolumeIndexed("frus1900"))
    }

    @Test("Each volume's cancelled downloads and finished passes are counted, and a page that reads them hears each one")
    func theCountsAreHeard() {
        let appState = AppState()
        let page = { _ = CorpusVolumePresence(of: "frus1900", in: appState) }
        #expect(heard(page, during: { appState.recordDownloadOutcome("frus1900", outcome: .cancelled) }))
        #expect(heard(page, during: { appState.recordDownloadOutcome("frus1900", outcome: .cancelled) }))
        #expect(heard(page, during: { appState.markVolumeIndexed("frus1900") }))
        // The second pass changes nothing else: the set already holds the volume, and its file was here before.
        let before = CorpusVolumePresence(of: "frus1900", in: appState)
        #expect(heard(page, during: { appState.markVolumeIndexed("frus1900") }))
        let after = CorpusVolumePresence(of: "frus1900", in: appState)
        #expect(before != after, "an update's pass leaves the page nothing to follow (#2312)")
        #expect(after.cancelledDownloads == 2)
        #expect(after.finishedPasses == 2)
        let other = CorpusVolumePresence(of: "frus1901", in: appState)
        #expect(other.cancelledDownloads == 0 && other.finishedPasses == 0, "one volume's counts are another's")

        // A landing and a failure are no cancel, and a whole pass's end, which names no volume, is no volume's pass.
        appState.recordDownloadOutcome("frus1900", outcome: .succeeded)
        appState.recordDownloadOutcome("frus1900",
                                       outcome: .failed(DownloadFailure(URLError(.timedOut))))
        appState.markVolumeIndexed("")
        #expect(appState.cancelledDownloads == ["frus1900": 2])
        #expect(appState.finishedIndexingPasses == ["frus1900": 2])
    }

    @Test("An update in place has an open page read its contents again, once, when the index has taken it in (#2312)")
    func anUpdateReachesThePage() async throws {
        let update = WiredLibrary.delivering(WiredLibrary.file(documents: 5))
        try await WiredLibrary.with(documents: 3, transfer: update) { library in
            let before = try await library.documentsListed()
            #expect(before == 3)
            let page = FollowingPage(in: library.appState, phase: .ready)
            #expect(await library.download(force: true) == .queued)
            #expect(await eventually { !page.steps.isEmpty },
                    "the update landed and was indexed, and the page went on listing the file's documents from before it")
            let after = try await library.documentsListed()
            #expect(after == 5, "the page reads again before the index has the new file")
            #expect(await eventually { library.appState.downloadQueue.isEmpty })
            #expect(page.steps == [.reloadContents])
        }
    }

    @Test("An update in place moves what an open Archives Visit derives under, where the plan's signature stays")
    func anUpdateReachesAnOpenVisit() async throws {
        let update = WiredLibrary.delivering(WiredLibrary.file(documents: 5))
        try await WiredLibrary.with(documents: 3, transfer: update) { library in
            let container = try ModelContainer.makeTestContainer()
            let context = container.mainContext
            let plan = ArchiveVisitPlan(name: "Visit")
            context.insert(plan)
            plan.addSeeds([(WiredLibrary.volumeId, "d1")], includeSource: true, includeExternalRefs: true, in: context)
            @MainActor func signature() -> ArchiveVisitDerivation.InputSignature {
                ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: library.appState.indexedVolumeIds)
            }
            @MainActor func passes() -> [String: Int] {
                signature().indexPasses(in: library.appState.finishedIndexingPasses)
            }
            let before = signature()
            #expect(passes() == [WiredLibrary.volumeId: 1])
            #expect(await library.download(force: true) == .queued)
            #expect(await eventually { passes() != [WiredLibrary.volumeId: 1] },
                    "the update was indexed, and an open visit went on showing the targets of the file before it")
            #expect(passes() == [WiredLibrary.volumeId: 2])
            #expect(signature() == before, "precondition: the signature alone does not see the update")
            let listed = try await library.documentsListed()
            #expect(listed == 5, "the visit derives again before the index has the new file")
        }
    }

    @Test("A whole-library pass, which reads again the files already here, has an open page read nothing again")
    func aWholePassLeavesThePage() async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let page = FollowingPage(in: library.appState, phase: .ready)
            let counts = library.appState.finishedIndexingPasses
            await library.appState.indexAllVolumes(with: library.pipeline)
            #expect(await eventually { library.appState.currentIndexingProgress == nil })
            #expect(library.appState.finishedIndexingPasses == counts)
            #expect(page.steps.isEmpty, "a launch's re-index took the page's place in its contents: \(page.steps)")
        }
    }

    @Test("A pass that fails is heard by the open page, which shows its banner over the contents it has (L167)")
    func aFailedPassReachesThePage() async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let page = FollowingPage(in: library.appState, phase: .ready)
            try #require(!page.presence.isInterrupted, "precondition: the volume's first pass finished")
            try "This is not a volume.".write(to: library.manager.volumeURL(for: WiredLibrary.volumeId),
                                              atomically: true, encoding: .utf8)
            await #expect(throws: (any Error).self) { try await library.pipeline.indexVolume(WiredLibrary.volumeId) }
            #expect(await eventually { page.presence.isInterrupted },
                    "the pass failed, and the open page shows no banner until the app is next opened")
            #expect(page.steps.isEmpty, "the page left the contents it had: \(page.steps)")
        }
    }

    @Test("Cancelled in another window, one download or all, the page leaves Downloading… (#2313)",
          arguments: [true, false])
    func aCancelReachesThePage(all: Bool) async throws {
        try await WiredLibrary.with(documents: nil, transfer: WiredLibrary.held) { library in
            #expect(await library.download() == .queued)
            #expect(await eventually { library.appState.downloadQueue.contains(WiredLibrary.volumeId) })
            let page = FollowingPage(in: library.appState, phase: .downloading)
            if all {
                #expect(await library.manager.cancelAll() == 1)
            } else {
                await library.manager.cancelDownload(volumeId: WiredLibrary.volumeId)
            }
            #expect(await eventually { !page.steps.isEmpty }, "the page stayed on Downloading… with nothing downloading")
            #expect(page.steps == [.reopen])
            #expect(page.phase == .notDownloaded)
        }
    }

    @Test("A failed attempt that waits to retry leaves the page on Downloading…, and a cancel then takes it off")
    func aRetrysWaitLeavesThePage() async throws {
        let failing: DownloadManager.DownloadTask = { _ in throw URLError(.timedOut) }
        try await WiredLibrary.with(documents: nil, retryBackoff: .seconds(60), transfer: failing) { library in
            let page = FollowingPage(in: library.appState, phase: .downloading)
            #expect(await library.download() == .queued)
            // The attempt has failed, and its retry waits a minute. The volume is still queued for that long (row L210):
            // the queue let it go, and every page in the app offered to download it.
            var isWaiting = false
            for _ in 0..<400 where !isWaiting {
                isWaiting = await library.manager.currentState.retryingVolumeIds == [WiredLibrary.volumeId]
                if !isWaiting { try await Task.sleep(for: .milliseconds(25)) }
            }
            try #require(isWaiting, "precondition: the volume waits for its retry")
            #expect(await eventually { page.changes >= 1 })
            try await Task.sleep(for: .milliseconds(200))
            #expect(library.appState.downloadQueue == [WiredLibrary.volumeId], "the queue let the volume go")
            #expect(page.steps.isEmpty, "the page gave up on a download that is still coming")
            #expect(page.phase == .downloading)
            #expect(await library.manager.cancelAll() == 1, "precondition: the volume was waiting for its retry")
            #expect(await eventually { !page.steps.isEmpty }, "the page stayed on Downloading… with nothing downloading")
            #expect(page.steps == [.reopen])
        }
    }

    @Test("An update cancelled on a volume never indexed opens the volume, however its two reports are heard")
    func aCancelledUpdateOpensTheVolume() async throws {
        try await WiredLibrary.with(documents: nil, transfer: WiredLibrary.held) { library in
            // A file here that no pass has read.
            try WiredLibrary.file(documents: 3).write(to: library.manager.volumeURL(for: WiredLibrary.volumeId),
                                                      atomically: true, encoding: .utf8)
            library.appState.volumeFilesDidChange()
            #expect(await library.download(force: true) == .queued)
            #expect(await eventually { library.appState.downloadQueue.contains(WiredLibrary.volumeId) })
            let page = FollowingPage(in: library.appState, phase: .downloading)
            #expect(await library.manager.cancelAll() == 1)
            #expect(await eventually { page.steps.last == .reopen },
                    "the page waits for a pass nobody starts: \(page.steps)")
            #expect(page.phase == .ready)
        }
    }

    @Test("An update that fails on a volume never indexed opens the volume, once its retries are spent (#2378)")
    func aFailedUpdateOpensTheVolume() async throws {
        // Each attempt takes a moment, so that the page hears the queue take the volume and let it go.
        let failing: DownloadManager.DownloadTask = { _ in
            try await Task.sleep(for: .milliseconds(60))
            throw URLError(.timedOut)
        }
        try await WiredLibrary.with(documents: nil, retryBackoff: .milliseconds(60), transfer: failing) { library in
            try WiredLibrary.file(documents: 3).write(to: library.manager.volumeURL(for: WiredLibrary.volumeId),
                                                      atomically: true, encoding: .utf8)
            library.appState.volumeFilesDidChange()
            #expect(await library.download(force: true) == .queued)
            #expect(await eventually { library.appState.downloadQueue.contains(WiredLibrary.volumeId) })
            let page = FollowingPage(in: library.appState, phase: .downloading)
            #expect(await eventually { page.presence.hasFailedDownload }, "precondition: the update fails for good")
            // The failure is reported before the queue lets the volume go, so the page can open on Downloading… for a moment.
            #expect(await eventually { page.phase == .ready },
                    "the page waits for a pass nobody starts: \(page.steps), and reads \(page.phase)")
            #expect(page.steps.last == .reopen)
        }
    }
}

// MARK: - BrowseFollowsTheLibraryTests

/// Browse on iPhone and iPad follows a volume that another window downloads, indexes or removes (L162, #2315), and so do
/// the lists its other levels draw (#2314).
///
/// Until L162 Browse's view model asked the download manager and the index, which no view hears change, so a volume
/// removed in Settings kept its Downloaded and Indexed marks in a list on screen. `VolumeRemovalTests`'
/// `testBrowseFollowsARemoval()` walks that on a device.
///
/// Version history:
///   1.0 — L162 (#2314, #2315): initial implementation, with the pages after an update (the owner's answer 732)
@Suite("Browse hears a volume downloaded, indexed or removed in another window (#2315)")
@MainActor
struct BrowseFollowsTheLibraryTests {

    @Test("The view model's two answers are heard as they change, through the initializer Browse uses")
    func theAnswersAreHeard() async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let volumeId = WiredLibrary.volumeId
            let vm = BrowserViewModel(appState: library.appState)
            #expect(vm.isDownloaded(volumeId))
            #expect(vm.isIndexed(volumeId))
            #expect(heard({ _ = vm.isDownloaded(volumeId) }, during: { library.appState.volumeFilesDidChange() }),
                    "a list that draws whether a volume is here is not drawn again when its file comes or goes")
            #expect(heard({ _ = vm.isIndexed(volumeId) }, during: { library.appState.markVolumeUnindexed(volumeId) }),
                    "a list that draws whether a volume is indexed is not drawn again when the index lets it go")
        }
    }

    @Test("A removal, a download and the pass after it each reach a list on screen, by the app's own steps")
    func aRemovalAndAReturnAreFollowed() async throws {
        let back = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: 3, transfer: back) { library in
            let list = DrawnMarks(of: WiredLibrary.volumeId, in: BrowserViewModel(appState: library.appState))
            #expect(list.downloaded && list.indexed)
            try await library.manager.deleteVolume(volumeId: WiredLibrary.volumeId)
            #expect(await eventually { !list.downloaded && !list.indexed },
                    "the volume has gone, and the list still marks it")
            #expect(await library.download() == .queued)
            #expect(await eventually { list.downloaded && list.indexed },
                    "the volume is back and indexed, and the list doesn't mark it")
        }
    }

    @Test("The index itself says whether a volume is indexed, where AppState's record lags it")
    func theIndexAnswers() async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let volumeId = WiredLibrary.volumeId
            let vm = BrowserViewModel(appState: library.appState)
            // Rebuild Index empties the record, and its pass names no volume until it ends.
            library.appState.clearIndexedVolumeIds()
            #expect(!library.appState.isVolumeIndexed(volumeId))
            #expect(vm.isIndexed(volumeId),
                    "a section of a volume the rebuild has reached asks for its index until the rebuild ends")
            // A removal empties the index a moment before the record lets the volume go.
            library.appState.markVolumeIndexed(volumeId)
            try await library.pipeline.removeVolume(volumeId)
            #expect(library.appState.isVolumeIndexed(volumeId))
            #expect(!vm.isIndexed(volumeId),
                    "a section opened now loads no documents, and keeps its empty list for the rest of the launch")
        }
    }

    @Test("A volume is absent when neither its file nor its documents are here, and never before anyone can look")
    func anAbsentVolumeIsKnown() async throws {
        let volumeId = WiredLibrary.volumeId
        #expect(!BrowserViewModel(appState: AppState()).isAbsent(volumeId),
                "at launch, with no download manager yet, a section's page would say its volume has gone")
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let vm = BrowserViewModel(appState: library.appState)
            #expect(!vm.isAbsent(volumeId))
            // The file alone, as after a side-load: it can be indexed, so the section offers that.
            try await library.pipeline.removeVolume(volumeId)
            library.appState.markVolumeUnindexed(volumeId)
            #expect(!vm.isAbsent(volumeId), "its file is here")
            // Both gone, as after a removal, and heard as the file goes.
            let file = library.manager.volumeURL(for: volumeId)
            let kept = try Data(contentsOf: file)
            try FileManager.default.removeItem(at: file)
            #expect(vm.isAbsent(volumeId), "a section of a volume that has gone offers to index it")
            #expect(heard({ _ = vm.isAbsent(volumeId) }, during: { library.appState.volumeFilesDidChange() }))
            // With Show downloaded volumes only on, Browse's groups leave the volume out from now on, and the store
            // still has it, so its section's page can offer its download.
            vm.filterDownloadedOnly = true
            #expect(!vm.allSubseriesGroups.contains { $0.volumes.contains { $0.volumeId == volumeId } })
            #expect(vm.manifestStore.downloadableEntry(forVolumeId: volumeId) != nil,
                    "the section's page calls a volume the app can download the reader's own file")
            // The index alone: its documents still list, as they always have.
            try kept.write(to: file)
            try await library.pipeline.indexVolume(volumeId)
            try FileManager.default.removeItem(at: file)
            #expect(!vm.isAbsent(volumeId), "its documents are in the index")
        }
    }

    @Test("The volume page reads its contents once when its file arrives, whichever of its facts it hears first")
    func theVolumePageReadsAFileThatArrives() {
        func watch(queued: Bool = false, downloaded: Bool = false, volume: String = "frus1900") -> VolumeFileWatch {
            VolumeFileWatch(volumeId: volume, isQueued: queued, isDownloaded: downloaded)
        }
        /// Over `steps`, how many times the page reads its contents, and how many times it offers its button again.
        func counts(_ steps: [VolumeFileWatch]) -> [Int] {
            let pairs = zip(steps, steps.dropFirst())
            return [pairs.count { $1.fileArrived(since: $0) }, pairs.count { $1.leftTheQueue(since: $0) }]
        }
        #expect(counts([watch(), watch(queued: true), watch(queued: true, downloaded: true), watch(downloaded: true)])
                == [1, 1], "a download that lands, its file heard before the queue lets it go")
        #expect(counts([watch(), watch(queued: true), watch(downloaded: true)]) == [1, 1],
                "a download that lands, both heard in one update")
        #expect(counts([watch(), watch(downloaded: true)]) == [1, 0],
                "a file side-loaded in another window: the page would wait on Loading structure… for good")
        #expect(counts([watch(downloaded: true), watch(queued: true, downloaded: true), watch(downloaded: true)])
                == [1, 1], "an update asks once, as it always has")
        #expect(counts([watch(), watch(queued: true), watch()]) == [0, 1],
                "a failed or cancelled download has no file to read, and its button is offered again")
        #expect(counts([watch(downloaded: true), watch()]) == [0, 0], "a removal has nothing to read")
        #expect(counts([watch(queued: true), watch(downloaded: true, volume: "frus1901")]) == [0, 0],
                "another volume in the page's place is for the page's own load")
    }

    /// Opens the volume's one chapter as its page does, for the tests that call the loads themselves.
    private func openChapter(_ vm: BrowserViewModel) async throws -> (section: VolumeSection, key: String) {
        let id = WiredLibrary.volumeId
        await vm.loadVolumeStructure(for: try #require(vm.manifestStore.entry(forVolumeId: id)))
        let chapter = try #require(vm.volumeStructures[id]?.section(withId: "ch1"), "precondition: the chapter is listed")
        await vm.loadDocuments(for: chapter, volumeId: id)
        return (chapter, vm.compilationKey(volumeId: id, sectionId: "ch1"))
    }

    @Test("The open pages of a volume and of its chapter show an update once the index has taken it in (answer 732)")
    func anUpdateReachesTheOpenPages() async throws {
        let update = WiredLibrary.delivering(WiredLibrary.file(documents: 5))
        try await WiredLibrary.with(documents: 3, transfer: update) { library in
            let id = WiredLibrary.volumeId
            // A view model for each page, as two windows have: a chapter's own load reads the volume's contents too.
            let onVolume = BrowserViewModel(appState: library.appState)
            let onChapter = BrowserViewModel(appState: library.appState)
            let volume = try #require(onVolume.manifestStore.entry(forVolumeId: id))
            @MainActor func listed(_ vm: BrowserViewModel) -> Int? {
                vm.volumeStructures[id]?.section(withId: "ch1")?.documentIds.count
            }
            let volumePage = try HostedPage(VolumeView(vm: onVolume, volume: volume), in: library.appState)
            try #require(await eventually { listed(onVolume) == 3 }, "precondition: the volume's page reads its contents")
            let opened = try #require(onVolume.volumeStructures[id]?.section(withId: "ch1"))
            let chapterPage = try HostedPage(CompilationView(vm: onChapter, volumeId: id, opened: opened),
                                             in: library.appState)
            let key = onChapter.compilationKey(volumeId: id, sectionId: "ch1")
            try #require(await eventually { onChapter.compilationDocuments[key]?.count == 3 },
                         "precondition: the chapter's page reads its documents")

            #expect(await library.download(force: true) == .queued)
            #expect(await eventually { listed(onVolume) == 5 },
                    "the volume's page lists the contents of the file before the update until the app is relaunched")
            #expect(await eventually { onChapter.compilationDocuments[key]?.count == 5 },
                    "the chapter's page lists the documents of the file before the update until the app is relaunched")
            #expect(onChapter.section(openedAs: opened, in: id).documentIds.count == 5,
                    "the chapter's page shows the section it was opened with")
            #expect(await volumePage.close())
            #expect(await chapterPage.close())
        }
    }

    /// A volume's file with a list of `persons` people, and one of sources: a line for each of `lots`, under the Department
    /// of State, and `d1`, whose source note cites the first. Letters tell the people apart, in their order in the list,
    /// since the parser takes a name with a number in it for a line of an index.
    private static func frontMatterFile(persons: Int, lots: [String]) -> String {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        let people = (0..<persons).map {
            "<item><hi rend=\"strong\"><persName xml:id=\"p_\($0)\">Person, \(letters[$0 / 26])\(letters[$0 % 26])</persName>,</hi> Secretary</item>"
        }.joined()
        let files = lots.map { "<item>Conference Files: \($0)</item>" }.joined()
        return """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt></fileDesc></teiHeader>
              <text><front>
              <div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
                <list type="sources"><item><hi rend="strong">Department of State</hi><list>\(files)</list></item></list></div>
              <div type="section" subtype="persons" xml:id="persons"><head>Persons</head><list type="names">\(people)</list></div>
              </front><body><div type="chapter" xml:id="ch1"><head>Chapter</head>
              <div type="document" xml:id="d1" n="1"><head>1. Telegram</head>
              <note type="source">Department of State, Conference Files: \(lots[0]), CF 100. Secret.</note><p>Text.</p></div>
              </div></body></text>
            </TEI>
            """
    }

    /// Runs `body` over a library whose volume has `before` for its file, taken in by the index, and whose update brings
    /// `after`.
    private static func withFrontMatter(_ before: String, updatedTo after: String,
                                        _ body: (WiredLibrary) async throws -> Void) async throws {
        try await WiredLibrary.with(documents: 1, transfer: WiredLibrary.delivering(after)) { library in
            try before.write(to: library.manager.volumeURL(for: WiredLibrary.volumeId), atomically: true, encoding: .utf8)
            try await library.pipeline.indexVolume(WiredLibrary.volumeId)
            try #require(await eventually { library.appState.finishedIndexingPasses[WiredLibrary.volumeId] == 2 })
            library.appState.personMentionStore = try PersonMentionStore(databaseURL: library.database)
            try await body(library)
        }
    }

    /// Waits until `page` has at least `count` rows and holds them for a fifth of a second.
    private static func settled(_ page: HostedPage, at count: Int) async -> Int {
        _ = await eventually { page.rowCount >= count }
        var last = -1
        while last != page.rowCount {
            last = page.rowCount
            try? await Task.sleep(for: .milliseconds(200))
        }
        return last
    }

    /// The reader has gone some way down the list when the update lands. Nine people come at its foot, so whatever moves the
    /// list is the reload, and not a row put in above the reader's place.
    @Test("A list of persons left open shows an update's, and stays where the reader was (#2368)")
    func aListOfPersonsFollowsAnUpdate() async throws {
        try await Self.withFrontMatter(Self.frontMatterFile(persons: 90, lots: ["Lot 66 D 110"]),
                                       updatedTo: Self.frontMatterFile(persons: 99, lots: ["Lot 66 D 110"])) { library in
            let page = try HostedPage(List { FrontMatterPersonsView(volumeId: WiredLibrary.volumeId, selectedPerson: .constant(nil)) },
                                      in: library.appState)
            let before = await Self.settled(page, at: 90)
            #expect(before >= 90, "precondition: the page lists the volume's 90 people")
            let list = try #require(page.list)
            list.setContentOffset(CGPoint(x: 0, y: 1_500), animated: false)
            try await Task.sleep(for: .milliseconds(300))
            let place = list.contentOffset.y, first = list.indexPathsForVisibleItems.min()
            try #require(place > 1_000, "precondition: the list scrolled, to \(place)")

            #expect(await library.download(force: true) == .queued)
            var fewest = before
            let read = await eventually {
                fewest = min(fewest, page.rowCount)
                return page.rowCount == before + 9
            }
            #expect(read, "the page lists the people of the file before the update until it's opened again: \(page.rowCount)")
            #expect(fewest == before, "the list was taken off the screen while the update's was read: \(fewest) rows")
            try await Task.sleep(for: .milliseconds(300))
            #expect(abs(list.contentOffset.y - place) < 1 && list.indexPathsForVisibleItems.min() == first,
                    "the reader's place went from \(place) to \(list.contentOffset.y)")
            #expect(await page.close(), "the page stayed in memory after its window closed")
        }
    }

    @Test("A list of sources left open shows an update's (#2368)")
    func aListOfSourcesFollowsAnUpdate() async throws {
        let lots = (1...40).map { "Lot \(50 + $0 / 10) D \(100 + $0)" }
        try await Self.withFrontMatter(Self.frontMatterFile(persons: 1, lots: lots),
                                       updatedTo: Self.frontMatterFile(persons: 1, lots: lots + ["Lot 70 D 217"])) { library in
            let page = try HostedPage(List {
                VolumeSourcesView(volumeId: WiredLibrary.volumeId, sourceNeighborsTarget: .constant(nil),
                                  crossVolumeTarget: .constant(nil), collectionDetailTarget: .constant(nil))
            }, in: library.appState)
            let before = await Self.settled(page, at: 41)
            #expect(before >= 41, "precondition: the page lists the Department and its 40 files")
            let list = try #require(page.list)
            list.setContentOffset(CGPoint(x: 0, y: 900), animated: false)
            try await Task.sleep(for: .milliseconds(300))
            let place = list.contentOffset.y
            try #require(place > 600, "precondition: the list scrolled, to \(place)")
            #expect(await library.download(force: true) == .queued)
            #expect(await eventually { page.rowCount == before + 1 },
                    "the page lists the sources of the file before the update until it's opened again: \(page.rowCount)")
            try await Task.sleep(for: .milliseconds(300))
            #expect(abs(list.contentOffset.y - place) < 1, "the reader's place went from \(place) to \(list.contentOffset.y)")
            #expect(await page.close(), "the page stayed in memory after its window closed")
        }
    }

    /// The outline's rows are known by ids of their own, made with the outline, so one read again was all new rows, each
    /// open: the reader's place and the branches they had closed went with the old ones.
    @Test("An outline of sources read again keeps the rows it finds again, and so the branches the reader closed (#2368)")
    func theOutlineKeepsItsRows() {
        func entry(_ text: String, depth: Int) -> VolumeSourceEntry {
            VolumeSourceEntry(kind: .item, depth: depth, isHeading: depth == 0, rawText: text)
        }
        let old = VolumeSourcesView.buildTree([
            entry("National Archives", depth: 0), entry("Central Files", depth: 1), entry("Lot Files", depth: 1), entry("Lot 1", depth: 2),
            entry("Library of Congress", depth: 0), entry("Papers", depth: 1), entry("Papers", depth: 1)])
        // A file is added under a branch that stays, a branch goes, and a repository comes first.
        let new = VolumeSourcesView.buildTree([
            entry("Ford Library", depth: 0), entry("Papers", depth: 1),
            entry("National Archives", depth: 0), entry("Lot Files", depth: 1), entry("Lot 1", depth: 2), entry("Lot 2", depth: 2),
            entry("Library of Congress", depth: 0), entry("Papers", depth: 1), entry("Papers", depth: 1), entry("Papers", depth: 1)])
        let kept = VolumeSourcesView.keepingIDs(of: old, in: new)
        func flat(_ nodes: [SourceTreeNode]) -> [(text: String, id: UUID)] {
            nodes.flatMap { [($0.entry.rawText, $0.id)] + flat($0.children ?? []) }
        }
        #expect(flat(kept).map(\.text) == flat(new).map(\.text), "the list just read is what's shown")
        #expect(kept[1].id == old[0].id)
        #expect(kept[1].children?[0].id == old[0].children?[1].id, "Lot Files")
        #expect(kept[1].children?[0].children?[0].id == old[0].children?[1].children?[0].id, "Lot 1")
        #expect(kept[2].children?.prefix(2).map(\.id) == old[1].children?.map(\.id), "two rows of one text are matched in order")
        // What's new has an id no old row had, though a row elsewhere prints the same: the Ford Library and its Papers, Lot 2,
        // and the Library of Congress's third Papers.
        let known = Set(flat(old).map(\.id))
        #expect(flat(kept).filter { !known.contains($0.id) }.map(\.text) == ["Ford Library", "Papers", "Lot 2", "Papers"])
        #expect(Set(flat(kept).map(\.id)).count == flat(kept).count, "two rows share an id")
        #expect(VolumeSourcesView.keepingIDs(of: [], in: new).map(\.id) == new.map(\.id), "the first read")
    }

    /// The packet's own PDF, which is drawn with it, is where a test reads what it says.
    @Test("A visit's packet left open is built again when an update of one of its volumes has been indexed (#2368)")
    func aPacketFollowsAnUpdate() async throws {
        try await Self.withFrontMatter(Self.frontMatterFile(persons: 1, lots: ["Lot 66 D 110"]),
                                       updatedTo: Self.frontMatterFile(persons: 1, lots: ["Lot 70 D 217"])) { library in
            let container = try ModelContainer.makeTestContainer()
            let plan = ArchiveVisitPlan(name: "A visit")
            container.mainContext.insert(plan)
            plan.addSeeds([(WiredLibrary.volumeId, "d1")], includeSource: true, includeExternalRefs: true, in: container.mainContext)
            try container.mainContext.save()
            let title = "L186 \(UUID().uuidString)"
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(TripPacketPDFRenderer.fileName(title: title))
            defer { try? FileManager.default.removeItem(at: file) }
            func said(_ lot: String) -> Bool { PDFDocument(url: file)?.string?.contains(lot) == true }

            let page = try HostedPage(TripPacketSheet(plan: plan, title: title, researchQuestion: nil), in: library.appState)
            #expect(await eventually(timeout: .seconds(20)) { said("66 D 110") }, "precondition: the packet names the document's lot")
            #expect(await library.download(force: true) == .queued)
            #expect(await eventually(timeout: .seconds(20)) { said("70 D 217") && !said("66 D 110") },
                    "the packet names the lot of the file before the update until it's opened again")
            #expect(await page.close(), "the page stayed in memory after its window closed")
        }
    }

    @Test("The rows on screen stay while an update's are read, and one pass is read once")
    func theRowsStayWhileAnUpdateIsRead() async throws {
        let update = WiredLibrary.delivering(WiredLibrary.file(documents: 5))
        try await WiredLibrary.with(documents: 3, transfer: update) { library in
            let id = WiredLibrary.volumeId
            let vm = BrowserViewModel(appState: library.appState)
            let (chapter, key) = try await openChapter(vm)
            #expect(vm.compilationDocuments[key]?.count == 3)
            #expect(await library.download(force: true) == .queued)
            try #require(await eventually { vm.finishedPasses(of: id) == 2 })

            // The load's first job, then the reader's: both start on the main actor in the order they are made, and the
            // load can't have its rows before it has left the main actor for the index (`CompilationDocumentLoadingTests`).
            let load = Task { @MainActor in await vm.loadDocuments(for: chapter, volumeId: id) }
            let reader = Task { @MainActor () -> (loaded: Bool, rows: Int) in
                (vm.documentLoadState(forKey: key).isLoaded, vm.compilationDocuments[key]?.count ?? 0)
            }
            let during = await reader.value
            await load.value
            #expect(during.loaded && during.rows == 3, """
                the list is taken off the screen, and the reader's place in it lost, while an update's rows are read: \
                \(during)
                """)
            #expect(vm.compilationDocuments[key]?.count == 5)

            // The pass has nothing more to give, so the page's other calls read nothing: blanked, the rows stay blank.
            vm.compilationDocuments[key] = []
            await vm.loadDocuments(for: chapter, volumeId: id)
            #expect(vm.compilationDocuments[key]?.isEmpty == true, "each call reads the whole volume again")
            vm.volumeStructures[id] = VolumeStructure(volumeId: id, sections: [chapter])
            await vm.loadVolumeStructure(for: try #require(vm.manifestStore.entry(forVolumeId: id)))
            #expect(vm.volumeStructures[id]?.section(withId: "ch1")?.documentIds.count == 3,
                    "each visit to the volume's page reads its contents again")
        }
    }

    @Test("A read that began before an update and ends after it changes nothing the update's own read left")
    func anOlderReadIsDropped() async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let id = WiredLibrary.volumeId
            let passes = PassCount(2)
            let vm = BrowserViewModel(manifestStore: library.appState.manifestStore, tagStore: VolumeLevelTagStore(),
                                      downloadManager: library.manager, indexingPipeline: library.pipeline,
                                      finishedPasses: { _ in passes.value })
            let (chapter, key) = try await openChapter(vm)
            #expect(vm.compilationDocuments[key]?.count == 3)
            // What the read after the second pass left, marked by being empty; and a read that began when only one pass
            // had ended, which answers now.
            vm.compilationDocuments[key] = []
            vm.volumeStructures[id] = VolumeStructure(volumeId: id, sections: [])
            passes.value = 1
            await vm.loadVolumeStructure(for: try #require(vm.manifestStore.entry(forVolumeId: id)))
            #expect(vm.volumeStructures[id]?.isEmpty == true, "the volume's contents go back to those before the update")
            await vm.loadDocuments(for: chapter, volumeId: id)
            #expect(vm.compilationDocuments[key]?.isEmpty == true, "the rows go back to those before the update")

            // One that fails is dropped too. The first read after the table goes ends early and the next one throws
            // (`CompilationDocumentLoadingTests.queryFailureRecordsFailed()`).
            var handle: OpaquePointer?
            #expect(sqlite3_open(library.database.path, &handle) == SQLITE_OK)
            #expect(sqlite3_exec(handle, "DROP TABLE document_cache", nil, nil, nil) == SQLITE_OK)
            sqlite3_close(handle)
            await vm.loadDocuments(for: chapter, volumeId: id)
            await vm.loadDocuments(for: chapter, volumeId: id)
            #expect(vm.documentLoadState(forKey: key).isLoaded,
                    "an older read's failure takes the update's rows off the screen")
            // The control: the read is one that fails, and says so where it is not the older one.
            passes.value = 3
            await vm.loadDocuments(for: chapter, volumeId: id)
            #expect(vm.documentLoadState(forKey: key).failure != nil, "precondition: the reads above failed")
        }
    }

    @Test("A page finds its section again at any depth, and keeps the one it opened where the volume lists it no more")
    func aSectionIsFoundAgain() {
        func section(_ id: String, documents: [String] = [], _ below: [VolumeSection] = []) -> VolumeSection {
            VolumeSection(sectionId: id, divType: "chapter", title: "Section \(id)", documentIds: documents,
                          subsections: below)
        }
        let id = WiredLibrary.volumeId
        let deepest = section("ch11", documents: ["d1", "d2", "d9"])
        let last = section("ch12", documents: ["d3"])
        let structure = VolumeStructure(volumeId: id, sections: [section("comp1", [section("ch8", [deepest])]),
                                                                section("comp2", [last])])
        #expect(structure.section(withId: "ch11") == deepest)
        #expect(structure.section(withId: "ch12") == last, "the search stops in the first compilation")
        #expect(structure.section(withId: "ch8")?.subsections == [deepest])
        #expect(structure.section(withId: "ch13") == nil)

        let vm = BrowserViewModel(manifestStore: ManifestStore(bundledEntries: []), tagStore: VolumeLevelTagStore(),
                                  downloadManager: nil, indexingPipeline: nil)
        let opened = section("ch11", documents: ["d1", "d2"]), dropped = section("ch13", documents: ["d7"])
        #expect(vm.section(openedAs: opened, in: id) == opened, "with nothing read of the volume, the page is blank")
        vm.volumeStructures[id] = structure
        #expect(vm.section(openedAs: opened, in: id) == deepest)
        #expect(vm.section(openedAs: dropped, in: id) == dropped)
        #expect(vm.section(openedAs: opened, in: "frus1900") == opened, "another volume's section is shown for this one's")
        #expect(vm.finishedPasses(of: id) == 0)
    }

    /// The app's source folder.
    private static let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    @Test("Browse's views ask the view model or AppState whether a volume is here, and not the disk or the index")
    func browseAsksAppState() throws {
        let folder = Self.app.appendingPathComponent("Browser")
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
        // The view model's own: what its two answers fall back on, and the load a page runs once.
        let own = ["public func isDownloaded(_ volumeId: String) -> Bool {",
                   "public func isIndexed(_ volumeId: String) -> Bool {",
                   "private func loadStructure(of volumeId: String) async {"]
        // The two drills ask the download manager beside `AppState.indexedVolumeIds`, which a removal and a reset both
        // write once the file has gone, so their rows are drawn again then. L162 walked a removal in the corpus drill
        // before its own change, and each row offered Download; the clusters drill makes the same two reads.
        let drills = ["ClustersBrowseView.swift", "CorpusBrowseView.swift"]
        var throughAppState = 0, throughTheViewModel = 0
        var elsewhere: [String] = []
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            let code = String(decoding: CodingStandardsAuditTests.LexedSource(source).masked, as: UTF8.self)
            var allowed: [Range<String.Index>] = []
            if file.lastPathComponent == "BrowserViewModel.swift" {
                for function in own {
                    let start = try #require(code.range(of: function), "\(function) is gone")
                    let end = try #require(code.range(of: "\n    }\n", range: start.upperBound..<code.endIndex))
                    allowed.append(start.lowerBound..<end.upperBound)
                }
            }
            throughTheViewModel += code.matches(of: /vm\.(isDownloaded|isIndexed)\(/).count
            for call in code.matches(of: /(\w+)\??\.(isVolumeDownloaded|isVolumeIndexed)\(/) {
                if call.output.1 == "appState" {
                    throughAppState += 1
                } else if !allowed.contains(where: { $0.contains(call.range.lowerBound) }) {
                    elsewhere.append("\(file.lastPathComponent): \(call.output.0)")
                }
            }
        }
        #expect(elsewhere.sorted() == drills.map { "\($0): downloadManager?.isVolumeDownloaded(" }, """
            Besides the two drills, these ask the disk or the index for what they draw, which no view hears change, so a \
            volume downloaded, indexed or removed in another window is drawn as it was (#2315). Ask the view model, or \
            appState.isVolumeDownloaded(_:) and appState.isVolumeIndexed(_:)
            """)
        // The scope editor's two, the Mac page's two, the view model's two and the row menu's one.
        #expect(throughAppState >= 7, "the scan found \(throughAppState) asks through AppState: it reads nothing")
        #expect(throughTheViewModel >= 12, "the scan found \(throughTheViewModel) asks through the view model")

        let editor = try String(contentsOf: folder.appendingPathComponent("ScopeEditorView.swift"), encoding: .utf8)
        #expect(editor.contains("isDownloaded: appState.isVolumeDownloaded(id),")
                && editor.contains("isIndexed: appState.isVolumeIndexed(id),"),
                "the scope editor's Add Volumes list marks a volume as it was when the list was drawn (#2314)")
        let browse = try String(contentsOf: folder.appendingPathComponent("BrowserView.swift"), encoding: .utf8)
        #expect(browse.contains("let vm = BrowserViewModel(appState: appState)"),
                "Browse no longer hands its view model AppState's reads")
        let page = try String(contentsOf: folder.appendingPathComponent("VolumeView.swift"), encoding: .utf8)
        #expect(page.contains(".onChange(of: VolumeFileWatch(volumeId: volume.volumeId,"))
        #expect(!page.contains(".onChange(of: appState.downloadQueue)"),
                "the volume page hears only its own download again")
        let taken = try #require(page.range(of: ".onChange(of: volume.volumeId) { previous, _ in"))
        #expect(page[taken.upperBound...].prefix(260).contains("downloadRequested = false\n        }"),
                "on an iPad, a volume opened in another's place says Downloading… for the other's download")
        // The block's two controls ask through one function, which hears a request that queued nothing.
        let blockStart = try #require(page.range(of: "struct VolumeDownloadSection: View {"))
        let blockEnd = try #require(page.range(of: "// MARK: - DownloadFailureNotice", range: blockStart.upperBound..<page.endIndex))
        let block = page[blockStart.lowerBound..<blockEnd.lowerBound]
        #expect(block.matches(of: /enqueueDownload\(/).count == 1 && block.matches(of: /requestDownload\(\)/).count == 3,
                "a control of the Download Required block asks for the download by itself")
        #expect(block.contains("if CorpusVolumePageFollow.reopensAfter(outcome) { downloadRequested = false }"),
                "a volume whose file another window put here first stays on Downloading… for good")
        #expect(block.contains("""
                        if vm.manifestStore.downloadableEntry(forVolumeId: volumeId) != nil {
                            downloadOffer
                        } else {
                            volumeRemoved
                        }
            """), "a volume from the reader's own file is offered as a download, which can't start (answer 738)")
        let words = try #require(block.range(of: "private var volumeRemoved: some View {"))
        let wordsEnd = try #require(block.range(of: "\n    }\n", range: words.upperBound..<block.endIndex))
        let removed = block[words.lowerBound..<wordsEnd.upperBound]
        #expect(removed.contains("VolumeRemovedCopy.title") && removed.contains("VolumeRemovedCopy.detail")
                && !removed.contains("Button"), "Volume Removed is drawn in other words, or over a button (answer 738)")
        let section = try String(contentsOf: folder.appendingPathComponent("CompilationView.swift"), encoding: .utf8)
        // By the volume's id: with Show downloaded volumes only on, Browse's groups leave out a volume just removed,
        // and the store lets go of one that was the reader's own file.
        #expect(section.contains("""
                        if vm.isAbsent(volumeId) {
                            VolumeDownloadSection(vm: vm, volumeId: volumeId, downloadRequested: $downloadRequested)
                        } else {
                            sectionContents
                        }
            """), "a section whose volume has gone keeps its documents, or offers to index a file that isn't here")
        #expect(section.contains("""
                private var volume: VolumeManifestEntry? {
                    vm.manifestStore.entry(forVolumeId: volumeId)
                }
            """), "with Show downloaded volumes only on, the section page can't name a volume just removed")
        let left = try #require(section.range(of: ".onChange(of: appState.downloadQueue.contains(volumeId)) { wasQueued, isQueued in"),
                                "the section page no longer hears its volume's download end")
        #expect(section[left.upperBound...].prefix(120).contains("if wasQueued, !isQueued { downloadRequested = false }"),
                "a download that failed or was cancelled leaves the section page on Downloading… for good")
        let failed = try #require(section.range(of: ".onChange(of: appState.downloadFailures[volumeId]) { previous, failure in"),
                                  "the section page no longer hears its volume's download fail")
        #expect(section[failed.upperBound...].prefix(300)
                    .contains("AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()"),
                "VoiceOver isn't told that the download failed")
    }

    @Test("An empty subseries draws its reason, and turns the downloaded-only filter off where that is why (answer 790)")
    func anEmptySubseriesOffersEveryVolume() throws {
        let page = try String(contentsOf: Self.app.appendingPathComponent("Browser/SubseriesView.swift"), encoding: .utf8)
        let empty = try #require(page.range(of: "let reason = vm.emptyReason(for: group.subseries, within: filterState)"),
                                 "the page no longer asks which filter emptied its list, or leaves its scope out")
        let shown = page[empty.upperBound...].prefix(900)
        #expect(shown.contains("Text(reason.sentence)"), "the page says something other than its reason")
        let offer = try #require(shown.range(of: "if reason == .noneDownloaded {"),
                                 "the button is offered where turning the filter off would list no volume")
        #expect(shown[offer.upperBound...].prefix(420).contains("""
                                    Button(String(localized: "library.empty.showAll", defaultValue: "Show All Volumes")) {
                                        appState.filterDownloadedOnly = false
                                    }
            """), "Show All Volumes no longer turns the downloaded-only filter off")
    }
}

// MARK: - VolumeRemovedTests

/// Which volumes the app has no way to download, so that their pages say Volume Removed, with no button, once they have
/// gone (L162, the owner's answer 738).
///
/// Version history:
///   1.0 — L162 (the owner's answer 738): initial implementation
@Suite("A removed volume the app can't download is one the reader added from their own file (answer 738)")
@MainActor
struct VolumeRemovedTests {

    /// A volumes folder that holds a small file for each of `volumeIds`.
    private static func folder(_ volumeIds: [String]) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("l162-removed-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for volumeId in volumeIds {
            try WiredLibrary.file(documents: 1).write(to: folder.appendingPathComponent("\(volumeId).xml"),
                                                      atomically: true, encoding: .utf8)
        }
        return folder
    }

    @Test("A volume from the reader's own file has no download, while it is here and once it has gone")
    func theReadersOwnFileHasNoDownload() throws {
        let own = "frus1969-76v99"
        let folder = try Self.folder([own, WiredLibrary.volumeId])
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = ManifestStore()
        #expect(store.downloadableEntry(forVolumeId: WiredLibrary.volumeId)?.downloadUrl != nil,
                "a catalogue volume that isn't here is said to be the reader's own")
        store.refreshLocalEntries(volumesDirectory: folder)
        try #require(store.entry(forVolumeId: own) != nil, "precondition: the app lists the reader's own volume")
        #expect(store.downloadableEntry(forVolumeId: own) == nil, "its page offers a download that can't start")
        #expect(store.downloadableEntry(forVolumeId: WiredLibrary.volumeId)?.downloadUrl != nil,
                "a file named after a catalogue volume is that volume, which can be downloaded")
        // The removal, after which the app lists the volume no more, and a section's page has only its id to ask by.
        try FileManager.default.removeItem(at: folder.appendingPathComponent("\(own).xml"))
        store.refreshLocalEntries(volumesDirectory: folder)
        try #require(store.entry(forVolumeId: own) == nil, "precondition: the app has let the volume go")
        #expect(store.downloadableEntry(forVolumeId: own) == nil)
    }

    @Test("A volume the Office has withdrawn is not said to be the reader's own file")
    func aWithdrawnVolumeKeepsItsDownload() async throws {
        let withdrawn = WiredLibrary.volumeId
        let folder = try Self.folder([withdrawn])
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = ManifestStore()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ListingOfOneVolume.self]
        await store.fetchLiveManifest(session: URLSession(configuration: configuration))
        store.refreshLocalEntries(volumesDirectory: folder)
        // The app lists it as it lists the reader's own: no address, though the reader downloaded it.
        try #require(store.entry(forVolumeId: withdrawn)?.provenance == .sideloaded,
                     "precondition: the live listing leaves the volume out")
        #expect(store.downloadableEntry(forVolumeId: withdrawn)?.downloadUrl != nil,
                "a reader who downloaded the volume is told that they added it from their own file")
        try FileManager.default.removeItem(at: folder.appendingPathComponent("\(withdrawn).xml"))
        store.refreshLocalEntries(volumesDirectory: folder)
        try #require(store.entry(forVolumeId: withdrawn) == nil)
        #expect(store.downloadableEntry(forVolumeId: withdrawn)?.downloadUrl != nil)
    }
}

/// Answers the Office's listing with one volume, whatever is asked, so that every other volume has been withdrawn. It
/// holds nothing a test can change, so tests that run side by side can share it.
private final class ListingOfOneVolume: URLProtocol, @unchecked Sendable {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let listing: [[String: Any]] = [["name": "frus1900.xml", "size": 30_000, "sha": "abc",
                                         "download_url": "https://example.test/frus1900.xml"]]
        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil),
              let body = try? JSONSerialization.data(withJSONObject: listing) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

/// How many of a volume's indexing passes have ended, as a test sets it.
@MainActor
private final class PassCount {
    var value: Int
    init(_ value: Int) { self.value = value }
}

/// One of Browse's own pages, or a document's, in a window of the test host's scene, so that its keyed loads run as
/// SwiftUI runs them.
@MainActor
private final class HostedPage {
    private var window: UIWindow?
    /// The page's own store, which holds the visits a document's page records.
    let container: ModelContainer

    init(_ page: some View, in appState: AppState) throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "the test host has no window scene to host the page in")
        // One thing can be presented over a page at a time, and the first document opened after the app is installed comes
        // with a tip, so an alert that a test waits for would never appear (L173). A reader's tap closes the tip first.
        Tips.hideAllTipsForTesting()
        let window = UIWindow(windowScene: scene)
        container = try ModelContainer.makeTestContainer()
        window.rootViewController = UIHostingController(
            rootView: NavigationStack { page }.environment(appState).modelContainer(container))
        window.isHidden = false
        window.layoutIfNeeded()
        self.window = window
    }

    /// Takes the window down and waits for its controller to go, so that the page can't answer another test's library.
    func close() async -> Bool {
        weak let controller = window?.rootViewController
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
        return await eventually(timeout: .seconds(2)) { controller == nil }
    }

    /// The web view a document's page draws its document in, once the page has read it.
    var webView: WKWebView? {
        var views: [UIView] = window.map { [$0] } ?? []
        while let view = views.popLast() {
            if let web = view as? WKWebView { return web }
            views += view.subviews
        }
        return nil
    }

    /// The page's list, once it is drawn.
    var list: UICollectionView? {
        var views: [UIView] = window.map { [$0] } ?? []
        while let view = views.popLast() {
            if let list = view as? UICollectionView { return list }
            views += view.subviews
        }
        return nil
    }

    /// How many rows the page's list holds, headings with them.
    var rowCount: Int {
        guard let list else { return 0 }
        return (0..<list.numberOfSections).reduce(0) { $0 + list.numberOfItems(inSection: $1) }
    }

    /// How many visits a document's page has recorded, which it does each time it reads its document.
    var visits: Int { (try? container.mainContext.fetchCount(FetchDescriptor<ReadingHistoryEntry>())) ?? -1 }

    /// Follows the first cross-reference in the document, as a tap on it does, once the page has drawn one.
    func followCrossReference() async -> Bool {
        let script = """
            (() => {
              const link = document.querySelector('a.cross-ref');
              if (!link) { return false; }
              link.click();
              return true;
            })()
            """
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(10))
        while clock.now < deadline {
            if let web = webView, let followed = try? await web.evaluateJavaScript(script) as? Bool, followed { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return false
    }

    /// The alert over the page, or `nil`.
    var alert: UIAlertController? { window?.rootViewController?.presentedViewController as? UIAlertController }

    /// The kind of thing that is presented over the page, for a failure to name.
    var presented: String { window?.rootViewController?.presentedViewController.map { "\(type(of: $0))" } ?? "nothing" }

    /// The size that what is presented over the page asks for, or `nil` where nothing is.
    var presentedSize: CGSize? { window?.rootViewController?.presentedViewController?.preferredContentSize }

    /// What the popover over the page points at, in the window's points, or `nil` where there is no popover.
    var popoverAnchor: CGRect? {
        guard let window, let popover = window.rootViewController?.presentedViewController?.popoverPresentationController
        else { return nil }
        guard let view = popover.sourceView else { return popover.sourceItem?.frame(in: window) }
        return view.convert(popover.sourceRect.isNull ? view.bounds : popover.sourceRect, to: window)
    }

    /// Takes what is presented over the page down, so that the page can be closed.
    func dismissPresented() async -> Bool {
        window?.rootViewController?.dismiss(animated: false)
        return await eventually { window?.rootViewController?.presentedViewController == nil }
    }
}

/// The marks a list drew for a volume: read once, and again only when a property that reading observed changes, which is
/// when SwiftUI runs a body again.
@MainActor
private final class DrawnMarks {
    private(set) var downloaded = false
    private(set) var indexed = false
    private let volumeId: String
    private let vm: BrowserViewModel

    init(of volumeId: String, in vm: BrowserViewModel) {
        self.volumeId = volumeId
        self.vm = vm
        draw()
    }

    private func draw() {
        withObservationTracking {
            downloaded = vm.isDownloaded(volumeId)
            indexed = vm.isIndexed(volumeId)
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in self?.draw() }
        }
    }
}

// MARK: - DocumentPageFollowsItsVolumeTests

/// A document opened while its volume isn't on the device, as from a note, a collection or History, is read when the
/// volume arrives (L173, the owner's answer 752).
///
/// Until L173 its page said *Volume Not Downloaded* until the reader opened the document again. The iPhone's and iPad's
/// page is run here, in a window, over the library above, whose downloads and removals reach it by the app's own steps.
/// The Mac's page shares the follower, and the rest of it is read from its source, since nothing on the Mac runs a unit
/// test. The check copy walked it before and after.
///
/// Version history:
///   1.0 — L173: initial implementation
@Suite("A document's page reads its document when its volume arrives (answer 752)")
@MainActor
struct DocumentPageFollowsItsVolumeTests {

    /// The document the pages here show, the second of its volume's three.
    fileprivate static let document = DocumentBrowserEntry(documentId: "d2", volumeId: WiredLibrary.volumeId,
                                                           header: "Document 2")

    /// Gives a page time to do what it should not: read its document again, or before its volume is here. What a page
    /// waits for on its way to saying that it can't is one question to the index and one to the disk.
    private static func settle() async { try? await Task.sleep(for: .milliseconds(500)) }

    @Test("A page opened before its volume is here reads its document when the volume arrives, and records one visit")
    func aWaitingPageReads() async throws {
        let arrival = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: nil, transfer: arrival) { library in
            let page = try HostedPage(DocumentView(entry: Self.document), in: library.appState)
            await Self.settle()
            #expect(page.webView == nil)
            #expect(page.visits == 0, "a page that waits for its volume is recorded as a visit")
            #expect(await library.download() == .queued)
            #expect(await eventually { page.webView != nil },
                    "the volume is here, and its document's page says it isn't until the document is opened again")
            try #require(await eventually { library.appState.isVolumeIndexed(WiredLibrary.volumeId) })
            await Self.settle()
            #expect(page.visits == 1, "one opening of the document is recorded \(page.visits) times")
            _ = await page.close()
        }
    }

    /// What covers a page while its volume arrives: another page pushed over it, or another tab.
    enum Cover: CaseIterable { case page, tab }

    @Test("A page behind another one, or behind another tab, reads its document when the reader comes back to it",
          arguments: Cover.allCases)
    func aCoveredPageReads(under cover: Cover) async throws {
        let arrival = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: nil, transfer: arrival) { library in
            let state = CoverState()
            let page = try HostedPage(CoveredReader(cover: cover, state: state), in: library.appState)
            await Self.settle()
            state.isUp = true
            await Self.settle()
            #expect(await library.download() == .queued)
            try #require(await eventually { library.appState.isVolumeIndexed(WiredLibrary.volumeId) })
            await Self.settle()
            state.isUp = false
            #expect(await eventually { page.webView != nil },
                    "the volume arrived behind another \(cover), and the page says it isn't here")
            await Self.settle()
            #expect(page.visits == 1, "one opening of the document is recorded \(page.visits) times")
            _ = await page.close()
        }
    }

    /// Held before L173 as well: a page with a document in it asks nothing of its volume.
    @Test("A document already read stays when its volume is removed, and isn't read again when the volume comes back")
    func aReadPageStays() async throws {
        let back = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: 3, transfer: back) { library in
            let page = try HostedPage(DocumentView(entry: Self.document), in: library.appState)
            try #require(await eventually { page.webView != nil }, "precondition: the page reads its document")
            let drawn = page.webView
            try await library.manager.deleteVolume(volumeId: WiredLibrary.volumeId)
            try #require(await eventually { !library.appState.isVolumeDownloaded(WiredLibrary.volumeId) })
            await Self.settle()
            #expect(page.webView === drawn, "the document leaves the screen with its volume")
            #expect(await library.download() == .queued)
            try #require(await eventually { library.appState.isVolumeIndexed(WiredLibrary.volumeId) })
            await Self.settle()
            #expect(page.webView === drawn)
            #expect(page.visits == 1, "the volume's return is recorded as a visit")
            _ = await page.close()
        }
    }

    /// Held before L173 as well, by an observer of the iPhone's and iPad's page alone (F-19). The Mac's page looked for
    /// two seconds and gave up, so this start takes longer than that.
    @Test("A page opened before the app has started reads its document once it has, however long that takes")
    func anEarlyPageReads() async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            library.appState.downloadManager = nil
            let page = try HostedPage(DocumentView(entry: Self.document), in: library.appState)
            try await Task.sleep(for: .milliseconds(2_500))
            #expect(page.webView == nil && page.visits == 0)
            library.appState.downloadManager = library.manager
            #expect(await eventually { page.webView != nil }, "the app has started, and the page still waits for it")
            await Self.settle()
            #expect(page.visits == 1, "one opening of the document is recorded \(page.visits) times")
            _ = await page.close()
        }
    }

    @Test("The follower loads a waiting page once, and asks the index again when a pass over its volume first ends")
    func theFollowerLoadsOnce() async throws {
        let arrival = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: nil, transfer: arrival) { library in
            let reader = FollowedReader(waitsFor: [.volumeMissing])
            let page = try HostedPage(FollowedReaderView(reader: reader), in: library.appState)
            #expect(await library.download() == .queued)
            #expect(await eventually { reader.loads == 1 && reader.indexReads == 1 },
                    "the volume is here and indexed: loaded \(reader.loads) times, asked the index \(reader.indexReads)")
            // Its document read, the page waits for nothing: the volume can go and come back.
            try await library.manager.deleteVolume(volumeId: WiredLibrary.volumeId)
            try #require(await eventually { !library.appState.isVolumeDownloaded(WiredLibrary.volumeId) })
            await Self.settle()
            #expect(await library.download() == .queued)
            #expect(await eventually { reader.indexReads == 2 })
            // An update leaves the file and the index's rows in place throughout, and has a reload of its own.
            #expect(await library.download(force: true) == .queued)
            try #require(await eventually { library.appState.finishedIndexingPasses[WiredLibrary.volumeId] == 3 })
            await Self.settle()
            #expect(reader.loads == 1, "a document already read is loaded again")
            #expect(reader.indexReads == 2)
            _ = await page.close()
        }
    }

    /// SwiftUI runs one `onChange` twice in a frame at most, and drops a third change for good. The volume's arrival is the
    /// first change to what the follower hears and the page's load the second. The index reads a small volume in that frame
    /// too, and here it always does.
    @Test("The index's answer is heard though it comes in the frame that loads the page")
    func theFollowerHearsTheIndexAsItLoads() async throws {
        try await WiredLibrary.with(documents: nil, transfer: WiredLibrary.held) { library in
            let reader = FollowedReader(waitsFor: [.volumeMissing])
            reader.onceLoaded = { library.appState.markVolumeIndexed(WiredLibrary.volumeId) }
            let page = try HostedPage(FollowedReaderView(reader: reader), in: library.appState)
            await Self.settle()
            try WiredLibrary.file(documents: 3).write(to: library.manager.volumeURL(for: WiredLibrary.volumeId),
                                                      atomically: true, encoding: .utf8)
            library.appState.volumeFilesDidChange()
            #expect(await eventually { reader.loads == 1 && reader.indexReads == 1 },
                    "loaded \(reader.loads) times, asked the index \(reader.indexReads)")
            _ = await page.close()
        }
    }

    /// The Mac's window that comes back with the app, on a document whose volume was removed.
    @Test("The follower loads a page that waits for the app to start, and again when its volume arrives")
    func theFollowerHearsTheStart() async throws {
        let arrival = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: nil, transfer: arrival) { library in
            library.appState.downloadManager = nil
            let reader = FollowedReader(waitsFor: [.awaitingBoot, .volumeMissing])
            let page = try HostedPage(FollowedReaderView(reader: reader), in: library.appState)
            await Self.settle()
            #expect(reader.loads == 0)
            library.appState.downloadManager = library.manager
            #expect(await eventually { reader.loads == 1 }, "the app has started, and the page isn't told")
            await Self.settle()
            #expect(reader.loads == 1, "the page is loaded again while its volume isn't here")
            #expect(await library.download() == .queued)
            #expect(await eventually { reader.loads == 2 && reader.indexReads == 1 })
            _ = await page.close()

            // One wait that gives way to the other with both answers yes: the volume came in between.
            let quick = FollowedReader(waitsFor: [.awaitingBoot, .volumeMissing])
            let second = try HostedPage(FollowedReaderView(reader: quick), in: library.appState)
            await Self.settle()
            quick.load()
            #expect(await eventually { quick.loads == 2 }, "a volume that arrived as the page began to wait is missed")
            _ = await second.close()
        }
    }

    @Test("A page that waits for another volume, or is given another document in place, is left to its own load")
    func theFollowerKeepsToItsVolume() async throws {
        let arrival = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: nil, transfer: arrival) { library in
            let reader = FollowedReader(volumeId: "frus1969-76v02", waitsFor: [.volumeMissing])
            let page = try HostedPage(FollowedReaderView(reader: reader), in: library.appState)
            await Self.settle()
            #expect(await library.download() == .queued)
            try #require(await eventually { library.appState.isVolumeIndexed(WiredLibrary.volumeId) })
            await Self.settle()
            #expect(reader.loads == 0 && reader.indexReads == 0, "another volume's arrival loads the page")
            // An iPad's reader takes the document in the volume that is here, which that document's load reads.
            reader.volumeId = WiredLibrary.volumeId
            await Self.settle()
            #expect(reader.loads == 0 && reader.indexReads == 0, "the document given in place is loaded twice")
            _ = await page.close()
        }
    }

    /// The app's source folder.
    private static let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The app's file at `relative`, with each run of white space as one space.
    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: app.appendingPathComponent(relative), encoding: .utf8)
            .replacing(/\s+/, with: " ")
    }

    @Test("The Mac's page waits for the app's start and for its volume, and records a visit once the document is read")
    func theMacsPageFollows() throws {
        let page = try Self.source("App/MacDocumentView.swift")
        #expect(page.contains("""
            .modifier(DocumentLoadFollower(volumeId: entry.volumeId, gate: loadGate, \
            load: { Task { await loadDocument() } }, \
            readIndexAgain: { Task { await readNeighbors(); await readRevision() } }))
            """), "the page no longer hears its volume arrive")
        #expect(page.contains("""
            guard let dm = appState.downloadManager else { loadGate = .awaitingBoot return }
            """), "the page no longer waits for the app's start")
        let load = try #require(page.range(of: "private func loadDocument() async {"))
        let loadEnd = try #require(page.range(of: "private func readNeighbors() async {", range: load.upperBound..<page.endIndex))
        #expect(!page[load.upperBound..<loadEnd.lowerBound].contains("Task.sleep"), "the page looks for so long and gives up")
        // What the body draws comes from what the page found as it loaded, not from the disk, which no view hears
        // change: asked there, it answered that the volume was here, and the page said *Could not load document*.
        let start = try #require(page.range(of: "var body: some View {"))
        let end = try #require(page.range(of: ".task {", range: start.upperBound..<page.endIndex))
        let body = page[start.upperBound..<end.lowerBound]
        #expect(!body.contains(".isVolumeDownloaded("), "the page asks the disk as it draws")
        let missing = try #require(body.range(of: "} else if loadGate == .volumeMissing {"))
        let failed = try #require(body.range(of: "} else if let error = vm.loadError {"))
        #expect(missing.upperBound < failed.lowerBound, "a volume that isn't here is drawn as a document that can't load")
        #expect(page.contains("""
            if vm.renderModel != nil { \
            vm.recordReadingHistory(projectId: appState.activeProjectId, in: modelContext) }
            """), "a page that waits for its volume is recorded as a visit")
    }

    @Test("What a page and its rail show from the index is asked for again once the index has read the volume")
    func theIndexIsAskedAgain() throws {
        #expect(try Self.source("DocumentView/DocumentView.swift").contains("""
            .modifier(DocumentLoadFollower(volumeId: entry.volumeId, gate: loadGate, \
            load: loadIfItWaited, readIndexAgain: readIndexAgain))
            """))
        let rail = try Self.source("DocumentView/ResearchRailView.swift")
        #expect(rail.contains(".task(id: indexKey) { await loadClassification() }"), """
            a document read before its volume is indexed has no type to correct in the rail until it's opened again
            """)
        #expect(rail.contains("""
            [entry.volumeId, entry.documentId, \
            appState.isVolumeIndexed(entry.volumeId) ? "indexed" : "not indexed"]
            """))
    }
}

/// Whether something covers a page.
@MainActor
@Observable
private final class CoverState {
    var isUp = false
}

/// A document's page that another page, or another tab, can cover, as in Browse's stack and between the app's tabs.
private struct CoveredReader: View {
    let cover: DocumentPageFollowsItsVolumeTests.Cover
    @Bindable var state: CoverState

    var body: some View {
        switch cover {
        case .page:
            DocumentView(entry: DocumentPageFollowsItsVolumeTests.document)
                .navigationDestination(isPresented: $state.isUp) { Color.clear }
        case .tab:
            TabView(selection: $state.isUp) {
                Tab("Reader", systemImage: "doc.text", value: false) {
                    DocumentView(entry: DocumentPageFollowsItsVolumeTests.document)
                }
                Tab("Another", systemImage: "gear", value: true) { Color.clear }
            }
        }
    }
}

/// What `DocumentLoadFollower` is told of a page, and what it has asked the page to do.
@MainActor
@Observable
private final class FollowedReader {
    var volumeId: String
    /// What the page waits for, first to last: each load finds the next of them, and the last one reads the document.
    private var waits: [DocumentLoadGate]
    private(set) var loads = 0
    private(set) var indexReads = 0
    /// What else comes about in the frame that loads the page, once the page has stopped waiting.
    var onceLoaded: () -> Void = {}

    init(volumeId: String = WiredLibrary.volumeId, waitsFor waits: [DocumentLoadGate]) {
        self.volumeId = volumeId
        self.waits = waits
    }

    var gate: DocumentLoadGate { waits.first ?? .open }

    func load() {
        loads += 1
        waits = Array(waits.dropFirst())
    }

    func readIndexAgain() { indexReads += 1 }
}

/// A view that follows its volume as a document's page does.
private struct FollowedReaderView: View {
    let reader: FollowedReader

    var body: some View {
        Color.clear.modifier(DocumentLoadFollower(volumeId: reader.volumeId, gate: reader.gate,
                                                  load: reader.load, readIndexAgain: reader.readIndexAgain))
            .onChange(of: reader.gate) { reader.onceLoaded() }
    }
}

// MARK: - UnlistedCrossReferenceTests

/// What the reader is told and offered when a cross-reference goes into a volume that isn't on this device: the
/// download, where the app's catalogue has an address for the volume, and that the app can't download it where it
/// hasn't (L173). Until L173 the alert offered **Download Volume** for both, and for a volume the catalogue doesn't list
/// the button did nothing.
///
/// The document is read and its link followed in the page itself, and the alert is the one UIKit was given. The Mac's
/// is read from its source (`CorpusBrowserFollowsTheLibraryWiringTests`).
///
/// Version history:
///   1.0 — L173: initial implementation
@Suite("A cross-reference into a volume the app can't download offers no download")
@MainActor
struct UnlistedCrossReferenceTests {

    /// A volume that isn't here, and what the alert over a document that refers to it says and offers.
    struct Reference: CustomTestStringConvertible, Sendable {
        let volumeId: String
        let message: String
        let buttons: [String]
        var testDescription: String { volumeId }
    }

    /// The first is in no catalogue. The second is listed, and its alert is as it was.
    nonisolated static let references = [
        Reference(volumeId: "frus1961-63v99",
                  message: "The app can’t download the linked document’s volume, frus1961-63v99, because its catalog "
                    + "doesn’t list it. If you added the volume from your own file, add that file again in Settings → "
                    + "Volumes & Storage.",
                  buttons: ["View Connections", "Cancel"]),
        Reference(volumeId: "frus1961-63v14",
                  message: "The linked document is in FRUS, 1961–1963, vol. XIV, which isn’t downloaded yet. Download the "
                    + "volume to open the document, or view how the two documents connect.",
                  buttons: ["Download Volume", "View Connections", "Cancel"]),
    ]

    @Test("The alert says why the app can't download a volume, and offers a download only where one can start",
          arguments: references)
    func theAlertOffersWhatCanBeDone(for reference: Reference) async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let link = "See <ref target=\"\(reference.volumeId)#d5\">Document 5</ref>."
            try WiredLibrary.file(documents: 3).replacing("body text", with: link)
                .write(to: library.manager.volumeURL(for: WiredLibrary.volumeId), atomically: true, encoding: .utf8)
            let page = try HostedPage(DocumentView(entry: DocumentPageFollowsItsVolumeTests.document),
                                      in: library.appState)
            try #require(await page.followCrossReference(), "precondition: the document draws its cross-reference")
            try #require(await eventually { page.alert != nil }, "the reference into a missing volume says nothing")
            #expect(page.alert?.title == "Volume Not Downloaded")
            #expect(page.alert?.message == reference.message)
            #expect(page.alert?.actions.compactMap(\.title) == reference.buttons)
            #expect(await page.dismissPresented())
            _ = await page.close()
        }
    }
}

// MARK: - RemovalQuestionTests

/// The question before a note or a highlight is deleted, and the card that a tap on a highlight opens, point at what they're
/// about (L173, the owner's answer 794).
///
/// On iPhone and iPad a confirmation is a popover, whose arrow points at the view that carries it (#1357). These three
/// hung on the whole page or sheet, so the arrow pointed at no note and at no highlight. A highlight has no button of
/// its own, so what a tap on it opens hangs on a clear view laid over the letter that was tapped, and its place comes
/// from the page. It was a question until row L207, and has been the highlight's card since (`HighlightCard`, answer 1063).
/// The other two hang on the note's row and on the highlight's own **Remove…**.
///
/// The reader's page is read, highlighted and tapped here as it runs, and the place is the one UIKit was given for the
/// popover. Nothing here can press a context menu or a button, so the other two are read from their source, and what the
/// card's buttons do is the UI suite's (`SelectionEditMenuTests`). All three were looked at on an iPhone and an iPad.
///
/// Version history:
///   1.0 — L173: initial implementation
///   1.1 — L207: a tap on a highlight opens its card, where it asked whether to remove it
@Suite("The question before a deletion, and a highlight's card, point at what they're about (answer 794)")
@MainActor
struct RemovalQuestionTests {

    /// How the reader has the page when they tap a highlight, and the word that's highlighted.
    struct Reading: CustomTestStringConvertible, Sendable {
        let testDescription: String
        let word: String
        let magnification: Double
    }

    /// The first word is on the page's first screen. The other is in its twentieth paragraph.
    nonisolated static let readings = [
        Reading(testDescription: "as it opens", word: "p02w10", magnification: 1),
        Reading(testDescription: "scrolled", word: "p20w15", magnification: 1),
        Reading(testDescription: "scrolled and magnified", word: "p20w15", magnification: 2),
    ]

    /// A word's box, as JavaScript that a script here can start with: `box` in the page's client points.
    private static func finding(_ word: String) -> String {
        """
        const texts = document.createTreeWalker(document.querySelector('.frus-document'), NodeFilter.SHOW_TEXT);
        let found = texts.nextNode();
        while (found && !found.data.includes('\(word)')) { found = texts.nextNode(); }
        const letters = new Range(), first = found.data.indexOf('\(word)');
        letters.setStart(found, first);
        letters.setEnd(found, first + \(word.count));
        const box = letters.getBoundingClientRect();
        """
    }

    /// The numbers `script` returns as an array, once it returns `count` of them; `nil` before that.
    private static func numbers(_ count: Int, from script: String, in web: WKWebView) async -> [Double]? {
        let numbers = (try? await web.evaluateJavaScript("(() => { \(script) })()")) as? [NSNumber]
        return numbers?.count == count ? numbers?.map(\.doubleValue) : nil
    }

    /// Magnifies the page and brings `word` to the middle of the view, as far as the page goes, as fingers do. Says
    /// where in the window the word then stands, by the scroll view's own numbers, once the page has heard of both.
    ///
    /// A page that has just loaded can still put its view back at the top and at its own size, so this is done again
    /// until the page keeps it.
    private static func bring(_ word: String, magnified scale: CGFloat, in web: WKWebView) async throws -> CGRect {
        let scroll = web.scrollView
        var heard: [Double]?
        for _ in 0..<10 {
            let place = try #require(await numbers(4, from: """
                \(finding(word)) const page = document.documentElement.getBoundingClientRect();
                return [box.x - page.x, box.y - page.y, box.width, box.height];
                """, in: web), "\(word) isn't on the page").map { $0 * scale }
            let inPage = CGRect(x: place[0], y: place[1], width: place[2], height: place[3])
            scroll.setZoomScale(scale, animated: false)
            scroll.setContentOffset(
                CGPoint(x: max(0, min(inPage.midX - scroll.bounds.width / 2, scroll.contentSize.width - scroll.bounds.width)),
                        y: max(0, min(inPage.midY - scroll.bounds.height / 2, scroll.contentSize.height - scroll.bounds.height))),
                animated: false)
            // The page and its scroll view are in two processes, so their readings must agree. The page can say where it
            // is before it has laid itself out there, so the word has to be in its reach as well.
            var agreeing = 0
            for _ in 0..<20 where agreeing < 3 {
                try await Task.sleep(for: .milliseconds(50))
                heard = await numbers(4, from: """
                    \(finding(word)) const v = visualViewport;
                    const reached = document.elementFromPoint(box.x + box.width / 2, box.y + box.height / 2);
                    return [v.scale, v.pageLeft, v.pageTop, reached ? 1 : 0];
                    """, in: web)
                let agree = heard.map {
                    abs($0[0] - scale) < 0.01 && abs(scroll.zoomScale - scale) < 0.01
                        && abs($0[1] * scale - scroll.contentOffset.x) < 1
                        && abs($0[2] * scale - scroll.contentOffset.y) < 1 && $0[3] == 1
                }
                agreeing = agree == true ? agreeing + 1 : 0
            }
            if agreeing == 3 { return scroll.convert(inPage, to: nil) }
        }
        return try #require(nil as CGRect?, """
            precondition: the page stands at \(scroll.zoomScale)× and \(scroll.contentOffset), and says \(heard ?? [])
            """)
    }

    @Test("A highlight's card points at the letter that was tapped, wherever the page is", arguments: readings)
    func theCardPointsAtTheHighlight(on reading: Reading) async throws {
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let text = (1...40).map { p in (1...30).map { String(format: "p%02dw%02d", p, $0) }.joined(separator: " ") }
                .joined(separator: "</p><p>")
            let file = library.manager.volumeURL(for: WiredLibrary.volumeId)
            try WiredLibrary.file(documents: 3).replacing("body text", with: text)
                .write(to: file, atomically: true, encoding: .utf8)
            let document = DocumentPageFollowsItsVolumeTests.document
            let read = DocumentViewModel(entry: document, volumeEntry: nil, parser: FRUSDocumentParser())
            await read.load(volumeURL: file)
            let model = try #require(read.renderModel, "precondition: the document can be read")
            let flat = buildFlatText(from: model)
            let start = flat.utf16.distance(from: flat.startIndex, to: try #require(flat.range(of: reading.word)).lowerBound)

            let page = try HostedPage(DocumentView(entry: document), in: library.appState)
            page.container.mainContext.insert(DocumentHighlight(
                volumeId: document.volumeId, documentId: document.documentId,
                startOffset: start, endOffset: start + reading.word.utf16.count,
                renderingVersion: ASTToRenderNodeConverter.renderingVersion(for: model)))
            try page.container.mainContext.save()
            try #require(await eventually { page.webView != nil }, "precondition: the page reads its document")
            let web = try #require(page.webView)
            var drawn: [Double]?
            for _ in 0..<200 where drawn != [1] {
                try await Task.sleep(for: .milliseconds(50))
                drawn = await Self.numbers(1, from: "return [document.readyState === 'complete' ? CSS.highlights.size : 0];",
                                           in: web)
            }
            try #require(drawn == [1], "precondition: the page draws its highlight")

            let word = try await Self.bring(reading.word, magnified: reading.magnification, in: web)
            let tapped = await Self.numbers(1, from: """
                \(Self.finding(reading.word)) const x = box.x + box.width / 2, y = box.y + box.height / 2;
                document.elementFromPoint(x, y).dispatchEvent(new MouseEvent('click', { bubbles: true, clientX: x, clientY: y }));
                return [1];
                """, in: web)
            try #require(tapped == [1], "precondition: the highlight is where a tap can reach it")
            let pointsAtTheWord = await eventually(timeout: .seconds(5)) {
                guard let anchor = page.popoverAnchor else { return false }
                return abs(anchor.minY - word.minY) < 1 && abs(anchor.maxY - word.maxY) < 1
                    && anchor.minX > word.minX - 1 && anchor.maxX < word.maxX + 1
            }
            #expect(pointsAtTheWord, """
                the word is at \(word), and the card points at \(page.popoverAnchor.map { "\($0)" } ?? "nothing"), over \
                \(page.presented)
                """)
            // The card and no question: seven places of 44 points and its margins, on every screen that has the room.
            #expect(page.alert == nil, "a tap on a highlight asks a question again: \(page.alert?.title ?? "")")
            #expect(await eventually(timeout: .seconds(5)) { page.presentedSize?.width == 332 },
                    "what the tap opened is \(page.presentedSize.map { "\($0)" } ?? "nothing")")
            #expect(await page.dismissPresented())
            _ = await page.close()
        }
    }

    /// The app's file at `relative`, with each run of white space as one space.
    private static func source(_ relative: String) throws -> String {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        return try String(contentsOf: app.appendingPathComponent(relative), encoding: .utf8).replacing(/\s+/, with: " ")
    }

    @Test("All Notes asks on the note's own row, and the review of changes on the highlight's own button")
    func theOtherTwoHangOnWhatAsks() throws {
        let notes = try Self.source("Research/AllNotesScreen.swift")
        #expect(notes.contains(".buttonStyle(.plain) .modifier(NoteRowDeletion { delete(row) }) } .listStyle(.inset)"),
                "a note's row in the list no longer carries its own question")
        #expect(notes.contains("""
            .contextMenu { Button(role: .destructive) { isAsking = true } label: { \
            Label(NoteEditorDialogCopy.deleteAction, systemImage: "trash") } } \
            .modifier(DeleteNoteConfirmation(isPresented: $isAsking, delete: delete))
            """), "the row's Delete no longer asks on the row")
        #expect(!notes.contains(".confirmationDialog("), "All Notes asks from the page again, whose arrow points at no note")

        let sheet = try Self.source("DocumentView/DocumentChangeReviewSheet.swift")
        #expect(sheet.contains("""
            RemoveHighlightButton { searches[highlight.id] = nil HighlightReview.delete(highlight, in: modelContext) \
            HighlightAnnouncement.removed.post(HighlightColorNames()) appState.revisionReviewToken += 1 }
            """), "a highlight's row no longer has a button that asks")
        #expect(sheet.contains("""
            { isAsking = true } .buttonStyle(.bordered) .controlSize(.small) \
            .highlightRemovalConfirmation(isPresented: $isAsking, remove: remove)
            """), "the button's question no longer hangs on the button")
        #expect(sheet.components(separatedBy: "confirmationDialog(").count == 2, "the sheet asks from somewhere else too")
    }
}

// MARK: - StorageCountsArrivalsTests

/// Volumes & Storage counts and lists a volume that arrives while the page is open (L173, the owner's answer 761).
///
/// Until L173 the page measured as it opened and after its own removals, imports and passes: "5 of 553 downloaded", 35
/// seconds after the sixth had arrived, with the sixth in no list. The iPhone's and iPad's page is run here, in a
/// window, over the library above. The Mac's shares the model it draws from and the modifier that measures again, so
/// that much of it is read from its source; the check copy walked it before and after.
///
/// Version history:
///   1.0 — L173: initial implementation
///   1.1 — L186 (#2356): After an Update, on the same page, hears each update as it ends
@Suite("Volumes & Storage counts a download that finishes while it's open (answer 761)")
@MainActor
struct StorageCountsArrivalsTests {

    /// A second volume, for a queue of two.
    private static let second = "frus1969-76v02"

    /// The page, open over `library` and measured once, with what it draws from.
    private static func openPage(over library: WiredLibrary) async throws -> (HostedPage, DownloadedVolumesListModel) {
        // Without a connection the page asks GitHub for no catalogue.
        library.appState.isOnline = false
        let page = try HostedPage(VolumesStorageHubView(), in: library.appState)
        let shown = library.appState.downloadedVolumes
        try #require(await eventually { shown.report != nil }, "precondition: the page measures as it opens")
        return (page, shown)
    }

    /// The page's sentence, over the catalogue's 553 volumes.
    private static func sentence(_ shown: DownloadedVolumesListModel) -> String {
        shown.heroContent(catalogCount: 553, interruptedCount: 0).status
    }

    @Test("A volume that arrives is counted and listed, and read as indexed once its pass ends")
    func anArrivalIsCounted() async throws {
        let arrival = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        try await WiredLibrary.with(documents: nil, transfer: arrival) { library in
            let (page, shown) = try await Self.openPage(over: library)
            #expect(Self.sentence(shown) == "0 of 553 downloaded · nothing indexed yet")
            #expect(await library.download() == .queued)
            #expect(await eventually { shown.entries.map(\.volumeId) == [WiredLibrary.volumeId] },
                    "the volume is here, and the page lists it nowhere until it is opened again")
            #expect(await eventually { Self.sentence(shown) == "1 of 553 downloaded · all indexed · nothing needs attention" },
                    "the volume is here and indexed, and the page says “\(Self.sentence(shown))”")
            #expect(shown.indexState(of: WiredLibrary.volumeId) == .indexed)
            _ = await page.close()
        }
    }

    @Test("A queue is measured once it empties, not as each volume lands, and one the reader cancels is measured too")
    func aCancelledQueueCountsWhatLanded() async throws {
        let deliver = WiredLibrary.delivering(WiredLibrary.file(documents: 3))
        // The first volume lands. The second goes on until the reader cancels it.
        let transfer: DownloadManager.DownloadTask = { request in
            guard request.url?.lastPathComponent == "volume.xml" else { return try await WiredLibrary.held(request) }
            return try await deliver(request)
        }
        try await WiredLibrary.with(documents: nil, transfer: transfer) { library in
            let (page, shown) = try await Self.openPage(over: library)
            #expect(await library.manager.enqueueDownload(volumeId: Self.second, downloadUrl: "https://example.invalid/2.xml",
                                                          force: false) == .queued)
            #expect(await library.download() == .queued)
            try #require(await eventually { library.appState.isVolumeIndexed(WiredLibrary.volumeId) })
            #expect(shown.entries.isEmpty, "the whole library is measured for one volume of a queue")
            await library.manager.cancelAll()
            #expect(await eventually { shown.entries.map(\.volumeId) == [WiredLibrary.volumeId] },
                    "the queue was cancelled, and the volume that had landed is listed nowhere")
            #expect(Self.sentence(shown) == "1 of 553 downloaded · all indexed · nothing needs attention")
            _ = await page.close()
        }
    }

    @Test("A download that fails leaves the count as it was, with no error on the page")
    func aFailedDownloadChangesNothing() async throws {
        let library = WiredLibrary.file(documents: 3)
        let transfer: DownloadManager.DownloadTask = { request in
            guard request.url?.lastPathComponent == "volume.xml" else { throw URLError(.badServerResponse) }
            return try await WiredLibrary.delivering(library)(request)
        }
        try await WiredLibrary.with(documents: 3, transfer: transfer) { library in
            let (page, shown) = try await Self.openPage(over: library)
            try #require(await eventually { Self.sentence(shown) == "1 of 553 downloaded · all indexed · nothing needs attention" })
            #expect(await library.manager.enqueueDownload(volumeId: Self.second, downloadUrl: "https://example.invalid/2.xml",
                                                          force: false) == .queued)
            try #require(await eventually { library.appState.downloadFailures[Self.second] != nil },
                         "precondition: the download fails for good")
            try? await Task.sleep(for: .milliseconds(500))
            #expect(Self.sentence(shown) == "1 of 553 downloaded · all indexed · nothing needs attention")
            #expect(shown.loadError == nil)
            _ = await page.close()
        }
    }

    /// An Update All is one queue, and a queue is called done two seconds after its last volume. After an Update was read again
    /// then and not before, so a volume's row said *Updated* over "No changes waiting" for as long as the others took.
    @Test("After an Update says what an update brought as that update ends, while the queue goes on (#2356)")
    func afterAnUpdateHearsEachUpdate() async throws {
        // One document corrected and one added make two rows, where "No changes waiting" is one. The one added has a number, as
        // a volume's documents have and the fixture's others don't: without one, nothing names it.
        let update = WiredLibrary.file(documents: 4)
            .replacingOccurrences(of: "<head>Document 1</head><p>body text", with: "<head>Document 1</head><p>body text, corrected")
            .replacingOccurrences(of: "xml:id=\"d4\"", with: "n=\"4\" xml:id=\"d4\"")
        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.delivering(update)) { library in
            let appState = library.appState
            try #require(await eventually { appState.indexingBatch == nil }, "precondition: the first index's queue is done")
            // This queue isn't, for as long as the test runs.
            appState.indexingBatchSettleSeconds = 600
            appState.indexingBatchStallTimeout = 600
            let entry = try #require(appState.manifestStore.entry(forVolumeId: WiredLibrary.volumeId))
            appState.keepingCurrent.listed([UpdatableVolume(entry: entry, isSideloaded: false)])
            let page = try HostedPage(List { VolumeUpdateReviewSection() }, in: appState)
            try #require(await eventually { page.rowCount > 0 }, "precondition: the section is drawn")
            try await Task.sleep(for: .milliseconds(300))
            let before = page.rowCount

            await appState.keepingCurrent.update(entry.volumeId, downloads: library.manager)
            try #require(await eventually { appState.keepingCurrent.rows.first?.status == .updated }, "precondition: the update ends")
            let (added, changed) = try await (library.pipeline.newDocuments(), library.pipeline.unreviewedDocumentRevisions())
            try #require(added.map(\.documents.count) == [1] && changed.count == 1, "precondition: it adds a document and changes one")
            #expect(await eventually(timeout: .seconds(5)) { page.rowCount == before + 1 },
                    "the volume's row says Updated, and After an Update still has \(page.rowCount) rows of \(before + 1)")
            #expect(appState.indexingBatch != nil, "precondition: the queue goes on")
            #expect(await page.close(), "the page stayed in memory after its window closed")
        }
    }

    @Test("Between the two measurements a volume's row follows its own pass, and an unlisted volume waits for its report")
    func eachPassIsHeard() {
        let appState = AppState()
        let shown = appState.downloadedVolumes
        shown.report = StorageReport(
            totalVolumesBytes: 20, totalIndexBytes: 0, totalSummariesBytes: 0, totalVectorBytes: 0,
            totalModelBytes: 0, perVolume: ["frus1900", "frus1901"].map { VolumeStorageEntry(volumeId: $0, volumeFileBytes: 10) })
        #expect(Self.sentence(shown) == "2 of 553 downloaded · 2 not yet indexed · nothing needs attention")
        appState.markVolumeIndexed("frus1900")
        #expect(shown.indexState(of: "frus1900") == .indexed)
        #expect(Self.sentence(shown) == "2 of 553 downloaded · 1 not yet indexed · nothing needs attention")
        // Arrived and read since the last measurement: in no count until the next, and right in it at once.
        appState.markVolumeIndexed("frus1902")
        #expect(Self.sentence(shown) == "2 of 553 downloaded · 1 not yet indexed · nothing needs attention")
        appState.markVolumeIndexed("frus1901")
        #expect(Self.sentence(shown) == "2 of 553 downloaded · all indexed · nothing needs attention")
    }

    @Test("The page and the list pushed over it measure when a queue empties and when its indexing ends, and not before")
    func theTwoMeasurements() async throws {
        let appState = AppState()
        let counter = MeasurementCount()
        let page = try HostedPage(Text(verbatim: "Volumes & Storage")
            .modifier(MeasuresAgainAfterDownloads(measure: { counter.count += 1 })), in: appState)
        func settle() async { try? await Task.sleep(for: .milliseconds(300)) }
        await settle()
        #expect(counter.count == 0, "opening the page is its own measurement's business")
        appState.downloadQueue = ["frus1900", "frus1901"]
        await settle()
        appState.downloadQueue = ["frus1901"]
        await settle()
        #expect(counter.count == 0, "a volume that leaves the queue has the whole library measured")
        let update = IndexingProgressUpdate(volumeId: "frus1900", stage: .reading, completedDocuments: 1, totalDocuments: 2,
                                            docsPerSecond: 1)
        appState.indexingBatch = IndexingBatch(total: 2, completed: 0, latest: update, volumeIds: ["frus1900", "frus1901"])
        appState.downloadQueue = []
        #expect(await eventually { counter.count == 1 }, "the queue has emptied, and nothing measures")
        appState.indexingBatch?.completed = 1
        await settle()
        #expect(counter.count == 1, "a volume's pass has the whole library measured")
        appState.indexingBatch = nil
        #expect(await eventually { counter.count == 2 }, "the indexing has ended, and nothing measures")
        _ = await page.close()
    }

    /// A volume's match file lands after its text, when the page has done measuring. The section that counts them is run
    /// here in a window, and the size it hands to the page's hero is what is read.
    @Test("A match file that lands, or goes with its volume, is counted, and the hero's size follows the count")
    func aMatchFileIsCounted() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("match-files-\(UUID().uuidString)", isDirectory: true)
        let published = folder.appendingPathComponent("published", isDirectory: true)
        try FileManager.default.createDirectory(at: published, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let volumeId = WiredLibrary.volumeId, provenance = SemanticSetFixture.provenance
        let file = SemanticVectorsArtifacts.volumeShard(
            codes: Array(repeating: Array(repeating: 1, count: provenance.shippingDims), count: 3),
            scales: [1, 1, 1], dims: provenance.shippingDims, provenance: provenance)
        try file.write(to: published.appendingPathComponent("\(volumeId).vec"))
        let store = SemanticShardStore(directory: folder.appendingPathComponent("device", isDirectory: true),
                                       provenance: provenance, expectedCounts: [volumeId: 3])
        let digest = SHA256.hash(data: file).map { String(format: "%02x", $0) }.joined()

        try await WiredLibrary.with(documents: 3, transfer: WiredLibrary.held) { library in
            let appState = library.appState
            appState.semanticShardStore = store
            appState.semanticShardFetcher = SemanticShardFetcher(
                baseURL: published, expectations: [volumeId: .init(bytes: file.count, sha256: digest)])
            let shown = appState.downloadedVolumes
            shown.report = StorageReport(totalVolumesBytes: 20, totalIndexBytes: 7, totalSummariesBytes: 0,
                                         totalVectorBytes: 0, totalFigureBytes: 3,
                                         totalModelBytes: 0, perVolume: [VolumeStorageEntry(volumeId: volumeId, volumeFileBytes: 20)])
            let page = try HostedPage(Form { SemanticStorageSection() }, in: appState)
            try? await Task.sleep(for: .milliseconds(500))
            #expect(shown.report?.totalVectorBytes == 0)

            // With Download With Volumes on, as it is by default, whatever another suite has it at.
            let key = SettingsKeys.autoDownloadSemanticShards, saved = UserDefaults.standard.object(forKey: key)
            UserDefaults.standard.set(true, forKey: key)
            appState.isOnline = true
            let started = appState.fetchSemanticShardIfNeeded(for: volumeId, reason: .volumeDownloaded)
            if let saved { UserDefaults.standard.set(saved, forKey: key) } else { UserDefaults.standard.removeObject(forKey: key) }
            try #require(started, "precondition: the match file is fetched as its volume is")
            #expect(await eventually { shown.report?.totalVectorBytes == file.count },
                    "the match file is here, and the page counts \(shown.report?.totalVectorBytes ?? -1) bytes of them")
            #expect(shown.report?.grandTotalBytes == 30 + file.count, "the rest of the report was lost")
            #expect(shown.entries.map(\.volumeId) == [volumeId])

            // As the app's removal of a volume does (`theRemovalsSaySo`).
            await store.removeShard(for: volumeId)
            appState.semanticShardsDidChange()
            #expect(await eventually { shown.report?.totalVectorBytes == 0 }, "a removed volume's match file is counted")

            // A run of the reader's own, begun on a page they have since left, so that its end is all this one hears.
            await appState.downloadAllSemanticShards()
            #expect(await eventually { shown.report?.totalVectorBytes == file.count },
                    "Download Missing Match Files has ended, and the page counts none of what it brought")
            _ = await page.close()
        }
    }

    @Test("A run of files is measured once at a time, and once more when they're all here, not once for each")
    func aRunIsNotMeasuredFileByFile() async {
        let gate = OneMeasurementAtATime(pause: .milliseconds(50))
        let run = HeldMeasurement()
        let opened = Task { await gate.ask(atOnce: true) { await run.measure() } }
        #expect(await eventually { run.isHeld }, "a page that opens waits to measure")
        for _ in 1...60 {
            run.files += 1
            await gate.ask(atOnce: false) { await run.measure() }
        }
        #expect(run.counted == [0], "a file has a measurement of its own, beside the one running")
        run.release()
        await opened.value
        #expect(run.counted == [0, 60], "the files that came while the page measured are counted \(run.counted)")
        run.files += 1
        await gate.ask(atOnce: false) { await run.measure() }
        #expect(run.counted == [0, 60, 61], "the next file isn't counted")
    }

    @Test("The reader's own press is measured at once, though files are landing")
    func aPressIsMeasuredAtOnce() async {
        let gate = OneMeasurementAtATime(pause: .seconds(3600))
        let counter = MeasurementCount()
        Task { await gate.ask(atOnce: false) { counter.count += 1 } }
        try? await Task.sleep(for: .milliseconds(100))
        #expect(counter.count == 0, "a file that lands doesn't wait for the next")
        await gate.ask(atOnce: true) { counter.count += 1 }
        #expect(await eventually { counter.count == 1 }, "the reader's press waits for the files that are landing")
    }

    @Test("Both platforms' pages measure again after a download, and so does the list iPhone and iPad push over theirs")
    func bothPagesMeasureAgain() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func source(_ name: String) throws -> String {
            try String(contentsOf: root.appending(path: "FRUSExplorer/Settings/\(name)"), encoding: .utf8)
        }
        let mount = ".modifier(MeasuresAgainAfterDownloads(measure: loadReport))"
        let mac = try source("MacVolumesStorageHub.swift"), phone = try source("VolumesStorageHubView.swift")
        #expect(mac.components(separatedBy: mount).count - 1 == 1, "the Mac's page keeps the count it opened with")
        #expect(phone.components(separatedBy: mount).count - 1 == 2,
                "the page on iPhone and iPad, or the list pushed over it, keeps the count it opened with")
    }
}

/// How many times a page has measured.
@MainActor
private final class MeasurementCount {
    var count = 0
}

/// A measurement whose first run goes on until it's let go, as one of a full library does while files land.
@MainActor
private final class HeldMeasurement {
    /// The files on the device.
    var files = 0
    /// How many files each run found as it began.
    private(set) var counted: [Int] = []
    private var held: CheckedContinuation<Void, Never>?

    /// Whether the first run has begun and not been let go.
    var isHeld: Bool { held != nil }

    func measure() async {
        counted.append(files)
        if counted.count == 1 { await withCheckedContinuation { held = $0 } }
    }

    func release() {
        held?.resume()
        held = nil
    }
}

// MARK: - CorpusBrowserFollowsTheLibraryWiringTests

/// The Mac Corpus Browser asks `AppState` what it draws, its page follows the answer, and the app's paths that take a
/// volume's file away say so (L132, #2230); and the page's Open Page N on history.state.gov is a link on the Mac
/// (L132, #2231).
///
/// Read from the source, since nothing on the Mac runs a unit test and a view's `onChange` cannot be run from one. The
/// check copy walked the window before and after.
///
/// Version history:
///   1.0 — L132 (#2230, #2231): initial implementation
///   1.1 — L162: the page's presence is read in `CorpusVolumePresence(of:in:)`, which this target runs; and an open
///          chapter reads itself again after an update (the owner's answer 732); and the page and chapter of a removed
///          volume from the reader's own file say so (the owner's answer 738); and an open chapter whose volume has
///          gone offers its download
///   1.2 — L162: the Cross-Reference Graph window's list of volumes asks `AppState` too (the owner's answer 752)
///   1.3 — L173 (the owner's answer 747): the page of a document in a volume the catalogue doesn't list says so, and so
///          does the Mac's alert for a cross-reference into one
///   1.4 — row L172 (the owner's answer 857): the page asks the rule what a pass that ends is to it
struct CorpusBrowserFollowsTheLibraryWiringTests {

    /// The app's source folder.
    private static let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("FRUSExplorer")

    /// The text of the app's file at `relative`.
    private static func source(_ relative: String) throws -> String {
        try String(contentsOf: app.appendingPathComponent(relative), encoding: .utf8)
    }

    @Test("The window's lists, rows and page ask AppState; only its two loaders ask the disk or the index")
    func theWindowAsksAppState() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        let code = String(decoding: CodingStandardsAuditTests.LexedSource(window).masked, as: UTF8.self)
        // `determinePhase()` opens the page and `loadDocuments()` a section's list: each runs once, as an action,
        // and is not drawn from.
        let loaders = try ["private func determinePhase() async {", "private func loadDocuments() async {"].map {
            let start = try #require(code.range(of: $0), "\($0) is gone")
            let end = try #require(code.range(of: "\n    }\n", range: start.upperBound..<code.endIndex))
            return start.lowerBound..<end.upperBound
        }
        var throughAppState = 0
        var elsewhere: [String] = []
        for call in code.matches(of: /(\w+)\??\.(isVolumeDownloaded|isVolumeIndexed)\(/) {
            if call.output.1 == "appState" {
                throughAppState += 1
            } else if !loaders.contains(where: { $0.contains(call.range.lowerBound) }) {
                elsewhere.append(String(call.output.0))
            }
        }
        #expect(elsewhere.isEmpty, """
            the window asks \(elsewhere) for what it draws: no view hears the disk or the index change, so a volume \
            downloaded, indexed or removed in another window is drawn as it was (#2230). Ask \
            appState.isVolumeDownloaded(_:) and appState.isVolumeIndexed(_:)
            """)
        // The sidebar's filter and count, the catalogue's two, a row's two, its VoiceOver value's two and an open
        // chapter's two. The page's are read in `CorpusVolumePresence(of:in:)` (L162).
        #expect(throughAppState >= 10, "the scan found \(throughAppState) asks through AppState: it reads nothing")
        #expect(window.contains("CorpusVolumePresence(of: volume.volumeId, in: appState)"))
    }

    @Test("The graph window's list of volumes asks AppState, so a volume indexed or removed joins or leaves it")
    func theGraphWindowsListAsksAppState() throws {
        let window = try Self.source("CrossReference/CrossReferenceGraphWindowView.swift")
        let code = String(decoding: CodingStandardsAuditTests.LexedSource(window).masked, as: UTF8.self)
        #expect(code.contains("allEntries.filter { appState.isVolumeIndexed($0.volumeId) }"),
                "the list is drawn from something no view hears change")
        let itself = code.matches(of: /(\w+)\??\.isVolumeIndexed\(/).filter { $0.output.1 != "appState" }
        #expect(itself.isEmpty, "the window asks the index itself, once, for the list it draws")
    }

    @Test("When a pass ends the page asks the rule what that is to it, and says whether its card is up (row L172)")
    func thePageAsksWhatAPassIsToIt() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        #expect(window.contains("""
                            switch CorpusVolumePageFollow.afterAPass(over: appState.completedIndexingMetadata?.volumeId,
                                                                     onPageOf: volume.volumeId, withCardUp: summary != nil) {
                            case .showCard: summary = appState.completedIndexingMetadata
                            case .loadContents: Task { await loadStructure() }
                            case .nothing: break
            """), "the page decides by itself again what another volume's pass is to its card")
        #expect(window.contains("            if let summary {\n                summaryCardView(summary)\n"),
                "the card is drawn from the app's one volume of figures, which the next volume's replace")
    }

    @Test("The volume page follows its volume's presence, and draws a download another window started")
    func thePageFollows() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        #expect(window.contains(".onChange(of: presence) { old, new in"), "the page no longer hears its volume")
        #expect(window.contains("let step = CorpusVolumePageFollow.follow(from: old, to: new, in: pagePhase)"))
        #expect(!window.contains(".onChange(of: appState.downloadQueue)"),
                "the queue observer that heard only the page's own download is back")
        #expect(window.contains("""
                        if appState.downloadQueue.contains(volume.volumeId) {
                            CorpusVolumeDownloadingView()
                        } else if appState.manifestStore.downloadableEntry(forVolumeId: volume.volumeId) == nil {
            """), "the prompt no longer draws a download another window started")
        // The page's own request, and an open chapter's once its volume has gone.
        #expect(window.components(separatedBy: "dm.enqueueDownload(volume)").count == 3, """
            a download button asks for the download by itself again, and waits on Downloading… when none is coming
            """)
        let ask = try #require(window.range(of: "private func requestDownload() {"))
        let request = window[ask.upperBound...].prefix(900)
        #expect(request.contains("let outcome = await dm.enqueueDownload(volume)"))
        #expect(request.contains("if CorpusVolumePageFollow.reopensAfter(outcome) {"),
                "Download Volume waits on Downloading… for good when the file is already here")
        #expect(request.contains("appState.volumeFilesDidChange()"),
                "a file the page finds already here leaves the window's counts and marks behind it")
        // The banner over the contents follows the index in every phase, so Continue after the page's own download
        // no longer leads to the contents under Not Indexed Yet.
        let move = try #require(window.range(of: "private func follow(from old: CorpusVolumePresence, to new: CorpusVolumePresence) {"))
        let body = window[move.upperBound...].prefix(900)
        let record = try #require(body.range(of: "isVolumeIndexed = new.isIndexed"),
                                  "the page no longer records the index's state as it follows its volume")
        let step = try #require(body.range(of: "switch step {"))
        #expect(record.upperBound <= step.lowerBound, "the index's state is recorded only for some of the page's steps")
    }

    @Test("An open chapter reads its section and its documents again when a pass over its volume ends (answer 732)")
    func theChapterFollowsAnUpdate() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        let start = try #require(window.range(of: "private struct CorpusSectionDocumentView: View {"))
        let chapter = window[start.upperBound...]
        let key = ".task(id: LoadKey(finishedPasses: appState.finishedIndexingPasses[volumeId, default: 0], isGone: isGone)) {"
        let load = try #require(chapter.range(of: key),
                                "an open chapter lists the documents of the file before an update until it is opened again")
        #expect(chapter[load.upperBound...].prefix(60).contains("await findSection()"),
                "an open chapter picks an update's documents by the section as it was before it")
        #expect(chapter.contains("let found = structure.section(withId: opened.sectionId),"))
        #expect(chapter.contains("private var section: VolumeSection { current ?? opened }"))
        // The section's read and its documents' read, each of which can end after the one that replaced it.
        #expect(chapter.matches(of: /!Task\.isCancelled else \{ return \}/).count == 2,
                "a read that began before an update can put the old documents back over the new")
    }

    @Test("An open chapter whose volume has gone offers the download its volume's page offers, and follows it")
    func theChapterFollowsARemoval() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        let start = try #require(window.range(of: "private struct CorpusSectionDocumentView: View {"))
        let chapter = window[start.upperBound...]
        // Before the app's services have started, no volume is known to have gone.
        #expect(chapter.contains("""
                private var isGone: Bool {
                    appState.downloadManager != nil
                        && !appState.isVolumeDownloaded(volumeId) && !appState.isVolumeIndexed(volumeId)
                }
            """))
        #expect(chapter.contains("""
                        if isGone {
                            goneContent
                        } else {
                            sectionContent
                        }
            """), "an open chapter lists the documents of a volume that has gone")
        // The page's own views, so that a chapter and its volume's page, one step up, say the same.
        #expect(chapter.contains("""
                    if let volume = appState.manifestStore.downloadableEntry(forVolumeId: volumeId) {
                        if downloadRequested || appState.downloadQueue.contains(volumeId) {
                            CorpusVolumeDownloadingView()
                        } else {
                            CorpusVolumeNotDownloadedView(volume: volume) { requestDownload(of: volume) }
                        }
                    } else {
                        CorpusVolumeRemovedView()
                    }
            """))
        let ask = try #require(chapter.range(of: "private func requestDownload(of volume: VolumeManifestEntry) {"))
        let askEnd = try #require(chapter.range(of: "\n    }\n", range: ask.upperBound..<chapter.endIndex))
        let request = chapter[ask.upperBound..<askEnd.lowerBound]
        #expect(request.contains("let outcome = await dm.enqueueDownload(volume)"))
        #expect(request.contains("if outcome == .alreadyDownloaded { appState.volumeFilesDidChange() }"),
                "a file the chapter finds already here leaves the window's counts and marks behind it")
        #expect(request.contains("if CorpusVolumePageFollow.reopensAfter(outcome) { downloadRequested = false }"),
                "Download Volume waits on Downloading… for good when no download is coming")
        // Each way the download can end takes the chapter off "Downloading…".
        #expect(chapter.contains("""
                    .onChange(of: CorpusVolumePresence(of: volumeId, in: appState)) { old, new in
                        guard downloadRequested else { return }
                        if CorpusVolumePageFollow.follow(from: old, to: new, in: .downloading) != .nothing { downloadRequested = false }
                    }
            """), "a download cancelled in another window leaves an open chapter on Downloading… for good")
        let failed = try #require(chapter.range(of: ".onChange(of: appState.downloadFailures[volumeId]) { previous, failure in"),
                                  "an open chapter no longer hears its volume's download fail")
        let handler = chapter[failed.upperBound...].prefix(400)
        #expect(handler.contains("downloadRequested = false"),
                "a download that failed leaves an open chapter on Downloading… for good")
        #expect(handler.contains("AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()"),
                "VoiceOver isn't told that the download failed")
    }

    @Test("A failed download's line asks the window for no height, so it can't push an open chapter up under the toolbar")
    func theOfferAsksForNoHeight() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        let view = try #require(window.range(of: "private struct CorpusVolumeNotDownloadedView: View {"))
        let end = try #require(window.range(of: "\n}\n", range: view.upperBound..<window.endIndex))
        let offer = window[view.upperBound..<end.lowerBound]
        let notice = try #require(offer.range(of: "DownloadFailureNotice(failure: failure)"))
        // The last frame of the view, around all it draws.
        let frame = try #require(offer.range(of: ".frame(", options: .backwards))
        #expect(notice.upperBound <= frame.lowerBound)
        #expect(offer[frame.lowerBound...].hasPrefix(".frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)"), """
            the window's least height is the failed download's line wrapped at no width, taller than most windows, and \
            the title of an open chapter is drawn up under the toolbar
            """)
    }

    @Test("The page and the chapter of a removed volume from the reader's own file say so, with no button (answer 738)")
    func aRemovedOwnFileIsNamed() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        // The page, which the catalogue lets go of as the volume is removed.
        #expect(window.contains("""
                                    case .volume(let volumeId):
                                        CorpusVolumePage(volumeId: volumeId,
                                                         listed: allEntries.first(where: { $0.volumeId == volumeId }),
                                                         path: $detailPath,
                                                         onChooseTag: narrow(to:by:))
            """), "the page of a volume the catalogue has let go is drawn from the catalogue, and goes blank")
        #expect(window.contains("listed ?? last.flatMap { $0.volumeId == volumeId ? $0 : nil }"))
        #expect(window.contains("""
                    .onChange(of: listed, initial: true) { _, entry in
                        if let entry { last = entry }
                    }
            """), "the page keeps no entry to draw once the catalogue has let its volume go")
        #expect(window.contains("""
                        } else if appState.manifestStore.downloadableEntry(forVolumeId: volume.volumeId) == nil {
                            // L162 (the owner's answer 738): the reader's own file, which the app can't download.
                            CorpusVolumeRemovedView()
                        } else {
                            CorpusVolumeNotDownloadedView(volume: volume, requestDownload: requestDownload)
                        }
            """), "the page offers a download that can't start")
        // The chapter says it too, by `goneContent`, which `theChapterFollowsARemoval()` reads.
        // The words, and nothing to press.
        let view = try #require(window.range(of: "private struct CorpusVolumeRemovedView: View {"))
        let end = try #require(window.range(of: "\n}\n", range: view.upperBound..<window.endIndex))
        let words = window[view.upperBound..<end.lowerBound]
        #expect(words.contains("Text(VolumeRemovedCopy.title)") && words.contains("Text(VolumeRemovedCopy.detail)"))
        #expect(!words.contains("Button"))
    }

    @Test("A document of a volume the catalogue doesn't list says the app can't download it, with no button (answer 747)")
    func aDocumentOfAnUnlistedVolumeSaysSo() throws {
        // Each page keeps its title, and what it says and offers of a volume the catalogue lists.
        let onPhone = try Self.source("DocumentView/DocumentView.swift").replacing(/\s+/, with: " ")
        #expect(onPhone.contains("""
            Text(appState.manifestStore.downloadableEntry(forVolumeId: entry.volumeId) == nil \
            ? ReaderCopy.volumeNotListedDetail \
            : ReaderCopy.volumeMissingDetail(volume: ReaderCopy.volumeName(
            """), "an iPhone or iPad sends the reader to Browse for a volume that Browse doesn't list")
        let onMac = try Self.source("App/MacDocumentView.swift").replacing(/\s+/, with: " ")
        #expect(onMac.contains("let download = appState.manifestStore.downloadableEntry(forVolumeId: entry.volumeId)"))
        #expect(onMac.contains("""
            Text(download == nil ? ReaderCopy.volumeNotListedDetail \
            : String(localized: "document.notDownloaded.detail",
            """))
        #expect(onMac.contains("""
            if let download { ReaderVolumeDownload( volumeId: entry.volumeId, title: String(localized: "document.notDownloaded.download",
            """), "the Mac offers a download that can't start")
    }

    /// The iPhone's and iPad's alert is read as it is presented (`UnlistedCrossReferenceTests`).
    @Test("The Mac's alert for a cross-reference into an unlisted volume names the volume, and has OK alone")
    func theMacsAlertForAnUnlistedVolume() throws {
        let page = try Self.source("App/MacDocumentView.swift").replacing(/\s+/, with: " ")
        let start = try #require(page.range(of: "presenting: crossRefDownloadVolumeId ) { volumeId in"))
        // It's the last thing in its view, since a highlight's question became a card of its own (L207).
        let end = try #require(page.range(of: "// MARK: - WebKit document view", range: start.upperBound..<page.endIndex))
        let alert = page[start.upperBound..<end.lowerBound]
        #expect(alert.contains("""
            if let download = appState.manifestStore.downloadableEntry(forVolumeId: volumeId) { \
            Button(String(localized: "document.crossref.download.confirm",
            """), "the Mac's alert offers a download that can't start")
        #expect(alert.contains("""
            } else { Button(String(localized: "common.ok", defaultValue: "OK")) { crossRefDownloadVolumeId = nil } }
            """), "an alert with nothing to download has something to cancel")
        #expect(alert.contains("""
            if appState.manifestStore.downloadableEntry(forVolumeId: volumeId) == nil { \
            Text(ReaderCopy.crossReferenceNotListedMessage(volume: name)) } else {
            """))
        #expect(alert.contains("let name = ReaderCopy.volumeName(volumeId, entry: "))
    }

    @Test("A removal and a reset say that a volume's file has gone")
    func theRemovalsSaySo() throws {
        let boot = try Self.source("App/FRUSExplorerApp.swift")
        // Made without a pipeline since L173's part 12, which asks for it as a volume is removed.
        let start = try #require(boot.range(of: "onVolumeDeleted: {"))
        let end = try #require(boot.range(of: "preferences: downloadPreferences", range: start.upperBound..<boot.endIndex))
        let removal = boot[start.upperBound..<end.lowerBound]
        #expect(removal.contains("appState.volumeFilesDidChange()"),
                "a volume removed in Settings is drawn as downloaded in the Corpus Browser again")
        let matchFile = try #require(removal.range(of: "await appState.semanticShardStore?.removeShard(for: volumeId)"))
        #expect(removal[matchFile.upperBound...].contains("await appState.semanticShardsDidChange()"),
                "Volumes & Storage counts a removed volume's match file until the page is opened again")
        let reset = try Self.source("Settings/ResetService.swift")
        #expect(reset.contains("appState.volumeFilesDidChange()") && reset.contains("appState.semanticShardsDidChange()"),
                "Reset Local Data deletes every file without saying so")
    }

    @Test("Open Page N on history.state.gov is a link on the Mac, and borderless on iPhone and iPad (#2231)")
    func thePrintedPageIsALinkOnTheMac() throws {
        let page = try Self.source("Browser/VolumeView.swift")
        let start = try #require(page.range(of: "struct FollowedPrintedPageButton: View {"))
        let button = String(page[start.upperBound...].prefix(2_500))
        let mac = try #require(button.range(of: "#if os(macOS)"), "the button draws one style everywhere again")
        let link = try #require(button.range(of: ".buttonStyle(.link)"), "the Mac draws the button gray again")
        let other = try #require(button.range(of: "#else"))
        let borderless = try #require(button.range(of: ".buttonStyle(.borderless)"),
                                      "a tap in an iPhone list row may answer Download Volume too")
        let end = try #require(button.range(of: "#endif"))
        #expect(mac.upperBound <= link.lowerBound && link.upperBound <= other.lowerBound
                && other.upperBound <= borderless.lowerBound && borderless.upperBound <= end.lowerBound)
    }
}

// MARK: - LongListsInBrowseTests

/// A working corpus's page and a cluster's list documents by the thousand. Each builds the rows that are on the screen, and
/// not one for each document (R14, the owner's answer 882).
///
/// Where a row is itself a choice between views, by an `if` or a `switch`, the `List` builds every row to learn how many
/// views each is, each time the page is drawn. A corpus of 15,000 documents had 75,000 rows built as it opened, and the
/// owner's iPad answered no touch for two seconds. These tests count the rows and time nothing, since a time changes with
/// what else the Mac is doing.
///
/// Version history:
///   1.0 — R14: initial implementation
@Suite("A page that lists documents by the thousand builds the rows on the screen (answer 882)", .serialized)
@MainActor
struct LongListsInBrowseTests {

    /// The rows built by the time `page` is still: its list is drawn, and half a second goes by with no row built, as when
    /// its titles, dates and counts have arrived. `documents` is how many the list must hold, so that a page that lists
    /// fewer can't pass.
    private static func rowsBuilt(by page: HostedPage, listing documents: Int) async throws -> Int {
        try #require(await eventually(timeout: .seconds(60)) { page.list?.visibleCells.isEmpty == false && CorporaAxis.rowsBuilt > 0 },
                     "the page drew no list of documents")
        var built = 0
        while built != CorporaAxis.rowsBuilt {
            built = CorporaAxis.rowsBuilt
            try await Task.sleep(for: .milliseconds(500))
        }
        let list = try #require(page.list, "the page's list has gone")
        let listed = (0..<list.numberOfSections).reduce(0) { $0 + list.numberOfItems(inSection: $1) }
        try #require(listed >= documents, "precondition: the list holds \(listed) rows, and the page lists \(documents) documents")
        return built
    }

    @Test("A working corpus as long as one can be opens without building a row for each document")
    func aLongCorpus() async throws {
        // As many volumes as *treaty*'s best 15,000 documents are in.
        let volumes = (1...483).map { "frus-long-corpus-\($0)" }
        let keys = (0..<SearchViewModel.searchHardLimit).map { "\(volumes[$0 % volumes.count])/d\($0)" }
        let appState = AppState()
        appState.indexedVolumeIds = Set(volumes)
        let corpus = WorkingCorpus(name: "A long corpus", documentKeys: keys, sourceDescription: "",
                                   indexedVolumeCountAtCapture: volumes.count, wasTruncatedAtCapture: false)
        CorporaAxis.rowsBuilt = 0
        let page = try HostedPage(CorpusDocumentsView(corpusId: corpus.id) { _ in }, in: appState)
        page.container.mainContext.insert(corpus)
        try page.container.mainContext.save()
        let built = try await Self.rowsBuilt(by: page, listing: keys.count)
        #expect(built < keys.count, "a page of \(keys.count) documents built \(built) rows to show \(page.list?.visibleCells.count ?? 0)")
        #expect(await page.close(), "the page stayed in memory after its window closed")
    }

    @Test("A cluster's first 500 documents are listed without building a row for each")
    func aLongCluster() async throws {
        await BundledSemanticMap.prepare()
        let largest = try #require(BundledSemanticMap.index?.clusters.max { $0.documentCount < $1.documentCount },
                                   "precondition: the app's own map is loaded")
        CorporaAxis.rowsBuilt = 0
        let page = try HostedPage(ClusterDocumentsView(clusterId: largest.id, label: "The largest cluster",
                                                       onOpenDocument: { _ in }, onSeeMap: nil), in: AppState())
        let built = try await Self.rowsBuilt(by: page, listing: 500)
        #expect(built < 500, "a page of 500 documents built \(built) rows to show \(page.list?.visibleCells.count ?? 0)")
        #expect(await page.close(), "the page stayed in memory after its window closed")
    }

    /// iOS presses every button that has no style in a row that is touched (L174), and a row here holds *Download* or *Index*
    /// where its volume isn't indexed. The touch is played through the list's own delegate, as in `RowTouchTests`.
    @Test("A touch on a row whose volume isn't here presses neither Download nor Index, and opens nothing")
    func aTouchPressesNoButton() async throws {
        let toDownload = "frus1961-63v06", toIndex = "frus1961-63v05"
        try await WiredLibrary.with(documents: 1, transfer: WiredLibrary.held) { library in
            try WiredLibrary.file(documents: 1).write(to: library.manager.volumeURL(for: toIndex), atomically: true, encoding: .utf8)
            library.appState.volumeFilesDidChange()
            try #require(library.appState.manifestStore.entry(forVolumeId: toDownload)?.downloadUrl != nil,
                         "precondition: the app's catalog can download \(toDownload)")
            var opened: [String] = []
            let keys = [toDownload, toIndex, WiredLibrary.volumeId].map { "\($0)/d1" }
            let corpus = WorkingCorpus(name: "Three volumes", documentKeys: keys, sourceDescription: "",
                                       indexedVolumeCountAtCapture: 1, wasTruncatedAtCapture: false)
            CorporaAxis.rowsBuilt = 0
            let page = try HostedPage(CorpusDocumentsView(corpusId: corpus.id) { opened.append($0.volumeId) }, in: library.appState)
            page.container.mainContext.insert(corpus)
            try page.container.mainContext.save()
            _ = try await Self.rowsBuilt(by: page, listing: keys.count)
            let list = try #require(page.list)
            for section in 0..<list.numberOfSections {
                for item in 0..<list.numberOfItems(inSection: section) {
                    let row = IndexPath(item: item, section: section)
                    if list.delegate?.collectionView?(list, shouldSelectItemAt: row) ?? true {
                        list.selectItem(at: row, animated: false, scrollPosition: [])
                        list.delegate?.collectionView?(list, didSelectItemAt: row)
                    }
                    list.delegate?.collectionView?(list, performPrimaryActionForItemAt: row)
                }
            }
            try await Task.sleep(for: .milliseconds(200))
            #expect(library.appState.downloadQueue.isEmpty, "a touch on a row began \(library.appState.downloadQueue)")
            #expect(library.appState.indexWorkInFlight.count == 0, "a touch on a row began to index a volume")
            #expect(opened.isEmpty, "a touch beside a row's button opened \(opened)")
            #expect(await page.close(), "the page stayed in memory after its window closed")
        }
    }
}

// MARK: - BrowseSaysWhatItListsTests

/// Two lists in Browse that said nothing of what narrowed them (L186): All Volumes over a search that finds nothing (#2355),
/// and a list the downloaded-only filter narrows (#2421), which outlasts a relaunch.
///
/// The words are read on a device (`BrowseFilterWordsTests`). These count the rows each page draws.
///
/// Version history:
///   1.0 — L186: initial implementation
@Suite("Browse says what narrows a list, and that a search found nothing (#2355, #2421)")
@MainActor
struct BrowseSaysWhatItListsTests {

    /// How many rows `page`'s list holds once it has drawn them, headings with them.
    private static func rows(of page: HostedPage) async -> Int {
        _ = await eventually { page.rowCount > 0 }
        var last = -1
        while last != page.rowCount {
            last = page.rowCount
            try? await Task.sleep(for: .milliseconds(200))
        }
        return last
    }

    private static func catalogue(_ search: String, in appState: AppState) async throws -> Int {
        let entries = Array(appState.manifestStore.bundledEntries.prefix(3))
        let page = try HostedPage(VolumeCatalogueView(
            entries: entries, documentCount: { _ in nil },
            status: { _ in VolumeCatalogueStatus(isDownloaded: false, isIndexed: false, isDownloading: false) },
            onSelect: { _ in }, search: .constant(search)), in: appState)
        let count = await rows(of: page)
        #expect(await page.close(), "the page stayed in memory after its window closed")
        return count
    }

    @Test("All Volumes, and a scope's Add Volumes, say that a search found no volume")
    func aSearchThatFindsNothing() async throws {
        let appState = AppState()
        let first = try #require(appState.manifestStore.bundledEntries.first)
        // The controls over the list are there whatever is found, so they are what a blank list is left with.
        let one = try await Self.catalogue(first.volumeId, in: appState)
        let none = try await Self.catalogue("no volume is called this", in: appState)
        #expect(none == one, "the list is blank under its controls: \(none) rows, where one volume found makes \(one)")
        #expect(try await Self.catalogue("   ", in: appState) > one, "spaces are no search")
    }

    @Test("The subseries list and a subseries's own say that they hold downloaded volumes only")
    func aListNarrowedToDownloads() async throws {
        try await WiredLibrary.with(documents: 1, transfer: WiredLibrary.held) { library in
            let vm = BrowserViewModel(appState: library.appState)
            @MainActor func directory() async throws -> Int {
                let page = try HostedPage(SubseriesDirectoryView(vm: vm), in: library.appState)
                let count = await Self.rows(of: page)
                #expect(await page.close())
                return count
            }
            let group = try #require(vm.allSubseriesGroups.first { $0.volumes.contains { $0.volumeId == WiredLibrary.volumeId } })
            @MainActor func volumes() async throws -> Int {
                let page = try HostedPage(SubseriesView(vm: vm, group: group), in: library.appState)
                let count = await Self.rows(of: page)
                #expect(await page.close())
                return count
            }
            let every = (groups: vm.allSubseriesGroups.count, directory: try await directory(), page: try await volumes())
            #expect(every.directory == every.groups, "precondition: with the filter off, a row for each subseries and nothing over them")
            vm.filterDownloadedOnly = true
            #expect(try await directory() == 2, "the one subseries with a downloaded volume, and the line over it")
            #expect(try await volumes() == every.page - (group.volumes.count - 1) + 1,
                    "the one downloaded volume, and the line over the page")

            // With nothing downloaded the page's own words say why it's empty, and the line isn't there to say it twice.
            try FileManager.default.removeItem(at: library.manager.volumeURL(for: WiredLibrary.volumeId))
            library.appState.volumeFilesDidChange()
            #expect(try await directory() == 0)
        }
    }

    @Test("The filter's button has a filter's picture on every device, and not a download's")
    func theFiltersPicture() {
        for isOn in [false, true] { #expect(!DownloadedFilter.symbol(isOn: isOn).contains("arrow.down")) }
        #expect(DownloadedFilter.symbol(isOn: true) == DownloadedFilter.symbol(isOn: false) + ".fill")
        #expect(DownloadedFilter.subseriesLine == "This list shows only subseries with downloaded volumes.")
        #expect(DownloadedFilter.volumesLine == "This list shows downloaded volumes only.")
        #expect(EmptySubseriesReason.noneDownloaded.sentence.hasPrefix(DownloadedFilter.volumesLine.dropLast()),
                "the same list says it in the same words where the filter leaves it empty")
    }
}
