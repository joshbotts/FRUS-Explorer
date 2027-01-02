// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - PagesBesideWritesAppTests

/// The app's own pages, each by the code it opens with, while the pipeline groups the index's people (row L213).
///
/// ## What broke
/// A document opened during a grouping stayed at *Opening document…* on an iPhone or an iPad until it was over, and at a bare
/// spinner on the Mac. Its page asked the pipeline what an update had changed before it began to read the volume's file, and which
/// type the document has before it drew the text. A chapter in Browse stayed at *Loading documents…*, and Chronology at a spinner.
///
/// ## What these drive
/// The index opened as the app opens it (`SearchIndexFile.open()`), its grouping held in the middle of its writes, and each page's
/// own model loading meanwhile. The kit's reads are `PagesBesideWritesTests`' to try, one by one. The last test here reads the
/// app's sources for a read that has no twin, since a page that asked for one would wait again, and nothing else would say so.
///
/// Version history:
///   1.0 — 2026-12-31 (row L213): initial implementation
@Suite("The app's pages read beside the pipeline (L213)", .serialized)
@MainActor
struct PagesBesideWritesAppTests {

    private static let volume = "frus1961-63v14"

    /// An index of one volume, opened as the app opens it.
    private struct Library {
        let folder: URL
        let file: URL
        let pipeline: IndexingPipeline

        @MainActor
        init() async throws {
            let name = "pages-app-\(UUID().uuidString)"
            folder = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
            let volumes = folder.appendingPathComponent("volumes", isDirectory: true)
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            file = volumes.appendingPathComponent("\(PagesBesideWritesAppTests.volume).xml")
            try Data(VolumeWithSources.xml(PagesBesideWritesAppTests.volume).utf8).write(to: file)
            let index = SearchIndexFile(databaseURL: folder.appendingPathComponent("frus.db"), volumesDirectory: volumes,
                                        defaults: try #require(UserDefaults(suiteName: name)))
            pipeline = try await index.open().pipeline
            try await pipeline.indexVolume(PagesBesideWritesAppTests.volume)
        }

        func remove() { try? FileManager.default.removeItem(at: folder) }

        /// Starts a grouping of the index's people, and returns once `hold` holds it in the middle of its writes.
        func holdAGrouping(_ hold: Hold) async -> Task<Void, any Error> {
            await pipeline.setStatementTraceForTesting(StatementTraceForTesting {
                if $0.contains("DELETE FROM person_cluster_candidate") { hold.hold() }
            })
            let task = Task { [pipeline] in try await pipeline.consolidatePersonRollup() }
            await hold.untilHeld()
            return task
        }
    }

    @Test("The app opens what its pages read by as it opens the index")
    func theAppOpensThem() async throws {
        let library = try await Library()
        defer { library.remove() }
        #expect(library.pipeline.pagesReaders.forQuestions != nil && library.pipeline.pagesReaders.forSmallQuestions != nil)
    }

    @Test("A document opened while the index's people are being grouped has its text, its neighbors and its week at once")
    func aDocumentOpensDuringAGrouping() async throws {
        let library = try await Library(), pipeline = library.pipeline, hold = Hold()
        defer {
            hold.letGo()
            library.remove()
        }
        let context = try ModelContainer.makeTestContainer().mainContext
        let grouping = await library.holdAGrouping(hold)

        // As `DocumentView` opens one: what an update changed is asked first, and the file is read after it.
        let revision = await DocumentChangeBanner.revision(volumeId: Self.volume, documentId: "d2", pipeline: pipeline)
        #expect(hold.isHolding, "the page waited before it began to read the volume")
        #expect(revision?.documentId == "d2")
        let page = DocumentViewModel(entry: DocumentBrowserEntry(documentId: "d2", volumeId: Self.volume, header: ""),
                                     volumeEntry: nil, parser: FRUSDocumentParser())
        page.effectiveClassificationLookup = { volumeId, documentId in
            await DocumentClassificationOverrideStore.effective(volumeId: volumeId, documentId: documentId, pipeline: pipeline,
                                                                context: context)
        }
        await page.load(volumeURL: library.file)
        #expect(hold.isHolding, "the text waited for the document's type")
        #expect(page.renderModel != nil && page.effectiveIsEditorialNote == false)
        await page.loadAdjacentEntries(pipeline: pipeline)
        #expect(page.previousEntry?.documentId == "d1" && page.nextEntry?.documentId == "d3")
        let week = try await ChronologyAroundDocument.parameters(volumeID: Self.volume, documentID: "d2", in: pipeline)
        #expect(week == ChronologyParameters(startDay: "1961-07-26", endDay: "1961-08-09"))
        #expect(hold.isHolding, "the rail waited until the grouping was let go")
        hold.letGo()
        try await grouping.value
    }

    @Test("Browse lists a chapter and Chronology a month while the index's people are being grouped")
    func browseAndChronologyLoadDuringAGrouping() async throws {
        let library = try await Library(), pipeline = library.pipeline, hold = Hold()
        defer {
            hold.letGo()
            library.remove()
        }
        let chapter = try #require(try await pipeline.cachedVolumeStructure(forVolumeId: Self.volume)?.section(withId: "comp1"))
        let grouping = await library.holdAGrouping(hold)

        let browse = BrowserViewModel(manifestStore: ManifestStore(bundledEntries: []), tagStore: VolumeLevelTagStore(),
                                      downloadManager: nil, indexingPipeline: pipeline)
        // The main thread asks this as it draws a row, of a connection that's in the middle of a statement.
        #expect(browse.isIndexed(Self.volume))
        #expect(hold.isHolding, "the main thread stood still until the statement was let go")
        await browse.loadDocuments(for: chapter, volumeId: Self.volume)
        let key = browse.compilationKey(volumeId: Self.volume, sectionId: "comp1")
        #expect(browse.documentLoadState(forKey: key).isLoaded)
        #expect(browse.compilationDocuments[key]?.count == VolumeWithSources.documents)
        #expect(hold.isHolding, "the chapter waited until the grouping was let go")

        let chronology = ChronologyViewModel(startDay: "1961-08-01", endDay: "1961-08-31")
        chronology.pipeline = pipeline
        await chronology.reload()
        #expect(chronology.totalShown == VolumeWithSources.documents && !chronology.loadFailed)
        #expect(try await pipeline.indexedDocumentsInReadingOrder(forVolume: Self.volume).count == VolumeWithSources.documents)
        // What a word cloud's count is kept by.
        #expect(try await WordCloudDiskCache.fingerprint(of: pipeline).hasPrefix("\(VolumeWithSources.documents):"))
        #expect(hold.isHolding, "Chronology or a list waited until the grouping was let go")
        hold.letGo()
        try await grouping.value
    }

    // MARK: No read is forgotten

    /// What the app and the kit ask of the pipeline that stands in its line all the same, and why.
    private static let standsInLine: [String: String] = [
        // Whatever writes has to.
        "indexVolume": "it stores a volume", "indexAllVolumes": "it stores every volume", "finishIndexing": "it stores the volumes that wait",
        "removeAllVolumesFromIndex": "it empties the index", "rebuildSearchIndexFromCache": "it makes the text index again",
        "vacuumIndex": "it writes the file again", "consolidatePersonRollup": "it groups the people",
        "consolidatePersonRollupIfNeeded": "it groups the people", "replaceUserTagNames": "it writes the tags' names",
        "applyAnnotationReviews": "it writes what another device reviewed", "markDocumentRevisionReviewed": "it writes a review",
        "markVolumeRevisionsReviewed": "it writes a volume's reviews", "markNewDocumentsReviewed": "it writes a volume's reviews",
        "clearDocumentRevisions": "it empties the list of changes, for a UI test",
        "checkIndexIntegrity": "SQLite checks a text index by a statement that writes",
        "markDateReindexComplete": "it writes a stamp", "markFTSRebuildReindexComplete": "it writes a stamp",
        "forgetWrittenCorrections": "it writes a stamp",
        // What decides what the app does next is asked in the same line as what it does.
        "hasUngroupedPeople": "the launch asks it before it groups the people", "unindexedDownloadedVolumeIds": "the queue asks what is left",
        "volumesCutShort": "a pass that has ended asks what it left", "reviewedDocumentRevisions": "it's compared with the reader's store, and written",
        "rebuildSpotlightIndex": "it gives every document to Spotlight", "rebuildSpotlightIndexIfNeeded": "it gives every document to Spotlight",
    ]

    /// A read that's added to the pipeline and asked for by a page waits in the actor's line, unless it's given a twin.
    @Test("Every read a page asks of the pipeline by name has a twin that's answered beside it")
    func everyReadHasATwin() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func code(_ url: URL) throws -> String {
            try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
                .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }.joined(separator: "\n")
        }
        var isolated: Set<String> = [], twins: Set<String> = [], asked: [String: Set<String>] = [:]
        for file in AppSourceTree.swiftFiles(in: root) {
            let text = try code(file), name = file.lastPathComponent
            if text.contains(/(actor|extension) IndexingPipeline\b/) {
                for match in text.matches(of: /\n\ \ \ \ ((?:@discardableResult\s+)?(?:(?:public|private|nonisolated|static)\s+)*)func (\w+)\(/) {
                    if match.1.contains("private") || match.1.contains("static") { continue }
                    if match.1.contains("nonisolated") { twins.insert(String(match.2)) } else { isolated.insert(String(match.2)) }
                }
            } else {
                for match in text.matches(of: /\b(?:pipeline|indexingPipeline)[?!]?\.(\w+)\s*\(/) { asked[String(match.1), default: []].insert(name) }
            }
        }
        #expect(isolated.count > 80 && twins.count > 60, "the pipeline's own files weren't read: \(isolated.count), \(twins.count)")
        #expect(asked["documents"]?.contains("BrowserViewModel.swift") == true, "the pages' files weren't read")
        let inLine = asked.filter { isolated.contains($0.key) && !twins.contains($0.key) }
        let forgotten = inLine.filter { Self.standsInLine[$0.key] == nil }.map { "\($0.key), asked in \($0.value.sorted().joined(separator: ", "))" }
        #expect(forgotten.isEmpty, "give each a twin in IndexingPipeline+Pages.swift, or say here why it stands in line: \(forgotten.sorted())")
        let gone = Set(Self.standsInLine.keys).subtracting(inLine.keys)
        #expect(gone.isEmpty, "nothing asks for these, or they have a twin: take them off the list: \(gone.sorted())")
    }
}
