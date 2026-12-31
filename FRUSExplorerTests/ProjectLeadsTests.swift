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

// MARK: - ProjectLeadsServiceTests

/// Tests for the seed-gathering and upsert persistence (#377 Phase 3). The `recompute` engine
/// path needs an indexed corpus + `AppState`: ``ProjectLeadsRecomputeTests`` runs it over a small one (row L172).
@MainActor
struct ProjectLeadsServiceTests {

    @Test("collectionSeedKeys returns the project's collection document keys only")
    func collectionSeed() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let project = UUID()

        let c = Collection(name: "C", projectIds: [project])
        context.insert(c)
        for (i, doc) in [("v1", "d1"), ("v1", "d2")].enumerated() {
            let e = CollectionEntry(collectionId: c.id, documentId: doc.1, volumeId: doc.0, sortOrder: i)
            e.collection = c
            context.insert(e)
        }
        let heading = CollectionEntry(collectionId: c.id, documentId: "", volumeId: "", sortOrder: 2)
        heading.entryKind = .heading
        heading.collection = c
        context.insert(heading)

        // A different project's collection must not leak in.
        let other = Collection(name: "O", projectIds: [UUID()])
        context.insert(other)
        let eo = CollectionEntry(collectionId: other.id, documentId: "d9", volumeId: "v9", sortOrder: 0)
        eo.collection = other
        context.insert(eo)
        try context.save()

        #expect(ProjectLeadsService.collectionSeedKeys(forProject: project, in: context) == ["v1/d1", "v1/d2"])
    }

    @Test("noteSeedKeys returns the project's noted document keys (non-blank), excluding other projects")
    func noteSeed() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let project = UUID()

        context.insert(ResearchNote(documentId: "d1", volumeId: "v1", projectIds: [project]))
        context.insert(ResearchNote(documentId: "d2", volumeId: "v1", projectIds: [project]))
        // A note anchored to no document (blank ids) contributes nothing.
        context.insert(ResearchNote(documentId: "", volumeId: "", projectIds: [project]))
        // A different project's note must not leak in.
        context.insert(ResearchNote(documentId: "d9", volumeId: "v9", projectIds: [UUID()]))
        try context.save()

        #expect(ProjectLeadsService.noteSeedKeys(forProject: project, in: context) == ["v1/d1", "v1/d2"])
    }

    @Test("taggedSeedKeys unions direct-tagged + note-tagged docs for the focus tags only")
    func taggedSeed() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let tagA = UUID(); let tagB = UUID(); let otherTag = UUID()

        // Direct assignment carrying a focus tag → seeds; a non-focus tag → excluded.
        context.insert(DocumentTagAssignment(volumeId: "v1", documentId: "d1", tagId: tagA))
        context.insert(DocumentTagAssignment(volumeId: "v1", documentId: "dX", tagId: otherTag))
        // A note carrying a focus tag → its document seeds; a note with only a non-focus tag → excluded.
        context.insert(ResearchNote(documentId: "d2", volumeId: "v2", userTagIds: [tagB]))
        context.insert(ResearchNote(documentId: "dY", volumeId: "v2", userTagIds: [otherTag]))
        // A blank-id assignment contributes nothing.
        context.insert(DocumentTagAssignment(volumeId: "", documentId: "", tagId: tagA))
        try context.save()

        #expect(ProjectLeadsService.taggedSeedKeys(forTags: [tagA, tagB], in: context) == ["v1/d1", "v2/d2"])
        // An empty focus set contributes nothing.
        #expect(ProjectLeadsService.taggedSeedKeys(forTags: [], in: context).isEmpty)
    }

    @Test("effectiveWeights: project override beats global preference beats default; missing axes default")
    func effectiveWeightsResolution() {
        let defaults = UserDefaults.standard
        let key = ProjectLeadsService.globalWeightsKey
        let saved = defaults.string(forKey: key)
        defer { if let saved { defaults.set(saved, forKey: key) } else { defaults.removeObject(forKey: key) } }

        // No project + no global preference → app defaults.
        defaults.removeObject(forKey: key)
        let appDefault = ProjectLeadsService.effectiveWeights(for: nil)
        #expect(appDefault[.archivalProvenance] == 1.0)
        #expect(appDefault[.sharedPersons] == 0.7)

        // Global preference (a partial string) → its explicit axes win; axes absent from the
        // string fall back to their default (the forward-compat merge for future axes).
        defaults.set("archivalProvenance:0.2", forKey: key)
        let global = ProjectLeadsService.effectiveWeights(for: nil)
        #expect(global[.archivalProvenance] == 0.2)
        #expect(global[.sharedPersons] == 0.7)

        // A project's own weights beat the global preference.
        let project = Project(name: "P")
        project.leadAxisWeights = "crossReference:0.9"
        let projectW = ProjectLeadsService.effectiveWeights(for: project)
        #expect(projectW[.crossReference] == 0.9)
        #expect(projectW[.archivalProvenance] == 1.0)   // not set by the project → default, not global 0.2
    }

    @Test("tuning panel round-trip: drafted weights → rawValue → effectiveWeights (unset axes default)")
    func perProjectWeightRoundTrip() {
        // Mirror the Project Home tuning panel's commit path: start from the effective defaults,
        // tweak two axes, persist as the raw string, and resolve back.
        var draft = AxisWeights.default
        draft[.crossReference] = 0.2
        draft[.dateProximity] = 0.9
        let project = Project(name: "P")
        project.leadAxisWeights = draft.rawValue

        let resolved = ProjectLeadsService.effectiveWeights(for: project)
        #expect(resolved[.crossReference] == 0.2)
        #expect(resolved[.dateProximity] == 0.9)
        // The panel serializes every axis (`rawValue` iterates allCases), so the axes the researcher
        // left alone are persisted at — and resolve back to — their default value.
        // (The partial-string forward-compat merge, where an axis is *absent* from the raw string, is
        // covered separately by `effectiveWeightsResolution`.)
        #expect(resolved[.archivalProvenance] == 1.0)
        #expect(resolved[.sharedPersons] == 0.7)
    }

    @Test("clearVisibleLeads deletes non-dismissed leads but preserves dismissed markers")
    func clearVisibleLeadsPreservesDismissed() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let project = UUID()

        let visible = ProjectLeadEntry(
            projectId: project, volumeId: "v", documentId: "a",
            aggregateScore: 1, contributingSeedKeys: ["v/s"])
        let dismissed = ProjectLeadEntry(
            projectId: project, volumeId: "v", documentId: "b",
            aggregateScore: 1, contributingSeedKeys: ["v/s"], dismissed: true)
        // A different project's dismissed lead must be untouched.
        let otherProjectDismissed = ProjectLeadEntry(
            projectId: UUID(), volumeId: "v", documentId: "c",
            aggregateScore: 1, contributingSeedKeys: ["v/s"], dismissed: true)
        context.insert(visible); context.insert(dismissed); context.insert(otherProjectDismissed)
        try context.save()

        ProjectLeadsService.clearVisibleLeads(forProject: project, in: context)
        try context.save()

        let remaining = try context.fetch(FetchDescriptor<ProjectLeadEntry>())
        // The project's dismissed marker survives (so it doesn't resurface); its visible lead is gone.
        #expect(Set(remaining.map(\.documentKey)) == ["v/b", "v/c"])
        #expect(remaining.first { $0.documentKey == "v/b" }?.dismissed == true)
    }

    @Test("gatherSeed unions collection + noted + focus-tagged documents off a background context")
    func gatherSeedOffMain() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let focusTag = UUID()
        let project = Project(name: "P")
        project.leadAxisWeights = "crossReference:0.9"
        project.defaultUserTagIds = [focusTag]
        context.insert(project)

        let c = Collection(name: "C", projectIds: [project.id])
        context.insert(c)
        for (i, doc) in [("v1", "d1"), ("v1", "d2")].enumerated() {
            let e = CollectionEntry(collectionId: c.id, documentId: doc.1, volumeId: doc.0, sortOrder: i)
            e.collection = c
            context.insert(e)
        }
        // A noted document not in any collection also seeds (deliberate engagement, unlike a visit).
        context.insert(ResearchNote(documentId: "d3", volumeId: "v2", projectIds: [project.id]))
        // A document that is BOTH collected and noted must appear once (Set-union dedup).
        context.insert(ResearchNote(documentId: "d1", volumeId: "v1", projectIds: [project.id]))
        // A document carrying the project's focus tag also seeds (the project's lens over a global tag).
        context.insert(DocumentTagAssignment(volumeId: "v3", documentId: "d4", tagId: focusTag))
        try context.save()

        // The seed (collections ∪ notes ∪ focus-tagged) + raw weight string are read on a fresh
        // background context.
        let (seedKeys, raw) = await ProjectLeadsService.gatherSeed(
            forProject: project.id, container: container)
        #expect(seedKeys == ["v1/d1", "v1/d2", "v2/d3", "v3/d4"])
        #expect(raw == "crossReference:0.9")
    }

    @Test("applyLeads captures the document's display fields from the record map")
    func applyLeadsDisplayFields() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let project = UUID()

        let records = ["v/a": CandidateRecord(
            header: "The Memo", dateline: "Washington, 1964", documentNumber: "42", isEditorialNote: true)]
        ProjectLeadsService.applyLeads(
            [ProjectLeadCandidate(key: "v/a", aggregateScore: 1.0, contributingSeedKeys: ["v/s"])],
            records: records, forProject: project, in: context, looked: Self.everything(in: "v", from: ["v/s"]))
        try context.save()

        let entry = try #require(try context.fetch(FetchDescriptor<ProjectLeadEntry>()).first)
        #expect(entry.header == "The Memo")
        #expect(entry.documentNumber == "42")
        #expect(entry.isEditorialNote == true)
    }

    @Test("applyLeads upserts: preserves firstSurfacedAt + dismissed, deletes stale")
    func applyLeadsUpsert() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let project = UUID()

        let t0 = Date(timeIntervalSince1970: 1000)
        ProjectLeadsService.applyLeads([
            ProjectLeadCandidate(key: "v/a", aggregateScore: 3.0, contributingSeedKeys: ["v/s1"]),
            ProjectLeadCandidate(key: "v/b", aggregateScore: 2.0, contributingSeedKeys: ["v/s1"]),
            ProjectLeadCandidate(key: "v/d", aggregateScore: 1.0, contributingSeedKeys: ["v/s1"]),
        ], forProject: project, in: context, looked: Self.everything(in: "v", from: ["v/s1", "v/s2"]), now: t0)
        try context.save()

        var entries = try context.fetch(FetchDescriptor<ProjectLeadEntry>())
        #expect(entries.count == 3)

        // Dismiss 'a' and 'd'.
        for key in ["v/a", "v/d"] { try #require(entries.first { $0.documentKey == key }).dismissed = true }
        try context.save()

        // Re-apply: 'a' still a candidate (with a new score), 'b' and 'd' dropped, 'c' new.
        let t1 = Date(timeIntervalSince1970: 2000)
        ProjectLeadsService.applyLeads([
            ProjectLeadCandidate(key: "v/a", aggregateScore: 99.0, contributingSeedKeys: ["v/s2"]),
            ProjectLeadCandidate(key: "v/c", aggregateScore: 1.0, contributingSeedKeys: ["v/s1"]),
        ], forProject: project, in: context, looked: Self.everything(in: "v", from: ["v/s1", "v/s2"]), now: t1)
        try context.save()

        entries = try context.fetch(FetchDescriptor<ProjectLeadEntry>())
        let byKey = Dictionary(uniqueKeysWithValues: entries.map { ($0.documentKey, $0) })

        // 'b' dropped (no longer a candidate).
        #expect(byKey["v/b"] == nil)
        // 'd' no longer a candidate either, and dismissed: what the researcher said of it stays (row L210).
        #expect(byKey["v/d"]?.dismissed == true, "a dismissal was forgotten, so the document would come back as a new lead")
        // 'a' dismissed → score NOT re-ranked (stays 3.0), firstSurfacedAt preserved, still dismissed.
        #expect(byKey["v/a"]?.aggregateScore == 3.0)
        #expect(byKey["v/a"]?.dismissed == true)
        #expect(byKey["v/a"]?.firstSurfacedAt == t0)
        // 'c' new → stamped at t1.
        #expect(byKey["v/c"]?.aggregateScore == 1.0)
        #expect(byKey["v/c"]?.firstSurfacedAt == t1)
    }

    /// What a recompute looked at where nothing stood in its way: `volume` is in the index, whole, and each of `seeds` was read.
    private static func everything(in volume: String, from seeds: Set<String>) -> ProjectLeadsService.Looked {
        ProjectLeadsService.Looked(seedKeys: seeds, heldVolumes: [volume], unreadSeeds: [])
    }

    /// The rule of the owner's answer 1068, one case at a time. The lead is `lead/d`, which `a/1` and `b/2` led to.
    @Test("A lead that wasn't found again goes only where this device could look for it, and a dismissed one never does")
    func whatARecomputeMayTakeAway() {
        typealias Looked = ProjectLeadsService.Looked
        let seeds: Set<String> = ["a/1", "b/2"], all: Set<String> = ["lead", "a", "b"]
        func goes(_ looked: Looked, dismissed: Bool = false) -> Bool {
            looked.mayTakeAway(ProjectLeadEntry(projectId: UUID(), volumeId: "lead", documentId: "d", aggregateScore: 1,
                                                contributingSeedKeys: ["a/1", "b/2"], dismissed: dismissed))
        }
        let everything = Looked(seedKeys: seeds, heldVolumes: all, unreadSeeds: [])
        #expect(goes(everything), "it's no longer related, and this device could tell")
        #expect(!goes(everything, dismissed: true))

        // What this device couldn't look at.
        #expect(!goes(Looked(seedKeys: seeds, heldVolumes: ["a", "b"], unreadSeeds: [])), "its own volume isn't here to be found in")
        #expect(!goes(Looked(seedKeys: seeds, heldVolumes: ["lead", "a"], unreadSeeds: [])), "one that led to it isn't here")
        #expect(!goes(Looked(seedKeys: seeds, heldVolumes: all, unreadSeeds: ["b/2"])), "one that led to it couldn't be read")
        #expect(!goes(Looked(seedKeys: seeds, heldVolumes: nil, unreadSeeds: [])), "the index couldn't say what it holds")

        // A document that has left the project has no more say, and one that never led to this lead has none.
        #expect(goes(Looked(seedKeys: ["a/1"], heldVolumes: ["lead", "a"], unreadSeeds: [])))
        #expect(goes(Looked(seedKeys: ["a/1", "b/2", "c/3"], heldVolumes: all, unreadSeeds: ["c/3"])))

        // In the project now, it's no suggestion any more, wherever its volume is.
        let within = Looked(seedKeys: ["a/1", "b/2", "lead/d"], heldVolumes: nil, unreadSeeds: ["a/1"])
        #expect(goes(within))
        #expect(!goes(within, dismissed: true), "it's kept hidden for when it leaves the project again")
    }
}

// MARK: - ProjectHomeEngagedSetTests (#1457)

/// Project Home's engaged set — the content its Plan a Visit gate tests — reads what the screen's
/// own context holds, saved or not (#1457).
///
/// Manage's attach and detach write `Collection.projectIds` without saving, and the engaged set is
/// gathered on a fresh background context, which sees only saved data. So the read must save first,
/// as `ProjectLeadsService.recompute` does; without it an attach was invisible to the gate, and a
/// detach left a new plan to be seeded from the collection just removed. Autosave is switched off in
/// each fixture, so the save under test is the only one that can happen.
///
/// Where it can fail: anywhere. It drives the real function over an in-memory container. That Project
/// Home re-reads the set when its seed changes is pinned at runtime, on iPhone and iPad, by the UI
/// test `ProjectHomePlanVisitGateTests`.
///
/// Version history:
///   1.0 — #1457: initial implementation
@Suite("Project Home engaged set (#1457)")
@MainActor
struct ProjectHomeEngagedSetTests {

    /// A project and a one-document collection, saved, the collection not in the project.
    private func makeFixture(in context: ModelContext) throws -> (project: Project, collection: Collection) {
        context.autosaveEnabled = false
        let project = Project(name: "P")
        context.insert(project)
        let collection = Collection(name: "C", projectIds: [])
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
        entry.collection = collection
        context.insert(entry)
        try context.save()
        return (project, collection)
    }

    @Test("A collection attached through Manage and not yet saved is in the engaged set")
    func anUnsavedAttachIsEngaged() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (project, collection) = try makeFixture(in: context)
        let before = await ProjectHomeView.engagedPacketDocuments(forProject: project.id, in: context)
        #expect(before.isEmpty, "fixture: nothing is engaged before the attach")

        collection.projectIds = ProjectCollectionsEditor.toggledMembership(project.id, in: collection.projectIds)
        let after = await ProjectHomeView.engagedPacketDocuments(forProject: project.id, in: context)
        #expect(after.map { "\($0.volumeId)/\($0.documentId)" } == ["v1/d1"], """
            The engaged set did not see the attach Manage just made. It is gathered on a fresh context, \
            which reads only saved data, so it must save first — or Plan a Visit stays disabled.
            """)
    }

    @Test("A collection detached through Manage and not yet saved leaves the engaged set")
    func anUnsavedDetachIsNotEngaged() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (project, collection) = try makeFixture(in: context)
        collection.projectIds = [project.id]
        try context.save()
        let before = await ProjectHomeView.engagedPacketDocuments(forProject: project.id, in: context)
        #expect(before.count == 1, "fixture: the attached collection's document is engaged")

        collection.projectIds = ProjectCollectionsEditor.toggledMembership(project.id, in: collection.projectIds)
        let after = await ProjectHomeView.engagedPacketDocuments(forProject: project.id, in: context)
        #expect(after.isEmpty, """
            The engaged set still holds the collection Manage just detached, so Plan a Visit would seed a \
            new plan from it.
            """)
    }
}

// MARK: - ProjectLeadsRecomputeTests

/// *Suggested Next*'s whole pass, over an index of a few documents: the project's notes read from the store, each noted
/// document ranked over the app's own index, and the leads saved (row L172).
///
/// Every document here cites a decimal file and nothing else relates them, so a lead is one the archival axis found.
///
/// Version history:
///   1.0 — row L172 (the owner's answers 739 and 747): the filing period of each seed, and the two editions of a volume
///   1.1 — 2026-12-30 (row L210, the owner's answer 1068): what a recompute takes away on a device without the volumes, or
///         with an index that can't be read
@MainActor
struct ProjectLeadsRecomputeTests {

    /// A document to index: its volume and id, its source note as printed, its date, and whether it has a text.
    private struct Filed {
        let volume: String, id: String, note: String, date: String
        var isWithheld = false
    }

    /// The leads *Suggested Next* saves for a project whose notes are on `noted`, over an index of `documents`.
    private func leads(notedOn noted: [String], over documents: [Filed]) async throws -> Set<String> {
        let library = try await Library(documents, notedOn: noted)
        defer { library.remove() }
        await library.recompute()
        return Set(try library.leads().filter { !$0.dismissed }.map(\.documentKey))
    }

    /// A device's library: `documents` indexed, and a project whose notes are on some of them, or on documents it hasn't got.
    @MainActor
    private final class Library {
        let appState = AppState()
        let context: ModelContext
        let project = UUID()
        /// The index's file.
        let database: URL
        private let dir: URL
        private let volumes: URL
        private let suite = "FRUSTests.ProjectLeads.\(UUID().uuidString)"

        init(_ documents: [Filed], notedOn noted: [String]) async throws {
            dir = FileManager.default.temporaryDirectory
                .appendingPathComponent("FRUSProjectLeads-\(UUID().uuidString)", isDirectory: true)
            volumes = dir.appendingPathComponent("volumes", isDirectory: true)
            database = dir.appendingPathComponent("test.sqlite")
            context = ModelContext(try ModelContainer.makeTestContainer())
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            for (volume, filed) in Dictionary(grouping: documents, by: \.volume) {
                let divisions = filed.map { document in
                    """
                    <div type="document" xml:id="\(document.id)" frus:doc-dateTime-min="\(document.date)" \
                    frus:doc-dateTime-max="\(document.date)"><head>Memorandum \(document.id)</head>\
                    <note rend="inline" type="source">\(document.note)</note>\
                    \(document.isWithheld ? "" : "<p>The matter was discussed at length.</p>")</div>
                    """
                }.joined(separator: "\n")
                try Data("""
                    <?xml version="1.0" encoding="UTF-8"?>
                    <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
                      <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
                      <publicationStmt><date>1965</date></publicationStmt>
                      <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
                      <text><body>\(divisions)</body></text></TEI>
                    """.utf8).write(to: volumes.appendingPathComponent("\(volume).xml"))
            }
            let stamps = try #require(UserDefaults(suiteName: suite))
            let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                                volumesDirectory: volumes, defaults: stamps)
            for volume in Set(documents.map(\.volume)).sorted() { try await pipeline.indexVolume(volume) }
            appState.indexingPipeline = pipeline

            for key in noted {
                let document = try #require(DocumentKey(compositeString: key))
                context.insert(ResearchNote(documentId: document.documentId, volumeId: document.volumeId, projectIds: [project]))
            }
        }

        func remove() {
            UserDefaults.standard.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: dir)
        }

        /// Works out the project's leads again, as opening the project does.
        func recompute() async { await ProjectLeadsService.recompute(forProject: project, appState: appState, in: context) }

        /// The project's leads, dismissed ones too.
        func leads() throws -> [ProjectLeadEntry] {
            let project = project
            return try context.fetch(FetchDescriptor<ProjectLeadEntry>(predicate: #Predicate { $0.projectId == project }))
        }

        /// Their keys, in order, a dismissed one in brackets.
        func keys() throws -> [String] { try leads().map { $0.dismissed ? "(\($0.documentKey))" : $0.documentKey }.sorted() }

        /// Adds a lead that another of the researcher's devices found and synced.
        func sync(_ key: String, from seeds: [String], dismissed: Bool = false) throws {
            let document = try #require(DocumentKey(compositeString: key))
            context.insert(ProjectLeadEntry(projectId: project, volumeId: document.volumeId, documentId: document.documentId,
                                            aggregateScore: 3, contributingSeedKeys: seeds, dismissed: dismissed))
            try context.save()
        }

        /// Opens the index again with `table` ruined, as a disk that is failing leaves it.
        func ruin(_ table: String) throws {
            let damaged = dir.appendingPathComponent("damaged.sqlite")
            try DamagedIndexFile.make(from: database, at: damaged, ruining: table, withItsIndexes: true)
            appState.indexingPipeline = try IndexingPipeline(readingIndexAt: damaged, fts5Store: try FTS5Store(readingDatabaseAt: damaged),
                                                             resources: .none, volumesDirectory: volumes)
        }
    }

    // MARK: What one device takes from the others (row L210; the owner's answer 1068)

    /// 611.61 in the same filing period as the project's own document, and in a later one, when the number was given again.
    private static let trade = [
        Filed(volume: "frus1941v01", id: "d877", note: "611.61/27b: Telegram", date: "1941-05-23"),
        Filed(volume: "frus1940v03", id: "d210", note: "611.61/24: Telegram", date: "1940-11-02"),
        Filed(volume: "frus1950v04", id: "d592", note: "611.61/1–2450: Telegram", date: "1950-01-24"),
    ]

    @Test("A device without the volumes keeps the leads another found in them, and one with them takes away what isn't related")
    func aPhoneKeepsWhatTheMacFound() async throws {
        let library = try await Library(Self.trade, notedOn: ["frus1941v01/d877", "frus1961-63v05/d10"])
        defer { library.remove() }
        // Found on a Mac: two in a volume that isn't here, one of them dismissed since, and one in a volume that is, which a
        // document whose own volume isn't here led to.
        try library.sync("frus1942v03/d12", from: ["frus1941v01/d877"])
        try library.sync("frus1942v03/d13", from: ["frus1941v01/d877"], dismissed: true)
        try library.sync("frus1950v04/d592", from: ["frus1961-63v05/d10"])
        await library.recompute()
        #expect(try library.keys() == ["(frus1942v03/d13)", "frus1940v03/d210", "frus1942v03/d12", "frus1950v04/d592"],
                "a device that couldn't look for a lead took it away from every device")

        // The document whose volume isn't here leaves the project, so what it led to can be judged here now.
        for note in try library.context.fetch(FetchDescriptor<ResearchNote>()) where note.volumeId == "frus1961-63v05" {
            library.context.delete(note)
        }
        await library.recompute()
        #expect(try library.keys() == ["(frus1942v03/d13)", "frus1940v03/d210", "frus1942v03/d12"])
    }

    @Test("An index that can't be read, or isn't there, takes no lead away and forgets no dismissal", arguments: ["document_sources", "document_cache", nil])
    func aFailingIndexTakesNothing(_ table: String?) async throws {
        let library = try await Library(Self.trade, notedOn: ["frus1941v01/d877"])
        defer { library.remove() }
        await library.recompute()
        try #require(try library.keys() == ["frus1940v03/d210"], "precondition: the sound index finds the lead")
        try library.sync("frus1950v04/d592", from: ["frus1941v01/d877"], dismissed: true)

        if let table { try library.ruin(table) } else { library.appState.indexingPipeline = nil }
        await library.recompute()
        #expect(try library.keys() == ["(frus1950v04/d592)", "frus1940v03/d210"])
    }

    @Test("A document's file number leads to its own filing period, and not to a later one that used the number again")
    func theSeedsOwnFilingPeriod() async throws {
        // The owner's example: 611.61 in May 1941, and in 1950 and after, when the classes had changed their meaning.
        let found = try await leads(notedOn: ["frus1941v01/d877"], over: [
            Filed(volume: "frus1941v01", id: "d877", note: "611.61/27b: Telegram", date: "1941-05-23"),
            Filed(volume: "frus1940v03", id: "d210", note: "611.61/24: Telegram", date: "1940-11-02"),
            Filed(volume: "frus1950v04", id: "d592", note: "611.61/1–2450: Telegram", date: "1950-01-24"),
            Filed(volume: "frus1961-63v05", id: "d61", note: "611.61/2–2061: Telegram", date: "1961-02-20"),
        ])
        #expect(found == ["frus1940v03/d210"])
    }

    @Test("A document in the project in one edition is not suggested in the other, but one its edition withheld is")
    func theOtherEdition() async throws {
        let first = "frus1951-54Iran", second = "frus1951-54IranEd2"
        let note = "Source: National Archives, RG 59, Central Files 1950–1954, 788.00/11–2652. Top Secret."
        func filed(_ volume: String, _ id: String) -> Filed { Filed(volume: volume, id: id, note: note, date: "1952-11-26") }
        let found = try await leads(notedOn: ["\(first)/d148", "\(first)/d150"], over: [
            Filed(volume: first, id: "d148", note: "[\(note) 4 pages not declassified.]", date: "1952-11-26", isWithheld: true),
            filed(first, "d150"), filed(first, "d151"),
            filed(second, "d148"), filed(second, "d150"), filed(second, "d151"),
        ])
        // Document 148 in the edition that prints it, and 151, which the project has in neither, once.
        #expect(found == ["\(second)/d148", "\(first)/d151"])
    }
}
