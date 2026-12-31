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

import Testing
import Foundation
import SQLite3
@testable import FRUSExplorer

/// Per-tag counts over a result set, and the R-1 follow-up fixes.
///
/// ## Why the counts live here and not in the facet panel
/// Measured on the real store, 67 of 316,839 documents carry a tag — 0.021%. A permanent
/// sixth facet section would render "Nothing to break down here" for almost every query. The
/// counts go on the filter sheet's existing My Tags toggles instead, which appear only when
/// opened and already perform the narrowing.
///
/// Version history:
///   1.0 — R-1 follow-up: initial implementation
@Suite("User-tag counts")
struct UserTagCountTests {

    // MARK: - Fixture

    /// Six documents. Tag A is on three of them, tag B on one, tag C on none — and one
    /// document repeats tag A's id inside its own string, which is the case that makes
    /// `COUNT(*)` overcount.
    private let tagA = "AAAAAAAA-0000-0000-0000-000000000001"
    private let tagB = "BBBBBBBB-0000-0000-0000-000000000002"
    private let tagC = "CCCCCCCC-0000-0000-0000-000000000003"

    private func makeFixture() async throws
        -> (dir: URL, service: SearchService, pipeline: IndexingPipeline) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSTagCount-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        var xml = "<?xml version=\"1.0\"?>\n<TEI><text><body>\n"
        for index in 0..<6 {
            xml += """
            <div type="document" xml:id="d\(index)">
              <head>\(index + 1). Item</head>
              <p>The doctrine of containment shaped policy toward europe.</p>
            </div>

            """
        }
        xml += "</body></text></TEI>"
        try xml.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))

        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")

        // d0, d1, d2 carry tag A. d2 ALSO repeats A — the real store has 14 such rows.
        // d1 carries B as well. Nothing carries C.
        try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d0", userTagIds: tagA)
        try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d1",
                                            userTagIds: "\(tagA) \(tagB)")
        try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d2",
                                            userTagIds: "\(tagA) \(tagA) \(tagA)")
        return (dir, SearchService(fts5Store: fts5, pipeline: pipeline), pipeline)
    }

    private func cleanUp(_ dir: URL) { try? FileManager.default.removeItem(at: dir) }

    // MARK: - #1310: both hosts pass the frozen scope

    /// Both twins hand the panel the SCOPE their search froze, and the version, and neither
    /// hands it a parameter set.
    ///
    /// Scoped to each `SearchFilterView(` call rather than a text window: a window would pass on
    /// a mention anywhere in the file, and the defect being guarded is precisely that a host
    /// reached for the live parameters at this call site.
    @Test("Both hosts pass the frozen tag-count scope, not a parameter set")
    func hostsPassTheFrozenScope() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        var checked = 0
        for path in ["FRUSExplorer/Search/SearchView.swift", "FRUSExplorer/App/SearchSheet.swift"] {
            let source = try String(contentsOf: root.appending(path: path), encoding: .utf8)
            guard let start = source.range(of: "SearchFilterView(") else {
                Issue.record("no SearchFilterView( call in \(path)")
                continue
            }
            // The call, to its closing paren: enough to hold the arguments and nothing else.
            let tail = source[start.upperBound...]
            let call = String(tail.prefix(400))
            #expect(call.contains("tagCountScope:"), "\(path) does not pass tagCountScope")
            #expect(call.contains("tagCountVersion:"), "\(path) does not pass tagCountVersion")
            #expect(!call.contains("tagCountParameters"), """
                \(path) still passes parameters to the tag counts — the route the panel cannot \
                know about is exactly what #1310 removed.
                """)
            checked += 1
        }
        #expect(checked == 2, "scanned \(checked) hosts, expected both")
    }

    /// The panel recounts when a SEARCH runs, not only when the tag list changes.
    @Test("The tag-count task is keyed on the executed-search version")
    func tagCountTaskIsKeyedOnTheVersion() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(
            contentsOf: root.appending(path: "FRUSExplorer/Search/SearchFilterView.swift"),
            encoding: .utf8)
        guard let task = source.range(of: ".task(id: TagCountKey(") else {
            Issue.record("the tag-count task is no longer keyed on a TagCountKey")
            return
        }
        let call = String(source[task.upperBound...].prefix(120))
        #expect(call.contains("version: tagCountVersion"), """
            Without the version the Mac's popover, which stays open across a new search, keeps \
            the previous query's numbers: \(call)
            """)
    }

    // MARK: - #1310: a key set is counted as itself

    @Test("Counting over result keys counts those documents, not everything that matches")
    func keySetCountsOnlyItsKeys() async throws {
        let (dir, _, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }
        let tags = [tagA, tagB]

        // Every document in the fixture matches "containment", so the keyword route reports the
        // whole corpus's tallies. The point of #1310 is that a meaning search's 100 results are
        // a SUBSET, and counting the match instead described a set that was never on screen.
        let wholeMatch = try await pipeline.userTagCounts(
            corpusMatch: "\"containment\"", userContentMatch: nil,
            filters: SearchSQLFilters(), tagIds: tags)
        let subset = try await pipeline.userTagCounts(
            corpusMatch: nil, userContentMatch: nil, filters: SearchSQLFilters(), tagIds: tags,
            documentKeys: [(volumeId: "vol1", documentId: "d1")])
        #expect(wholeMatch[tagA] == 3, "fixture changed: got \(wholeMatch)")
        #expect(subset[tagA] == 1, "got \(subset)")
        #expect(subset[tagB] == 1, "got \(subset)")
    }

    @Test("A repeated tag id on one document still counts once through the key path")
    func repeatedIdCountsOnceThroughKeys() async throws {
        let (dir, _, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }
        // d2 carries tag A three times (the COUNT(DISTINCT) case #574 fixed for the match path).
        let counts = try await pipeline.userTagCounts(
            corpusMatch: nil, userContentMatch: nil, filters: SearchSQLFilters(),
            tagIds: [tagA], documentKeys: [(volumeId: "vol1", documentId: "d2")])
        #expect(counts[tagA] == 1, "got \(counts)")
    }

    @Test("No keys and unknown keys count nothing, rather than counting everything")
    func emptyAndUnknownKeysCountNothing() async throws {
        let (dir, _, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }
        let empty = try await pipeline.userTagCounts(
            corpusMatch: nil, userContentMatch: nil, filters: SearchSQLFilters(),
            tagIds: [tagA], documentKeys: [])
        let unknown = try await pipeline.userTagCounts(
            corpusMatch: nil, userContentMatch: nil, filters: SearchSQLFilters(),
            tagIds: [tagA], documentKeys: [(volumeId: "nope", documentId: "d9")])
        #expect(empty.isEmpty, "got \(empty)")
        #expect(unknown.isEmpty, "got \(unknown)")
    }


    private func counts(
        _ pipeline: IndexingPipeline, _ service: SearchService,
        query: String, tags: [String],
        configure: (inout SearchParameters) -> Void = { _ in }
    ) async throws -> [String: Int] {
        var params = SearchParameters(keywords: query)
        configure(&params)
        let expressions = try await service.matchExpressions(for: params)
        return try await pipeline.userTagCounts(
            corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
            filters: await service.filtersForTesting(params), tagIds: tags)
    }

    // MARK: - Counting documents, not tokens

    /// The defect this guards: 14 of the real store's 67 tagged rows repeat an id, so
    /// `COUNT(*)` reported 25 for a tag the shipped filter matches on 22 documents.
    @Test("A repeated id inside one row counts once, not three times")
    func repeatedIdCountsOnce() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await counts(pipeline, service, query: "containment",
                                     tags: [tagA, tagB, tagC])
        #expect(result[tagA] == 3,
                "d2 repeats tag A three times; COUNT(*) would say 5. Got \(result[tagA] as Int?)")
        #expect(result[tagB] == 1)
    }

    /// The count must equal what toggling that tag actually returns, or the number is
    /// decoration.
    @Test("Each count equals what filtering on that tag returns")
    func countsAgreeWithTheFilter() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await counts(pipeline, service, query: "containment",
                                     tags: [tagA, tagB])
        for (tagId, expected) in result {
            var filtered = SearchParameters(keywords: "containment")
            filtered.userTagIds = [tagId]
            let actual = try await service.searchCount(parameters: filtered)
            #expect(expected == actual, "\(tagId): counted \(expected), filter returns \(actual)")
        }
    }

    @Test("A tag matching nothing is omitted rather than reported as zero")
    func unmatchedTagIsOmitted() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await counts(pipeline, service, query: "containment",
                                     tags: [tagA, tagC])
        #expect(result[tagC] == nil, "the surface renders a missing key as 0")
        #expect(result[tagA] != nil)
    }

    // MARK: - Scope

    @Test("Counts describe the filtered match, not the corpus")
    func countsRespectFilters() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let all = try await counts(pipeline, service, query: "containment", tags: [tagA])
        #expect(all[tagA] == 3)

        // Narrow to a volume that holds none of the tagged documents' siblings — here, narrow
        // by document type to editorial notes, of which the fixture has none.
        let narrowed = try await counts(pipeline, service, query: "containment", tags: [tagA]) {
            $0.documentTypeFilter = .editorialNotesOnly
        }
        #expect(narrowed[tagA] == nil, "no editorial note carries the tag, so it must not appear")
    }

    @Test("A query matching nothing yields no counts")
    func emptyMatchYieldsNoCounts() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        #expect(try await counts(pipeline, service, query: "zzznothing",
                                 tags: [tagA, tagB]).isEmpty)
    }

    @Test("An empty tag list is a no-op, not a malformed query")
    func emptyTagListIsSafe() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        // A VALUES clause with no rows is a syntax error, so this must short-circuit.
        #expect(try await counts(pipeline, service, query: "containment", tags: []).isEmpty)
    }

    /// Keys come from the caller's live tag list, so an id left behind in the column cannot
    /// produce a row nobody can name.
    @Test("A stale id in the column produces no bucket")
    func staleColumnIdIsNotReported() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let orphan = "DEADBEEF-0000-0000-0000-00000000DEAD"
        try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d3",
                                            userTagIds: orphan)
        // Asking only about the live tags must not surface the orphan.
        let result = try await counts(pipeline, service, query: "containment", tags: [tagA, tagB])
        #expect(result[orphan] == nil)
        #expect(result[tagA] == 3, "and the real counts are unaffected")
    }

    // MARK: - The query plan

    /// The same acceptance rule the facet sections are held to: drive from the match set,
    /// seek `document_cache` by rowid, never scan it. A fixture this small cannot tell the
    /// shapes apart by timing.
    @Test("The aggregate drives from the match set and seeks document_cache by rowid")
    func planDrivesFromTheMatchSet() async throws {
        let (dir, _, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let plan = try await pipeline.userTagCountPlanForTesting(tagIds: [tagA, tagB, tagC])
        #expect(plan.contains("SCAN ms"), "must drive from the match set. Plan: \(plan)")
        #expect(plan.contains("SEARCH dc USING INTEGER PRIMARY KEY"),
                "must reach document_cache by rowid. Plan: \(plan)")
        #expect(!plan.contains("SCAN dc |") && !plan.hasSuffix("SCAN dc"),
                "must not scan document_cache. Plan: \(plan)")
    }

    // MARK: - The user_tags name mirror (W-19 row L-3)

    /// Reads `user_tags` the way an outside agent does — a plain SQL connection to the file, not
    /// an app API. That is the point of the row: the app itself never queries this table.
    private func readUserTags(at dbURL: URL) -> [String: String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            return [:]
        }
        defer { sqlite3_close(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT tag_id, name FROM user_tags", -1, &stmt, nil) == SQLITE_OK
        else { return [:] }
        defer { sqlite3_finalize(stmt) }
        var out: [String: String] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let id = String(cString: sqlite3_column_text(stmt, 0))
            let name = String(cString: sqlite3_column_text(stmt, 1))
            out[id] = name
        }
        return out
    }

    @Test("The tag-name mirror is readable by plain SQL, and replacement is wholesale")
    func userTagNamesMirrorIsWholesale() async throws {
        let (dir, _, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        // Every tag, including C, which is assigned to no document — an outside reader asking
        // "what vocabulary does this researcher use" needs the unused ones.
        try await pipeline.replaceUserTagNames([
            (id: tagA, name: "escalation-rhetoric"),
            (id: tagB, name: "economic reasoning"),
            (id: tagC, name: "unused"),
        ])
        var rows = readUserTags(at: dbURL)
        #expect(rows.count == 3, "unassigned tags belong in the mirror too")
        #expect(rows[tagA] == "escalation-rhetoric")
        #expect(rows[tagC] == "unused")

        // A rename must REPLACE, not accumulate, and a deleted tag must stop resolving. Upsert
        // semantics would leave the old name behind and the dropped row present.
        try await pipeline.replaceUserTagNames([
            (id: tagA, name: "escalation rhetoric (renamed)"),
        ])
        rows = readUserTags(at: dbURL)
        #expect(rows.count == 1, "replacement is wholesale: B and C must be gone")
        #expect(rows[tagA] == "escalation rhetoric (renamed)")
        #expect(rows[tagB] == nil)

        // The Erase Everything path passes an empty array; it must clear rather than no-op.
        try await pipeline.replaceUserTagNames([])
        #expect(readUserTags(at: dbURL).isEmpty, "an empty mirror is what ResetService asks for")
    }

    @Test("The mirror joins to document_cache, which is the query the guide publishes")
    func userTagNamesJoinToDocuments() async throws {
        let (dir, _, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        try await pipeline.replaceUserTagNames([
            (id: tagA, name: "escalation-rhetoric"),
            (id: tagB, name: "economic reasoning"),
        ])

        // The app's own join form (IndexingPipeline's tag-count query), which the guide's §4.6
        // publishes: ids are space-joined inside one column, so the match is space-delimited
        // containment rather than equality. Asserting it here means the documented query is the
        // tested query.
        var db: OpaquePointer?
        #expect(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { sqlite3_close(db) }
        let sql = """
            SELECT ut.name, COUNT(DISTINCT dc.volume_id || '/' || dc.document_id)
            FROM user_tags ut
            JOIN document_cache dc
              ON (' ' || dc.user_tag_ids || ' ') LIKE ('% ' || ut.tag_id || ' %')
            WHERE dc.user_tag_ids IS NOT NULL AND dc.user_tag_ids <> ''
            GROUP BY ut.tag_id
            """
        var stmt: OpaquePointer?
        #expect(sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }
        var byName: [String: Int] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            byName[String(cString: sqlite3_column_text(stmt, 0))] = Int(sqlite3_column_int(stmt, 1))
        }
        // d0, d1, d2 carry A — and d2 repeats it three times, which is exactly why the count is
        // DISTINCT over documents rather than COUNT(*).
        #expect(byName["escalation-rhetoric"] == 3)
        #expect(byName["economic reasoning"] == 1)
    }
}

/// The R-1 follow-up fixes that are not about counting.
///
/// Version history:
///   1.0 — R-1 follow-up: initial implementation
@Suite("R-1 follow-up fixes")
@MainActor
struct R1FollowUpFixTests {

    private func makeFixture() async throws
        -> (dir: URL, pipeline: IndexingPipeline, vm: SearchViewModel) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFollowUp-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        try """
        <?xml version="1.0"?>
        <TEI><text><body>
        <div type="document" xml:id="d1">
          <head>1. Item</head><p>The doctrine of containment.</p>
        </div>
        </body></text></TEI>
        """.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        let service = SearchService(fts5Store: fts5, pipeline: pipeline)
        return (dir, pipeline, SearchViewModel(searchService: service))
    }

    private func cleanUp(_ dir: URL) { try? FileManager.default.removeItem(at: dir) }

    /// Creating an untagged note used to pass `userTagIds: nil`, which set the column to
    /// NULL — and the column is per *document*, so it erased tags another note on the same
    /// document had contributed. Invisible, because the next launch's push restored them.
    @Test("Updating note text alone does not disturb the document's tags")
    func noteTextUpdateLeavesTagsAlone() async throws {
        let (dir, pipeline, _) = try await makeFixture()
        defer { cleanUp(dir) }

        let tag = "AAAAAAAA-0000-0000-0000-000000000001"
        try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d1", userTagIds: tag)

        // The note writer — the only one, since lane HYG deleted the overload that took tags.
        try await pipeline.updateNoteText(volumeId: "vol1", documentId: "d1",
                                          bodyText: "a note with no tags of its own")
        let after = try await pipeline.userTagIdsForTesting(volumeId: "vol1", documentId: "d1")
        #expect(after == tag, "the tag must survive a note-text update. Got \(after ?? "nil")")

        // And the column's own writer still clears it when a caller has the real value.
        try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d1", userTagIds: nil)
        #expect(try await pipeline.userTagIdsForTesting(volumeId: "vol1", documentId: "d1") == nil,
                "updateUserTagIds is the pipeline function that writes the document tag column, and nil clears it")
        // …and a later note-text update leaves the cleared column cleared.
        try await pipeline.updateNoteText(volumeId: "vol1", documentId: "d1", bodyText: "still a note")
        #expect(try await pipeline.userTagIdsForTesting(volumeId: "vol1", documentId: "d1") == nil)
    }

    /// The overload that took `userTagIds:` is gone, and must stay gone: it wrote the per-DOCUMENT
    /// tag column from a per-NOTE caller, so a note with no tags passed `nil` and erased every tag
    /// on the document (#1275). #1280 moved every app caller to the text-only writer; lane HYG
    /// deleted the overload so the next caller cannot pick it. Read from the source, each
    /// declaration's parameter list by its balanced parentheses — a caller is a compile error, but
    /// a re-added declaration compiles and nothing else would say so.
    @Test("IndexingPipeline declares one updateNoteText, and it takes no tags")
    func noteWriterTakesNoTags() throws {
        let path = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSCoreKit/Search/IndexingPipeline.swift")
        let source = try String(contentsOf: path, encoding: .utf8)
        var parameterLists: [Substring] = []
        var searched = source[...]
        while let declaration = searched.range(of: "func updateNoteText(") {
            let open = source.index(before: declaration.upperBound)
            var depth = 0
            var close = open
            for index in source[open...].indices {
                if source[index] == "(" { depth += 1 }
                if source[index] == ")" { depth -= 1 }
                if depth == 0 { close = index; break }
            }
            try #require(close > open, "an updateNoteText declaration's parameter list never closes")
            parameterLists.append(source[open...close])
            searched = source[close...]
        }
        #expect(parameterLists.count == 1,
                "IndexingPipeline declares \(parameterLists.count) updateNoteText overloads, not one")
        for parameters in parameterLists {
            #expect(!parameters.contains("userTagIds"), """
                An updateNoteText overload takes tags again: \(parameters). `user_tag_ids` is one \
                column per document, and `updateUserTagIds` is the pipeline function that writes it.
                """)
            #expect(parameters.contains("bodyText: String"))
        }
    }

    /// iOS held tag ids in a `Set<UUID>` and its narrowing summary had no tag case, so a tag
    /// filter was invisible in the chip row and could not be cleared from it.
    @Test("A tag filter appears in the narrowing summary and can be cleared")
    func tagFilterIsVisibleAndClearable() async throws {
        let (dir, _, vm) = try await makeFixture()
        defer { cleanUp(dir) }

        let id = UUID()
        vm.selectedUserTagIds = [id]
        let narrowing = try #require(vm.activeNarrowings.first { $0.id == "tag" })
        #expect(!narrowing.label.isEmpty)

        vm.clearNarrowing("tag")
        #expect(vm.selectedUserTagIds.isEmpty)
        #expect(!vm.activeNarrowings.contains { $0.id == "tag" })
    }

    @Test("A single tag is labelled by name when the name is known")
    func singleTagUsesItsName() async throws {
        let (dir, _, vm) = try await makeFixture()
        defer { cleanUp(dir) }

        let tag = UserTag(name: "stockpiling")
        vm.availableUserTags = [tag]
        vm.selectedUserTagIds = [tag.id]
        let narrowing = try #require(vm.activeNarrowings.first { $0.id == "tag" })
        #expect(narrowing.label == "stockpiling",
                "a raw UUID in a chip is what this fix exists to remove")
    }

    @Test("Several tags are summarised by count rather than by one arbitrary name")
    func severalTagsAreSummarised() async throws {
        let (dir, _, vm) = try await makeFixture()
        defer { cleanUp(dir) }

        // `Set<UUID>` has no stable first element, so naming one of several would be
        // nondeterministic across launches.
        vm.selectedUserTagIds = [UUID(), UUID(), UUID()]
        let narrowing = try #require(vm.activeNarrowings.first { $0.id == "tag" })
        #expect(narrowing.label.contains("3"))
    }

    @Test("Counts are cleared rather than left stale when a query has no searchable content")
    func failedCountClearsState() async throws {
        let (dir, _, vm) = try await makeFixture()
        defer { cleanUp(dir) }

        let tag = UserTag(name: "stockpiling")
        vm.availableUserTags = [tag]
        // An all-scopes-off query throws `emptyQuery` inside the loader.
        var params = SearchParameters(keywords: "containment")
        params.includeDocumentText = false
        params.includeSummaries = false
        params.includeNotes = false

        await vm.loadUserTagCounts(scope: .match(params), tags: [tag], service: vm.searchServiceForTesting)
        #expect(!vm.hasUserTagCounts, "stale numbers beside a failed count would be a lie")
        #expect(vm.userTagCounts.isEmpty)
        #expect(!vm.isCountingUserTags, "a stuck flag would spin forever")
    }

    // MARK: - #1310: counting over the results a meaning search returned

    @Test("A count over a question's results asks for no expression, and so needs no words")
    func keySetCountNeedsNoWords() async throws {
        let (dir, pipeline, vm) = try await makeFixture()
        defer { cleanUp(dir) }
        let tag = UserTag(name: "stockpiling")
        vm.availableUserTags = [tag]
        try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d1",
                                            userTagIds: tag.id.uuidString)

        // Asking for a match expression is how the Meaning counts came to describe a keyword AND of the
        // typed question (#1310). The loader gives the service no words on this route, and with none the
        // service has no expression to give: it throws, and the counts are cleared. So a count means that
        // none was asked for. (Until row L199, which has the service count, this passed no service.)
        await #expect(throws: FTS5Error.self) { try await vm.searchServiceForTesting.matchExpressions(for: SearchParameters()) }
        await vm.loadUserTagCounts(
            scope: .resultKeys([.init(volumeId: "vol1", documentId: "d1")]),
            tags: [tag], service: vm.searchServiceForTesting)
        #expect(vm.hasUserTagCounts)
        #expect(vm.userTagCounts[tag.id.uuidString] == 1, "got \(vm.userTagCounts)")
    }
}
