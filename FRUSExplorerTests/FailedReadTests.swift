// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SQLite3
import SwiftData
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
import Vision
#endif
@testable import FRUSExplorer

// MARK: - AppOverADamagedIndex

/// The app's state over ``IndexWithEverything``, with one of its tables ruined or none, as a disk that is failing leaves an
/// index (row L210).
@MainActor
private struct AppOverADamagedIndex {
    let appState = AppState()
    private let dir: URL

    /// - Parameters:
    ///   - table: The table that can't be read, or `nil` for a sound index.
    ///   - searches: Whether the app has its search service, which gives Search's Timeline its dates (row L199). The other
    ///     screens are drawn without one, so that nothing that looks for like documents can answer for a table that is ruined.
    init(ruining table: String?, searches: Bool = false) throws {
        dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("damaged-app-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let sound = try IndexWithEverything.make(in: dir)
        let index = dir.appendingPathComponent("app.db")
        try DamagedIndexFile.make(from: sound, at: index, ruining: table, withItsIndexes: true)
        let store = try FTS5Store(readingDatabaseAt: index)
        let pipeline = try IndexingPipeline(
            readingIndexAt: index, fts5Store: store, resources: .none,
            volumesDirectory: dir.appendingPathComponent("volumes", isDirectory: true))
        appState.indexingPipeline = pipeline
        if searches { appState.searchService = SearchService(fts5Store: store, pipeline: pipeline) }
        appState.personMentionStore = try PersonMentionStore(readingDatabaseAt: index)
        appState.pageRangeStore = try PageRangeStore(readingDatabaseAt: index)
        // As the others are, to read a file that nothing writes. The app's own way of opening it needs a writer to have it open.
        appState.crossReferenceStore = try CrossReferenceStore(readingDatabaseAt: index, volumes: [], resolvedEdgeIndex: nil, citedPageMap: nil)
    }

    /// Takes the index's files away.
    func remove() { try? FileManager.default.removeItem(at: dir) }
}

/// Three sections of the fixture's first volume: its list of persons, its list of sources and a chapter with its two documents.
private enum FixtureSection {
    static func of(_ kind: String) -> VolumeSection {
        VolumeSection(sectionId: kind, divType: kind, title: kind.capitalized, documentIds: kind == "chapter" ? ["d1", "d2"] : [],
                      subsections: [])
    }
}

#if canImport(UIKit)
// MARK: - DrawnScreen

/// A screen in a window of its own, and the words that are drawn on it, read from its picture.
///
/// From the picture and not from the source, since what matters is what a reader is told: the right sentence in a branch that
/// isn't drawn tells nobody anything.
@MainActor
private final class DrawnScreen {
    private let window: UIWindow

    init(_ screen: some View, in appState: AppState) throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "the test host has no window scene to draw the screen in")
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
        window.rootViewController = UIHostingController(
            rootView: NavigationStack { screen }.environment(appState).modelContainer(try ModelContainer.makeTestContainer()))
        window.isHidden = false
        window.layoutIfNeeded()
    }

    /// Takes the window down.
    func close() {
        window.isHidden = true
        window.rootViewController = nil
    }

    /// What is drawn now, on one line, in small letters and with straight apostrophes.
    func words() throws -> String {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let picture = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        try VNImageRequestHandler(cgImage: try #require(picture.cgImage, "the screen has no picture")).perform([request])
        return Self.plain((request.results ?? []).sorted { $0.boundingBox.maxY > $1.boundingBox.maxY }
            .compactMap { $0.topCandidates(1).first?.string }.joined(separator: " "))
    }

    /// Waits until `text` is drawn, and gives everything that is drawn then, or when `timeout` has passed.
    func wait(for text: String, timeout: Duration = .seconds(15)) async throws -> (isDrawn: Bool, words: String) {
        let deadline = ContinuousClock.now + timeout
        var drawn = try words()
        while !drawn.contains(Self.plain(text)), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(150))
            drawn = try words()
        }
        return (drawn.contains(Self.plain(text)), drawn)
    }

    /// `text` as ``words()`` gives it.
    static func plain(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‘", with: "'")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

// MARK: - FailedReadScreenTests

/// A screen whose list can't be read from the index says so, and offers to read it again (row L210; the owner's answer 1069).
///
/// ## What broke
/// Each of these screens took a read that failed for one that found nothing. It said that no people had been indexed, that a
/// volume's editors published no list, that nothing had changed: to someone whose index held all of it.
///
/// ## What these drive
/// The app's own views over an index with one table ruined, and over a sound one, where each must show what the table holds.
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
@MainActor
@Suite("A screen whose list can't be read says so (L210)", .serialized)
struct FailedReadScreenTests {

    /// One screen: what it's drawn from, and what it says.
    struct Screen: Sendable, CustomTestStringConvertible {
        /// Where a reader finds it.
        let name: String
        /// The table it reads.
        let table: String
        /// What it shows from a sound index.
        let holds: String
        /// What it says once the table can't be read: a part of its sentence.
        let says: String
        /// What it said before, which isn't so.
        let untrue: String
        /// Whether it reads through the app's search service.
        var searches = false
        /// Makes it.
        let view: @MainActor @Sendable (AppState) -> AnyView

        var testDescription: String { name }
    }

    private nonisolated static let people = "couldn’t read the people in this device’s index"

    nonisolated static let screens: [Screen] = [
        Screen(name: "Browse, People", table: "person_rollup", holds: "Kissinger", says: people, untrue: "No People Indexed") { _ in
            AnyView(PersonIndexView()) },
        Screen(name: "Merge With…", table: "person_rollup", holds: "Kissinger", says: people, untrue: "No Results") { _ in
            AnyView(PersonMergePickerSheet(excludingRollupId: nil) { _ in }) },
        Screen(name: "A volume's list of persons", table: "persons", holds: "Kissinger", says: people,
               untrue: "did not publish a list of persons") { _ in
            AnyView(List { FrontMatterPersonsView(volumeId: "v1", selectedPerson: .constant(nil)) }) },
        Screen(name: "Someone on a volume's list", table: "person_rollup_member", holds: "3 documents", says: people,
               untrue: "0 documents") { _ in
            AnyView(PersonIndexDetailSheet(indexEntry: PersonIndexEntry(
                entry: PersonEntry(ref: "p1", name: "Kissinger, Henry A.", description: "Assistant to the President"),
                mentionCount: 0, sourceVolumeId: "v1"))) },
        Screen(name: "A volume's sources", table: "volume_sources", holds: "Central Files",
               says: "couldn’t read this volume’s list of sources", untrue: "No Sources Listed") { _ in
            AnyView(List { VolumeSourcesView(volumeId: "v1", sourceNeighborsTarget: .constant(nil), crossVolumeTarget: .constant(nil),
                                             collectionDetailTarget: .constant(nil)) }) },
        // The page around a list asks first whether the index has it. A list drawn alone, as the two above are, never met what
        // the page said where that couldn't be told, and a reader did.
        Screen(name: "Persons, on its own page", table: "persons", holds: "Kissinger", says: people, untrue: "Not Indexed Yet") {
            sectionPage("persons", in: $0) },
        Screen(name: "Sources, on its own page", table: "volume_sources", holds: "Central Files",
               says: "couldn’t read this volume’s list of sources", untrue: "Not Indexed Yet") {
            sectionPage("sources", in: $0) },
        Screen(name: "A chapter, on its own page", table: "document_cache", holds: "Telegram From the Embassy",
               says: "Could not load this section’s documents", untrue: "Not Indexed Yet") {
            sectionPage("chapter", in: $0) },
        Screen(name: "Abbreviations", table: "terms", holds: "National Security Council",
               says: "couldn’t read the abbreviations in this device’s index", untrue: "No Results") { _ in
            AnyView(GlossaryLookupView()) },
        Screen(name: "Search's Timeline", table: "document_dates", holds: "1970", says: "couldn’t read these documents’ dates",
               untrue: "No Dated Documents", searches: true) { _ in
            AnyView(DocumentTimelineView(items: [.init(volumeId: "v1", documentId: "d1", header: "Telegram"),
                                                 .init(volumeId: "v2", documentId: "d1", header: "Memorandum")])) },
        Screen(name: "Related Documents", table: "document_sources", holds: "Memorandum of Conversation",
               says: "couldn’t look for related documents", untrue: "No Related Documents") { appState in
            AnyView(RelatedDocumentsContent(appState: appState, request: RelatedDocumentsRequest(
                anchor: DocumentKey(volumeId: "v1", documentId: "d1"), anchorYear: 1970))) },
        Screen(name: "Volumes & Storage, After an Update", table: "document_revisions", holds: "changed", says: "Couldn’t read the changes",
               untrue: "No changes waiting") { _ in
            AnyView(Form { VolumeUpdateReviewSection() }) },
    ]

    /// The page of a section of the fixture's first volume, as Browse opens it.
    private static func sectionPage(_ kind: String, in appState: AppState) -> AnyView {
        AnyView(CompilationView(vm: BrowserViewModel(appState: appState), volumeId: "v1", opened: FixtureSection.of(kind)))
    }

    @Test("Over an index that can't be read it says that, with Retry, and over a sound one it shows what's there", arguments: screens)
    func itSaysSo(_ screen: Screen) async throws {
        let sound = try AppOverADamagedIndex(ruining: nil, searches: screen.searches)
        defer { sound.remove() }
        await sound.appState.reseedIndexedVolumeIds(reading: { ["v1", "v2"] })
        let whole = try DrawnScreen(screen.view(sound.appState), in: sound.appState)
        let shown = try await whole.wait(for: screen.holds)
        whole.close()
        #expect(shown.isDrawn, "precondition: over a sound index it reads \(shown.words)")

        let damaged = try AppOverADamagedIndex(ruining: screen.table, searches: screen.searches)
        defer { damaged.remove() }
        // What the launch read before the disk failed.
        await damaged.appState.reseedIndexedVolumeIds(reading: { ["v1", "v2"] })
        let ruined = try DrawnScreen(screen.view(damaged.appState), in: damaged.appState)
        defer { ruined.close() }
        let said = try await ruined.wait(for: screen.says)
        #expect(said.isDrawn, "it reads: \(said.words)")
        #expect(said.words.contains("retry"), "it offers no way to read it again: \(said.words)")
        #expect(!said.words.contains(DrawnScreen.plain(screen.untrue)), "it goes on saying “\(screen.untrue)”")
    }

    // MARK: Two screens that said something untrue with a sound index

    /// L205 found it: a volume's own page has said why an update failed since L20, and this one went back to *Update Volume*.
    @Test("Not in Your Copy says why an update failed, and offers Retry in place of Update Volume")
    func aFailedUpdateIsSaid() async throws {
        let volumeId = "frus1969-76v01", appState = AppState()
        try #require(appState.manifestStore.entry(forVolumeId: volumeId) != nil, "precondition: the catalogue lists the volume")
        let page = try DrawnScreen(DocumentNotInCopyView(volumeId: volumeId, documentId: "d31", outcome: .notInYourCopy, reload: {}),
                                   in: appState)
        defer { page.close() }
        let offered = try await page.wait(for: "Update Volume")
        #expect(offered.isDrawn, "precondition: before the update it reads \(offered.words)")

        // The queue holds the volume while the update runs, and lets it go after the failure has been reported.
        appState.downloadQueue = [volumeId]
        #expect(try await page.wait(for: "Updating the volume").isDrawn)
        let failure = DownloadFailure(URLError(.timedOut))
        appState.recordDownloadOutcome(volumeId, outcome: .failed(failure))
        appState.downloadQueue = []
        let said = try await page.wait(for: "Retry")
        #expect(said.isDrawn, "it reads: \(said.words)")
        #expect(said.words.contains(DrawnScreen.plain(String(DownloadFailureNotice.line(for: failure).prefix(24)))), "it reads: \(said.words)")
        #expect(!said.words.contains("update volume"), "it offers the update as though nothing had happened: \(said.words)")
    }

    /// Row L218: the Mac's *Volume Not Downloaded* kept its button up while the download ran, and said nothing when it failed. The
    /// Mac's page is no part of this target, but what it draws is (`ReaderVolumeDownload`), and `MacChromeHonestyTests` has it there.
    @Test("A volume that isn't here is offered, shown on its way, and said to have failed, with Retry in the button's place")
    func aFailedDownloadIsSaid() async throws {
        let volumeId = "frus1969-76v01", appState = AppState()
        let page = try DrawnScreen(ReaderVolumeDownload(volumeId: volumeId, title: "Download Volume", underWay: "Downloading…",
                                                        identifier: "document.notDownloaded.downloadButton", ask: {}), in: appState)
        defer { page.close() }
        let offered = try await page.wait(for: "Download Volume")
        #expect(offered.isDrawn, "precondition: before the download it reads \(offered.words)")

        appState.downloadQueue = [volumeId]
        let running = try await page.wait(for: "Downloading")
        #expect(running.isDrawn && !running.words.contains("download volume"), "it reads: \(running.words)")
        let failure = DownloadFailure(URLError(.notConnectedToInternet))
        appState.recordDownloadOutcome(volumeId, outcome: .failed(failure))
        appState.downloadQueue = []
        let said = try await page.wait(for: "Retry")
        #expect(said.isDrawn && said.words.contains(DrawnScreen.plain(String(DownloadFailureNotice.line(for: failure).prefix(24)))),
                "it reads: \(said.words)")
        #expect(!said.words.contains("download volume"), "it offers the download as though nothing had happened: \(said.words)")
    }

    /// On the first launch after an install the app loads its bundled files after the first screen is drawn. Until then it said
    /// that this version of the app can't match documents by subject, and it went on saying so for as long as the page was open.
    @Test("Match Files and Meaning Search wait for the app's files, and say Not available only where there are none")
    func theFilesAreWaitedFor() async throws {
        let appState = AppState()
        try #require(!appState.hasLoadedSemanticFiles && appState.semanticShardStore == nil, "precondition: a launch under way")
        let page = try DrawnScreen(Form {
            SemanticStorageSection()
            SemanticModelSection()
        }, in: appState)
        defer { page.close() }
        #expect(try await page.wait(for: "Match Files").isDrawn)
        try await Task.sleep(for: .seconds(1))
        let waiting = try page.words()
        #expect(!waiting.contains("not available") && !waiting.contains("can't match documents"), "it reads: \(waiting)")

        // The launch is over, and this version has no such files.
        appState.hasLoadedSemanticFiles = true
        let none = try await page.wait(for: "can’t match documents by subject")
        #expect(none.isDrawn, "it reads: \(none.words)")

        // One whose files arrive while the page is open: the page counts them, without being opened again.
        let late = AppState()
        let open = try DrawnScreen(Form { SemanticStorageSection() }, in: late)
        defer { open.close() }
        try await Task.sleep(for: .milliseconds(500))
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("late-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        late.semanticShardStore = SemanticShardStore(directory: folder, provenance: SemanticSetFixture.provenance, expectedCounts: [:])
        late.semanticShardFetcher = SemanticShardFetcher(baseURL: folder, expectations: ["v1": .init(bytes: 1_000, sha256: "")])
        // "0 of 1", whose nought the picture's reader takes for a letter.
        let counted = try await open.wait(for: "of 1 zero kb")
        #expect(counted.isDrawn, "it reads: \(counted.words)")
    }
}

#endif

// MARK: - FailedReadRuleTests

/// What the app's own rules make of a read that fails, where a screen would take a whole launch to bring up (row L210).
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
@MainActor
@Suite("What isn't read isn't taken for nothing (L210)")
struct FailedReadRuleTests {

    @Test("Two people compared: the charts say that their documents couldn't be read, and not that there are none")
    func aComparisonSaysSo() async throws {
        let sound = try AppOverADamagedIndex(ruining: nil), damaged = try AppOverADamagedIndex(ruining: "document_dates")
        defer { sound.remove(); damaged.remove() }
        for (app, isRead) in [(sound, true), (damaged, false)] {
            let store = try #require(app.appState.personMentionStore)
            let comparison = PersonComparison()
            for person in try await store.allPersonsSortedByName() {
                comparison.add(ChosenPerson(rollupId: try #require(person.rollupId), canonicalName: person.entry.name))
            }
            try #require(comparison.people.count == 2)
            await comparison.readDocuments(from: store, volumeIds: nil)
            await comparison.readSharedDocuments(from: store, volumeIds: nil)
            #expect((comparison.documentsUnread == nil) == isRead, "\(comparison.documentsUnread ?? "nothing said")")
            #expect((comparison.sharedUnread == nil) == isRead, "\(comparison.sharedUnread ?? "nothing said")")
            #expect(comparison.sharedDocuments.isEmpty == !isRead)
            if !isRead { #expect(comparison.documentsUnread == PersonMentionError.noPeople.errorDescription) }
        }
    }

    @Test("Someone selected in a document: a count that can't be read isn't “Not found in indexed documents”")
    func aSelectedPersonIsNotAbsent() async throws {
        let person = PersonEntry(ref: "p1", name: "Kissinger, Henry A.", description: nil)
        for (table, count) in [(nil, 3), ("person_rollup_member", 0)] as [(String?, Int)] {
            let app = try AppOverADamagedIndex(ruining: table)
            defer { app.remove() }
            let page = DocumentViewModel(entry: DocumentBrowserEntry(documentId: "d1", volumeId: "v1", documentNumber: "1", header: "Telegram",
                                                                     dateline: nil, sourceNote: nil),
                                         volumeEntry: nil, parser: FRUSDocumentParser(), personMentionStore: app.appState.personMentionStore)
            await page.loadPersonMentionCount(for: person)
            #expect(page.selectedPersonMentionCount == count)
            #expect((page.selectedPersonIsUnread == nil) == (table == nil), "\(page.selectedPersonIsUnread ?? "nothing said")")
        }
    }

    /// The file a reader sends on has to be whole, or not made (the owner's answer 1069).
    @Test("A collection isn't resolved from an index that can't be read, for a preview or for a file", arguments: ["document_cache", "document_dates"])
    func aCollectionIsNotMadeOfPart(of table: String) async throws {
        for ruined in [nil, table] {
            let app = try AppOverADamagedIndex(ruining: ruined)
            defer { app.remove() }
            let context = ModelContext(try ModelContainer.makeTestContainer())
            let collection = Collection(name: "Berlin")
            context.insert(collection)
            var entries: [CollectionEntry] = []
            for (order, volumeId) in ["v1", "v2"].enumerated() {
                let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: volumeId, sortOrder: order)
                entry.collection = collection
                context.insert(entry)
                entries.append(entry)
            }
            // A chronology of them, which put every document under *Undated* where their dates couldn't be read.
            let dates = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: 2)
            dates.entryKind = .generated
            dates.generatedBlockType = CollectionGeneratedBlockType.chronology.rawValue
            dates.collection = collection
            context.insert(dates)
            entries.append(dates)
            try context.save()
            let resolver = CollectionContentResolver(appState: app.appState, modelContext: context)
            for purpose in [CollectionContentAssembly.Purpose.preview, .export] {
                do {
                    let items = try await resolver.resolve(collection: collection, entries: entries, allNotes: [], purpose: purpose)
                    #expect(ruined == nil && items.count >= 2, "it was made of what could be read, \(items.count) items, for \(purpose)")
                } catch let error as CollectionResolveError {
                    #expect(ruined != nil, "a sound index is refused: \(error)")
                    #expect(error.errorDescription == "The app couldn’t read everything it needs for this collection from this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")
                }
            }
        }
    }

    // MARK: Whether a volume is indexed

    /// Browse asks the index before it shows a section, and took no answer for *no*: *Not Indexed Yet*, with **Index Now**, over a
    /// volume that is, in place of the list whose own read says what is wrong.
    @Test("A volume that the index can't be asked about is what the app knows it to be, and so is a list of its")
    func whatTheAppKnowsStands() async throws {
        for (table, kind) in [("document_cache", "chapter"), ("persons", "persons"), ("volume_sources", "sources")] {
            let damaged = try AppOverADamagedIndex(ruining: table)
            defer { damaged.remove() }
            await damaged.appState.reseedIndexedVolumeIds(reading: { ["v1"] })
            let browse = BrowserViewModel(appState: damaged.appState), section = FixtureSection.of(kind)
            #expect(browse.isIndexed(section, of: "v1"), "\(table) can't be read, and the page says that the volume isn't indexed")
            #expect(!browse.isIndexed(section, of: "v9"), "\(table): a volume that the app doesn't know is one that isn't indexed")
        }
    }

    // MARK: The tags that only the index held

    /// The launch notes that it has carried these tags over, and the sweep that follows clears from the index what no
    /// assignment accounts for. So a read that failed, counted as one that found none, took the reader's tags with it.
    @Test("Tags that only an older index held aren't noted as carried over until they've been read")
    func legacyTagsWaitForTheirRead() async throws {
        let name = "FRUSTests.LegacyTags.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let container = try ModelContainer.makeTestContainer()
        func carried() throws -> [String] {
            try ModelContext(container).fetch(FetchDescriptor<DocumentTagAssignment>()).map { "\($0.volumeId)/\($0.documentId) \($0.tagId.uuidString)" }
        }

        let damaged = try AppOverADamagedIndex(ruining: "document_cache")
        defer { damaged.remove() }
        let unread = try #require(damaged.appState.crossReferenceStore)
        // The damage is what stops the read. A store that couldn't open the file would pass what follows as well, and did.
        do {
            Issue.record("the ruined table is read: \(try await unread.documentsWithUserTags())")
        } catch {
            #expect("\(error)".contains("malformed"), "precondition: something else than the damage stopped the read: \(error)")
        }
        await DocumentTagAssignment.carryOverLegacyTags(from: unread, container: container, defaults: defaults)
        #expect(!DocumentTagAssignment.legacyTagsAreCarriedOver(defaults: defaults), "a read that failed was taken for one that found no tags")
        #expect(try carried().isEmpty)

        let sound = try AppOverADamagedIndex(ruining: nil)
        defer { sound.remove() }
        let store = try #require(sound.appState.crossReferenceStore)
        await DocumentTagAssignment.carryOverLegacyTags(from: store, container: container, defaults: defaults)
        #expect(DocumentTagAssignment.legacyTagsAreCarriedOver(defaults: defaults))
        #expect(try carried() == ["v1/d1 \(IndexWithEverything.tag)"])
        // Once, and never over an assignment that is there.
        await DocumentTagAssignment.carryOverLegacyTags(from: store, container: container, defaults: defaults)
        #expect(try carried().count == 1)
    }

    // MARK: What is passed over

    @Test("A read that is passed over gives nothing, whether it failed or was stopped, and its answer where it has one")
    func passingOver() async {
        struct Broken: Error {}
        let found = await FailureWords.passingOver("Reading a test’s number") { 7 }
        #expect(found == 7)
        let failed = await FailureWords.passingOver("Reading a test’s number") { () async throws -> Int? in throw Broken() }
        #expect(failed == nil)
        let stopped = await FailureWords.passingOver("Reading a test’s number") { () async throws -> Int? in throw CancellationError() }
        #expect(stopped == nil)
    }
}
