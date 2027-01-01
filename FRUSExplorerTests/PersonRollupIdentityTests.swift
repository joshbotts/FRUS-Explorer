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
import SQLite3
import SwiftData
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

/// A person filter must survive a rollup rebuild (#747), and a search must find the person it was filtered to (#2210).
///
/// ## The defect these pin
/// `IndexingPipeline.consolidatePersonRollup` does `DELETE FROM person_rollup` and then writes one
/// row per cluster at `rollup_id = clusterIndex + 1`, so **merging two identities, or adding a volume,
/// shifts the ids after it**: one volume renumbers a median of 5,989 of the series' 18,019 people.
/// Anything holding a bare `rollup_id` across that rebuild — an open filter chip, a saved search, an
/// analytics series, a trail signature — is holding a slot number, and after the rebuild that slot is
/// someone else.
///
/// The fix is a durable anchor: `person_rollup_member`'s primary key is `(volume_id, ref)`, both
/// taken from the TEI, so it does not move when the table is renumbered. These tests exercise the
/// rebind rule directly, with what the index finds given to it, and then the searches that use it over
/// a real index (``PersonIndexFixture``). What the index finds is `PersonFilterIndexTests`', in the kit's suites.
///
/// Version history:
///   1.0 — Session 2026-08-08: #747
///   1.1 — 2026-12-12: L124 (#2210) — the rule takes what the index finds (`PersonMentionStore.person(rollupId:name:anchor:)`),
///          and a search finds its person again as it runs
///   1.2 — 2026-12-29: row L206 — Person Analytics is asked whose documents it draws (`PersonAnalyticsRenumberingTests`)
///   1.3 — 2026-12-31: row L218 — a merge is kept under the two people's main entries
@Suite("Person rollup identity")
struct PersonRollupIdentityTests {

    // MARK: - Fixtures

    private static let anchor = PersonRollupAnchor(volumeId: "frus1961-63v14", ref: "p_RK")

    /// What the index finds for a filter.
    private static func found(_ rollupId: Int?, _ name: String,
                              anchor: PersonRollupAnchor = anchor) -> PersonNameMatch {
        PersonNameMatch(
            person: PersonIndexEntry(entry: PersonEntry(ref: "", name: name, description: nil),
                                     mentionCount: 42, rollupId: rollupId),
            anchor: anchor)
    }

    // MARK: - Capture

    @Test("A filter with no anchor yet captures one, and keeps the number and name it was set with")
    func capturesAnchorOnFirstRebind() {
        let (after, dropped) = PersonRollupRefresh.rebind(PersonFilterBinding(rollupId: 12, label: "Rusk"),
                                                          found: Self.found(12, "Rusk, Dean"))
        #expect(after == PersonFilterBinding(rollupId: 12, label: "Rusk", anchor: Self.anchor))
        #expect(dropped == false)
    }

    @Test("A filter that keeps no name takes the person's")
    func namelessFilterTakesTheName() {
        let (after, _) = PersonRollupRefresh.rebind(PersonFilterBinding(rollupId: 12), found: Self.found(12, "Rusk, Dean"))
        #expect(after.label == "Rusk, Dean")
    }

    // MARK: - Re-resolution — the H-1 defect

    @Test("A renumbered rollup re-points the filter at the same person, not the same slot")
    func followsThePersonThroughRenumbering() {
        // Before a merge the filter was on rollup 12. The merge shifts everything down; the person
        // now holds 11. Without this, the chip would keep filtering to slot 12 — a different
        // human — while still displaying the old name.
        let (after, dropped) = PersonRollupRefresh.rebind(
            PersonFilterBinding(rollupId: 12, label: "Rusk", anchor: Self.anchor), found: Self.found(11, "Rusk, Dean"))
        #expect(after.rollupId == 11, "the filter must follow the person, not keep the slot")
        #expect(dropped == false)
    }

    @Test("The chip label adopts the merged identity's canonical name")
    func labelFollowsTheMerge() {
        // A merge adopts the authority's preferred spelling. Keeping the pre-merge label would
        // leave the chip describing a filter it is no longer applying.
        let (after, _) = PersonRollupRefresh.rebind(
            PersonFilterBinding(rollupId: 12, label: "Rusk", anchor: Self.anchor), found: Self.found(11, "Rusk, Dean"))
        #expect(after.label == "Rusk, Dean")
    }

    @Test("An unchanged rollup leaves the binding byte-identical")
    func stableRollupIsANoOp() {
        let before = PersonFilterBinding(rollupId: 12, label: "Rusk, Dean", anchor: Self.anchor)
        let (after, dropped) = PersonRollupRefresh.rebind(before, found: Self.found(12, "Rusk, Dean"))
        #expect(after == before, "a no-op rebind must not churn the filter or force a re-run")
        #expect(dropped == false)
    }

    // MARK: - Dropping

    @Test("A person whom no volume names any more drops the filter instead of guessing")
    func dropsWhenThePersonIsGone() {
        let (after, dropped) = PersonRollupRefresh.rebind(
            PersonFilterBinding(rollupId: 12, label: "Rusk", anchor: Self.anchor), found: nil)
        #expect(dropped)
        #expect(after == PersonFilterBinding(),
                "keeping the id would filter to whoever now holds slot 12, and a dead anchor would re-resolve later")
    }

    @Test("An entry with no rollup id is a drop, not a silent keep")
    func entryWithoutRollupIdDrops() {
        let (after, dropped) = PersonRollupRefresh.rebind(
            PersonFilterBinding(rollupId: 12, label: "Rusk", anchor: Self.anchor), found: Self.found(nil, "Rusk"))
        #expect(dropped)
        #expect(after.rollupId == nil)
    }

    @Test("A filter that already finds no one stays through a rebuild, and takes its person when a volume brings them")
    func filterThatFindsNoOne() {
        let before = PersonFilterBinding(rollupId: PersonFilterBinding.personNotOnDevice, label: "Rusk", anchor: Self.anchor)
        let still = PersonRollupRefresh.rebind(before, found: nil)
        #expect(still.binding == before)
        #expect(still.droppedPersonFilter == false, "the reader was told nothing was found when the search ran")
        #expect(PersonRollupRefresh.rebind(before, found: Self.found(7, "Rusk, Dean")).binding.rollupId == 7)
    }

    // MARK: - No filter

    @Test("No person filter is left alone, and a stale anchor is cleared")
    func noFilterClearsAnyStaleAnchor() {
        let (after, dropped) = PersonRollupRefresh.rebind(PersonFilterBinding(rollupId: nil, anchor: Self.anchor),
                                                          found: Self.found(1, "X"))
        #expect(after.rollupId == nil)
        #expect(after.anchor == nil,
                "an anchor with no filter would silently resurrect the filter on the next rebind")
        #expect(dropped == false)
    }

    // MARK: - What a filter is called

    @Test("A filter is called by its name, or by how many it could be for, and never by its number or a volume's id")
    func shownName() {
        #expect(PersonFilterBinding().shownName() == nil)
        #expect(PersonFilterBinding(label: "Rusk", ref: " ").shownName() == nil, "a name alone filters nothing")
        #expect(PersonFilterBinding(rollupId: 12, label: "Rusk, Dean").shownName() == "Rusk, Dean")
        #expect(PersonFilterBinding(rollupId: 12).shownName() == "One person")
        #expect(PersonFilterBinding(ref: "p_AK1").shownName() == "One person")
        #expect(PersonFilterBinding(label: "Adenauer, Konrad", ref: "p_AK1").shownName() == "Adenauer, Konrad")
        #expect(PersonFilterBinding(ref: "p_AK1").shownName(amongPeople: 8) == "One of 8 people")
        #expect(PersonFilterBinding(rollupId: 12, label: "Adenauer, Konrad").shownName(amongPeople: 8) == "Adenauer, Konrad",
                "the one chosen of the eight, who are listed still")
    }

    // MARK: - A search, over a real index

    /// What a search saved before the people were numbered afresh keeps: Adenauer, under the number that another person
    /// in the index holds now.
    private func staleSearch(_ fixture: PersonIndexFixture, anchor: PersonRollupAnchor?) async throws -> SearchParameters {
        let khan = try await fixture.person("volD", "p_AK1")
        return SearchParameters(personRollupId: khan.rollupId, personLabel: "Adenauer, Konrad", personAnchor: anchor)
    }

    @Test("A saved search whose person has another number now finds that person, and not who holds the old number")
    func staleSearchFindsItsPerson() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let adenauer = try await fixture.person("volB", "p_AK1")
        for anchor in [nil, PersonRollupAnchor(volumeId: "volC", ref: "p_AK3"),
                       // 1.0 and 1.1 took the entry from whoever held the number after a rebuild.
                       PersonRollupAnchor(volumeId: "volD", ref: "p_AK1")] {
            let stale = try await staleSearch(fixture, anchor: anchor)
            #expect(try await fixture.documents(stale) == ["volD/d1"], "precondition: as it stands it finds Ayub Khan's")
            let found = await stale.findingPerson(using: people)
            #expect(found.personRollupId == adenauer.rollupId)
            #expect(try await fixture.documents(found) == ["volB/d1", "volB/d2", "volC/d1"])
        }
    }

    /// The first of a person's records in order of volume is often a minor one, where a wrong one is easy to miss: Henry
    /// Kissinger's names him in 69 of his 13,177 documents. A search kept that one until #2429.
    @Test("A search saved for a person stays theirs when their first record turns out to be someone else's")
    func savedSearchOutlivesASeparation() async throws {
        let fixture = try await PersonIndexFixture(PersonIndexFixture.ruskInThree)
        defer { fixture.remove() }
        let picked = try #require(try await fixture.people().peopleMatchingName("rusk").people.first)
        var saved = SearchParameters(keywords: "berlin")
        saved.personBinding = PersonFilterBinding(picked)
        try await fixture.pipeline.consolidatePersonRollup(
            overrides: [PersonClusterOverrideData(kind: .split, volumeIdA: "volA", refA: "p_RD1")])
        let found = await saved.findingPerson(using: try fixture.people())
        #expect(found.personLabel == "Rusk, Dean")
        #expect(try await fixture.documents(found)
                == ["volB/d1", "volB/d2", "volB/d3", "volC/d1", "volC/d2", "volC/d3"],
                "the record that was taken out is in volA/d1")
    }

    /// Row L218: a merge named each person by their first entry in order of volume, and a separation is applied before a merge.
    @Test("A merge of two people holds when the first record of one turns out to be someone else's") @MainActor
    func mergeOutlivesASeparation() async throws {
        let fixture = try await PersonIndexFixture(PersonIndexFixture.ruskInThree + [
            ("volD", [("p_KJF1", "Kennedy, John F.</persName>, President of the United States, 1961–1963")], ["p_KJF1"]),
        ])
        defer { fixture.remove() }
        let people = try fixture.people()
        let rusk = try #require(try await fixture.person("volB", "p_RD1").rollupId)
        let kennedy = try #require(try await fixture.person("volD", "p_KJF1").rollupId)
        #expect(try await people.representativeMember(forRollupId: rusk)?.volumeId == "volA", "precondition: his first entry is a minor one")
        let entries = try #require(try await PersonClusterOverrideStore.entriesToMerge(rusk, kennedy, in: people))
        #expect(entries.mine == PersonRollupAnchor(volumeId: "volB", ref: "p_RD1"), "the entry that most documents name him by")
        #expect(entries.theirs == PersonRollupAnchor(volumeId: "volD", ref: "p_KJF1"))

        /// Whether the two are one person once volA's entry has been separated from him, with the merge recorded under `his` entry.
        func areOne(under his: PersonRollupAnchor) async throws -> Bool {
            try await fixture.pipeline.consolidatePersonRollup(overrides: [
                PersonClusterOverrideData(kind: .merge, volumeIdA: his.volumeId, refA: his.ref,
                                          volumeIdB: entries.theirs.volumeId, refB: entries.theirs.ref),
                PersonClusterOverrideData(kind: .split, volumeIdA: "volA", refA: "p_RD1", volumeIdB: nil, refB: nil),
            ])
            return try await fixture.person("volB", "p_RD1").rollupId == fixture.person("volD", "p_KJF1").rollupId
        }
        #expect(try await areOne(under: entries.mine), "the merge went with the entry that was separated")
        #expect(try await !areOne(under: PersonRollupAnchor(volumeId: "volA", ref: "p_RD1")), "and under his first entry it does")
    }

    @Test("A search whose person is in no volume here keeps its filter and finds nothing")
    func searchForSomeoneNotHere() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        var search = try await staleSearch(fixture, anchor: PersonRollupAnchor(volumeId: "volZ", ref: "p_AD1"))
        search.personLabel = "Acheson, Dean"
        let found = await search.findingPerson(using: try fixture.people())
        #expect(found.personRollupId == PersonFilterBinding.personNotOnDevice)
        #expect(found.personLabel == "Acheson, Dean", "the chip still says whom the search is for")
        #expect(try await fixture.documents(found).isEmpty)
    }

    @Test("A search is left as it is when the index cannot say who its person is")
    func indexThatCannotSay() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let search = try await staleSearch(fixture, anchor: nil)
        #expect(await search.findingPerson(using: nil) == search)
        try fixture.replacePeople([])
        #expect(await search.findingPerson(using: try fixture.people()) == search)
        // And so is a search by one volume's id, or with no person at all.
        let byId = SearchParameters(personRef: "p_AK1")
        #expect(await byId.findingPerson(using: try fixture.people()) == byId)
    }

    @Test("A recalled search on iPhone and iPad runs for its person, under the number they have now") @MainActor
    func recalledSearchRuns() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let adenauer = try await fixture.person("volB", "p_AK1")
        let vm = SearchViewModel(searchService: fixture.service)
        vm.personMentionStore = people
        vm.applyParameters(try await staleSearch(fixture, anchor: nil))
        #expect(await vm.search())
        #expect(vm.personRollupId == adenauer.rollupId)
        #expect(vm.personAnchor == PersonRollupAnchor(volumeId: "volB", ref: "p_AK1"))
        #expect(Set(vm.results.map { "\($0.volumeId)/\($0.documentId)" }) == ["volB/d1", "volB/d2", "volC/d1"])
        #expect(vm.activeNarrowings.map(\.label) == ["Adenauer, Konrad"])
        withExtendedLifetime(people) {}
    }

    /// Finding the person is a wait like any other, so a run asks afterwards whether it was replaced (#1648).
    @Test("A search replaced while it finds its person changes no filter and looks for no documents") @MainActor
    func replacedWhileItFindsThePerson() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let vm = SearchViewModel(searchService: fixture.service)
        vm.personMentionStore = people
        vm.applyParameters(SearchParameters(personRef: "p_AK1"))
        let replaced = Task { await vm.search() }
        // The run goes first, as far as its wait for the index, whose answer can only come after this test goes on.
        await Task.yield()
        vm.replaceSearchesUnderWay()
        #expect(await replaced.value == false)
        #expect(vm.peopleToChooseFrom.isEmpty, "a run that was replaced changed the filter")
        #expect(!vm.hasSearched)
        #expect(vm.results.isEmpty)
        // The same search, left to run, changes both.
        #expect(await vm.search())
        #expect(vm.peopleToChooseFrom.count == 2)
        #expect(vm.results.count == 3)
        withExtendedLifetime(people) {}
    }

    @Test("A pick from the Person filter sets the person, in place of a volume's id, and the clear takes both away")
    @MainActor
    func pickAndClear() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let vm = SearchViewModel(searchService: fixture.service)
        vm.personRefText = "p_AK1"
        #expect(vm.activeNarrowings.map(\.label) == ["One person"], "a search saved with an id alone shows a chip")
        let khan = try #require(try await fixture.people().peopleMatchingName("Ayub").people.first)
        vm.filterByPerson(khan)
        #expect(vm.searchParameters.personRef == nil)
        #expect(vm.searchParameters.personRollupId == khan.person.rollupId)
        #expect(vm.searchParameters.personAnchor == PersonRollupAnchor(volumeId: "volD", ref: "p_AK1"))
        #expect(vm.activeNarrowings.map(\.label) == ["Ayub Khan, Mohammad"])
        vm.clearNarrowing("person")
        #expect(vm.searchParameters == SearchViewModel(searchService: fixture.service).searchParameters)
        #expect(vm.activeNarrowings.isEmpty)
    }

    // MARK: - A search saved with one volume's id in place of a person

    /// What 1.0 and 1.1's Person filter saved: the id of the entry that was picked, with no name and no volume.
    @Test("A search saved with an id that one person has opens on that person, and finds them whole") @MainActor
    func savedWithOnePersonsId() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let vm = SearchViewModel(searchService: fixture.service)
        vm.personMentionStore = people
        vm.applyParameters(SearchParameters(personRef: "p_AK3"))
        #expect(await vm.search())
        #expect(vm.activeNarrowings.map(\.label) == ["Adenauer, Konrad"])
        #expect(vm.personRefText.isEmpty)
        #expect(vm.peopleToChooseFrom.isEmpty)
        #expect(Set(vm.results.map { "\($0.volumeId)/\($0.documentId)" }) == ["volB/d1", "volB/d2", "volC/d1"],
                "the id alone found volC/d1")
        withExtendedLifetime(people) {}
    }

    @Test("A search saved with an id that several people have runs as it did, and offers them, until one is chosen")
    @MainActor
    func savedWithSeveralPeoplesId() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let vm = SearchViewModel(searchService: fixture.service)
        vm.personMentionStore = people
        vm.applyParameters(SearchParameters(personRef: "p_AK1"))
        #expect(await vm.search())
        #expect(vm.activeNarrowings.map(\.label) == ["One of 2 people"])
        #expect(vm.peopleToChooseFrom.map(\.person.entry.name) == ["Adenauer, Konrad", "Ayub Khan, Mohammad"])
        #expect(Set(vm.results.map { "\($0.volumeId)/\($0.documentId)" }) == ["volB/d1", "volB/d2", "volD/d1"])

        vm.choosePerson(vm.peopleToChooseFrom[0])
        #expect(vm.activeNarrowings.map(\.label) == ["Adenauer, Konrad"], "before the next search runs")
        #expect(await vm.search())
        #expect(vm.activeNarrowings.map(\.label) == ["Adenauer, Konrad"])
        #expect(Set(vm.results.map { "\($0.volumeId)/\($0.documentId)" }) == ["volB/d1", "volB/d2", "volC/d1"])
        withExtendedLifetime(people) {}
    }

    /// The note over the list says that the app updates the saved search with the reader's choice, and the field for a name
    /// stands above a list that can be 30 people long.
    @Test("One of the people listed is the reader's choice when their name is typed as well, and no one else is")
    @MainActor
    func typedNameIsAChoice() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let vm = SearchViewModel(searchService: fixture.service)
        vm.personMentionStore = people
        func typed(_ name: String) async throws -> PersonNameMatch {
            try #require(try await people.peopleMatchingName(name).people.first)
        }
        let (adenauer, khan, brown) = (try await typed("konrad"), try await typed("ayub"), try await typed("brown"))
        let id = UUID()
        vm.applyParameters(SearchParameters(personRef: "p_AK1"), savedSearch: id)
        #expect(await vm.search())
        #expect(vm.savedSearch(toKeep: khan) == id)
        #expect(vm.savedSearch(toKeep: brown) == nil, "the id is not his, so the saved search was never for him")
        vm.choosePerson(khan)
        #expect(await vm.search())
        #expect(vm.savedSearch(toKeep: adenauer) == id, "a wrong choice is put right the same way")

        // A search for one person has nothing to ask, so another person is a filter like any other.
        vm.applyParameters(SearchParameters(personRef: "p_AK3"), savedSearch: id)
        #expect(await vm.search())
        #expect(vm.savedSearch(toKeep: khan) == nil)
        // And an id that no saved search holds has nowhere to keep a choice.
        vm.applyParameters(SearchParameters(personRef: "p_AK1"))
        #expect(await vm.search())
        #expect(vm.savedSearch(toKeep: khan) == nil)
        withExtendedLifetime(people) {}
    }

    /// A wrong choice is put right where it was made: the list stays, with the one chosen marked.
    @Test("The people stay listed until another search opens, or the filter is cleared or set for someone else")
    @MainActor
    func peopleStayListed() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let vm = SearchViewModel(searchService: fixture.service)
        vm.personMentionStore = people
        let both = ["Adenauer, Konrad", "Ayub Khan, Mohammad"]
        let id = UUID()
        /// Opens the saved search, runs it, and chooses the second of its two people.
        func chooseKhan() async throws {
            vm.applyParameters(SearchParameters(personRef: "p_AK1"), savedSearch: id)
            #expect(await vm.search())
            #expect(vm.personChoices?.savedSearch == id)
            #expect(vm.personChoices?.chosen == nil)
            vm.choosePerson(try #require(vm.peopleToChooseFrom.last))
            #expect(await vm.search())
            #expect(vm.activeNarrowings.map(\.label) == ["Ayub Khan, Mohammad"])
            #expect(vm.personChoices?.chosen == PersonRollupAnchor(volumeId: "volD", ref: "p_AK1"))
            #expect(vm.peopleToChooseFrom.map(\.person.entry.name) == both, "the list stays through the search")
        }

        try await chooseKhan()
        vm.choosePerson(vm.peopleToChooseFrom[0])
        #expect(await vm.search())
        #expect(vm.activeNarrowings.map(\.label) == ["Adenauer, Konrad"])
        #expect(vm.personChoices?.savedSearch == id)

        // Another saved search for the one chosen lists no one: a choice there would be written to the first.
        vm.applyParameters(vm.searchParameters, savedSearch: UUID())
        #expect(await vm.search())
        #expect(vm.peopleToChooseFrom.isEmpty)

        // Facets' People narrows to another of them. They stay listed, and the one marked is still who the saved search keeps.
        try await chooseKhan()
        let adenauer = try #require(vm.peopleToChooseFrom.first)
        vm.applyFacetNarrowing(.person(try #require(adenauer.person.rollupId), label: adenauer.person.entry.name))
        #expect(await vm.search())
        #expect(vm.activeNarrowings.map(\.label) == ["Adenauer, Konrad"])
        #expect(vm.peopleToChooseFrom.map(\.person.entry.name) == both)
        #expect(vm.personChoices?.chosen == PersonRollupAnchor(volumeId: "volD", ref: "p_AK1"))

        try await chooseKhan()
        vm.clearNarrowing("person")
        #expect(vm.peopleToChooseFrom.isEmpty)

        try await chooseKhan()
        vm.filterByPerson(try #require(try await people.peopleMatchingName("Brown").people.first))
        #expect(vm.peopleToChooseFrom.isEmpty)
        withExtendedLifetime(people) {}
    }

    @Test("A search that runs without being opened takes the one person its id stands for, and keeps an id that two have")
    func unopenedSearchWithAnId() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let adenauer = try await fixture.person("volB", "p_AK1")
        let one = await SearchParameters(keywords: "berlin", personRef: "p_AK3").findingPerson(using: people)
        #expect(one.personRollupId == adenauer.rollupId)
        #expect(one.personRef == nil)
        #expect(try await fixture.documents(one) == ["volB/d1", "volB/d2", "volC/d1"], "the id alone found volC/d1")
        let two = SearchParameters(keywords: "berlin", personRef: "p_AK1")
        #expect(await two.findingPerson(using: people) == two, "nobody is there to choose")
    }

    @Test("Find all mentions from a document whose people are not gathered yet stays on the person it was asked for")
    func handOffBeforeThePeopleAreGathered() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        // volE is indexed and its people are not gathered: no one is listed for it, and other volumes use the id.
        let waiting = PersonFilterBinding(label: "Acheson, Dean", anchor: .init(volumeId: "volE", ref: "p_AK1"), ref: "p_AK1")
        let (still, none) = await PersonRollupRefresh.filterToRun(waiting, using: people)
        #expect(still == waiting, "neither Adenauer nor Ayub Khan is who was asked for")
        #expect(none == nil)
        #expect(still.shownName() == "Acheson, Dean")
        // Once they are gathered, the entry says who it is.
        let gathered = PersonFilterBinding(label: "Ayub Khan", anchor: .init(volumeId: "volD", ref: "p_AK1"), ref: "p_AK1")
        let (khan, _) = await PersonRollupRefresh.filterToRun(gathered, using: people)
        #expect(khan.label == "Ayub Khan, Mohammad")
        #expect(khan.ref == nil)
    }

    // MARK: - The trail signature (L-38)

    @Test("Two different people who occupied the same slot sign differently")
    func signatureDistinguishesPeopleSharingASlot() {
        // The exact false match L-38 describes: a scope recorded before a merge and one recorded
        // after can both say "rollup 12" while naming different people. Keyed on the slot they
        // collide, and one result set is silently reused for the other.
        var before = SearchParameters(keywords: "berlin")
        before.personRollupId = 12
        before.personAnchor = PersonRollupAnchor(volumeId: "frus1961-63v14", ref: "p_RK")

        var after = SearchParameters(keywords: "berlin")
        after.personRollupId = 12
        after.personAnchor = PersonRollupAnchor(volumeId: "frus1961-63v14", ref: "p_BUNDY")

        #expect(SearchScopeSignature.signature(for: before) != SearchScopeSignature.signature(for: after))
    }

    @Test("One person keeps one signature across a renumbering")
    func signatureIsStableAcrossRenumbering() {
        var before = SearchParameters(keywords: "berlin")
        before.personRollupId = 12
        before.personAnchor = Self.anchor

        var after = before
        after.personRollupId = 11   // the same person, renumbered by a merge

        #expect(SearchScopeSignature.signature(for: before) == SearchScopeSignature.signature(for: after),
                "an unchanged scope must not look like a new scope just because ids shifted")
    }

    @Test("A rollup filter with no anchor still signs, distinctly from an anchored one")
    func unanchoredRollupStillSigns() {
        var unanchored = SearchParameters(keywords: "berlin")
        unanchored.personRollupId = 12

        var none = SearchParameters(keywords: "berlin")
        none.personRollupId = nil

        var anchored = unanchored
        anchored.personAnchor = Self.anchor

        #expect(SearchScopeSignature.signature(for: unanchored) != SearchScopeSignature.signature(for: none),
                "an unanchored person filter must still be part of the scope")
        #expect(SearchScopeSignature.signature(for: unanchored) != SearchScopeSignature.signature(for: anchored),
                "the fallback form must not collide with the durable form")
    }

    // MARK: - The anchor itself

    @Test("The signature key is the composite, so two volumes' identical refs stay distinct")
    func anchorKeyIsComposite() {
        let a = PersonRollupAnchor(volumeId: "frus1961-63v14", ref: "p_RK")
        let b = PersonRollupAnchor(volumeId: "frus1964-68v11", ref: "p_RK")
        #expect(a.signatureKey != b.signatureKey)
        #expect(a != b)
        #expect(a.signatureKey.contains("frus1961-63v14"))
        #expect(a.signatureKey.contains("p_RK"))
    }
}

// MARK: - PersonAnalyticsRenumberingTests

/// Whose documents Person Analytics draws, once the index has given its people other numbers (row L206).
///
/// #747 had the screen read again each time that happens, and the test beside it asked only that it did. It read again by the
/// numbers it had. In the whole library, a chart of Stalin became one of Grigory Sokolnikov's three documents, under Stalin's
/// name. So these ask the chart, its saved table and the network whose they are: over a real index, first by themselves and
/// then on the screen itself, after what gives everyone another number in the app.
@MainActor
@Suite("Person Analytics when the index numbers its people afresh")
struct PersonAnalyticsRenumberingTests {

    // MARK: - The index

    /// Six people in two volumes. The first volume has one of them, whose number is 1, so once it goes each of the others has
    /// the number of the one before.
    private static let volumes: [PersonIndexFixture.Volume] = [
        ("volA", [("p_HC1", "Hull, Cordell</persName>, Secretary of State, 1933–1944")], ["p_HC1"]),
        ("volB", [("p_LM1", "Litvinov, Maxim</persName>, Soviet Foreign Minister, 1930–1939"),
                  ("p_SJ1", "Stalin, Joseph</persName>, Soviet Premier, 1941–1953"),
                  ("p_SO1", "Sokolnikov, Grigory</persName>, Soviet Ambassador, 1929–1932"),
                  ("p_TH1", "Truman, Harry</persName>, President of the United States, 1945–1953"),
                  ("p_VA1", "Vyshinsky, Andrei</persName>, Soviet Foreign Minister, 1949–1953")],
         ["p_SJ1", "p_SJ1", "p_SO1", "p_VA1"]),
    ]

    /// What the index gives each of the two compared: the dated documents that name them, by year.
    private static let theirs = ["Stalin, Joseph": [1945: 1, 1946: 1], "Truman, Harry": [1946: 1]]

    /// The volumes above, indexed, with a date for each document and the second person that three of them name: Truman with
    /// Stalin, and Litvinov with Sokolnikov and with Vyshinsky.
    private static func index() async throws -> PersonIndexFixture {
        let fixture = try await PersonIndexFixture(volumes)
        var handle: OpaquePointer?
        defer { sqlite3_close_v2(handle) }
        try #require(sqlite3_open_v2(database(of: fixture).path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
                     == SQLITE_OK)
        for statement in ["""
            INSERT OR REPLACE INTO document_dates (volume_id, document_id, date_iso)
            VALUES ('volA', 'd1', '1938-05-01'), ('volB', 'd1', '1945-02-04'), ('volB', 'd2', '1946-03-09'),
                   ('volB', 'd3', '1932-10-03'), ('volB', 'd4', '1947-11-12')
            """, """
            INSERT INTO person_mentions (volume_id, document_id, person_ref)
            VALUES ('volB', 'd2', 'p_TH1'), ('volB', 'd3', 'p_LM1'), ('volB', 'd4', 'p_LM1')
            """] {
            let code = sqlite3_exec(handle, statement, nil, nil, nil)
            try #require(code == SQLITE_OK, "\(String(cString: sqlite3_errmsg(handle))): \(statement)")
        }
        try await fixture.pipeline.consolidatePersonRollup()
        return fixture
    }

    private static func database(of fixture: PersonIndexFixture) -> URL {
        fixture.directory.appendingPathComponent("test.sqlite")
    }

    /// Someone as a click on their bar in the ranking gives them.
    private static func bar(_ name: String, in people: PersonMentionStore) async throws -> ChosenPerson {
        let ranking = try await people.topPeopleByMentions(inYearRange: 1861...1992, limit: 15)
        return ChosenPerson(try #require(ranking.first { $0.canonicalName == name }))
    }

    /// Who holds each of these numbers in the index as it stands.
    private static func holders(of numbers: [Int], in people: PersonMentionStore) async throws -> [String?] {
        var names: [String?] = []
        for number in numbers { names.append(try await people.person(rollupId: number, name: nil, anchor: nil)?.person.entry.name) }
        return names
    }

    // MARK: - What is drawn

    /// What the trajectories' chart draws: each person's years, and how many documents name them in each.
    private static func drawn(_ comparison: PersonComparison) -> [String: [Int: Int]] {
        comparison.points(range: 1861...1992, byDecade: false, isShare: false).reduce(into: [:]) { drawn, point in
            drawn[point.name, default: [:]][point.year] = Int(point.value)
        }
    }

    /// The same, of its saved table.
    private static func saved(_ comparison: PersonComparison) -> [String: [Int: Int]] {
        comparison.series(range: 1861...1992, byDecade: false, isShare: false).reduce(into: [:]) { saved, person in
            saved[person.name] = Dictionary(uniqueKeysWithValues: person.points.map { ($0.period, $0.documents) })
        }
    }

    /// Who the network draws around its center.
    private static func partners(_ focus: PersonNetworkFocus) -> [String]? { focus.graph?.partners.map(\.name) }

    // MARK: - The comparison

    @Test("A chart, its saved table and the documents two people share stay theirs when a volume goes")
    func aComparisonStaysItsPeoples() async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let before = try fixture.people()
        let comparison = PersonComparison()
        for name in Self.theirs.keys.sorted() { comparison.add(try await Self.bar(name, in: before)) }
        await comparison.readDocuments(from: before, volumeIds: nil)
        await comparison.readSharedDocuments(from: before, volumeIds: nil)
        try #require(Self.drawn(comparison) == Self.theirs && comparison.sharedDocuments == [1946: 1])

        let numbers = comparison.people.map(\.rollupId)
        try await fixture.pipeline.removeVolume("volA")
        try await fixture.pipeline.consolidatePersonRollup()
        let after = try fixture.people()
        try #require(try await Self.holders(of: numbers, in: after) == ["Sokolnikov, Grigory", "Vyshinsky, Andrei"],
                     "precondition: their numbers are two other people's now")
        await comparison.readDocuments(from: after, volumeIds: nil)
        await comparison.readSharedDocuments(from: after, volumeIds: nil)
        #expect(Self.drawn(comparison) == Self.theirs)
        #expect(Self.saved(comparison) == Self.theirs)
        #expect(comparison.sharedDocuments == [1946: 1])
        #expect(try await Self.holders(of: comparison.people.map(\.rollupId), in: after) == ["Stalin, Joseph", "Truman, Harry"],
                "the number a saved table prints is the person's own")
    }

    /// Between the new numbers and the next reading, the chart goes on drawing what it had read, and it's theirs.
    @Test("What was read for someone goes with them to their new number")
    func documentsGoWithTheirPerson() async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let comparison = PersonComparison()
        for name in Self.theirs.keys.sorted() { comparison.add(try await Self.bar(name, in: try fixture.people())) }
        await comparison.readDocuments(from: try fixture.people(), volumeIds: nil)
        let numbers = comparison.people.map(\.rollupId)
        try await fixture.pipeline.removeVolume("volA")
        try await fixture.pipeline.consolidatePersonRollup()
        await comparison.findPeopleAgain(using: try fixture.people())
        #expect(comparison.people.map(\.rollupId) == numbers.map { $0 - 1 })
        #expect(Self.drawn(comparison) == Self.theirs)
        // And an index that cannot say who they are leaves the chart as it is.
        await comparison.findPeopleAgain(using: nil)
        #expect(Self.drawn(comparison) == Self.theirs)
    }

    @Test("Someone no volume names any more leaves the chart, and the network goes back to the ranking's first")
    func someoneWhoIsGoneLeaves() async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let before = try fixture.people()
        let comparison = PersonComparison(), focus = PersonNetworkFocus()
        for name in ["Hull, Cordell", "Stalin, Joseph"] { comparison.add(try await Self.bar(name, in: before)) }
        await comparison.readDocuments(from: before, volumeIds: nil)
        focus.pick(try await Self.bar("Hull, Cordell", in: before), storesGeneration: 0)
        try #require(comparison.people.count == 2 && focus.focusName == "Hull, Cordell")

        try await fixture.pipeline.removeVolume("volA")
        try await fixture.pipeline.consolidatePersonRollup()
        let after = try fixture.people()
        await comparison.readDocuments(from: after, volumeIds: nil)
        #expect(Self.drawn(comparison) == Self.theirs.filter { $0.key == "Stalin, Joseph" })
        #expect(comparison.people.map(\.canonicalName) == ["Stalin, Joseph"])
        // His number is Litvinov's now, and nothing is read by it.
        await focus.graph?.load(from: after)
        #expect(Self.partners(focus) == [])
        await focus.findPeopleAgain(using: after)
        #expect(focus.picked == nil)
        let top = try #require(try await after.topPeopleByMentions(inYearRange: 1861...1992, limit: 1).first)
        focus.follow(topRanked: top, storesGeneration: 0)
        #expect(focus.focusName == top.canonicalName)
    }

    @Test("Two people who are merged are one in the chart, and once separated it stays with the one it names")
    func mergedAndSeparated() async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let comparison = PersonComparison()
        let each = ["Hull, Cordell": [1938: 1], "Stalin, Joseph": [1945: 1, 1946: 1]]
        for name in each.keys.sorted() { comparison.add(try await Self.bar(name, in: try fixture.people())) }
        await comparison.readDocuments(from: try fixture.people(), volumeIds: nil)
        try #require(Self.drawn(comparison) == each)

        try await fixture.pipeline.consolidatePersonRollup(overrides: [
            PersonClusterOverrideData(kind: .merge, volumeIdA: "volA", refA: "p_HC1", volumeIdB: "volB", refB: "p_SJ1")])
        await comparison.readDocuments(from: try fixture.people(), volumeIds: nil)
        await comparison.readSharedDocuments(from: try fixture.people(), volumeIds: nil)
        let one = try #require(comparison.people.first)
        #expect(comparison.people.count == 1)
        #expect(Self.drawn(comparison) == [one.canonicalName: [1938: 1, 1945: 1, 1946: 1]])
        #expect(comparison.sharedDocuments.isEmpty, "one person shares nothing with themself")

        try await fixture.pipeline.consolidatePersonRollup()
        await comparison.readDocuments(from: try fixture.people(), volumeIds: nil)
        #expect(comparison.people.map(\.canonicalName) == [one.canonicalName])
        #expect(Self.drawn(comparison) == each.filter { $0.key == one.canonicalName })
    }

    // MARK: - The network

    @Test("The network's center, and who Back returns to, stay theirs when a volume goes, and it stays where the reader took it",
          arguments: [true, false])
    func theNetworkStaysItsPeoples(isPicked: Bool) async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let before = try fixture.people()
        let focus = PersonNetworkFocus()
        /// Stalin, as the ranking of the years that name him has him first.
        func first(_ people: PersonMentionStore) async throws -> PersonMentionRanking {
            try #require(try await people.topPeopleByMentions(inYearRange: 1945...1946, limit: 1).first)
        }
        let top = try await first(before)
        try #require(top.canonicalName == "Stalin, Joseph")
        if isPicked { focus.pick(ChosenPerson(top), storesGeneration: 0) } else { focus.follow(topRanked: top, storesGeneration: 0) }
        let graph = try #require(focus.graph)
        await graph.load(from: before)
        try #require(Self.partners(focus) == ["Truman, Harry"])
        graph.recenterOn(rollupId: try #require(graph.partners.first?.rollupId))
        await graph.load(from: before)
        try #require(focus.focusName == "Truman, Harry" && Self.partners(focus) == ["Stalin, Joseph"])

        try await fixture.pipeline.removeVolume("volA")
        try await fixture.pipeline.consolidatePersonRollup()
        let after = try fixture.people()
        await focus.findPeopleAgain(using: after)
        focus.follow(topRanked: try await first(after), storesGeneration: 0)
        #expect(focus.graph === graph, "a new number alone took the reader back to where the network opened")
        await graph.load(from: after)
        #expect(focus.focusName == "Truman, Harry")
        #expect(Self.partners(focus) == ["Stalin, Joseph"])
        graph.navigateBack()
        await graph.load(from: after)
        #expect(focus.focusName == "Stalin, Joseph")
        #expect(Self.partners(focus) == ["Truman, Harry"])
        #expect(!graph.canNavigateBack)
    }

    /// The graph was loaded again under a menu that was open. The number it holds is someone else's in the new graph.
    @Test("Explore Connections goes to the person the menu was opened on")
    func anOpenMenuKeepsItsPerson() async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let focus = PersonNetworkFocus()
        focus.pick(try await Self.bar("Litvinov, Maxim", in: try fixture.people()), storesGeneration: 0)
        let graph = try #require(focus.graph)
        await graph.load(from: try fixture.people())
        let node = try #require(graph.partners.first { $0.name == "Sokolnikov, Grigory" })
        try await fixture.pipeline.removeVolume("volA")
        try await fixture.pipeline.consolidatePersonRollup()
        await graph.load(from: try fixture.people())
        graph.recenterOn(rollupId: node.rollupId, name: node.name)
        await graph.load(from: try fixture.people())
        #expect(focus.focusName == "Sokolnikov, Grigory")
        #expect(Self.partners(focus) == ["Litvinov, Maxim"])
    }

    #if canImport(UIKit)
    // MARK: - The screen

    /// What gives everyone in the index another number, as the app does it.
    enum Change: CaseIterable, CustomTestStringConvertible {
        /// A volume is removed. The app opens its stores again, and then groups its people.
        case aVolumeGoes
        /// Two others are merged in People. The stores stay as they are, and only the numbers say that anything happened.
        case twoOthersAreMerged

        var testDescription: String { self == .aVolumeGoes ? "a volume goes" : "two others are merged" }
    }

    /// Person Analytics on screen, over a real index, with the two holders its charts and its network draw from.
    @MainActor
    private final class Screen {
        let state: AppState
        let comparison: PersonComparison
        let focus: PersonNetworkFocus
        private let fixture: PersonIndexFixture
        private let container: ModelContainer
        private let window: UIWindow

        init(_ fixture: PersonIndexFixture, mode: PersonAnalyticsMode) throws {
            let state = AppState(), comparison = PersonComparison(), focus = PersonNetworkFocus()
            let container = try ModelContainer.makeTestContainer()
            state.indexingPipeline = fixture.pipeline
            state.databaseURL = PersonAnalyticsRenumberingTests.database(of: fixture)
            state.personMentionStore = try fixture.people()
            let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                     "the test host has no window scene to host the screen in")
            let window = UIWindow(windowScene: scene)
            window.rootViewController = UIHostingController(
                rootView: PersonAnalyticsView(initialMode: mode, comparison: comparison, networkFocus: focus)
                    .environment(state).modelContainer(container))
            window.isHidden = false
            window.layoutIfNeeded()
            (self.state, self.comparison, self.focus) = (state, comparison, focus)
            (self.fixture, self.container, self.window) = (fixture, container, window)
        }

        /// Makes the change, and waits for the numbers to move and for the screen to have read all it reads.
        func make(_ change: Change) async throws {
            let generation = state.personRollupGeneration
            switch change {
            case .aVolumeGoes:
                try await fixture.pipeline.removeVolume("volA")
                state.refreshAfterCorpusChange(context: container.mainContext)
            case .twoOthersAreMerged:
                PersonClusterOverrideStore.merge(("volA", "p_HC1"), ("volB", "p_LM1"), context: container.mainContext)
                await PersonRollupRefresh.afterCorrection(context: container.mainContext, pipeline: fixture.pipeline, appState: state)
            }
            for _ in 0..<500 where state.personRollupGeneration == generation { try await Task.sleep(for: .milliseconds(20)) }
            try #require(state.personRollupGeneration == generation + 1, "the people were not grouped")
            try await rest()
        }

        /// Waits until nothing has been read, and no graph replaced, for half a second.
        func rest() async throws {
            var last = (-1, -1), quiet = 0
            for _ in 0..<500 where quiet < 25 {
                try await Task.sleep(for: .milliseconds(20))
                let now = (comparison.readsStarted, focus.graphSerial)
                let isBusy = comparison.isReadingDocuments || comparison.isReadingShared || focus.graph?.isLoading == true
                quiet = isBusy || now != last ? 0 : quiet + 1
                last = now
            }
            try #require(quiet == 25, "the screen was still reading after ten seconds")
        }

        /// Takes the screen down.
        func close() {
            window.isHidden = true
            window.rootViewController = nil
        }
    }

    @Test("On the screen, a chart stays its own people's", arguments: Change.allCases)
    func theScreensChart(change: Change) async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let screen = try Screen(fixture, mode: .trends)
        defer { screen.close() }
        let store = try #require(screen.state.personMentionStore)
        for name in Self.theirs.keys.sorted() { screen.comparison.add(try await Self.bar(name, in: store)) }
        await screen.comparison.readDocuments(from: store, volumeIds: nil)
        await screen.comparison.readSharedDocuments(from: store, volumeIds: nil)
        try await screen.rest()
        try #require(Self.drawn(screen.comparison) == Self.theirs)
        let numbers = screen.comparison.people.map(\.rollupId), reads = screen.comparison.readsStarted

        try await screen.make(change)
        try #require(try await Self.holders(of: numbers, in: try fixture.people()) == ["Sokolnikov, Grigory", "Vyshinsky, Andrei"],
                     "precondition: their numbers are two other people's now")
        #expect(screen.comparison.readsStarted > reads, "the screen did not read again")
        #expect(Self.drawn(screen.comparison) == Self.theirs)
        #expect(Self.saved(screen.comparison) == Self.theirs)
        #expect(screen.comparison.sharedDocuments == [1946: 1])
    }

    /// A volume that goes puts the network back to whoever it opened on, as before (#1433). A merge leaves it where the reader
    /// took it, with its Back.
    @Test("On the screen, the network stays its own people's", arguments: Change.allCases)
    func theScreensNetwork(change: Change) async throws {
        let fixture = try await Self.index()
        defer { fixture.remove() }
        let screen = try Screen(fixture, mode: .network)
        defer { screen.close() }
        let store = try #require(screen.state.personMentionStore)
        screen.focus.pick(try await Self.bar("Stalin, Joseph", in: store), storesGeneration: screen.state.readOnlyStoresGeneration)
        try await screen.rest()
        try #require(Self.partners(screen.focus) == ["Truman, Harry"])
        let graph = try #require(screen.focus.graph)
        graph.recenterOn(rollupId: try #require(graph.partners.first?.rollupId))
        try await screen.rest()
        try #require(Self.partners(screen.focus) == ["Stalin, Joseph"])

        try await screen.make(change)
        if change == .twoOthersAreMerged {
            #expect(screen.focus.focusName == "Truman, Harry")
            #expect(Self.partners(screen.focus) == ["Stalin, Joseph"])
            screen.focus.graph?.navigateBack()
            try await screen.rest()
        }
        #expect(screen.focus.focusName == "Stalin, Joseph")
        #expect(Self.partners(screen.focus) == ["Truman, Harry"])
    }
    #endif
}

// MARK: - Wiring

/// The rebind rule has to be *reached*, on both platforms (#747).
///
/// Every test above proves the rule is correct. None would notice if a view stopped observing
/// `personRollupGeneration`, or if one platform's search surface was fixed and the other left
/// holding stale ids — which is this codebase's documented recurring failure (`Dual Settings Views`,
/// `macOS Search is Separate`: a toggle hidden from every Mac user for a whole release). So these
/// read the source, in the style of `CodingStandardsAuditTests` and `ResetInventoryTests`.
@Suite("Person rollup wiring")
struct PersonRollupWiringTests {

    private func source(_ relativePath: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent(relativePath)
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("Both search surfaces re-resolve on a rollup rebuild")
    func bothSearchSurfacesObserveTheGeneration() throws {
        for path in ["FRUSExplorer/Search/SearchView.swift",      // iOS + iPadOS
                     "FRUSExplorer/App/SearchSheet.swift"] {      // the separate macOS window
            let text = try source(path)
            #expect(text.contains("appState.personRollupGeneration"),
                    "\(path) must observe personRollupGeneration (#747)")
            #expect(text.contains("refreshPersonRollupBinding"),
                    "\(path) must re-resolve through the durable anchor, not merely reload")
        }
    }

    @Test("The anchor rides the whole parameter round trip in both view models")
    func viewModelsCarryTheAnchor() throws {
        // `SearchParameters` is not Codable — `SavedSearch` flattens it into scalar columns, and
        // that flattening persists neither `personRollupId` nor `personLabel`, so a saved search
        // has never carried a rollup filter at all (that gap is #756, not this issue). What does
        // carry it is the in-memory hand-off, and it only survives if BOTH directions are wired:
        // parameters → view model on apply, and view model → parameters on emit. Miss the emit and
        // the anchor is re-captured from scratch on every round trip, quietly restoring the
        // slot-number behaviour this issue removes.
        let ios = try source("FRUSExplorer/Search/SearchViewModel.swift")
        #expect(ios.contains("personAnchor      = params.personAnchor"),
                "SearchViewModel.applyParameters must read params.personAnchor")
        #expect(ios.contains("personAnchor: personAnchor"),
                "SearchViewModel must emit personAnchor in its parameters")

        let mac = try source("FRUSExplorer/App/MacSearchViewModel.swift")
        #expect(mac.contains("filterVM.personAnchor       = parameters.personAnchor"),
                "MacSearchViewModel must push personAnchor into the shared filter view model")
        #expect(mac.contains("parameters.personAnchor     = filterVM.personAnchor"),
                "MacSearchViewModel must pull personAnchor back out again")
    }

    /// The code that runs a saved search reads its parameters through `findingPerson(using:)`, which finds the person
    /// again under the number they have now (#2210). A reader that skips it counts, collects or summarizes someone
    /// else's documents under the right name, and nothing on screen says so. Read on 2026-12-12: eleven places read a
    /// saved search's parameters, and five of them rightly do not. L174 added two that read its tags and run nothing,
    /// L172 one that counts a search, for the form of a summarization run, L194 one that reads a search for a chart, and L195
    /// one that keeps what a search finds as a working corpus.
    @Test("Everything that runs a saved search finds its person first")
    func savedSearchReadersFindThePerson() throws {
        let asItRuns = "Search finds the person as it runs, and the saved search, by its id, keeps the one the reader chooses"
        /// The lines that may read the parameters as they are saved, each with its reason.
        let asSaved = [
            "appState.openSearch(saved.searchParameters, savedSearch: saved.id, inside: gates.set, leavingOut: gates.leftOut, from: sceneID)": asItRuns,
            "searchVM.applyParameters(saved.searchParameters, savedSearch: saved.id, inside: gates.set, leavingOut: gates.leftOut)": asItRuns,
            "vm.applyParameters(saved.searchParameters, savedSearch: saved.id, inside: gates.set, leavingOut: gates.leftOut)": asItRuns,
            "let kw = search.searchParameters.keywords, !kw.isEmpty {": "it reads the words alone",
            "parameters: search.searchParameters,": "a research export carries the search as it was saved",
            "appState.filtersByDeletedTag(savedSearch.searchParameters.userTagIds, in: modelContext)":
                "it reads the tags alone, once the search has run and found nothing",
            "var parameters = search.searchParameters": "merging two tags changes the tags it keeps, and runs nothing",
        ]
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var found = 0
        var met: Set<String> = []
        for file in AppSourceTree.swiftFiles(in: root) {
            for line in try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n") {
                let code = line.trimmingCharacters(in: .whitespaces)
                guard !code.hasPrefix("//"), code.range(of: #"\b(saved|savedSearch|search)\.searchParameters"#,
                                                        options: .regularExpression) != nil else { continue }
                found += 1
                if let allowed = asSaved.keys.first(where: { code.contains($0) }) {
                    met.insert(allowed)
                } else {
                    #expect(code.contains(".searchParameters.findingPerson(using:"), """
                        \(file.lastPathComponent) reads a saved search's parameters without finding its person again: \
                        \(code). The number a saved search keeps is someone else's after the next rebuild of the people \
                        (#2210): run `searchParameters.findingPerson(using: appState.personMentionStore)`, or name the \
                        line here with the reason it runs no search.
                        """)
                }
            }
        }
        #expect(found == 16, "the scan reads every place, and no fewer: count them again when one is added")
        #expect(met == Set(asSaved.keys), "an exception whose line has gone leaves this list")
    }

    /// The view that lists the people writes the choice, and the app says that it did: for a row of either of its lists.
    @Test("A choice made in Filters goes into the saved search, from its list or from the names a typed one finds")
    func filtersKeepsTheChoice() throws {
        let text = try source("FRUSExplorer/Search/SearchFilterView.swift")
        let rows = text.components(separatedBy: .newlines).filter { $0.contains("PersonMatchRow(match:") }
        #expect(rows.count == 2)
        #expect(rows.allSatisfy { $0.hasSuffix("{ pick(match) }") }, "both lists' rows make one pick: \(rows)")
        let start = try #require(text.range(of: "private func pick(_ match: PersonNameMatch) {"))
        let body = text[start.upperBound...].prefix(1000)
        for call in ["vm.savedSearch(toKeep: match)", "SavedSearch.copies(of: savedSearch", "vm.choosePerson(match)",
                     "SavedSearchFreshnessEvaluator.keepPerson("] {
            #expect(body.contains(call), "pick(_:) no longer calls \(call)")
        }
    }

    /// Both readers take the people as an optional that may be left out, for the tests that need none. A production call
    /// that leaves them out runs a saved search by the number it was saved with (#2210). Since L194 a chart reads by the maps'
    /// reader, and so does a cloud's word that is searched inside the cloud's own set. L195's keeps a search as a corpus.
    @Test("The Word Cloud, the semantic map, Corpus Analytics and Save as Working Corpus hand their readers the index's people")
    func readersAreGivenThePeople() throws {
        for (path, call) in [("FRUSExplorer/Analytics/WordCloud/WordCloudLoader.swift", "WordCloudScopeResolver("),
                             ("FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift", "SemanticMapScopeReader("),
                             ("FRUSExplorer/Analytics/AnalyticsView.swift", "SemanticMapScopeReader("),
                             ("FRUSExplorer/Analytics/WordCloud/WordCloudView.swift", "SemanticMapScopeReader("),
                             ("FRUSExplorer/Search/SaveSetAsWorkingCorpus.swift", "WorkingCorpusSetReader(modelContext")] {
            let text = try source(path)
            let start = try #require(text.range(of: call), "\(path) no longer constructs \(call)")
            #expect(text[start.upperBound...].prefix(400).contains("personMentionStore: appState.personMentionStore"),
                    "\(path) must pass \(call) the index's people")
        }
    }

    @Test("Both search surfaces hand their view model the index's people before a run")
    func searchesAreGivenThePeople() throws {
        for path in ["FRUSExplorer/Search/SearchView.swift", "FRUSExplorer/App/SearchSheet.swift"] {
            #expect(try source(path).contains(".personMentionStore = appState.personMentionStore"),
                    "\(path): without them a recalled search runs for whoever holds the number now (#2210)")
        }
    }

    @Test("Person Analytics reads by a person's number in one place, which finds them again first")
    func analyticsFindsItsPeopleFirst() throws {
        // M-27: a correction rebuilds the rollup *without* reopening the read-only stores, so
        // `readOnlyStoresGeneration` never moves and every charted series stayed attributed to a
        // rollup id that had since become someone else. Until row L206 this asked only that the view
        // observed `personRollupGeneration`, and it did, and read again by the same ids. Whose documents
        // it draws is `PersonAnalyticsRenumberingTests`'. This holds the view to the one place.
        let text = try source("FRUSExplorer/Analytics/PersonAnalyticsView.swift")
        #expect(text.contains(".onChange(of: appState.personRollupGeneration) { _, _ in\n            reloadForScopeChange()"),
                "PersonAnalyticsView must read again when the people are numbered afresh (#747 / M-27)")
        let start = try #require(text.range(of: "final class PersonComparison {"))
        let view = text[..<start.lowerBound], comparison = text[start.upperBound...]
        for read in ["store.mentioningDocumentTrajectories(", "store.coMentionTimeline("] {
            #expect(!view.contains(read), "\(read) by a number the view holds")
            let asked = try #require(comparison.range(of: read))
            let found = try #require(comparison[..<asked.lowerBound].range(of: "await findPeopleAgain(using: store)", options: .backwards))
            #expect(!comparison[found.upperBound..<asked.lowerBound].contains("func "), "\(read) in a function that finds no one first")
        }
    }

    /// Until #2350 the lists of people looked at the name in each row alone, accents and all, so “Chou En-lai” found no one,
    /// though that is how most of the volumes print Zhou Enlai's name. Whom a name finds is the kit's (`PersonFilterIndexTests`,
    /// `PersonSpellingsTests`); this and the two tests after it hold each screen to it.
    @Test("People looks through the names the volumes print, and says which one it was")
    func peopleLooksThroughThePrintedNames() throws {
        try looksThroughThePrintedNames("FRUSExplorer/Browser/PersonIndexView.swift")
    }

    /// The issue doesn't name this one. *Merge with another person…* opens it, and so does a scope's *Add Volumes by Person*.
    @Test("The list a person is merged from looks through the names the volumes print, and says which one it was")
    func mergeListLooksThroughThePrintedNames() throws {
        try looksThroughThePrintedNames("FRUSExplorer/Browser/PersonCorrectionsView.swift")
    }

    /// Fails unless the list in `path`, which holds everyone, looks through the kit's names and says the spelling that matched.
    private func looksThroughThePrintedNames(_ path: String) throws {
        let text = try source(path)
        for call in ["spellings.matching(", "try await store.spellings()", "printedSpelling(of: ", "filter(found.includes)",
                     "PrintedSpelling.line"] {
            #expect(text.contains(call), "\(path) no longer calls \(call)")
        }
        #expect(!text.contains("name.lowercased()") && !text.contains("name.folding("), "\(path) looks at people's own names alone")
    }

    @Test("Person Analytics' two fields ask the index for a name, as Search's Person filter does, and say which one it was")
    func analyticsAsksForThePrintedNames() throws {
        let analytics = try source("FRUSExplorer/Analytics/PersonAnalyticsView.swift")
        #expect(analytics.components(separatedBy: ".task(id: personSearchKey) { await runPersonSearch() }").count - 1 == 2)
        #expect(analytics.components(separatedBy: "foundPerson(result)").count - 1 == 2, "both lists' rows say the spelling")
        // The comparison's field is halfway down a page that scrolls. Where an iPhone's keyboard is up, it covers whatever the
        // field lists, unless the field moves to the top.
        #expect(analytics.contains(".modifier(PersonFieldAboveItsPeople(isListing: !searchResults.isEmpty))")
                && analytics.contains(".id(PersonFieldAboveItsPeople.fieldID)"), "the keyboard covers the people found")
        let start = try #require(analytics.range(of: "private func runPersonSearch() async {"))
        let end = try #require(analytics.range(of: "\n    }\n", range: start.upperBound..<analytics.endIndex))
        let lookup = analytics[start.upperBound..<end.lowerBound]
        let asked = try #require(lookup.range(of: "store.peopleMatchingName(name)"))
        let written = try #require(lookup.range(of: "searchResults = found"))
        // A task is cancelled by the next letter, and by an emptied field. Its answer comes all the same.
        #expect(lookup[asked.upperBound..<written.lowerBound].contains("guard !Task.isCancelled else { return }"),
                "a slow answer to an earlier letter would take the place of a later one's")
    }

    @Test("A person's page records a merge under the two people's main entries")
    func theMergeIsRecordedUnderTheMainEntries() throws {
        let page = try source("FRUSExplorer/Browser/PersonIndexView.swift")
        #expect(page.contains("PersonClusterOverrideStore.entriesToMerge(myRollup, otherRollupId, in: store)"))
        #expect(!page.contains("representativeMember("), "that's each person's first entry in order of volume")
    }

    @Test("Both volume hubs reconsolidate the rollup after a corpus change")
    func bothHubsReconsolidate() throws {
        // M-14: adding or removing volumes changed `persons` but left the rollup standing, so the
        // People browser listed people from removed volumes — with their old counts — until the
        // next launch. Reopening connections is not recomputing derived data.
        for path in ["FRUSExplorer/Settings/MacVolumesStorageHub.swift",
                     "FRUSExplorer/Settings/VolumesStorageHubView.swift"] {
            let text = try source(path)
            #expect(text.contains("refreshAfterCorpusChange"),
                    "\(path) must route corpus changes through refreshAfterCorpusChange (#747)")
            #expect(!text.contains("appState.refreshReadOnlyStores()"), """
                \(path) still calls refreshReadOnlyStores() directly. That reopens connections \
                without recomputing person_rollup, which is the M-14 defect — use \
                appState.refreshAfterCorpusChange(context:) instead.
                """)
        }
    }

    @Test("refreshAfterCorpusChange reopens the stores before it does anything else")
    func corpusChangeStillSatisfiesTheReindexContract() throws {
        // #275's contract — VACUUM and reindex swap the database file under the boot-once
        // read-only connections, so they must be recreated or every dashboard reads empty for the
        // rest of the session. Both storage hubs now reach that through
        // `refreshAfterCorpusChange`, so `IndexCompactionTests` accepts the delegating call; this
        // is the assertion that makes that acceptance safe. If the delegation is ever removed,
        // #275 regresses silently on every hub action at once.
        let text = try source("FRUSExplorer/App/AppState.swift")
        let start = try #require(text.range(of: "func refreshAfterCorpusChange(context:"))
        let body = String(text[start.lowerBound...].prefix(600))
        #expect(body.contains("refreshReadOnlyStores()"),
                "refreshAfterCorpusChange must reopen the read-only stores (#275)")

        // And it must do so BEFORE the async rollup work, not after: the whole point is that the
        // connections are usable the moment the hub action returns.
        let reopen = try #require(body.range(of: "refreshReadOnlyStores()"))
        if let asyncWork = body.range(of: "Task {") {
            #expect(reopen.lowerBound < asyncWork.lowerBound,
                    "the stores must be reopened synchronously, before the rollup task is spawned")
        }
    }

    @Test("Corrections raise the signal through the choke point, not by hand")
    func correctionSitesUseTheChokePoint() throws {
        for path in ["FRUSExplorer/Browser/PersonIndexView.swift",
                     "FRUSExplorer/Browser/PersonCorrectionsView.swift"] {
            let text = try source(path)
            #expect(text.contains("PersonRollupRefresh.afterCorrection"),
                    "\(path) must rebuild through PersonRollupRefresh (#747)")
            let handRolled = text
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map(String.init)
                .filter { line in
                    let t = line.trimmingCharacters(in: .whitespaces)
                    return !t.hasPrefix("//") && t.contains("personRollupGeneration += 1")
                }
            #expect(handRolled.isEmpty, """
                \(path) bumps personRollupGeneration by hand: \(handRolled.joined(separator: " | ")). \
                That is how the third correction site came to raise no signal at all — route the \
                rebuild through PersonRollupRefresh, which raises it as part of rebuilding.
                """)
        }
    }
}
