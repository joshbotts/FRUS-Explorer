// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import FRUSExplorer

// MARK: - SearchRefusalMessageTests

/// What a keyword search shows when its query holds nothing it can search for (#1299).
///
/// `SearchService` throws `FTS5Error.emptyQuery` for a query the parser refuses — `-korea`, `NOT korea`, a group
/// nested past `FTS5InlineQueryParser.maximumGroupDepth` — and until #1299 neither host mapped it. `FTS5Error` has no
/// `LocalizedError` conformance, so iOS's Search Error screen read "The operation couldn’t be completed.
/// (FRUSExplorer.FTS5Error error 5.)", and the macOS view model stored the raw error. Since L129 a query of exclusions
/// alone reads as the owner's sentence for it (#2226, decision 753), and since row L169 parentheses nested too deep and
/// text with nothing to find in it each read as one of their own (the owner's answer 728).
///
/// The iOS half is driven at runtime, through a real `SearchViewModel` over a real (empty) index, because the whole
/// path — the view model's guard, the service's throw, the catch — is what decides the string. The macOS view model
/// is compiled only into the macOS app and this bundle builds for iOS, so its half is a source pin scoped to the one
/// method that assigns the error, never a window of the file.
///
/// Version history:
///   1.0 — #1299: initial implementation
///   1.1 — #1299 follow-up: every scope off reads as a message naming Filters ▸ Search Scope (it read "FTS5Error error
///         5", which the old test here allowed, since it checked only that Search Tips went unnamed); and the macOS
///         view model's two empty-query guards clear the previous search's error, which the Search window now shows
///   1.2 — #1299 round 2: the iOS scope message may not say every scope is off, because Include front matter, under
///         the same Search Scope header, is still on; it must name document text, summaries and research notes instead
///   1.3 — #1405 review round 1: the malformed-NEAR test takes `try #require`, not the banned `try? #require`, so a
///         nil description fails at the require rather than only at the `#expect` after it
///   1.4 — L129: a query of exclusions alone shows the owner's sentence for it, and the other refusals keep the one that
///         points at Search Tips (#2226), so the runtime test of every refusal checks that it is readable and the two
///         tests after it which sentence it is; and the Mac's Search window counts and shows the zero-result state for any
///         search that ran, whether or not it had words (#2227)
///   1.5 — 2026-12-21 (row L169): the one sentence the other refusals shared is two, read word for word: parentheses
///         nested past the parser's limit, and text with nothing to find in it (the owner's answer 728)
@Suite("A refused keyword query reads as a message, not an error code")
@MainActor
struct SearchRefusalMessageTests {

    // MARK: - Fixture

    /// A view model over an index with nothing in it, and the directory to remove afterwards.
    ///
    /// Nothing needs indexing: a refused query throws before any statement runs, and the positive control below
    /// shows the same fixture runs an ordinary query without an error.
    private func makeViewModel() throws -> (dir: URL, vm: SearchViewModel) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSRefusal-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("refusal.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        return (dir, SearchViewModel(searchService: SearchService(fts5Store: store, pipeline: pipeline)))
    }

    /// Queries the parser refuses, each for a different reason.
    private static let refusedQueries: [String] = [
        "-korea",
        "NOT korea",
        "-(korea OR vietnam)",
        String(repeating: "(", count: 33) + "cold" + String(repeating: ")", count: 33),
    ]

    // MARK: - iOS, at runtime

    /// Which sentence each refusal shows is the two tests' below: since L129 a query of exclusions alone shows the
    /// owner's sentence for it (#2226), and since row L169 each of the others shows one of its own.
    @Test("iOS: a refused query shows a readable message, not an error code")
    func iOSRefusedQueryShowsTheMessage() async throws {
        let (dir, vm) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Positive control: the fixture runs an ordinary query, so an error below is the refusal and not a broken index.
        vm.keywords = "cold"
        await vm.search()
        #expect(vm.hasSearched && vm.searchError == nil, "precondition: an ordinary query runs without an error")

        var refused = 0
        for query in Self.refusedQueries {
            vm.keywords = query
            await vm.search()
            let message = try #require(vm.searchError, "\(query.prefix(40)) should not run")
            refused += 1
            #expect(!message.contains("FTS5Error"), "\(query.prefix(40)) shows an error code: \(message)")
            #expect(!message.contains("couldn’t be completed"), "\(query.prefix(40)) shows the system message")
            #expect(!message.hasPrefix("search."), "\(query.prefix(40)) renders its key: \(message)")
            #expect(vm.results.isEmpty)
        }
        #expect(refused == Self.refusedQueries.count)
    }

    /// `FTS5Error.emptyQuery` has a second cause the refusal message would describe falsely: text that parses, with
    /// every content scope off, which iOS's Filters sheet allows. The mapping reads the parse, so that case is not
    /// called a query that only excludes words — and it reads as a message naming where the scope is set, not as the
    /// error code it showed before (the Mac guards the same state with `MacSearchError.emptyScope`).
    @Test("iOS: a query that parses with document text, summaries and research notes off names Search Scope, and is not called a refusal")
    func iOSScopeOffNamesTheScope() async throws {
        let (dir, vm) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }

        vm.keywords = "cold"
        await vm.search()
        #expect(vm.searchError == nil, "precondition: with a scope on, the query runs")

        vm.includeDocumentText = false
        vm.includeSummaries = false
        vm.includeNotes = false
        await vm.search()
        let message = try #require(vm.searchError, "precondition: with every scope off the service throws")
        #expect(!message.contains("Search Tips"), "a scope error was explained as a refused query: \(message)")
        #expect(!message.contains("FTS5Error"), "every scope off shows an error code: \(message)")
        #expect(!message.contains("couldn’t be completed"), "every scope off shows the system message: \(message)")
        #expect(message.contains("Filters → Search Scope"), "every scope off does not say where to turn one on: \(message)")

        // The same section holds a fourth toggle, Include front matter, which is still on — so the message may not say
        // every scope is off. It names the three it means, which are the three `readable` reads (#1299 round 2).
        #expect(vm.includeFrontMatter, "precondition: the front-matter toggle under Search Scope is on")
        #expect(!message.lowercased().contains("every"),
                "the message says every scope is off while Include front matter is on: \(message)")
        for toggle in ["document text", "summaries", "research notes"] {
            #expect(message.lowercased().contains(toggle), "the message does not name \(toggle): \(message)")
        }
    }

    // MARK: - macOS, by source

    /// The body of a declaration, from its opening brace to the brace that matches it.
    private static func declaration(_ signature: String, in source: String) throws -> String {
        let start = try #require(source.range(of: signature), "no declaration: \(signature)")
        var depth = 0
        var opened = false
        var index = start.lowerBound
        while index < source.endIndex {
            let character = source[index]
            if character == "{" { depth += 1; opened = true }
            if character == "}" {
                depth -= 1
                if opened, depth == 0 { return String(source[start.lowerBound...index]) }
            }
            index = source.index(after: index)
        }
        Issue.record("unbalanced braces after \(signature)")
        return ""
    }

    /// `MacSearchViewModel.swift`, read from the repository.
    private static func macViewModelSource() throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: "FRUSExplorer/App/MacSearchViewModel.swift"), encoding: .utf8)
    }

    @Test("macOS: the keyword search's catch stores the mapped error, not the raw one")
    func macCatchStoresTheMappedError() throws {
        let body = try Self.declaration("private func performSearch(run: Int, service: SearchService?) async -> Bool {",
                                        in: Self.macViewModelSource())
        // The slice is bounded and real, or every absence below is vacuous.
        #expect(body.contains("} catch {"))
        #expect(!body.contains("func performMeaningSearch"))

        let catchBody = try #require(body.range(of: "} catch {").map { String(body[$0.upperBound...]) })
        #expect(catchBody.contains("searchError = SearchQueryRefusal.readable(error, for: frozenParams)"),
                "the Mac search must map a refused query as iOS does")
        let rawAssignments = catchBody.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0 == "searchError = error" }
        #expect(rawAssignments.isEmpty, "the raw FTS5Error still reaches searchError")
    }

    /// The Search window shows `searchError` whenever the results are empty and nothing is running, so an error left
    /// standing by a search that returned early outlives it: a refused `-korea`, then Return on a cleared field, kept
    /// "This query has nothing it can search for" under an empty field. Both empty-query guards must clear it.
    @Test("macOS: an empty query clears the previous search's error, in both engines")
    func macEmptyQueryClearsTheError() throws {
        let source = try Self.macViewModelSource()

        let keyword = try Self.declaration("private func performSearch(run: Int, service: SearchService?) async -> Bool {",
                                           in: source)
        let keywordGuard = try Self.declaration("guard (!query.isEmpty || hasStandaloneFilter), let service else {",
                                                in: keyword)
        // The slice is the guard's else block, or the check below is vacuous.
        #expect(keywordGuard.contains("results = []") && keywordGuard.contains("return"))
        #expect(!keywordGuard.contains("isSearching = true"), "the guard slice ran past its else block")
        #expect(keywordGuard.contains("searchError = nil"), "a keyword search with an empty query keeps the last error")

        let meaning = try Self.declaration("private func performMeaningSearch(run: Int) async -> Bool {", in: source)
        let meaningGuard = try Self.declaration("guard !query.isEmpty else {", in: meaning)
        #expect(meaningGuard.contains("results = []") && meaningGuard.contains("return"))
        #expect(!meaningGuard.contains("isSearching = true"), "the guard slice ran past its else block")
        #expect(meaningGuard.contains("searchError = nil"), "a meaning search with an empty query keeps the last error")
    }

    // MARK: - #1304: a malformed NEAR

    @Test("A malformed NEAR reads as its own message, quoting the NEAR")
    func malformedNearHasItsOwnMessage() throws {
        // The generic refusal is TRUE of this query — it has no expression — and tells the reader
        // nothing about what to change, which is why the specific reason is checked first.
        var parameters = SearchParameters()
        parameters.keywords = "NEAR(military OR europe, 5)"
        let error = SearchQueryRefusal.readable(FTS5Error.emptyQuery, for: parameters)
        guard case SearchQueryRefusal.malformedProximity(let text) = error else {
            Issue.record("expected .malformedProximity, got \(error)")
            return
        }
        #expect(text.contains("NEAR("))
        // `try`, never `try?`: under Swift 6.4 `try? #require` binds the non-optional overload and
        // a nil passes it silently (CLAUDE.md, Coding Standards).
        let message = try #require((error as? LocalizedError)?.errorDescription)
        #expect(message.contains("OR, NOT, AND"), "got \(message)")
        #expect(message.contains("Nothing was searched"), """
            The reader's next question is whether a partial search ran. It did not, and the \
            message must say so: \(message)
            """)
    }

    /// L129 (#2226): `-korea` was this test's general refusal until a query of exclusions alone was given its own, and
    /// parentheses nested too deep were until row L169 gave them theirs.
    @Test("A query with no NEAR gets a refusal of its own: exclusions alone, parentheses nested too deep, or nothing to find")
    func aRefusalWithNoNEARIsNotTheNEARs() {
        var parameters = SearchParameters()
        parameters.keywords = "-korea"
        let error = SearchQueryRefusal.readable(FTS5Error.emptyQuery, for: parameters)
        #expect(error as? SearchQueryRefusal == .exclusionsOnly, "got \(error)")
        parameters.keywords = String(repeating: "(", count: 33) + "korea" + String(repeating: ")", count: 33)
        let nested = SearchQueryRefusal.readable(FTS5Error.emptyQuery, for: parameters)
        #expect(nested.localizedDescription == Self.nestedTooDeepSentence, "got \(nested)")
        parameters.keywords = "\""
        let nothing = SearchQueryRefusal.readable(FTS5Error.emptyQuery, for: parameters)
        #expect(nothing as? SearchQueryRefusal == .nothingToSearch, "got \(nothing)")
    }

    @Test("A well-formed NEAR is not refused")
    func wellFormedNearIsNotRefused() {
        var parameters = SearchParameters()
        parameters.keywords = "NEAR(military europe, 5)"
        #expect(SearchService.parsedQuery(for: parameters).malformedProximity == nil)
    }

    // MARK: - #2226: a query of exclusions alone

    /// The sentence the owner gave a search of exclusions alone (decision 753, answer 406), written out so that this
    /// test reads the words a reader reads.
    private static let exclusionsAloneSentence = "A search can’t run on exclusions alone. Add a term to search for."

    /// The sentences the owner chose for the two other refusals (answer 728), written out for the same reason.
    private static let nestedTooDeepSentence =
        "A search can’t run with parentheses nested more than 32 deep. Take some out, and search again."
    private static let nothingToFindSentence = "A search needs a word to find. Add a term to search for."

    /// Queries made of exclusions alone, each spelled differently: one word, a phrase, several words, `NOT`, a group.
    private static let exclusionsAlone: [String] = [
        "-Berlin",
        "-\"Berlin Wall\"",
        "-Berlin -Moscow",
        "NOT korea",
        "-(korea OR vietnam)",
    ]

    @Test("iOS: a query of exclusions alone shows the owner's sentence for it, under Search Error (#2226)")
    func iOSExclusionsAloneShowTheOwnersSentence() async throws {
        let (dir, vm) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }

        var shown = 0
        for query in Self.exclusionsAlone {
            vm.keywords = query
            await vm.search()
            let message = try #require(vm.searchError, "\(query) should not run")
            shown += 1
            #expect(message == Self.exclusionsAloneSentence, "\(query) shows: \(message)")
            #expect(vm.results.isEmpty)
        }
        #expect(shown == Self.exclusionsAlone.count)
    }

    @Test("iOS: parentheses nested too deep, and text with nothing to find in it, each show a sentence of their own")
    func iOSOtherRefusalsShowTheirOwnSentences() async throws {
        let (dir, vm) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }

        let others: KeyValuePairs = [
            String(repeating: "(", count: 33) + "cold" + String(repeating: ")", count: 33): Self.nestedTooDeepSentence,
            "\"": Self.nothingToFindSentence,
            "(": Self.nothingToFindSentence,
        ]
        var shown = 0
        for (query, sentence) in others {
            vm.keywords = query
            await vm.search()
            let message = try #require(vm.searchError, "\(query.prefix(40)) should not run")
            shown += 1
            #expect(message == sentence, "\(query.prefix(40)) shows: \(message)")
        }
        #expect(shown == others.count)
    }

    // MARK: - #2227: a search with no words, on the Mac

    /// `SearchSheet.swift`, read from the repository.
    private static func macSearchWindowSource() throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: "FRUSExplorer/App/SearchSheet.swift"), encoding: .utf8)
    }

    /// The Search window asked whether there were words, in the field for its count and submitted for its zero-result
    /// state, so a search with none showed neither: a person's Find all mentions listed its documents under no count,
    /// and, limited to a volume the person isn't in, left the window blank. Emptying the field after a search took the
    /// count from rows still on screen. iPhone and iPad ask whether a search ran (`SearchViewModel.hasSearched`), and the
    /// Mac now asks its own (`MacSearchViewModel.hasSearched`). The view model is compiled only into the Mac app, so this
    /// is a source pin, each read scoped to one declaration.
    @Test("macOS: the count and the zero-result state ask whether a search ran, not whether it had words (#2227)")
    func macCountAndZeroStateAskWhatRan() throws {
        let window = try Self.macSearchWindowSource()
        let zero = try Self.declaration("private var hasZeroResults: Bool {", in: window)
        #expect(zero.contains("searchVM.results.isEmpty"), "precondition: the slice is the property")
        #expect(zero.contains("&& searchVM.hasSearched"), "the zero-result state must ask whether a search ran")
        #expect(!zero.contains("submittedQuery") && !zero.contains("queryText"),
                "the zero-result state still asks for words")
        let sortBar = try Self.declaration("private var sortBar: some View {", in: window)
        #expect(sortBar.contains("resultCountLabel"), "precondition: the slice holds the count")
        #expect(sortBar.contains("} else if searchVM.hasSearched || searchVM.pinnedBase != nil {"),
                "the count must show for any search that ran, and for a held list's rows")
        #expect(!sortBar.contains("queryText"), "the count still asks for words in the field")
        // Row L198: "No results" stood over a search that failed, and over the search model's offer.
        #expect(sortBar.contains("if searchVM.lookedForResults { resultCountLabel }"),
                "the window counts the results of a search that never looked")

        let model = try Self.macViewModelSource()
        #expect(try Self.declaration("var lookedForResults: Bool {", in: model)
                    .contains("!semanticNeedsModel && (searchError == nil || !results.isEmpty)"))
        // Cleared where a submitted search has nothing to run, in both engines, and where the window empties the rows
        // for a rebuilt index.
        let keyword = try Self.declaration("private func performSearch(run: Int, service: SearchService?) async -> Bool {",
                                           in: model)
        let keywordGuard = try Self.declaration("guard (!query.isEmpty || hasStandaloneFilter), let service else {",
                                                in: keyword)
        #expect(keywordGuard.contains("hasSearched = false"), "a keyword search with nothing to run keeps a count")
        let meaning = try Self.declaration("private func performMeaningSearch(run: Int) async -> Bool {", in: model)
        let meaningGuard = try Self.declaration("guard !query.isEmpty else {", in: meaning)
        #expect(meaningGuard.contains("hasSearched = false"), "a meaning search with no question keeps a count")
        let rebuilt = try Self.declaration("func replaceSearchesUnderWay() {", in: model)
        #expect(rebuilt.contains("hasSearched = false"), "rows emptied for a rebuilt index keep a count")

        // Set wherever a run writes its rows: each bump of the executed-search version comes straight after it.
        let lines = model.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let bumps = lines.indices.filter { lines[$0] == "executedSearchVersion &+= 1" }
        // Seven at L129, as at 1.1: the keyword search's rows; the Meaning search's rows, its model not downloaded and its
        // failure; a held list ranked, and its whole match ranked; and a held list's rows put back.
        #expect(bumps.count == 7, "precondition: the runs and the held list's rows, as counted at L129")
        for index in bumps {
            #expect(lines[index - 1] == "hasSearched = true",
                    "line \(index + 1) writes a run's rows without saying a search ran")
        }
        // And where a run's outcome is an error: the keyword search's two, which a refused query is one of.
        #expect(keyword.components(separatedBy: "hasSearched = true").count - 1 == 3,
                "the keyword search sets it for its rows, a scope with nowhere to search and a failure")
    }
}
