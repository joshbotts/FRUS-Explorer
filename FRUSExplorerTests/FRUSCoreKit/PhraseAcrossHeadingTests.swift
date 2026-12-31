// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// The system's SQLite on Apple platforms; on Linux the web edition supplies the same API as CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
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

// MARK: - PhraseAcrossHeadingTests

/// A phrase stops at the ends of a document's heading (#2321): in the rows, their count, the whole match, the facets and
/// Corpus Analytics alike, and in every kind of search.
///
/// The documents are the series' own, cut short, with the headings the fault was found in: `frus1916` d1256, to Minister
/// Long with *[Telegram]* after it; `frus1938v03` d262, whose source note ends in *Telegram*; and three whose heading has a
/// footnote inside it (`frus1951v06p2` d12, `frus1946v10` d606 and `frus1873p1v1` d2).
///
/// Version history:
///   1.0 — 2026-12-22 (row L170): initial implementation
///   1.1 — 2026-12-28 (row L184): a list asks first whether a note holds the words, which reads no document
@Suite("FRUSCoreKit — a phrase stops at the ends of a document's heading")
struct PhraseAcrossHeadingTests {

    static let volume = "frus1916"

    /// The volume's documents. `d1` and `d8` hold "long telegram" only across the heading's end; `d2` holds it there and
    /// in its text; `d3` in its heading.
    static let documents: [(id: String, xml: String)] = [
        ("d1", """
            <note rend="inline" type="source">File No. 817.812/237a</note>
            <head><hi rend="italic">The <gloss type="from">Secretary of State</gloss> to Minister <persName type="to">Long</persName></hi></head>
            <opener><seg rendition="#center">[Telegram]</seg></opener>
            <p>Press reports several occasions that Salvador has presented its case against Nicaragua.</p>
            """),
        ("d2", """
            <note rend="inline" type="source">File No. 817.812/238</note>
            <head>The Secretary of State to Minister Long</head>
            <opener><seg rendition="#center">[Telegram]</seg></opener>
            <p>Your two long telegrams of the 3d received.</p>
            """),
        ("d3", """
            <head>Long Telegram From the Chargé in the Soviet Union (Kennan)</head>
            <p>In view of recent events the following remarks will be of interest.</p>
            """),
        ("d4", """
            <note rend="inline" type="source">793.94/13816: Telegram</note>
            <head><hi rend="italic">The Ambassador in Japan</hi> (<persName type="from">Grew</persName>) <hi rend="italic">to the Secretary of State</hi></head>
            <opener><dateline><placeName>Tokyo</placeName>, <date when="1938-09-05">September 5, 1938—3 p.m.</date></dateline></opener>
            <p>577. Our January 13, 4 p.m. to Shanghai, Hankow safety zone.</p>
            """),
        ("d5", """
            <note rend="inline" type="source">896.00–R/2–2651: Telegram</note>
            <head><hi rend="italic">The Ambassador in the Philippines</hi> (<persName type="from">Cowen</persName>)<note n="1" xml:id="d5fn1">Ambassador Cowen had returned to Manila February 24.</note> <hi rend="italic">to the Secretary of State</hi></head>
            <opener><seg rendition="#left"><hi rend="smallcaps">secret</hi></seg><dateline><placeName>Manila</placeName>, <date when="1951-02-26">February 26, 1951—5 p.m.</date></dateline></opener>
            <p>2542. During first long breakfast meeting Quirino this morning fully discussed the program.</p>
            """),
        ("d6", """
            <note rend="inline" type="source">740.00119 PW/3–746: Telegram</note>
            <head><hi rend="italic">General <persName type="from">Marshall</persName></hi><note n="10" xml:id="d6fn10">General of the Army George C. Marshall, Special Representative of President Truman in China.</note> <hi rend="italic">to the Secretary of State</hi><note n="11" xml:id="d6fn11">Copy transmitted to the Secretary of State by the Office of the Chief of Staff.</note></head>
            <opener><dateline>[<placeName>Chungking</placeName>,] <date when="1946-03-07">7 March 1946</date>.</dateline></opener>
            <p>General Wedemeyer arrived yesterday.</p>
            """),
        ("d7", """
            <note rend="inline" type="source">S/S Files: Lot 53</note>
            <head>Memorandum</head>
            <p>Washington was informed at once.</p>
            """),
        ("d8", """
            <note rend="inline" type="source">File No. 817.812/240</note>
            <head>The Acting Secretary of State to Minister Long</head>
            <opener><seg rendition="#center">[Telegram]</seg></opener>
            <p>The Department favors containment of the dispute.</p>
            """),
        ("d9", """
            <head>Memorandum of Conversation</head>
            <p>Containment was discussed, and a cable prepared.</p>
            """),
        ("d10", """
            <head>No. 182½.<note n="1" xml:id="d10fn1">It was omitted by mistake in the manuscript transmitted to the printer.</note> PROTOCOL.</head>
            <p>Whereas it was provided by the first article of the treaty.</p>
            """),
    ]

    /// The volume as a file, with `extra` documents after its own.
    static func write(_ volume: String, documents: [(id: String, xml: String)], in volumes: URL) throws {
        let divisions = documents.enumerated().map { index, document in
            "<div type=\"document\" xml:id=\"\(document.id)\" n=\"\(index + 1)\">\(document.xml)</div>"
        }.joined(separator: "\n")
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
              <publicationStmt><date>1916</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">\(divisions)</div></body></text>
            </TEI>
            """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(volume).xml"))
    }

    /// An index of the volume, and what searches and charts it.
    struct Fixture {
        let dir: URL
        let volumes: URL
        let store: FTS5Store
        let pipeline: IndexingPipeline
        let service: SearchService
        let analytics: CorpusAnalyticsService

        func remove() { try? FileManager.default.removeItem(at: dir) }
    }

    static func makeFixture() async throws -> Fixture {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSPhraseAcrossHeading-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try write(volume, documents: documents, in: volumes)
        let database = dir.appendingPathComponent("index.db")
        let store = try FTS5Store(databaseURL: database)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(volume)
        return Fixture(dir: dir, volumes: volumes, store: store, pipeline: pipeline,
                       service: SearchService(fts5Store: store, pipeline: pipeline),
                       analytics: CorpusAnalyticsService(fts5Store: store, pipeline: pipeline))
    }

    /// The documents a search lists, in no order, once each route to them agrees: the rows, their count, the whole match's
    /// keys and the facets' own count.
    static func found(_ parameters: SearchParameters, by service: SearchService,
                      sourceLocation: SourceLocation = #_sourceLocation) async throws -> [String] {
        let rows = try await service.search(parameters: parameters, limit: 50).map(\.documentId).sorted()
        let keys = try await service.matchKeys(parameters: parameters).map { String($0.split(separator: "/")[1]) }.sorted()
        #expect(keys == rows, "the whole match", sourceLocation: sourceLocation)
        #expect(try await service.searchCount(parameters: parameters) == rows.count, "the count", sourceLocation: sourceLocation)
        #expect(try await service.resultSetFacets(parameters: parameters, request: FacetRequest(sections: [.volumes])).matchCount
                == rows.count, "the facets", sourceLocation: sourceLocation)
        return rows
    }

    // MARK: The rule, in each kind of search

    @Test("A phrase counts where it stands whole, before the heading, inside it or after it, and not where it runs across an end",
          arguments: [
            // Across the heading's end, and whole in a text or a heading: the index's stems, not the letters typed.
            ("\"long telegram\"", ["d2", "d3"]),
            ("\"long telegrams\"", ["d2", "d3"]),
            // Inside the heading, and inside the source note before it.
            ("\"minister long\"", ["d1", "d2", "d8"]),
            ("\"817.812/237a\"", ["d1"]),
            // From the source note into the heading.
            ("\"telegram the ambassador\"", []),
            ("\"telegram the ambassador in japan\"", []),
            // Across the end of a heading that has a footnote inside it.
            ("\"state secret\"", []),
            // Across the end of a heading from the footnote before its last word.
            ("\"the printer protocol whereas\"", []),
            ("\"to the printer\"", ["d10"]),
            // Through a heading of one word, from the note before it to the text after it.
            ("\"lot 53 memorandum washington\"", []),
            ("\"53 memorandum\"", []),
            ("\"memorandum washington\"", []),
            // A word the index divides is a phrase to it.
            ("long-telegram", ["d2", "d3"]),
            ("long-tele*", ["d2", "d3"]),
            // A phrase no document holds, and words no line ends in, which nothing needs asking for.
            ("\"telegram zanzibar\"", []),
            ("\"of the\"", ["d10", "d2", "d6", "d8"]),
          ])
    func aPhraseStandsWhole(query: String, documents: [String]) async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        #expect(try await Self.found(SearchParameters(keywords: query), by: fixture.service) == documents)
    }

    @Test("Every kind of search follows the rule: beside words, under OR, left out, in a group, and in Filters' own fields",
          arguments: [
            ("two phrases", SearchParameters(keywords: "\"minister long\" \"long telegram\""), ["d2"]),
            ("a phrase and a word", SearchParameters(keywords: "\"long telegram\" containment"), []),
            ("OR keeps what its other side finds", SearchParameters(keywords: "\"long telegram\" OR containment"), ["d2", "d3", "d8", "d9"]),
            ("two phrases under OR", SearchParameters(keywords: "\"long telegram\" OR \"state secret\""), ["d2", "d3"]),
            ("left out", SearchParameters(keywords: "containment -\"long telegram\""), ["d8", "d9"]),
            ("left out by NOT", SearchParameters(keywords: "minister NOT \"long telegram\""), ["d1", "d8"]),
            ("in a group", SearchParameters(keywords: "(\"long telegram\" OR \"state secret\") containment"), []),
            ("in a group left out", SearchParameters(keywords: "containment -(\"long telegram\" OR cable)"), ["d8"]),
            ("the exact phrase", SearchParameters(phrase: "long telegram"), ["d2", "d3"]),
            ("the excluded terms", SearchParameters(keywords: "containment", excludedTerms: ["long telegram"]), ["d8", "d9"]),
            ("a phrase inside NEAR", SearchParameters(keywords: "NEAR(\"long telegram\" salvador, 20)"), []),
          ])
    func everyKindOfSearch(kind: String, parameters: SearchParameters, documents: [String]) async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        #expect(try await Self.found(parameters, by: fixture.service) == documents, "\(kind)")
    }

    @Test("NEAR counts the words between, and goes on counting them across a heading's end")
    func nearStaysAsItIs() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        #expect(try await Self.found(SearchParameters(keywords: "NEAR(long telegram, 5)"), by: fixture.service)
                == ["d1", "d2", "d3", "d8"])
    }

    @Test("A heading that can't be placed in its text leaves the document as it was, and a phrase of its footnote is found")
    func aHeadingThatCannotBePlaced() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        // d6's second footnote repeats the heading's end, so the text doesn't show for certain where the heading ends.
        #expect(try await Self.found(SearchParameters(keywords: "\"state copy\""), by: fixture.service) == ["d6"])
        #expect(try await Self.found(SearchParameters(keywords: "\"secretary of state by the office\""), by: fixture.service) == ["d6"])
        // d5's footnote repeats nothing, and stands whole.
        #expect(try await Self.found(SearchParameters(keywords: "\"cowen had returned\""), by: fixture.service) == ["d5"])
    }

    // MARK: The reader's own words

    @Test("A document whose note holds the phrase is found, whatever its own text holds, and leaving the phrase out keeps to the text")
    func aNoteIsFound() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        try await fixture.pipeline.updateNoteText(volumeId: Self.volume, documentId: "d1", bodyText: "Compare the long telegram")
        try await fixture.pipeline.updateSummaryText(volumeId: Self.volume, documentId: "d9", responseText: "A long telegram is planned")
        let service = fixture.service
        #expect(try await Self.found(SearchParameters(keywords: "\"long telegram\""), by: service) == ["d1", "d2", "d3", "d9"])
        #expect(try await Self.found(SearchParameters(keywords: "\"long telegram\"", includeSummaries: false, includeNotes: false),
                                     by: service) == ["d2", "d3"])
        #expect(try await Self.found(SearchParameters(keywords: "\"long telegram\"", includeDocumentText: false), by: service)
                == ["d1", "d9"])
        // Each half of a search leaves the phrase out of its own texts, as it did: d1's own text holds no such phrase.
        #expect(try await Self.found(SearchParameters(keywords: "salvador -\"long telegram\""), by: service) == ["d1"])
    }

    /// Until the phrase stopped at the heading, d1's text was taken for the reason it was found, so its row gave the text and
    /// not the note (row L172's `textsFoundAlone`).
    @Test("A row that only the note brought shows the note, though the heading and the text have the phrase's words side by side")
    func aRowShowsTheNoteThatFoundIt() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        for document in ["d1", "d2", "d9"] {
            try await fixture.pipeline.updateNoteText(volumeId: Self.volume, documentId: document,
                                                      bodyText: "Compare the long telegram of 1946.")
        }
        func snippets(_ query: String) async throws -> [String: Bool] {
            let rows = try await fixture.service.search(parameters: SearchParameters(keywords: query))
            return Dictionary(uniqueKeysWithValues: rows.map { ($0.documentId, $0.snippet.contains("of 1946")) })
        }
        #expect(try await snippets("\"long telegram\"") == ["d1": true, "d2": false, "d3": false, "d9": true],
                "d2's own text holds the phrase, and d1's only across its heading")
        // Asked by a word its text does hold, d1 is found by its text.
        #expect(try await snippets("telegram")["d1"] == false)
    }

    // MARK: Order

    @Test("A document that leaving a phrase out brings back is scored by the rest of the search, and stands in the same place each time")
    func whereAGainedDocumentStands() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        func rows(_ query: String) async throws -> [String] {
            try await fixture.service.search(parameters: SearchParameters(keywords: query, includeSummaries: false, includeNotes: false),
                                             limit: 50)
                .map { "\($0.documentId) \(String(format: "%.9f", $0.bm25Score))" }
        }
        let without = try await rows("containment -\"long telegram\"")
        #expect(without.count == 2)
        #expect(try await rows("containment") == without, "d8 has the score and the place it has with nothing left out")
        for _ in 0..<5 { #expect(try await rows("containment -\"long telegram\"") == without) }
        // Under OR the phrase adds nothing to a document that doesn't hold it whole.
        let either = try await rows("\"long telegram\" OR containment")
        #expect(either.contains { without.contains($0) && $0.hasPrefix("d8 ") }, "\(either) and \(without)")
    }

    // MARK: Corpus Analytics

    @Test("Corpus Analytics counts the documents Search finds in the texts", arguments: [
        "\"long telegram\"", "\"state secret\"", "\"minister long\"", "\"long telegram\" OR containment",
        "containment -\"long telegram\"", "telegram", "long-telegram",
    ])
    func analyticsAgrees(query: String) async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        let found = try await fixture.service.searchCount(
            parameters: SearchParameters(keywords: query, includeSummaries: false, includeNotes: false))
        let byVolume = try await fixture.analytics.termFrequencyByVolume(term: query).reduce(0) { $0 + $1.count }
        let bySubseries = try await fixture.analytics.termFrequencyBySubseries(term: query).reduce(0) { $0 + $1.count }
        let byYear = try await fixture.analytics.termFrequencyByYear(term: query).reduce(0) { $0 + $1.count }
        #expect(byVolume == found && bySubseries == found && byYear == found, "\(byVolume), \(bySubseries), \(byYear) of \(found)")
        #expect(try await fixture.analytics.termFrequencyByVolume(term: query, scope: .volumes(["frus1861"])).isEmpty)
    }

    // MARK: The statements

    /// The statements `body` has the pipeline prepare.
    static func statements(of fixture: Fixture, _ body: () async throws -> Void) async throws -> [String] {
        let trace = StatementTraceForTesting()
        await fixture.pipeline.setStatementTraceForTesting(trace)
        try await body()
        await fixture.pipeline.setStatementTraceForTesting(nil)
        return trace.statements
    }

    @Test("A search with no phrase, or whose phrase crosses no heading, runs the statements it ran, and one that crosses is asked for once")
    func theStatements() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        func ran(_ query: String) async throws -> [String] {
            let parameters = SearchParameters(keywords: query)
            return try await Self.statements(of: fixture) {
                _ = try await fixture.service.searchCount(parameters: parameters)
                _ = try await fixture.service.matchKeys(parameters: parameters)
                let match = try await fixture.service.matchExpressions(for: parameters)
                _ = try await fixture.pipeline.searchDocuments(corpusMatch: match.corpus, userContentMatch: match.userContent,
                                                               filters: SearchSQLFilters(), limit: 20, offset: 0)
            }
        }
        /// The statements that ask for a phrase across a heading, and the rest with `query`'s own words out of them.
        func sorted(_ statements: [String], _ words: String) -> (asked: [String], rest: [String]) {
            (statements.filter { $0.contains(PhraseAcrossHeading.functionName) },
             statements.filter { !$0.contains(PhraseAcrossHeading.functionName) && !$0.contains("data_version") }
                .map { $0.replacingOccurrences(of: words, with: "…") })
        }
        let word = sorted(try await ran("telegram"), "\"telegram\"")
        let whole = sorted(try await ran("\"minister long\""), "\"minister long\"")
        let across = sorted(try await ran("\"long telegram\""), "\"long telegram\"")
        #expect(word.asked.isEmpty)
        #expect(whole.asked.count == 1 && whole.rest == word.rest, "a phrase that stands whole is searched as a word is")
        #expect(across.asked.count == 1, "the count, the keys and the rows share one answer")
        #expect(across.rest != word.rest && across.rest.count == word.rest.count)
        // All but one read the documents. That one asks whether a note or a summary holds the words (row L184).
        let overDocuments = across.rest.filter { $0.contains("frus_documents") }
        #expect(overDocuments.count == across.rest.count - 1)
        #expect(overDocuments.allSatisfy { $0.contains("rowid NOT IN (SELECT value FROM json_each(") }, "\(overDocuments)")
        #expect(try await ran("\"of the\"").allSatisfy { !$0.contains(PhraseAcrossHeading.functionName) })
    }

    @Test("What was found across the headings is looked for again when the index changes")
    func theIndexChanges() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        let search = SearchParameters(keywords: "\"long telegram\"")
        #expect(try await Self.found(search, by: fixture.service) == ["d2", "d3"])
        try Self.write("frus1917", documents: [
            ("d21", "<head>The Secretary of State to Minister Long</head><opener><seg>[Telegram]</seg></opener><p>Proceed.</p>"),
            ("d22", "<head>Minister Long to the Secretary of State</head><p>A long telegram follows.</p>"),
        ], in: fixture.volumes)
        try await fixture.pipeline.indexVolume("frus1917")
        #expect(try await Self.found(search, by: fixture.service) == ["d2", "d22", "d3"])
        try await fixture.pipeline.removeVolume(Self.volume)
        #expect(try await Self.found(search, by: fixture.service) == ["d22"])
    }

    @Test("A cancelled search for a phrase stops, and gives no answer")
    func aCancelledSearch() async throws {
        let fixture = try await Self.makeFixture()
        defer { fixture.remove() }
        let service = fixture.service
        let search = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await service.searchCount(parameters: SearchParameters(keywords: "\"long telegram\""))
        }
        await #expect(throws: CancellationError.self) { try await search.value }
    }

    // MARK: The attached store

    @Test("With the reader's words in a store of their own, the texts follow the rule and the notes are found as they were")
    func theAttachedStore() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSPhraseAttached-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Self.write(SearchUserSourceTests.volume, documents: Self.documents, in: volumes)
        let built = dir.appendingPathComponent("built.db")
        do {
            let store = try FTS5Store(databaseURL: built)
            let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: built, volumesDirectory: volumes,
                                                resources: .none, defaults: InMemoryIndexingStampStore())
            try await pipeline.indexVolume(SearchUserSourceTests.volume)
        }
        let served = dir.appendingPathComponent("served/frus.db")
        try SearchUserSourceTests.exportCopy(of: built, to: served)
        let storeURL = dir.appendingPathComponent("app.db")
        let writer = try SearchUserSourceTests.makeStore(at: storeURL)
        defer { sqlite3_close(writer) }
        try SearchUserSourceTests.exec(writer, "DELETE FROM user_search")
        for (document, note) in [("d1", "Compare the long telegram"), ("d4", "Nothing")] {
            try SearchUserSourceTests.exec(
                writer, "INSERT INTO user_search (user_id, document_id, volume_id, summary_text, note_text) VALUES (?, ?, ?, NULL, ?)",
                [SearchUserSourceTests.reader, document, SearchUserSourceTests.volume, note])
        }
        let fts5 = try FTS5Store(readingDatabaseAt: served)
        let pipeline = try IndexingPipeline(readingIndexAt: served, fts5Store: fts5, resources: .none,
                                            volumesDirectory: volumes, userStore: storeURL)
        let service = SearchService(fts5Store: fts5, pipeline: pipeline,
                                    userSource: .attachedStore(userId: SearchUserSourceTests.reader))
        #expect(try await Self.found(SearchParameters(keywords: "\"long telegram\""), by: service) == ["d1", "d2", "d3"])
        #expect(try await Self.found(SearchParameters(keywords: "\"long telegram\"", includeSummaries: false, includeNotes: false),
                                     by: service) == ["d2", "d3"])
        #expect(try await Self.found(SearchParameters(keywords: "containment -\"long telegram\""), by: service) == ["d8", "d9"])
    }

    // MARK: Placing the heading

    /// Where a heading is placed in a text, as the text it covers.
    static func placed(_ heading: String, in text: String, after note: String = "", before dateline: String = "") -> String? {
        let bytes = Array(text.utf8)
        return bytes.withUnsafeBufferPointer { text in
            Array(note.utf8).withUnsafeBufferPointer { note in
                Array(dateline.utf8).withUnsafeBufferPointer { dateline in
                    PhraseAcrossHeading.range(of: heading, in: text, after: note, before: dateline)
                }
            }
        }.map { String(decoding: bytes[$0], as: UTF8.self) }
    }

    @Test("A heading is placed after the source note, around a footnote set in it, and nowhere the text doesn't show it")
    func placingAHeading() {
        // Where the text opens with it, and after the note the text opens with, though the note has the same words.
        #expect(Self.placed("Editorial Note", in: "Editorial Note On March 3") == "Editorial Note")
        #expect(Self.placed("Telegram", in: "793.94/1: Telegram Telegram Tokyo, May 1", after: "793.94/1: Telegram") == "Telegram")
        // Around a footnote. Its last mark can stand after one, and is no part of its words.
        #expect(Self.placed("The Ambassador (Cowen) to the Secretary of State",
                            in: "896: Telegram The Ambassador (Cowen) Cowen had returned. to the Secretary of State secret Manila, May 1",
                            after: "896: Telegram", before: "Manila, May 1")
                == "The Ambassador (Cowen) Cowen had returned. to the Secretary of State")
        #expect(Self.placed("Order in Council of August 20.", in: "Order in Council of August 20 Ante, p. 219. Text")
                == "Order in Council of August 20")
        // Where a footnote repeats the rest of it, before the dateline or, with none, soon after.
        #expect(Self.placed("General Marshall to the Secretary of State",
                            in: "General Marshall General of the Army. to the Secretary of State Copy sent to the Secretary of State by him. Chungking",
                            before: "Chungking") == nil)
        #expect(Self.placed("General Marshall to the Secretary of State",
                            in: "General Marshall General of the Army. to the Secretary of State Chungking Sent to the Secretary of State.",
                            before: "Chungking") == "General Marshall General of the Army. to the Secretary of State")
        // Far into a text the same words are more likely a sentence's.
        #expect(Self.placed("Editorial Note", in: String(repeating: "word ", count: 300) + "Editorial Note On March 3") == nil)
        #expect(Self.placed("Editorial Note", in: "Something else") == nil)
        #expect(Self.placed("", in: "Something else") == nil)
        #expect(Self.placed("[—]", in: "Something else") == nil)
        #expect(Self.placed("Le Chargé d’Affaires", in: "Le Chargé d’Affaires à Paris") == "Le Chargé d’Affaires")
    }

    // MARK: What is asked of the index

    @Test("Only the words a heading could end or open with are asked of it, and nothing is asked for a phrase that can't cross")
    func whatIsAsked() throws {
        func asked(_ query: String) throws -> String? {
            let expression = try #require(FTS5InlineQueryParser.parse(query))
            let phrase = try #require(FTS5MatchExpression.phrases(in: expression).first)
            return PhraseAcrossHeading.expression(finding: phrase)
        }
        #expect(try asked("\"long telegram\"") == #"{header} : ("long" OR ^ "telegram") AND "long telegram""#)
        // No heading opens with "of", and no line ends in it: "state" needn't open one here.
        #expect(try asked("\"secretary of state\"") == #"{header} : ("secretary") AND "secretary of state""#)
        // No heading ends in "the".
        #expect(try asked("\"the united states\"") == #"{header} : ("united" OR ^ "states") AND "the united states""#)
        #expect(try asked("\"telegram the secretary\"") == #"{header} : ("telegram" OR ^ "the") AND "telegram the secretary""#)
        #expect(try asked("\"national security council\"")
                == #"{header} : ("national" OR "security" OR ^ "security" OR ^ "council") AND "national security council""#)
        #expect(try asked("long-tele*") == #"{header} : ("long" OR ^ "tele"*) AND "long-tele"*"#)
        #expect(try asked("\"of the\"") == nil)
        #expect(try asked("\"to the president\"") == nil)
    }
}
