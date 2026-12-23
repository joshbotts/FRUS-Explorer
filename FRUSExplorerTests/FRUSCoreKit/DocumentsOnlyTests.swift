// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - DocumentsOnlyTests

/// *Documents only* leaves out editorial notes and the front matter that a volume's editors wrote, and keeps the historical
/// texts printed there (the owner's answer 822): in the rows, the count, the facets and what a Meaning search keeps.
///
/// The volume has a President's message to Congress, a *Note on U.S. Covert Actions*, a preface, a note of the editors' that
/// is front matter and an editorial note both, a document, and an editorial note of the kind printed among documents. All
/// say "covert" or "peace", as the series' own do.
///
/// Version history:
///   1.0 — 2026-12-22 (row L170): initial implementation
@Suite("FRUSCoreKit — Documents only, and the front matter it leaves out")
struct DocumentsOnlyTests {

    static let volume = "frus1905"

    static let front = """
        <div subtype="historical-document" type="section" xml:id="message-of-the-president"><head>Message of the President</head>
          <p>To the Senate and House of Representatives:</p>
          <p>The people of this country continue to enjoy great prosperity, and no covert purpose. We are at peace.</p></div>
        <div subtype="note-on-covert-actions" type="section" xml:id="actionsstatement"><head>Note on U.S. Covert Actions</head>
          <p>The editors have sought to present essential facts about covert actions, in peace and in war.</p></div>
        <div subtype="preface" type="section" xml:id="preface"><head>Preface</head>
          <p>The editors omitted no covert action of which they knew.</p></div>
        <div subtype="editorial-note" type="section" xml:id="note"><head>Note</head>
          <p>The covert funds are described elsewhere.</p></div>
        """

    static let body = """
        <div type="document" xml:id="d1" n="1"><head>Mr. Hay to Mr. Choate</head><p>A covert approach was made, and peace kept.</p></div>
        <div type="document" subtype="editorial-note" xml:id="d2" n="2"><head>Editorial Note</head><p>A covert offer is not printed.</p></div>
        """

    static func makeFixture() async throws -> PhraseAcrossHeadingTests.Fixture {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSDocumentsOnly-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
              <publicationStmt><date>1906</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><front>\(front)</front><body><div type="compilation" xml:id="comp1">\(body)</div></body></text>
            </TEI>
            """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(volume).xml"))
        let database = dir.appendingPathComponent("index.db")
        let store = try FTS5Store(databaseURL: database)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(volume)
        return PhraseAcrossHeadingTests.Fixture(
            dir: dir, volumes: volumes, store: store, pipeline: pipeline,
            service: SearchService(fts5Store: store, pipeline: pipeline),
            analytics: CorpusAnalyticsService(fts5Store: store, pipeline: pipeline))
    }

    private static let message = "message-of-the-president"

    @Test("The President's message is found with Documents only on, and the Note on U.S. Covert Actions isn't",
          arguments: [
            (DocumentTypeFilter.all, true, ["actionsstatement", "d1", "d2", message, "note", "preface"]),
            (.documentsOnly, true, ["d1", message]),
            (.editorialNotesOnly, true, ["d2", "note"]),
            // Front matter excluded takes the message out as well, whatever the type.
            (.all, false, ["d1", "d2"]),
            (.documentsOnly, false, ["d1"]),
            (.editorialNotesOnly, false, ["d2"]),
          ])
    func whatEachChoiceFinds(type: DocumentTypeFilter, includesFrontMatter: Bool, documents: [String]) async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        let search = SearchParameters(keywords: "covert", documentTypeFilter: type, includeFrontMatter: includesFrontMatter)
        #expect(try await PhraseAcrossHeadingTests.found(search, by: fixture.service) == documents)
        // What a Meaning search keeps of its list: the same documents, by the same rule.
        let kept = try await fixture.service.filterKeySet(parameters: search)
        let everything = ["actionsstatement", "comp1", "d1", "d2", Self.message, "note", "preface"]
        #expect((kept.map { keys in everything.filter { keys.contains("\(Self.volume)/\($0)") } } ?? everything)
            .filter { $0 != "comp1" } == documents)
    }

    // MARK: The facet

    /// The Document type facet over a search: each row's key and count, and the matches in neither.
    private static func types(_ search: SearchParameters, of fixture: PhraseAcrossHeadingTests.Fixture) async throws
        -> (rows: [String: Int], inNoRow: Int, matches: Int) {
        let facets = try await fixture.service.resultSetFacets(parameters: search, request: .one(.documentType))
        return (Dictionary(uniqueKeysWithValues: facets.documentTypes.map { ($0.key, $0.count) }),
                facets.editorsFrontMatterCount, facets.matchCount)
    }

    @Test("Each row of Document type counts what choosing it finds, and the editors' own front matter is counted beside them")
    func aRowCountsWhatItFinds() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        let search = SearchParameters(keywords: "covert")
        let all = try await Self.types(search, of: fixture)
        #expect(all.rows == ["0": 2, "1": 2] && all.inNoRow == 2 && all.matches == 6)
        for (key, count) in all.rows {
            let narrowing = try #require(FacetNarrowing.forBucket(FacetBucket(key: key, label: "", count: count), in: .documentType))
            var chosen = search
            narrowing.apply(to: &chosen, resources: .none)
            #expect(try await fixture.service.searchCount(parameters: chosen) == count, "\(narrowing)")
            // With a type chosen, or front matter excluded, there is nothing in neither row.
            #expect(try await Self.types(chosen, of: fixture).inNoRow == 0)
        }
        #expect(try await Self.types(SearchParameters(keywords: "covert", includeFrontMatter: false), of: fixture).inNoRow == 0)
        // A section the reader hasn't opened counts nothing.
        let years = try await fixture.service.resultSetFacets(parameters: search, request: .one(.years))
        #expect(years.documentTypes.isEmpty && years.editorsFrontMatterCount == 0)
    }

    @Test("The line under the rows says how many matches are in neither, and what choosing Documents does to them")
    func theLineUnderTheRows() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        let english = Locale(identifier: "en_US")
        func line(_ query: String) async throws -> String? {
            FacetPanelCopy.editorsFrontMatter(
                try await fixture.service.resultSetFacets(parameters: SearchParameters(keywords: query), request: .one(.documentType)),
                locale: english)
        }
        #expect(try await line("covert") == "Another 2 matches are front matter that the volumes’ editors wrote, such as prefaces. Choosing Documents leaves them out.")
        #expect(try await line("peace") == "Another match is front matter that a volume’s editors wrote, such as a preface. Choosing Documents leaves it out.")
        #expect(try await line("offer OR knew") == "Another match is front matter that a volume’s editors wrote, such as a preface.")
        #expect(try await line("offer OR knew OR essential") == "Another 2 matches are front matter that the volumes’ editors wrote, such as prefaces.")
        #expect(try await line("editors") == "All 2 matches are front matter that the volumes’ editors wrote, such as prefaces.")
        #expect(try await line("knew") == "The one match is front matter that a volume’s editors wrote, such as a preface.")
        #expect(try await line("prosperity") == nil, "every match is in a row")
    }

    // MARK: The record

    /// The phrase a search's record has for its document type, from the signature it is recorded by.
    private static func phrase(_ signature: String) throws -> String? {
        try #require(SearchScopeSignature.describe(signature, resources: .none, locale: Locale(identifier: "en_US")))
            .first { $0.hasPrefix("documents only") || $0.hasPrefix("editorial notes only") }
    }

    @Test("The search log says what a Documents only search left out, by the version that ran it")
    func theLogSaysWhatWasLeftOut() throws {
        func signature(_ type: DocumentTypeFilter, frontMatter: Bool = true) -> String {
            SearchScopeSignature.signature(for: SearchParameters(keywords: "declassification", documentTypeFilter: type,
                                                                 includeFrontMatter: frontMatter))
        }
        let now = signature(.documentsOnly)
        #expect(now.contains(";front=1;edfront=0;"))
        #expect(try Self.phrase(now)
                == "documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote")
        // A row 1.0 or 1.1 recorded has no such part: that search left out editorial notes alone.
        #expect(try Self.phrase(now.replacingOccurrences(of: ";edfront=0", with: ""))
                == "documents only, leaving out editorial notes")
        // With front matter excluded it was all left out, in every version, and the signature is what it was.
        #expect(!signature(.documentsOnly, frontMatter: false).contains("edfront"))
        #expect(try Self.phrase(signature(.documentsOnly, frontMatter: false))
                == "documents only, leaving out editorial notes and all front matter")
        // No other search's signature has the part.
        for type in [DocumentTypeFilter.all, .editorialNotesOnly] { #expect(!signature(type).contains("edfront")) }
        #expect(try Self.phrase(signature(.editorialNotesOnly)) == "editorial notes only")
        #expect(try Self.phrase(signature(.all)) == nil)
    }
}
