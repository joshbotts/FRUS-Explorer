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
import Testing
@testable import FRUSExplorer

// MARK: - Watermark

/// The `SavedSearch` freshness watermark's storage contract (W-5 / #266).
@Suite("SavedSearch freshness watermark")
@MainActor
struct SavedSearchFreshnessWatermarkTests {

    private func makeSearch() -> SavedSearch {
        var params = SearchParameters()
        params.keywords = "vietnam"
        return SavedSearch(name: "Test", parameters: params)
    }

    @Test("A record starts with no watermark — never run means no badge, not a fake zero")
    func startsNil() {
        #expect(makeSearch().freshness == nil)
    }

    @Test("recordRun stores the exact count, the time, and the volume count")
    func recordRunStores() throws {
        let search = makeSearch()
        search.recordRun(matchCount: 42, indexedVolumeCount: 12)
        let mark = try #require(search.freshness)
        #expect(mark.matchCountAtLastRun == 42)
        #expect(mark.indexedVolumeCountAtLastRun == 12)
        #expect(try #require(mark.lastRunAt).timeIntervalSinceNow > -60)
    }

    @Test("A nil-count run CLEARS the baseline rather than keeping a stale one")
    func nilCountRunClearsBaseline() throws {
        let search = makeSearch()
        search.recordRun(matchCount: 42, indexedVolumeCount: 12)
        search.recordRun(matchCount: nil, indexedVolumeCount: 13)
        let mark = try #require(search.freshness)
        // The user just SAW the current results via the hand-off; the old baseline would
        // keep claiming "+N" about results already seen. Cleared, for the evaluator to
        // backfill.
        #expect(mark.matchCountAtLastRun == nil)
        #expect(mark.lastRunAt != nil)
    }

    @Test("A corrupt blob degrades to no watermark, never a crash")
    func corruptBlobIsNil() {
        let search = makeSearch()
        search.freshnessData = Data("not json".utf8)
        #expect(search.freshness == nil)
    }

    @Test("Unknown fields are ignored and a wrong-typed field degrades per-field")
    func tolerantDecoding() throws {
        // A blob from a future build: an extra field, and one field of the wrong type.
        // Date rides as a Double (JSONDecoder's default deferredToDate), so 0 = epoch.
        let json = """
        {"lastRunAt": 0, "matchCountAtLastRun": "twelve", "someFutureField": true}
        """
        let mark = try JSONDecoder().decode(SavedSearchFreshness.self, from: Data(json.utf8))
        #expect(mark.lastRunAt == Date(timeIntervalSinceReferenceDate: 0))
        #expect(mark.matchCountAtLastRun == nil)   // wrong type → that field only degrades
        #expect(mark.indexedVolumeCountAtLastRun == nil)
    }

    @Test("The stamper reaches SavedSearch — the merge tiebreaker the record never had")
    func stamperReachesSavedSearch() throws {
        let container = try ModelContainer(
            for: SavedSearch.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let context = container.mainContext
        let stamper = ModelModificationStamper()
        stamper.start(observing: context)
        defer { stamper.stop() }
        let epoch = Date(timeIntervalSince1970: 0)

        let search = makeSearch()
        context.insert(search)
        try context.save()
        search.lastModified = epoch
        try context.save()

        search.recordRun(matchCount: 5, indexedVolumeCount: 1)
        try context.save()
        #expect(try #require(search.lastModified) > epoch)
    }
}

// MARK: - Verdict

/// The freshness verdict arithmetic (W-5 / #266).
@Suite("SavedSearch freshness verdict")
struct SavedSearchFreshnessVerdictTests {

    @Test("Growth yields the exact positive delta")
    func growthIsDelta() async {
        #expect(await SavedSearchFreshnessEvaluator.verdict(current: 50, baseline: 42) == 8)
        #expect(await SavedSearchFreshnessEvaluator.verdict(current: 1, baseline: 0) == 1)
    }

    @Test("No change and shrinkage both yield no badge")
    func noGrowthIsNil() async {
        #expect(await SavedSearchFreshnessEvaluator.verdict(current: 42, baseline: 42) == nil)
        // Results going AWAY (a removed volume) is not news the NEW capsule should claim.
        #expect(await SavedSearchFreshnessEvaluator.verdict(current: 30, baseline: 42) == nil)
    }
}

// MARK: - Evaluator over a live index

/// The evaluator end to end (W-5 / #266): a real pipeline, a real `SearchService.searchCount`,
/// a real SwiftData record — so the baseline/backfill/verdict seams are the shipped ones.
@Suite("SavedSearch freshness evaluator")
@MainActor
struct SavedSearchFreshnessEvaluatorTests {

    /// One volume, two documents mentioning "vietnam"; a second volume adds a third.
    private func writeVolume(to url: URL, volumeId: String, docs: [(String, String)]) throws {
        let blocks = docs.map {
            "<div type=\"document\" xml:id=\"\($0.0)\" n=\"\($0.0)\"><head>\($0.0)</head><p>\($0.1)</p></div>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>2003</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">\(blocks)</div></body></text>
        </TEI>
        """
        try xml.data(using: .utf8)!.write(to: url)
    }

    private func makeContext() throws -> (ModelContainer, ModelContext) {
        let container = try ModelContainer(
            for: SavedSearch.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        return (container, container.mainContext)
    }

    @Test("New results since the recorded baseline badge with the exact delta")
    func newResultsBadge() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFreshness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let (pipeline, store) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                        volumeId: "frus1969-76v01",
                        docs: [("d1", "vietnam negotiations"), ("d2", "vietnam ceasefire")])
        try await pipeline.indexVolume("frus1969-76v01")
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let (container, context) = try makeContext()
        _ = container
        var params = SearchParameters()
        params.keywords = "vietnam"
        let search = SavedSearch(name: "Vietnam", parameters: params)
        context.insert(search)
        // The last run, on this device, saw 1 result; the index now holds 2. A run that names no device, as this test
        // made it until #2264, is one this device didn't count, so it would take its own count first and show nothing.
        search.recordRun(matchCount: 1, indexedVolumeCount: 1, device: "iPhone")
        try context.save()

        let verdict = await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: service, people: nil, context: context, device: "iPhone")
        #expect(verdict == 1)
    }

    @Test("Never run means no badge; a nil baseline is backfilled once, silently")
    func neverRunAndBackfill() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFreshness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let (pipeline, store) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                        volumeId: "frus1969-76v01",
                        docs: [("d1", "vietnam negotiations"), ("d2", "vietnam ceasefire")])
        try await pipeline.indexVolume("frus1969-76v01")
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let (container, context) = try makeContext()
        _ = container
        var params = SearchParameters()
        params.keywords = "vietnam"
        let search = SavedSearch(name: "Vietnam", parameters: params)
        context.insert(search)
        try context.save()

        // Never run: no watermark, no badge, and no watermark invented.
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: service, people: nil, context: context) == nil)
        #expect(search.freshness == nil)

        // A hand-off run: time stamped, count unknown.
        search.recordRun(matchCount: nil, indexedVolumeCount: 1)
        try context.save()
        let lastRun = search.freshness?.lastRunAt

        // First evaluation backfills the baseline (2) without advancing lastRunAt — no badge.
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: service, people: nil, context: context) == nil)
        #expect(search.freshness?.matchCountAtLastRun == 2)
        #expect(search.freshness?.lastRunAt == lastRun)

        // The corpus grows; the next evaluation badges against the backfilled baseline.
        try writeVolume(to: volDir.appendingPathComponent("frus1969-76v02.xml"),
                        volumeId: "frus1969-76v02",
                        docs: [("d1", "vietnam aftermath")])
        try await pipeline.indexVolume("frus1969-76v02")
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: service, people: nil, context: context) == 1)
    }

    /// A recalled search runs inside the applied working corpus, as any search does (#1646), so the total on screen is
    /// the corpus's. Both hosts stamped that total as the baseline, so the next time the list appeared every match
    /// outside the corpus read as new. The stamp is the saved search's own count now, the one the badge compares.
    @Test("A recall inside a working corpus is stamped with the saved search's own count, and no badge is invented")
    func recallInsideACorpusStampsItsOwnCount() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFreshness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let (pipeline, store) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                        volumeId: "frus1969-76v01",
                        docs: [("d1", "vietnam negotiations"), ("d2", "vietnam ceasefire")])
        try await pipeline.indexVolume("frus1969-76v01")
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let (container, context) = try makeContext()
        _ = container
        let search = SavedSearch(name: "Vietnam", parameters: SearchParameters(keywords: "vietnam"))
        context.insert(search)
        try context.save()

        // The recall, as the Saved Searches list makes it, on a screen with a corpus of one document applied.
        let vm = SearchViewModel(searchService: service)
        vm.appliedSet = NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: UUID()), name: "One",
                                         documentKeys: ["frus1969-76v01/d1"])
        vm.searchMode = .keywords
        vm.applyParameters(search.searchParameters)
        await vm.search()
        #expect(vm.results.map(\.documentId) == ["d1"], "precondition: the recall ran inside the corpus")
        let screenTotal = try #require(vm.totalMatchCount)
        #expect(SavedSearchFreshnessEvaluator.verdict(current: 2, baseline: screenTotal) == 1, """
            precondition: the screen's total taken as the baseline badges the match outside the corpus as new.
            """)

        await SavedSearchFreshnessEvaluator.recordRun(of: search, service: service, people: nil, indexedVolumeCount: 1,
                                                      context: context)
        #expect(search.freshness?.matchCountAtLastRun == 2, "the stamp is the saved search's own count")
        #expect(search.freshness?.lastRunAt != nil)
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: service, people: nil, context: context) == nil,
                "nothing is new: the badge and its baseline count the same search")
    }

    /// *Documents only* keeps a historical text printed in front and leaves out a page the editors wrote, and an index from
    /// before version 81 has one mark for both, so it leaves out both (the owner's answer 822). A count taken on one would
    /// be short, and the text would read as new once the update had made the index again.
    @Test("A Documents only search is counted once the index can tell which front matter to leave out, and not before")
    func documentsOnlyWaitsForTheIndex() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFreshness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let suite = "SavedSearchFreshness-\(UUID().uuidString)"
        let stamps = makeIsolatedStamps(suite)
        defer { removeIsolatedStamps(suite) }
        let (pipeline, store) = try await makeTestPipeline(dir: dir, isolatedStamps: suite)
        try writeVolume(to: dir.appendingPathComponent("volumes/frus1969-76v01.xml"), volumeId: "frus1969-76v01",
                        docs: [("d1", "vietnam negotiations"), ("d2", "vietnam ceasefire")])
        try await pipeline.indexVolume("frus1969-76v01")
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        let (container, context) = try makeContext()
        _ = container

        /// What a saved search of `type` counts on this index, once it has been run and looked at.
        func counted(_ type: DocumentTypeFilter, frontMatter: Bool = true) async throws -> Int? {
            let search = SavedSearch(name: "Vietnam", parameters: SearchParameters(
                keywords: "vietnam", documentTypeFilter: type, includeFrontMatter: frontMatter))
            context.insert(search)
            await SavedSearchFreshnessEvaluator.recordRun(of: search, service: service, people: nil, indexedVolumeCount: 1,
                                                          context: context, device: "iPhone")
            #expect(search.freshness?.lastRunAt != nil, "the run is recorded, with a count or without")
            #expect(await SavedSearchFreshnessEvaluator.newResultCount(
                for: search, service: service, people: nil, context: context, device: "iPhone") == nil)
            return search.freshness?.matchCountAtLastRun
        }
        stamps.set(80, forKey: IndexingPipeline.dateIndexVersionKey)
        #expect(try await counted(.documentsOnly) == nil)
        // No other search asks the index to tell them apart.
        #expect(try await counted(.documentsOnly, frontMatter: false) == 2)
        #expect(try await counted(.all) == 2)
        #expect(try await counted(.editorialNotesOnly) == 0)
        stamps.set(IndexingPipeline.historicalFrontMatterIndexVersion, forKey: IndexingPipeline.dateIndexVersionKey)
        #expect(try await counted(.documentsOnly) == 2)
    }

    /// A saved search keeps the number its person had when it was saved, and the next rebuild of the people gives that
    /// number to someone else (#2210). Here it has gone from Ayub Khan, with one document, to Adenauer, with three, so a
    /// count by the number finds two documents that are new to nobody.
    @Test("A badge counts the saved person's documents, not those of whoever holds the number now")
    func badgeCountsTheSavedPerson() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let adenauer = try await fixture.person("volB", "p_AK1")
        let (container, context) = try makeContext()
        _ = container
        let search = SavedSearch(name: "Ayub Khan", parameters: SearchParameters(
            personRollupId: adenauer.rollupId, personLabel: "Ayub Khan, Mohammad"))
        context.insert(search)
        search.recordRun(matchCount: 1, indexedVolumeCount: 4)
        #expect(try await fixture.service.searchCount(parameters: search.searchParameters) == 3,
                "precondition: counted by the number alone, two of Adenauer's documents read as new")
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: fixture.service, people: nil, context: context) == nil,
                "with nobody to look the person up among, there is no count")

        let people = try fixture.people()
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: fixture.service, people: people, context: context) == nil)
        await SavedSearchFreshnessEvaluator.recordRun(of: search, service: fixture.service, people: people,
                                                      indexedVolumeCount: 4, context: context)
        #expect(search.freshness?.matchCountAtLastRun == 1, "a run is stamped with the same count")
    }

    /// The mark is shared by the reader's devices. Here it comes from one that has every volume, to one that is still
    /// indexing, or that has no volume that names Adenauer. Either finds nothing for him, and a zero left in the mark would
    /// read on the first device as 873 new results.
    @Test("A device that can't find the person takes no count, and leaves the mark to those that can", arguments: [false, true])
    func noCountWithoutThePerson(gathered: Bool) async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let name = gathered ? "Rusk, Dean" : "Adenauer, Konrad"
        try fixture.replacePeople([.init(id: 1, name: name, entries: [("volB", "p_AK1", name)])], gathered: gathered)
        let people = try fixture.people()
        let (container, context) = try makeContext()
        _ = container
        let search = SavedSearch(name: "Adenauer", parameters: SearchParameters(
            personRollupId: 1, personLabel: "Adenauer, Konrad"))
        context.insert(search)
        search.recordRun(matchCount: 873, indexedVolumeCount: 553)
        let mark = search.freshnessData
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: fixture.service, people: people, context: context) == nil)
        #expect(search.freshnessData == mark)

        await SavedSearchFreshnessEvaluator.recordRun(of: search, service: fixture.service, people: people,
                                                      indexedVolumeCount: 4, context: context)
        #expect(search.freshness?.hasRun == true)
        #expect(search.freshness?.matchCountAtLastRun == nil, "opened here, it leaves no zero to compare with either")
    }

    /// 1.0 to 1.1.1 kept the first of a person's records in order of volume, and a search saved since keeps the one that most
    /// documents name them by (#2429). An older search isn't moved to it: another record signs it as another search.
    @Test("A search already saved keeps the record it has: it's signed as it was, and its new results aren't counted afresh")
    func savedSearchKeepsItsRecord() async throws {
        let fixture = try await PersonIndexFixture(PersonIndexFixture.ruskInThree)
        defer { fixture.remove() }
        let people = try fixture.people()
        let (container, context) = try makeContext()
        _ = container
        let first = PersonRollupAnchor(volumeId: "volA", ref: "p_RD1")
        let rusk = try await fixture.person("volA", "p_RD1")
        let search = SavedSearch(name: "Rusk", parameters: SearchParameters(
            personRollupId: rusk.rollupId, personLabel: "Rusk, Dean", personAnchor: first))
        context.insert(search)
        search.recordRun(matchCount: 5, indexedVolumeCount: 3, byPerson: true, device: "iPad")
        let (saved, mark) = (search.parametersData, search.freshnessData)

        let found = await search.searchParameters.findingPerson(using: people)
        #expect(found.personAnchor == first)
        #expect(SearchScopeSignature.signature(for: found) == SearchScopeSignature.signature(for: search.searchParameters))
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: fixture.service, people: people, context: context, device: "iPad") == 2,
                "seven documents now, where there were five")
        #expect(search.freshnessData == mark)
        #expect(search.parametersData == saved)
        // One saved now is signed as another search, which is why the older ones stay as they are.
        var new = search.searchParameters
        new.personBinding = PersonFilterBinding(try #require(try await people.peopleMatchingName("rusk").people.first))
        #expect(SearchScopeSignature.signature(for: new) != SearchScopeSignature.signature(for: found))
    }

    // MARK: - A search saved with one volume's id in place of a person (#2210)

    /// 1.1 counted such a search by the id, which finds one of Adenauer's three documents. The same search finds all three
    /// in 1.1.1, with nothing new in the index.
    @Test("A search that finds its person for the first time shows no badge for the documents it always should have found")
    func findingThePersonIsNotNews() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let (container, context) = try makeContext()
        _ = container
        let search = SavedSearch(name: "Adenauer and Berlin", parameters: SearchParameters(personRef: "p_AK3"))
        context.insert(search)
        search.recordRun(matchCount: 1, indexedVolumeCount: 4)
        let saved = search.parametersData
        #expect(SavedSearchFreshnessEvaluator.verdict(current: 3, baseline: 1) == 2, "precondition: compared, two are new")
        for _ in 0..<2 {
            #expect(await SavedSearchFreshnessEvaluator.newResultCount(
                for: search, service: fixture.service, people: people, context: context, device: "iPad") == nil)
            #expect(search.freshness?.count(of: "iPad")
                    == SavedSearchFreshness.DeviceCount(device: "iPad", matchCount: 3, countedByPerson: true))
            // The run's own count stays for a device still on 1.1, which counts the search by the id, as it did (#2264).
            #expect(search.freshness?.matchCountAtLastRun == 1)
        }
        #expect(search.parametersData == saved, "the search itself is left as it was saved")
    }

    /// The saved search Filters lists two people for, stored twice under one id, as 1.1 left it.
    private func savedForTwoPeople(in context: ModelContext) throws -> [SavedSearch] {
        var parameters = SearchParameters(keywords: "berlin", personRef: "p_AK1")
        parameters.includeNotes = false
        let copies = [SavedSearch(name: "Adenauer and Berlin", parameters: parameters),
                      SavedSearch(name: "Adenauer and Berlin", parameters: parameters)]
        copies[1].id = copies[0].id
        for copy in copies {
            context.insert(copy)
            copy.recordRun(matchCount: 2, indexedVolumeCount: 4)
        }
        try context.save()
        return copies
    }

    @Test("The reader's choice goes into every copy of the saved search, changes nothing else of it, and is no news")
    func choiceIsKept() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let (container, context) = try makeContext()
        _ = container
        let copies = try savedForTwoPeople(in: context)
        let other = SavedSearch(name: "Another", parameters: SearchParameters(personRef: "p_AK1"))
        context.insert(other)
        var expected = copies[0].searchParameters
        let adenauer = try #require(try await people.people(withEntry: "p_AK1").first)
        expected.personBinding = PersonFilterBinding(adenauer)

        await SavedSearchFreshnessEvaluator.keepPerson(
            PersonFilterBinding(adenauer), in: copies[0].id, service: fixture.service, people: people,
            indexedVolumeCount: 4, context: context)
        for copy in copies {
            #expect(copy.searchParameters == expected, "the person, and nothing else")
            #expect(copy.personRef.isEmpty, "a version that reads the columns alone is not left the id")
            #expect(copy.freshness?.matchCountAtLastRun == 3)
            #expect(copy.freshness?.countedByPerson == true)
            #expect(await SavedSearchFreshnessEvaluator.newResultCount(
                for: copy, service: fixture.service, people: people, context: context) == nil,
                    "Adenauer's three documents against the two counted before are not one new result")
        }
        #expect(try await fixture.documents(copies[0].searchParameters.findingPerson(using: people))
                == ["volB/d1", "volB/d2", "volC/d1"], "what a smart collection reads, which has nobody to ask")
        #expect(other.searchParameters.personRef == "p_AK1", "another saved search keeps its id")
    }

    @Test("A choice made while the opened search is being counted keeps its own count")
    func choiceWhileCounting() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let (container, context) = try makeContext()
        _ = container
        let search = try savedForTwoPeople(in: context)[0]
        let khan = try #require(try await people.people(withEntry: "p_AK1").last)
        let opened = Task {
            await SavedSearchFreshnessEvaluator.recordRun(of: search, service: fixture.service, people: people,
                                                          indexedVolumeCount: 4, context: context)
        }
        await Task.yield()
        await SavedSearchFreshnessEvaluator.keepPerson(
            PersonFilterBinding(khan), in: search.id, service: fixture.service, people: people,
            indexedVolumeCount: 4, context: context)
        await opened.value
        #expect(search.freshness?.matchCountAtLastRun == 1, "Ayub Khan's one document, not the three the id finds")
        #expect(search.freshness?.countedByPerson == true)
    }

    @Test("A second choice is never counted against the first one's documents")
    func secondChoiceHasNoBaseline() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let (container, context) = try makeContext()
        _ = container
        let search = try savedForTwoPeople(in: context)[0]
        let both = try await people.people(withEntry: "p_AK1")
        await SavedSearchFreshnessEvaluator.keepPerson(
            PersonFilterBinding(try #require(both.last)), in: search.id, service: fixture.service, people: people,
            indexedVolumeCount: 4, context: context)
        #expect(search.freshness?.matchCountAtLastRun == 1, "Ayub Khan's")

        // The app closed before the new count, or another device that has been sent the choice alone.
        _ = SavedSearch.setPerson(PersonFilterBinding(try #require(both.first)), of: search.id, in: context)
        #expect(await SavedSearchFreshnessEvaluator.newResultCount(
            for: search, service: fixture.service, people: people, context: context) == nil,
                "Adenauer's three documents against Ayub Khan's one are not two new results")
        #expect(search.freshness?.matchCountAtLastRun == 3)
    }

    @Test("A choice writes nothing where the saved search is gone, or has since been saved for no one")
    func choiceWithNowhereToGo() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let (container, context) = try makeContext()
        _ = container
        let khan = PersonFilterBinding(try #require(try await fixture.people().people(withEntry: "p_AK1").last))
        let imported = SavedSearch(name: "Berlin", parameters: SearchParameters(keywords: "berlin"))
        context.insert(imported)
        try context.save()
        #expect(SavedSearch.setPerson(khan, of: imported.id, in: context).isEmpty)
        #expect(imported.searchParameters == SearchParameters(keywords: "berlin"))
        #expect(SavedSearch.setPerson(khan, of: UUID(), in: context).isEmpty)
    }

    // MARK: - Two devices, one saved search (#2264)

    /// One saved search, as iCloud gives it to a Mac and an iPhone that hold different volumes. No simulator here signs
    /// into iCloud, so each device is an index of its own over the one record, and names itself as the app does.
    @Test("Each device's badge counts what is new on that device, over the one record the devices share")
    func twoDevicesOverOneRecord() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFreshness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        // The Mac holds two volumes, with three documents that mention Vietnam; the iPhone holds the first, with two.
        let first: [(String, String)] = [("d1", "vietnam negotiations"), ("d2", "vietnam ceasefire")]
        let macDir = dir.appendingPathComponent("mac"), phoneDir = dir.appendingPathComponent("iphone")
        let (macPipeline, macStore) = try await makeTestPipeline(dir: macDir)
        try writeVolume(to: macDir.appendingPathComponent("volumes/frus1969-76v01.xml"), volumeId: "frus1969-76v01",
                        docs: first)
        try writeVolume(to: macDir.appendingPathComponent("volumes/frus1969-76v02.xml"), volumeId: "frus1969-76v02",
                        docs: [("d1", "vietnam aftermath")])
        try await macPipeline.indexVolume("frus1969-76v01")
        try await macPipeline.indexVolume("frus1969-76v02")
        let mac = SearchService(fts5Store: macStore, pipeline: macPipeline)
        let (phonePipeline, phoneStore) = try await makeTestPipeline(dir: phoneDir)
        try writeVolume(to: phoneDir.appendingPathComponent("volumes/frus1969-76v01.xml"), volumeId: "frus1969-76v01",
                        docs: first)
        try await phonePipeline.indexVolume("frus1969-76v01")
        let iPhone = SearchService(fts5Store: phoneStore, pipeline: phonePipeline)

        let (container, context) = try makeContext()
        _ = container
        let search = SavedSearch(name: "Vietnam", parameters: SearchParameters(keywords: "vietnam"))
        context.insert(search)
        try context.save()
        func newResults(on device: String, _ service: SearchService) async -> Int? {
            await SavedSearchFreshnessEvaluator.newResultCount(for: search, service: service, people: nil,
                                                               context: context, device: device)
        }

        // You run it on the iPhone, and the Mac looks: it takes its own count and shows nothing new. In 1.1 it showed
        // the match in the volume the iPhone doesn't hold as new.
        await SavedSearchFreshnessEvaluator.recordRun(of: search, service: iPhone, people: nil, indexedVolumeCount: 1,
                                                      context: context, device: "iPhone")
        #expect(await newResults(on: "Mac", mac) == nil, "nothing is new on the Mac")
        #expect(await newResults(on: "Mac", mac) == nil)
        #expect(await newResults(on: "iPhone", iPhone) == nil)

        // You run it on the Mac, and the iPhone looks: it takes its own count, and the Mac's stays.
        await SavedSearchFreshnessEvaluator.recordRun(of: search, service: mac, people: nil, indexedVolumeCount: 2,
                                                      context: context, device: "Mac")
        #expect(await newResults(on: "iPhone", iPhone) == nil)
        #expect(search.freshness?.deviceCounts == [.init(device: "Mac", matchCount: 3), .init(device: "iPhone", matchCount: 2)])
        #expect(search.freshness?.matchCountAtLastRun == 3, "the run's own count, which a device on 1.1 reads")

        // The iPhone downloads a volume the Mac doesn't hold: one is new there. In 1.1 it showed none, its 3 against the
        // Mac's 3. Nothing is new on the Mac.
        try writeVolume(to: phoneDir.appendingPathComponent("volumes/frus1969-76v03.xml"), volumeId: "frus1969-76v03",
                        docs: [("d1", "vietnam reconstruction")])
        try await phonePipeline.indexVolume("frus1969-76v03")
        #expect(await newResults(on: "iPhone", iPhone) == 1, "the iPhone's own new document")
        #expect(await newResults(on: "Mac", mac) == nil)

        // You run it on the Mac again: the iPhone's badge goes, as the manuals say, and it takes its count afresh.
        await SavedSearchFreshnessEvaluator.recordRun(of: search, service: mac, people: nil, indexedVolumeCount: 2,
                                                      context: context, device: "Mac")
        #expect(await newResults(on: "iPhone", iPhone) == nil)
        #expect(search.freshness?.count(of: "iPhone")?.matchCount == 3)
    }
}

// MARK: - A device's name (#2264)

/// The name a device goes by in a saved search's counts: a random one each device makes for itself and keeps in its own
/// settings, which don't sync (#2264, the owner's answer 626). Each test reads a settings store of its own, standing in
/// for one install's, so none touches the name the test host's own runs go by.
@Suite("A device's name in a saved search's counts")
@MainActor
struct SavedSearchDeviceNameTests {

    private let iPhone = "B83A61D2-7F0C-4E19-8D5A-2C9E4B1F6A07"
    private let mac = "4E5F0C8A-2D41-4C67-9B0E-6A1D3F7C2B90"

    /// Settings that start empty, as an install's do, under a name no other test uses.
    private func freshSettings() throws -> (defaults: UserDefaults, suite: String) {
        let suite = "L145-device-name-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: suite)), suite)
    }

    @Test("A device makes its name once, at random, and keeps it in its own settings")
    func madeOnceAndKept() throws {
        let (defaults, suite) = try freshSettings()
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(defaults.string(forKey: SavedSearchFreshnessEvaluator.thisDeviceKey) == nil, "precondition: no name yet")
        let name = SavedSearchFreshnessEvaluator.deviceName(in: defaults)
        #expect(UUID(uuidString: name) != nil, "a random identifier, which says nothing about the device")
        #expect(defaults.string(forKey: SavedSearchFreshnessEvaluator.thisDeviceKey) == name)
        #expect(SavedSearchFreshnessEvaluator.deviceName(in: defaults) == name, "asked again, the same name")
    }

    /// A reinstall deletes the app's settings with it. The device's old count stays in the search's record, under a name
    /// nothing goes by any more, until the search is next run.
    @Test("A reinstall, whose settings start empty, gives the device a new name, which takes a count of its own")
    func aReinstallIsANewDevice() throws {
        let (before, first) = try freshSettings()
        let (after, second) = try freshSettings()
        defer {
            before.removePersistentDomain(forName: first)
            after.removePersistentDomain(forName: second)
        }
        let old = SavedSearchFreshnessEvaluator.deviceName(in: before)
        let new = SavedSearchFreshnessEvaluator.deviceName(in: after)
        #expect(old != new)

        let mark = SavedSearchFreshness.run(at: .now, matchCount: 2_584, indexedVolumeCount: 10, device: old)
        #expect(mark.evaluation(currentCount: 3_499, device: old) == .newResults(915), "precondition: under the old name")
        guard case .backfill(let kept) = mark.evaluation(currentCount: 3_499, device: new) else {
            Issue.record("the reinstalled device compared with a count it never took")
            return
        }
        #expect(kept.count(of: new)?.matchCount == 3_499, "it takes its own, and shows nothing new that time")
        #expect(kept.count(of: old)?.matchCount == 2_584)
    }

    @Test("The research export carries no device's name or count, only the run's three values")
    func theExportNamesNoDevice() throws {
        let container = try ModelContainer(
            for: Schema(ModelContainer.frusModelTypes),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let context = container.mainContext
        let search = SavedSearch(name: "Berlin", parameters: SearchParameters(keywords: "berlin"))
        context.insert(search)
        // Run on the iPhone; the Mac then takes its own count, as its first look does.
        search.recordRun(matchCount: 2_584, indexedVolumeCount: 10, device: iPhone)
        let ran = try #require(search.freshness)
        guard case .backfill(let kept) = ran.evaluation(currentCount: 16_273, device: mac) else {
            Issue.record("precondition: the Mac takes its own count")
            return
        }
        search.freshnessData = kept.encoded
        try context.save()
        let stored = String(decoding: try #require(search.freshnessData), as: UTF8.self)
        #expect(stored.contains(iPhone) && stored.contains(mac), "precondition: the stored mark holds both names")

        let envelope = try ResearchDataExporter.makeEnvelope(modelContext: context, includeGeneratedSummaries: false)
        let exported = String(decoding: try ResearchDataExporter.exportJSONData(envelope), as: UTF8.self)
        #expect(!exported.contains(iPhone) && !exported.contains(mac), "no device's name")
        #expect(!exported.contains("deviceCounts"), "no device's count")
        let record = try #require(envelope.savedSearches.first)
        #expect(record.matchCountAtLastRun == 2_584, "the run's count, as an export before #2264 wrote it")
        #expect(record.indexedVolumeCountAtLastRun == 10)
        #expect(record.lastRunAt != nil)
    }
}
