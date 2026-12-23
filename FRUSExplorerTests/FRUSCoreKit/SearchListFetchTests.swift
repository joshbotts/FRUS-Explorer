// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - SearchRowsTests (row L178, the owner's answer 862)

/// A long list is made of rows without the lines under them, and a page's lines are cut when it's shown. This holds the two
/// halves to the search they replace: the same rows in the same order, and the same lines, letter for letter.
///
/// ## The fixture
/// Sixty documents of one volume. Twenty are the same telegram, so that a page can end between rows of one score. The rest
/// hold each shape a row's lines take: a match deep in a long text, one in a hyphenated word, one in the heading alone, one the
/// reader's note or the document's summary alone holds, and a text that no word of the search is in.
///
/// Version history:
///   1.0 — 2026-12-23 (row L178): initial implementation
@Suite("FRUSCoreKit — a list's rows without their lines, and a page's lines (row L178)")
struct SearchRowsTests {

    static let volume = "frus1948v01"

    /// Runs `body` over an index of the volume, with a note on every seventh document and a summary of every ninth.
    static func withService(_ body: (SearchService, IndexingPipeline) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchRows-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let filler = String(repeating: "The committee went on with its papers. ", count: 60)
        let documents = (1...60).map { n in
            let head: String, text: String
            switch n {
            case 1...20: (head, text) = ("Telegram", "The blockade of Berlin went on.")
            case 21...30: (head, text) = ("Memorandum", "\(filler)The corridor to Berlin was open in month \(n). \(filler)")
            case 31...38: (head, text) = ("Memorandum", "A Sino-Soviet treaty was signed, and the harvest was poor.")
            case 39...45: (head, text) = ("Treaty of Friendship", "The envoys dined at eight.")
            default: (head, text) = ("Note", "The harvest of the year was good, <persName corresp=\"#p1\">Acheson</persName> wrote.")
            }
            return "<div type=\"document\" xml:id=\"d\(n)\" n=\"\(n)\"><head>\(n). \(head)</head><p>\(text)</p></div>"
        }.joined(separator: "\n")
        try Data("""
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
              <publicationStmt><date>1970</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">\(documents)</div></body></text>
            </TEI>
            """.utf8).write(to: volumes.appendingPathComponent("\(volume).xml"))
        let database = dir.appendingPathComponent("index.db")
        let store = try FTS5Store(databaseURL: database)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(volume)
        for n in stride(from: 7, through: 60, by: 7) {
            try await pipeline.updateNoteText(volumeId: volume, documentId: "d\(n)", bodyText: "Compare the corridor of 1939.")
        }
        for n in stride(from: 9, through: 60, by: 9) {
            try await pipeline.updateSummaryText(volumeId: volume, documentId: "d\(n)", responseText: "On a corridor by rail.")
        }
        try await pipeline.updateUserTagIds(volumeId: volume, documentId: "d3", userTagIds: SearchStatementTextTests.tagA)
        try await body(SearchService(fts5Store: store, pipeline: pipeline), pipeline)
    }

    /// Searches of each kind the app runs: words, a phrase, an exact word, a prefix, one word or another, a word left out, each
    /// half of the user's alone, and words beside each sort of filter.
    static let worded: [SearchParameters] = {
        func search(_ keywords: String, _ edit: (inout SearchParameters) -> Void = { _ in }) -> SearchParameters {
            var parameters = SearchParameters(keywords: keywords)
            edit(&parameters)
            return parameters
        }
        return [
            search("berlin"), search("berlin blockade"), search("\"blockade of berlin\""), search("=Soviet"), search("soviet"),
            search("treat*"), search("treaty"), search("corridor OR harvest"), search("harvest -treaty"), search("corridor"),
            search("corridor") { $0.includeDocumentText = false; $0.includeSummaries = false },
            search("corridor") { $0.includeDocumentText = false; $0.includeNotes = false },
            search("berlin") { $0.userTagIds = [SearchStatementTextTests.tagA] },
            search("berlin") { $0.documentIds = (1...12).map { "\(volume)/d\($0)" } },
            search("berlin") { $0.volumeIds = [volume]; $0.documentTypeFilter = .documentsOnly },
            search("zanzibar"),
        ]
    }()

    /// Every field of a result but its lines, by name.
    private static func fields(_ result: SearchResult) -> [String] {
        Mirror(reflecting: result).children.compactMap { child in
            child.label == "snippet" || child.label == "awaitsSnippet" ? nil : "\(child.label ?? "?")=\(child.value)"
        }
    }

    @Test("The rows are the search's, in its order, and say that their lines are still to come")
    func theSameRows() async throws {
        try await Self.withService { service, _ in
            for parameters in Self.worded {
                let whole = try await service.search(parameters: parameters, limit: 100)
                let rows = try await service.searchRows(parameters: parameters, limit: 100)
                #expect(rows.map(Self.fields) == whole.map(Self.fields), "\(parameters.keywords ?? "")")
                #expect(rows.allSatisfy { $0.awaitsSnippet && $0.snippet.isEmpty })
                #expect(whole.allSatisfy { !$0.awaitsSnippet && !$0.snippet.isEmpty })
                // A window further down is the same window.
                #expect(try await service.searchRows(parameters: parameters, limit: 7, offset: 5).map(\.id)
                        == whole.dropFirst(5).prefix(7).map(\.id))
            }
        }
    }

    @Test("A search with no words has no lines to wait for")
    func aBrowseWaitsForNothing() async throws {
        try await Self.withService { service, _ in
            let person = SearchParameters(personRef: "p1")
            let whole = try await service.search(parameters: person, limit: 100)
            let rows = try await service.searchRows(parameters: person, limit: 100)
            #expect(!rows.isEmpty && rows.allSatisfy { !$0.awaitsSnippet })
            #expect(rows.map(\.snippet) == whole.map(\.snippet))
            #expect(rows.map(Self.fields) == whole.map(Self.fields))
        }
    }

    @Test("A page's lines are the lines the search cuts, for every page")
    func theSameLines() async throws {
        try await Self.withService { service, _ in
            var kinds: Set<String> = []
            for parameters in Self.worded {
                let whole = try await service.search(parameters: parameters, limit: 100)
                let rows = try await service.searchRows(parameters: parameters, limit: 100)
                // Seven to a page, so that no page's edge falls where the fixture's kinds of document change.
                for start in stride(from: 0, to: rows.count, by: 7) {
                    let page = Array(rows[start..<min(start + 7, rows.count)])
                    let lines = try await service.snippets(for: page, parameters: parameters)
                    #expect(lines.count == page.count)
                    for (row, cut) in zip(page, whole[start...]) {
                        #expect(row.id == cut.id && lines[row.id] == cut.snippet, "\(parameters.keywords ?? ""): \(row.id)")
                        let filled = row.replacingSnippet(lines[row.id] ?? "")
                        #expect(!filled.awaitsSnippet && filled.snippet == cut.snippet && Self.fields(filled) == Self.fields(cut))
                    }
                }
                for snippet in whole.map(\.snippet) {
                    if snippet.hasPrefix("In your note: ") { kinds.insert("note") }
                    else if snippet.hasPrefix("In its summary: ") { kinds.insert("summary") }
                    else if snippet.hasPrefix("… ") { kinds.insert("deep in the text") }
                    else if snippet.contains("<b>") { kinds.insert("at its start") }
                    else { kinds.insert("unmarked") }
                }
            }
            #expect(kinds == ["note", "summary", "deep in the text", "at its start", "unmarked"], "the fixture holds each kind")
            #expect(try await service.snippets(for: [], parameters: Self.worded[0]).isEmpty)
        }
    }

    @Test("A first page is the first rows of the whole list, though the rows after it score the same")
    func theFirstPageIsTheListsOwn() async throws {
        try await Self.withService { service, _ in
            let berlin = Self.worded[0]
            let whole = try await service.searchRows(parameters: berlin, limit: 100)
            #expect(Set(whole.prefix(20).map(\.bm25Score)).count == 1, "twenty rows of one score")
            for size in [1, 5, 10, 19, 25] {
                #expect(try await service.search(parameters: berlin, limit: size).map(\.id) == whole.prefix(size).map(\.id))
            }
        }
    }

    @Test("The rows are read by the search's own statement, with the documents' text left out of it")
    func theStatementReadsNoText() async throws {
        try await Self.withService { service, pipeline in
            var changed = 0
            for parameters in SearchStatementTextTests.searches + Self.worded {
                guard let expressions = try? await service.matchExpressions(for: parameters) else { continue }
                let filters = await service.filtersForTesting(parameters)
                // Asked once before either is traced: the pipeline remembers which documents hold a phrase only across their
                // heading's end (row L170), so the first search for one runs a statement that the next does not.
                _ = try await pipeline.searchDocuments(corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
                                                       filters: filters, limit: 20, offset: 0)
                var statements: [[String]] = []
                for omittingText in [false, true] {
                    let trace = StatementTraceForTesting()
                    await pipeline.setStatementTraceForTesting(trace)
                    _ = try await pipeline.searchDocuments(
                        corpusMatch: expressions.corpus, userContentMatch: expressions.userContent, filters: filters,
                        limit: 20, offset: 0, omittingText: omittingText)
                    await pipeline.setStatementTraceForTesting(nil)
                    statements.append(trace.statements)
                }
                let withoutText = statements[0].map {
                    $0.replacingOccurrences(of: "dc.source_note, dc.body_text,", with: "dc.source_note, '' AS body_text,")
                }
                #expect(!statements[1].isEmpty || filters.documentIds == [] || statements[0].isEmpty)
                #expect(statements[1] == withoutText)
                if statements[1] != statements[0] { changed += 1 }
            }
            #expect(changed > 20, "a search with words reads its rows' text unless it's told not to")
        }
    }

    @Test("A cancelled task gets no rows and no lines")
    func stopsWhenCancelled() async throws {
        try await Self.withService { service, _ in
            let berlin = Self.worded[0]
            let rows = try await service.searchRows(parameters: berlin, limit: 25)
            await #expect(throws: CancellationError.self) {
                try await Task {
                    withUnsafeCurrentTask { $0?.cancel() }
                    return try await service.searchRows(parameters: berlin, limit: 25)
                }.value
            }
            await #expect(throws: CancellationError.self) {
                try await Task {
                    withUnsafeCurrentTask { $0?.cancel() }
                    return try await service.snippets(for: rows, parameters: berlin)
                }.value
            }
        }
    }
}

// MARK: - SearchListFetchTests (row L178)

/// A long list's first page is shown while the rest is read, once at most, and never after the list is whole; and the lines
/// kept for the pages a reader has come to belong to one list.
///
/// ## How the rest is held
/// The pipeline's statement hook runs as each statement is prepared. A test counts them, and holds the third one, the whole
/// list's, after the page's and the count's, until the first page has been shown or five seconds have gone.
///
/// Version history:
///   1.0 — 2026-12-23 (row L178): initial implementation
@Suite("FRUSCoreKit — a long list's first page, and its lines (row L178)")
struct SearchListFetchTests {

    /// What a test saw: the pages shown, on the main actor, and the statements prepared, on the pipeline's.
    private final class Seen: @unchecked Sendable {
        private let lock = NSLock()
        private var pagesShown: [SearchFirstPage] = []
        private var statementsPrepared = 0

        var pages: [SearchFirstPage] { lock.withLock { pagesShown } }
        var statements: Int { lock.withLock { statementsPrepared } }
        func show(_ page: SearchFirstPage) { lock.withLock { pagesShown.append(page) } }

        /// Counts a statement prepared, and holds the third until a page has been shown.
        func prepared(holdingTheRest: Bool) {
            let number = lock.withLock { statementsPrepared += 1; return statementsPrepared }
            guard holdingTheRest, number == 3 else { return }
            let deadline = Date().addingTimeInterval(5)
            while pages.isEmpty, Date() < deadline { usleep(1_000) }
        }
    }

    @Test("While the rest is read, the first page is shown once, with its lines, and the whole list begins with it")
    func theFirstPageIsShownWhileTheRestIsRead() async throws {
        try await SearchRowsTests.withService { service, pipeline in
            let berlin = SearchRowsTests.worded[0]
            let seen = Seen()
            await pipeline.setSearchStatementTestHook { if case .prepared = $0 { seen.prepared(holdingTheRest: true) } }
            let list = try await service.fetchList(parameters: berlin, limit: 100, firstPage: 10, wait: .zero) { seen.show($0) }
            await pipeline.setSearchStatementTestHook(nil)

            let whole = try await service.search(parameters: berlin, limit: 100)
            #expect(seen.pages.count == 1)
            let page = try #require(seen.pages.first)
            #expect(page.rows.map(\.id) == whole.prefix(10).map(\.id))
            #expect(page.rows.map(\.snippet) == whole.prefix(10).map(\.snippet))
            #expect(page.total == whole.count, "the page comes with the count, for the place of what will be said")
            #expect(list.rows.map(\.id) == whole.map(\.id) && list.total == whole.count)
            #expect(list.rows.prefix(10).map(\.snippet) == whole.prefix(10).map(\.snippet), "the first page keeps its lines")
            #expect(list.rows.dropFirst(10).allSatisfy { $0.awaitsSnippet })
        }
    }

    @Test("What the reader does to a row of the first page is on it when the list is whole, and it keeps its lines")
    func aTagAddedMeanwhileIsOnTheRow() async throws {
        try await SearchRowsTests.withService { service, pipeline in
            let berlin = SearchRowsTests.worded[0]
            let seen = Seen()
            // The page is shown at once, and the rest read half a second later: time to tag the page's first document.
            async let reading = service.fetchList(parameters: berlin, limit: 100, firstPage: 10, wait: .zero,
                                                  holding: .milliseconds(500)) { seen.show($0) }
            let deadline = Date().addingTimeInterval(5)
            while seen.pages.isEmpty, Date() < deadline { try await Task.sleep(for: .milliseconds(2)) }
            let row = try #require(seen.pages.first?.rows.first)
            try #require(row.userTagIds.isEmpty, "precondition: a document with no tag")
            try await pipeline.updateUserTagIds(volumeId: row.volumeId, documentId: row.documentId,
                                                userTagIds: SearchStatementTextTests.tagA)
            let list = try await reading
            let now = try #require(list.rows.first)
            #expect(now.id == row.id && now.userTagIds == [SearchStatementTextTests.tagA])
            #expect(now.snippet == row.snippet && !now.awaitsSnippet)
        }
    }

    @Test("The count is asked for after the first page and before the rest of the list")
    func theCountComesBeforeTheRest() async throws {
        try await SearchRowsTests.withService { service, pipeline in
            let trace = StatementTraceForTesting()
            await pipeline.setStatementTraceForTesting(trace)
            _ = try await service.fetchList(parameters: SearchRowsTests.worded[0], limit: 100, firstPage: 10, wait: .seconds(60))
            await pipeline.setStatementTraceForTesting(nil)
            // The page reads its rows' text, the count reads no row, and the rest of the list reads rows without text.
            let kinds = trace.statements.compactMap { statement in
                statement.contains("COUNT(*)") ? "count" : statement.contains("'' AS body_text") ? "rest"
                    : statement.contains("LIMIT 10 OFFSET 0") ? "page" : nil
            }
            #expect(kinds == ["page", "count", "rest"], "\(trace.statements)")
        }
    }

    @Test("What a screen will say of a list is known from its first page and its count", arguments: [
        (60, "60 results", false, 3), (15_000, "15,000 results", false, 600),
        (15_001, "15,000 loaded · 15,001 total", true, 600), (47_894, "15,000 loaded · 47,894 total", true, 600),
        (25, "25 results", false, 1), (26, "26 results", false, 2)])
    func whatTheScreenWillSay(total: Int, header: String, isCut: Bool, pages: Int) throws {
        let rows = (0..<25).map { SearchResult(documentId: "d\($0)", volumeId: "v", header: "", snippet: "", bm25Score: 0) }
        let english = Locale(identifier: "en_US")
        let scope = try #require(SearchFirstPage(rows: rows, total: total).scopeWhenWhole(limit: 15_000, locale: english))
        #expect(scope.headerDescription == header)
        #expect(scope.didHitFetchLimit == isCut && (scope.overCapGuidance != nil) == isCut)
        #expect(scope.pageCount == pages && scope.loaded == min(total, 15_000))
        #expect(SearchFirstPage(rows: rows, total: nil).scopeWhenWhole(limit: 15_000) == nil, "nothing is known without a count")
    }

    @Test("A list that comes in time is shown whole, and its first page never by itself")
    func aListInTimeIsShownOnce() async throws {
        try await SearchRowsTests.withService { service, _ in
            let seen = Seen()
            let list = try await service.fetchList(parameters: SearchRowsTests.worded[0], limit: 100, firstPage: 10,
                                                   wait: .seconds(60)) { seen.show($0) }
            try await Task.sleep(for: .milliseconds(50))
            #expect(seen.pages.isEmpty && list.rows.count > 10)
        }
    }

    @Test("A first page that isn't full is the whole list, and nothing more is asked of the index")
    func aShortListIsWholeAtOnce() async throws {
        try await SearchRowsTests.withService { service, pipeline in
            let berlin = SearchRowsTests.worded[0]
            let count = try await service.searchCount(parameters: berlin)
            for size in [count - 1, count, count + 1] {
                let seen = Seen()
                await pipeline.setSearchStatementTestHook { if case .prepared = $0 { seen.prepared(holdingTheRest: false) } }
                let list = try await service.fetchList(parameters: berlin, limit: 1_000, firstPage: size,
                                                       wait: .seconds(60)) { seen.show($0) }
                await pipeline.setSearchStatementTestHook(nil)
                #expect(list.rows.count == count && list.total == count)
                // One statement for a page with room to spare; else the page, the count and the rows.
                #expect(seen.statements == (size > count ? 1 : 3), "a page of \(size) for \(count) documents")
                #expect(seen.pages.isEmpty)
            }
        }
    }

    @Test("With no first page asked for, the rows come with none of their lines, up to the limit and no further")
    func aListWithNoFirstPage() async throws {
        try await SearchRowsTests.withService { service, _ in
            let berlin = SearchRowsTests.worded[0]
            let whole = try await service.searchRows(parameters: berlin, limit: 100)
            for limit in [whole.count - 1, whole.count, whole.count + 1] {
                let list = try await service.fetchList(parameters: berlin, limit: limit)
                #expect(list.rows.map(\.id) == whole.prefix(limit).map(\.id) && list.total == whole.count)
                #expect(list.rows.allSatisfy { $0.awaitsSnippet })
                #expect(list.rowsTime <= list.totalTime)
            }
        }
    }

    @Test("A search that is refused, or cancelled, shows no page and says why")
    func aFailureShowsNothing() async throws {
        try await SearchRowsTests.withService { service, _ in
            let seen = Seen()
            await #expect(throws: (any Error).self) {
                try await service.fetchList(parameters: SearchParameters(keywords: "-berlin"), limit: 100, firstPage: 10,
                                            wait: .zero) { seen.show($0) }
            }
            await #expect(throws: CancellationError.self) {
                try await Task {
                    withUnsafeCurrentTask { $0?.cancel() }
                    return try await service.fetchList(parameters: SearchRowsTests.worded[0], limit: 100, firstPage: 10,
                                                       wait: .zero) { seen.show($0) }
                }.value
            }
            try await Task.sleep(for: .milliseconds(50))
            #expect(seen.pages.isEmpty)
        }
    }

    @Test("Lines fill the rows they were cut for, in the list they were cut in, and leave a row that has its own")
    func linesBelongToOneList() {
        func row(_ id: Int, awaits: Bool, _ snippet: String = "") -> SearchResult {
            SearchResult(documentId: "d\(id)", volumeId: "v", header: "Telegram", snippet: snippet, bm25Score: -1,
                         awaitsSnippet: awaits)
        }
        let rows = [row(1, awaits: true), row(2, awaits: false, "its own"), row(3, awaits: true)]
        var lines = ResultLines()
        #expect(lines.filling(rows, ofList: 0).map(\.snippet) == ["", "its own", ""])
        lines.keep(["v/d1": "one", "v/d2": "two"], ofList: 7)
        let filled = lines.filling(rows, ofList: 7)
        #expect(filled.map(\.snippet) == ["one", "its own", ""] && filled.map(\.awaitsSnippet) == [false, false, true])
        #expect(lines.filling(rows, ofList: 8).map(\.snippet) == ["", "its own", ""], "another list's rows wait for their own")
        lines.keep(["v/d3": "three"], ofList: 7)
        #expect(lines.filling(rows, ofList: 7).map(\.snippet) == ["one", "its own", "three"], "a second page adds to the first")
        lines.keep(["v/d3": "another"], ofList: 8)
        #expect(lines.filling(rows, ofList: 8).map(\.snippet) == ["", "its own", "another"], "another list starts over")
    }
}
