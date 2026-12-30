// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - PersonRollupRefresh

/// The one place the materialised person rollup is rebuilt, and the one place that says so (#747).
///
/// ## Why a choke point
/// `person_rollup` is regenerated wholesale — `DELETE FROM person_rollup` then one row per cluster
/// at `rollup_id = clusterIndex + 1` — so **every rebuild renumbers essentially every cluster
/// after the first membership change**. Anything holding a bare rollup id across a rebuild is
/// pointing at a slot, not a person.
///
/// Before this type the rebuild had three unrelated triggers and the "it changed" signal was
/// raised by *neither of them*: two view files incremented `AppState.personRollupGeneration`
/// by hand after calling the store, so a third correction site — or the volume-change and launch
/// paths, which never raised it at all — left every other surface holding stale ids with no way to
/// know. Routing every rebuild through here means the signal cannot be forgotten, because raising
/// it is not a separate step.
///
/// ## What still has to be true at the call sites
/// This publishes *that* the rollup changed. Finding a held person again is the holder's job: a filter on screen
/// through ``rebind(_:using:)``, a search as it starts through ``filterToRun(_:listed:of:using:)``, a saved search that
/// runs without being opened through ``SearchParameters/findingPerson(using:)``, and whoever Person Analytics goes on
/// showing through ``ChosenPerson/foundAgain(using:)``. A generation bump that nobody observes is the same defect one
/// layer up. So is one that is answered by reading again under the old numbers, which is what Person Analytics did.
///
/// Version history:
///   1.0 — Session 2026-08-08: #747
///   1.1 — 2026-12-12: L124 (#2210) — a filter is read by its name and the entry it keeps
///          (`PersonMentionStore.person(rollupId:name:anchor:)`), and a saved search finds its person again each time it
///          runs. Until then a filter with no entry kept took its entry from whoever held the number after the rebuild,
///          and nothing called the stored search's half of #747 (`reresolvedPerson(using:)`, now
///          ``SearchParameters/findingPerson(using:)``). A search that holds one volume's id in place of a person takes
///          the person it stands for, or offers the people it could (``filterToRun(_:listed:of:using:)``), and a saved search
///          keeps the one the reader chooses (`SavedSearchFreshnessEvaluator.keepPerson(_:in:service:people:indexedVolumeCount:context:)`)
///   1.2 — 2026-12-29 (row L206): ``ChosenPerson``, by which Person Analytics finds its people again, by the same rule
@MainActor
enum PersonRollupRefresh {

    /// Rebuilds the rollup from the current corrections and publishes the change.
    ///
    /// - Parameters:
    ///   - context: main-actor context holding the (already-mutated) overrides.
    ///   - pipeline: owner of the materialised rollup.
    ///   - appState: bumped once the rebuild has actually completed, never before — an early bump
    ///     would have observers re-resolve against the *old* table and cache the answer they were
    ///     refreshing to escape.
    static func afterCorrection(context: ModelContext,
                                pipeline: IndexingPipeline,
                                appState: AppState) async {
        // Delegates rather than reimplements: the store owns the save + snapshot + consolidate
        // sequence and its `forceReload: false` reasoning. This adds only the signal.
        await PersonClusterOverrideStore.saveAndReconsolidate(context: context, pipeline: pipeline)
        appState.personRollupGeneration += 1
    }

    /// Rebuilds the rollup after the indexed corpus changed, and publishes the change.
    ///
    /// Volume add/remove never rebuilt the rollup at all (#747 / audit M-14): `removeVolume`
    /// deletes `persons` and `person_mentions` rows but leaves `person_rollup` and
    /// `person_rollup_member` alone, and `refreshReadOnlyStores` only reopens connections — it
    /// does not recompute data. The People browser therefore kept listing people whose only
    /// mentions were in a removed volume, with their old counts, until the next launch's
    /// count-drift check finally noticed. Newly indexed volumes were the mirror image: their
    /// people were invisible until relaunch.
    ///
    /// Uses the same drift check the launch path relies on (`members != persons`), not an
    /// unconditional rebuild, so this is safe to call from *every* corpus-touching action —
    /// including the ones that only VACUUM — and cheap (two `COUNT(*)`s) when nothing moved. That
    /// matters more than the saved work: a rule that is cheap enough to apply everywhere cannot be
    /// forgotten at the one site that needed it, which is how the defect arose.
    ///
    /// The overrides must be the **real** ones. Passing `[]` would not merely skip the user's
    /// corrections — the fingerprint mismatch would trigger a rebuild that *discards* them.
    ///
    /// - Returns: `true` if the rollup was rebuilt, and the generation therefore published.
    @discardableResult
    static func afterCorpusChange(context: ModelContext,
                                  pipeline: IndexingPipeline,
                                  appState: AppState) async -> Bool {
        let overrides = PersonClusterOverrideStore.snapshot(context: context)
        let rebuilt = (try? await pipeline.consolidatePersonRollupIfNeeded(overrides: overrides)) ?? false
        if rebuilt { appState.personRollupGeneration += 1 }
        return rebuilt
    }

    /// Publishes a rebuild that another path already performed (the launch branches, which
    /// consolidate before `AppState` has observers).
    static func published(appState: AppState) {
        appState.personRollupGeneration += 1
    }
}

// MARK: - The person filter's identity

/// The fields that together say "this search is filtered to a person" (#747).
///
/// Kept as one value because they only make sense together and the two search view models hold
/// them as loose properties each. Bundling them means the rebind rule below is written once
/// rather than four times, which is the shape the audit found missing: `personRollupId` alone is a
/// slot number, and a slot number without its anchor cannot survive a rollup rebuild.
struct PersonFilterBinding: Equatable, Sendable {

    /// The number a filter runs with when no volume on this device names its person. No one holds it, so the search
    /// finds nothing, where dropping the filter would widen the search under a name that promises one person. The
    /// subject filter does the same (`SearchService`).
    static let personNotOnDevice = -1

    /// The current `person_rollup.rollup_id`. `nil` where the search is filtered to no one, or holds a ``ref``.
    var rollupId: Int?

    /// The name shown in the filter chip.
    var label: String?

    /// The durable `(volumeId, ref)` this filter really means. `nil` before first capture.
    var anchor: PersonRollupAnchor?

    /// One volume's id for a person, which a search matches in every volume, so that it finds whoever else has the id
    /// (#2210). A search saved by FRUS Explorer 1.0 or 1.1 can hold one in place of a person, and so does Find all
    /// mentions from a document whose volume's people the index has not gathered yet.
    var ref: String?

    /// Creates a binding. A blank `ref` is none.
    init(rollupId: Int? = nil, label: String? = nil, anchor: PersonRollupAnchor? = nil, ref: String? = nil) {
        self.rollupId = rollupId
        self.label = label
        self.anchor = anchor
        let ref = (ref ?? "").trimmingCharacters(in: .whitespaces)
        self.ref = ref.isEmpty ? nil : ref
    }

    /// The filter a pick from the Person filter's list sets (#2210).
    init(_ match: PersonNameMatch) {
        self.init(rollupId: match.person.rollupId, label: match.person.entry.name, anchor: match.anchor)
    }

    /// What the chip above the results, the Mac's Person token and Filters call the filter: the person's name.
    ///
    /// Where the search could be for several people it says how many, and where it keeps no name, that it is for one.
    /// Neither the number nor the id is shown: the number stands for someone else after the next rebuild (#747), and the
    /// id is the volume's own code.
    ///
    /// - Parameter people: How many people the search could be for, as long as it holds none of them (``PersonChoices``).
    /// - Returns: `nil` where the search has no person filter.
    func shownName(amongPeople people: Int = 0) -> String? {
        guard rollupId != nil || ref != nil else { return nil }
        if rollupId == nil, people > 1 {
            return String(localized: "search.narrowing.person.oneOf", defaultValue: "One of \(CountCopy.people(people))")
        }
        if let label, !label.isEmpty { return label }
        return String(localized: "search.narrowing.person", defaultValue: "One person")
    }
}

// MARK: - PersonChoices

/// The people a search could be for, where it holds one volume's id in place of a person and several people have that id
/// (#2210). Filters offers them, and the chip says how many they are.
///
/// Once the reader has chosen, Filters goes on listing them with that one marked, so that a wrong choice can be put right
/// where it was made. The list goes when another search is opened, and when the person filter is cleared or set for
/// someone who isn't in it.
struct PersonChoices: Sendable {
    /// The id.
    let ref: String
    /// The people who have it, the most mentioned first.
    let people: [PersonNameMatch]
    /// The saved search that holds the id, and that takes the person the reader chooses in its place.
    let savedSearch: UUID?
    /// The entry of the one the reader chose; `nil` until they choose.
    var chosen: PersonRollupAnchor?

    /// These people, as long as `binding` is for their id or for one of them.
    func people(for binding: PersonFilterBinding) -> [PersonNameMatch] {
        let stands = binding.rollupId == nil ? binding.ref == ref : people.contains { $0.anchor == binding.anchor }
        return stands ? people : []
    }
}

// MARK: - Finding the person again

extension PersonRollupRefresh {

    /// Re-points a person filter that is on screen at whoever it names, after any rollup rebuild (#747).
    ///
    /// The pure core: `found` is what the index answers for the filter
    /// (`PersonMentionStore.person(rollupId:name:anchor:)`), which the adapter below asks.
    ///
    /// - **no filter** → returned unchanged, and any stale anchor is cleared so it cannot be mistaken for a live one;
    /// - **found** → the filter takes the person's number and the entry to find them by next time, which is the filter's
    ///   own where that is one of theirs. A filter that had no entry keeps the name it was set with, which is one of
    ///   theirs; one that had takes the person's own name, since a merge adopts the authority's spelling and a chip must
    ///   not misdescribe what it filters to;
    /// - **not found** → the filter is **dropped**, because the alternative is quietly searching a number that now
    ///   selects a different human. A filter already finding nothing for that reason stays as it is.
    ///
    /// - Returns: the updated binding and whether the filter was dropped, so the caller can tell the
    ///   user rather than silently changing their result set.
    nonisolated static func rebind(
        _ binding: PersonFilterBinding, found: PersonNameMatch?
    ) -> (binding: PersonFilterBinding, droppedPersonFilter: Bool) {
        var updated = binding
        guard let held = binding.rollupId else {
            if binding.ref == nil { updated.anchor = nil }
            return (updated, false)
        }
        guard let found, let current = found.person.rollupId else {
            return held == PersonFilterBinding.personNotOnDevice ? (binding, false) : (PersonFilterBinding(), true)
        }
        updated.rollupId = current
        updated.anchor = found.anchor
        if binding.anchor != nil || (binding.label ?? "").isEmpty { updated.label = found.person.entry.name }
        return (updated, false)
    }

    /// ``rebind(_:found:)`` against the live read-only person store.
    ///
    /// A store that cannot answer is a no-op rather than a drop: "I cannot look this up right now" is not "this person
    /// is gone", and dropping the user's filter on a transient outage would be worse than the defect being fixed.
    static func rebind(_ binding: PersonFilterBinding,
                       using store: PersonMentionStore?) async
        -> (binding: PersonFilterBinding, droppedPersonFilter: Bool) {
        guard let rollupId = binding.rollupId else { return rebind(binding, found: nil) }
        guard let store else { return (binding, false) }
        do {
            return rebind(binding, found: try await store.person(rollupId: rollupId, name: binding.label,
                                                                 anchor: binding.anchor))
        } catch {
            #if DEBUG
            print("[PersonRollupRefresh] could not look up the person filter: \(error)")
            #endif
            return (binding, false)
        }
    }

    /// The person filter a search runs with: `binding`, its person found again in the index as it stands (#2210).
    ///
    /// A search that has just been recalled, or handed over from another screen, was filtered under whatever numbers
    /// the index gave people when it was saved or handed over. Where the person still has their number, the name on the
    /// chip is left as it was set. Where no volume on this device names them, the filter stays, name and all, and finds
    /// nothing (``PersonFilterBinding/personNotOnDevice``): no document here mentions them, which is also what the count
    /// beside a saved search says.
    static func bindingToRun(_ binding: PersonFilterBinding,
                             using store: PersonMentionStore?) async -> PersonFilterBinding {
        var (found, dropped) = await rebind(binding, using: store)
        if dropped {
            found = binding
            found.rollupId = PersonFilterBinding.personNotOnDevice
        } else if found.rollupId == binding.rollupId, let label = binding.label, !label.isEmpty {
            found.label = label
        }
        return found
    }

    /// The person filter a search opened in Search runs with, and whom it could be for where it can't tell.
    ///
    /// A search that holds a person is found again, as ``bindingToRun(_:using:)`` has it. One that holds a volume's id in
    /// place of a person takes the person the id stands for, where it stands for one. Where it stands for several, the
    /// search runs by the id as it always has, and the reader is offered them: only they know whom they meant.
    ///
    /// - Parameters:
    ///   - binding: The filter the search holds.
    ///   - listed: The people listed for the last search, who stay listed while the filter is for one of them.
    ///   - savedSearch: The saved search that was opened, which keeps the reader's choice.
    ///   - store: The index's people.
    /// - Returns: The filter, and the people to list from now on.
    static func filterToRun(_ binding: PersonFilterBinding, listed: PersonChoices? = nil, of savedSearch: UUID? = nil,
                            using store: PersonMentionStore?) async
        -> (binding: PersonFilterBinding, choices: PersonChoices?) {
        guard binding.rollupId == nil, let ref = binding.ref else {
            let found = await bindingToRun(binding, using: store)
            return (found, listed?.people(for: found).isEmpty == false ? listed : nil)
        }
        let people = await FailureWords.passingOver("Finding whom a search is for") { try await store?.people(withEntry: ref, in: binding.anchor?.volumeId, named: binding.label) } ?? []
        if people.count == 1 { return (PersonFilterBinding(people[0]), nil) }
        return (binding, people.isEmpty ? nil : PersonChoices(ref: ref, people: people, savedSearch: savedSearch))
    }
}

// MARK: - ChosenPerson

/// Someone Person Analytics goes on showing after its lists have been read again: a person the reader compares, the one the
/// network is centered on, or a step its Back button returns to (row L206).
///
/// ``rollupId`` is the number the index gives them this time. It gives everyone another whenever its people change: a volume
/// comes or goes, or two people are merged or separated. So this keeps what a search's filter keeps to find its person by
/// (``PersonFilterBinding``), their name and one of their entries, and nothing is read by the number alone.
struct ChosenPerson: Identifiable, Equatable, Sendable {
    /// Their number, as the index gave it when they were chosen or last found.
    var rollupId: Int
    /// Their name, as the charts, the network and a saved file print it.
    var canonicalName: String
    /// One of their own entries. `nil` until they have been looked for once, where they were chosen from a list that gives none.
    var entry: PersonRollupAnchor?

    var id: Int { rollupId }

    /// This person as the index numbers its people now, by Search's own rule (``PersonRollupRefresh/rebind(_:using:)``).
    ///
    /// Two people who have been merged are the one they were merged into. Of two who have been separated, this is the one who
    /// has the name. An index that cannot say who they are leaves them as they were.
    ///
    /// - Returns: The person, or `nil` where no volume in the index names them any more.
    @MainActor
    func foundAgain(using store: PersonMentionStore?) async -> ChosenPerson? {
        let held = PersonFilterBinding(rollupId: rollupId, label: canonicalName, anchor: entry)
        let (found, isGone) = await PersonRollupRefresh.rebind(held, using: store)
        guard !isGone, let number = found.rollupId else { return nil }
        return ChosenPerson(rollupId: number, canonicalName: found.label ?? canonicalName, entry: found.anchor)
    }
}

extension ChosenPerson {
    /// Someone chosen from the ranking.
    init(_ row: PersonMentionRanking) {
        self.init(rollupId: row.rollupId, canonicalName: row.canonicalName)
    }

    /// Someone chosen from the people a typed name finds. The index numbers everyone it finds by name.
    init(_ match: PersonNameMatch) {
        self.init(rollupId: match.person.rollupId ?? PersonFilterBinding.personNotOnDevice,
                  canonicalName: match.person.entry.name, entry: match.anchor)
    }
}

// MARK: - SearchParameters

extension SearchParameters {

    /// The person fields as one value.
    var personBinding: PersonFilterBinding {
        get { PersonFilterBinding(rollupId: personRollupId, label: personLabel, anchor: personAnchor, ref: personRef) }
        set {
            personRollupId = newValue.rollupId
            personLabel = newValue.label
            personAnchor = newValue.anchor
            personRef = newValue.ref
        }
    }

    /// These parameters with their person found again in the index as it stands (#747, #2210).
    ///
    /// For a saved search that runs without being opened in Search: its count of new results, a smart collection, a word
    /// cloud, the semantic map's sets and a summarization run. A search opened in Search is found again as it runs, by
    /// the same rule (``PersonRollupRefresh/filterToRun(_:listed:of:using:)``), so the two cannot find different people.
    ///
    /// Here there is nobody to ask whom a volume's id stands for, where it stands for several. Such a search goes on
    /// running by the id until the reader opens it and chooses, and then the saved search holds the person.
    func findingPerson(using store: PersonMentionStore?) async -> SearchParameters {
        var updated = self
        updated.personBinding = await PersonRollupRefresh.filterToRun(personBinding, using: store).binding
        return updated
    }
}
