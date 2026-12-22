// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import FRUSCoreKit
import SQLite3
@testable import ProvenanceFlowIndexGeneratorCore
import CollectionAuthorityGeneratorCore
import CrossRefValidationGeneratorCore
import SourceExplorerExportGeneratorCore

/// The generator's own file type: FRUSCoreKit, which this target imports for the index, has a reader of the same name.
private typealias FlowIndex = ProvenanceFlowIndexGeneratorCore.ProvenanceFlowIndex

// MARK: - DocumentIdInventoryTests

/// The narrower inventory the flow join needs: document divs only.
@Suite("Document id inventory")
struct DocumentIdInventoryTests {

    @Test("Only document divs are inventoried, and comments never contribute")
    func documentDivsOnly() {
        let xml = """
        <TEI><text><body>
          <div type="chapter" xml:id="ch1">
            <div type="document" xml:id="d1"><p>One</p></div>
            <div type="section" xml:id="index"><p>Back-of-book index</p></div>
            <div type="document" xml:id="d2"/>
          </div>
          <!-- editors note: 5 > 3, and this one is struck: <div type="document" xml:id="dGhost"/> -->
        </body></text></TEI>
        """
        let ids = DocumentIdInventory.documentIds(in: Data(xml.utf8))
        #expect(ids == ["d1", "d2"], """
            Got \(ids.sorted()). A section id in the inventory would let index-entry anchors — \
            49,799 of them corpus-wide — mint phantom nodes in the flow matrix, and a commented \
            div would invent a document that does not exist. The comment deliberately contains a \
            `>` before the struck div: without it, skipping to the next `>` lands past the div by \
            luck and the comment branch looks unnecessary (measured — the sweep's M8 survived a \
            comment with no earlier `>`).
            """)
    }

    @Test("A subtype attribute cannot be mistaken for type")
    func subtypeIsNotType() {
        let xml = """
        <TEI><div subtype="document" xml:id="notADoc"/>
        <div type="document" subtype="historical-document" xml:id="realDoc"/></TEI>
        """
        #expect(DocumentIdInventory.documentIds(in: Data(xml.utf8)) == ["realDoc"])
    }
}

// MARK: - ProvenanceFlowIndexGeneratorTests

/// The flow aggregation (#764), driven over a fixture corpus through the real harvester, grammar,
/// parser and authority lookup.
///
/// Version history:
///   1.0 — Session 2026-08-08: #764
///   1.1 — 2026-12-13 (L128): a labelled three-digit class, which is read by the volume's year
@Suite("Provenance flow index — generator")
struct ProvenanceFlowIndexGeneratorTests {

    private func fixtureAuthority() -> AuthorityLookup {
        AuthorityLookup(collections: [
            AuthorityCollection(id: "lot:64D199", name: "Conference Files", lotFileNorm: "64D199"),
            AuthorityCollection(id: "txt:johnson library|national security file",
                                name: "National Security File", repository: "Johnson Library"),
        ])
    }

    /// A volume of documents, each with a source note and optional outgoing refs.
    private func volume(_ id: String, documents: [(note: String, refs: [String])],
                        in directory: URL, refsInFootnotes: Bool = true) throws -> URL {
        let divs = documents.enumerated().map { index, document -> String in
            let links = document.refs
                .map { "<ref target=\"\($0)\">see</ref>" }
                .joined()
            let payload = refsInFootnotes ? "<note type=\"editorial\">\(links)</note>" : links
            return """
              <div type="document" xml:id="d\(index + 1)">
                <note type="source">\(document.note)</note>
                <p>Body.\(payload)</p>
              </div>
            """
        }.joined(separator: "\n")
        let url = directory.appendingPathComponent("\(id).xml")
        try Data("<TEI><text><body>\n\(divs)\n</body></text></TEI>".utf8).write(to: url)
        return url
    }

    private func corpus(refsInFootnotes: Bool = true) throws -> [URL] {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("flow-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let lot = "Source: Department of State, Conference Files: Lot 64 D 199, CF 1."
        let nsf = "Source: Johnson Library, National Security File, Country File, Vietnam."
        let decimal = "Source: Department of State, Central Files, 611.41/3–553. Secret."
        return [
            // d1 (lot) → d2 (library): a between-unit edge. d2 → d1: the reverse.
            // d3 (decimal) → d1 (lot): a class-source with no class target.
            // d1 → dNope: a dangling target that must not become an edge.
            try volume("frus1964-68v01", documents: [
                (lot, ["d2", "dNope", "frus1964-68v02#d1"]),
                (nsf, ["d1"]),
                (decimal, ["d1"]),
            ], in: root, refsInFootnotes: refsInFootnotes),
            try volume("frus1964-68v02", documents: [
                // Same collection as v01/d1, so this pair is a same-unit edge in both directions.
                (lot, ["frus1964-68v01#d1"]),
            ], in: root, refsInFootnotes: refsInFootnotes),
        ]
    }

    /// The run over `files`, none of which gives a printed page.
    private func build(_ files: [URL]) throws -> FlowIndex {
        try ProvenanceFlowIndexRunner.build(files: files, authority: fixtureAuthority(),
                                            pages: CitedPagePlacements([:]), generated: "2026-08-08")
    }

    private func flow(_ index: FlowIndex, _ from: String, _ to: String) -> Int {
        guard let s = index.collectionIds.firstIndex(of: from),
              let t = index.collectionIds.firstIndex(of: to) else { return 0 }
        return index.collectionFlows.first { $0.source == s && $0.target == t }?.count ?? 0
    }

    // MARK: - The join

    @Test("A reference between two collections becomes one directed flow each way")
    func directedFlows() throws {
        let index = try build(try corpus())
        let lot = "lot:64D199"
        let nsf = "txt:johnson library|national security file"
        #expect(flow(index, lot, nsf) == 1, "d1 (lot) references d2 (library)")
        #expect(flow(index, nsf, lot) == 1, "and d2 references d1 back — direction is preserved")
        #expect(flow(index, nsf, nsf) == 0)
    }

    @Test("A cross-volume reference between documents in the same collection is a same-unit flow")
    func sameUnitFlowsAreRetained() throws {
        let index = try build(try corpus())
        // frus…v01/d1 and frus…v02/d1 both cite Lot 64 D 199.
        #expect(flow(index, "lot:64D199", "lot:64D199") == 2, """
            Same-unit references must be stored, not dropped. The design excludes them from \
            display, and an artifact that had already dropped them could not say what the \
            exclusion removed.
            """)
        #expect(index.coverage.collections.sameUnitReferences == 2)
        #expect(index.coverage.collections.betweenUnitReferences
                == index.coverage.collections.joinedReferences - 2)
    }

    @Test("A reference to a target that is not a document div is not an edge")
    func danglingTargetsAreNotEdges() throws {
        let index = try build(try corpus())
        // Six refs sit inside documents; "dNope" resolves to no document div, so five are edges.
        #expect(index.coverage.referencesInsideDocuments == 6)
        #expect(index.coverage.documentEdges == 5, """
            Got \(index.coverage.documentEdges). A target that is not a document div must not \
            become an edge, or every index-entry anchor mints a node.
            """)
    }

    @Test("An unjoinable end drops the edge from that axis but not from the funnel")
    func unjoinableEndsAreCounted() throws {
        let index = try build(try corpus())
        // d3 is a decimal document referencing d1, which has no class — a class-axis miss that
        // is still a real edge.
        #expect(index.coverage.documentEdges > index.coverage.classes.joinedReferences)
        #expect(index.coverage.classes.joinedReferences == 0,
                "no fixture edge has a class at both ends")
        #expect(index.classFlows.isEmpty)
        #expect(index.classKeys.isEmpty)
    }

    /// The class axis reads a document's class with its volume's year, as the index does (L128): `File No. 138/55` is
    /// class 138 in `frus1915Supp`, and a case number in `frus1909`.
    @Test("A labelled three-digit class joins a flow in the years that print one")
    func labelledThreeDigitClassNeedsTheVolumesYear() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("flow-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let lot = "Source: Department of State, Conference Files: Lot 64 D 199, CF 1."
        let index = try build([
            try volume("frus1909", documents: [("File No. 138/55", ["d2"]), ("File No. 138/87", [])], in: root),
            try volume("frus1915Supp", documents: [
                ("File No. 138/55", ["d2"]), ("File No. 138/87", []),
                // A flow between collections, without which the build refuses the corpus.
                (lot, ["d3"]),
            ], in: root),
        ])
        #expect(index.classKeys == ["138"], "Got \(index.classKeys)")
        #expect(index.coverage.classes.joinedReferences == 1, "one reference, of 1915")
    }

    // MARK: - What the matrix measures

    @Test("Footnote references are counted separately from body-text references")
    func footnoteEdgesAreDistinguished() throws {
        let inNotes = try build(try corpus(refsInFootnotes: true))
        #expect(inNotes.coverage.footnoteEdges == inNotes.coverage.documentEdges,
                "every fixture reference is inside a note")

        let inBody = try build(try corpus(refsInFootnotes: false))
        #expect(inBody.coverage.footnoteEdges == 0, """
            Body-text references were counted as footnotes. Measured on the corpus, 95.3% of \
            edges are footnotes, and that single number is what stops the matrix being read as a \
            relation between the archives rather than as the editors' annotation practice.
            """)
        #expect(inBody.coverage.documentEdges == inNotes.coverage.documentEdges,
                "moving a reference out of a note must not change whether it is an edge")
    }

    // MARK: - Shape and determinism

    @Test("Vocabularies are sorted, rows are sorted, and every count is positive")
    func shapeInvariants() throws {
        let index = try build(try corpus())
        #expect(index.collectionIds == index.collectionIds.sorted())
        #expect(index.collectionFlows.map { [$0.source, $0.target] }
                == index.collectionFlows.map { [$0.source, $0.target] }
                    .sorted { ($0[0], $0[1]) < ($1[0], $1[1]) })
        for row in index.collectionFlows {
            #expect(row.count > 0)
            #expect(index.collectionIds.indices.contains(row.source))
            #expect(index.collectionIds.indices.contains(row.target))
        }
        #expect(index.coverage.collections.unitCount == index.collectionIds.count)
        #expect(index.coverage.collections.pairCount == index.collectionFlows.count)
    }

    @Test("The same corpus in a different order produces the same bytes")
    func deterministic() throws {
        let files = try corpus()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        #expect(try encoder.encode(try build(files)) == encoder.encode(try build(files.reversed())))
    }

    @Test("A corpus that joins no flows at all throws instead of writing an empty index")
    func emptyJoinThrows() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("flow-empty-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = try volume("frus1900v01", documents: [
            ("Printed from an unsigned copy.", ["d2"]),
            ("The original is in a private collection.", []),
        ], in: root)
        #expect(throws: ProvenanceFlowError.self) {
            _ = try ProvenanceFlowIndexRunner.build(files: [file], authority: self.fixtureAuthority(),
                                                    pages: CitedPagePlacements([:]), generated: "2026-08-08")
        }
    }
}

// MARK: - CitedPageFlowTests

/// A reference that gives a printed page (row L171, the owner's answer 739): counted where the app's own index places it on
/// a document, and refused when the index can't say.
///
/// Version history:
///   1.0 — 2026-12-22 (row L171)
@Suite("Provenance flow index — references to a printed page")
struct CitedPageFlowTests {

    private static let lot = "lot:64D199"
    private static let library = "txt:johnson library|national security file"

    private let authority = AuthorityLookup(collections: [
        AuthorityCollection(id: CitedPageFlowTests.lot, name: "Conference Files", lotFileNorm: "64D199"),
        AuthorityCollection(id: CitedPageFlowTests.library, name: "National Security File", repository: "Johnson Library"),
    ])

    /// Two volumes. In the first, Document 1, from a lot file, begins on page 5 and Document 2, from a library, on page 7.
    /// `first` stands in the text of the first volume's Document 1, and `second` in a footnote of the second volume's, which
    /// is from the lot file too.
    private func corpus(first: String, second: String) throws -> (folder: URL, files: [URL]) {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("flow-pages-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let lot = "<note type=\"source\">Source: Department of State, Conference Files: Lot 64 D 199, CF 1.</note>"
        let library = "<note type=\"source\">Source: Johnson Library, National Security File, Country File, Vietnam.</note>"
        func write(_ id: String, _ documents: String) throws -> URL {
            let url = folder.appendingPathComponent("\(id).xml")
            try Data("""
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><div type="compilation" xml:id="comp1">
            \(documents)
            </div></body></text></TEI>
            """.utf8).write(to: url)
            return url
        }
        return (folder, [
            try write("frus1964-68v01", """
                <div type="document" xml:id="d1" n="1"><pb n="5" xml:id="pg_5"/><head>1. Report</head>\(lot)<p>Text. \(first)</p></div>
                <div type="document" xml:id="d2" n="2"><pb n="7" xml:id="pg_7"/><head>2. Memorandum</head>\(library)<p>Text.</p></div>
                """),
            try write("frus1964-68v02", """
                <div type="document" xml:id="d1" n="1"><pb n="3" xml:id="pg_3"/><head>1. Letter</head>\(lot)\
                <p>Text.<note n="1" xml:id="d1fn1">\(second)</note></p></div>
                """),
        ])
    }

    /// The app's data files as far as an index of the fixture needs them: the page map of the first volume, or one that can't
    /// be read, beside four files that answer nothing.
    private func resources(in folder: URL, withPageMap: Bool) throws -> URL {
        let resources = folder.appendingPathComponent("resources-\(withPageMap)", isDirectory: true)
        try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        for name in IndexingResources.indexResourceNames {
            try Data("{}".utf8).write(to: resources.appendingPathComponent("\(name).json"))
        }
        if withPageMap {
            // Document 1 begins on page 5, and Document 2 on page 7.
            let map = try CitedPageMap(schemaVersion: 1, generated: "2026-12-22",
                                       indexVersion: IndexingPipeline.currentDateIndexVersion,
                                       volumes: ["frus1964-68v01"], documents: [["d1", "d2"]],
                                       pages: [[[5, 0, 0], [7, 0, 1]]], facts: [[]])
            try JSONEncoder().encode(map).write(to: resources.appendingPathComponent("cited-page-map.json"))
        }
        return resources
    }

    private func build(_ files: [URL], pages: CitedPagePlacements) throws -> FlowIndex {
        try ProvenanceFlowIndexRunner.build(files: files, authority: authority, pages: pages, generated: "2026-12-22")
    }

    private func flow(_ index: FlowIndex, _ from: String, _ to: String) -> Int {
        guard let source = index.collectionIds.firstIndex(of: from), let target = index.collectionIds.firstIndex(of: to)
        else { return 0 }
        return index.collectionFlows.first { $0.source == source && $0.target == target }?.count ?? 0
    }

    /// The references of the first volume's Document 1 to page 7 of its own volume, placed as given.
    private func placed(_ documents: String?...) -> CitedPagePlacements {
        CitedPagePlacements([
            .init(sourceVolume: "frus1964-68v01", sourceDocument: "d1", targetVolume: "frus1964-68v01", page: 7): documents,
        ])
    }

    @Test("A page counts as the document the app places it on, in its own volume and in another")
    func aPageCountsWhereTheAppPlacesIt() async throws {
        let (folder, files) = try corpus(
            first: ##"See <ref target="#pg_7">p. 7</ref>."##,
            second: ##"See <ref target="frus1964-68v01#pg_7">p. 7</ref> and <ref target="frus1964-68v01#pg_7">pp. 7 ff.</ref>"##)
        defer { try? FileManager.default.removeItem(at: folder) }
        let pages = try await CitedPagePlacements.load(
            from: .build(keptIn: nil, resources: try resources(in: folder, withPageMap: true)), files: files)
        let index = try build(files, pages: pages)

        #expect(flow(index, Self.lot, Self.library) == 2, """
            Page 7 is where Document 2, from the library, begins: the first volume's Document 1 and the second's each cite it \
            once, and “pp. 7 ff.” of another volume stays on the page, as the reader's graph leaves it.
            """)
        #expect(index.coverage.referencesInsideDocuments == 3)
        #expect(index.coverage.documentEdges == 2)
        #expect(index.coverage.pageEdges == 2)
        #expect(index.coverage.sameVolumeEdges == 1)
        #expect(index.coverage.volumesWithEdges == 2)
        #expect(index.coverage.collections.volumesBetweenUnits == 2, "each volume leads from the lot file to the library")
        #expect(index.coverage.classes.volumesBetweenUnits == 0, "neither has a central file")
        #expect(index.coverage.footnoteEdges == 1, """
            The first volume's reference is in the document's text. The index calls it a footnote, as it does any reference \
            that no note holds, so the share is read from the volume's own file.
            """)
    }

    @Test("Two references to one page are placed in the order of the text")
    func twoReferencesToOnePage() throws {
        let (folder, files) = try corpus(
            first: ##"See <ref target="#pg_7">p. 7</ref>.<note n="2" xml:id="d1fn2">See <ref target="#pg_7">p. 7</ref>.</note>"##,
            second: "Not printed.")
        defer { try? FileManager.default.removeItem(at: folder) }
        let inTheText = try build(files, pages: placed("d2", nil))
        #expect(inTheText.coverage.pageEdges == 1)
        #expect(inTheText.coverage.footnoteEdges == 0, "the first, in the text, is the one placed")
        let inTheNote = try build(files, pages: placed(nil, "d2"))
        #expect(inTheNote.coverage.pageEdges == 1)
        #expect(inTheNote.coverage.footnoteEdges == 1, "the second, in the footnote, is the one placed")
    }

    @Test("A page the app places on a section, and not on a document, isn't counted")
    func aPageOfASectionIsNoDocument() throws {
        let (folder, files) = try corpus(
            first: ##"See <ref target="#pg_7">p. 7</ref>, <ref target="#pg_7">p. 7</ref>."##, second: "Not printed.")
        defer { try? FileManager.default.removeItem(at: folder) }
        let index = try build(files, pages: placed("d2", "ch1"))
        #expect(index.coverage.referencesInsideDocuments == 2)
        #expect(index.coverage.documentEdges == 1)
    }

    // MARK: - Refusals

    @Test("An index of other files is refused, whichever side has the reference")
    func anIndexOfOtherFilesIsRefused() throws {
        let (folder, files) = try corpus(first: ##"See <ref target="#pg_7">p. 7</ref>."##, second: "Not printed.")
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(throws: ProvenanceFlowError.self, "the file has a reference the index doesn't") {
            _ = try build(files, pages: CitedPagePlacements([:]))
        }
        #expect(throws: ProvenanceFlowError.self, "the index has a reference the file doesn't") {
            _ = try build(files, pages: placed("d2", "d2"))
        }
        #expect(try build(files, pages: placed("d2")).coverage.pageEdges == 1)
    }

    @Test("An index built without the page map, or at another version, is refused")
    func anIndexThatPlacesTooLittleIsRefused() async throws {
        let (folder, files) = try corpus(
            first: "Text.", second: ##"See <ref target="frus1964-68v01#pg_7">p. 7</ref>."##)
        defer { try? FileManager.default.removeItem(at: folder) }
        let kept = folder.appendingPathComponent("index", isDirectory: true)
        await #expect(throws: ProvenanceFlowError.self, "the reference to another volume's page is left on the page") {
            _ = try await CitedPagePlacements.load(
                from: .build(keptIn: nil, resources: try resources(in: folder, withPageMap: false)), files: files)
        }

        _ = try await CitedPagePlacements.load(
            from: .build(keptIn: kept, resources: try resources(in: folder, withPageMap: true)), files: files)
        let database = kept.appendingPathComponent("frus.db")
        let reread = try await CitedPagePlacements.load(from: .existing(database), files: files)
        #expect(try build(files, pages: reread).coverage.pageEdges == 1, "the index it kept is read again by INDEX_DB")

        var handle: OpaquePointer?
        try #require(sqlite3_open(database.path, &handle) == SQLITE_OK)
        try #require(sqlite3_exec(handle, "UPDATE document_revisions SET index_version = index_version - 1", nil, nil, nil) == SQLITE_OK)
        sqlite3_close(handle)
        await #expect(throws: ProvenanceFlowError.self) {
            _ = try await CitedPagePlacements.load(from: .existing(database), files: files)
        }
        await #expect(throws: ProvenanceFlowError.self, "no file is there") {
            _ = try await CitedPagePlacements.load(from: .existing(folder.appendingPathComponent("none.db")), files: files)
        }
    }

    @Test("A run reads INDEX_DB, or builds an index with the app's data files")
    func whereTheIndexComesFrom() {
        #expect(ProvenanceFlowIndexRunner.indexSource(environment: ["INDEX_DB": "/a/frus.db", "INDEX_DIR": "/b"])
                == .existing(URL(fileURLWithPath: "/a/frus.db")))
        #expect(ProvenanceFlowIndexRunner.indexSource(environment: ["INDEX_DIR": "/b", "RESOURCES_DIR": "/c"])
                == .build(keptIn: URL(fileURLWithPath: "/b", isDirectory: true),
                          resources: URL(fileURLWithPath: "/c", isDirectory: true)))
        #expect(ProvenanceFlowIndexRunner.indexSource(environment: [:])
                == .build(keptIn: nil, resources: URL(fileURLWithPath: "FRUSExplorer/Resources", isDirectory: true)))
    }
}
