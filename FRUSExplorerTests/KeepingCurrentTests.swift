// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Accessibility
import Testing
import Foundation
@testable import FRUSExplorer

// MARK: - Fixtures

/// A folder of the test's own, removed when the body returns. It runs on the caller's actor, so a
/// main-actor suite's closure is not sent anywhere (as `FigureTestImages.withLibrary` does).
private func withScratchVolumes(isolation: isolated (any Actor)? = #isolation,
                                _ body: (URL) async throws -> Void) async throws {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("KeepingCurrent-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    try await body(dir)
}

/// A defaults suite of the test's own, so no test reads another's hash cache or side-load record.
private func scratchDefaults() -> UserDefaults {
    UserDefaults(suiteName: "frus.test.keepingCurrent.\(UUID().uuidString)")!
}

/// A catalogue entry for `volumeId`.
private func catalogueEntry(_ volumeId: String, provenance: VolumeOrigin = .publishedCatalogue) -> VolumeManifestEntry {
    var entry = VolumeManifestEntry(
        volumeId: volumeId,
        filename: "\(volumeId).xml",
        subseries: "1900",
        title: "Papers Relating to the Foreign Relations of the United States, \(volumeId)",
        dateRange: DateRange(earliest: nil, latest: nil),
        publicationDate: nil,
        status: .published,
        editors: [],
        generalEditor: nil,
        sizeBytes: 100,
        tags: []
    )
    entry.provenance = provenance
    return entry
}

/// A transfer that answers `content` after `delay`, failing first with `URLError(.timedOut)` for
/// as many attempts as `failures` says, and counting every attempt.
private actor ScriptedTransfer {
    private(set) var attempts = 0
    /// When the first attempt failed, or `nil` while none has. The manager starts a retry's wait after this.
    private(set) var firstFailure: ContinuousClock.Instant?
    private let failures: Int
    private let content: String
    private let delay: Duration

    init(failures: Int = 0, content: String = "<new/>", delay: Duration = .milliseconds(10)) {
        self.failures = failures
        self.content = content
        self.delay = delay
    }

    private func nextAttempt() -> Int {
        attempts += 1
        return attempts
    }

    private func noteFailure() {
        if firstFailure == nil { firstFailure = .now }
    }

    nonisolated var task: DownloadManager.DownloadTask {
        { request in
            let attempt = await self.nextAttempt()
            try await Task.sleep(for: self.delay)
            if attempt <= self.failures {
                await self.noteFailure()
                throw URLError(.timedOut)
            }
            let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".xml")
            try self.content.write(to: file, atomically: true, encoding: .utf8)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!
            return (file, response)
        }
    }
}

/// What `onTransferFinished` reported, in order.
@MainActor
private final class TransferReports {
    private(set) var reports: [(volumeId: String, outcome: DownloadTransferOutcome)] = []
    func record(_ volumeId: String, _ outcome: DownloadTransferOutcome) { reports.append((volumeId, outcome)) }
}

/// Every queue a manager published, in order (row L210).
@MainActor
private final class PublishedQueues {
    var all: [[String]] = []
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

/// A manager whose reports reach `model` as the app's do, with retries a few milliseconds apart.
@MainActor
private func managerFeeding(_ model: KeepingCurrentModel, in dir: URL, transfer: @escaping DownloadManager.DownloadTask,
                            defaults: UserDefaults) -> DownloadManager {
    DownloadManager(
        volumesDirectory: dir,
        concurrencyLimit: 4,
        downloadTask: transfer,
        onStateChanged: { @MainActor state in model.downloadStateDidChange(state) },
        preferences: defaults,
        onTransferFinished: { @MainActor volumeId, outcome in model.transferDidFinish(volumeId, outcome: outcome) },
        retryBackoff: .milliseconds(10)
    )
}

// MARK: - The download manager's part (#1660)

/// What the download manager now says and does for Keeping Current (#1660, the owner's answers of
/// 2026-10-16): what it did with a request, how each transfer ended, an update's retries, a
/// cancel that keeps the old copy, hashes tied to their file, and the side-load record.
@Suite("Keeping Current: the download manager's outcomes, retries, hashes and side-load record (#1660)")
@MainActor
struct KeepingCurrentDownloadTests {

    @Test("A request says what was done with it: queued, already queued, already on disk, or no address")
    func enqueueSaysWhatItDid() async throws {
        try await withScratchVolumes { dir in
            // Suspended (never resumed), so a queued request stays pending.
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults())
            #expect(await dm.enqueueDownload(catalogueEntry("frus1900")) == .queued)
            #expect(await dm.enqueueDownload(catalogueEntry("frus1900"), force: true) == .alreadyQueued,
                    "a forced request for a volume already waiting was not reported as already queued")

            try "<old/>".write(to: dm.volumeURL(for: "frus1901"), atomically: true, encoding: .utf8)
            #expect(await dm.enqueueDownload(catalogueEntry("frus1901")) == .alreadyDownloaded)
            #expect(await dm.enqueueDownload(catalogueEntry("frus1901"), force: true) == .queued)

            #expect(await dm.enqueueDownload(catalogueEntry("frus1902", provenance: .sideloaded), force: true)
                    == .noCatalogueURL)
            #expect(await dm.currentState.pendingVolumeIds == ["frus1900", "frus1901"])
        }
    }

    /// Before #1660, `retryDownload` declined any volume on disk, and an update's old copy always
    /// is: the transfer was tried once, failed, and nothing said so.
    @Test("An update whose download fails is retried as a first download is, and its end is reported once")
    func anUpdateIsRetried() async throws {
        try await withScratchVolumes { dir in
            let reports = TransferReports()
            let transfer = ScriptedTransfer(failures: 2)
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: transfer.task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) },
                                     retryBackoff: .milliseconds(10))
            try "<old/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            await dm.resumeQueuedDownloads()
            #expect(await dm.enqueueDownload(catalogueEntry("frus1900"), force: true) == .queued)

            #expect(await eventually { reports.reports.count == 1 })
            #expect(reports.reports.first?.outcome == .succeeded)
            #expect(await transfer.attempts == 3, "the update was not tried again after its first two failures")
            #expect(try String(contentsOf: dm.volumeURL(for: "frus1900"), encoding: .utf8) == "<new/>")
            try await Task.sleep(for: .milliseconds(100))
            #expect(reports.reports.count == 1, "a transfer's end was reported more than once")
        }
    }

    @Test("An update whose download keeps failing is reported failed once its retries are spent, and the old copy stays")
    func aFailingUpdateIsReportedFailed() async throws {
        try await withScratchVolumes { dir in
            let reports = TransferReports()
            let transfer = ScriptedTransfer(failures: .max)
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: transfer.task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) },
                                     retryBackoff: .milliseconds(10))
            try "<old/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            await dm.resumeQueuedDownloads()
            await dm.enqueueDownload(catalogueEntry("frus1900"), force: true)

            #expect(await eventually { reports.reports.count == 1 })
            guard case .failed(let failure)? = reports.reports.first?.outcome else {
                Issue.record("expected a failure, got \(String(describing: reports.reports.first?.outcome))")
                return
            }
            #expect(failure.urlErrorCode == .timedOut)
            #expect(await transfer.attempts == 1 + DownloadManager.maxRetryCount)
            #expect(try String(contentsOf: dm.volumeURL(for: "frus1900"), encoding: .utf8) == "<old/>")
        }
    }

    /// Row L210, from row L205's walk. A failed attempt waits 5 seconds for the next, and the one after it 10. The queue let the
    /// volume go for that long, so every page in the app offered to download it, as though nothing were going on.
    ///
    /// Where the device has gone offline by the last failure nothing starts, and nothing said that the volume had left the
    /// queue: its page went on saying that it was downloading.
    @Test("A volume stays in the queue from its first attempt until its last has failed, and then leaves it", arguments: [false, true])
    func aVolumeWaitingForItsRetryIsQueued(goesOffline: Bool) async throws {
        try await withScratchVolumes { dir in
            let reports = TransferReports(), queues = PublishedQueues()
            let transfer = ScriptedTransfer(failures: .max, delay: .milliseconds(goesOffline ? 400 : 10))
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: transfer.task,
                                     onStateChanged: { @MainActor state in queues.all.append(state.allQueuedVolumeIds) },
                                     preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) },
                                     retryBackoff: .milliseconds(120))
            await dm.resumeQueuedDownloads()
            await dm.enqueueDownload(catalogueEntry("frus1900"))
            if goesOffline {
                let deadline = ContinuousClock.now.advanced(by: .seconds(60))
                while await transfer.attempts < 1 + DownloadManager.maxRetryCount, ContinuousClock.now < deadline {
                    try await Task.sleep(for: .milliseconds(5))
                }
                await dm.suspend()
            }
            #expect(await eventually(timeout: .seconds(30)) { reports.reports.count == 1 && queues.all.last == [] },
                    "it failed for good, and the queue still reads \(queues.all.last ?? [])")
            #expect(await transfer.attempts == 1 + DownloadManager.maxRetryCount)
            // From the volume's arrival to the last word on it.
            let since = queues.all.drop { $0.isEmpty }.dropLast()
            #expect(since.count >= 3, "a state for each attempt: \(queues.all)")
            #expect(since.allSatisfy { $0 == ["frus1900"] }, "the queue let the volume go between two attempts: \(queues.all)")
        }
    }

    @Test("Cancelling an update is reported, and keeps the old copy")
    func aCancelIsReported() async throws {
        try await withScratchVolumes { dir in
            let reports = TransferReports()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) })
            try "<old/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            await dm.enqueueDownload(catalogueEntry("frus1900"), force: true)
            await dm.cancelDownload(volumeId: "frus1900")
            // Cancelling what is not queued says nothing.
            await dm.cancelDownload(volumeId: "frus1901")

            #expect(await eventually { reports.reports.count == 1 })
            #expect(reports.reports.first?.volumeId == "frus1900")
            #expect(reports.reports.first?.outcome == .cancelled)
            #expect(try String(contentsOf: dm.volumeURL(for: "frus1900"), encoding: .utf8) == "<old/>")
        }
    }

    /// The owner's answer of 2026-10-16: a hash is kept with its file's size and modification
    /// date. The file is replaced here directly, as a path that never invalidated the cache did,
    /// and with the same size, so only the date tells the copies apart.
    @Test("A cached hash is taken again when its file is replaced by any path, and the unstamped cache is not trusted")
    func aHashFollowsItsFile() async throws {
        try await withScratchVolumes { dir in
            let defaults = scratchDefaults()
            defaults.set(["frus1900": "stale-hash-from-before-1660"], forKey: "frus.downloadedVolumeBlobSHA")
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: defaults)
            let url = dm.volumeURL(for: "frus1900")
            try "<a/>".write(to: url, atomically: true, encoding: .utf8)

            #expect(await dm.blobSHA(for: "frus1900") == DownloadManager.gitBlobSHA1(for: Data("<a/>".utf8)),
                    "the unstamped cache's entry was trusted")
            #expect(defaults.object(forKey: "frus.downloadedVolumeBlobSHA") == nil,
                    "the unstamped cache was left behind")
            // Asked again, the stamped entry answers.
            #expect(await dm.blobSHA(for: "frus1900") == DownloadManager.gitBlobSHA1(for: Data("<a/>".utf8)))

            try "<b/>".write(to: url, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(60)],
                                                  ofItemAtPath: url.path)
            #expect(await dm.blobSHA(for: "frus1900") == DownloadManager.gitBlobSHA1(for: Data("<b/>".utf8)),
                    "the replaced file was given the hash of the copy it replaced")
        }
    }

    @Test("A side-loaded volume is recorded until a download of it, or its removal, ends the record")
    func theSideloadRecord() async throws {
        try await withScratchVolumes { dir in
            let reports = TransferReports()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) })
            try "<mine/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            #expect(await dm.isSideloaded("frus1900") == false)
            await dm.markSideloaded("frus1900")
            #expect(await dm.isSideloaded("frus1900"))

            await dm.resumeQueuedDownloads()
            await dm.enqueueDownload(catalogueEntry("frus1900"), force: true)
            #expect(await eventually { reports.reports.count == 1 })
            #expect(await dm.isSideloaded("frus1900") == false, "the published copy is still marked as the reader's")

            await dm.markSideloaded("frus1900")
            try await dm.deleteVolume(volumeId: "frus1900")
            #expect(await dm.isSideloaded("frus1900") == false, "a removed volume is still marked side-loaded")
        }
    }

    #if DEBUG
    @Test("A transfer that finished in an earlier process is reported as succeeded and ends the side-load record")
    func anUntrackedFinishIsReported() async throws {
        try await withScratchVolumes { dir in
            let reports = TransferReports()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) })
            try "<new/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            await dm.markSideloaded("frus1900")
            await dm.replayFinishedTransferForUITest(volumeId: "frus1900")

            #expect(await eventually { reports.reports.count == 1 })
            #expect(reports.reports.first?.outcome == .succeeded)
            #expect(await dm.isSideloaded("frus1900") == false)
        }
    }
    #endif

    @Test("The check carries the side-load record onto the volume it lists")
    func theCheckCarriesTheSideloadRecord() async throws {
        try await withScratchVolumes { dir in
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults())
            for id in ["frus1900", "frus1901"] {
                try "<mine/>".write(to: dm.volumeURL(for: id), atomically: true, encoding: .utf8)
            }
            await dm.markSideloaded("frus1901")
            let live = LiveVolumeInfo(sha: "0000000000000000000000000000000000000000", sizeBytes: 7)
            let found = await VolumeUpdateChecker.updatableVolumes(
                known: [catalogueEntry("frus1900"), catalogueEntry("frus1901")],
                liveInfoByVolumeId: ["frus1900": live, "frus1901": live],
                downloadManager: dm)
            #expect(found.map(\.id) == ["frus1900", "frus1901"])
            #expect(found.map(\.isSideloaded) == [false, true])
        }
    }
}

// MARK: - The model (#1660)

/// Keeping Current's rows: where each listed volume's update stands, and what the section shows.
@Suite("Keeping Current: each listed volume's row and where its update stands (#1660)")
@MainActor
struct KeepingCurrentModelTests {

    private static func listed(_ ids: [String], sideloaded: Set<String> = []) -> [UpdatableVolume] {
        ids.map { UpdatableVolume(entry: catalogueEntry($0), isSideloaded: sideloaded.contains($0)) }
    }

    private static func status(_ model: KeepingCurrentModel, _ volumeId: String) -> KeepingCurrentModel.Status? {
        model.rows.first { $0.id == volumeId }?.status
    }

    @Test("A check lists what differs, offers Update, and lists a volume already in the queue as already downloading")
    func aCheckLists() {
        let model = KeepingCurrentModel()
        model.downloadStateDidChange(DownloadManagerState(activeVolumeIds: [], pendingVolumeIds: ["frus1901"]))
        model.listed(Self.listed(["frus1900", "frus1901"], sideloaded: ["frus1900"]))
        #expect(model.hasChecked)
        #expect(model.rows.map(\.status) == [.available, .alreadyDownloading])
        #expect(model.rows.map(\.isSideloaded) == [true, false])
        #expect(model.offersUpdateAll)
    }

    /// The owner's answer of 2026-10-16: the row stays and shows its update's progress. Before
    /// #1660 the hub removed it the moment Update was pressed.
    @Test("Update keeps the row, which follows its download and its re-index to Updated")
    func anUpdateIsFollowed() async throws {
        try await withScratchVolumes { dir in
            let model = KeepingCurrentModel()
            let dm = managerFeeding(model, in: dir, transfer: ScriptedTransfer(delay: .milliseconds(50)).task,
                                    defaults: scratchDefaults())
            try "<old/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            await dm.resumeQueuedDownloads()
            model.listed(Self.listed(["frus1900"]))

            await model.update("frus1900", downloads: dm)
            #expect(model.rows.count == 1, "the row was removed when Update was pressed")
            #expect(Self.status(model, "frus1900") != .available)
            #expect(model.offersUpdateAll == false, "Update All still offered a volume whose update is under way")

            #expect(await eventually { Self.status(model, "frus1900") == .indexing })
            #expect(try String(contentsOf: dm.volumeURL(for: "frus1900"), encoding: .utf8) == "<new/>")
            model.indexingDidFinish("frus1900", failure: nil)
            #expect(Self.status(model, "frus1900") == .updated)
        }
    }

    @Test("A row never moves backward, whatever order the reports arrive in")
    func reportsOutOfOrder() async throws {
        try await withScratchVolumes { dir in
            let model = KeepingCurrentModel()
            // Suspended, so the request stays queued until the reports below move it.
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults())
            try "<old/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            model.listed(Self.listed(["frus1900"]))
            await model.update("frus1900", downloads: dm)
            #expect(Self.status(model, "frus1900") == .queued)

            model.downloadStateDidChange(DownloadManagerState(activeVolumeIds: ["frus1900"], pendingVolumeIds: []))
            #expect(Self.status(model, "frus1900") == .downloading)
            model.transferDidFinish("frus1900", outcome: .succeeded)
            #expect(Self.status(model, "frus1900") == .indexing)
            // A late queue report, and a late answer to the request, change nothing now.
            model.downloadStateDidChange(DownloadManagerState(activeVolumeIds: ["frus1900"], pendingVolumeIds: []))
            model.enqueued("frus1900", outcome: .queued)
            #expect(Self.status(model, "frus1900") == .indexing)
            model.indexingDidFinish("frus1900", failure: nil)
            model.transferDidFinish("frus1900", outcome: .succeeded)
            #expect(Self.status(model, "frus1900") == .updated)

            // The re-index's end may arrive before the transfer's.
            let early = KeepingCurrentModel()
            early.listed(Self.listed(["frus1901"]))
            try "<old/>".write(to: dm.volumeURL(for: "frus1901"), atomically: true, encoding: .utf8)
            await early.update("frus1901", downloads: dm)
            early.indexingDidFinish("frus1901", failure: nil)
            early.transferDidFinish("frus1901", outcome: .succeeded)
            #expect(Self.status(early, "frus1901") == .updated)
        }
    }

    /// The owner's answer of 2026-10-16: a volume already downloading says so and follows that
    /// download. Before #1660 the decline was silent and the row vanished.
    @Test("Update on a volume already downloading says so, and follows that download")
    func alreadyDownloading() async throws {
        try await withScratchVolumes { dir in
            let model = KeepingCurrentModel()
            let dm = managerFeeding(model, in: dir, transfer: ScriptedTransfer().task, defaults: scratchDefaults())
            try "<old/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            model.listed(Self.listed(["frus1900"]))
            // Another path queues it first; the manager is suspended, so it waits.
            await dm.enqueueDownload(catalogueEntry("frus1900"), force: true)

            await model.update("frus1900", downloads: dm)
            #expect(Self.status(model, "frus1900") == .alreadyDownloading)

            await dm.resumeQueuedDownloads()
            #expect(await eventually { Self.status(model, "frus1900") == .indexing })
        }
    }

    @Test("A failed update offers Retry with its reason, and Update All takes only the rows that offer Update or Retry")
    func failuresAndUpdateAll() async throws {
        try await withScratchVolumes { dir in
            let model = KeepingCurrentModel()
            let ids = ["frus1900", "frus1901", "frus1902", "frus1903"]
            let setup = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                        onStateChanged: { _ in }, preferences: scratchDefaults())
            for id in ids { try "<old/>".write(to: setup.volumeURL(for: id), atomically: true, encoding: .utf8) }
            model.listed(Self.listed(ids))
            for id in ids.dropFirst() { await model.update(id, downloads: setup) }
            let timedOut = DownloadFailure(URLError(.timedOut))
            model.transferDidFinish("frus1901", outcome: .failed(timedOut))
            model.transferDidFinish("frus1903", outcome: .succeeded)
            model.indexingDidFinish("frus1903", failure: nil)
            #expect(model.rows.map(\.status) == [.available, .failed(.download(timedOut)), .queued, .updated])
            #expect(KeepingCurrentCopy.failure(.download(timedOut))
                    == "The download took too long, so the app stopped it. Try again on a steadier connection.")

            let fresh = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                        onStateChanged: { _ in }, preferences: scratchDefaults())
            await model.updateAll(downloads: fresh)
            #expect(await fresh.currentState.pendingVolumeIds == ["frus1900", "frus1901"],
                    "Update All asked for a row whose update was under way or done, or missed one")
            #expect(model.rows.map(\.status) == [.queued, .queued, .queued, .updated])
            #expect(model.offersUpdateAll == false)
        }
    }

    /// After an Update reads again as the count moves (L186), so it moves once the update's documents are in the index.
    @Test("An update is counted as ended once it's downloaded and indexed, and a failed one or an unlisted volume isn't (#2356)")
    func endedUpdatesAreCounted() async throws {
        try await withScratchVolumes { dir in
            let model = KeepingCurrentModel()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults())
            let ids = ["frus1900", "frus1901"]
            for id in ids { try "<old/>".write(to: dm.volumeURL(for: id), atomically: true, encoding: .utf8) }
            model.listed(Self.listed(ids))
            for id in ids {
                await model.update(id, downloads: dm)
                model.transferDidFinish(id, outcome: .succeeded)
            }
            #expect(model.rows.map(\.status) == [.indexing, .indexing])
            model.indexingDidFinish("frus1900", failure: .other)
            model.indexingDidFinish("frus1902", failure: nil)
            #expect(model.endedUpdates == 0, "nothing new is in the index yet")
            model.indexingDidFinish("frus1901", failure: nil)
            // A second report of the same end changes nothing.
            model.indexingDidFinish("frus1901", failure: nil)
            #expect(model.endedUpdates == 1)
        }
    }

    @Test("A cancelled update offers Update again, and a re-check keeps a row whose update is under way")
    func cancelAndRecheck() async throws {
        try await withScratchVolumes { dir in
            let model = KeepingCurrentModel()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults())
            for id in ["frus1900", "frus1901", "frus1902"] {
                try "<old/>".write(to: dm.volumeURL(for: id), atomically: true, encoding: .utf8)
            }
            model.listed(Self.listed(["frus1900", "frus1901", "frus1902"]))
            for id in ["frus1900", "frus1901", "frus1902"] { await model.update(id, downloads: dm) }
            model.transferDidFinish("frus1900", outcome: .cancelled)
            #expect(Self.status(model, "frus1900") == .available)

            // frus1901 is being indexed (its new file matches, so a check no longer finds it), and
            // frus1902 is updated (current, so not found either).
            model.transferDidFinish("frus1901", outcome: .succeeded)
            model.transferDidFinish("frus1902", outcome: .succeeded)
            model.indexingDidFinish("frus1902", failure: nil)
            model.listed(Self.listed(["frus1900", "frus1903"]))
            #expect(model.rows.map(\.id) == ["frus1900", "frus1903", "frus1901"])
            #expect(model.rows.map(\.status) == [.available, .available, .indexing])
        }
    }

    @Test("Why the published list could not be read is named: offline, GitHub's limit, an error status, or the system's reason")
    func listProblems() {
        let reset = Date(timeIntervalSince1970: 1_792_000_000)
        let url = URL(string: "https://api.github.com/repos/HistoryAtState/frus/contents/volumes")!
        let limited = LiveListingError(response: HTTPURLResponse(
            url: url, statusCode: 403, httpVersion: nil,
            headerFields: ["X-RateLimit-Remaining": "0", "X-RateLimit-Reset": "1792000000"])!)
        #expect(limited.isRateLimited)
        #expect(limited.retryAfter == reset)
        let forbidden = LiveListingError(response: HTTPURLResponse(
            url: url, statusCode: 403, httpVersion: nil, headerFields: ["X-RateLimit-Remaining": "12"])!)
        #expect(forbidden.isRateLimited == false)
        let now = Date(timeIntervalSince1970: 1_000)
        let secondary = LiveListingError(response: HTTPURLResponse(
            url: url, statusCode: 429, httpVersion: nil, headerFields: ["Retry-After": "60"])!, now: now)
        #expect(secondary.isRateLimited)
        #expect(secondary.retryAfter == now.addingTimeInterval(60))

        #expect(KeepingCurrentModel.problem(for: limited, isOnline: true) == .rateLimited(until: reset))
        #expect(KeepingCurrentModel.problem(for: forbidden, isOnline: true) == .server(status: 403))
        #expect(KeepingCurrentModel.problem(for: URLError(.notConnectedToInternet), isOnline: true) == .offline)
        #expect(KeepingCurrentModel.problem(for: limited, isOnline: false) == .offline)
        // GitHub out of reach, a connection that dropped, and an answer that isn't the list (row L198, the owner's answer 977).
        for code in [URLError.Code.timedOut, .cannotFindHost, .cannotConnectToHost, .networkConnectionLost] {
            #expect(KeepingCurrentModel.problem(for: URLError(code), isOnline: true) == .unreachable, "\(code)")
        }
        let notTheList = DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Chile"))
        #expect(KeepingCurrentModel.problem(for: notTheList, isOnline: true) == .unreadable)
        #expect(KeepingCurrentModel.problem(for: nil, isOnline: true) == .unreadable)
        #expect(KeepingCurrentCopy.listProblem(.server(status: 502)) == "GitHub answered with error 502. Try again later.")
        #expect(KeepingCurrentCopy.listProblem(.unreachable)
                == "The app couldn’t reach GitHub, which has the list. Check your connection and try again.")
        #expect(KeepingCurrentCopy.listProblem(.unreadable) == "The app couldn’t read what GitHub sent. Try again later.")
    }

    /// Each way a download fails has its line: the owner's picks of December 6, 2026, and since row L198 (their answer 977) every
    /// other, where the line ended in the system's sentence. A connection that drops partway was one of the offline ones until
    /// L174, and said "no connection" on a device that was online.
    @Test("A failed download says why, and a dropped connection isn't called offline")
    func downloadFailures() {
        func line(_ error: any Error) -> String { KeepingCurrentCopy.failure(.download(DownloadFailure(error))) }
        for code in [URLError.Code.notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff] {
            #expect(line(URLError(code)) == "The download failed because this device isn’t connected to the internet.", "\(code)")
            #expect(KeepingCurrentModel.problem(for: URLError(code), isOnline: true) == .offline, "\(code)")
        }
        #expect(line(URLError(.timedOut)) == "The download took too long, so the app stopped it. Try again on a steadier connection.")
        #expect(line(URLError(.badServerResponse)) == "The download failed because GitHub didn’t send the volume.")
        let lost = URLError(.networkConnectionLost)
        #expect(line(lost) == "The download failed because the connection dropped. Try again.")
        #expect(KeepingCurrentModel.problem(for: lost, isOnline: false) == .offline, "the device is offline all the same")
        for code in [URLError.Code.cannotFindHost, .cannotConnectToHost, .dnsLookupFailed, .secureConnectionFailed] {
            #expect(line(URLError(code))
                    == "The download failed because the app couldn’t reach GitHub. Check your connection and try again.", "\(code)")
        }
        // A full disk is one error down in a transfer's, and by itself where the finished file is moved into place.
        for full: any Error in [URLError(.cannotWriteToFile, userInfo: [NSUnderlyingErrorKey: POSIXError(.ENOSPC)]),
                                CocoaError(.fileWriteOutOfSpace)] {
            #expect(line(full)
                    == "The download failed because there isn’t enough space on this device. Free up some space, then try again.")
        }
        #expect(line(CocoaError(.fileWriteUnknown)) == "The download failed. Try again.")
        #expect(KeepingCurrentCopy.failure(.indexing(.noSpace))
                == "The volume downloaded, but there isn’t enough space on this device to index it. Free up some space, then choose Retry.")
        for cause in FailureCause.allCases where cause != .noSpace {
            #expect(KeepingCurrentCopy.failure(.indexing(cause))
                    == "The volume downloaded, but the app couldn’t index it. Choose Retry to download and index it again.", "\(cause)")
        }
        #expect(KeepingCurrentCopy.failure(.noCatalogueURL) == "This volume has no published copy to download.")
    }

    @Test("Check for Corrections with no published list and no connection says so, and lists nothing")
    func checkOffline() async throws {
        try await withScratchVolumes { dir in
            let model = KeepingCurrentModel()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults())
            let manifest = ManifestStore()
            #expect(manifest.diffResult == nil)
            await model.check(manifest: manifest, downloads: dm, isOnline: false)
            #expect(model.listProblem == .offline)
            #expect(model.rows.isEmpty)
            #expect(model.hasChecked == false)
            #expect(model.isChecking == false)
        }
    }
}

// MARK: - The published list (#1660)

/// Answers the GitHub listing from a scenario, counting requests. One suite uses it, serialized,
/// so its scenario is never another test's.
final class StubVolumeListing: URLProtocol, @unchecked Sendable {

    /// What the listing answers.
    struct Scenario {
        var status = 200
        var headers: [String: String] = [:]
        var body = Data()
        var delay: TimeInterval = 0
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var scenario = Scenario()
    nonisolated(unsafe) private static var requests = 0

    /// Sets what the listing answers, and starts the count again.
    static func answer(with scenario: Scenario) {
        lock.lock(); defer { lock.unlock() }
        self.scenario = scenario
        requests = 0
    }

    /// How many requests reached the listing since `answer(with:)`.
    static var requestCount: Int {
        lock.lock(); defer { lock.unlock() }
        return requests
    }

    /// A session whose requests this answers.
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubVolumeListing.self]
        return URLSession(configuration: configuration)
    }

    /// A listing of one volume, as GitHub's contents API gives it.
    static func listing(_ filename: String, sha: String, size: Int = 30_000) -> Data {
        let entry: [String: Any] = ["name": filename, "size": size, "sha": sha,
                                    "download_url": "https://raw.githubusercontent.com/HistoryAtState/frus/master/volumes/\(filename)"]
        return try! JSONSerialization.data(withJSONObject: [entry])
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        Self.requests += 1
        let scenario = Self.scenario
        Self.lock.unlock()
        let respond: @Sendable () -> Void = { [self] in
            let response = HTTPURLResponse(url: request.url!, statusCode: scenario.status,
                                           httpVersion: nil, headerFields: scenario.headers)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: scenario.body)
            client?.urlProtocolDidFinishLoading(self)
        }
        if scenario.delay > 0 {
            DispatchQueue.global().asyncAfter(deadline: .now() + scenario.delay, execute: respond)
        } else {
            respond()
        }
    }

    override func stopLoading() {}
}

/// The published list: one read at a time, GitHub's limit kept, and a check that reads it itself.
@Suite("Keeping Current: reading the published list (#1660)", .serialized)
@MainActor
struct KeepingCurrentListingTests {

    /// Before #1660 a second call returned at once while the first was under way, so Check for
    /// Corrections, pressed while the pane's own read was running, found no list.
    @Test("A read asked for while one is under way waits for it, and only one request is made")
    func aSecondReadWaits() async throws {
        StubVolumeListing.answer(with: .init(body: StubVolumeListing.listing("frus1900.xml", sha: "abc"), delay: 0.3))
        let manifest = ManifestStore()
        let session = StubVolumeListing.session()
        let first = Task { await manifest.fetchLiveManifest(session: session) }
        #expect(await eventually { manifest.isFetchingLive })
        await manifest.fetchLiveManifest(session: session)
        #expect(manifest.diffResult != nil, "the second read returned before the first had read the list")
        await first.value
        #expect(StubVolumeListing.requestCount == 1)
    }

    @Test("GitHub's limit is kept as the read's error, and named as the reason")
    func theLimitIsKept() async throws {
        StubVolumeListing.answer(with: .init(status: 403,
                                             headers: ["X-RateLimit-Remaining": "0", "X-RateLimit-Reset": "1792000000"]))
        let manifest = ManifestStore()
        await manifest.fetchLiveManifest(session: StubVolumeListing.session())
        #expect(manifest.diffResult == nil)
        let error = try #require(manifest.liveFetchError as? LiveListingError)
        #expect(error.isRateLimited)
        #expect(KeepingCurrentModel.problem(for: error, isOnline: true)
                == .rateLimited(until: Date(timeIntervalSince1970: 1_792_000_000)))
    }

    /// The owner's answer of 2026-10-16: Check for Corrections reads the list itself when the
    /// launch has none. Before #1660 its button was disabled until the list had been read.
    @Test("Check for Corrections reads the list when it has none, lists the volume that differs, and says when it cannot")
    func theCheckReadsTheList() async throws {
        try await withScratchVolumes { dir in
            // A catalogue volume, so the bundled manifest knows it.
            let volumeId = "frus1900"
            let model = KeepingCurrentModel()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer().task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults())
            try "<mine/>".write(to: dm.volumeURL(for: volumeId), atomically: true, encoding: .utf8)
            await dm.markSideloaded(volumeId)

            StubVolumeListing.answer(with: .init(status: 503))
            let failing = ManifestStore()
            await model.check(manifest: failing, downloads: dm, isOnline: true, session: StubVolumeListing.session())
            #expect(model.listProblem == .server(status: 503))
            #expect(model.hasChecked == false)

            StubVolumeListing.answer(with: .init(body: StubVolumeListing.listing("\(volumeId).xml", sha: "abc")))
            let manifest = ManifestStore()
            await model.check(manifest: manifest, downloads: dm, isOnline: true, session: StubVolumeListing.session())
            #expect(StubVolumeListing.requestCount == 1)
            #expect(model.listProblem == nil)
            #expect(model.rows.map(\.id) == [volumeId])
            #expect(model.rows.first?.isSideloaded == true)
            #expect(model.rows.first?.status == .available)
        }
    }
}

// MARK: - Cancel All (L20, #1920, HCD-2)

/// `DownloadManager.cancelAll()`, which Reset This Device, Erase Everything, onboarding's Back from its
/// Ready step and Cancel All in Volumes & Storage call (L20, #1920, HCD-2). Before it the one way to
/// stop a download was a row's Cancel in iOS's Active Downloads, and a reset left the saved queue,
/// which resumed at the next launch online.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-2): initial implementation
///   1.1 — 2026-12-28 (row L181): the waiting retry's test tries again with a longer wait when its cancel came too late
@Suite("Cancel All: every download stops, each is reported once, and the saved queue empties (#1920)")
@MainActor
struct DownloadCancelAllUnitTests {

    /// A transfer that waits until it is cancelled.
    private static let held = ScriptedTransfer(delay: .seconds(600))

    @Test("Cancel All stops what runs and what waits, reports each volume cancelled once, and empties the saved queue")
    func cancelAllStopsEverything() async throws {
        try await withScratchVolumes { dir in
            let defaults = scratchDefaults()
            let reports = TransferReports()
            let dm = DownloadManager(volumesDirectory: dir, concurrencyLimit: 2, downloadTask: Self.held.task,
                                     onStateChanged: { _ in }, preferences: defaults,
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) })
            await dm.resumeQueuedDownloads()
            for volumeId in ["frus1900", "frus1901", "frus1902", "frus1903"] {
                #expect(await dm.enqueueDownload(catalogueEntry(volumeId)) == .queued)
            }
            let before = await dm.currentState
            #expect(before.activeVolumeIds.count == 2 && before.pendingVolumeIds.count == 2, "\(before)")

            #expect(await dm.cancelAll() == 4)

            let after = await dm.currentState
            #expect(after.activeVolumeIds.isEmpty && after.pendingVolumeIds.isEmpty, "\(after)")
            #expect(await eventually { reports.reports.count == 4 })
            #expect(reports.reports.map { $0.volumeId } == ["frus1900", "frus1901", "frus1902", "frus1903"])
            #expect(reports.reports.allSatisfy { $0.outcome == .cancelled })
            // The held transfers' own ends say nothing more.
            try await Task.sleep(for: .milliseconds(200))
            #expect(reports.reports.count == 4, "a cancelled transfer was reported twice")

            // The saved queue is empty, so a later launch resumes nothing.
            let relaunched = DownloadManager(volumesDirectory: dir, downloadTask: Self.held.task,
                                             onStateChanged: { _ in }, preferences: defaults)
            #expect(await relaunched.currentState.pendingVolumeIds.isEmpty,
                    "a manager built after Cancel All restored a queue")
        }
    }

    /// Before L20 a cancel during a failed attempt's backoff did not hold: the scheduled retry put the
    /// volume back in the queue, and the cancel reported nothing, since the volume was neither running
    /// nor waiting in the queue.
    ///
    /// The cancel has to come while the retry waits, and a busy Mac can keep the test itself waiting for longer
    /// than that: with 723 tests at once it got no turn for 400 ms, and it failed with nothing wrong in the app
    /// (L170). So a try whose cancel came too late says so, by the clock, and the next one has ten times as long.
    /// What a cancel that came in time must do is the same at each.
    @Test("A volume waiting for its retry is cancelled too, and the retry does not bring it back",
          arguments: [true, false])
    func aRetryWaitingIsCancelled(all: Bool) async throws {
        for backoff in [Duration.milliseconds(400), .seconds(4), .seconds(40)] {
            if try await cancelsWhileTheRetryWaits(all: all, backoff: backoff) { return }
        }
        Issue.record("The test got no turn while a retry waited 40 s, so no cancel came in time to be judged")
    }

    /// One try of ``aRetryWaitingIsCancelled(all:)``: a first attempt fails, the volume is cancelled while its retry
    /// waits out `backoff`, and the cancel must hold.
    ///
    /// - Parameters:
    ///   - all: Whether Cancel All cancels it, or the volume's own Cancel.
    ///   - backoff: How long the retry waits.
    /// - Returns: Whether the cancel came in time. When it did not, nothing was required of it.
    private func cancelsWhileTheRetryWaits(all: Bool, backoff: Duration) async throws -> Bool {
        var cameInTime = false
        try await withScratchVolumes { dir in
            let reports = TransferReports()
            let transfer = ScriptedTransfer(failures: .max, delay: .milliseconds(1))
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: transfer.task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) },
                                     retryBackoff: backoff)
            await dm.resumeQueuedDownloads()
            await dm.enqueueDownload(catalogueEntry("frus1900"))
            // The first attempt has failed, and its retry is waiting out the backoff: the attempt is
            // counted as it starts, and the manager lists the volume as waiting once it has failed (row L210).
            let deadline = ContinuousClock.now.advanced(by: .seconds(60))
            var waiting = false
            while !waiting, await transfer.attempts < 2, ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(5))
                let hasFailed = await dm.currentState.retryingVolumeIds == ["frus1900"]
                waiting = await transfer.attempts == 1 && hasFailed
            }
            guard waiting else {
                #expect(await transfer.attempts > 1, "the volume was not waiting for its retry")
                return
            }

            var cancelled = 1
            if all {
                cancelled = await dm.cancelAll()
            } else {
                await dm.cancelDownload(volumeId: "frus1900")
            }
            // The retry cannot begin before this moment, so a cancel that is over by then came while it waited.
            let retry = try #require(await transfer.firstFailure).advanced(by: backoff)
            guard ContinuousClock.now < retry else { return }
            cameInTime = true

            #expect(cancelled == 1)
            #expect(await eventually { reports.reports.count == 1 })
            #expect(reports.reports.first?.outcome == .cancelled)
            // Past the backoff, by as long again: no retry ran, and nothing was queued again.
            try await Task.sleep(until: retry.advanced(by: backoff + .milliseconds(100)))
            #expect(await transfer.attempts == 1, "the retry ran after the cancel")
            #expect(await dm.currentState.allQueuedVolumeIds.isEmpty, "the retry put the volume back in the queue")
            #expect(reports.reports.count == 1)
        }
        return cameInTime
    }

    @Test("Cancel All with nothing queued reports nothing, and an update's old copy stays on disk")
    func cancelAllKeepsWhatIsOnDisk() async throws {
        try await withScratchVolumes { dir in
            let reports = TransferReports()
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: Self.held.task,
                                     onStateChanged: { _ in }, preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) })
            #expect(await dm.cancelAll() == 0)
            try await Task.sleep(for: .milliseconds(100))
            #expect(reports.reports.isEmpty)

            try "<old/>".write(to: dm.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            await dm.resumeQueuedDownloads()
            #expect(await dm.enqueueDownload(catalogueEntry("frus1900"), force: true) == .queued)
            #expect(await dm.cancelAll() == 1)
            #expect(try String(contentsOf: dm.volumeURL(for: "frus1900"), encoding: .utf8) == "<old/>")
        }
    }

    /// The three callers the issue names, read where they are: `resetLocalData` writes the app's own
    /// defaults (`hasCompletedOnboarding`), so no unit test runs it in the test host. Reset This Device
    /// and Erase Everything both go through it.
    @Test("Reset stops every download before it deletes a file, and onboarding's Back from Ready stops them")
    func theCallersCancelAll() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        let reset = try String(contentsOf: app.appendingPathComponent("Settings/ResetService.swift"), encoding: .utf8)
        let signature = try #require(reset.range(of: "static func resetLocalData(appState: AppState,"))
        let resetBody = try #require(Self.body(after: "-> Set<ResetShortfall.Part> {", in: String(reset[signature.upperBound...])))
        let cancel = try #require(resetBody.range(of: "await appState.downloadManager?.cancelAll()"),
                                  "Reset no longer stops the downloads")
        let sweep = try #require(resetBody.range(of: "FileManager.default.removeItem(at: file)"))
        #expect(cancel.lowerBound < sweep.lowerBound, "Reset deletes volumes before it stops the downloads")

        let onboarding = try String(contentsOf: app.appendingPathComponent("Onboarding/OnboardingView.swift"),
                                    encoding: .utf8)
        let ready = try #require(Self.body(after: "private var readyDock: some View {", in: onboarding))
        #expect(ready.contains("plainButton(Self.backLabel) { backFromReady() }"),
                "the Ready step's Back no longer goes through backFromReady()")
        let back = try #require(Self.body(after: "private func backFromReady() {", in: onboarding))
        #expect(back.contains("await dm.cancelAll()"), "Back from Ready no longer stops the downloads")
    }

    /// The text between `opening`, which ends in a `{`, and the brace that closes it.
    private static func body(after opening: String, in source: String) -> String? {
        guard let start = source.range(of: opening) else { return nil }
        var depth = 0
        var body = ""
        for character in source[start.upperBound...] {
            if character == "{" { depth += 1 }
            if character == "}" {
                if depth == 0 { return body }
                depth -= 1
            }
            body.append(character)
        }
        return nil
    }
}

// MARK: - The saved queue (row L218)

/// What the next launch has in line, from what the app had saved when it closed (row L218).
///
/// A volume whose attempt failed waits 5 or 10 seconds to be tried again, and meanwhile it was in memory alone. It had left the
/// queue that is saved, and no transfer of it was with the system, so an app that closed then forgot it without a word.
///
/// Version history:
///   1.0 — 2026-12-31 (row L218): initial implementation
@Suite("The saved download queue holds a volume that waits to be tried again")
@MainActor
struct SavedDownloadQueueTests {

    /// Whether `manager` comes to list `volumeId` as waiting out a failed attempt.
    private func waitsForItsRetry(_ volumeId: String, in manager: DownloadManager) async throws -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(60))
        while ContinuousClock.now < deadline {
            if await manager.currentState.retryingVolumeIds == [volumeId] { return true }
            try await Task.sleep(for: .milliseconds(5))
        }
        return false
    }

    /// The volumes that the next launch's manager has in line. It isn't told to start, so it downloads nothing.
    private func nextLaunch(in directory: URL, _ defaults: UserDefaults) async -> [String] {
        await DownloadManager(volumesDirectory: directory, downloadTask: ScriptedTransfer().task, onStateChanged: { _ in },
                              preferences: defaults).currentState.pendingVolumeIds
    }

    @Test("It is there while the volume waits, with the device online or not, and a cancel takes it out", arguments: [true, false])
    func aWaitingRetryIsSaved(online: Bool) async throws {
        try await withScratchVolumes { dir in
            let defaults = scratchDefaults()
            // The device goes offline while the attempt runs, so there it runs for a moment before it fails.
            let transfer = ScriptedTransfer(failures: .max, delay: .milliseconds(online ? 1 : 300))
            let manager = DownloadManager(volumesDirectory: dir, downloadTask: transfer.task, onStateChanged: { _ in },
                                          preferences: defaults, retryBackoff: .seconds(600))
            await manager.resumeQueuedDownloads()
            await manager.enqueueDownload(catalogueEntry("frus1900"))
            if !online { await manager.suspend() }
            try #require(await waitsForItsRetry("frus1900", in: manager))
            #expect(await nextLaunch(in: dir, defaults) == ["frus1900"], "an app that closed now would forget it")

            await manager.cancelDownload(volumeId: "frus1900")
            #expect(await nextLaunch(in: dir, defaults).isEmpty, "a cancelled volume would be downloaded at the next launch")
        }
    }

    @Test("It is there once, after the volumes in line")
    func aWaitingRetryComesAfterTheLine() async throws {
        try await withScratchVolumes { dir in
            let defaults = scratchDefaults()
            let manager = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer(failures: .max, delay: .milliseconds(1)).task,
                                          onStateChanged: { _ in }, preferences: defaults, retryBackoff: .seconds(600))
            await manager.resumeQueuedDownloads()
            await manager.enqueueDownload(catalogueEntry("frus1900"))
            try #require(await waitsForItsRetry("frus1900", in: manager))
            await manager.suspend()
            await manager.enqueueDownload(catalogueEntry("frus1901"))
            #expect(await nextLaunch(in: dir, defaults) == ["frus1901", "frus1900"])
            // Asked for again, it takes its place in the line and stops waiting.
            await manager.enqueueDownload(catalogueEntry("frus1900"))
            #expect(await nextLaunch(in: dir, defaults) == ["frus1901", "frus1900"], "one entry, though it was in both lists")
        }
    }

    /// The app saves the volume now, so it has to take it out again where the retry is declined.
    @Test("A volume that has arrived another way leaves it, so that the next launch doesn't download over that copy")
    func aVolumeThatHasArrivedLeaves() async throws {
        try await withScratchVolumes { dir in
            let defaults = scratchDefaults()
            let manager = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer(failures: .max, delay: .milliseconds(1)).task,
                                          onStateChanged: { _ in }, preferences: defaults, retryBackoff: .milliseconds(600))
            await manager.resumeQueuedDownloads()
            await manager.enqueueDownload(catalogueEntry("frus1900"))
            try #require(await waitsForItsRetry("frus1900", in: manager))
            try "<mine/>".write(to: manager.volumeURL(for: "frus1900"), atomically: true, encoding: .utf8)
            let deadline = ContinuousClock.now.advanced(by: .seconds(60))
            while await !manager.currentState.allQueuedVolumeIds.isEmpty, ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(await nextLaunch(in: dir, defaults).isEmpty)
            #expect(try String(contentsOf: manager.volumeURL(for: "frus1900"), encoding: .utf8) == "<mine/>")
        }
    }

    @Test("A volume whose last attempt has failed isn't in it")
    func aVolumeGivenUpIsNotSaved() async throws {
        try await withScratchVolumes { dir in
            let defaults = scratchDefaults()
            let reports = TransferReports()
            let manager = DownloadManager(volumesDirectory: dir, downloadTask: ScriptedTransfer(failures: .max, delay: .milliseconds(1)).task,
                                          onStateChanged: { _ in }, preferences: defaults,
                                          onTransferFinished: { @MainActor id, outcome in reports.record(id, outcome) },
                                          retryBackoff: .milliseconds(1))
            await manager.resumeQueuedDownloads()
            await manager.enqueueDownload(catalogueEntry("frus1900"))
            #expect(await eventually(timeout: .seconds(60)) { reports.reports.count == 1 })
            #expect(await nextLaunch(in: dir, defaults).isEmpty, "the next launch would try again what the page says has failed")
        }
    }
}

// MARK: - A failed download on its volume's page (L20, #1920, HCD-3)

/// A download that failed with its retries spent is kept for its volume's page, in memory, and the
/// page shows it in Keeping Current's words with Retry and says it (L20, #1920, HCD-3). Until L20 it
/// vanished: the queue stopped counting it, Keeping Current dropped it unless it was an update, and the
/// page offered Download Volume again with no word.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-3): initial implementation
@Suite("A failed download is kept for its volume's page, in Keeping Current's words (#1920)")
@MainActor
struct DownloadFailureMemoryTests {

    private static let offline = DownloadFailure(URLError(.notConnectedToInternet))

    @Test("A failure is kept, a download that lands forgets it, a cancel leaves it, and queueing the volume again forgets it")
    func theFailureIsKeptUntilTheVolumeIsQueuedOrLands() {
        let appState = AppState()
        appState.recordDownloadOutcome("frus1900", outcome: .failed(Self.offline))
        appState.recordDownloadOutcome("frus1901", outcome: .failed(Self.offline))
        #expect(appState.downloadFailures["frus1900"] == Self.offline)

        appState.recordDownloadOutcome("frus1900", outcome: .cancelled)
        #expect(appState.downloadFailures["frus1900"] == Self.offline, "a cancel forgot a failure")
        appState.recordDownloadOutcome("frus1900", outcome: .succeeded)
        #expect(appState.downloadFailures["frus1900"] == nil, "a download that landed kept its failure")

        // Retry, Download Volume or a bulk download: the volume is in the queue again.
        appState.downloadQueue = ["frus1902", "frus1901"]
        #expect(appState.downloadFailures["frus1901"] == nil, "a volume queued again kept its failure")
        #expect(appState.downloadFailures.isEmpty)
    }

    /// The download manager's own report reaches the list as the app wires it: a transfer that keeps
    /// failing is reported once, after its retries.
    @Test("A download that fails with its retries spent is kept, once its last retry has failed")
    func aManagerReportIsKept() async throws {
        try await withScratchVolumes { dir in
            let appState = AppState()
            let transfer = ScriptedTransfer(failures: .max)
            let dm = DownloadManager(volumesDirectory: dir, downloadTask: transfer.task,
                                     onStateChanged: { @MainActor state in
                                         appState.downloadQueue = state.allQueuedVolumeIds
                                     },
                                     preferences: scratchDefaults(),
                                     onTransferFinished: { @MainActor id, outcome in
                                         appState.recordDownloadOutcome(id, outcome: outcome)
                                     },
                                     retryBackoff: .milliseconds(10))
            await dm.resumeQueuedDownloads()
            await dm.enqueueDownload(catalogueEntry("frus1900"))
            #expect(await eventually { appState.downloadFailures["frus1900"] != nil })
            #expect(appState.downloadFailures["frus1900"]?.urlErrorCode == .timedOut)
            #expect(await transfer.attempts == 1 + DownloadManager.maxRetryCount,
                    "the failure was kept before the retries were spent")
        }
    }

    @Test("The notice says what Keeping Current says for the same failure")
    func theNoticeUsesKeepingCurrentsWords() {
        #expect(DownloadFailureNotice.line(for: Self.offline)
                == "The download failed because this device isn’t connected to the internet.")
        #expect(DownloadFailureNotice.line(for: DownloadFailure(URLError(.timedOut)))
                == "The download took too long, so the app stopped it. Try again on a steadier connection.")
        let disk = DownloadFailure(CocoaError(.fileWriteOutOfSpace))
        #expect(DownloadFailureNotice.line(for: disk) == KeepingCurrentCopy.failure(.download(disk)))
        #expect(KeepingCurrentCopy.retry == "Retry")
    }

    @Test("The announcement is the notice's line, at high priority")
    func theAnnouncementIsTheLine() {
        let announcement = DownloadFailureNotice.announcement(for: Self.offline)
        #expect(String(announcement.characters) == "The download failed because this device isn’t connected to the internet.")
        #expect(announcement.accessibilitySpeechAnnouncementPriority == .high)
    }

    /// Read where it is drawn: a view's `onChange` cannot be run from a unit test. The iPhone and iPad
    /// page is walked by `VolumeDownloadFailureTests`; the Mac's in the check copy.
    @Test("The app keeps each transfer's end, and both volume pages show the failure and say it")
    func theWiringIsInPlace() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        let boot = try String(contentsOf: app.appendingPathComponent("App/FRUSExplorerApp.swift"), encoding: .utf8)
        #expect(boot.contains("appState.recordDownloadOutcome(volumeId, outcome: outcome)"),
                "the download manager's reports no longer reach AppState.downloadFailures")
        // iPhone and iPad's page draws its notice in a block that a section's page draws too, by the volume's id (L162).
        for (page, shown) in [("Browser/VolumeView.swift", "if let failure = appState.downloadFailures[volumeId] {"),
                              ("App/MacCorpusBrowserWindow.swift",
                               "if let failure = appState.downloadFailures[volume.volumeId] {")] {
            let source = try String(contentsOf: app.appendingPathComponent(page), encoding: .utf8)
            #expect(source.contains(shown), "\(page) does not show a failed download")
            #expect(source.contains("DownloadFailureNotice(failure: failure) {"), "\(page) does not draw the notice")
            #expect(source.contains(".onChange(of: appState.downloadFailures[volume.volumeId]) { previous, failure in"),
                    "\(page) does not hear a failure arrive")
            #expect(source.contains("AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()"),
                    "\(page) does not say the failure")
        }
    }
}
