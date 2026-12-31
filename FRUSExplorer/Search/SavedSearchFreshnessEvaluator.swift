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

import Foundation
import SwiftData

// MARK: - SavedSearchFreshnessEvaluator

/// Decides whether a saved search has new results since it was last run (W-5 / #266).
///
/// ## The verdict is a count, not a guess
/// The delta is `searchCount(now) − matchCountAtLastRun` — both EXACT, uncapped counts
/// (`SearchService.searchCount` runs the same match expressions and filters as the search
/// itself), which is what makes the "+N since last run" caption safe to print. There is no
/// result-cap floor anywhere in the arithmetic.
///
/// ## What yields no badge, and why
/// - **Never run** (`freshness` nil, or no `lastRunAt`): a baseline that never existed cannot
///   have grown. No badge, and nothing is invented.
/// - **Run without a count** (a sidebar hand-off stamped `lastRunAt` with a nil baseline):
///   the evaluator BACKFILLS the baseline with the current count — writing it into the
///   record without advancing `lastRunAt` — and shows no badge this cycle. The next
///   evaluation has a baseline to compare against.
/// - **Counted the other way** (#2210): a search by person is counted by the person found in the index, and a baseline
///   taken by the number or the volume's id it was saved with, as 1.0 and 1.1 took every one, is backfilled too.
/// - **The person can't be counted on this device** (#2210): its index hasn't gathered its people yet, or none of its
///   volumes names them. No count is taken, and the mark stays as it was for the reader's other devices.
/// - **The index can't tell which front matter to leave out** (row L170): a *Documents only* search on an index from before
///   version 81, which the update makes again. No count is taken until it has.
/// - **No count of this device's own since the last run** (#2264): each device counts only the volumes it holds, so it
///   compares with its own count, which it takes the first time it looks after a run on any device. That look is a
///   backfill too.
/// - **A negative delta** (results went away — a volume was removed, the index rebuilt
///   smaller): results the user has already seen disappearing is not news the NEW capsule
///   should claim. No badge; the baseline stays until the search is actually re-run.
///
/// ## Cost, and where to call it
/// A warm unfiltered count is ~10 ms, but a cold filtered one on a device that just launched
/// can take seconds — so surfaces evaluate SEQUENTIALLY from a cancellable `.task` on appear,
/// row by row, rather than fanning out one query per saved search at once.
///
/// Version history:
///   1.0 — W-5 (#266): initial implementation
///   1.1 — #1646, #1648: `recordRun(of:service:indexedVolumeCount:context:)`, the stamp a recall
///          writes, from the saved search's own count rather than the total on screen
///   1.2 — Session 2026-10-25 (FRUS Explorer Light, S17b): the rules are FRUSCoreKit's
///          (`SavedSearchFreshness.evaluation(currentCount:)` and `verdict(current:baseline:)`); this
///          type takes the count and writes the store, as before
///   1.3 — 2026-12-12: #2210 (L124) — both counts find the saved search's person in the index as it stands, as the
///          search does when it is opened; and `keepPerson(_:in:service:people:indexedVolumeCount:context:)`, for a
///          search that could be for several people, once the reader has chosen
///   1.4 — 2026-12-17: #2264 (L145) — each device compares with its own count (``thisDevice``, made by
///          ``deviceName(in:)``), and a run keeps the count of the device that ran it
///   1.5 — 2026-12-22 (row L170, the owner's answer 822): no count of a *Documents only* search is taken from an index
///          that can't tell front matter's two sorts apart (``canCount(_:indexVersion:)``)
@MainActor
enum SavedSearchFreshnessEvaluator {

    /// The settings key that holds ``thisDevice``.
    static let thisDeviceKey = "savedSearch.freshness.device"

    /// The name this device goes by in a saved search's counts (#2264, the owner's answer 626): a random one, made the
    /// first time it is asked for and kept in this device's own settings (`UserDefaults.standard`), which don't sync.
    /// Nothing shows it, the research export doesn't carry it, and it says nothing about the device. Deleting the app
    /// takes it away, and the device then counts afresh; a device restored from another's backup keeps that one's.
    static var thisDevice: String { deviceName(in: .standard) }

    /// The name a device goes by, as `defaults` keeps it under ``thisDeviceKey``: a random UUID, made and kept there the
    /// first time it is asked for. Settings that start empty, as a reinstall's do, make a new one.
    ///
    /// - Parameter defaults: The device's own settings.
    /// - Returns: The device's name.
    static func deviceName(in defaults: UserDefaults) -> String {
        if let name = defaults.string(forKey: thisDeviceKey), !name.isEmpty { return name }
        let name = UUID().uuidString
        defaults.set(name, forKey: thisDeviceKey)
        return name
    }

    /// Evaluates one saved search. Returns the number of NEW results since its last run —
    /// `nil` for "no badge" (never run, no service, count failed, backfilled this cycle, or
    /// nothing new).
    ///
    /// May write to `saved` (the baseline backfill) and save `context`; the caller owns
    /// making the call from a cancellable task.
    ///
    /// - Parameters:
    ///   - saved: The saved search to evaluate.
    ///   - service: The search service to count with, or `nil` when there is none yet.
    ///   - people: The index's people, among whom a search by person finds its person (#2210), or `nil` where there are
    ///     none to read.
    ///   - context: The context to save a backfill in.
    ///   - device: The name of the device that counts, whose own count the new results are counted against (#2264).
    static func newResultCount(for saved: SavedSearch,
                               service: SearchService?,
                               people: PersonMentionStore?,
                               context: ModelContext,
                               device: String = SavedSearchFreshnessEvaluator.thisDevice) async -> Int? {
        guard let service,
              let freshness = saved.freshness,
              freshness.hasRun else { return nil }
        let current = await count(of: saved, service: service, people: people)
        switch freshness.evaluation(currentCount: current.matches, byPerson: current.byPerson, device: device) {
        case .noBadge:
            return nil
        case .newResults(let count):
            return count
        case .backfill(let mark):
            // A hand-off run stamped the time but never learned the count, or this device has no count of its own since
            // the run: adopt the current count as the baseline (lastRunAt is preserved — this is a backfill, not a run).
            saved.freshnessData = mark.encoded
            try? context.save()
            return nil
        }
    }

    /// The verdict arithmetic, factored out so it is testable without a live index:
    /// the positive growth since the baseline, or `nil` for "no badge" (nothing new, or
    /// results went AWAY — a shrunken index is not news the NEW capsule should claim).
    /// FRUSCoreKit's, since S17b: ``SavedSearchFreshness/verdict(current:baseline:)``.
    static func verdict(current: Int, baseline: Int) -> Int? {
        SavedSearchFreshness.verdict(current: current, baseline: baseline)
    }

    /// Stamps a run of `saved` recalled from the Saved Searches list, with the count its badge is
    /// computed against (#1646, #1648).
    ///
    /// The count is taken here, of the saved search's own parameters, which is the count
    /// ``newResultCount(for:service:people:context:device:)`` compares. It is not read off the run that put rows on
    /// screen, which can be another search in two ways:
    /// - **With a working corpus applied**, a recalled search runs inside it, as any search does
    ///   (`SearchParameters.runningInside(workingCorpus:)`), and the screen's total is that set's.
    ///   Taken as the baseline, it made the badge count every match outside the corpus as new.
    /// - **A run a later search replaced** writes no total (#1648), so the screen's could be the
    ///   total of the search before it.
    ///
    /// A count that fails stamps the time with no baseline, which `newResultCount` backfills, as it
    /// does for the sidebar's hand-off.
    ///
    /// - Parameters:
    ///   - saved: The saved search that was run.
    ///   - service: The search service to count with, or `nil` when there is none yet.
    ///   - people: The index's people, among whom a search by person finds its person (#2210), or `nil` where there are
    ///     none to read.
    ///   - indexedVolumeCount: How many volumes this device has indexed.
    ///   - context: The context to save the stamp in.
    ///   - device: The name of the device that ran it, whose count the stamp keeps in place of every device's (#2264).
    static func recordRun(of saved: SavedSearch, service: SearchService?, people: PersonMentionStore?,
                          indexedVolumeCount: Int, context: ModelContext,
                          device: String = SavedSearchFreshnessEvaluator.thisDevice) async {
        let stored = saved.parametersData
        var current: (matches: Int?, byPerson: Bool) = (nil, false)
        if let service {
            current = await count(of: saved, service: service, people: people)
        }
        // While it was counted, the reader can have deleted the search, or chosen its person, whose own run stamps it.
        guard !saved.isDeleted, saved.modelContext != nil, saved.parametersData == stored else { return }
        saved.recordRun(matchCount: current.matches, indexedVolumeCount: indexedVolumeCount, byPerson: current.byPerson,
                        device: device)
        try? context.save()
    }

    /// Keeps the person the reader chose in the saved search that couldn't tell whom it was for, so that it asks only
    /// once, and stamps the run their choice makes (#2210).
    ///
    /// Smart collections, the Word Cloud, summarization runs and the count of new results read a saved search without
    /// opening it, so they have nobody to ask, and only a choice that is kept gives them the person.
    ///
    /// - Parameters:
    ///   - person: The person the reader chose.
    ///   - id: The saved search's id.
    ///   - service: The search service to count with, or `nil` when there is none yet.
    ///   - people: The index's people, among whom the person is found.
    ///   - indexedVolumeCount: How many volumes this device has indexed.
    ///   - context: The context that holds the saved search.
    ///   - device: The name of the device the reader chose on, whose count the run's stamp keeps (#2264).
    static func keepPerson(_ person: PersonFilterBinding, in id: UUID, service: SearchService?,
                           people: PersonMentionStore?, indexedVolumeCount: Int, context: ModelContext,
                           device: String = SavedSearchFreshnessEvaluator.thisDevice) async {
        let copies = SavedSearch.setPerson(person, of: id, in: context)
        try? context.save()
        guard let first = copies.first else { return }
        await recordRun(of: first, service: service, people: people, indexedVolumeCount: indexedVolumeCount,
                        context: context, device: device)
        guard !first.isDeleted, first.modelContext != nil else { return }
        for copy in copies.dropFirst() where !copy.isDeleted && copy.modelContext != nil {
            copy.freshnessData = first.freshnessData
        }
        try? context.save()
    }

    /// Whether an index at `indexVersion` counts `parameters`' search as the search will go on counting.
    ///
    /// *Documents only* leaves out front matter that the volumes' editors wrote and keeps the historical texts printed there,
    /// and an index tells the two apart from version 81 on. Until an update's pass has made the index again it leaves out
    /// both. So a count taken before then is short by up to the series' 125 such texts, and each would read as new after it.
    ///
    /// - Parameters:
    ///   - parameters: The saved search's parameters.
    ///   - indexVersion: The version this device's index was made at (`IndexingPipeline.installedDateIndexVersion`).
    static func canCount(_ parameters: SearchParameters, indexVersion: Int) -> Bool {
        parameters.documentTypeFilter != .documentsOnly || !parameters.includeFrontMatter
            || indexVersion >= IndexingPipeline.historicalFrontMatterIndexVersion
    }

    /// What `saved` finds now, and whether that counts a person found in the index: the one count, which a badge compares
    /// and a run stamps. Its person is found first, as the search finds them when it is opened, so a badge never counts
    /// someone else's documents as new.
    ///
    /// There is no count where this device can't give the person's: until its index gathers its people, which can be hours
    /// on a new device, and where none of its volumes names them. It would be a zero, and a mark goes to the reader's
    /// other devices, where everything the person is in would then read as new.
    private static func count(of saved: SavedSearch, service: SearchService,
                              people: PersonMentionStore?) async -> (matches: Int?, byPerson: Bool) {
        // Asked before the person is looked for: people gathered in between must not let the number a search keeps be counted.
        let holdsPeople = await FailureWords.passingOver("Asking whether the index holds people") { try await people?.holdsPeople() } == true
        let parameters = await saved.searchParameters.findingPerson(using: people)
        guard canCount(parameters, indexVersion: service.pipeline.installedDateIndexVersion) else { return (nil, false) }
        let person = parameters.personRollupId
        if person != nil, !holdsPeople || person == PersonFilterBinding.personNotOnDevice { return (nil, false) }
        return (await FailureWords.passingOver("Counting a saved search") { try await service.searchCount(parameters: parameters) }, person != nil)
    }
}
