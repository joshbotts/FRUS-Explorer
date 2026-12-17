// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Observation
import SwiftData
import Testing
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
struct CorpusVolumePageFollowTests {

    /// A presence, written short.
    private static func at(queued: Bool = false, downloaded: Bool = false, indexed: Bool = false,
                           interrupted: Bool = false) -> CorpusVolumePresence {
        CorpusVolumePresence(isQueued: queued, isDownloaded: downloaded, isIndexed: indexed,
                             isInterrupted: interrupted)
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

    @Test("The page's own download waits for its indexing when it lands, and stays while it waits to retry")
    func theOwnDownloadLands() {
        let waiting = Self.at(queued: true)
        #expect(CorpusVolumePageFollow.follow(from: Self.at(), to: waiting, in: .downloading) == .nothing)
        let landing = Self.at(queued: true, downloaded: true)
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: landing, in: .downloading) == .nothing)
        #expect(CorpusVolumePageFollow.follow(from: landing, to: Self.at(downloaded: true), in: .downloading)
                == .awaitIndexing)
        #expect(CorpusVolumePageFollow.follow(from: waiting, to: Self.at(downloaded: true, indexed: true),
                                              in: .downloading) == .reopen)
        // A failed attempt leaves the queue while it waits to retry. A failure with its retries spent is
        // the page's `downloadFailures` observer's to show.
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

    @Test("An update downloaded over the file leaves the contents the page read")
    func anUpdateInPlaceKeepsTheContents() {
        let shown = Self.at(downloaded: true, indexed: true)
        let updating = Self.at(queued: true, downloaded: true, indexed: true)
        #expect(CorpusVolumePageFollow.follow(from: shown, to: updating, in: .ready) == .nothing)
        #expect(CorpusVolumePageFollow.follow(from: updating, to: shown, in: .ready) == .nothing)
    }

    @Test("Download Volume opens the volume when no download is coming")
    func aDownloadThatIsNotComingReopens() {
        #expect(CorpusVolumePageFollow.reopensAfter(.alreadyDownloaded),
                "a file put back from another window left the page on Downloading… for good")
        #expect(CorpusVolumePageFollow.reopensAfter(.noCatalogueURL))
        #expect(!CorpusVolumePageFollow.reopensAfter(.queued))
        #expect(!CorpusVolumePageFollow.reopensAfter(.alreadyQueued))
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

/// A view that asks `AppState` whether a volume is downloaded, or indexed, is drawn again when the answer may have
/// changed, whichever window changed it (L132, #2230).
///
/// Until L132 the Mac's Corpus Browser asked the download manager and the index directly, which no view hears, so a
/// volume removed in Settings went on reading as downloaded, and one put back and indexed there as not downloaded.
///
/// Version history:
///   1.0 — L132 (#2230): initial implementation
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
                                           outcome: .failed(DownloadFailure(urlErrorCode: .timedOut, description: "")))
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
        // The sidebar's filter and count, the catalogue's two, a row's two and its VoiceOver value's two, and the page's.
        #expect(throughAppState >= 10, "the scan found \(throughAppState) asks through AppState: it reads nothing")
    }

    @Test("The volume page follows its volume's presence, and draws a download another window started")
    func thePageFollows() throws {
        let window = try Self.source("App/MacCorpusBrowserWindow.swift")
        #expect(window.contains(".onChange(of: presence) { old, new in"), "the page no longer hears its volume")
        #expect(window.contains("let step = CorpusVolumePageFollow.follow(from: old, to: new, in: pagePhase)"))
        #expect(!window.contains(".onChange(of: appState.downloadQueue)"),
                "the queue observer that heard only the page's own download is back")
        #expect(window.contains(
            "if appState.downloadQueue.contains(volume.volumeId) { downloadingView } else { notDownloadedView }"),
                "the prompt no longer draws a download another window started")
        #expect(window.components(separatedBy: "dm.enqueueDownload(volume)").count == 2, """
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

    @Test("A removal and a reset say that a volume's file has gone")
    func theRemovalsSaySo() throws {
        let boot = try Self.source("App/FRUSExplorerApp.swift")
        let start = try #require(boot.range(of: "onVolumeDeleted: indexPipeline.map { pipeline in"))
        let end = try #require(boot.range(of: "preferences: downloadPreferences", range: start.upperBound..<boot.endIndex))
        #expect(boot[start.upperBound..<end.lowerBound].contains("appState.volumeFilesDidChange()"),
                "a volume removed in Settings is drawn as downloaded in the Corpus Browser again")
        let reset = try Self.source("Settings/ResetService.swift")
        #expect(reset.contains("appState.volumeFilesDidChange()"),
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
