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
import SwiftUI
import Testing
import UIKit
import WebKit
@testable import FRUSExplorer

// MARK: - Fixture helpers

/// Writes a minimal FRUS volume with one ordinary document and one REAL-CORPUS-SHAPED
/// editorial note (`type="document" subtype="editorial-note"` — the encoding the parser
/// wraps in `.editorialNote`, which is what `document_cache.is_editorial_note` is read from).
private func writeClassificationFixture(to url: URL, volumeId: String) throws {
    let xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TEI xmlns="http://www.tei-c.org/ns/1.0">
      <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
      <publicationStmt><date>2003</date></publicationStmt>
      <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
      <text><body>
        <div type="compilation" xml:id="comp1">
          <div type="document" xml:id="d1" n="1"><head>1. A Document</head><p>Ordinary telegram prose.</p></div>
          <div type="document" subtype="editorial-note" xml:id="d2" n="2"><head>2. Editorial Note</head><p>The editors explain something.</p></div>
        </div>
      </body></text>
    </TEI>
    """
    try xml.data(using: .utf8)!.write(to: url)
}

/// Creates a temporary directory, calls `body`, and cleans up after.
private func withTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSClassificationTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    return try await body(dir)
}

// MARK: - Store

/// The override store's upsert/ordering/removal contract (#279 / W-4).
@Suite("DocumentClassificationOverride store")
@MainActor
struct DocumentClassificationOverrideStoreTests {

    private func container() throws -> ModelContainer {
        try ModelContainer(
            for: DocumentClassificationOverride.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    @Test("setOverride upserts — a second call updates the one record, never stacks a second")
    func upsertKeepsOneRecord() throws {
        let container = try container()
        let context = container.mainContext

        DocumentClassificationOverrideStore.setOverride(
            volumeId: "v1", documentId: "d1",
            isEditorialNote: true, parsedIsEditorialNote: false, context: context)
        // R-5 P3b-5: the second call passes a DIFFERENT parsed value. It used to pass `false`
        // twice, so the assertion below held whichever call had won and the comment described a
        // behaviour the test could not detect.
        DocumentClassificationOverrideStore.setOverride(
            volumeId: "v1", documentId: "d1",
            isEditorialNote: false, parsedIsEditorialNote: true, context: context)

        let all = DocumentClassificationOverrideStore.fetchAll(context: context)
        #expect(all.count == 1)
        #expect(all[0].isEditorialNote == false)
        // The parsed snapshot from the FIRST call survives — it is the restore value, and
        // the second call is a revision of the assertion, not a fresh observation.
        #expect(all[0].parsedIsEditorialNote == false)
    }

    @Test("A different document is a different record")
    func distinctAnchorsAreDistinctRecords() throws {
        let container = try container()
        let context = container.mainContext
        DocumentClassificationOverrideStore.setOverride(
            volumeId: "v1", documentId: "d1",
            isEditorialNote: true, parsedIsEditorialNote: false, context: context)
        DocumentClassificationOverrideStore.setOverride(
            volumeId: "v1", documentId: "d2",
            isEditorialNote: true, parsedIsEditorialNote: false, context: context)
        #expect(DocumentClassificationOverrideStore.fetchAll(context: context).count == 2)
        #expect(DocumentClassificationOverrideStore.override(
            volumeId: "v1", documentId: "d2", context: context) != nil)
    }

    @Test("snapshot() is OLDEST first, so the newest assertion wins the last-write apply")
    func snapshotIsOldestFirst() throws {
        let container = try container()
        let context = container.mainContext
        let older = DocumentClassificationOverrideStore.setOverride(
            volumeId: "v1", documentId: "dOld",
            isEditorialNote: true, parsedIsEditorialNote: false, context: context)
        let newer = DocumentClassificationOverrideStore.setOverride(
            volumeId: "v1", documentId: "dNew",
            isEditorialNote: true, parsedIsEditorialNote: false, context: context)
        older.createdAt = Date(timeIntervalSince1970: 0)
        newer.createdAt = Date(timeIntervalSince1970: 1_000_000)

        let snapshot = DocumentClassificationOverrideStore.snapshot(context: context)
        #expect(snapshot.map(\.documentId) == ["dOld", "dNew"])
    }

    @Test("remove deletes the record")
    func removeDeletes() throws {
        let container = try container()
        let context = container.mainContext
        let override = DocumentClassificationOverrideStore.setOverride(
            volumeId: "v1", documentId: "d1",
            isEditorialNote: true, parsedIsEditorialNote: false, context: context)
        DocumentClassificationOverrideStore.remove(override, context: context)
        #expect(DocumentClassificationOverrideStore.fetchAll(context: context).isEmpty)
    }
}

// MARK: - AST transform

/// The body-restyle transform (#279, the owner's "also restyle the body" decision).
/// The live-parse rule R-5 P3b-5 added, and the two refusals that make it safe to call from a
/// Settings row that may be looking at a volume this device no longer holds.
///
/// Version history:
///   1.0 — R-5 P3b-5: initial implementation
@Suite("Classification override — the live parse")
struct ClassificationLiveParseTests {

    /// No download manager and no file are the same answer: there is nothing to read, so the
    /// caller keeps the stored snapshot rather than being handed a fabricated `false`.
    @Test("A missing volume yields nil, never a default")
    @MainActor
    func absentVolumeYieldsNil() async {
        #expect(await DocumentClassificationOverrideStore.liveParsedIsEditorialNote(
            volumeId: "frus1969v01", documentId: "d1", volumeURL: nil) == nil)
        let missing = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus-p3b5-does-not-exist-\(UUID().uuidString).xml")
        #expect(await DocumentClassificationOverrideStore.liveParsedIsEditorialNote(
            volumeId: "frus1969v01", documentId: "d1", volumeURL: missing) == nil)
    }

    /// The rule's ANSWER, against a real TEI volume — without this every nil-path test above still
    /// passes when the body is replaced by `return nil`, which is exactly the shape that would make
    /// the Settings half of Q-11 (i) inert while the build stayed green.
    // Deliberately NOT `@MainActor`: `withTempDir` takes a non-Sendable closure, so isolating the
    // test would make the closure MainActor-isolated and unsendable. The awaits below hop to the
    // store's actor on their own, which is how `ClassificationPipelineTests` does it too.
    @Test("The rule reads the TEI's own shape: a document is false, an editorial note is true")
    func readsTheParsedShape() async throws {
        try await withTempDir { dir in
            let url = dir.appendingPathComponent("frus1969-76v01.xml")
            try writeClassificationFixture(to: url, volumeId: "frus1969-76v01")
            // The fixture's own contract: d1 is a document, d2 an editorial note.
            #expect(await DocumentClassificationOverrideStore.liveParsedIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1", volumeURL: url) == false)
            #expect(await DocumentClassificationOverrideStore.liveParsedIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d2", volumeURL: url) == true)
            // A document the volume no longer contains — the vanished case — is nil, not a verdict.
            #expect(await DocumentClassificationOverrideStore.liveParsedIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d99", volumeURL: url) == nil)
        }
    }

    /// A file that exists but is not a volume must also yield nil rather than throwing or
    /// asserting a classification from a failed parse.
    @Test("An unparseable file yields nil rather than a verdict")
    @MainActor
    func unparseableVolumeYieldsNil() async throws {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus-p3b5-not-tei-\(UUID().uuidString).xml")
        try "not a TEI document at all".write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(await DocumentClassificationOverrideStore.liveParsedIsEditorialNote(
            volumeId: "frus1969v01", documentId: "d1", volumeURL: url) == nil)
    }
}

@Suite("Classification override AST transform")
struct ClassificationASTTransformTests {

    private func documentAST() -> FRUSDocumentAST {
        FRUSDocumentAST(documentId: "d1",
                        nodes: [.paragraph(children: [.text("Telegram prose.")])],
                        dateTimeMin: "1950-01-01T00:00:00Z",
                        printedNumber: "17")
    }

    private func noteAST() -> FRUSDocumentAST {
        FRUSDocumentAST(documentId: "d2",
                        nodes: [.editorialNote([.paragraph(children: [.text("The editors explain.")])])])
    }

    @Test("isShapedAsEditorialNote mirrors the index-time rule")
    func shapeDetection() {
        #expect(documentAST().isShapedAsEditorialNote == false)
        #expect(noteAST().isShapedAsEditorialNote == true)
    }

    @Test("Overriding a document to an editorial note wraps the whole body")
    func wrapToNote() {
        let transformed = documentAST().applyingClassificationOverride(isEditorialNote: true)
        #expect(transformed.isShapedAsEditorialNote)
        #expect(transformed.nodes.count == 1)
        guard case .editorialNote(let children) = transformed.nodes[0] else {
            Issue.record("expected a single .editorialNote wrapper")
            return
        }
        #expect(children.count == 1)
        // Metadata rides through untouched.
        #expect(transformed.documentId == "d1")
        #expect(transformed.dateTimeMin == "1950-01-01T00:00:00Z")
        #expect(transformed.printedNumber == "17")
    }

    @Test("Overriding a note to a document splices the wrapper's children in place")
    func unwrapToDocument() {
        let transformed = noteAST().applyingClassificationOverride(isEditorialNote: false)
        #expect(transformed.isShapedAsEditorialNote == false)
        #expect(transformed.nodes.count == 1)
        guard case .paragraph = transformed.nodes[0] else {
            Issue.record("expected the wrapped paragraph spliced to the top level")
            return
        }
    }

    /// The transform is the one place outside the parser that builds an AST from another, so every
    /// field it does not mean to change must ride through — the page a document begins on and the
    /// breaks a container gave a section (#1510) among them (#1510 review round 1).
    @Test("An override keeps the start page and the pages a container carried, both ways")
    func overrideKeepsPages() {
        let section = FRUSDocumentAST(documentId: "ch9",
                                      nodes: [.paragraph(children: [.text("The United States of America.")])],
                                      startPage: .arabic(57), carriedPages: [.unnumbered(56), .arabic(57)])
        let wrapped = section.applyingClassificationOverride(isEditorialNote: true)
        #expect(wrapped.isShapedAsEditorialNote)
        #expect(wrapped.startPage == .arabic(57))
        #expect(wrapped.carriedPages == [.unnumbered(56), .arabic(57)])
        let back = wrapped.applyingClassificationOverride(isEditorialNote: false)
        #expect(back.isShapedAsEditorialNote == false)
        #expect(back.carriedPages == [.unnumbered(56), .arabic(57)])
    }

    @Test("A matching override is the identity — callers apply the effective flag unconditionally")
    func idempotent() {
        let doc = documentAST()
        #expect(doc.applyingClassificationOverride(isEditorialNote: false).nodes.count == doc.nodes.count)
        let note = noteAST()
        let same = note.applyingClassificationOverride(isEditorialNote: true)
        #expect(same.isShapedAsEditorialNote)
        #expect(same.nodes.count == 1)
    }

    @Test("Wrap then unwrap round-trips the body")
    func roundTrip() {
        let doc = documentAST()
        let back = doc
            .applyingClassificationOverride(isEditorialNote: true)
            .applyingClassificationOverride(isEditorialNote: false)
        #expect(back.nodes.count == doc.nodes.count)
        #expect(back.isShapedAsEditorialNote == false)
    }
}

// MARK: - Pipeline apply/replay

/// The one-seam apply and the replay-not-clobber contract (#279 / W-4): overrides write
/// into `document_cache.is_editorial_note`, a re-index restores the parsed TEI value by
/// design, and the per-volume replay re-asserts the cached override set.
@Suite("Classification override pipeline apply")
struct ClassificationPipelineTests {

    @Test("Applying an override flips the effective flag; the fixture's parse is the baseline")
    func applyFlipsColumn() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeClassificationFixture(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            // The parse: d1 is a document, d2 an editorial note.
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1") == false)
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d2") == true)

            // Override both directions.
            let overrides = [
                DocumentClassificationOverrideData(
                    volumeId: "frus1969-76v01", documentId: "d1",
                    isEditorialNote: true, parsedIsEditorialNote: false),
                DocumentClassificationOverrideData(
                    volumeId: "frus1969-76v01", documentId: "d2",
                    isEditorialNote: false, parsedIsEditorialNote: true),
            ]
            try await pipeline.applyClassificationOverrides(overrides)
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1") == true)
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d2") == false)
        }
    }

    @Test("A re-index restores the parse, and the per-volume replay re-asserts the override")
    func reindexReplaysCachedOverrides() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeClassificationFixture(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            // A whole-set apply caches the set on the actor for the per-volume replay.
            try await pipeline.applyClassificationOverrides([
                DocumentClassificationOverrideData(
                    volumeId: "frus1969-76v01", documentId: "d1",
                    isEditorialNote: true, parsedIsEditorialNote: false),
            ])
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1") == true)

            // Re-index: the upsert restores the parsed value, then the tail replay
            // re-asserts the cached override — so the flag survives.
            try await pipeline.indexVolume("frus1969-76v01")
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1") == true)

            // Clear the cached set (the store's tail after a removal) and re-index:
            // nothing replays, so the parse wins again.
            try await pipeline.applyClassificationOverrides([])
            try await pipeline.indexVolume("frus1969-76v01")
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1") == false)
        }
    }

    @Test("The restore entry (volume-scoped) puts the parsed value back without caching")
    func restoreEntryRestoresWithoutCaching() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeClassificationFixture(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            try await pipeline.applyClassificationOverrides([
                DocumentClassificationOverrideData(
                    volumeId: "frus1969-76v01", documentId: "d1",
                    isEditorialNote: true, parsedIsEditorialNote: false),
            ])

            // The un-override path: the restore entry through the VOLUME-SCOPED call
            // (which must not cache), then the surviving whole set (empty).
            try await pipeline.applyClassificationOverrides([
                DocumentClassificationOverrideData(
                    volumeId: "frus1969-76v01", documentId: "d1",
                    isEditorialNote: false, parsedIsEditorialNote: false),
            ], volumeId: "frus1969-76v01")
            try await pipeline.applyClassificationOverrides([])

            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1") == false)
            // The volume-scoped call did NOT cache the restore entry: a re-index replays
            // nothing, so the flag stays at the parse.
            try await pipeline.indexVolume("frus1969-76v01")
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus1969-76v01", documentId: "d1") == false)
        }
    }

    @Test("An override for an unindexed volume is a silent no-op, and the lookup returns nil")
    func unindexedVolumeIsSilentNoOp() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try await pipeline.applyClassificationOverrides([
                DocumentClassificationOverrideData(
                    volumeId: "frus-not-here", documentId: "d1",
                    isEditorialNote: true, parsedIsEditorialNote: false),
            ])
            #expect(try await pipeline.effectiveIsEditorialNote(
                volumeId: "frus-not-here", documentId: "d1") == nil)
        }
    }

    /// A page draws a document before the index has read its volume when the volume arrives while the page is open
    /// (L173), and nothing draws the document again when the index has.
    @Test("A document is drawn under the index's type, and under the reader's correction where the index has none yet")
    @MainActor
    func aPageDrawsTheCorrectionBeforeTheIndexHasTheDocument() async throws {
        let volumeId = "frus1969-76v01"
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        // Not `withTempDir`, which takes no closure of the main actor's.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSClassificationTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        func drawn(_ documentId: String, by pipeline: IndexingPipeline?) async -> Bool? {
            await DocumentClassificationOverrideStore.effective(
                volumeId: volumeId, documentId: documentId, pipeline: pipeline, context: context)
        }
        DocumentClassificationOverrideStore.setOverride(
            volumeId: volumeId, documentId: "d1", isEditorialNote: true, parsedIsEditorialNote: false, context: context)
        #expect(await drawn("d1", by: pipeline) == true, "the correction is lost until the document is opened again")
        #expect(await drawn("d1", by: nil) == true, "and so with no index at all")
        #expect(await drawn("d2", by: pipeline) == nil, "a document with no correction is drawn as FRUS printed it")

        // Once the index has the volume its answer stands, here before the correction has been put back into it.
        try writeClassificationFixture(
            to: dir.appendingPathComponent("volumes").appendingPathComponent("\(volumeId).xml"), volumeId: volumeId)
        try await pipeline.indexVolume(volumeId)
        #expect(await drawn("d1", by: pipeline) == false)
        #expect(await drawn("d2", by: pipeline) == true)
    }

    @Test("The override reaches the search type filter through the one seam")
    func overrideReachesSearchFilter() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeClassificationFixture(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            var params = SearchParameters()
            params.keywords = "prose"
            params.documentTypeFilter = .editorialNotesOnly
            // d1's prose is a document, so the notes-only filter excludes it.
            #expect(try await service.searchCount(parameters: params) == 0)

            try await pipeline.applyClassificationOverrides([
                DocumentClassificationOverrideData(
                    volumeId: "frus1969-76v01", documentId: "d1",
                    isEditorialNote: true, parsedIsEditorialNote: false),
            ])
            // After the override, the same query finds it — no per-consumer change needed.
            #expect(try await service.searchCount(parameters: params) == 1)
        }
    }
}

// MARK: - A correction undone on another device

/// A document whose type was corrected on two devices, and undone on one of them (L197, #2375).
///
/// The devices are two stores. ``sync(from:to:)`` is iCloud between them, which can bring a change to a device while its app
/// isn't looking. A launch is a new pipeline over the same index and the same settings, given the store's corrections as
/// `FRUSExplorerApp`'s launch gives them, and an import that has settled is `reconcile`, as in the app
/// (`ReaderWorkAfterIndexingTests.theAppIsWired` holds the app to that call).
///
/// **The order that failed** is an undo that is in the store before the launch reads it. The launch gives the index the
/// corrections the store holds, and the undone one isn't among them; and the settled import looked for undone corrections
/// among those the launch had given. So nothing knew that the index still had the reader's type. The other order, an undo
/// that comes after the launch has read the store, was mended in 1.1.1 (L173).
///
/// Version history:
///   1.0 — L197 (#2375): initial implementation
@Suite("A corrected type, undone on another device (#2375)")
@MainActor
struct CorrectionUndoneElsewhereTests {

    nonisolated private static let volumeId = "frus1969-76v01"

    /// A device: the reader's store, and a library whose index outlives a launch.
    @MainActor
    private final class Device {
        let container: ModelContainer
        let folder: URL
        let settings: UserDefaults
        var context: ModelContext { container.mainContext }
        var volumeFile: URL { folder.appendingPathComponent("volumes/\(CorrectionUndoneElsewhereTests.volumeId).xml") }
        var database: URL { folder.appendingPathComponent("frus.db") }

        init() throws {
            container = try ModelContainer.makeTestContainer()
            let name = "CorrectionUndoneElsewhere-\(UUID().uuidString)"
            folder = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
            settings = try #require(UserDefaults(suiteName: name))
            try FileManager.default.createDirectory(at: folder.appendingPathComponent("volumes"), withIntermediateDirectories: true)
            try writeClassificationFixture(to: volumeFile, volumeId: CorrectionUndoneElsewhereTests.volumeId)
        }

        func remove() {
            settings.removePersistentDomain(forName: folder.lastPathComponent)
            try? FileManager.default.removeItem(at: folder)
        }

        /// Opens the index as a launch does and gives it the store's corrections; the first one indexes the volume.
        func launch() async throws -> IndexingPipeline {
            let isFirst = !FileManager.default.fileExists(atPath: database.path)
            let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                                volumesDirectory: folder.appendingPathComponent("volumes"),
                                                concurrencyLimit: 1, defaults: settings)
            if isFirst { try await pipeline.indexVolume(CorrectionUndoneElsewhereTests.volumeId) }
            try await pipeline.applyClassificationOverrides(DocumentClassificationOverrideStore.snapshot(context: context))
            return pipeline
        }

        /// An iCloud import has settled.
        func importSettles(_ pipeline: IndexingPipeline, withFile: Bool = true) async {
            let file = volumeFile
            await DocumentClassificationOverrideStore.reconcile(context: context, pipeline: pipeline,
                                                                volumeURL: { _ in withFile ? file : nil })
        }

        /// The documents the index calls editorial notes. FRUS prints one: d2.
        func editorialNotes(_ pipeline: IndexingPipeline) async throws -> [String] {
            var notes: [String] = []
            for document in ["d1", "d2"] {
                let isNote = try await pipeline.effectiveIsEditorialNote(volumeId: CorrectionUndoneElsewhereTests.volumeId,
                                                                         documentId: document)
                if isNote == true { notes.append(document) }
            }
            return notes
        }

        /// The reader calls d1 an editorial note, or takes that back.
        func correct() throws {
            DocumentClassificationOverrideStore.setOverride(
                volumeId: CorrectionUndoneElsewhereTests.volumeId, documentId: "d1", isEditorialNote: true,
                parsedIsEditorialNote: false, context: context)
            try context.save()
        }
        func undo() throws {
            for one in DocumentClassificationOverrideStore.fetchAll(context: context) { context.delete(one) }
            try context.save()
        }
    }

    /// What iCloud carries: the other device's store comes to hold the corrections this one holds.
    private func sync(from one: Device, to other: Device) throws {
        let there = DocumentClassificationOverrideStore.fetchAll(context: one.context)
        let here = DocumentClassificationOverrideStore.fetchAll(context: other.context)
        for gone in here where !there.contains(where: { $0.id == gone.id }) { other.context.delete(gone) }
        for new in there where !here.contains(where: { $0.id == new.id }) {
            let copy = DocumentClassificationOverride(volumeId: new.volumeId, documentId: new.documentId,
                                                      isEditorialNote: new.isEditorialNote,
                                                      parsedIsEditorialNote: new.parsedIsEditorialNote)
            copy.id = new.id
            copy.createdAt = new.createdAt
            other.context.insert(copy)
        }
        try other.context.save()
    }

    /// Two devices that both show the reader's type for d1, which was corrected on the first; the second's app is closed.
    private func twoDevices() async throws -> (first: Device, second: Device) {
        let first = try Device(), second = try Device()
        try first.correct()
        try sync(from: first, to: second)
        let pipeline = try await second.launch()
        await second.importSettles(pipeline)
        try #require(try await second.editorialNotes(pipeline) == ["d1", "d2"], "the correction didn't reach the second device")
        return (first, second)
    }

    /// Where an undo can come in the second device's launch.
    enum Arrival: String, CaseIterable { case beforeTheLaunchReadsTheStore, afterIt }

    @Test("The second device takes back the type FRUS gives the document, whenever the undo comes", arguments: Arrival.allCases)
    func anUndoIsFound(_ arrival: Arrival) async throws {
        let (first, second) = try await twoDevices()
        defer { first.remove(); second.remove() }
        try first.undo()

        if arrival == .beforeTheLaunchReadsTheStore { try sync(from: first, to: second) }
        let pipeline = try await second.launch()
        if arrival == .afterIt { try sync(from: first, to: second) }
        await second.importSettles(pipeline)
        #expect(try await second.editorialNotes(pipeline) == ["d2"], "the document keeps a type that the reader took back")

        // And it stays so: a volume indexed again, and another launch.
        try await pipeline.indexVolume(Self.volumeId)
        #expect(try await second.editorialNotes(pipeline) == ["d2"])
        let later = try await second.launch()
        await second.importSettles(later)
        #expect(try await second.editorialNotes(later) == ["d2"])
        #expect(await later.writtenCorrections.isEmpty)
    }

    /// The reader goes on correcting on the second device while the undo is on its way.
    @Test("A correction the reader still has is left alone when another is undone")
    func onlyTheUndoneOneGoesBack() async throws {
        let (first, second) = try await twoDevices()
        defer { first.remove(); second.remove() }
        try first.undo()
        try sync(from: first, to: second)
        DocumentClassificationOverrideStore.setOverride(
            volumeId: Self.volumeId, documentId: "d2", isEditorialNote: false, parsedIsEditorialNote: true,
            context: second.context)
        try second.context.save()
        let pipeline = try await second.launch()
        await second.importSettles(pipeline)
        #expect(try await second.editorialNotes(pipeline).isEmpty, "d1 is a document again, and d2 is still the reader's document")
        #expect(await pipeline.writtenCorrections.map(\.documentId) == ["d2"])
    }

    /// FRUS can have changed the type since: the file on the device says what it is today. Without the file, the document
    /// takes the type it had when it was corrected.
    @Test("The type that comes back is the one the volume's file gives today")
    func theTypeIsTodays() async throws {
        for withFile in [true, false] {
            let (first, second) = try await twoDevices()
            defer { first.remove(); second.remove() }
            try first.undo()
            try sync(from: first, to: second)
            let xml = try String(contentsOf: second.volumeFile, encoding: .utf8)
            try xml.replacingOccurrences(of: "type=\"document\" xml:id=\"d1\"",
                                         with: "type=\"document\" subtype=\"editorial-note\" xml:id=\"d1\"")
                .write(to: second.volumeFile, atomically: true, encoding: .utf8)
            let pipeline = try await second.launch()
            await second.importSettles(pipeline, withFile: withFile)
            #expect(try await second.editorialNotes(pipeline) == (withFile ? ["d1", "d2"] : ["d2"]), "with the file: \(withFile)")
        }
    }

    /// iCloud turned off for the app empties the store until it's on again, and no import settles meanwhile (measured on
    /// 2026-11-29). The reader undid nothing.
    @Test("iCloud turned off for the app undoes no correction, and each is as it was when it's on again")
    func anEmptiedStoreIsNoUndo() async throws {
        let (first, second) = try await twoDevices()
        defer { first.remove(); second.remove() }
        try second.undo()
        let off = try await second.launch()
        #expect(try await second.editorialNotes(off) == ["d1", "d2"], "the reader's correction went with the store")

        try sync(from: first, to: second)
        let on = try await second.launch()
        await second.importSettles(on)
        #expect(try await second.editorialNotes(on) == ["d1", "d2"])
        #expect(await on.writtenCorrections.count == 1)
    }

    /// *Fix iCloud Sync* empties the store and brings it back in parts, and an import can settle between two of them.
    @Test("An import that settles before the corrections are back gives FRUS's type only until the next one")
    func aHalfReturnedStore() async throws {
        let (first, second) = try await twoDevices()
        defer { first.remove(); second.remove() }
        try second.undo()
        let pipeline = try await second.launch()
        await second.importSettles(pipeline)
        #expect(try await second.editorialNotes(pipeline) == ["d2"])
        try sync(from: first, to: second)
        await second.importSettles(pipeline)
        #expect(try await second.editorialNotes(pipeline) == ["d1", "d2"], "the correction came back and the document didn't take it")
    }

    /// Where the index opens it's emptied, and where it doesn't its files are deleted.
    @Test("A reset leaves no list of the documents the reader corrected", arguments: [true, false])
    func aResetForgetsThem(whereTheIndexOpens opens: Bool) async throws {
        let (first, second) = try await twoDevices()
        defer { first.remove(); second.remove() }
        try #require(second.settings.data(forKey: IndexingPipeline.writtenCorrectionsKey) != nil)
        if opens {
            let appState = AppState()
            appState.indexingPipeline = try await second.launch()
            await ResetService.resetSearchIndex(appState: appState) { _ in }
        } else {
            await SearchIndexFile(databaseURL: second.database, volumesDirectory: second.folder.appendingPathComponent("volumes"),
                                  defaults: second.settings).deleteIndex()
        }
        #expect(second.settings.data(forKey: IndexingPipeline.writtenCorrectionsKey) == nil)
    }

    /// The list is what says that a type in the index is the reader's, so it stays where the index does. The reader is told
    /// then that not everything was erased (row L198), and those types go back once iCloud has settled.
    @Test("An index whose files can't be deleted keeps the list of the types the reader gave it")
    func anIndexThatStaysKeepsItsList() async throws {
        let (first, second) = try await twoDevices()
        defer { first.remove(); second.remove() }
        // A file can't be deleted from a folder that can't be written in.
        let folder = second.folder.path
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder)
        let areGone = await SearchIndexFile(databaseURL: second.database,
                                            volumesDirectory: second.folder.appendingPathComponent("volumes"),
                                            defaults: second.settings).deleteIndex()
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder)
        try #require(!areGone && FileManager.default.fileExists(atPath: second.database.path), "precondition: the index stays")
        #expect(second.settings.data(forKey: IndexingPipeline.writtenCorrectionsKey) != nil)

        try second.undo()
        let pipeline = try await second.launch()
        await second.importSettles(pipeline)
        #expect(try await second.editorialNotes(pipeline) == ["d2"], "an erased correction is still in the index")
    }
}

// MARK: - The page that's open

/// The reader's web view over what a view model has drawn, put up as the iPhone's page puts it up: a spinner while the
/// document is being read, then the page.
private struct CorrectedPage: View {
    let vm: DocumentViewModel
    var footnote: FootnoteReveal?
    var indexEntry: IndexEntryReveal?
    var highlightReveal: HighlightReveal?
    let highlights: [DocumentHighlight]
    /// The text size set in iOS's Settings (L201).
    var systemTextSize = DynamicTypeSize.large
    /// The system's appearance.
    var colorScheme = ColorScheme.light

    var body: some View {
        if vm.isLoading {
            ProgressView()
        } else if let model = vm.renderModel {
            FRUSDocumentWebView(model: model, footnote: footnote, indexEntry: indexEntry, highlightReveal: highlightReveal)
                .highlights(highlights)
                .environment(\.dynamicTypeSize, systemTextSize)
                .environment(\.colorScheme, colorScheme)
        }
    }
}

/// A document open in a window: read from a file, under the type an index gives it, with corrections stored and applied
/// by the calls the Research rail makes.
@MainActor
private final class OpenPage {

    private static let volumeId = "frus1969-76v01"

    let vm: DocumentViewModel
    private let file: URL
    private let pipeline: IndexingPipeline
    private let container: ModelContainer
    private let window: UIWindow
    private let host: UIHostingController<CorrectedPage>

    /// Opens a document for `body`, then takes its window down and removes its files: `d1`, a telegram, or `d2`, an
    /// editorial note. Each has forty paragraphs of its own words, `p07w03` the third of the seventh, and a footnote in
    /// each of the first thirty. Or `index`, an index of eighty entries, `in50` the fiftieth.
    ///
    /// - Parameters:
    ///   - documentId: The document to open.
    ///   - words: Words of the document that a highlight already covers, if any.
    ///   - body: What the reader does.
    static func with(_ documentId: String, highlighting words: String? = nil,
                     _ body: @MainActor (OpenPage) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCorrectedPageTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let page = try await OpenPage(documentId, in: dir, highlighting: words)
        defer { page.close() }
        try await body(page)
    }

    private init(_ documentId: String, in dir: URL, highlighting words: String?) async throws {
        func text(of id: String) -> String {
            (1...40).map { p in
                let words = (1...45).map { String(format: "p%02dw%02d", p, $0) }.joined(separator: " ")
                let note = p > 30 ? "" : "<note n=\"\(p)\" xml:id=\"\(id)fn\(p)\">Note \(p), "
                    + "long enough to take two lines of the page or more, so that the notes alone fill the view.</note>"
                return "<p>\(words)\(note)</p>"
            }.joined()
        }
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let file = dir.appendingPathComponent("volumes").appendingPathComponent("\(Self.volumeId).xml")
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(Self.volumeId)</title></titleStmt></fileDesc></teiHeader>
          <text><body>
            <div type="document" xml:id="d1" n="1"><head>Telegram From the Embassy</head>\(text(of: "d1"))</div>
            <div type="document" subtype="editorial-note" xml:id="d2" n="2"><head>Editorial Note</head>\(text(of: "d2"))</div>
          </body><back>
            <div type="section" subtype="index" xml:id="index"><head>Index</head><list>\((1...80).map {
                "<item xml:id=\"in\($0)\">Entry \($0), \($0)</item>" }.joined())</list></div>
          </back></text>
        </TEI>
        """.write(to: file, atomically: true, encoding: .utf8)
        try await pipeline.indexVolume(Self.volumeId)

        let container = try ModelContainer.makeTestContainer()
        let vm = DocumentViewModel(
            entry: DocumentBrowserEntry(documentId: documentId, volumeId: Self.volumeId, header: ""),
            volumeEntry: nil, parser: FRUSDocumentParser())
        vm.effectiveClassificationLookup = { [context = container.mainContext] volumeId, documentId in
            await DocumentClassificationOverrideStore.effective(volumeId: volumeId, documentId: documentId,
                                                                pipeline: pipeline, context: context)
        }
        await vm.load(volumeURL: file)
        let model = try #require(vm.renderModel, "the document couldn't be read")

        var highlights: [DocumentHighlight] = []
        if let words {
            let flat = buildFlatText(from: model)
            let range = try #require(flat.range(of: words), "\"\(words)\" is not in the document")
            let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
            highlights = [DocumentHighlight(
                volumeId: Self.volumeId, documentId: documentId, startOffset: start, endOffset: start + words.utf16.count,
                renderingVersion: ASTToRenderNodeConverter.renderingVersion(for: model))]
        }

        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "the test host has no window scene to host the page in")
        let window = UIWindow(windowScene: scene)
        host = UIHostingController(rootView: CorrectedPage(vm: vm, highlights: highlights))
        window.rootViewController = host
        window.isHidden = false
        window.layoutIfNeeded()
        self.vm = vm
        self.file = file
        self.pipeline = pipeline
        self.container = container
        self.window = window
    }

    private func close() {
        window.isHidden = true
        window.rootViewController = nil
    }

    /// Removes the volume's file, so that nothing can read the document again.
    func removeFile() throws { try FileManager.default.removeItem(at: file) }

    /// Sets iOS's text size, as Control Center does with the document open.
    func setSystemTextSize(_ size: DynamicTypeSize) { host.rootView.systemTextSize = size }

    /// Turns the system's appearance to dark or light, as sunset does with the document open.
    func setAppearance(_ scheme: ColorScheme) { host.rootView.colorScheme = scheme }

    /// The first word in view, whether or not the top of the view cuts its line, and where that line stands: what the page keeps
    /// when it's drawn again (`ReaderPlace`).
    func firstInView() async throws -> (word: String, top: Double) {
        struct Place: Decodable { let offset: Int, top: Double }
        let webView = try #require(webView, "the page has no web view")
        let read = try #require(try await webView.evaluateJavaScript(ReaderPlace.read) as? String, "the page is at its top")
        let place = try JSONDecoder().decode(Place.self, from: Data(read.utf8))
        let word = try await webView.evaluateJavaScript("window.FRUSOffsets.flatText.slice(\(place.offset), \(place.offset + 6))")
        return (try #require(word as? String), place.top)
    }

    /// Names the footnote that the document was opened at, if there was one, and no index entry: what the document's view does as it
    /// opens, and again each time the reader comes back to it from another.
    func open(atFootnote anchor: String?) {
        host.rootView.footnote = anchor.map(FootnoteReveal.init(openedAt:))
        host.rootView.indexEntry = nil
    }

    /// Brings the reader to a footnote of the document on the page, as a tap on a link to one does.
    func follow(toFootnote anchor: String) { host.rootView.footnote = FootnoteReveal(followedTo: anchor) }

    /// Brings the reader to an entry of the index on the page, as a tap on a *See* reference in it does.
    func follow(toIndexEntry anchor: String) { host.rootView.indexEntry = IndexEntryReveal(anchor: anchor) }

    /// Brings the reader to the document's highlight, as its row in the Research rail does (L216).
    func followToTheHighlight() { host.rootView.highlightReveal = host.rootView.highlights.first.map { HighlightReveal(id: $0.id) } }

    /// Corrects the document's type to `isEditorialNote`, or with `nil` takes the correction back, then has the page
    /// follow, as the rail does.
    func correct(to isEditorialNote: Bool?) async throws {
        let context = container.mainContext, documentId = vm.entry.documentId
        if let isEditorialNote {
            DocumentClassificationOverrideStore.setOverride(
                volumeId: Self.volumeId, documentId: documentId, isEditorialNote: isEditorialNote,
                parsedIsEditorialNote: try #require(vm.parsedIsEditorialNote as Bool?), context: context)
            await DocumentClassificationOverrideStore.saveAndApply(context: context, pipeline: pipeline)
        } else {
            let made = try #require(DocumentClassificationOverrideStore.override(
                volumeId: Self.volumeId, documentId: documentId, context: context))
            let restore = made.snapshot
            DocumentClassificationOverrideStore.remove(made, context: context)
            await DocumentClassificationOverrideStore.saveAndApply(context: context, pipeline: pipeline, restoring: restore)
        }
        await vm.redrawAsClassified()
    }

    // MARK: What the page shows

    /// The web view on the page.
    var webView: WKWebView? {
        var views: [UIView] = [window]
        while let view = views.popLast() {
            if let web = view as? WKWebView { return web }
            views += view.subviews
        }
        return nil
    }

    /// What the page shows, and where on it the reader is.
    struct Shown: Decodable, Equatable {
        /// Whether the document is drawn in the editorial note's block.
        let isNote: Bool
        /// How tall the page is.
        let height: Double
        /// How far down it the top of the view stands.
        let scrolled: Double
        /// The word asked about, or the first that begins in view; empty when there is none.
        let word: String
        /// How far below the top of the view that word stands.
        let top: Double
        /// The words under each highlight that's drawn.
        let highlighted: [String]
        /// The footnote that this page, since it was drawn, was brought to.
        let footnote: String?
        /// How large the page's text is drawn, in points.
        let textSize: Double
        /// The page's ground, as CSS gives it.
        let ground: String
    }

    /// What the page shows once it has loaded and stands still, with `isReached` true of it: the page and its scroll view
    /// are in two processes, so readings must agree. The last reading, after ten seconds.
    ///
    /// - Parameters:
    ///   - word: The word to find, or `nil` for the first that begins in view.
    ///   - isReached: What the page must have come to, such as the document's new shape.
    func shown(_ word: String? = nil, when isReached: (Shown) -> Bool = { _ in true }) async throws -> Shown {
        let script = #"""
        (() => {
          const root = document.querySelector('.frus-document');
          if (document.readyState !== 'complete' || !root) { return null; }
          const wanted = '\#(word ?? "")', words = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
          let word = '', top = 0;
          while (!word && words.nextNode()) {
            for (const found of words.currentNode.data.matchAll(/p\d\dw\d\d/g)) {
              const range = new Range();
              range.setStart(words.currentNode, found.index);
              range.setEnd(words.currentNode, found.index + found[0].length);
              const y = range.getBoundingClientRect().top;
              if (wanted ? found[0] === wanted : y >= 0) { word = found[0]; top = y; break; }
            }
          }
          return JSON.stringify({
            isNote: !!root.querySelector('.editorial-note'), height: document.documentElement.scrollHeight,
            scrolled: window.scrollY, word, top,
            highlighted: [...CSS.highlights.values()].flatMap(drawn => [...drawn].map(range => range.toString())),
            footnote: window.\#(FootnoteLanding.revealedGlobal) ?? null,
            textSize: parseFloat(getComputedStyle(document.body).fontSize),
            ground: getComputedStyle(document.body).backgroundColor
          });
        })()
        """#
        var last: Shown?, agreeing = 0
        for _ in 0..<200 where agreeing < 3 {
            try await Task.sleep(for: .milliseconds(50))
            guard let webView, let text = (try? await webView.evaluateJavaScript(script)) as? String else { continue }
            let now = try JSONDecoder().decode(Shown.self, from: Data(text.utf8))
            let scrolled = webView.scrollView.contentOffset.y + webView.scrollView.adjustedContentInset.top
            agreeing = now == last && abs(now.scrolled - scrolled) < 1 && isReached(now) ? agreeing + 1 : 0
            last = now
        }
        return try #require(last, "the page drew nothing")
    }

    /// What the page shows half a second from now, when a scroll that it had been asked for would be under way or over.
    func shownAfterAWhile() async throws -> Shown {
        try await Task.sleep(for: .milliseconds(500))
        return try await shown()
    }

    /// Scrolls the page to `y`, as a finger does, and says what it shows there.
    func scroll(to y: Double) async throws -> Shown {
        let scrollView = try #require(webView, "the page has no web view").scrollView
        scrollView.setContentOffset(CGPoint(x: 0, y: y - scrollView.adjustedContentInset.top), animated: false)
        return try await shown()
    }
}

// MARK: - EarlyLandingTests

/// A document opened at one of its footnotes, as by a link in another document, comes to it, and so does an index at the
/// entry a *See* reference names, though the page is asked for it before it has loaded (L173; the owner's answer 845).
///
/// SwiftUI updates the reader's view again before its page has loaded. The page was asked for the note then, didn't have
/// it yet, and wasn't asked again, so all 15,633 links in the volumes to a footnote of another document opened that
/// document at its top.
///
/// Version history:
///   1.0 — L173: initial implementation
///   1.1 — 2027-01-01 (row L216): and a highlight, whose row can be chosen while its document is still being read
@Suite("A page asked for a footnote or an index entry before it has loaded comes to it once it has (answer 845)")
@MainActor
struct EarlyLandingTests {

    @Test("A document opened at a footnote comes to it, and leaves the reader where they go next")
    func aFootnoteAskedForEarlyIsReached() async throws {
        try await OpenPage.with("d1") { page in
            page.open(atFootnote: "d1fn20")
            let arrived = try await page.shown(when: { $0.footnote != nil && $0.scrolled > 0 })
            #expect(arrived.footnote == "fnote-x-d1fn20", "the document opens at its top, and the note is never come to")
            #expect(arrived.scrolled > 0)
            let left = try await page.scroll(to: 300)
            page.open(atFootnote: "d1fn20")
            #expect(try await page.shown().scrolled == left.scrolled, "the reader is taken back to a note they have left")
        }
    }

    @Test("An index asked for an entry before it has loaded comes to it")
    func anIndexEntryAskedForEarlyIsReached() async throws {
        try await OpenPage.with("index") { page in
            page.follow(toIndexEntry: "in50")
            let arrived = try await page.shown(when: { $0.footnote != nil && $0.scrolled > 0 })
            #expect(arrived.footnote == "ix-in50", "the index stays at its top, and the entry is never come to")
        }
    }

    /// The Research rail opens while its document is still being read, and where the volume isn't on the device. A choice that has
    /// been answered stays answered when the page is drawn again, here at a larger text size.
    @Test("A highlight's row chosen before the page is there brings the reader to its passage, and leaves them where they go next (L216)")
    func aHighlightChosenEarlyIsReached() async throws {
        try await OpenPage.with("d1", highlighting: "p30w05 p30w06") { page in
            page.followToTheHighlight()
            let arrived = try await page.shown("p30w05", when: { $0.scrolled > 0 })
            let height = Double(try #require(page.webView).bounds.height)
            #expect(arrived.scrolled > 0 && arrived.top > height * 0.1 && arrived.top < height * 0.5,
                    "the passage isn't in the upper half of the page: \(arrived.top) of \(height), \(arrived.scrolled) down the document")
            let left = try await page.scroll(to: 300)
            page.setSystemTextSize(.xxxLarge)
            let larger = try await page.shown(when: { $0.textSize > left.textSize && !$0.highlighted.isEmpty })
            #expect(larger.textSize > left.textSize, "precondition: the page is drawn again")
            #expect(larger.scrolled < arrived.scrolled / 2, "a larger text size takes the reader back to a highlight they have left")
        }
    }

    @Test("A note the document doesn't hold is looked for once more when the page has loaded, and then let be")
    func aMissingNoteIsLetBe() async throws {
        try await OpenPage.with("d1") { page in
            page.open(atFootnote: "d1fn99")
            let shown = try await page.shown()
            #expect(shown.footnote == nil && shown.scrolled == 0)
        }
    }
}

// MARK: - SameLinkAgainTests

/// A link to a footnote of the document on the page leads there each time it's followed, and so does an index's *See* (row L217).
///
/// Until L217 the page took a second tap on the same link for the first, which it had answered, so nothing happened. The
/// catalogue's volumes have 1,434 such links, in 1,189 documents. On iPhone and iPad a *See* failed in the same way once, for a
/// reader who had followed it, gone to another document and come back to the index. What the page's record is for stays as it was:
/// the reader isn't taken back to a footnote they have left, whether the page is drawn again or they come back to the document.
///
/// The reader's own web view is run here, in a window. What the two document views hand it is read from their source: a link
/// can't be tapped here, and nothing on the Mac runs a unit test.
///
/// Version history:
///   1.0 — 2027-01-01 (row L217): initial implementation
@Suite("A link to a footnote of the document on the page leads there each time it's followed (L217)", .serialized)
@MainActor
struct SameLinkAgainTests {

    @Test("It leads there again once the reader has scrolled away, and so does one to the footnote they opened the document at", arguments: [false, true])
    func aFootnoteLinkLeadsThereAgain(theyOpenedItThere: Bool) async throws {
        try await OpenPage.with("d1") { page in
            if theyOpenedItThere { page.open(atFootnote: "d1fn20") } else { page.follow(toFootnote: "d1fn20") }
            let first = try await page.shown(when: { $0.footnote != nil && $0.scrolled > 0 })
            try #require(first.footnote == "fnote-x-d1fn20" && first.scrolled > 1_000, "precondition: the page is at the footnote: \(first)")
            for time in ["second", "third"] {
                let left = try await page.scroll(to: 300)
                page.follow(toFootnote: "d1fn20")
                let again = try await page.shown(when: { $0.scrolled != left.scrolled })
                #expect(abs(again.scrolled - first.scrolled) <= 1, "the \(time) time the link leads to \(again.scrolled), and not to \(first.scrolled)")
            }
        }
    }

    /// What can make a page go back to a footnote.
    enum Occasion: CaseIterable, Sendable {
        /// The reader comes back from another document or another tab. This one's view then names the footnote it was opened at again.
        case aReturn
        /// The page is drawn again, here at a larger text size.
        case aRedrawing
    }

    @Test("A reader who has left a footnote isn't taken back to it, and its link still leads there", arguments: Occasion.allCases)
    func aFootnoteThatWasLeftStaysLeft(_ occasion: Occasion) async throws {
        try await OpenPage.with("d1") { page in
            page.open(atFootnote: "d1fn20")
            let opened = try await page.shown(when: { $0.footnote != nil && $0.scrolled > 0 })
            try #require(opened.footnote == "fnote-x-d1fn20", "precondition: the document opens at the footnote")
            page.follow(toFootnote: "d1fn3")
            let followed = try await page.shown(when: { $0.footnote == "fnote-x-d1fn3" && $0.scrolled != opened.scrolled })
            try #require(followed.footnote == "fnote-x-d1fn3" && followed.scrolled > 1_000, "precondition: the link leads to the other one: \(followed)")
            let left = try await page.scroll(to: 300)
            var size = left.textSize
            switch occasion {
            case .aReturn:
                page.open(atFootnote: "d1fn20")
                let stayed = try await page.shownAfterAWhile()
                #expect(stayed.scrolled == left.scrolled, "the reader comes back to another place than they left")
            case .aRedrawing:
                page.setSystemTextSize(.xxxLarge)
                _ = try await page.shown(when: { $0.textSize > left.textSize })
                let larger = try await page.shownAfterAWhile()
                try #require(larger.textSize > left.textSize, "precondition: the page is drawn again")
                #expect(larger.footnote == nil && larger.scrolled < followed.scrolled / 2, "the page goes back to a footnote: \(larger)")
                size = larger.textSize
            }
            // It stayed because it was left, and not because the page no longer answers.
            page.follow(toFootnote: "d1fn3")
            let again = try await page.shown(when: { $0.footnote == "fnote-x-d1fn3" && $0.scrolled > 1_000 })
            #expect(again.footnote == "fnote-x-d1fn3" && again.scrolled > 1_000 && again.textSize == size, "the link does nothing now: \(again)")
        }
    }

    @Test("An index's See leads to its entry again for a reader who has come back to the index from another document")
    func aSeeLeadsThereAgainAfterAReturn() async throws {
        try await OpenPage.with("index") { page in
            page.follow(toIndexEntry: "in50")
            let first = try await page.shown(when: { $0.footnote != nil && $0.scrolled > 0 })
            try #require(first.footnote == "ix-in50" && first.scrolled > 0, "precondition: the page is at the entry: \(first)")
            let left = try await page.scroll(to: 20)
            page.open(atFootnote: nil)
            let stayed = try await page.shownAfterAWhile()
            #expect(stayed.scrolled == left.scrolled, "the reader comes back to another place than they left")
            page.follow(toIndexEntry: "in50")
            let again = try await page.shown(when: { $0.scrolled != left.scrolled })
            #expect(abs(again.scrolled - first.scrolled) <= 1, "the reference leads to \(again.scrolled), and not to \(first.scrolled)")
        }
    }

    // MARK: The two views' own lines

    @Test("Both document views hand on each tap as a new value, and the footnote their document was opened at as the same one")
    func bothViewsHandThemOn() throws {
        for path in ["FRUSExplorer/DocumentView/DocumentView.swift", "FRUSExplorer/App/MacDocumentView.swift"] {
            let view = try CorrectedDocumentPageTests.code(path)
            for line in ["revealedFootnote = entry.footnoteAnchor.map(FootnoteReveal.init(openedAt:)) revealedIndexEntry = nil",
                         "if let footnoteAnchor, documentId == entry.documentId, volumeId == entry.volumeId { "
                            + "revealedFootnote = FootnoteReveal(followedTo: footnoteAnchor) return }",
                         "revealedIndexEntry = IndexEntryReveal(anchor: anchor)",
                         "footnote: revealedFootnote, indexEntry: revealedIndexEntry,"] {
                #expect(view.components(separatedBy: line).count == 2, "\(path) doesn't have this once: \(line)")
            }
        }
        let webViews = try CorrectedDocumentPageTests.code("FRUSExplorer/TEI/FRUSDocumentWebView.swift")
        let asked = "context.coordinator.pendingFootnote = footnote let footnoteChanged = context.coordinator.isFootnoteWaiting"
        #expect(webViews.components(separatedBy: asked).count == 3, "one of the two web views decides for itself")
    }
}

// MARK: - CorrectedDocumentPageTests

/// The page a reader has open is drawn again when they correct its document's type, and they stay where they are
/// (#279, L173).
///
/// Until L173 both platforms' pages asked `DocumentViewModel.load` to draw it again, which returns at once for a
/// document already drawn, and the web view told one page from another by the document's id, which is the same. So the
/// Research rail and the index had the new type, and the page kept its old shape, badge and title until the document
/// was opened again.
///
/// The reader's own web view is run here, in a window, over a view model that has read a real file and asks a real
/// index. The two pages' own part, a few lines each, is read from their source: the rail can't be pressed here, and
/// nothing on the Mac runs a unit test.
///
/// Version history:
///   1.0 — L173: initial implementation
@Suite("A corrected document is drawn again on the page that's open, where the reader is (#279, L173)", .serialized)
@MainActor
struct CorrectedDocumentPageTests {

    /// A document, how FRUS tags it, and what the page is titled under each type.
    struct Case: CustomTestStringConvertible, Sendable {
        let documentId: String
        let isNote: Bool
        let title: String
        let correctedTitle: String
        var testDescription: String { isNote ? "an editorial note, corrected to a document" : "a document, corrected to an editorial note" }
    }

    /// A note headed only *Editorial Note* is titled with its number, as every list names it (#1372).
    nonisolated static let cases = [
        Case(documentId: "d1", isNote: false, title: "Telegram From the Embassy", correctedTitle: "Telegram From the Embassy"),
        Case(documentId: "d2", isNote: true, title: "Editorial Note 2", correctedTitle: "Editorial Note"),
    ]

    @Test("A correction and its undo are each drawn: the body, the badge and the title, with nothing read again",
          arguments: cases)
    func aCorrectionIsDrawn(_ document: Case) async throws {
        try await OpenPage.with(document.documentId) { page in
            try #require(try await page.shown().isNote == document.isNote, "precondition: drawn as FRUS tags it")
            let webView = page.webView
            try page.removeFile()
            for (step, isNote, title) in [(!document.isNote, !document.isNote, document.correctedTitle),
                                          (nil, document.isNote, document.title)] as [(Bool?, Bool, String)] {
                try await page.correct(to: step)
                let name = step == nil ? "the undo" : "the correction"
                #expect(page.vm.effectiveIsEditorialNote == isNote, "the page's badge doesn't follow \(name)")
                #expect(page.vm.entryAsRead.isEditorialNote == isNote, "the citations don't follow \(name)")
                #expect(page.vm.documentTitle == title)
                #expect(page.vm.parsedIsEditorialNote == document.isNote, "what FRUS tags it as was lost")
                #expect(try await page.shown(when: { $0.isNote == isNote }).isNote == isNote,
                        "\(name) isn't drawn on the page")
                #expect(page.vm.loadError == nil)
                #expect(page.webView === webView, "the page was taken away while it was drawn again")
            }
        }
    }

    @Test("The reader stays on their line through a correction and its undo, though the lines break elsewhere",
          arguments: cases)
    func theReaderStaysOnTheirLine(_ document: Case) async throws {
        try await OpenPage.with(document.documentId) { page in
            _ = try await page.shown()
            let before = try await page.scroll(to: 2_500)
            try #require(before.scrolled > 2_400 && !before.word.isEmpty, "precondition: the reader is well down the page")
            for (step, isNote) in [(!document.isNote, !document.isNote), (nil, document.isNote)] as [(Bool?, Bool)] {
                try await page.correct(to: step)
                let after = try await page.shown(before.word, when: { $0.isNote == isNote })
                try #require(after.isNote == isNote, "the page isn't drawn again")
                #expect(step == nil || abs(after.scrolled - before.scrolled) > 20,
                        "the line is as far down the page as it was, so keeping that distance would have done")
                #expect(abs(after.top - before.top) < 2,
                        "\(before.word) stood \(before.top) below the top of the view, and now \(after.top)")
            }
        }
    }

    @Test("A highlight made before a correction is on the same words after it, and after its undo", arguments: cases)
    func aHighlightStaysOnItsWords(_ document: Case) async throws {
        let words = "p12w10 p12w11 p12w12"
        try await OpenPage.with(document.documentId, highlighting: words) { page in
            try #require(try await page.shown().highlighted == [words], "precondition: the highlight is drawn")
            for (step, isNote) in [(!document.isNote, !document.isNote), (nil, document.isNote)] as [(Bool?, Bool)] {
                try await page.correct(to: step)
                let after = try await page.shown(when: { $0.isNote == isNote && !$0.highlighted.isEmpty })
                try #require(after.isNote == isNote, "the page isn't drawn again")
                #expect(after.highlighted == [words])
            }
        }
    }

    @Test("A reader who came for a footnote and read on isn't taken back to it")
    func theFootnoteTheyCameForIsLeft() async throws {
        try await OpenPage.with("d1") { page in
            _ = try await page.shown()
            page.open(atFootnote: "d1fn20")
            let arrived = try await page.shown(when: { $0.footnote != nil })
            try #require(arrived.footnote == "fnote-x-d1fn20", "precondition: the page is brought to the footnote")
            let before = try await page.scroll(to: 1_500)
            try await page.correct(to: true)
            let after = try await page.shown(before.word, when: \.isNote)
            try #require(after.isNote, "the page isn't drawn again")
            #expect(after.footnote == nil, "the page is brought to the footnote again")
            #expect(abs(after.top - before.top) < 2, "the page went from \(before.scrolled) down to \(after.scrolled)")
        }
    }

    @Test("Among the footnotes the reader stays as far from the page's end, and at its top they stay at its top",
          arguments: [true, false])
    func atTheEndsOfThePage(_ isAtTheEnd: Bool) async throws {
        try await OpenPage.with("d1") { page in
            let opened = try await page.shown()
            let before = isAtTheEnd ? try await page.scroll(to: opened.height - 900) : opened
            try #require(isAtTheEnd ? before.word.isEmpty : before.scrolled == 0, "precondition: \(before)")
            try await page.correct(to: true)
            let after = try await page.shown(when: \.isNote)
            try #require(after.isNote, "the page isn't drawn again")
            if isAtTheEnd {
                #expect(abs((after.height - after.scrolled) - (before.height - before.scrolled)) < 2, "\(before), then \(after)")
            } else {
                #expect(after.scrolled == 0)
            }
        }
    }

    // MARK: The two pages' own lines

    /// `path`'s code, comments blanked, with each run of space as one.
    fileprivate static func code(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return NaturalLanguageReadinessScanTests.code(try String(contentsOf: root.appending(path: path), encoding: .utf8))
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    @Test("Both pages draw the document again when the rail changes its type, and the Mac's window follows its title")
    func bothPagesDrawItAgain() throws {
        let phone = try Self.code("FRUSExplorer/DocumentView/DocumentView.swift")
        #expect(phone.contains("onClassificationChanged: { Task { await vm.redrawAsClassified() } })"))
        let mac = try Self.code("FRUSExplorer/App/MacDocumentView.swift")
        #expect(mac.contains("onClassificationChanged: { Task { await vm.redrawAsClassified() "
                             + "if vm.renderModel != nil { documentsRead[entry.id] = shown } } })"))
    }

    @Test("The Mac's web view and the iPhone's and iPad's each tell a corrected document from the page they show")
    func bothWebViewsTellThemApart() throws {
        let file = try Self.code("FRUSExplorer/TEI/FRUSDocumentWebView.swift")
        for call in ["isEditorialNote: model.isDrawnAsEditorialNote", "context.coordinator.drawAgain(html, for: sig, in: webView)"] {
            #expect(file.components(separatedBy: call).count == 3, "\(call) isn't in both web views")
        }
    }
}

// MARK: - SameDocumentDrawnAgainTests

/// A document drawn again for any reason keeps the reader where they are (L201), as one under its corrected type has since L173.
///
/// A change of the text's size, the column's width or the appearance loads the page again, and it opened at its top. A
/// reader far down a long document lost their place when the sun set. Since L201 a document follows iOS's text size, which can
/// be changed from Control Center with the document open, so the same loss would have met more readers.
///
/// Version history:
///   1.0 — 2026-12-31 (row L201): initial implementation
///   1.1 — 2027-01-01 (row L201): a size that comes while the last page is still loading, which no test had caught
@Suite("The same document drawn another way keeps the reader's line: at another text size, and in the dark (L201)", .serialized)
@MainActor
struct SameDocumentDrawnAgainTests {

    /// How far a line may move, in points: a page scrolls to whole pixels.
    private static let tolerance = 2.0

    @Test("The line at the top of the view stays there as iOS's text size goes to its largest and back")
    func aNewTextSizeKeepsTheLine() async throws {
        try await OpenPage.with("d1") { page in
            #expect(try await page.shown().textSize == 14, "precondition: a document at Medium and at iOS's usual size")
            _ = try await page.scroll(to: 2_500)
            let line = try await page.firstInView()
            for (size, points) in [(DynamicTypeSize.xxxLarge, 19), (.accessibility5, 44), (.large, 14)] as [(DynamicTypeSize, Double)] {
                page.setSystemTextSize(size)
                let after = try await page.shown(line.word, when: { $0.textSize == points })
                try #require(after.textSize == points, "at \(size) the page's text is \(after.textSize) points")
                #expect(abs(after.top - line.top) < Self.tolerance,
                        "at \(size) \(line.word) stood \(line.top) below the top of the view, and now \(after.top)")
            }
        }
    }

    /// Seen on an iPhone 17 in the row's own trial: each new page took the first letter of its top line for the place, and the
    /// letter it had landed by was further along that line. So the reader climbed a line in four changes.
    @Test("Through all of iOS's text sizes and back the page is where it was, to the letter")
    func thereAndBackIsTheSamePlace() async throws {
        try await OpenPage.with("d1") { page in
            _ = try await page.shown()
            // Several places down the document, since a letter at the start of its line at every size would show nothing.
            for down in [1_130.0, 2_500, 3_770] {
                _ = try await page.scroll(to: down)
                let start = try await page.firstInView()
                for (size, points) in [(DynamicTypeSize.xLarge, 16), (.xxLarge, 17), (.xxxLarge, 19), (.accessibility1, 23), (.accessibility2, 27),
                                       (.accessibility3, 33), (.accessibility4, 39), (.accessibility5, 44), (.large, 14)] as [(DynamicTypeSize, Double)] {
                    page.setSystemTextSize(size)
                    try #require(try await page.shown(when: { $0.textSize == points }).textSize == points)
                }
                // Measured on the page, and not asked of what it remembers.
                let end = try await page.shown(start.word)
                #expect(abs(end.top - start.top) < Self.tolerance,
                        "\(down) down, “\(start.word)” stood \(start.top) below the view's top, and now \(end.top)")
            }
        }
    }

    @Test("A reader who scrolls between two changes of size keeps the new line, and not the one before")
    func aScrollBetweenTwoChangesCounts() async throws {
        try await OpenPage.with("d1") { page in
            _ = try await page.shown()
            _ = try await page.scroll(to: 1_130)
            let first = try await page.firstInView()
            page.setSystemTextSize(.xxxLarge)
            try #require(try await page.shown(when: { $0.textSize == 19 }).textSize == 19)
            _ = try await page.scroll(to: 4_000)
            let second = try await page.firstInView()
            try #require(second.word != first.word, "precondition: another place")
            page.setSystemTextSize(.accessibility1)
            let after = try await page.shown(second.word, when: { $0.textSize == 23 })
            try #require(after.textSize == 23)
            #expect(abs(after.top - second.top) < Self.tolerance, "\(second.word) stood \(second.top) down the view, and now \(after.top)")
        }
    }

    /// The slider in Control Center passes through the sizes between. This page is short enough to load between two of them.
    @Test("The line stays through several sizes one straight after another")
    func aRunOfSizesKeepsTheLine() async throws {
        try await OpenPage.with("d1") { page in
            _ = try await page.shown()
            _ = try await page.scroll(to: 2_500)
            let line = try await page.firstInView()
            for size in [DynamicTypeSize.xLarge, .xxLarge, .xxxLarge, .accessibility1, .accessibility2, .accessibility3] {
                page.setSystemTextSize(size)
                try await Task.sleep(for: .milliseconds(40))
            }
            let after = try await page.shown(line.word, when: { $0.textSize == 33 })
            try #require(after.textSize == 33)
            #expect(abs(after.top - line.top) < Self.tolerance, "\(line.word) stood \(line.top) down the view, and now \(after.top)")
        }
    }

    /// A long page is on the screen for a while before it lands. It stands at its top then, and nothing on it says where the reader
    /// was. In WebKit on the Mac a page of 3 MB did so for a sixth of a second, and one of 430 KB never; the series' longest document
    /// runs to 1.3 million characters. This page waits for a script that never comes, so that the next size finds it so each time.
    @Test("The line stays when the next size comes while a long page is still loading")
    func aSizeThatComesWhileThePageLoadsKeepsTheLine() async throws {
        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(ScriptThatNeverComes(), forURLScheme: ScriptThatNeverComes.scheme)
        let webView = WKWebView(frame: CGRect(x: 0, y: 100, width: 390, height: 500), configuration: configuration)
        let coordinator = _FRUSWebViewCoordinator()
        webView.navigationDelegate = coordinator
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "the test host has no window scene to host the page in")
        let window = UIWindow(windowScene: scene), host = UIViewController()
        host.view.addSubview(webView)
        window.rootViewController = host
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }

        func page(_ points: Int, waits: Bool = false) -> String {
            let text = (1...200).map { "<p>Paragraph \($0), of some words that take more than one line at the larger sizes.</p>" }.joined()
            return "<html><head><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"></head>"
                + "<body style=\"font-size: \(points)px\"><div class=\"frus-document\">\(text)</div>"
                + (waits ? "<script src=\"\(ScriptThatNeverComes.scheme)://script\"></script>" : "") + "</body></html>"
        }
        func signature(_ size: TextSizePreference) -> WebViewSignature {
            WebViewSignature(documentId: "d39", colorScheme: .light, textSize: size, measure: .classic, isEditorialNote: false)
        }
        /// The place that the page of `points` gives, once it's on the screen and its loading has come to `state`.
        func place(on points: Int, _ state: String) async throws -> String? {
            let isThere = "document.readyState === '\(state)' && document.querySelectorAll('p').length === 200"
                + " && getComputedStyle(document.body).fontSize === '\(points)px'"
            for _ in 0..<200 {
                if (try? await webView.evaluateJavaScript(isThere)) as? Bool == true {
                    return try await webView.evaluateJavaScript(ReaderPlace.read) as? String
                }
                try await Task.sleep(for: .milliseconds(50))
            }
            Issue.record("the page of \(points) points never came")
            return nil
        }

        let line = #"{"offset":3000,"top":-7}"#
        webView.loadHTMLString(ReaderPlace.page(page(14), landingOn: line), baseURL: nil)
        try #require(try await place(on: 14, "complete") == line, "precondition: the reader is down the page")

        coordinator.lastSignature = signature(.large)
        coordinator.drawAgain(page(19, waits: true), for: signature(.large), in: webView)
        try #require(try await place(on: 19, "loading") == nil, "precondition: the page that's loading has no place of its own")

        coordinator.lastSignature = signature(.extraLarge)
        coordinator.drawAgain(page(23), for: signature(.extraLarge), in: webView)
        #expect(try await place(on: 23, "complete") == line, "the next size took the reader to the document's top")
    }

    @Test("The line stays when the page turns dark, and light again")
    func aNewAppearanceKeepsTheLine() async throws {
        try await OpenPage.with("d1") { page in
            let ground = try await page.shown().ground
            _ = try await page.scroll(to: 2_500)
            let line = try await page.firstInView()
            page.setAppearance(.dark)
            let dark = try await page.shown(line.word, when: { $0.ground != ground })
            try #require(dark.ground != ground, "the page isn't drawn again")
            #expect(abs(dark.top - line.top) < Self.tolerance)
            page.setAppearance(.light)
            #expect(abs(try await page.shown(line.word, when: { $0.ground == ground }).top - line.top) < Self.tolerance)
        }
    }

    @Test("A highlight is on the same words at iOS's largest text size")
    func aHighlightStaysOnItsWords() async throws {
        let words = "p12w10 p12w11 p12w12"
        try await OpenPage.with("d1", highlighting: words) { page in
            try #require(try await page.shown(when: { !$0.highlighted.isEmpty }).highlighted == [words])
            page.setSystemTextSize(.accessibility5)
            #expect(try await page.shown(when: { $0.textSize == 44 && !$0.highlighted.isEmpty }).highlighted == [words])
        }
    }
}

/// Answers no request. A page that asks it for a script waits there, with all that comes before the script on the screen.
private final class ScriptThatNeverComes: NSObject, WKURLSchemeHandler {
    static let scheme = "never"
    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {}
    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {}
}
