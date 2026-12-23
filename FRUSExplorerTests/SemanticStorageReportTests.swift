// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CryptoKit
import Foundation
import Testing
@testable import FRUSExplorer

/// What the storage screens may claim about semantic vectors (#900).
///
/// ## What is worth testing
/// Not the arithmetic — two counts and a sum. What matters is the **honesty boundary**: two of this
/// report's four inputs are complete and two are structurally partial, and a screen that presented
/// the partial ones as total would be quietly wrong in the direction users cannot detect.
///
/// - `failures` comes from `SemanticShardFetcher.failed`, in-memory and empty at every launch.
/// - `refusals` comes from `SemanticShardStore.refused`, populated only by `shard(for:)` — i.e.
///   only for volumes some surface has already asked about.
///
/// So "no problems found" is a sentence this app cannot support, and the tests below say so.
///
/// Version history:
///   1.0 — #900
///   1.1 — L174 (the owner's answer 802): the lines about problems, and the retry, which downloads
///   1.2 — L174 (the owner's answer 805): why, each reason once with how many volumes it covers
@Suite("Semantic storage report")
struct SemanticStorageReportTests {

    /// A repo source file, for the two structural checks below.
    private static func source(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
        #expect(text.count > 1_000, "\(relativePath) is implausibly small — did it move?")
        return text
    }

    private func report(
        onDisk: Int = 8, bytes: Int = 1_200_000,
        published: Int = 552, publishedBytes: Int = 82_000_000,
        failures: [String: String] = [:], refusals: [String: String] = [:]
    ) -> SemanticStorageReport {
        SemanticStorageReport(
            volumesOnDisk: onDisk, bytesOnDisk: bytes,
            volumesPublished: published, bytesPublished: publishedBytes,
            failures: failures, refusals: refusals)
    }

    // MARK: - The honesty boundary

    /// Phrases that disclose the report's partial scan, in any wording the app has shipped.
    ///
    /// **Deliberately a set and not a literal.** These two tests originally matched the exact
    /// sentences ("not a clean bill of health", "may exist"). The plain-language pass reworded
    /// both captions — to "…so this does not mean every file is good" and "There may be others in
    /// volumes nothing has searched yet" — which says precisely the same thing in plainer words,
    /// and both tests went red against copy that was not wrong. A test that fails for the wrong
    /// reason gets its assertion deleted by the next person through, taking the real guarantee
    /// with it.
    ///
    /// So the rule is the property: the caption must hedge. Add a marker here when copy changes;
    /// removing the LAST hedge from a caption is what must stay impossible.
    private static let hedgeMarkers = [
        "does not mean", "only notices", "may be others",
        "not a clean bill of health", "only recorded", "may exist",
        "may still have one", "others may have one too",   // L174, the owner's answer 802
    ]

    private func hedges(_ caption: String) -> Bool {
        let lowered = caption.lowercased()
        return Self.hedgeMarkers.contains { lowered.contains($0) }
    }

    @Test("an empty problem list never claims there are no problems")
    func emptyProblemsIsNotACleanBillOfHealth() {
        let caption = report().problemsCaption
        #expect(!caption.isEmpty)
        #expect(hedges(caption), """
            With nothing recorded the screen said something that reads as "everything is fine". \
            It cannot know that: a fetch failure is forgotten at every launch, and a damaged shard \
            is only noticed once some surface asks for that volume. The caption has to disclose \
            what it did NOT look at, in whatever words — see hedgeMarkers.
            """)
    }

    @Test("a non-empty problem list still says others may exist")
    func someProblemsStillDisclosesThePartialScan() {
        let caption = report(failures: ["frus1861": "The download did not complete."]).problemsCaption
        #expect(caption.contains("1"))
        #expect(hedges(caption),
                "reporting a count without saying the scan was partial reads as a total")
    }

    /// The guard on the guard: a caption stripped of every hedge must FAIL the check above.
    ///
    /// Without this, widening `hedgeMarkers` far enough to accept any sentence would make both
    /// tests vacuous and nothing would say so.
    @Test("a caption with no hedge at all is rejected")
    func aBareClaimIsCaught() {
        #expect(!hedges("No problems found."), """
            The hedge check accepts a caption that flatly claims there are no problems, so the two \
            tests above cannot fail and are guarding nothing.
            """)
    }

    /// The lines as the owner approved them (answer 802), with a count that agrees.
    @Test("The lines about problems, at none, one and many")
    func problemLines() {
        #expect(report().problemsCaption
                == "The app has no problems on record. It finds one only when it downloads or uses a match file, so a file it hasn’t used yet may still have one.")
        #expect(report(failures: ["a": "x"]).problemsCaption
                == "The app has a problem on record for 1 match file. It finds one only when it downloads or uses a file, so others may have one too.")
        #expect(report(failures: ["a": "x", "b": "x"], refusals: ["c": "y"]).problemsCaption
                == "The app has problems on record for 3 match files. It finds one only when it downloads or uses a file, so others may have one too.")
        #expect(SemanticStorageReport.failedSoFar(1) == "The app couldn’t download 1 match file. See Problems, below.")
        #expect(SemanticStorageReport.failedSoFar(1_200) == "The app couldn’t download 1,200 match files. See Problems, below.")
    }

    // MARK: - Try Failed Downloads Again (L174, the owner's answer 802)

    /// Until L174 the button only forgot the failures. Now it asks for each file again: the one that arrives leaves
    /// Problems and the one that fails again stays; and a volume that isn't on this device is asked for too.
    @Test("Try Failed Downloads Again downloads what failed, and what fails again stays on record")
    @MainActor
    func retryDownloadsWhatFailed() async throws {
        let harness = try await RetryHarness(volumes: ["frus1861", "frus1862", "frus1863"], publishing: [])
        defer { harness.destroy() }
        for volume in ["frus1861", "frus1862"] {
            await #expect(throws: SemanticShardFetcher.FetchError.self) {
                try await harness.fetcher.fetchShard(for: volume, into: harness.store)
            }
        }
        // The bytes arrive now, and the store, which knows no such generation, won't keep them: the failure is another one,
        // so the file was asked for again. `frus1862` is still nowhere to be had.
        try harness.publish("frus1861")
        await harness.appState.retrySemanticShardFetches()
        #expect(harness.appState.semanticShardDownload == nil, "the progress ends with the run")
        let after = await harness.fetcher.recordedFailures
        guard case .rejectedByStore = after["frus1861"] else {
            Issue.record("frus1861 was not asked for again: \(String(describing: after["frus1861"]))"); return
        }
        guard case .transport = after["frus1862"] else {
            Issue.record("frus1862's failure is \(String(describing: after["frus1862"]))"); return
        }
        #expect(after["frus1863"] == nil, "a file that hadn't failed isn't this button's")
    }

    /// Stopped partway, the files it hadn't reached keep their failures, so the button and the count stay.
    @Test("A retry stopped partway keeps the rest on record")
    @MainActor
    func aStoppedRetryKeepsTheRest() async throws {
        let volumes = ["frus1861", "frus1862", "frus1863"]
        let harness = try await RetryHarness(volumes: volumes, publishing: [])
        defer { harness.destroy() }
        for volume in volumes {
            await #expect(throws: SemanticShardFetcher.FetchError.self) {
                try await harness.fetcher.fetchShard(for: volume, into: harness.store)
            }
        }
        let run = Task { await harness.appState.retrySemanticShardFetches() }
        for _ in 0..<100_000 where harness.appState.semanticShardDownload == nil { await Task.yield() }
        #expect(harness.appState.semanticShardDownload?.total == 3)
        harness.appState.cancelSemanticShardDownload()
        await run.value
        #expect(Set(await harness.fetcher.recordedFailures.keys) == Set(volumes))
        #expect(harness.appState.semanticShardDownload == nil)
    }

    /// With nothing failed there's nothing to do, and no progress to show.
    @Test("With nothing failed, a retry does nothing")
    @MainActor
    func retryWithNothingFailed() async throws {
        let harness = try await RetryHarness(volumes: ["frus1861"], publishing: ["frus1861"])
        defer { harness.destroy() }
        await harness.appState.retrySemanticShardFetches()
        #expect(await harness.fetcher.recordedFailures.isEmpty)
        #expect(await harness.store.volumeIDsOnDisk().isEmpty)
    }

    /// The section's half, read from source: the button goes while a download runs, and is dimmed offline.
    @Test("The retry is hidden while a download runs, and dimmed offline")
    func theRetryButtonFollowsTheOthers() throws {
        let source = try Self.source("FRUSExplorer/Settings/SemanticStorageSection.swift")
        #expect(source.contains("if !report.failures.isEmpty, appState.semanticShardDownload == nil { retryButton }"))
        let button = try #require(source.components(separatedBy: "private var retryButton: some View {").last?
            .components(separatedBy: "\n    }\n").first)
        #expect(button.contains("await appState.retrySemanticShardFetches()"))
        #expect(button.contains(".disabled(busy || !appState.isOnline)"))
    }

    /// An `AppState` over a fetcher whose published files are files in a folder, so nothing here reaches the network.
    @MainActor
    private struct RetryHarness {
        let appState = AppState()
        let store: SemanticShardStore
        let fetcher: SemanticShardFetcher
        private let directory: URL
        private static let payload = Data("not a shard".utf8)

        init(volumes: [String], publishing published: [String]) async throws {
            await BundledSemanticVectors.prepare()
            let index = try #require(BundledSemanticVectors.index)
            directory = FileManager.default.temporaryDirectory
                .appendingPathComponent("retry-\(UUID().uuidString)", isDirectory: true)
            let remote = directory.appendingPathComponent("published", isDirectory: true)
            try FileManager.default.createDirectory(at: remote, withIntermediateDirectories: true)
            store = SemanticShardStore(directory: directory.appendingPathComponent("shards", isDirectory: true),
                                       provenance: index.provenance, expectedCounts: [:])
            let digest = Data(SHA256.hash(data: Self.payload)).map { String(format: "%02x", $0) }.joined()
            fetcher = SemanticShardFetcher(baseURL: remote, expectations: Dictionary(
                uniqueKeysWithValues: volumes.map { ($0, .init(bytes: Self.payload.count, sha256: digest)) }))
            appState.semanticShardStore = store
            appState.semanticShardFetcher = fetcher
            for volume in published { try publish(volume) }
        }

        func publish(_ volume: String) throws {
            try Self.payload.write(to: directory.appendingPathComponent("published/\(volume).vec"))
        }

        func destroy() { try? FileManager.default.removeItem(at: directory) }
    }

    // MARK: - Deduplication

    @Test("a volume that both failed and was refused is one problem, not two")
    func problemsAreDeduplicated() {
        let both = report(
            failures: ["frus1861": "The download did not complete."],
            refusals: ["frus1861": "The file on disk is damaged."])
        #expect(both.problemVolumeIDs == ["frus1861"],
                "one volume was counted twice — the screen would report two problems where there is one")
    }

    @Test("the refusal wins, because the file is on disk and unusable")
    func refusalIsTheMoreActionableDescription() {
        let both = report(
            failures: ["frus1861": "download failed"],
            refusals: ["frus1861": "damaged on disk"])
        #expect(both.problemDescription(for: "frus1861") == "damaged on disk")
        #expect(both.problemDescription(for: "frus1862") == nil)
    }

    @Test("problem ids are sorted, so the list does not reshuffle between reads")
    func problemsAreOrdered() {
        let many = report(failures: ["frus1970": "a", "frus1861": "b"],
                          refusals: ["frus1905": "c"])
        #expect(many.problemVolumeIDs == ["frus1861", "frus1905", "frus1970"])
    }

    // MARK: - Which refusals are faults at all

    @Test("the two ordinary states are not reported as problems")
    func ordinaryStatesAreNotFaults() {
        // `noArtifact` is the condition of every volume in a library that has fetched nothing, and
        // `documentNotVectorised` is a fact about one document rather than about this volume's
        // storage. Describing either would fill the problems list with the normal state of the app.
        #expect(SemanticStorageReport.describe(SemanticUnavailable.noArtifact) == nil,
                "an un-fetched volume would be listed as a problem on every fresh install")
        #expect(SemanticStorageReport.describe(SemanticUnavailable.documentNotVectorised) == nil)
    }

    /// The two refusals the store records, and the two it never does (`pending`, `shardMissing`), which had sentences
    /// nothing could show until L174.
    @Test("every real fault gets a sentence a reader can act on")
    func realFaultsAreDescribed() {
        #expect(SemanticStorageReport.describe(SemanticUnavailable.provenanceMismatch(expected: "a", found: "b"))
                == "This file was made for a different version of the app, so this one can’t use it. Download it again.")
        #expect(SemanticStorageReport.describe(SemanticUnavailable.malformedArtifact("bad header"))
                == "The file is damaged, so the app doesn’t use it. Download it again.")
        #expect(SemanticStorageReport.describe(SemanticUnavailable.pending) == nil)
        #expect(SemanticStorageReport.describe(SemanticUnavailable.shardMissing(volumeID: "frus1861")) == nil)
    }

    @Test("every fetch failure that is recorded gets a sentence, and the HTTP code survives into it")
    func fetchFailuresAreDescribed() {
        #expect(SemanticStorageReport.describe(.httpStatus(404))
                == "The server refused the download (error 404). Try again later.",
                "the status code is the one actionable detail in an HTTP failure")
        #expect(SemanticStorageReport.describe(.integrityMismatch(volumeID: "frus1861", expected: "a", found: "b"))
                == "The file didn’t arrive intact, so the app discarded it. Downloading it again usually fixes this.")
        #expect(SemanticStorageReport.describe(.transport("No space left on device")) == "The download didn’t finish.",
                "a full disk ends a download the same way, so the sentence names no connection")
        #expect(SemanticStorageReport.describe(.rejectedByStore(volumeID: "frus1861", reason: "x"))
                == "This file was made for a different version of the app, so the app didn’t keep it. An app update may fix this.")
        #expect(SemanticStorageReport.describe(.notInManifest("frus1861")) == nil, "it is thrown, and never recorded")
    }

    // MARK: - Why (L174, the owner's answer 805)

    /// Until L174 the row said how many files had a problem and never which. Each reason is one line however many volumes
    /// have it, the most first, and a volume with both kinds of problem is counted once, for the file that's on the device.
    @Test("Problems lists each reason once, with how many volumes it covers")
    func reasonsAreGrouped() {
        let unfinished = SemanticStorageReport.describe(.transport("x"))!
        let damaged = SemanticStorageReport.describe(SemanticUnavailable.malformedArtifact("x"))!
        let report = report(
            failures: Dictionary(uniqueKeysWithValues: (1...553).map { ("offline\($0)", unfinished) })
                .merging(["a": SemanticStorageReport.describe(.httpStatus(404))!, "b": SemanticStorageReport.describe(.httpStatus(503))!,
                          "both": unfinished]) { first, _ in first },
            refusals: ["both": damaged])
        #expect(report.reasons.map(\.line) == [
            "The download didn’t finish. (553 volumes)",
            "The file is damaged, so the app doesn’t use it. Download it again. (1 volume)",
            "The server refused the download (error 404). Try again later. (1 volume)",
            "The server refused the download (error 503). Try again later. (1 volume)",
        ])
        #expect(report.reasons.reduce(0) { $0 + $1.volumes } == report.problemVolumeIDs.count)
        #expect(report.problemsDetail == ([report.problemsCaption] + report.reasons.map(\.line)).joined(separator: "\n"))
    }

    @Test("With nothing on record, Problems says only what it looks at")
    func noReasons() {
        #expect(report().reasons.isEmpty)
        #expect(report().problemsDetail == report().problemsCaption)
    }

    // MARK: - Availability

    @Test("an unbooted semantic stack is distinguishable from an empty library")
    func unavailableIsNotTheSameAsEmpty() {
        // The screens say different things for these two, so the report has to tell them apart:
        // one is "this build cannot do semantic search at all", the other is "nothing downloaded
        // yet". Both have zero shards on disk.
        #expect(!SemanticStorageReport.unavailable.isAvailable)
        #expect(report(onDisk: 0, bytes: 0).isAvailable,
                "a booted stack with nothing downloaded read as unavailable")
    }

    @Test("vectors on disk are always reportable, even with no publishable denominator")
    func orphanedBytesStillGetASection() {
        // The build this exists for: the bundled shard manifest is missing or from another
        // generation, so `SemanticShardFetcher` is nil and nothing is publishable — while the
        // user still has megabytes of now-unusable vectors on disk. Gating the section on the
        // denominator would hide the Remove button in the one state where removal is the point.
        let orphaned = report(onDisk: 40, bytes: 6_000_000, published: 0, publishedBytes: 0)
        #expect(orphaned.isAvailable, """
            A device holding 40 shards showed the "not available" row and no Remove button, because \
            this build cannot publish any. Those bytes are exactly the ones a reader would want to \
            reclaim.
            """)
    }

    @Test("the report's byte figures come from the same directory reader that removal uses")
    func diskFiguresAndRemovalAgree() throws {
        // A source check, because the alternative is a live store. `diskUsage()` must be built on
        // `volumeIDsOnDisk()` — the reader `removeAllShards()` iterates — or a screen can show a
        // count and a size for a set of files the Remove button would not delete. The first draft
        // walked the directory a second time with `.skipsHiddenFiles` and had exactly that gap.
        let source = try Self.source("FRUSExplorer/Semantic/SemanticShardStore.swift")
        let body = try #require(source.range(of: "public func diskUsage()"))
        let tail = String(source[body.upperBound...].prefix(700))
        #expect(tail.contains("volumeIDsOnDisk()"), """
            diskUsage() walks the directory itself instead of reusing volumeIDsOnDisk(). Two \
            readers with different filters can disagree about what counts as a shard, so the size \
            shown and the files removed would be different sets.
            """)
    }

    // MARK: - #926 · the download controls

    @Test("the per-volume figure is a mean, derived from the authoritative totals")
    func perVolumeIsDerived() {
        let r = report(published: 552, publishedBytes: 81_800_908)
        #expect(r.perVolumeEstimate == 81_800_908 / 552)
        // Never a stored second copy: if it were, it could disagree with the totals beside it.
        #expect(report(published: 0, publishedBytes: 0).perVolumeEstimate == 0,
                "a device with nothing publishable divided by zero")
    }

    // @MainActor since #1527 added a second test that flips this key. This one never suspends, so
    // it runs whole between the other's suspensions and restores the key before it yields.
    @Test("the off-switch default preserves today's behaviour")
    @MainActor
    func autoDownloadDefaultsOn() {
        // The switch is device-local (`SettingsKeys.autoDownloadSemanticShards`, never on
        // `SyncedPreferences`, so no CloudKit deploy) and defaults ON — a preference whose
        // INTRODUCTION stopped filling libraries that are being filled today would change behaviour
        // for people who never touched it.
        let key = SettingsKeys.autoDownloadSemanticShards
        let saved = UserDefaults.standard.object(forKey: key)
        defer {
            if let saved { UserDefaults.standard.set(saved, forKey: key) }
            else { UserDefaults.standard.removeObject(forKey: key) }
        }

        UserDefaults.standard.removeObject(forKey: key)
        #expect(AppState.automaticSemanticShardDownloads,
                "an app that has never seen the toggle stopped downloading shards")

        UserDefaults.standard.set(false, forKey: key)
        #expect(!AppState.automaticSemanticShardDownloads)
        UserDefaults.standard.set(true, forKey: key)
        #expect(AppState.automaticSemanticShardDownloads)
    }

    /// #1527, review round 1: what a Meaning search's fetch request answers, one fixture per gate.
    /// The first build read two of them — online, and the switch — at caption time; the request
    /// meets three more before those, and each one is a volume the caption would have called
    /// "downloading" while nothing downloaded: no fetcher (a shard manifest of another generation),
    /// a volume with no published file, and a fetch that already failed this session.
    ///
    /// The switch and the network are read by the synchronous `fetchSemanticShardIfNeeded`, whose
    /// answer the request returns, so those two are driven there with no suspension between setting
    /// the state and reading it (`AppState`'s path monitor could otherwise land in between). The
    /// three gates before them answer no whatever the network says. It flips the switch itself, so
    /// it lives beside the test above: that one runs whole on the main actor between this one's
    /// suspensions and puts the key back as it found it.
    @Test("A search's fetch request answers yes only when a download starts (#1527)")
    @MainActor
    func searchFetchRequestReadsEveryGate() async throws {
        let key = SettingsKeys.autoDownloadSemanticShards
        let saved = UserDefaults.standard.object(forKey: key)
        defer {
            if let saved { UserDefaults.standard.set(saved, forKey: key) }
            else { UserDefaults.standard.removeObject(forKey: key) }
        }
        await BundledSemanticVectors.prepare()
        let index = try #require(BundledSemanticVectors.index)
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("fetch-request-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = SemanticShardStore(directory: directory, provenance: index.provenance,
                                       expectedCounts: [:])
        let appState = AppState()
        UserDefaults.standard.set(true, forKey: key)

        // No fetcher: the stack booted without a shard manifest of the same generation.
        appState.semanticShardStore = store
        #expect(await appState.requestSemanticShardForSearch("frus1861") == false,
                "with no fetcher nothing can download")

        // A file:// root with nothing under it, so a fetch fails without a network request.
        let fetcher = SemanticShardFetcher(
            baseURL: directory.appendingPathComponent("published", isDirectory: true),
            expectations: ["frus1861": .init(bytes: 10, sha256: String(repeating: "0", count: 64)),
                           "frus1862": .init(bytes: 10, sha256: String(repeating: "0", count: 64)),
                           "frus1864": .init(bytes: 10, sha256: String(repeating: "0", count: 64))])
        appState.semanticShardFetcher = fetcher
        #expect(await appState.requestSemanticShardForSearch("frus1863") == false,
                "a volume with no published file cannot download")

        // A fetch that failed this session is not retried until its failures are cleared.
        await #expect(throws: SemanticShardFetcher.FetchError.self) {
            try await fetcher.fetchShard(for: "frus1862", into: store)
        }
        #expect(await fetcher.failure(for: "frus1862") != nil, "precondition: the failure is remembered")
        #expect(await appState.requestSemanticShardForSearch("frus1862") == false,
                "a volume whose fetch failed this session is not downloading")

        // The two gates the reader controls, with nothing suspending between set and read.
        appState.isOnline = false
        #expect(!appState.fetchSemanticShardIfNeeded(for: "frus1861", reason: .readerAskedForSemantics),
                "offline, nothing downloads")
        appState.isOnline = true
        UserDefaults.standard.set(false, forKey: key)
        #expect(!appState.fetchSemanticShardIfNeeded(for: "frus1861", reason: .readerAskedForSemantics),
                "with Download With Volumes off, nothing downloads")
        UserDefaults.standard.set(true, forKey: key)
        #expect(appState.fetchSemanticShardIfNeeded(for: "frus1861", reason: .readerAskedForSemantics),
                "online with the switch on, the fetch starts")

        // And through the request: a published volume with no failure, online, the switch on. Not
        // frus1861, whose fetch the line above started and which may already have failed.
        #expect(await appState.requestSemanticShardForSearch("frus1864"),
                "the request did not start the fetch every gate allows")
    }

    @Test("The off switch governs BOTH fetch reasons since 2026-09-10")
    func theSwitchGovernsBothReasons() {
        // It governed only `.volumeDownloaded` until then. `.readerAskedForSemantics` was exempt on
        // the argument that reaching it required a deliberate raise of an experimental axis — which
        // D-D removed by raising the default to 0.5 — and was kept for one day on a replacement
        // argument that measurement refuted: the lazy path does not ask for one volume, it asks for
        // every candidate volume in the rerank pool whose shard is absent, a median of 104 and up to
        // 227, ~31 MB per Related-panel open, on the one path the switch could not reach.
        for reason in [AppState.SemanticShardFetchReason.volumeDownloaded, .readerAskedForSemantics] {
            #expect(AppState.startsAutomaticShardFetch(reason: reason, automaticDownloads: true))
            #expect(!AppState.startsAutomaticShardFetch(reason: reason, automaticDownloads: false),
                    "\(reason) ignored the reader's off switch")
        }
    }

    @Test("Pressing the button is still the consent the switch withholds")
    func theManualPathIsNotGoverned() {
        // `downloadAllSemanticShards` deliberately does not consult the rule at all — #926's own
        // design treats the press as consent. This pins that the rule is not wired into it, so a
        // future tightening of the switch cannot silently disable the remedy the switch creates the
        // need for.
        let source = try? String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent()
                .appending(path: "FRUSExplorer/App/AppState.swift"),
            encoding: .utf8)
        let body = source?.components(separatedBy: "func downloadAllSemanticShards").last ?? ""
        let untilNextFunc = body.components(separatedBy: "\n    func ").first ?? ""
        #expect(!untilNextFunc.contains("startsAutomaticShardFetch"), """
            `downloadAllSemanticShards` must stay ungoverned: with the switch off it is the ONLY \
            way to get shards, and the semantic axis needs the anchor's own shard to score at all.
            """)
        #expect(untilNextFunc.contains("clearFailures"), "the parse found the wrong function body")
    }

    @Test("bulk progress is a count, and reports its own fraction safely")
    func downloadProgressIsCounted() {
        var p = AppState.SemanticShardDownloadProgress(completed: 0, total: 340, failed: 0)
        #expect(p.fraction == 0)
        p.completed = 170
        #expect(abs(p.fraction - 0.5) < 0.0001)
        // A run that found nothing to do must not divide by zero on its way to a progress view.
        let empty = AppState.SemanticShardDownloadProgress(completed: 0, total: 0, failed: 0)
        #expect(empty.fraction == 0)
    }

    @Test("a shard the store rejects is a reportable failure, not a silence")
    func storeRejectionIsDescribed() {
        // Before #900 this case was rethrown WITHOUT being recorded, so it appeared in no list and
        // — because the same dictionary is the do-not-retry gate — it re-downloaded on every
        // launch. The generation-skew case the digest check exists to catch was the one failure
        // nothing could report.
        let sentence = SemanticStorageReport.describe(
            .rejectedByStore(volumeID: "frus1861", reason: "provenanceMismatch")) ?? ""
        #expect(!sentence.isEmpty)
        #expect(!sentence.lowercased().contains("provenancemismatch"),
                "the raw enum description reached the user instead of a sentence")
    }
}

// MARK: - SemanticStorageSectionParityTests

/// Both storage hubs offer the semantic-vectors surface (#900).
///
/// ## Why this test exists at all
/// `VolumesStorageHubView` and `MacVolumesStorageHub` are ~1,850 and ~1,960 lines of hand-maintained
/// twins, and **nothing mechanically pins them together**. The repo's recorded consequence is a
/// Settings toggle that shipped on one platform and was invisible to every user of the other until
/// the owner went looking. A storage figure and a Remove button are exactly the shape of thing that
/// happens to.
///
/// The primary defence is the design — one `SemanticStorageSection` mounted by both, rather than a
/// section written twice — and this pins that arrangement rather than re-checking the copy: if a
/// later edit inlines the rows into one hub, the shared view stops being shared and this fails.
///
/// Version history:
///   1.0 — #900
@Suite("Semantic storage section parity")
struct SemanticStorageSectionParityTests {

    private static func source(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
        #expect(text.count > 1_000, "\(relativePath) is implausibly small — did it move?")
        return text
    }

    @Test("both hubs mount the shared section")
    func bothHubsMountIt() throws {
        for hub in ["FRUSExplorer/Settings/VolumesStorageHubView.swift",
                    "FRUSExplorer/Settings/MacVolumesStorageHub.swift"] {
            let text = try Self.source(hub)
            #expect(text.contains("SemanticStorageSection()"), """
                \(hub) does not mount SemanticStorageSection. These two files are hand-maintained \
                twins with no other mechanism keeping them in step, and a storage figure plus a \
                Remove button visible on one platform and absent on the other is the defect this \
                repo has already shipped once.
                """)
        }
    }

    @Test("the section's copy lives in one place, not in either hub")
    func hubsDoNotSpellTheCopyThemselves() throws {
        // The anti-drift property. If a hub starts writing its own vector strings, the two
        // platforms can describe the same bytes differently — which is the failure the shared view
        // exists to make impossible.
        for hub in ["FRUSExplorer/Settings/VolumesStorageHubView.swift",
                    "FRUSExplorer/Settings/MacVolumesStorageHub.swift"] {
            let text = try Self.source(hub)
            #expect(!text.contains("settings.vectors."), """
                \(hub) spells a semantic-vectors string itself. Every one of them belongs to \
                SemanticStorageSection or SemanticStorageReport, so the two hubs cannot word the \
                same fact differently.
                """)
        }
    }

    // MARK: - #926's refusal survives the corpus-wide button (W-19 row L-6)

    private static func appSource(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    @Test("Only the manual settings button reaches the whole corpus")
    func entireCorpusScopeIsManualOnly() throws {
        // L-6 added a corpus-wide sweep. #926 refused to let a corpus-wide NUMBER reach any
        // automatic path or default count, because "published − onDisk" tells a twelve-volume
        // library it is missing 544. A default parameter is easy to widen later by accident, so the
        // guarantee is pinned by location: `.entireCorpus` may appear in exactly one file, the
        // settings section where a button states its own cost before it runs.
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" } ?? []
        #expect(files.count > 100, "the sweep found almost nothing — it is not scanning the app")

        var offenders: [String] = []
        for file in files {
            // The CALL form, not the declaration: `AppState` necessarily declares the case and
            // documents it, which is not a use.
            guard let source = try? String(contentsOf: file, encoding: .utf8),
                  source.contains("scope: .entireCorpus") else { continue }
            if file.lastPathComponent != "SemanticStorageSection.swift" {
                offenders.append(file.lastPathComponent)
            }
        }
        #expect(offenders.isEmpty,
                "corpus-wide shard fetching leaked out of the manual button into: \(offenders)")
    }

    @Test("The scope defaults to downloaded volumes, so every existing caller is unchanged")
    func scopeDefaultsToDownloadedVolumesOnly() throws {
        let source = try Self.appSource("FRUSExplorer/App/AppState.swift")
        // Both entry points must carry the default. Without it, adding the parameter would have
        // silently changed what the automatic paths and the shipped count mean.
        #expect(source.contains("scope: SemanticShardScope = .downloadedVolumesOnly"),
                "semanticShardsAwaitingDownload must default to the shipped scope")
        #expect(source.contains("func downloadAllSemanticShards(scope: SemanticShardScope = .downloadedVolumesOnly,"),
                "downloadAllSemanticShards must default to the shipped scope")
    }
}
