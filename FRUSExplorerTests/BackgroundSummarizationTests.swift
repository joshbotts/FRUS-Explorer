// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftData
@testable import FRUSExplorer

// MARK: - Fixture Helpers

private func makeManifestEntry(
    volumeId: String,
    subseries: String = "1969-76",
    earliest: String? = "1969-01-01",
    latest: String? = "1976-12-31"
) -> VolumeManifestEntry {
    VolumeManifestEntry(
        volumeId: volumeId,
        filename: "\(volumeId).xml",
        subseries: subseries,
        title: "Volume \(volumeId)",
        dateRange: DateRange(earliest: earliest, latest: latest),
        publicationDate: "2000",
        status: .published,
        editors: [],
        generalEditor: nil,
        sizeBytes: 0,
        tags: []
    )
}

private func makeService(container: ModelContainer) async -> BackgroundSummarizationService {
    let summarizationService = SummarizationService(modelContainer: container)
    let progress = await BackgroundSummarizationProgress()
    return BackgroundSummarizationService(
        summarizationService: summarizationService,
        modelContainer: container,
        progress: progress
    )
}

// MARK: - BackgroundSummarizationTests

struct BackgroundSummarizationTests {

    // MARK: - ScopeResolutionTest

    @Test("ScopeResolutionTest: volume scope resolves to correct single volumeId")
    func scopeResolutionVolume() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)

        let entries = [
            makeManifestEntry(volumeId: "vol1", subseries: "1969-76"),
            makeManifestEntry(volumeId: "vol2", subseries: "1969-76"),
            makeManifestEntry(volumeId: "vol3", subseries: "1977-80"),
        ]
        let downloaded: Set<String> = ["vol1", "vol2", "vol3"]

        let resolved = await service.resolvedVolumeIds(
            for: .volume(volumeId: "vol1"),
            in: entries,
            downloadedVolumeIds: downloaded
        )
        #expect(resolved == ["vol1"])
    }

    @Test("ScopeResolutionTest: subseries scope returns only downloaded volumes in that subseries")
    func scopeResolutionSubseries() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)

        let entries = [
            makeManifestEntry(volumeId: "vol1", subseries: "1969-76"),
            makeManifestEntry(volumeId: "vol2", subseries: "1969-76"),
            makeManifestEntry(volumeId: "vol3", subseries: "1977-80"),
        ]
        // vol3 is not downloaded
        let downloaded: Set<String> = ["vol1", "vol2"]

        let resolved = await service.resolvedVolumeIds(
            for: .subseries(subseries: "1969-76"),
            in: entries,
            downloadedVolumeIds: downloaded
        )
        #expect(Set(resolved) == Set(["vol1", "vol2"]))
        #expect(!resolved.contains("vol3"))
    }

    @Test("ScopeResolutionTest: dateRange scope returns volumes whose range overlaps")
    func scopeResolutionDateRange() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)

        let entries = [
            makeManifestEntry(volumeId: "vol1", earliest: "1969-01-01", latest: "1972-12-31"),
            makeManifestEntry(volumeId: "vol2", earliest: "1973-01-01", latest: "1976-12-31"),
            makeManifestEntry(volumeId: "vol3", earliest: "1980-01-01", latest: "1984-12-31"),
        ]
        let downloaded: Set<String> = ["vol1", "vol2", "vol3"]

        // Scope covers 1969–1973, should include vol1 and vol2 but not vol3
        let resolved = await service.resolvedVolumeIds(
            for: .dateRange(earliest: "1969-01-01", latest: "1973-06-01"),
            in: entries,
            downloadedVolumeIds: downloaded
        )
        #expect(Set(resolved) == Set(["vol1", "vol2"]))
        #expect(!resolved.contains("vol3"))
    }

    /// The reader types years. Until L174 a run left out every volume that begins in the last of them, since "1962-01-01"
    /// sorts after "1962" (the owner's answer 811).
    @Test("ScopeResolutionTest: a range of years takes the volumes that begin in its last year, and ends where it says", arguments: [
        ("1962", "1962", ["begins", "through"]), ("1961", "1962", ["begins", "through", "ends"]),
        ("1963", "1970", ["begins", "through"]), ("1961", "1961", ["through", "ends"]),
        ("1900", "1960", []), ("1965", "1970", []), ("1962-06-01", "1962-06-30", ["begins", "through"]), ("1962", "", []),
    ])
    func scopeResolutionYears(earliest: String, latest: String, expected: [String]) async throws {
        let service = await makeService(container: try ModelContainer.makeTestContainer())
        let entries = [
            makeManifestEntry(volumeId: "begins", earliest: "1962-01-01T00:00:00-05:00", latest: "1963-12-31T23:59:59-05:00"),
            makeManifestEntry(volumeId: "through", earliest: "1961-01-01T00:00:00-05:00", latest: "1963-12-31T23:59:59-05:00"),
            makeManifestEntry(volumeId: "ends", earliest: "1961-01-01T00:00:00-05:00", latest: "1961-12-31T23:59:59-05:00"),
        ]
        let resolved = await service.resolvedVolumeIds(
            for: .dateRange(earliest: earliest, latest: latest), in: entries,
            downloadedVolumeIds: ["begins", "through", "ends"])
        #expect(Set(resolved) == Set(expected))
    }

    /// The four volumes of the bundled catalog that begin in 1962, each left out of a run for that year until L174.
    @Test("ScopeResolutionTest: a run for 1962 takes the four volumes that begin in 1962")
    func scopeResolution1962() async throws {
        let service = await makeService(container: try ModelContainer.makeTestContainer())
        let entries = await ManifestStore().bundledEntries
        let resolved = await service.resolvedVolumeIds(for: .dateRange(earliest: "1962", latest: "1962"), in: entries,
                                                       downloadedVolumeIds: Set(entries.map(\.volumeId)))
        #expect(Set(["frus1961-63v02", "frus1961-63v11", "frus1961-63v15", "frus1961-63v18"]).isSubset(of: resolved))
        #expect(!resolved.contains("frus1964-68v01") && !resolved.contains("frus1958-60v01"))
    }

    @Test("ScopeResolutionTest: customScope resolves to its member volumes intersected with downloaded")
    func scopeResolutionCustomScope() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)

        let entries = [
            makeManifestEntry(volumeId: "vol1", subseries: "1969-76"),
            makeManifestEntry(volumeId: "vol2", subseries: "1977-80"),
            makeManifestEntry(volumeId: "vol3", subseries: "1981-88"),
        ]
        // The scope names vol1 and vol3, but only vol1 is downloaded (vol3 is not).
        let downloaded: Set<String> = ["vol1", "vol2"]

        let resolved = await service.resolvedVolumeIds(
            for: .customScope(volumeIds: ["vol1", "vol3"]),
            in: entries,
            downloadedVolumeIds: downloaded
        )
        // Only the downloaded member survives; vol2 (downloaded but not in scope) is excluded,
        // vol3 (in scope but not downloaded) is dropped.
        #expect(resolved == ["vol1"])
    }

    @Test("ScopeResolutionTest: an all-un-downloaded customScope resolves to nothing (no whole-corpus inversion)")
    func scopeResolutionCustomScopeAllUndownloaded() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)

        let entries = [makeManifestEntry(volumeId: "vol1"), makeManifestEntry(volumeId: "vol2")]
        let resolved = await service.resolvedVolumeIds(
            for: .customScope(volumeIds: ["vol9"]),
            in: entries,
            downloadedVolumeIds: ["vol1", "vol2"]
        )
        #expect(resolved.isEmpty)
    }

    // MARK: - A working corpus (L65)

    @Test("ScopeResolutionTest: a working corpus resolves to the downloaded volumes its keys name")
    func scopeResolutionWorkingCorpus() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)
        let scope = SummarizationScope.workingCorpus(documentKeys: ["vol1/d1", "vol1/d2", "vol3/d4", "vol9/d1"])
        let resolved = await service.resolvedVolumeIds(
            for: scope,
            in: [makeManifestEntry(volumeId: "vol1"), makeManifestEntry(volumeId: "vol2")],
            downloadedVolumeIds: ["vol1", "vol2", "vol3"]
        )
        // vol2 is downloaded and named by no key; vol9 is named and not downloaded. Neither is read.
        #expect(Set(resolved) == ["vol1", "vol3"])
    }

    /// L65 (decision 266): the run's filter holds it to the corpus's documents. Before `SummarizationScope.memberKeys`
    /// the two filters switched over the scope with a `default:`, which a new kind of scope carrying keys would have
    /// fallen through: every document of each volume it named would have been summarized.
    @Test("A run over a working corpus summarizes its documents in downloaded volumes, and no other")
    func runIsHeldToTheCorpus() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSBatchCorpusL65-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("vol1.xml")
        try Data(PrintedFormFixture.volumeXML.utf8).write(to: url)

        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)
        let provider = RecordingSummarizationProvider()
        let prompt = SummarizationPrompt(name: "L65", promptText: "Summarize: {{DOCUMENT}}", isStandard: false)
        let outcome = await service.processBackgroundBatch(
            scope: .workingCorpus(documentKeys: ["vol1/d1", "vol1/d3", "vol9/d2"]),
            snapshot: SummarizationPromptSnapshot(from: prompt), promptId: prompt.id, provider: provider,
            downloadedVolumeURLs: ["vol1": url], manifestEntries: [], activeProjectId: nil,
            maxDocuments: 10, perDocumentDelay: .zero)
        #expect(outcome.processed == 2, "d2 of vol1 is not in the corpus, and vol9 is not on the device")
        #expect(outcome.scopeComplete)
        #expect(Set(await provider.documents) == ["vol1/d1", "vol1/d3"])
    }

    // MARK: - The completion notice (CI fix, 2026-11-29)

    /// The service posts its completion notice everywhere but a unit test's host, which is this suite's. There
    /// `runIsHeldToTheCorpus`, the one test whose run notifies, awaited the simulator's notification daemon, which on
    /// CI's runner held it 2 to 18 minutes after its last summary and once past its 20-minute allowance (2026-11-29).
    /// A UI test's app is launched without `XCTestConfigurationFilePath`, so it posts.
    @Test("The completion notice is posted in the app, and not in a unit test's host")
    func theCompletionNoticeStaysOffTheNotificationCenterInATestHost() {
        #expect(BackgroundSummarizationService.postsNotifications([:]), "the app a reader launches")
        #expect(BackgroundSummarizationService.postsNotifications(["FRUS_UI_TEST_MODE": "1"]), "a UI test's app")
        #expect(!BackgroundSummarizationService.postsNotifications(
            ["XCTestConfigurationFilePath": "/tmp/run.xctestconfiguration"]))
        #expect(!BackgroundSummarizationService.postsNotifications(ProcessInfo.processInfo.environment),
                "this suite runs in a unit test's host, whose runs must not wait on the notification daemon")
    }

    // MARK: - SkipExistingTest

    @Test("SkipExistingTest: shouldSkip returns true when summary exists for document + prompt")
    func skipExistingReturnsTrueWhenSummaryExists() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)
        let context = ModelContext(container)

        let promptId = UUID()
        let summary = GeneratedSummary(
            documentId: "d1",
            volumeId: "vol1",
            promptId: promptId,
            responseText: "Existing summary.",
            wasChunked: false
        )
        context.insert(summary)
        try context.save()

        let shouldSkip = await service.shouldSkip(
            volumeId: "vol1",
            documentId: "d1",
            promptId: promptId,
            context: context
        )
        #expect(shouldSkip == true)
    }

    @Test("SkipExistingTest: shouldSkip returns false when no summary exists")
    func skipExistingReturnsFalseWhenNoSummaryExists() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)
        let context = ModelContext(container)

        let shouldSkip = await service.shouldSkip(
            volumeId: "vol1",
            documentId: "d99",
            promptId: UUID(),
            context: context
        )
        #expect(shouldSkip == false)
    }

    // MARK: - RateLimitRetryTest

    @Test("RateLimitRetryTest: withRetry calls operation up to maxAttempts; succeeds when operation eventually succeeds")
    func rateLimitRetryEventuallySucceeds() async throws {
        let container = try ModelContainer.makeTestContainer()
        let service = await makeService(container: container)

        let provider = RetryTestProvider(failCount: 2, successText: "Retried summary.")

        // withRetry is internal — call it directly with a zero-delay override (maxAttempts only)
        // We override with maxAttempts=3 (2 failures + 1 success) and a 0-ns base delay
        // by passing a custom operation that delegates to the provider.
        let result: SummarizationResult = try await service.withRetry(
            maxAttempts: 3,
            baseDelayNanoseconds: 0
        ) {
            try await provider.summarize(
                request: SummarizationRequest(
                    documentId: "d1", volumeId: "vol1",
                    chunks: ["Test content."], isSynthesisPass: false
                ),
                prompt: SummarizationPromptSnapshot(
                    id: UUID(),
                    promptText: "Summarize: {{DOCUMENT}}",
                    responseFormat: .general
                )
            )
        }

        let callCount = await provider.callCount
        #expect(callCount == 3)
        #expect(result.text == "Retried summary.")
    }

    // MARK: - CompletionNotificationTest

    @Test("CompletionNotificationTest: progress state reaches .completed after empty scope")
    func completionStateReachedAfterEmptyScope() async throws {
        let container = try ModelContainer.makeTestContainer()
        let progress = await BackgroundSummarizationProgress()
        let summarizationService = SummarizationService(modelContainer: container)
        let service = BackgroundSummarizationService(
            summarizationService: summarizationService,
            modelContainer: container,
            progress: progress
        )

        let prompt = SummarizationPrompt(
            name: "Test",
            promptText: "Summarize: {{DOCUMENT}}",
            isStandard: false
        )

        // Scope that resolves to no downloaded volumes → completes immediately with 0
        await service.start(
            scope: .volume(volumeId: "nonexistent"),
            promptSnapshot: SummarizationPromptSnapshot(from: prompt),
            provider: MockSummarizationProvider(),
            concurrencyLimit: 1,
            downloadedVolumeURLs: [:],
            manifestEntries: [],
            activeProjectId: nil
        )

        // Wait for the run to end, not for a fixed time. It publishes `.running` and then `.completed`, each by a hop
        // to the main actor. A fixed 0.1 s wait failed on CI's first full run (2026-11-26, on a three-core runner): the
        // run had logged that it was stopping, and the state was still `.running`.
        let state = try await Self.endState(of: progress, within: .seconds(10))
        if case .completed(let tally) = state {
            #expect(tally.succeeded == 0)
            #expect(tally.attemptable == 0)
        } else {
            Issue.record("Expected .completed, got \(state)")
        }
    }

    /// The first state `progress` reaches that ends a run (`.completed`, `.cancelled` or `.failed`), or the state it
    /// is in when `timeout` runs out. The timeout bounds a hang and does not set the pace: the wait ends as soon as
    /// the run does.
    private static func endState(
        of progress: BackgroundSummarizationProgress,
        within timeout: Duration
    ) async throws -> BackgroundSummarizationState {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while true {
            let state = await progress.state
            switch state {
            case .completed, .cancelled, .failed:
                return state
            case .idle, .running:
                if clock.now >= deadline { return state }
                try await Task.sleep(for: .milliseconds(10))
            }
        }
    }
}

// MARK: - RetryTestProvider

/// Mock provider that fails `failCount` times with a generic error, then succeeds.
private actor RetryTestProvider: SummarizationProvider {
    var isAvailable: Bool = true
    var contextWindowTokenLimit: Int = 3_072

    private(set) var callCount: Int = 0
    private let failCount: Int
    private let successText: String

    init(failCount: Int, successText: String) {
        self.failCount = failCount
        self.successText = successText
    }

    func summarize(
        request: SummarizationRequest,
        prompt: SummarizationPromptSnapshot
    ) async throws -> SummarizationResult {
        callCount += 1
        if callCount <= failCount {
            throw RetryTestError.simulatedFailure
        }
        return SummarizationResult(
            text: successText,
            responseFormat: prompt.responseFormat,
            wasChunked: false
        )
    }
}

private enum RetryTestError: Error {
    case simulatedFailure
}

// MARK: - RecordingSummarizationProvider

/// A provider that summarizes every document it is sent, and records which (L65).
private actor RecordingSummarizationProvider: SummarizationProvider {
    var isAvailable: Bool = true
    var contextWindowTokenLimit: Int = 3_072
    /// The `"volumeId/documentId"` key of each document sent, in order.
    private(set) var documents: [String] = []

    func summarize(
        request: SummarizationRequest,
        prompt: SummarizationPromptSnapshot
    ) async throws -> SummarizationResult {
        documents.append("\(request.volumeId)/\(request.documentId)")
        return SummarizationResult(text: "A summary.", responseFormat: .general, wasChunked: false)
    }
}

// MARK: - MockSummarizationProvider (re-exported for this test file)

private actor MockSummarizationProvider: SummarizationProvider {
    var isAvailable: Bool = true
    var contextWindowTokenLimit: Int = 3_072

    func summarize(
        request: SummarizationRequest,
        prompt: SummarizationPromptSnapshot
    ) async throws -> SummarizationResult {
        return SummarizationResult(text: "Mock.", responseFormat: .general, wasChunked: false)
    }
}
