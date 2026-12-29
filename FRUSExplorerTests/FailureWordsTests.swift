// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import FoundationModels
import SQLite3
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - RefusingStore

/// The reader's store, on the disk in a folder of its own, that refuses new records of one kind when a test says so: a save
/// over it fails for real, as one over a full disk does.
///
/// A trigger that SQLite can't carry out stands in for the full disk, since no test can fill the one that the others are using.
/// SwiftData gives the same error for both but for SQLite's number in it: 13 with a disk image filled up, and 1 here (measured on
/// macOS 27.3, row L198). A trigger that refuses with `RAISE` won't do: SwiftData takes it for two writers at once, and tries again.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@MainActor
struct RefusingStore {

    let container: ModelContainer
    private let folder: URL
    private var url: URL { folder.appendingPathComponent("research.store") }

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("frus-store-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let schema = Schema(ModelContainer.frusModelTypes)
        container = try ModelContainer(for: schema, configurations: [
            ModelConfiguration(schema: schema, url: folder.appendingPathComponent("research.store"), cloudKitDatabase: .none)])
    }

    /// Refuses new records of `type`, or takes them again.
    func refuse(_ type: any PersistentModel.Type, _ refused: Bool = true) throws {
        try DamagedIndexFile.rows(refused
            ? "CREATE TRIGGER refuse BEFORE INSERT ON Z\(String(describing: type).uppercased()) BEGIN SELECT abs(-9223372036854775807 - 1); END"
            : "DROP TRIGGER refuse", in: url)
    }

    func remove() { try? FileManager.default.removeItem(at: folder) }
}

// MARK: - FailureWordsTests

/// What the app says when something fails (row L198, issue 2403; the owner's answers 977 and 978).
///
/// ## The defect
/// Some 78 places showed the error's own text: "The operation couldn’t be completed. (NSSQLiteErrorDomain error 1.)", or a
/// save panel's folder called by the file's name.
///
/// ## What these drive
/// The app's own code over a failure that happens: a file that isn't there, a store that refuses a save, an index with a table
/// gone. A full disk is the one stood in for. What a screen draws from these was read in the app (the plan of record, L198), and
/// `SystemErrorTextTests` finds the next place that shows an error's own text.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@Suite("What the app says when something fails (row L198, issue 2403)")
@MainActor
struct FailureWordsTests {

    /// Something the framework says, which must not reach a screen.
    private struct Framework: LocalizedError {
        var errorDescription: String? { "Exceeded rate limit" }
    }

    @Test("The app's own sentence stands, and any other error's gives way, one that conforms to LocalizedError too")
    func whoseSentenceStands() {
        func said(_ error: any Error) -> String { FailureWords.sentence(for: error, "Testing") { "The caller’s: \($0)" } }
        #expect(said(CollectionImportError.notSaved) == CollectionImportError.notSaved.errorDescription)
        #expect(said(Framework()) == "The caller’s: other")
        #expect(said(CocoaError(.fileWriteOutOfSpace)) == "The caller’s: noSpace")
        #expect(said(URLError(.networkConnectionLost)) == "The caller’s: connectionLost")
    }

    /// The reader asked for the volume in Browse, in Settings, or in the Mac's Corpus Browser.
    @Test("A volume that can't be indexed says why, and what to do about it")
    func volumes() async throws {
        #expect(FailureWords.volumeNotIndexed(IndexingError.sqliteError(code: SQLITE_FULL, message: "database or disk is full"))
                == "The app couldn’t index this volume, because there isn’t enough space on this device. Free up some space, then try again.")
        #expect(FailureWords.volumeNotIndexed(IndexingError.sqliteError(code: SQLITE_CORRUPT, message: "database disk image is malformed"))
                == "The app couldn’t index this volume. Try again. If it keeps failing, choose Rebuild From Scratch in Settings → Volumes & Storage.")
        #expect(FailureWords.volumeNotIndexed(BrowserIndexingError.pipelineUnavailable) == SearchIndexFailureCopy.message)

        // The pipeline's own errors, for a volume whose file has gone and for one that's cut short.
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("frus-volume-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let index = folder.appendingPathComponent("frus.db")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: index), databaseURL: index,
                                            volumesDirectory: folder, concurrencyLimit: 1)
        try Data("<TEI><text>".utf8).write(to: folder.appendingPathComponent("frus1961-63v14.xml"))
        for (volumeId, sentence) in [
            ("frus1961-63v13", "The app couldn’t open this volume’s file. Try again. If that fails too, remove the volume in Settings → Volumes & Storage, then download it or add it again."),
            ("frus1961-63v14", "This volume’s file is damaged. Remove the volume in Settings → Volumes & Storage, then download it or add it again."),
        ] {
            var said = "nothing: it was indexed"
            do { try await pipeline.indexVolume(volumeId) } catch { said = FailureWords.volumeNotIndexed(error) }
            #expect(said == sentence)
        }
    }

    /// The parser says now that a file isn't there, so a page mustn't ask it about a volume that's still coming: it has words of
    /// its own for one. A finished download is moved into its place whole, so there is no half of a file to read either.
    @Test("A volume that's on its way isn't read, and one whose file is damaged says so")
    func aVolumeOnItsWay() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("frus-way-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let volume = VolumeManifestEntry(
            volumeId: "frus1961-63v14", filename: "frus1961-63v14.xml", subseries: "1961-63", title: "Berlin Crisis",
            dateRange: DateRange(earliest: nil, latest: nil), publicationDate: nil, status: .published, editors: [],
            generalEditor: nil, sizeBytes: 100, tags: [])
        let downloads = DownloadManager(volumesDirectory: folder, downloadTask: { _ in throw URLError(.cancelled) }, onStateChanged: { _ in },
                                        preferences: try #require(UserDefaults(suiteName: "frus.test.way.\(UUID().uuidString)")))
        let browse = BrowserViewModel(manifestStore: ManifestStore(bundledEntries: [volume]), tagStore: VolumeLevelTagStore(),
                                      downloadManager: downloads, indexingPipeline: nil)
        await browse.loadVolumeStructure(for: volume)
        #expect(browse.structureError == nil && browse.volumeStructures[volume.volumeId] == nil, "a volume on its way was read")

        try Data("<TEI><text>".utf8).write(to: folder.appendingPathComponent(volume.filename))
        await browse.loadVolumeStructure(for: volume)
        #expect((browse.structureError as? any ReadableError)?.errorDescription
                == "This volume’s file is damaged. Remove the volume in Settings → Volumes & Storage, then download it or add it again.")
    }

    @Test("A document that doesn't open says that its volume's file didn't, and a page's own sentence stands")
    func documents() {
        #expect(DocumentLoadError.text(of: CocoaError(.fileReadNoSuchFile)) == FailureWords.volumeFileNotOpened)
        #expect(FailureWords.volumeFileNotOpened.hasPrefix("The app couldn’t open this volume’s file."))
        #expect(DocumentLoadError.text(of: DocumentLoadError.documentNotFound("d1")) == DocumentLoadError.documentNotFound("d1").errorDescription)
    }

    /// The two lists a reader chooses a volume's document from: a collection's Add Documents, and the Mac's Cross-Reference Graph.
    @Test("A list of a volume's documents that couldn't be read says so")
    func aVolumesList() {
        #expect(FailureWords.volumeDocumentsNotRead
                == "The app couldn’t read this volume’s documents from this device’s index. Try again in a moment, or index the volume again if this keeps happening.")
        #expect(BrowserDocumentLoadFailure.readable(Framework()) == BrowserDocumentLoadFailure.unreadableIndex.message)
        #expect(BrowserDocumentLoadFailure.readable(BrowserIndexingError.pipelineUnavailable) == SearchIndexFailureCopy.message)
    }

    @Test("Spotlight, the index's check and a compaction that failed each say that searches or records are safe, or what to do")
    func indexUpkeep() {
        #expect(FailureWords.spotlightNotRebuilt(CocoaError(.fileWriteUnknown))
                == "The app couldn’t give Spotlight your documents. Try again in a moment. Searches in the app work as before.")
        #expect(FailureWords.spotlightNotRebuilt(BrowserIndexingError.pipelineUnavailable) == SearchIndexFailureCopy.message)
        #expect(IndexHealthView.checkUnfinished
                == "The app couldn’t read the whole index, so it may be damaged. Check it again. If that fails too, choose Rebuild From Scratch, under Storage & Index.")
    }

    /// A check that ran and found damage lists what SQLite says of it, for a report. A damaged index gives up to a hundred such lines.
    @Test("What to do about the problems a check finds comes before their list, which can be copied")
    func aChecksList() throws {
        let view = try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/IndexHealthView.swift")
        let rows = try #require(view.components(separatedBy: "private var integrityResultRows").last)
        let whatToDo = try #require(rows.range(of: "settings.storage.integrity.suggestion"))
        let list = try #require(rows.range(of: "Text(verbatim: result.joined"))
        #expect(whatToDo.upperBound < list.lowerBound)
        #expect(rows[list.upperBound...].prefix(160).contains(".textSelection(.enabled)"))
    }

    @Test("Zotero with no name of the reader's: the page's first line and Account's first row say whose library it is")
    func zoteroWithNoName() {
        #expect(ZoteroConnectionView.statusLine(isConnected: true, username: nil) == "Connected to your library")
        #expect(ZoteroConnectionView.statusLine(isConnected: true, username: "") == "Connected to your library")
        #expect(ZoteroConnectionView.statusLine(isConnected: true, username: "ngill") == "Connected as ngill")
        #expect(ZoteroConnectionView.statusLine(isConnected: false, username: "ngill") == "Not connected")
        let unnamed = ZoteroConnectionView.accountRow(username: nil), named = ZoteroConnectionView.accountRow(username: "ngill")
        #expect([unnamed.label, unnamed.value] == ["Connected to", "your library"])
        #expect([named.label, named.value] == ["Connected as", "ngill"])
    }
}

// MARK: - CollectionFailureTests

/// A collection that can't be brought in, copied from its search, or found, and what stays of it (row L198, issue 2403).
///
/// ## The defect it stops, besides the words
/// A save that fails leaves in the context what it couldn't save, on the screen, and the next save that works stores it. So a
/// reader told that nothing was added found the collection added, and a second one after trying again.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@Suite("A collection that couldn't be added or found (row L198, issue 2403)")
@MainActor
struct CollectionFailureTests {

    /// A collection of two documents as a file holds it.
    private static func file() throws -> Data {
        let container = try ModelContainer.makeTestContainer()
        defer { withExtendedLifetime(container) {} }
        let context = container.mainContext
        let collection = Collection(name: "Berlin")
        context.insert(collection)
        for (order, documentId) in ["d1", "d2"].enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: documentId, volumeId: "frus1961-63v14", sortOrder: order)
            context.insert(entry)
            entry.collection = collection
        }
        try context.save()
        return try NativeCollectionSerializer.encode(
            NativeCollectionSerializer.makeFile(from: collection, includeNotes: false, resolveNoteTexts: { _ in [] }))
    }

    /// Imports the file at `url` as *Import Collection…* does, and gives what the alert says, or `nil` where there is none.
    private func importing(_ url: URL, into context: ModelContext) -> String? {
        do {
            _ = try context.addingAllOrNothing {
                try NativeCollectionSerializer.importCollection(from: url, into: context)
            } save: {
                try context.save()
            }
            return nil
        } catch {
            return CollectionImportError.sentence(for: error)
        }
    }

    /// How many collections and entries are in the store.
    private func stored(_ store: RefusingStore) throws -> [Int] {
        let context = ModelContext(store.container)
        return [try context.fetchCount(FetchDescriptor<Collection>()), try context.fetchCount(FetchDescriptor<CollectionEntry>())]
    }

    @Test("A file that has gone, one that isn't a collection's, one that's cut short and a newer one each say so")
    func filesThatWontDo() throws {
        let store = try RefusingStore()
        defer { store.remove() }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("frus-import-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let whole = try Self.file()
        let damaged = "This file isn’t a FRUS Explorer collection, or it’s damaged."
        let cases: [(what: String, data: Data?, said: String)] = [
            ("gone", nil, "The app couldn’t open this file. Make sure it’s still there. If it’s in iCloud, download it first."),
            ("not JSON", Data("Berlin".utf8), damaged),
            ("cut short", whole.prefix(whole.count / 2), damaged),
            ("another file's JSON", Data(#"{"formatVersion": 7}"#.utf8), damaged),
        ]
        for (what, data, said) in cases {
            let url = folder.appendingPathComponent("\(what).fruscollection")
            try data?.write(to: url)
            #expect(importing(url, into: store.container.mainContext) == said, "\(what)")
        }
        #expect(try stored(store) == [0, 0])
    }

    @Test("An import that can't be saved adds nothing, now or at the next save, and trying again adds it once")
    func anImportThatIsNotSaved() throws {
        let store = try RefusingStore()
        defer { store.remove() }
        let context = store.container.mainContext
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("frus-import-\(UUID().uuidString).fruscollection")
        try Self.file().write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        // Something of the reader's that was waiting to be saved, and is none of the import's.
        context.insert(UserTag(name: "Escalation"))

        try store.refuse(CollectionEntry.self)
        #expect(importing(url, into: context)
                == "The app couldn’t save the collection, so nothing was added. Make sure this device has free space, then try again.")
        #expect(try context.fetch(FetchDescriptor<Collection>()).isEmpty, "the list shows a collection that wasn't added")

        try store.refuse(CollectionEntry.self, false)
        try context.save()
        #expect(try stored(store) == [0, 0], "the next save stored what the reader was told wasn't added")
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<UserTag>()).map(\.name) == ["Escalation"])
        #expect(importing(url, into: context) == nil)
        #expect(try stored(store) == [1, 2])
    }

    // MARK: A saved search that can't be run

    /// An index of one volume, a store with a smart collection on a search that finds its two documents, and the app over both.
    @MainActor
    private struct Smart {
        let store: RefusingStore
        let folder: URL
        let index: URL
        let appState: AppState
        let collection: Collection
        var context: ModelContext { store.container.mainContext }

        init(searching keywords: String = "containment") async throws {
            store = try RefusingStore()
            folder = FileManager.default.temporaryDirectory.appendingPathComponent("frus-smart-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data("""
                <?xml version="1.0"?>
                <TEI><text><body>
                <div type="document" xml:id="d1"><head>1. Item</head><p>containment</p></div>
                <div type="document" xml:id="d2"><head>2. Item</head><p>containment again</p></div>
                </body></text></TEI>
                """.utf8).write(to: folder.appendingPathComponent("vol1.xml"))
            index = folder.appendingPathComponent("frus.db")
            let fts5 = try FTS5Store(databaseURL: index)
            let pipeline = try IndexingPipeline(fts5Store: fts5, databaseURL: index, volumesDirectory: folder, concurrencyLimit: 1)
            try await pipeline.indexVolume("vol1")
            appState = AppState()
            appState.indexingPipeline = pipeline
            appState.searchService = SearchService(fts5Store: fts5, pipeline: pipeline)
            let search = SavedSearch(name: "Containment", parameters: SearchParameters(keywords: keywords))
            store.container.mainContext.insert(search)
            collection = Collection(name: "Smart")
            collection.savedSearchId = search.id
            store.container.mainContext.insert(collection)
            try store.container.mainContext.save()
        }

        /// Takes a table out of the index. The first read after it can end as if nothing were there, and the next one fails.
        func breakIndex() async throws {
            try DamagedIndexFile.rows("DROP TABLE document_cache", in: index)
            _ = try? await appState.searchService?.search(parameters: SearchParameters(keywords: "containment"), limit: 1)
        }

        /// What the preview, the export and *Add to Archives Visit…* say, and what *Create Static Snapshot* does.
        func said() async -> (finding: String?, copying: String?) {
            var finding: String?, copying: String?
            do {
                _ = try await CollectionContentResolver(appState: appState, modelContext: context).smartRefs(for: collection)
            } catch { finding = CollectionSearchError.sentence(for: error) }
            do {
                _ = try await SmartCollectionSnapshot.createFromLinkedSearch(of: collection, appState: appState, in: context)
            } catch { copying = SmartCollectionSnapshot.sentence(for: error) }
            return (finding, copying)
        }

        func remove() {
            store.remove()
            try? FileManager.default.removeItem(at: folder)
        }
    }

    @Test("A smart collection whose search the index can't answer says so, and no snapshot is made of it")
    func aSearchThatDidNotRun() async throws {
        let smart = try await Smart()
        defer { smart.remove() }
        let before = await smart.said()
        #expect(before.finding == nil && before.copying == nil, "control: the search runs, and its snapshot is made")
        #expect(try stored(smart.store) == [2, 2])

        try await smart.breakIndex()
        let after = await smart.said()
        let sentence = "The app couldn’t run this collection’s saved search. Try again in a moment, or index the volumes again if this keeps happening."
        #expect(after.finding == sentence)
        #expect(after.copying == sentence)
        #expect(try stored(smart.store) == [2, 2])
    }

    @Test("A snapshot that can't be saved adds nothing, now or at the next save")
    func aSnapshotThatIsNotSaved() async throws {
        let smart = try await Smart()
        defer { smart.remove() }
        try smart.store.refuse(CollectionEntry.self)
        #expect(await smart.said().copying
                == "The app couldn’t save the snapshot, so nothing was added. Make sure this device has free space, then try again.")
        try smart.store.refuse(CollectionEntry.self, false)
        try smart.context.save()
        #expect(try stored(smart.store) == [1, 0], "the next save stored a snapshot that the reader was told wasn't added")
        #expect(await smart.said().copying == nil)
        #expect(try stored(smart.store) == [2, 2])
    }

    @Test("A search with nothing to look for keeps Search's own sentence, and a missing index says whether it's starting or failed")
    func otherReasons() async throws {
        let smart = try await Smart(searching: "-containment")
        defer { smart.remove() }
        let refused = await smart.said()
        #expect(refused.finding == SearchQueryRefusal.exclusionsOnly.errorDescription)
        #expect(refused.copying == refused.finding)

        smart.appState.searchService = nil
        let starting = await smart.said()
        #expect(starting.finding == CollectionResolveError.searchServiceUnavailable.errorDescription && starting.copying == starting.finding)
        smart.appState.searchIndexFailure = SearchIndexFailure(
            file: SearchIndexFile(databaseURL: smart.index, volumesDirectory: smart.folder), start: { _ in })
        let failed = await smart.said()
        #expect(failed.finding == SearchIndexFailureCopy.message, "\(failed.finding ?? "nothing")")
        #expect(failed.copying == failed.finding)
    }

    /// Search itself, over the same index. On the Mac the window's own text is `MacSearchViewModel.text(of:)`.
    @Test("Search says that the index couldn't be searched, and what to do")
    func search() async throws {
        let smart = try await Smart()
        defer { smart.remove() }
        let search = SearchViewModel(searchService: try #require(smart.appState.searchService))
        search.keywords = "containment"
        await search.search()
        #expect(search.searchError == nil && search.results.count == 2, "control")
        try await smart.breakIndex()
        await search.search()
        let sentence = "The app couldn’t search this device’s index. Try again in a moment, or index the volumes again if this keeps happening."
        #expect(search.searchError == sentence)
        #if os(macOS)
        #expect(MacSearchViewModel.text(of: FTS5Error.sqliteError(code: 1, message: "no such table: document_cache")) == sentence)
        #expect(MacSearchViewModel.text(of: MacSearchError.emptyScope) == MacSearchError.emptyScope.errorDescription)
        #endif
    }

    /// The Concordance reads its documents' text after the search has answered. It was blank, under "0 occurrences".
    @Test("A Concordance that the index can't be read for says so, and one the app stopped changes nothing")
    func concordance() async throws {
        let smart = try await Smart()
        defer { smart.remove() }
        let service = try #require(smart.appState.searchService)
        let search = SearchParameters(keywords: "containment")
        let rows = try await service.search(parameters: search, limit: 50)
        let before = await ConcordancePage.reading(rows, foundBy: search, in: service)
        #expect(before?.failed == false && before?.result.lines.count == 2, "control: \(String(describing: before))")

        // The first read after the table goes, which used to end as if the documents had no text.
        try DamagedIndexFile.rows("DROP TABLE document_cache", in: smart.index)
        #expect(await ConcordancePage.reading(rows, foundBy: search, in: service) == ConcordancePage(failed: true))
        #expect(ConcordanceView.emptyDetail(searchHasWords: true, failed: true)
                == "The app couldn’t search this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")

        let stopped = Task { await ConcordancePage.reading(rows, foundBy: search, in: service) }
        stopped.cancel()
        #expect(await stopped.value == nil, "turning the page says that the index failed")
        #expect(await ConcordancePage.reading([], foundBy: search, in: service) == ConcordancePage(), "a page with no results fails nothing")
    }
}

// MARK: - SummaryFailureTests

/// What a reader is told of a summary that failed (row L198, issue 2403; the owner's answer 978).
///
/// ## The defect
/// The framework's own text: "Exceeded rate limit", "An unsupported language or locale was used", or, for a second request at
/// once, two lines that ask them to observe a property of its session.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@Suite("A summary that failed says why, or what to do (row L198, issue 2403)")
@MainActor
struct SummaryFailureTests {

    /// Writes one summary, or fails with what it was given.
    private actor Provider: SummarizationProvider {
        let isAvailable = true
        let contextWindowTokenLimit = 3_072
        let failure: (any Error)?
        init(failingWith failure: (any Error)? = nil) { self.failure = failure }
        func summarize(request: SummarizationRequest, prompt: SummarizationPromptSnapshot) async throws -> SummarizationResult {
            if let failure { throw failure }
            return SummarizationResult(text: "Containment.", responseFormat: prompt.responseFormat, wasChunked: false)
        }
    }

    private static let later = "Apple Intelligence couldn’t finish this summary. Try again in a moment."
    private static let language = "Apple Intelligence can’t summarize this document, because it doesn’t support the document’s language or this device’s."

    @Test("Each of the framework's errors has a sentence by what the reader can do, first pass or last")
    func frameworkErrors() {
        let context = LanguageModelSession.GenerationError.Context(debugDescription: "test")
        var cases: [(error: any Error, said: String)] = [
            (LanguageModelSession.GenerationError.rateLimited(context), Self.later),
            (LanguageModelSession.GenerationError.concurrentRequests(context), Self.later),
            (LanguageModelSession.GenerationError.unsupportedLanguageOrLocale(context), Self.language),
            (LanguageModelSession.GenerationError.assetsUnavailable(context), AppleIntelligenceAvailability.modelNotReadySentence),
            (LanguageModelSession.GenerationError.exceededContextWindowSize(context),
             "This prompt and this document together are too long for Apple Intelligence. Choose a shorter prompt, then try again."),
            (CocoaError(.fileReadUnknown), Self.later),
            (SummarizationError.contentRefused(structured: false), SummarizationError.contentRefused(structured: false).errorDescription ?? ""),
        ]
        if #available(iOS 27.0, macOS 27.0, *) {
            cases += [(LanguageModelError.rateLimited(.init(resetDate: nil, debugDescription: "test")), Self.later),
                      (LanguageModelError.timeout(.init(debugDescription: "test")), Self.later)]
        }
        for (error, said) in cases {
            #expect(SummarizationError.sentence(for: error) == said)
            #expect(SummarizationError.sentence(for: SummarizationError.synthesisFailed(underlying: error)) == said,
                    "the last pass over a long document says something else")
        }
    }

    /// An export keeps the summaries it wrote before it stopped, and the next one goes on from there. So an error that may pass is
    /// worded for the whole export, and one of a document's own keeps its sentence.
    @Test("An export whose summaries stop partway says that it keeps what's written, and a cancelled one says nothing")
    func anExportsSummaries() {
        let context = LanguageModelSession.GenerationError.Context(debugDescription: "test")
        func said(_ error: any Error) -> String { ExportSheetView.sentence(for: CollectionContentResolver.summaryStop(error)) }
        let partway = "Apple Intelligence couldn’t write every summary this export prints. The app kept the ones it finished. Export again to go on from there."
        #expect(said(LanguageModelSession.GenerationError.rateLimited(context)) == partway)
        #expect(said(SummarizationError.synthesisFailed(underlying: LanguageModelSession.GenerationError.rateLimited(context))) == partway)
        #expect(said(LanguageModelSession.GenerationError.unsupportedLanguageOrLocale(context)) == Self.language)
        #expect(said(SummarizationError.contentRefused(structured: false)) == SummarizationError.contentRefused(structured: false).errorDescription)
        #expect(CollectionContentResolver.summaryStop(CancellationError()) is CancellationError)
        // The sheet's own, for a file that couldn't be written.
        #expect(ExportSheetView.sentence(for: CocoaError(.fileWriteOutOfSpace))
                == "The app couldn’t make the file, because there isn’t enough space on this device. Free up some space, then export again.")
    }

    @Test("A summary that was written and can't be saved says so, and leaves nothing behind")
    func notSaved() async throws {
        let store = try RefusingStore()
        defer { store.remove() }
        try store.refuse(GeneratedSummary.self)
        let service = SummarizationService(modelContainer: store.container)
        let prompt = SummarizationPromptSnapshot(id: UUID(), promptText: "Summarize: {{DOCUMENT}}", responseFormat: .general)
        @MainActor func summarize() async throws {
            _ = try await service.summarize(documentId: "d1", volumeId: "vol1", documentText: "containment", prompt: prompt,
                                            provider: Provider(), activeProjectId: nil)
        }
        var said = "nothing: it was saved"
        do { try await summarize() } catch { said = SummarizationError.sentence(for: error) }
        #expect(said == "The app couldn’t save the summary. Make sure this device has free space, then try again.")
        try store.refuse(GeneratedSummary.self, false)
        #expect(try ModelContext(store.container).fetchCount(FetchDescriptor<GeneratedSummary>()) == 0)
        try await summarize()
        #expect(try ModelContext(store.container).fetchCount(FetchDescriptor<GeneratedSummary>()) == 1)
    }
}

// MARK: - ResetShortfallTests

/// What a reset says it couldn't take from the device (row L198, issue 2357; the owner's answer 978). What it finds out is
/// `SearchIndexResetTests`' part.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@Suite("A reset says what it couldn't take (row L198, issue 2357)")
@MainActor
struct ResetShortfallTests {

    private static let index = "The app couldn’t clear its search index, so text from your volumes and notes may still be on this device."
    private static let research = "The app couldn’t erase all of your research, so some of it may still be on this device and in iCloud."
    private static let volumes = "The app couldn’t delete all of your volumes."
    private static let eraseAgain = "Quit the app and open it again. Then choose Erase Everything again, in Settings → Data & Recovery."
    private static let resetAgain = "Quit the app and open it again. Then choose Reset This Device again, in Settings → Data & Recovery."

    @Test("Each part that's left has its sentence, in one order, and then what to do")
    func words() throws {
        #expect(ResetShortfall(.eraseEverything, left: []) == nil && ResetShortfall(.thisDevice, left: []) == nil)
        func said(_ reset: ResetShortfall.Reset, _ left: Set<ResetShortfall.Part>) throws -> [String] {
            let shortfall = try #require(ResetShortfall(reset, left: left))
            return [shortfall.title, shortfall.message]
        }
        #expect(try said(.eraseEverything, [.index]) == ["Not Everything Was Erased", "\(Self.index) \(Self.eraseAgain)"])
        #expect(try said(.eraseEverything, [.research]) == ["Not Everything Was Erased", "\(Self.research) \(Self.eraseAgain)"])
        #expect(try said(.eraseEverything, [.volumes, .research, .index])
                == ["Not Everything Was Erased", "\(Self.index) \(Self.research) \(Self.volumes) \(Self.eraseAgain)"])
        #expect(try said(.thisDevice, [.index])
                == ["The Search Index Wasn’t Cleared", "Text from your volumes may still be on this device. \(Self.resetAgain)"])
        #expect(try said(.thisDevice, [.volumes]) == ["Some Volumes Weren’t Deleted", "\(Self.volumes) \(Self.resetAgain)"])
    }

    /// SwiftData deletes a whole type in the store. A record made a moment before, and not yet saved, isn't there to be deleted:
    /// it outlived an erase, and the next save stored it.
    @Test("A record that wasn't saved yet goes with the rest, and one that can't be saved is dropped")
    func whatWasNotSavedGoes() throws {
        for refuses in [false, true] {
            let store = try RefusingStore()
            defer { store.remove() }
            let context = store.container.mainContext
            context.insert(UserTag(name: "Stored"))
            try context.save()
            context.insert(UserTag(name: "Not saved yet"))
            if refuses { try store.refuse(UserTag.self) }

            ResetInventory.settle(context)
            try context.delete(model: UserTag.self)
            #expect(try ResetInventory.isGone(UserTag.self, from: context), "refuses: \(refuses)")
            if refuses { try store.refuse(UserTag.self, false) }
            try context.save()
            #expect(try ModelContext(store.container).fetchCount(FetchDescriptor<UserTag>()) == 0, "refuses: \(refuses)")
        }
    }

    /// Asked of the store: SwiftData says nothing of a delete that didn't work.
    @Test("Records that are still there are seen to be")
    func recordsThatStay() throws {
        let store = try RefusingStore()
        defer { store.remove() }
        let context = store.container.mainContext
        context.insert(UserTag(name: "Stays"))
        try context.save()
        #expect(try !ResetInventory.isGone(UserTag.self, from: context))
        #expect(try ResetInventory.isGone(Collection.self, from: context))
    }
}
