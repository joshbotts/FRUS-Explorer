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

// MARK: - WorkingCorpusSetReaderTests

/// Row L195: the reader's own sets, read from their records and from a real index of two volumes (`ScopeFixture`), to be kept
/// as working corpora.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@Suite("L195: a tag, a collection and a saved search are read as they stand, and kept as a working corpus", .serialized)
@MainActor
struct WorkingCorpusSetReaderTests {

    private static let indexed: Set<String> = [ScopeFixture.first, ScopeFixture.second]

    /// The fixture's search, an empty store of the reader's records, and a reader over both.
    private static func with(_ body: @MainActor (SearchService, ModelContext, WorkingCorpusSetReader) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSSetSave-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("volumes"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (_, search) = try await ScopeFixture.make(in: dir)
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        try await body(search, context, WorkingCorpusSetReader(modelContext: context, searchService: search))
        withExtendedLifetime(container) {}
    }

    /// What a request asks, as the screen shows it.
    private static func asked(_ set: WorkingCorpusSetRequest.ReaderSet, by reader: WorkingCorpusSetReader,
                              on date: Date = .now) async throws -> WorkingCorpusSaveRequest {
        guard case .asks(let question)? = await reader.answer(for: set, on: date) else {
            Issue.record("nothing was asked"); throw CancellationError()
        }
        return question
    }

    /// What a request says where there is nothing to ask.
    private static func said(_ set: WorkingCorpusSetRequest.ReaderSet, by reader: WorkingCorpusSetReader) async -> String? {
        guard case .says(let sentence)? = await reader.answer(for: set) else { return nil }
        return sentence
    }

    private static func statement(_ question: WorkingCorpusSaveRequest) -> [String] {
        let coverage = WorkingCorpusResolver(indexedVolumeIds: indexed).resolve(documentKeys: question.capture.documentKeys)
        return question.capture.statement(coverage: coverage, notes: question.notes).components(separatedBy: "\n")
    }

    private static func add(_ entries: [(CollectionEntryKind, String, String)], to collection: Collection, in context: ModelContext) {
        context.insert(collection)
        for (order, (kind, volume, document)) in entries.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: document, volumeId: volume, sortOrder: order)
            entry.kind = kind.rawValue
            entry.collection = collection
            context.insert(entry)
        }
    }

    // MARK: From the records

    @Test("A tag gives the documents that carry it, once each and indexed or not, and says how many have it only on a note")
    func aTag() async throws {
        try await Self.with { _, context, reader in
            let tag = UserTag(name: "Containment"), other = UserTag(name: "Other")
            context.insert(tag); context.insert(other)
            // One document tagged twice, as two devices can, is one document. One is in a volume that isn't indexed.
            for (volume, document, given) in [(ScopeFixture.first, "d1", tag), (ScopeFixture.first, "d1", tag), ("frus9999v01", "d7", tag),
                                              (ScopeFixture.second, "d2", other)] {
                context.insert(DocumentTagAssignment(volumeId: volume, documentId: document, tagId: given.id))
            }
            // Two notes on one untagged document, one on a tagged one, and one with another tag.
            for (volume, document, given) in [(ScopeFixture.second, "d1", tag), (ScopeFixture.second, "d1", tag), (ScopeFixture.first, "d1", tag),
                                              (ScopeFixture.second, "d3", other)] {
                context.insert(ResearchNote(documentId: document, volumeId: volume, userTagIds: [given.id]))
            }
            try context.save()

            let question = try await Self.asked(.tag(tag), by: reader)
            #expect(question.capture.documentKeys == ["\(ScopeFixture.first)/d1", "frus9999v01/d7"])
            #expect(Self.statement(question) == [
                "The tag “Containment.”", "1 of 2 documents indexed on this device.",
                "This leaves out 1 document that has the tag only on a note.",
                "The corpus keeps these documents, whatever you tag later.",
            ])
            #expect(!question.asksForName, "the app gives the name, as it does for a graph (the owner's answer 1027)")
            #expect(try await Self.asked(.tag(other), by: reader).capture.documentKeys == ["\(ScopeFixture.second)/d2"])
        }
    }

    @Test("A collection gives each of its documents once, with the ones it only quotes from, and none of its headings")
    func aCollection() async throws {
        try await Self.with { _, context, reader in
            let collection = Collection(name: "The Long Telegram and Its Readers")
            Self.add([(.heading, "", ""), (.document, ScopeFixture.second, "d1"), (.excerpt, ScopeFixture.first, "d2"), (.prose, "", ""),
                      (.document, ScopeFixture.second, "d1"), (.excerpt, ScopeFixture.second, "d1")], to: collection, in: context)
            let headings = Collection(name: "Headings")
            Self.add([(.heading, "", ""), (.generated, "", "")], to: headings, in: context)
            let unnamed = Collection(name: "")
            Self.add([(.document, ScopeFixture.first, "d3")], to: unnamed, in: context)
            try context.save()

            let question = try await Self.asked(.collection(collection), by: reader)
            #expect(question.capture.documentKeys == ["\(ScopeFixture.first)/d2", "\(ScopeFixture.second)/d1"])
            #expect(Self.statement(question).first == "The collection “The Long Telegram and Its Readers.”")
            #expect(question.capture.sourceQuery == nil)
            #expect(try await Self.asked(.collection(unnamed), by: reader).capture.sourceDescription == "The collection “Untitled Collection”")

            // The menus dim the item where there's nothing to keep.
            #expect(collection.hasDocumentsForAWorkingCorpus && !headings.hasDocumentsForAWorkingCorpus)
            #expect(!Collection(name: "Empty").hasDocumentsForAWorkingCorpus)
            // Emptied on another device while its menu was open.
            #expect(await Self.said(.collection(headings), by: reader) == "The working corpus could not be saved.")
        }
    }

    // MARK: From a search

    @Test("A saved search gives what it finds, with its words and its filters, inside the set it was saved in, and a collection that follows it gives the same")
    func aSavedSearch() async throws {
        try await Self.with { search, context, reader in
            let embargo = SavedSearch(name: "Embargo", parameters: SearchParameters(keywords: "embargo"))
            let inside = SavedSearch(name: "Embargo in 1948", parameters: SearchParameters(
                keywords: "embargo", yearKeys: ["1948"], documentIds: ["\(ScopeFixture.second)/d1", "\(ScopeFixture.second)/d3"]))
            context.insert(embargo); context.insert(inside)
            let linked = Collection(name: "Follows it")
            // What it held before it was linked is no part of it.
            Self.add([(.document, ScopeFixture.first, "d3")], to: linked, in: context)
            linked.savedSearchId = embargo.id
            try context.save()

            let listed = try await search.search(parameters: embargo.searchParameters, limit: 100).map { "\($0.volumeId)/\($0.documentId)" }
            let question = try await Self.asked(.savedSearch(embargo), by: reader)
            #expect(Set(question.capture.documentKeys) == Set(listed) && listed.count == 7)
            #expect(question.capture.sourceQuery == "embargo")
            #expect(Self.statement(question) == [
                "The saved search “Embargo.”", "7 of 7 documents indexed on this device.",
                "The corpus keeps these documents, whatever the search finds later.",
            ])
            let narrowed = try await Self.asked(.savedSearch(inside), by: reader).capture
            #expect(narrowed.documentKeys == ["\(ScopeFixture.second)/d1"])
            #expect(narrowed.sourceDescription == "The saved search “Embargo in 1948” (year 1948; within a set of 2 documents)")

            let followed = try await Self.asked(.collection(linked), by: reader)
            #expect(Set(followed.capture.documentKeys) == Set(listed) && followed.capture.sourceQuery == "embargo")
            #expect(Self.statement(followed).first == "The smart collection “Follows it.”")
            #expect(followed.notes == ["The corpus keeps these documents, whatever its saved search finds later."])
            #expect(linked.hasDocumentsForAWorkingCorpus)

            #expect(WorkingCorpusSetRequest(set: .savedSearch(embargo)).runsASearch && WorkingCorpusSetRequest(set: .collection(linked)).runsASearch)
            #expect(!WorkingCorpusSetRequest(set: .collection(Collection(name: "C"))).runsASearch)
            #expect(!WorkingCorpusSetRequest(set: .tag(UserTag(name: "T"))).runsASearch)
        }
    }

    /// Two devices can each leave a copy of a record under one id (#1791). A list shows the one last changed.
    @Test("Where a followed search has two copies, the one last changed is run")
    func theCopyLastChanged() async throws {
        try await Self.with { _, context, reader in
            let old = SavedSearch(name: "Old", parameters: SearchParameters(keywords: "embargo"))
            let new = SavedSearch(name: "New", parameters: SearchParameters(keywords: "wheat"))
            new.id = old.id
            old.lastModified = Date(timeIntervalSince1970: 1_000); new.lastModified = Date(timeIntervalSince1970: 2_000)
            context.insert(old); context.insert(new)
            let linked = Collection(name: "Follows it")
            context.insert(linked)
            linked.savedSearchId = old.id
            try context.save()
            #expect(try await Self.asked(.collection(linked), by: reader).capture.documentKeys == ["\(ScopeFixture.first)/d3"])
        }
    }

    /// The rule of rows L198 and L210: what couldn't be read is said, and never reads as nothing there.
    @Test("A search that finds nothing, one that can't run, one that Search refuses and one that's been deleted each say so")
    func whyNot() async throws {
        try await Self.with { _, context, reader in
            let nothing = SavedSearch(name: "Nothing", parameters: SearchParameters(keywords: "zircaloy"))
            let refused = SavedSearch(name: "Only left out", parameters: SearchParameters(keywords: "-embargo"))
            let embargo = SavedSearch(name: "Embargo", parameters: SearchParameters(keywords: "embargo"))
            for search in [nothing, refused, embargo] { context.insert(search) }
            let orphan = Collection(name: "Orphan"), linked = Collection(name: "Follows it")
            context.insert(orphan); context.insert(linked)
            orphan.savedSearchId = UUID()
            linked.savedSearchId = embargo.id
            try context.save()

            #expect(await Self.said(.savedSearch(nothing), by: reader) == WorkingCorpusSetSave.Refusal.findsNothing.sentence)
            // Trying it again wouldn't help, so it keeps the words that Search has for it.
            #expect(await Self.said(.savedSearch(refused), by: reader) == SearchQueryRefusal.exclusionsOnly.errorDescription)
            #expect(await Self.said(.collection(orphan), by: reader) == WorkingCorpusSetSave.Refusal.followedSearchGone.sentence)
            let early = WorkingCorpusSetReader(modelContext: context, searchService: nil)
            #expect(await Self.said(.savedSearch(embargo), by: early) == WorkingCorpusSetSave.Refusal.searchFailed.sentence)
            #expect(await Self.said(.collection(linked), by: early) == WorkingCorpusSetSave.Refusal.searchFailed.sentence)
        }
    }

    @Test("A request whose screen has been left says and asks nothing")
    func left() async throws {
        try await Self.with { _, context, reader in
            let embargo = SavedSearch(name: "Embargo", parameters: SearchParameters(keywords: "embargo"))
            context.insert(embargo)
            try context.save()
            let run = Task { await reader.answer(for: .savedSearch(embargo)) }
            run.cancel()
            #expect(await run.value == nil)
        }
    }

    // MARK: The corpus

    @Test("The corpus is saved with the search's words, under the set's name and the day, and a second that day gets the time")
    func saved() async throws {
        try await Self.with { _, context, reader in
            let embargo = SavedSearch(name: "Embargo", parameters: SearchParameters(keywords: "embargo"))
            context.insert(embargo)
            try context.save()
            let day = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 29, hour: 15, minute: 5)))
            let words = day.formatted(date: .abbreviated, time: .omitted)
            let first = try await Self.asked(.savedSearch(embargo), by: reader, on: day).capture.save(in: context, indexedVolumeCount: 2)
            #expect(first.name == "Embargo — \(words)")
            #expect(first.sourceQuery == "embargo" && first.sourceDescription == "The saved search “Embargo”")
            #expect(first.documentKeys.count == 7 && first.truncationAtCapture == .complete && first.indexedVolumeCountAtCapture == 2)
            let second = try await Self.asked(.savedSearch(embargo), by: reader, on: day).capture.save(in: context, indexedVolumeCount: 2)
            #expect(second.name == "Embargo — \(WorkingCorpusCapture.stamp(for: day))" && second.name != first.name)
            // A search's capture is saved with words now, and a graph's with none, as before.
            let graph = try WorkingCorpusCapture(name: "G", keys: ["v/d1"], sourceDescription: "Cross-reference graph")
                .save(in: context, indexedVolumeCount: 2)
            #expect(graph.sourceQuery == nil)
        }
    }

    // MARK: The menus

    /// The five menus that hold the command, each beside its set's *Word Cloud*, and each through the one helper that runs the
    /// search, asks and says what happened. Read from the sources: a menu can't be opened from a unit test, and two of the five
    /// are the Mac's.
    @Test("Each row's menu offers it under Word Cloud, and its screen asks through the one helper")
    func menus() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let rows: [(file: String, cloud: String, offers: String)] = [
            ("Research/ResearchView.swift", "wordCloudButton(cloud)", "SaveAsWorkingCorpusButton(isEnabled: hasDocuments)"),
            ("Search/SavedSearchesView.swift", "\"savedSearches.row.wordCloud\"", "SaveAsWorkingCorpusButton {"),
            ("Collections/CollectionListView.swift", "\"collection.wordCloud\"",
             "SaveAsWorkingCorpusButton(isEnabled: collection.hasDocumentsForAWorkingCorpus)"),
            ("Collections/MacCollectionManagerView.swift", "\"collection.wordCloud\"",
             "SaveAsWorkingCorpusButton(isEnabled: collection.hasDocumentsForAWorkingCorpus, action: onSaveAsWorkingCorpus)"),
        ]
        for row in rows {
            let source = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/\(row.file)"), encoding: .utf8)
            let cloud = try #require(source.range(of: row.cloud), "\(row.file) has no Word Cloud")
            let rest = source[cloud.upperBound...]
            let offered = try #require(rest.range(of: row.offers), "\(row.file) doesn't offer it")
            #expect(rest[..<offered.lowerBound].components(separatedBy: "Button {").count == 1, "\(row.file) has an item between the two")
            #expect(source.contains(".savesAsWorkingCorpus($setToSave)"), "\(row.file) asks by another way")
        }
        // The window's own menu asks in the window, and its row in the sheet over it.
        let mac = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/Collections/MacCollectionManagerView.swift"), encoding: .utf8)
        #expect(mac.components(separatedBy: ".savesAsWorkingCorpus($setToSave)").count == 3)
        // The Collection menu has it right under Duplicate Collection.
        let app = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/App/FRUSExplorerApp.swift"), encoding: .utf8)
        let duplicate = try #require(app.range(of: "\"menu.collection.duplicate\"")), item = try #require(app.range(of: "\"menu.collection.saveAsWorkingCorpus\""))
        #expect(duplicate.upperBound < item.lowerBound && app[duplicate.upperBound..<item.lowerBound].components(separatedBy: "Button(").count == 2)
        #expect(app[item.upperBound...].prefix(260).contains(".disabled(manager?.canSaveAsWorkingCorpus != true)"))
    }
}
