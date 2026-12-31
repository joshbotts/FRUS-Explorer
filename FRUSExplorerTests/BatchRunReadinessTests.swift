// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import FoundationModels
import Testing
@testable import FRUSExplorer

// MARK: - BatchRunReadinessTests

/// Tests the batch-run Start gate (S-3c).
///
/// The gate this replaces was a boolean that checked a *subset* of what the start path actually
/// required, so Start could be live and do nothing. These pin every precondition, and the order
/// they are reported in — a reader sent to fix a scope picker when the real problem is that the
/// device cannot summarize at all has been sent to waste their time.
struct BatchRunReadinessTests {

    /// A run that can start: every precondition satisfied.
    private func ready(scope: ScopeType = .volume) -> BatchRunReadiness {
        BatchRunReadiness(
            model: .available,
            serviceAvailable: true,
            downloadManagerAvailable: true,
            promptCount: 3,
            selectedPromptExists: true,
            downloadedVolumeCount: 12,
            scopeType: scope,
            scopeSelectionComplete: true,
            customScopeDownloadedCount: 4,
            workingCorpusDownloadedCount: 7
        )
    }

    @Test("A fully configured run can start")
    func happyPath() {
        #expect(ready().canStart)
        #expect(ready().blocker == nil)
    }

    // MARK: - The bug this replaces

    /// The regression that motivated the rewrite. The old gate checked `selectedPromptId != nil`;
    /// the start path additionally required the id to still *resolve*. Deleting the selected
    /// prompt — from the very same Settings screen — left Start enabled and inert.
    @Test("A deleted prompt blocks Start instead of leaving it live and inert")
    func deletedPromptBlocksStart() {
        var r = ready()
        r.selectedPromptExists = false
        #expect(!r.canStart)
        #expect(r.blocker == .promptMissing)
    }

    /// The other two preconditions the start path guarded and the old gate did not.
    @Test("A missing service or download manager blocks Start")
    func infrastructureBlocksStart() {
        var noService = ready()
        noService.serviceAvailable = false
        #expect(noService.blocker == .notReady)

        var noDownloads = ready()
        noDownloads.downloadManagerAvailable = false
        #expect(noDownloads.blocker == .notReady)
    }

    // MARK: - Each obstacle

    /// L20 (#1920, HCD-5): the blocker carries why, whichever reason it is.
    @Test("An unavailable model blocks Start, for each reason", arguments: [
        AppleIntelligenceAvailability.notEligible, .notEnabled, .modelNotReady])
    func modelUnavailable(reason: AppleIntelligenceAvailability) {
        var r = ready()
        r.model = reason
        #expect(r.blocker == .modelUnavailable(reason))
    }

    @Test("No prompts blocks Start")
    func noPrompts() {
        var r = ready()
        r.promptCount = 0
        r.selectedPromptExists = false
        #expect(r.blocker == .noPrompts)
    }

    /// Summarization reads volume text, so an empty library cannot run anything — worth saying
    /// before the reader fills in a scope that could never match.
    @Test("Nothing downloaded blocks Start")
    func nothingDownloaded() {
        var r = ready()
        r.downloadedVolumeCount = 0
        #expect(r.blocker == .nothingDownloaded)
    }

    @Test("An unfilled scope blocks Start and names the scope kind",
          arguments: [ScopeType.volume, .subseries, .userTag, .savedSearch, .dateRange, .workingCorpus])
    func incompleteScope(scope: ScopeType) {
        var r = ready(scope: scope)
        r.scopeSelectionComplete = false
        #expect(r.blocker == .scopeIncomplete(scope))
        #expect(!r.blocker!.reason.isEmpty)
    }

    /// A scope may legitimately name volumes that are not downloaded (#258 §8-Q1(a)). One with
    /// *none* downloaded would enumerate nothing, so it is blocked — and distinguished from a
    /// scope that simply has not been chosen yet.
    @Test("A chosen scope with no downloaded members is blocked, and distinctly")
    func customScopeNotDownloaded() {
        var chosen = ready(scope: .customScope)
        chosen.customScopeDownloadedCount = 0
        #expect(chosen.blocker == .customScopeNotDownloaded)

        var unchosen = ready(scope: .customScope)
        unchosen.scopeSelectionComplete = false
        unchosen.customScopeDownloadedCount = 0
        #expect(unchosen.blocker == .scopeIncomplete(.customScope))
    }

    /// L65 (decision 266): a corpus may name documents in volumes this device has not downloaded, and a run reads
    /// each volume's file, never the index. A corpus with none of its documents in a downloaded volume would summarize
    /// nothing, so it is refused, as a volume scope with none downloaded is, and told apart from one not yet chosen.
    @Test("A working corpus none of whose documents is in a downloaded volume is blocked, and distinctly")
    func workingCorpusNotDownloaded() {
        let chosen = ready(scope: .workingCorpus)
        #expect(chosen.canStart, "control: a corpus with documents in downloaded volumes can start")

        var noneDownloaded = chosen
        noneDownloaded.workingCorpusDownloadedCount = 0
        #expect(noneDownloaded.blocker == .workingCorpusNotDownloaded)
        #expect(noneDownloaded.blocker?.reason.contains("download") == true)
        // A volume scope's downloads say nothing of a corpus's.
        noneDownloaded.customScopeDownloadedCount = 12
        #expect(noneDownloaded.blocker == .workingCorpusNotDownloaded)

        var unchosen = chosen
        unchosen.scopeSelectionComplete = false
        unchosen.workingCorpusDownloadedCount = 0
        #expect(unchosen.blocker == .scopeIncomplete(.workingCorpus))

        // Nothing downloaded at all is the more fundamental obstacle, and is said first.
        var nothing = noneDownloaded
        nothing.downloadedVolumeCount = 0
        #expect(nothing.blocker == .nothingDownloaded)
    }

    @Test("A corpus's documents in downloaded volumes are counted by their volumes")
    func documentsInDownloadedVolumes() {
        let keys = ["frus1961-63v14/d1", "frus1961-63v14/d2", "frus1961-63v15/d9", "frus1969-76v01/d3", "no-slash"]
        #expect(BatchRunReadiness.documentsInDownloadedVolumes(keys, downloadedVolumeIds: ["frus1961-63v14"]) == 2)
        #expect(BatchRunReadiness.documentsInDownloadedVolumes(
            keys, downloadedVolumeIds: ["frus1961-63v14", "frus1961-63v15", "frus1969-76v01"]) == 4,
            "a key with no volume is not counted")
        #expect(BatchRunReadiness.documentsInDownloadedVolumes(keys, downloadedVolumeIds: []) == 0)
        // A volume id that is a prefix of another names only itself.
        #expect(BatchRunReadiness.documentsInDownloadedVolumes(["frus1961-63v1/d1"],
                                                               downloadedVolumeIds: ["frus1961-63v14"]) == 0)
    }

    // MARK: - Ordering

    /// When several things are wrong at once, the reader is told the most fundamental one. Being
    /// sent to pick a volume on a device that cannot summarize at all is worse than no message.
    @Test("The most fundamental obstacle is reported first")
    func ordering() {
        var everythingWrong = ready()
        everythingWrong.model = .notEnabled
        everythingWrong.serviceAvailable = false
        everythingWrong.promptCount = 0
        everythingWrong.selectedPromptExists = false
        everythingWrong.downloadedVolumeCount = 0
        everythingWrong.scopeSelectionComplete = false
        #expect(everythingWrong.blocker == .modelUnavailable(.notEnabled))

        var noModelProblem = everythingWrong
        noModelProblem.model = .available
        #expect(noModelProblem.blocker == .notReady)

        var ready2 = noModelProblem
        ready2.serviceAvailable = true
        #expect(ready2.blocker == .noPrompts)
    }

    // MARK: - Copy

    /// Every blocker has to say something, or the footer renders blank and the reader is back to a
    /// silently dimmed button.
    @Test("Every blocker carries a non-empty reason")
    func everyBlockerExplains() {
        let all: [BatchRunBlocker] = [
            .modelUnavailable(.notEligible), .modelUnavailable(.notEnabled), .modelUnavailable(.modelNotReady),
            .notReady, .noPrompts, .promptMissing, .nothingDownloaded,
            .customScopeNotDownloaded, .workingCorpusNotDownloaded,
        ] + ScopeType.allCases.map { BatchRunBlocker.scopeIncomplete($0) }
        for blocker in all {
            #expect(!blocker.reason.isEmpty, "no reason for \(blocker)")
        }
    }

    /// The scope reasons have to differ from one another — a single generic "choose a scope" would
    /// leave a reader hunting for which of six pickers is the empty one.
    @Test("Each scope kind gets its own sentence")
    func scopeReasonsAreDistinct() {
        let reasons = ScopeType.allCases.map { BatchRunBlocker.scopeIncomplete($0).reason }
        #expect(Set(reasons).count == ScopeType.allCases.count)
    }
}

// MARK: - AppleIntelligenceAvailabilityTests (L20, #1920, HCD-5)

/// Why Apple Intelligence cannot summarize, said at the seven surfaces that said only "not available on
/// this device" (L20, #1920, HCD-5): an eligible device with Apple Intelligence switched off, or its model
/// still downloading, was told the same as one that cannot run it.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-5): initial implementation
@Suite("Apple Intelligence: why it cannot summarize, at the seven surfaces that say so (#1920)")
struct AppleIntelligenceAvailabilityTests {

    @Test("The system's availability maps to the four cases")
    func mapping() {
        #expect(AppleIntelligenceAvailability(.available) == .available)
        #expect(AppleIntelligenceAvailability(.unavailable(.appleIntelligenceNotEnabled)) == .notEnabled)
        #expect(AppleIntelligenceAvailability(.unavailable(.modelNotReady)) == .modelNotReady)
        #expect(AppleIntelligenceAvailability(.unavailable(.deviceNotEligible)) == .notEligible)
        #expect(AppleIntelligenceAvailability.available.isAvailable)
        #expect(!AppleIntelligenceAvailability.notEnabled.isAvailable)
        #expect(!AppleIntelligenceAvailability.modelNotReady.isAvailable)
        #expect(!AppleIntelligenceAvailability.notEligible.isAvailable)
    }

    @Test("A device that cannot run it keeps the surface's own sentence; switched off says where to turn it on; not ready says to try later")
    func sentences() {
        let own = "Apple Intelligence is not available on this device."
        let after = "Summaries from your other devices still appear here via iCloud."
        #expect(AppleIntelligenceAvailability.notEligible.unavailableSentence(notEligible: own, consequence: after) == own)
        #expect(AppleIntelligenceAvailability.available.unavailableSentence(notEligible: own) == own)

        let off = AppleIntelligenceAvailability.notEnabled.unavailableSentence(notEligible: own, consequence: after)
        #expect(off.contains("Apple Intelligence & Siri"), "\(off)")
        #expect(off.contains("turned off"), "\(off)")
        #expect(off.hasSuffix(" " + after), "\(off)")
        #expect(!off.contains("not available on this device"), "\(off)")

        let waiting = AppleIntelligenceAvailability.modelNotReady.unavailableSentence(notEligible: own)
        #expect(waiting.contains("Try again later."), "\(waiting)")
        #expect(waiting == AppleIntelligenceAvailability.modelNotReadySentence)
    }

    @Test("A batch run's blocker says why")
    func batchBlocker() {
        #expect(BatchRunBlocker.modelUnavailable(.notEligible).reason
                == "Apple Intelligence isn’t available on this device, so summaries can’t be generated here.")
        #expect(BatchRunBlocker.modelUnavailable(.notEnabled).reason == AppleIntelligenceAvailability.notEnabledSentence)
        #expect(BatchRunBlocker.modelUnavailable(.modelNotReady).reason == AppleIntelligenceAvailability.modelNotReadySentence)
    }

    /// The seven sites the review lists, each read where it is: each passes its own sentence to the
    /// helper as the not-eligible case, so none can say "not available" alone again.
    @Test("Each of the seven surfaces takes its sentence from the helper")
    func theSevenSites() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer")
        let sites: [(file: String, key: String)] = [
            ("DocumentView/ResearchRailView.swift", "panel.summary.unavailable"),
            ("App/SupportingViews.swift", "summary.unavailable.explanation"),
            ("Settings/SettingsView.swift", "settings.summarization.availability.unavailable"),
            ("Settings/FRUSSettingsView.swift", "settings.summarization.availability.unavailable"),
            ("Summarization/BatchRunReadiness.swift", "bg.summarizer.blocked.model"),
            ("Summarization/SummarizationModels.swift", "summ.error.unavailable"),
            ("Collections/CollectionEntryInspector.swift", "collection.inspector.headnote.regen.unavailable"),
        ]
        for site in sites {
            let source = try String(contentsOf: app.appendingPathComponent(site.file), encoding: .utf8)
            let call = try Regex(#"unavailableSentence\(\s*notEligible:\s*String\(\s*localized:\s*""#
                                 + site.key + "\"")
            #expect(source.ranges(of: call).count == 1,
                    "\(site.file) does not pass \(site.key) to AppleIntelligenceAvailability's sentence")
        }
    }
}

// MARK: - BatchSavedSearchTests

/// A batch run over a saved search takes its first 10,000 results, and the form says so where there are more (row L172, the
/// owner's answer 789). Until then the form showed the search's words alone, and nothing said that a run stopped there.
@MainActor
struct BatchSavedSearchTests {

    @Test("A search with more results than a run takes says how many it takes and how many there are; one with fewer says nothing")
    func theLine() {
        let locale = Locale(identifier: "en_US")
        #expect(BatchSavedSearch.cutLine(total: 19_342, locale: locale)
                == "Summarizes the first 10,000 of this search’s 19,342 results.")
        #expect(BatchSavedSearch.cutLine(total: 10_001, locale: locale)
                == "Summarizes the first 10,000 of this search’s 10,001 results.")
        #expect(BatchSavedSearch.cutLine(total: 10_000, locale: locale) == nil)
        #expect(BatchSavedSearch.cutLine(total: 0, locale: locale) == nil)
    }

    @Test("The count is the index's, of the match the run asks for, and a cancelled one gives no number")
    func theCount() async throws {
        try await PrintedFormFixture.withIndex { _, search in
            for (words, finds) in [("treaty", true), ("zanzibar", false)] {
                let parameters = SearchParameters(keywords: words)
                let results = try await search.search(parameters: parameters, limit: BatchSavedSearch.limit)
                let total = await BatchSavedSearch.total(of: parameters, in: search)
                #expect(total == results.count && results.isEmpty == !finds, "\(words): \(results.count)")
            }
            #expect(await BatchSavedSearch.total(of: SearchParameters(keywords: "treaty"), in: nil) == nil)
            let cancelled = Task {
                try? await Task.sleep(for: .seconds(60))
                return await BatchSavedSearch.total(of: SearchParameters(keywords: "treaty"), in: search)
            }
            cancelled.cancel()
            #expect(await cancelled.value == nil, "another search was chosen, and the first one's number came all the same")
        }
    }

    /// The form's source: one limit for the run and the line, and one count for each search chosen.
    @Test("The run and the line read one limit, and the form counts a search when it is chosen")
    func theForm() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let form = try String(contentsOf: root.appendingPathComponent(
            "FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift"), encoding: .utf8)
        #expect(form.contains("limit: BatchSavedSearch.limit)"), "the run takes its limit from somewhere else")
        #expect(!form.contains("10_000"), "the form has a limit of its own")
        #expect(form.contains(".task(id: selectedSavedSearchId) { await countSelectedSearch() }"))
        #expect(form.contains("if let total = savedSearchTotal, let line = BatchSavedSearch.cutLine(total: total) {"))
    }

    /// A search that couldn't be run was a scope of no documents, so a run began over none of them, and ended with "Nothing to
    /// summarize" (row L210). The form is SwiftUI state with no seam, so its order is read here; the words are Search's own.
    @Test("A saved search that can't be run is said, and no run starts")
    func aSearchThatFailsStartsNothing() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let form = try String(contentsOf: root.appendingPathComponent(
            "FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift"), encoding: .utf8)
        #expect(!form.contains("try? await searchService.search("), "a search that fails is taken for one that finds nothing")
        let asked = try #require(form.range(of: "scope = try await buildScope()"))
        let said = try #require(form.range(of: "notStarted = savedSearchFailure(error)\n                return\n", range: asked.upperBound..<form.endIndex),
                                "the form goes on to the run after a search that failed")
        // The run is kept for the background before it starts, so that a search that failed can't start one there either.
        let kept = try #require(form.range(of: "BackgroundSummarizationRequestStore.save(", range: asked.upperBound..<form.endIndex), "the run moved")
        let run = try #require(form.range(of: "await service.start(", range: asked.upperBound..<form.endIndex), "the run moved")
        #expect(said.upperBound <= kept.lowerBound && kept.upperBound <= run.lowerBound)
        #expect(form.contains("} else if !isRunning, let notStarted {"), "nothing says why the run didn't start")
    }
}
