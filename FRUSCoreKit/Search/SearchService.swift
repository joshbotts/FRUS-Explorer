// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - SearchService

/// Translates `SearchParameters` into the combined FTS5 search and returns typed
/// `SearchResult` values.
///
/// ## Query Construction
/// Document text (header, dateline, source note, body) lives in the
/// `frus_documents` FTS5 table; user-generated text (summaries, research notes)
/// lives in `user_content`. `makeMatchExpressions(from:)` renders one FTS5 MATCH
/// expression per table from the same raw search input, honouring the
/// `includeDocumentText` / `includeSummaries` / `includeNotes` scope flags.
///
/// ## Filtering & Pagination
/// All structured filters — volume IDs, date range, person ref, front matter,
/// subject/user tags, document type — are applied **inside the SQL** by
/// `IndexingPipeline.searchDocuments`, before `LIMIT`/`OFFSET`. Pagination is
/// therefore exact; there is no overscan or Swift-side post-filtering, and
/// `searchCount` agrees with the paginated results.
///
/// ## Snippets
/// FTS5 stores original (unstemmed) text, and each result row carries its body
/// text, so snippets are built in-process from the same row — no second query.
/// A keyword row's window is cut from the document's prose, after its own heading, source
/// note and dateline (``keywordSnippet(body:header:dateline:sourceNote:stemmedTerms:)``).
///
/// Version history:
///   1.0 — Session 09: initial implementation
///   1.1 — Session 38: document type filter applied in `search(_:limit:offset:)`
///   1.2 — Session 39: `personMentionStore` added; `personRef` filter applied in `search`
///   1.3 — Session 120: TEI-derived snippet pass from unstemmed `document_cache` text
///   1.4 — Session 122: `dateISO` populated for chronological sorting
///   1.5 — Session 123: post-processing round-trips merged into one call
///   1.6 — Session 129: unstemmed header/dateline substituted for FTS5-stemmed values
///   1.7 — Session 2026-06-08: `isFrontMatter` populated on results
///   2.0 — Session 2026-06-09: external-content redesign. Search runs as a single
///          SQL statement via `IndexingPipeline.searchDocuments` (corpus +
///          user-content match merge, SQL-side filters, exact pagination). The
///          stemmed-display repair pass and key-set whitelists are gone — FTS5 now
///          stores original text and filters evaluate in the database.
///   2.1 — #1297 join: `parsedQuery(for:columnPrefix:)` parses the typed keywords and the
///          structured phrase, prefix and excluded terms as one query, and both the MATCH
///          expression and the exact-word terms come from it. The typed text used to be
///          rendered alone and handed to `FTS5Query` as a string, which discarded a typed
///          exclusion beside a restored phrase or prefix. RESULTS MOVE for those searches.
///   2.2 — #1297 fixes review: `makeMatchExpressions` runs no scope for a query the unscoped
///          parse refuses. `exactTerms(from:)` and the Query Inspector read that parse, so a
///          summaries-only or notes-only search could run a single-column render beside the
///          refusal with its `=` post-filter silently empty — `=cold "korea" -korea OR -korea`
///          ran as `{summary_text}:"cold" AND "korea" NOT {summary_text}:"korea"`, because a
///          typed phrase spans every column. It now throws `FTS5Error.emptyQuery` in every scope.
///   2.3 — #1297 round 1 (docs only): `exactTerms(from:)` says it returns the marked words every match must
///          contain, which is what parser 6.3 reports, and `matchExpressions(for:)` names the refusals among the
///          reasons it throws.
///   2.4 — #1297 round 2 (docs only): `exactTerms(from:)` describes the `=` rule by requirement and per operand, as parser
///          6.4 applies it, rather than by the places a mark sits.
///   2.5 — #1297 round 3 (docs only): `exactTerms(from:)` states parser 6.5's D4 — requirement is proved over marked
///          operands, so a word marked in every alternative is reported, and every positive mark on it applies.
///   2.6 — #1297 round 4 (docs only): `exactTerms(from:)` says parser 6.6 compares marks as the filter reads words, so a
///          word is reported once, in the spelling of its first applied mark, and `=Cold war OR =cold. peace` filters;
///          the paragraph is reflowed.
///   2.7 — #1298: the highlighter reads typographic double quotation marks as U+0022, through the parser's shared fold
///          rather than a copy of its set. `positiveTerms(from:)` folds the typed keywords before anything reads them,
///          and that fold is what makes the snippet, the concordance and the collocates anchor on the words a straight
///          spelling does: the one scan it runs, `strippingNearScaffolding(_:)`, receives text that is already folded.
///          `strippingNearScaffolding(_:)` and `lastUnquotedComma(in:)` also test
///          `FTS5InlineQueryParser.isDoubleQuotationMark(_:)` themselves, for consistency with the parser when a caller
///          hands them unfolded text directly — which no production caller does, and their own tests do. At 55464a46
///          `“cold war”` bolded nothing and concorded nothing (its terms were `“cold` and `war”`, whose stems keep the
///          marks), `«war and peace»` concorded neither word, and `blockade -„naval quarantine“` returned no document on a
///          three-document index where its straight spelling returns one; called directly, a `)` or `,` inside curly
///          marks ended a `NEAR` span or its distance. Each now reads as its straight spelling, and a double prime or a
///          single mark still does not.
///   2.8 — #1299 round 2: `filterKeySet(parameters:)` builds the Meaning mode's filters with `keywords` removed, as its
///          documentation always said it did. It passed the parameters whole to `makeFilters(from:)`, which reads the
///          typed text for the exact-word post-filter, so on iOS and iPadOS — whose Meaning run hands the backend the
///          live parameters, typed text included — a `=word` in a Meaning search dropped every semantic hit whose
///          document lacks the literal word, and the strip blamed the reader's filters. On the Mac the keywords of a
///          search restored or handed to the window did the same, even under a query typed since. RESULTS MOVE for
///          those Meaning searches: measured over a two-volume index, `=containment` alone went from the two documents
///          holding the literal word to `nil` (nothing constrains), and beside a volume filter from one document to both
///          of the volume's.
///   2.9 — #1373 review round 1: `collocation(...)` awaits the language tagger's verdict itself before it tokenizes,
///          rather than trusting both callers to have done so.
///   2.10 — #1522: `hasFinishedIndexing(_:)`, which the citation lookup asks before it reports a document absent
///          from a downloaded volume.
///   2.11 — FRUSCoreKit, part 2: moved into the kit. It reads the subject index through
///          `pipeline.resources`; its collocation measure, which tags with NaturalLanguage, moved
///          to the app's `SearchService+Collocation.swift`, so `pipeline` and
///          `positiveTerms(from:)` are internal for it
///   2.12 — FRUS Explorer Light: `concordance(for:parameters:radius:)` is public, and
///          `resultSetFacets(parameters:request:documentKeys:)` computes a search's facets by the
///          route the facet panel took, for the panel and the web edition alike
///   2.13 — #1680: `search` and `searchCount` throw `CancellationError` when the calling task is
///          cancelled before they return: the pipeline's statement stops at its progress handler's
///          next call, usually within a millisecond, and the snippet pass, now
///          `results(from:parameters:)`, at its next row
///   2.14 — #1577 lane 6: `matchKeys(parameters:)`, the key of every document a search matches,
///          which Search Within These Results ranks by a question when the list was cut at its ceiling
///   2.15 — A10b (plan of record decision 74): a keyword row's snippet starts at its match, after the
///          document's own heading, source note and dateline (`ProseSnippet`'s strip, which Meaning rows
///          share): 30 characters before the prose's first match, back to a space, and 2,000 after it,
///          where it kept 1,000 on each side of the body's first match. A row whose only match is in
///          those fields shows its opening prose. SNIPPETS MOVE for every keyword search
///   2.16 — A18 (index version 70): a result carries `dateISOMax` and `datePrecision` from its row, so a
///          row with no dateline — a section's, dated by the documents it holds — can draw its day or span
///   2.17 — #1760: a keyword row's window starts at the prose's first word of the rarest of the query's words
///          that the prose holds, rarest across the index, with the function words set aside while the query has
///          another word (`keywordAnchorTiers(_:)`, `functionWordStems`), where it started at the first word of any,
///          which for a question typed as keywords was *the*; and the highlighter reads each term as the tokenizer
///          does, so `happen?` is `happen`. `results(from:parameters:)` is `async`. SNIPPETS MOVE for a search of more
///          than one word, and only for those
///   2.18 — The keyword scan's ASCII fast path (plan of record §5, found in L2): the word loop reads one ASCII
///          character from a table built by asking `Character` what the scan asked of every character
///          (`WordCharacter`), the first gate reads it from a table of the stems' first letters, and the second
///          compares its byte; any other character is read as before. The scan had been most of the snippet pass,
///          and since #1760 it runs on to the rarest word. NO SNIPPET MOVES
///   2.19 — FRUS Explorer Light S17a: `userSource`, where every search, count, key set, facet match and tag
///          count of this service reads its user half (`SearchUserSource`), which `makeFilters(from:)` puts in
///          the filters it builds, and `semanticResultRows(forKeys:)` passes on; `.index`, the app's, unless the
///          host passes another. `userTagCounts(parameters:tagIds:documentKeys:)`, the filter sheet's two
///          routes to the tag counts, public. NO RESULT MOVES on the index
///   2.20 — #1977 (plan of record row L30): `document(byNumber:inVolume:)` matches the printed number as
///          written, then ignoring case, as the pipeline's lookup now does; no search moves
///   2.21 — row L172 (the owner's answer 739): a keyword row's window starts at its match wherever the index found one in
///          the prose, since the scan now reads a body's words and the query's as the index does (`KeywordAnchor`). It
///          read *Sino-Soviet* as one word, so a search for *Soviet* that found only that drew the row's opening prose
///          or its heading, unmarked; an `=` word and one with a `*` anchored on nothing; and so did a number, a word
///          typed without the accent the page prints (*detente*), and one the index splits (*Sino-Soviet*, *U.S.S.R.*).
///          A word by itself is still marked before a part of a hyphenated one. `positiveTerms(from:)`, which the
///          concordance and Collocates read, is unchanged; no search moves.
///          And a result only the reader's own note or summary found shows that passage, under "In your note:" or "In its
///          summary:" (the owner's answer 823), where it drew its heading and dateline a second time
///   2.22 — row L178 (the owner's answer 862): `searchRows(parameters:limit:offset:)` lists a search's rows without reading
///          their documents' text, and `snippets(for:parameters:)` cuts the lines of the rows a page shows, so that a list
///          of 15,000 costs what one of 1,000 did. One function cuts a row's lines for both routes and for `search`,
///          whose rows are unchanged
///   2.23 — 2026-12-28 (row L185): the passages, the concordance and Collocates find a search's words by one matcher
///          (`KeywordMatcher`), which finds every place the index counts, and `keywordAnchors(from:)` reads what to find from
///          the search's own parse. So a phrase is one match: it has one line in the concordance, and its row shows it, where
///          each had one of its words, which could stand elsewhere. The concordance and Collocates find an exact word, a
///          wildcard, a word with a hyphen and one typed without its accent, for which both were empty. A phrase or a group
///          left out is marked nowhere, where all but its first word was. `positiveTerms(from:)`, `typedTerms(from:)`, the
///          scan of `NEAR(…)` and the scan of a body are gone. No search moves
///   2.24 — 2026-12-31 (row L199, #2410): `reader`, a second pipeline that every question of this service is put to
///          (`asking(_:)`) while the first one writes, so that a search doesn't wait for a grouping of the index's people. The app
///          passes one. `datesByDocumentKey(_:)` and `candidateRecords(forKeys:)`, for a list's timeline and for the documents a
///          question finds where words found none, go the same way. No search moves
///   2.25 — 2026-12-31 (row L200, #2388): `expressions(from:)`, what a search is run by from its words alone, with nothing asked of
///          the index or of this actor. `makeMatchExpressions(from:)` is the same function. No search moves
public actor SearchService {

    // MARK: - Dependencies

    private let fts5Store: FTS5Store
    /// Internal, so that what asks for the index's version or its resources can. What asks the index something goes through
    /// ``asking(_:)``.
    let pipeline: IndexingPipeline

    /// A second pipeline over the same index, which answers this service's questions while ``pipeline`` writes (row L199, #2410),
    /// or `nil` where ``pipeline`` answers them itself.
    private let reader: IndexingPipeline?

    /// Whether this service's searches read beside the pipeline, and so don't wait for what it's doing.
    nonisolated var readsBesideThePipeline: Bool { reader != nil }

    /// Retained for initialiser compatibility. Person-ref filtering is applied in
    /// SQL by `IndexingPipeline.searchDocuments` (an `EXISTS` against
    /// `person_mentions`); this store is no longer consulted during search.
    private let personMentionStore: PersonMentionStore?

    /// Where this service's searches read their user half: the notes and summaries the words match, the
    /// tags a filter, a row and a tag count read, and the user's texts the exact-word filter reads (S17a).
    /// `.index` in the app. A host that keeps each user's half in a store attached to `pipeline` makes a
    /// service for a user with `.attachedStore(userId:)`; the pipeline is shared, the service is cheap.
    public nonisolated let userSource: SearchUserSource

    // MARK: - Pagination defaults

    /// Default number of results per page.
    public static let defaultPageSize = 20

    // MARK: - Initialisation

    /// Creates a `SearchService`.
    ///
    /// - Parameters:
    ///   - fts5Store: The shared FTS5 store (used for schema ownership; queries run
    ///     through `pipeline`).
    ///   - pipeline: The indexing pipeline that owns the combined search query and
    ///     auxiliary tables.
    ///   - personMentionStore: Unused by search since the SQL-side filter redesign;
    ///     accepted for initialiser compatibility.
    ///   - userSource: Where the user half is read (`SearchUserSource`): the index's own, as the app
    ///     reads it, by default.
    ///   - reader: What `pipeline` opened to be read beside it (`IndexingPipeline.openReader()`), as the app passes it, so that a
    ///     search doesn't wait for a grouping of the index's people or for a pass. `nil`, the default, for a service whose
    ///     questions `pipeline` answers.
    public init(
        fts5Store: FTS5Store,
        pipeline: IndexingPipeline,
        personMentionStore: PersonMentionStore? = nil,
        userSource: SearchUserSource = .index,
        reader: IndexingPipeline? = nil
    ) {
        self.fts5Store = fts5Store
        self.pipeline = pipeline
        self.personMentionStore = personMentionStore
        self.userSource = userSource
        self.reader = reader
    }

    /// Puts a question to the index: to the reader, where this service has one, and so without waiting for what the pipeline is
    /// doing (row L199, #2410), or else to the pipeline.
    ///
    /// What the reader of the app has just written is waited for first (``AwaitedWrites``).
    ///
    /// **A question that the reader can't answer is put to the pipeline,** which answered every one until this version. So
    /// whatever may go wrong with the second connection, a search does no worse than it did. Where the index itself is at fault
    /// the pipeline fails too, and the error is its own.
    ///
    /// - Parameter question: What to ask. It can be asked twice.
    /// - Returns: The answer.
    /// - Throws: What the question throws. Where the calling task is cancelled it waits for no write, and the question then ends as
    ///   it does when the pipeline answers it: a search stops (#1680), and the facets are counted.
    func asking<Answer: Sendable>(_ question: (IndexingPipeline) async throws -> Answer) async throws -> Answer {
        guard let reader else { return try await question(pipeline) }
        await pipeline.awaitedWrites.wait()
        do {
            return try await question(reader)
        } catch let error as IndexingError {
            FailureCause.note(error, "Reading the index beside the pipeline")
            return try await question(pipeline)
        }
    }

    // MARK: - Public API

    /// Executes a search and returns ranked results.
    ///
    /// - Parameters:
    ///   - parameters: Search criteria.
    ///   - limit: Maximum results to return.
    ///   - offset: Number of results to skip for pagination (exact — filters are
    ///     applied before pagination in SQL).
    /// - Returns: Matching documents ordered by BM25 relevance.
    /// - Throws: `FTS5Error.emptyQuery` if no searchable content can be constructed, and
    ///   `CancellationError` when the calling task is cancelled before this returns (#1680): the
    ///   pipeline's statement stops at its progress handler's next call, usually within a
    ///   millisecond, and the snippet pass at its next row.
    public func search(
        parameters: SearchParameters,
        limit: Int = defaultPageSize,
        offset: Int = 0
    ) async throws -> [SearchResult] {
        let (corpusMatch, userMatch) = try makeMatchExpressions(from: parameters)
        let filters = makeFilters(from: parameters)
        let rows = try await asking {
            try await $0.searchDocuments(corpusMatch: corpusMatch, userContentMatch: userMatch, filters: filters,
                                         limit: limit, offset: offset)
        }
        let ownTexts = try await ownTextsFoundAlone(among: rows.map { ($0.volumeId, $0.documentId) },
                                                    corpusMatch: corpusMatch, userMatch: userMatch, parameters: parameters)
        return try await results(from: rows, parameters: parameters, ownTexts: ownTexts)
    }

    /// A search's rows in their order, without the lines under them: what a list of thousands is made of, whose lines
    /// ``snippets(for:parameters:)`` cuts for the rows a page shows (row L178, the owner's answer 862).
    ///
    /// ``search(parameters:limit:offset:)`` reads the whole text of every row's document to cut the few lines under it,
    /// which is most of what a long list costs. These are the same rows in the same order, each marked
    /// ``SearchResult/awaitsSnippet``. A search with no words has no lines to cut: its rows repeat their heading and
    /// dateline, as `search`'s do, and await nothing.
    ///
    /// Measured for *treaty* over a full index, on the M5 Mac, warm: 7,500 rows 0.17 s and 21 MB, where `search` takes
    /// 0.96 s and 111 MB; 15,000 rows 0.24 s and 34 MB, which is `search`'s own cost for 1,000.
    ///
    /// - Parameters:
    ///   - parameters: The search.
    ///   - limit: The most rows to return.
    ///   - offset: How many rows to skip.
    /// - Returns: The rows.
    /// - Throws: As `search` does, `CancellationError` included (#1680).
    func searchRows(parameters: SearchParameters, limit: Int, offset: Int = 0) async throws -> [SearchResult] {
        let (corpusMatch, userMatch) = try makeMatchExpressions(from: parameters)
        let filters = makeFilters(from: parameters)
        let rows = try await asking {
            try await $0.searchDocuments(corpusMatch: corpusMatch, userContentMatch: userMatch, filters: filters,
                                         limit: limit, offset: offset, omittingText: true)
        }
        try Task.checkCancellation()
        let hasWords = corpusMatch != nil || userMatch != nil
        return rows.map { row in
            Self.result(from: row,
                        snippet: hasWords ? "" : headerFallbackSnippet(header: row.header, dateline: row.dateline),
                        awaitsSnippet: hasWords)
        }
    }

    /// The lines under `results`, as ``search(parameters:limit:offset:)`` would have cut them for these rows of the same
    /// search (row L178): a passage of the reader's own note or summary where that alone was found, else the document's
    /// prose from its match, else its heading and dateline.
    ///
    /// A page of 25 takes 3 to 10 ms on the M5 Mac, by the length of its documents.
    ///
    /// - Parameters:
    ///   - results: The rows a page shows.
    ///   - parameters: The search that found them, whose words the lines mark.
    /// - Returns: Each row's lines, by ``SearchResult/id``.
    /// - Throws: What reading the index throws, and `CancellationError` when the calling task is cancelled first.
    func snippets(for results: [SearchResult], parameters: SearchParameters) async throws -> [String: String] {
        guard !results.isEmpty else { return [:] }
        let (corpusMatch, userMatch) = try makeMatchExpressions(from: parameters)
        let keys = results.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
        let bodies = try await asking { try await $0.documentBodyTextsByKey(forKeys: keys) }
        let ownTexts = try await ownTextsFoundAlone(among: results.map { ($0.volumeId, $0.documentId) },
                                                    corpusMatch: corpusMatch, userMatch: userMatch, parameters: parameters)
        let anchorTiers = await keywordAnchorTiers(Self.keywordAnchors(from: parameters))
        var snippets: [String: String] = [:]
        for result in results {
            try Task.checkCancellation()
            snippets[result.id] = snippet(
                own: ownTexts[result.id], body: bodies[result.id] ?? "", header: result.header, dateline: result.dateline,
                sourceNote: result.sourceNote, parameters: parameters, anchorTiers: anchorTiers)
        }
        return snippets
    }

    /// Of a search's rows, those it lists for the reader's own words alone, with those words
    /// (`IndexingPipeline.textsFoundAlone(among:userContentMatch:corpusMatch:exactTerms:corpusColumns:)`, row L172).
    ///
    /// None where the search looks in no note or summary, and none for a host that keeps each reader's texts apart from the
    /// index (``userSource``), whose rows go on showing the heading and dateline again. A question the index can't answer
    /// leaves a row as it was, and costs the search nothing; a cancelled search stops here as elsewhere (#1680).
    private func ownTextsFoundAlone(
        among documents: [(volumeId: String, documentId: String)], corpusMatch: String?, userMatch: String?,
        parameters: SearchParameters
    ) async throws -> [String: IndexingPipeline.OwnTexts] {
        guard let userMatch, !documents.isEmpty, case .index = userSource else { return [:] }
        try Task.checkCancellation()
        var documentAlone = parameters
        documentAlone.includeNotes = false
        documentAlone.includeSummaries = false
        let exactTerms = Self.exactTerms(from: parameters), corpusColumns = Self.exactColumns(for: documentAlone)
        return (try? await asking {
            try await $0.textsFoundAlone(among: documents, userContentMatch: userMatch, corpusMatch: corpusMatch,
                                         exactTerms: exactTerms, corpusColumns: corpusColumns)
        }) ?? [:]
    }

    /// Test hook: called by `results(from:parameters:)` before each row's snippet, after the row's
    /// cancellation check, with the row's index (#1680). `nil` in the app. It lets a test cancel the
    /// pass at a row and count how many rows the pass went on to, which its error alone cannot say.
    private var snippetRowTestHook: (@Sendable (Int) -> Void)?

    /// Test hook: installs `snippetRowTestHook`.
    func setSnippetRowTestHook(_ hook: (@Sendable (Int) -> Void)?) {
        snippetRowTestHook = hook
    }

    /// The pipeline's rows as results, each with its snippet, in their order.
    ///
    /// Stops at the next row when the calling task is cancelled, and after the last one, and throws
    /// `CancellationError` (#1680). The snippet pass is most of a search's time at the Mac's 7,500 rows (0.76 s of a
    /// common word's 1.15 s, measured over a full index) and runs on this actor, so a search a later
    /// one replaced would otherwise hold up every call into the service, the replacing search's
    /// included, until its last snippet.
    ///
    /// A row of `ownTexts` is one the reader's own note or summary found, and shows that (``ownTextSnippet(_:in:stemTiers:)``).
    func results(from rows: [IndexedSearchRow], parameters: SearchParameters,
                 ownTexts: [String: IndexingPipeline.OwnTexts] = [:]) async throws -> [SearchResult] {
        // The query's words as the index reads them (L172), ranked once, rarest first; reused across all
        // rows for highlighting (#1760).
        var anchorTiers: [[KeywordAnchor]] = []
        if !rows.isEmpty { anchorTiers = await keywordAnchorTiers(Self.keywordAnchors(from: parameters)) }

        var results: [SearchResult] = []
        results.reserveCapacity(rows.count)
        for (index, row) in rows.enumerated() {
            try Task.checkCancellation()
            snippetRowTestHook?(index)
            results.append(Self.result(from: row, snippet: snippet(
                own: ownTexts.isEmpty ? nil : ownTexts["\(row.volumeId)/\(row.documentId)"], body: row.bodyText,
                header: row.header, dateline: row.dateline, sourceNote: row.sourceNote,
                parameters: parameters, anchorTiers: anchorTiers)))
        }
        // And after the last row, so that a task cancelled at any point gets no answer.
        try Task.checkCancellation()
        return results
    }

    /// The lines under one row, by the one rule every route cuts them by (row L178): ``ownTextSnippet(_:in:stemTiers:)``
    /// where the reader's own words alone were found, else ``keywordSnippet(body:header:dateline:sourceNote:stemTiers:)``,
    /// else the heading and dateline again.
    ///
    /// The window keeps 2,000 characters after the match, so the UI's adjustable `.lineLimit` (1–10 lines, #189-C) always
    /// has text to fill the chosen line count; the rendered length is clamped per surface at display time, not here.
    private func snippet(own: IndexingPipeline.OwnTexts?, body: String, header: String, dateline: String?,
                         sourceNote: String?, parameters: SearchParameters, anchorTiers: [[KeywordAnchor]]) -> String {
        own.flatMap { Self.ownTextSnippet($0, in: parameters, stemTiers: anchorTiers) }
            ?? Self.keywordSnippet(body: body, header: header, dateline: dateline, sourceNote: sourceNote,
                                   stemTiers: anchorTiers)
            ?? headerFallbackSnippet(header: header, dateline: dateline)
    }

    /// The pipeline's row as a result.
    ///
    /// - Parameters:
    ///   - row: The row.
    ///   - snippet: Its lines, or empty while it awaits them.
    ///   - awaitsSnippet: Whether its lines are still to be cut (row L178).
    /// - Returns: The result.
    private static func result(from row: IndexedSearchRow, snippet: String, awaitsSnippet: Bool = false) -> SearchResult {
        SearchResult(
            documentId: row.documentId,
            volumeId: row.volumeId,
            documentNumber: row.documentNumber,
            header: row.header,
            dateline: row.dateline,
            dateISO: row.dateISO,
            dateISOMax: row.dateISOMax,
            datePrecision: row.datePrecision.flatMap(DatePrecision.init(rawValue:)),
            sourceNote: row.sourceNote,
            snippet: snippet,
            bm25Score: row.score,
            subjectTagIds: splitTagIds(row.subjectTagIds),
            userTagIds: splitTagIds(row.userTagIds),
            isEditorialNote: row.isEditorialNote,
            isFrontMatter: row.isFrontMatter,
            indexedClassification: row.classification,
            awaitsSnippet: awaitsSnippet
        )
    }

    /// Returns the exact total number of results matching `parameters`.
    ///
    /// Runs the same match expressions and SQL filters as `search`, so the count
    /// always agrees with the paginated result set. Throws `CancellationError` when the calling
    /// task is cancelled before this returns, as `search` does (#1680).
    public func searchCount(parameters: SearchParameters) async throws -> Int {
        let (corpusMatch, userMatch) = try makeMatchExpressions(from: parameters)
        let filters = makeFilters(from: parameters)
        return try await asking {
            try await $0.searchDocumentsCount(corpusMatch: corpusMatch, userContentMatch: userMatch, filters: filters)
        }
    }

    /// Display rows for the Meaning mode's hits (V-5 hybrid page) — the pipeline's keyed batch,
    /// through this actor so the two search routes share one entry surface. A row's tags are read
    /// from `userSource`.
    ///
    /// - Parameter keys: The semantic hits to resolve.
    /// - Returns: `"volumeId/documentId"` → row; unindexed keys are absent.
    public func semanticResultRows(
        forKeys keys: [(volumeId: String, documentId: String)]
    ) async throws -> [String: IndexedSearchRow] {
        try await asking { try await $0.semanticResultRows(forKeys: keys, userSource: userSource) }
    }

    /// The full key set the current FILTERS admit, for the Meaning mode's intersection.
    ///
    /// `nil` means the parameters carry no SQL-expressible filter and nothing constrains.
    /// Uncapped — see the pipeline method's reasoning.
    ///
    /// **The typed text is removed before the filters are built** (#1299 round 2). `makeFilters(from:)` also renders the
    /// exact-word post-filter, which it reads from the parse of `keywords` — right for a keyword search, whose MATCH
    /// that filter refines, and wrong here, where the typed text is the semantic query and there is no MATCH to refine.
    /// Built from the parameters as they came, a Meaning search for `=containment policy` removed every hit whose
    /// document lacks the literal word and reported them as "Your filters removed N matches" to a reader who had set no
    /// filter. Exact-word mode (#567) predates Meaning mode (#1127), so nothing had ever asked this for filters alone. The
    /// structured phrase, prefix and excluded terms stay, because the parse never takes an exact term from them.
    ///
    /// - Parameter parameters: The current search parameters; only their filters are read.
    /// - Returns: Matching keys, or `nil` when unfiltered.
    public func filterKeySet(parameters: SearchParameters) async throws -> Set<String>? {
        var filtersOnly = parameters
        filtersOnly.keywords = nil
        let filters = makeFilters(from: filtersOnly)
        return try await asking { try await $0.documentKeysMatchingFilters(filters) }
    }

    /// Every document that the filters of `parameters` let a search look in, keyed `"volumeId/documentId"`: what a chart of
    /// the search counts (`AnalyticsSearchScope`, row L194). Without a filter that is every indexed document.
    ///
    /// - Parameter parameters: The search. Its words aren't read (``filterKeySet(parameters:)``).
    /// - Returns: The keys, each once, in no particular order.
    public func documentKeysAllowed(by parameters: SearchParameters) async throws -> [String] {
        if let keys = try await filterKeySet(parameters: parameters) { return Array(keys) }
        return try await asking { try await $0.allDocumentKeys() }.map { "\($0.volumeId)/\($0.documentId)" }
    }

    /// Every document `parameters` match, keyed `"volumeId/documentId"`: the whole match, where
    /// ``search(parameters:limit:offset:)`` returns a window of it (#1577 lane 6).
    ///
    /// The same match expressions and the same filters as `search` and ``searchCount(parameters:)``,
    /// so there are as many keys as the count says, and they are the documents a search with no limit
    /// would list. A search ranks the match and fills each row's snippet; this does neither, and so
    /// stays cheap for a match of any size: what Search Within These Results ranks by a question when
    /// the list on screen was cut at its ceiling. A key appears once. The order is none in particular,
    /// so a caller that needs the search's order runs the search.
    ///
    /// - Parameter parameters: The search: its words, its scopes and its filters, a document gate among
    ///   them.
    /// - Returns: The keys; none for a search with no words and no filter.
    /// - Throws: `FTS5Error.emptyQuery` where `search` throws it, and `CancellationError` when the
    ///   calling task is cancelled before this returns, as `search` does (#1680).
    public func matchKeys(parameters: SearchParameters) async throws -> [String] {
        let (corpusMatch, userMatch) = try makeMatchExpressions(from: parameters)
        let filters = makeFilters(from: parameters)
        return try await asking {
            try await $0.documentKeysMatching(corpusMatch: corpusMatch, userContentMatch: userMatch, filters: filters)
        }
    }

    /// Splits a stored space-separated tag-id column for a semantic display row — the same rule
    /// `search` applies to its own rows.
    public static func tagIds(from raw: String?) -> [String] {
        splitTagIds(raw)
    }

    /// Deterministically resolves the document carrying the given canonical printed
    /// number in a volume — the lookup path citation matching uses.
    ///
    /// Unlike `search(parameters:)`, this is a direct `document_cache` query, not a
    /// ranked full-text search: a bare number as a keyword matches every document that
    /// merely mentions the digits, and the BM25 result cap can starve out the actual
    /// document row in a realistically-sized volume. The number is matched as written, then
    /// ignoring case (#1977).
    ///
    /// - Parameters:
    ///   - documentNumber: The canonical printed number as stored (e.g. `"15"`, `"1190b"`, `"GT–6"`).
    ///   - volumeId: The volume to query.
    /// - Returns: The matching entry, or `nil` when the volume is not indexed or has
    ///   no document with that number.
    public func document(
        byNumber documentNumber: String,
        inVolume volumeId: String
    ) async throws -> DocumentBrowserEntry? {
        try await asking { try await $0.document(forDocumentNumber: documentNumber, inVolume: volumeId) }
    }

    /// Returns the indexed document with a given TEI id in a volume — the lookup a
    /// history.state.gov link resolves through, since its path names the document by id (#1474).
    /// The id is matched as written, then ignoring case.
    ///
    /// - Parameters:
    ///   - documentId: The document's `xml:id`, e.g. `"d84"` or `"d373a"`.
    ///   - volumeId: The volume to query.
    /// - Returns: The matching entry, or `nil` when the volume is not indexed or has no such id.
    public func document(
        withId documentId: String,
        inVolume volumeId: String
    ) async throws -> DocumentBrowserEntry? {
        try await asking { try await $0.document(forDocumentId: documentId, inVolume: volumeId) }
    }

    /// Whether the index can say what `volumeId` holds: it holds rows for the volume, and the
    /// volume's indexing is not running or cut short (`IndexingPipeline.isIndexingUnfinished(_:)`)
    /// — the question the citation lookup asks before it reports a document absent (#1522).
    ///
    /// `false` for a volume downloaded and never indexed, which is every volume after Settings'
    /// Rebuild Index empties the index and before its pass reaches them, and every one waiting in
    /// the queue after a download; and for a volume whose pass is running or stopped part-way,
    /// whose rows may be some of its documents and not others.
    ///
    /// - Parameter volumeId: The volume to ask about.
    /// - Returns: `true` when a lookup that finds nothing in the volume may say so.
    public func hasFinishedIndexing(_ volumeId: String) async throws -> Bool {
        try await asking { index in
            guard try index.isVolumeIndexed(volumeId) else { return false }
            let unfinished = await index.isIndexingUnfinished(volumeId)
            return !unfinished
        }
    }

    /// The dates of a list's documents, for its timeline (`IndexingPipeline.datesByDocumentKey(_:)`).
    ///
    /// Through this service, so that a search's timeline waits for no grouping either (row L199).
    func datesByDocumentKey(_ documents: [(volumeId: String, documentId: String)]) async throws -> [String: String] {
        try await asking { try await $0.datesByDocumentKey(documents) }
    }

    /// The rows of the documents that a question found under a search that found none (`IndexingPipeline.candidateRecords(forKeys:)`),
    /// through this service for the same reason.
    func candidateRecords(forKeys keys: [DocumentKey]) async throws -> [DocumentKey: CandidateRecord] {
        try await asking { try await $0.candidateRecords(forKeys: keys) }
    }

    // MARK: - Query Building

    /// Renders the corpus and user-content FTS5 MATCH expressions from the raw
    /// search input, honouring the scope flags.
    ///
    /// - `includeDocumentText` controls the `frus_documents` expression. Its indexed
    ///   columns are exactly the document text fields, so no column prefix is needed.
    /// - `includeSummaries`/`includeNotes` control the `user_content` expression;
    ///   when only one is enabled the expression is column-scoped to `summary_text`
    ///   or `note_text`.
    ///
    /// - Returns: A tuple of optional MATCH expressions; an element is `nil` when
    ///   its scope is disabled or the input renders to no positive content.
    /// - Throws: `FTS5Error.emptyQuery` when both expressions are `nil`.
    /// The SQL filters `parameters` renders to — so a facet computation runs against the
    /// identical filter set the search itself applies.
    ///
    /// Exposed for R-1's facet aggregation and its tests: facets describe the set the
    /// researcher is looking at, which is only true if both sides derive their filters from
    /// one place.
    func filtersForTesting(_ parameters: SearchParameters) -> SearchSQLFilters {
        makeFilters(from: parameters)
    }

    /// The index term SQLite's tokenizer produces for `word`, or `nil` when the word is
    /// not exactly one token.
    ///
    /// A pass-through to the store, so the Query Inspector needs one dependency rather
    /// than two — and so the stem it displays is the one the search's own store computed.
    public func indexStem(of word: String) async throws -> String? {
        try await fts5Store.indexStem(of: word)
    }

    /// Corpus-wide document frequency for an index term, unscoped by any filter.
    public func corpusDocumentFrequency(forStem stem: String) async throws -> Int? {
        try await fts5Store.vocabularyEntry(stem: stem)?.documentFrequency
    }

    /// Corpus-wide document frequency **and occurrence count** for an index term, unscoped.
    ///
    /// Same single `fts5vocab` row as ``corpusDocumentFrequency(forStem:)``, which read `doc` and
    /// discarded `cnt` — the occurrence half was already being fetched and thrown away on every
    /// inspection.
    ///
    /// The pair is worth more than either number alone: `documentFrequency` counts documents
    /// containing the stem, `occurrences` counts how many times it appears, and their ratio is the
    /// "one memo with a tic" detector. On this corpus the two can point in opposite directions —
    /// "Article 43" appears in 34 documents in 1948 and 11 in 1949, while its occurrences *rise*
    /// 77 → 92, because one 1949 document carries 54 of them. A frequency count alone reads that
    /// as a topic disappearing.
    ///
    /// Both figures are **corpus-wide and unfiltered** — the whole local index, ignoring scope,
    /// date range and every other filter. Any surface showing them has to say so, or a researcher
    /// will read them as describing their current result set.
    public func corpusTermProfile(forStem stem: String) async throws -> (documentFrequency: Int, occurrences: Int)? {
        try await fts5Store.vocabularyEntry(stem: stem)
    }

    /// The W-17 lexical-similarity candidate query — a thin public face on
    /// `FTS5Store.lexicalCandidates` so the axis queries exactly the store the search
    /// executes against, not a second connection that could drift.
    public func lexicalCandidates(
        terms: [String], dfCeiling: Int, limit: Int
    ) async throws -> (candidates: [FTS5Store.LexicalCandidate], admittedTerms: [String]) {
        try await fts5Store.lexicalCandidates(terms: terms, dfCeiling: dfCeiling, limit: limit)
    }

    /// The rendered MATCH expression(s) for `parameters`, for the Query Inspector.
    ///
    /// A thin public face on `makeMatchExpressions` so the inspector displays exactly the
    /// strings the search executed — not a second rendering that could drift from it.
    /// Rethrows `FTS5Error.emptyQuery` whenever neither expression renders and the query does not run
    /// filter-only: the parser refused the text (nothing positive once its negations apply, an
    /// approximation proved to match nothing, or groups nested past
    /// `FTS5InlineQueryParser.maximumGroupDepth`), every content scope is off, or there is neither text
    /// nor a standalone filter. "No searchable content at all", as this said before #1297 round 1, missed
    /// the refusals, which have content.
    public func matchExpressions(
        for parameters: SearchParameters
    ) throws -> (corpus: String?, userContent: String?) {
        try makeMatchExpressions(from: parameters)
    }

    func makeMatchExpressions(
        from parameters: SearchParameters
    ) throws -> (corpus: String?, userContent: String?) {
        try Self.expressions(from: parameters)
    }

    /// The expressions ``makeMatchExpressions(from:)`` gives a search, from its parameters alone.
    ///
    /// Static, since nothing in it asks the index or this actor, so the Query Inspector can draw its first line in the turn that
    /// sends the search (row L200, #2388; ``QueryInspector/firstLine(of:indexedVolumeCount:)``).
    static func expressions(
        from parameters: SearchParameters
    ) throws -> (corpus: String?, userContent: String?) {
        var corpus: String? = nil
        if parameters.includeDocumentText {
            corpus = renderExpression(from: parameters, columns: nil)
        }

        // The unscoped parse is the one the exact-word post-filter and the Query Inspector read, so a query it
        // refuses runs in no scope. A single-column parse can still render one: a typed phrase spans every column,
        // so a scoped exclusion of the same word cannot be shown to remove it, and the search would run without the
        // exact terms it marked (#1297).
        let unscopedRenders = parsedQuery(for: parameters).expression != nil
        var userContent: String? = nil
        if unscopedRenders, parameters.includeSummaries || parameters.includeNotes {
            var columns: [FTS5Column]? = nil
            if !(parameters.includeSummaries && parameters.includeNotes) {
                columns = parameters.includeSummaries ? [.summaryText] : [.noteText]
            }
            userContent = renderExpression(from: parameters, columns: columns)
        }

        guard corpus != nil || userContent != nil else {
            // A person filter (a single ref, or a cross-corpus rollup from the People browser's
            // "Find all mentions") or a subject filter is a valid standalone constraint: run a
            // filter-only query (no FTS MATCH) instead of erroring. The pipeline's filter-only path
            // applies it SQL-side. `supportsFilterOnlySearch` is the single rule — see its
            // documentation for why this is not an enumeration repeated at four sites (#1022).
            // ...but only when there is genuinely no text to run. Reaching here WITH text means
            // every content scope is off, which is a scope error; running the bare filter would
            // silently discard what the reader typed (#1022 review).
            if parameters.runsAsFilterOnly {
                return (nil, nil)
            }
            throw FTS5Error.emptyQuery
        }
        return (corpus, userContent)
    }

    /// The combined parse of `parameters`: the typed `keywords` and the structured phrase, prefix
    /// wildcard and excluded terms, as one query (#1297).
    ///
    /// The one place the app turns a query's text into a parse. The MATCH expression
    /// (`renderExpression(from:columns:)`), the exact-word post-filter (`exactTerms(from:)`) and the
    /// Query Inspector's operand rows all read it, so none of them can describe a different query
    /// from the one that runs. `columnPrefix` scopes the typed operands and the prefix wildcard; the
    /// phrase and the excluded terms span every column, as they always have.
    ///
    /// Nonisolated and pure: it parses and touches no store.
    static func parsedQuery(for parameters: SearchParameters, columnPrefix: String = "") -> ParsedQuery {
        FTS5InlineQueryParser.parseDetailed(parameters.keywords ?? "", columnPrefix: columnPrefix,
                                            structured: parameters.structuredQueryParts)
    }

    /// Renders one FTS5 MATCH expression for the given column scope.
    ///
    /// The raw search-box text — Google-style inline syntax: quotes, `OR`, leading `-`, `NOT`,
    /// trailing `*` — and the structured phrase, prefix wildcard and excluded terms are parsed
    /// together by `parsedQuery(for:columnPrefix:)`, with the column prefix applied to each typed
    /// operand and to the prefix. This no longer goes through `FTS5Query`: that builder receives the
    /// typed text already rendered, so it could not see a typed exclusion the typed text left out on
    /// its own, and a restored search for the phrase "cold war" with `-korea` typed beside it ran as
    /// `"cold war"` alone.
    private static func renderExpression(
        from parameters: SearchParameters,
        columns: [FTS5Column]?
    ) -> String? {
        let columnPrefix: String
        if let cols = columns, !cols.isEmpty {
            columnPrefix = "{\(cols.map(\.rawValue).joined(separator: " "))}:"
        } else {
            columnPrefix = ""
        }
        return parsedQuery(for: parameters, columnPrefix: columnPrefix).expression
    }

    /// Maps `SearchParameters` to the SQL-side filter set.
    ///
    /// ## The subject bucket is re-resolved here, and only here
    /// `subjectBucketKey` is the durable `category`/`subcategory` pair; `subjectBucket` is a
    /// position in the vocabulary. Every path — a fresh facet tap, a recalled saved search, a
    /// hand-off — funnels through this one function on its way to SQL, so re-resolving here fixes
    /// all of them at once, where doing it at each recall site would be several places to forget.
    ///
    /// `-1` is the "matches nothing" sentinel: a key whose pair has been removed from the
    /// vocabulary must NOT fall back to `nil`, which reads as "no subject filter" and would widen
    /// a saved search to the whole corpus under a name promising the opposite.
    private func makeFilters(from parameters: SearchParameters) -> SearchSQLFilters {
        let resolvedBucket: Int?
        if let key = parameters.subjectBucketKey {
            resolvedBucket = pipeline.resources.documentSubjects()?.bucketVocabulary.id(forKey: key) ?? -1
        } else {
            resolvedBucket = parameters.subjectBucket
        }
        // #1022, subject grain. REF FIRST, THEN NAME. The ref is exact and stable for the 472
        // 470 opaque upstream record ids; the name catches the 21 name-derived refs, which ARE the
        // display name reduced to alphanumerics and are re-minted when it changes — including two
        // that wear a `rec_` prefix and so look stable. Same `-1`
        // sentinel and for the same reason: a subject that has left the vocabulary must match
        // NOTHING, because falling back to `nil` reads as "no subject filter" and would widen a
        // saved search to the whole corpus under a name promising one subject.
        let resolvedSubject: Int?
        if let ref = parameters.subjectRef {
            let index = pipeline.resources.documentSubjects()
            resolvedSubject = index?.subjectPosition(forRef: ref)
                ?? parameters.subjectName.flatMap { index?.subjectPosition(forName: $0) }
                ?? -1
        } else {
            resolvedSubject = nil
        }
        return SearchSQLFilters(
            volumeIds: parameters.volumeIds,
            documentIds: parameters.documentIds,
            subjectBucket: resolvedBucket,
            subjectRef: resolvedSubject,
            excludeDocumentIds: parameters.excludeDocumentIds,
            dateRange: parameters.dateRange,
            yearKeys: parameters.yearKeys,
            includeFrontMatter: parameters.includeFrontMatter,
            personRef: parameters.personRef,
            personRollupId: parameters.personRollupId,
            subjectTagIds: parameters.subjectTagIds,
            userTagIds: parameters.userTagIds,
            documentTypeFilter: parameters.documentTypeFilter,
            exactTerms: Self.exactTerms(from: parameters),
            exactColumns: Self.exactColumns(for: parameters),
            userSource: userSource
        )
    }

    /// The words the exact-word post-filter requires: those marked `=` that every match must contain.
    ///
    /// Read from the same combined parse that builds the MATCH expression,
    /// `parsedQuery(for:columnPrefix:)`, so the two can never disagree about which terms were
    /// marked. This reads the unscoped parse, and `makeMatchExpressions` runs no scope that parse
    /// refuses, so no search runs whose marked terms this cannot read. Only typed words carry the
    /// mark; the structured fields never add one.
    ///
    /// Not every marked word. The SQL layer ANDs one filter per term over every result, so the parser
    /// reports a word only where every match must contain it through a marked operand — a required mark,
    /// or a mark in every `OR` alternative (`=cold war OR =cold fevers`) — and then every positive mark on
    /// it applies (`ParsedOperand.isExactApplied`, parser 6.5, D4). It ignores a mark wherever a match need
    /// not contain the word through one: when only one `OR` alternative marks it (`=cold OR war` keeps war
    /// documents without cold), on a word an excluded group leaves optional (`cold -(war -=korea)`), and
    /// beside the same word unmarked (`(=cold OR fevers) cold` keeps a document holding only colds and
    /// fevers, since the unmarked cold admits the stem). The rule is requirement, not position: excluding a
    /// group can make a mark apply, as in `NOT (war OR -=cold)`, which searches the literal cold without
    /// war. A mark on a prefix, or on a word the index splits into several terms (`=U.S.S.R.`), is always
    /// ignored. The structured parts can therefore take a term away — `=cold OR -korea` reports `cold` alone
    /// and nothing beside the restored prefix `viet`, which anchors the complement — and never add one.
    ///
    /// One term per word, and a word is what the filter reads (parser 6.6): capitalisation, the accents the
    /// filter folds (`café` and `cafe`, never letters such as `ø` or `ł`) and punctuation at either end of a mark do
    /// not make another word, so `=Cold war OR =cold. peace` marks
    /// cold in every alternative and reports `["Cold"]`, the spelling of the word's first applied mark, and
    /// `=Soviet =soviet` reports `["Soviet"]`. The filter folds the spelling itself, so each word is one
    /// filter whichever spelling is reported.
    static func exactTerms(from parameters: SearchParameters) -> [String] {
        parsedQuery(for: parameters).exactTerms
    }

    /// The `document_cache` columns an exact term may be satisfied by — the columns this
    /// query actually searched.
    ///
    /// Scope-dependent on purpose. With summaries off, a literal match inside a summary
    /// must not rescue a document: the query never looked there, so counting it would
    /// make the exact filter *broader* than the search it refines. The corpus columns
    /// come as a set of four because `renderExpression` never scopes the corpus
    /// expression to a subset of them.
    static func exactColumns(for parameters: SearchParameters) -> [String] {
        var columns: [String] = []
        if parameters.includeDocumentText {
            columns += ["header", "dateline", "source_note", "body_text"]
        }
        if parameters.includeSummaries { columns.append("summary_text") }
        if parameters.includeNotes { columns.append("note_text") }
        return columns
    }

    /// Splits a space-separated tag-ID string into an array. Empty/nil → `[]`.
    private static func splitTagIds(_ raw: String?) -> [String] {
        guard let raw, !raw.isEmpty else { return [] }
        return raw.split(separator: " ").map(String.init)
    }

    // MARK: - Concordance (R-3b)

    /// Builds a keyword-in-context concordance for the given results.
    ///
    /// ## Why this takes results rather than parameters
    /// It concordances **exactly the rows on screen**. Passing parameters and re-running the search
    /// would let the concordance and the list disagree about what they are showing, and passing the
    /// whole retained set would fetch body text for up to 15,000 documents — tens of megabytes, for a
    /// view showing twenty lines. The caller hands over its displayed page.
    ///
    /// ## Why body text is fetched here and not carried on `SearchResult`
    /// `SearchResult` deliberately has no `bodyText`. The view models retain up to 15,000 results,
    /// so a body per result would be a permanent memory cost paid by every search,
    /// for a mode most searches never open — the same mistake the occurrence measure made and had to
    /// undo. One keyed fetch for the visible page instead.
    ///
    /// ## Its lines are what the search found (row L185)
    /// One for each place in a document's text where the search counts its words, by the matcher the passages in the list and
    /// Collocates use (``KeywordMatcher``). So a phrase has one line, whole, and a word marked `=`, one with a `*` or a hyphen
    /// and one typed without its accent have theirs, where until then each word of the search was looked for as it was typed.
    ///
    /// - Parameters:
    ///   - results: the displayed page, in display order.
    ///   - parameters: the executed query, for what it looks for (``keywordAnchors(from:)``).
    ///   - radius: context characters either side of each match.
    /// - Returns: lines in the order the results were given, plus the number of occurrences the
    ///   per-document bound dropped. A document contributes no line when only the reader's own note or summary found it.
    public func concordance(
        for results: [SearchResult],
        parameters: SearchParameters,
        radius: Int = 60
    ) async throws -> ConcordanceResult {
        let matcher = KeywordMatcher(Self.keywordAnchors(from: parameters))
        guard !results.isEmpty, !matcher.anchors.isEmpty else {
            return ConcordanceResult(lines: [], omittedCount: 0, documentsWithoutLines: 0)
        }
        let keys = results.map {
            WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId)
        }
        let bodies = try await asking { try await $0.documentBodyTextsByKey(forKeys: keys) }

        var lines: [KWICLine] = []
        var omitted = 0
        var documentsWithoutLines = 0
        for result in results {
            // A document whose volume has been removed since the search ran has no text here to look in, so nothing is said of it.
            guard let body = bodies["\(result.volumeId)/\(result.documentId)"] else { continue }
            let scan = KWICBuilder.build(body: body, of: result, matcher: matcher, radius: radius)
            if scan.lines.isEmpty { documentsWithoutLines += 1 }
            lines.append(contentsOf: scan.lines)
            omitted += scan.omittedCount
        }
        return ConcordanceResult(lines: lines, omittedCount: omitted,
                                 documentsWithoutLines: documentsWithoutLines)
    }

    // MARK: - Facets (R-1)

    /// A search's results broken down by `request`'s sections, as the facet panel shows them.
    ///
    /// A keyword search's facets describe its whole match (decision R-1-2), through the MATCH
    /// expressions and filters the search itself runs, so the panel and the list count one set. A
    /// meaning search has no MATCH, so its facets describe `documentKeys`, the results it ranked,
    /// and no expression is built: asking for one from the typed text is how the keyword reading of
    /// a meaning search leaked into these counts (#1193). Both routes run the same aggregation,
    /// `IndexingPipeline.resultSetFacets`.
    ///
    /// - Parameters:
    ///   - parameters: the search that ran.
    ///   - request: the sections to compute, and their row ceiling.
    ///   - documentKeys: the results to describe when no keyword match produced them, such as a
    ///     meaning search's; `nil` for a keyword search.
    /// - Throws: `FTS5Error.emptyQuery` when a keyword search has neither text to match nor a
    ///   filter to run alone, as ``matchExpressions(for:)`` does.
    public func resultSetFacets(
        parameters: SearchParameters,
        request: FacetRequest,
        documentKeys: [(volumeId: String, documentId: String)]? = nil
    ) async throws -> ResultSetFacets {
        let expressions = documentKeys == nil
            ? try makeMatchExpressions(from: parameters)
            : (corpus: nil, userContent: nil)
        let filters = documentKeys == nil ? makeFilters(from: parameters) : SearchSQLFilters()
        return try await asking {
            try await $0.resultSetFacets(corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
                                         filters: filters, request: request, documentKeys: documentKeys)
        }
    }

    /// How many documents of a search's results carry each of `tagIds`, as the filter sheet's My Tags
    /// toggles count them (`IndexingPipeline.userTagCounts`), with the tags read from `userSource` (S17a).
    ///
    /// The filter sheet's two routes, as `SearchViewModel.loadUserTagCounts` takes them: a keyword search
    /// counts over its whole match, through the expressions and filters the search runs; a meaning
    /// search over `documentKeys`, the results it ranked, already filtered, with no expression built.
    ///
    /// - Parameters:
    ///   - parameters: The search that ran.
    ///   - tagIds: The tags to count, each a `UserTag.id.uuidString`; a tag no document of the results
    ///     carries is absent from the answer.
    ///   - documentKeys: The results to count over when no keyword match produced them; `nil` for a
    ///     keyword search.
    /// - Returns: Counts keyed by the tag ids as given.
    /// - Throws: `FTS5Error.emptyQuery` when a keyword search has neither text to match nor a filter to
    ///   run alone, as ``matchExpressions(for:)`` does.
    public func userTagCounts(
        parameters: SearchParameters,
        tagIds: [String],
        documentKeys: [(volumeId: String, documentId: String)]? = nil
    ) async throws -> [String: Int] {
        guard let documentKeys else {
            let expressions = try makeMatchExpressions(from: parameters)
            let filters = makeFilters(from: parameters)
            return try await asking {
                try await $0.userTagCounts(corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
                                           filters: filters, tagIds: tagIds)
            }
        }
        let filters = SearchSQLFilters(userSource: userSource)
        return try await asking {
            try await $0.userTagCounts(corpusMatch: nil, userContentMatch: nil, filters: filters, tagIds: tagIds,
                                       documentKeys: documentKeys)
        }
    }

    // MARK: - What a search looks for

    /// What the search looks for, as the index reads it, in the order typed and each once: what the passages in its list, its
    /// concordance and Collocates find it by (``KeywordMatcher``).
    ///
    /// Read from the parse the search itself runs (``parsedQuery(for:columnPrefix:)``), so that no term can be one thing to the
    /// search and another here. A phrase is one of these, and so are words near one another. What the search leaves out is none
    /// of them: a word, a phrase or a group after a minus sign or `NOT`. Nor is a word that's only a mark, or an operator with
    /// nothing to join, which the search reads as a word.
    ///
    /// Until row L185 the words were taken from the typed text by its spaces, so that each word of a phrase stood alone,
    /// `"war and peace"` lost its *and*, and `blockade -"naval quarantine"` marked the *quarantine* it leaves out.
    ///
    /// - Parameter parameters: The search.
    /// - Returns: The anchors; none for a search of filters alone.
    nonisolated static func keywordAnchors(from parameters: SearchParameters) -> [KeywordAnchor] {
        var anchors: [KeywordAnchor] = []
        for operand in parsedQuery(for: parameters).operands where !operand.isNegated {
            if let anchor = KeywordAnchor(operand), !anchors.contains(anchor) { anchors.append(anchor) }
        }
        return anchors
    }

    /// The words the search looks for as they were typed, those of its phrases among them, without what it leaves out: what
    /// Collocates keeps out of its ranking, since a word of the search's own says nothing about what stands near it.
    ///
    /// - Parameter parameters: The search.
    /// - Returns: The words, in the order typed.
    nonisolated static func searchedWords(from parameters: SearchParameters) -> [String] {
        parsedQuery(for: parameters).operands.filter { !$0.isNegated }
            .flatMap { FTS5MatchExpression.terms(in: $0.rendered).flatMap(\.words) }
    }

    /// A row's snippet where the reader's own words found it and the document's did not: "In your note: …" or "In its
    /// summary: …", and the passage with its match marked, cut as a document's is (row L172, the owner's answer 823).
    ///
    /// The label is part of the snippet, so that wherever a snippet is drawn or read aloud these words never pass for the
    /// document's. Where both match, the note's passage is the one shown. A text the search did not look in, its Notes or
    /// Summaries turned off, is not one it found.
    ///
    /// - Parameters:
    ///   - texts: The reader's texts for the document.
    ///   - parameters: The search, for where it looked.
    ///   - stemTiers: Its words, most telling first.
    /// - Returns: The snippet, or `nil` where neither text holds a word as the scan reads it.
    nonisolated static func ownTextSnippet(_ texts: IndexingPipeline.OwnTexts, in parameters: SearchParameters,
                                           stemTiers: [[KeywordAnchor]]) -> String? {
        func passage(_ text: String?) -> String? {
            // A note keeps its line breaks, and a document's passage is one run of text.
            text.flatMap { makeContextSnippet(body: ProseSnippet.collapse($0), stemTiers: stemTiers) }
        }
        if parameters.includeNotes, let note = passage(texts.note) {
            return String(format: String(localized: "search.result.inYourNote %@", defaultValue: "In your note: %@"), note)
        }
        if parameters.includeSummaries, let summary = passage(texts.summary) {
            return String(format: String(localized: "search.result.inItsSummary %@", defaultValue: "In its summary: %@"),
                          summary)
        }
        return nil
    }

    /// Builds a minimal fallback snippet from a header and dateline string.
    ///
    /// Used when the body holds nothing the query looks for (the match was in a reader's text
    /// kept apart from the index). Showing the header and dateline is preferable to an
    /// empty snippet row. A match in the body's own heading, source note or dateline is a
    /// body match, and gets the opening prose instead (``keywordSnippet(body:header:dateline:sourceNote:stemmedTerms:)``).
    private func headerFallbackSnippet(header: String, dateline: String?) -> String {
        [header, dateline]
            .compactMap { s in (s?.isEmpty == false) ? s : nil }
            .joined(separator: " · ")
    }

    // MARK: - The keyword window (A10b)

    /// How many characters a keyword row's window keeps before the match: about five words
    /// (plan of record decision 74), taken back to the start of the word they reach.
    nonisolated static let keywordLead = 30

    /// How many characters a keyword row's window keeps after the match: enough that the UI's
    /// adjustable `.lineLimit` fills ten lines on the widest row (#189-C), about 1,800 characters on
    /// an iPad Pro in landscape; the visible length is clamped at render time.
    nonisolated static let keywordTrail = 2_000

    /// Words that say nothing about a document on their own: articles, auxiliaries, pronouns,
    /// prepositions and conjunctions, and the question words a question typed as keywords opens with
    /// (#1760). As Porter stems, as a query's words are compared.
    ///
    /// A keyword row's window does not start at one of them while the query has another word
    /// (``keywordAnchorTiers(_:)``). *May* is not among them, since it is a month in this corpus as
    /// often as a verb.
    nonisolated static let functionWordStems: Set<String> = Set("""
        a about above after again against all also am an and any are as at be because been before being below \
        between both but by can could did do does doing done down during each either few for from further had has \
        have having he her here hers herself him himself his how i if in into is it its itself me more most my \
        myself neither no nor not of off on once only or other our ours out over own same she should so some such \
        than that the their theirs them themselves then there these they this those through to too under until up \
        upon us very was we were what when where whether which while who whom whose why will with within without \
        would yet you your yours
        """.split(whereSeparator: \.isWhitespace).map { PorterStemmer.stem(String($0)) })

    /// The query's words in the order a keyword row's window prefers them (#1760): the rarest across
    /// the index first, by how many of its documents hold each (`IndexingPipeline.documentFrequencies
    /// (ofIndexTerms:)`), words held by as many documents together, in the order typed; and none of
    /// ``functionWordStems`` while the query has another word. A word the index splits is as rare as its
    /// rarest part.
    ///
    /// A question typed as keywords, *Why did the Marshall Plan happen?*, matches documents holding
    /// every one of its words, and A10b's window started at the first of them in the prose, which was
    /// *the* in nearly every row, so *the* was the word each row drew in bold. Ranked, the window
    /// starts at *Marshall*: on build 1861's full index, 13,067 documents hold it, and 318,650 hold *the*.
    /// Rarity alone ranks *why* (21,021) above *plan* (67,090), so a row whose prose lacks *Marshall*
    /// and *happen* would start at *why*; the function words are therefore set aside, and a row whose
    /// prose holds none of the other words starts as a row whose words are only in its own fields does.
    ///
    /// A stem the vocabulary does not hold is held as rare as any: a word no document holds cannot
    /// anchor a window. Where the vocabulary cannot be read, every stem is one tier, A10b's rule.
    ///
    /// - Parameter anchors: The query's positive terms as the index reads them (``keywordAnchors(from:)``).
    /// - Returns: The tiers, most telling first; one tier for a query of one word.
    func keywordAnchorTiers(_ anchors: [KeywordAnchor]) async -> [[KeywordAnchor]] {
        var unique: [KeywordAnchor] = []
        for anchor in anchors where !anchor.stems.contains("") && !unique.contains(anchor) { unique.append(anchor) }
        let telling = unique.filter { !$0.isFunctionWord }
        let anchoring = telling.isEmpty ? unique : telling
        guard anchoring.count > 1 else { return anchoring.isEmpty ? [] : [anchoring] }
        let terms = anchoring.flatMap(\.stems)
        guard let held = try? await asking({ try await $0.documentFrequencies(ofIndexTerms: terms) }) else { return [anchoring] }
        let frequency = { (anchor: KeywordAnchor) in anchor.stems.map { held[$0] ?? 0 }.min() ?? 0 }
        var tiers: [[KeywordAnchor]] = []
        var tierFrequency: Int?
        // `sorted` is not stable, so the order typed is compared too.
        let ranked = anchoring.enumerated().map { (offset: $0.offset, anchor: $0.element, frequency: frequency($0.element)) }
            .sorted { $0.frequency != $1.frequency ? $0.frequency < $1.frequency : $0.offset < $1.offset }
        for entry in ranked {
            if entry.frequency == tierFrequency, !tiers.isEmpty {
                tiers[tiers.count - 1].append(entry.anchor)
            } else {
                tiers.append([entry.anchor])
                tierFrequency = entry.frequency
            }
        }
        return tiers
    }

    /// A keyword row's snippet (A10b, plan of record decision 74): the window around the first place in the document's own prose,
    /// after its heading, source note and dateline, where what the query looks for stands. A search row draws the heading and
    /// the dateline, and the source note's classification as a chip; the Add Documents sheet prints the source note whole.
    ///
    /// - **The prose** starts where `ProseSnippet.proseStart(in:header:dateline:sourceNote:)` puts
    ///   it, the strip a Meaning row's snippet is cut by. A body that is only its boilerplate is read
    ///   whole, as the Meaning snippet's fallback reads it.
    /// - **The match** is the prose's first of the most telling tier it holds (#1760): the rarest
    ///   of the query's words across the index, leaving aside *the*, *of*, *why* and their kind while
    ///   the query has another word (``keywordAnchorTiers(_:)``), where A10b took the first word of any,
    ///   so that a question typed as keywords no longer marks *the*. It's a match as the index counts one
    ///   (``KeywordMatcher``): a phrase is marked whole, where it stands (row L185; until then the window started at one of
    ///   its words, which could stand elsewhere), and a word is found inside a hyphenated one too, where the prose never has
    ///   it by itself (L172).
    /// - **The window** is ``makeContextSnippet(body:stemTiers:from:before:after:)``'s:
    ///   ``keywordLead`` characters before the match, back to a space, and ``keywordTrail`` after it.
    /// - **A row whose only match is in those fields** gets the opening prose, ``keywordTrail``
    ///   characters of it with no word marked, as a Meaning row does. A word in the heading or the
    ///   dateline is drawn there; one only in the source note, or in the line the strip takes with the
    ///   dateline, is drawn nowhere on a search row. Over the twelve topical searches of
    ///   `Planning/Keyword-Snippet-Assessment-2026-10-20.md`, 1.1% of the top 1,000 rows and none of
    ///   the top 100; over archival ones, many more ("Whitman File": 52 of its top 100, 50 of them by
    ///   the source note; plan of record §6g). A phrase that starts in those fields and ends in the prose is shown from its
    ///   start.
    /// - **A row with no match in its body**, an empty body, or a query with no positive term gets
    ///   `nil`: the caller shows the heading and dateline again (`headerFallbackSnippet`).
    ///
    /// - Parameters:
    ///   - body: The unstemmed, plain-text document body.
    ///   - header: The document's header, as the row shows it.
    ///   - dateline: The row's dateline, when present.
    ///   - sourceNote: The document's stored source note, when present.
    ///   - stemTiers: The query's words as the index reads them, in tiers, the most telling first.
    /// - Returns: The snippet, with the match between `<b>` and `</b>` when it is in the prose.
    nonisolated static func keywordSnippet(
        body: String,
        header: String,
        dateline: String?,
        sourceNote: String?,
        stemTiers: [[KeywordAnchor]]
    ) -> String? {
        guard !body.isEmpty, stemTiers.contains(where: { !$0.isEmpty }) else { return nil }
        var body = body
        body.makeContiguousUTF8()
        let opening = ProseSnippet.proseStart(
            in: Array(body), header: header, dateline: dateline, sourceNote: sourceNote) ?? 0
        let proseStart = body.index(body.startIndex, offsetBy: opening)
        let prose = body.utf8.distance(from: body.startIndex, to: proseStart)
        let matcher = KeywordMatcher(stemTiers.flatMap { $0 })
        let found = body.withUTF8 { text in
            matcher.passage(in: text, from: prose, tiers: Self.tiers(of: stemTiers), heading: matcher.readsPhrases
                ? PhraseAcrossHeading.headingWords(in: text, header: header, sourceNote: sourceNote, dateline: dateline) : nil)
        }
        switch found {
        case .match(let bytes):
            let match = Self.characters(of: bytes, in: body)
            return window(in: body, around: match, from: min(proseStart, match.lowerBound), before: keywordLead,
                          after: keywordTrail)
        case .beforeTheProse:
            // A match only in the fields the row draws: the prose's opening, unmarked.
            var end = body.index(proseStart, offsetBy: keywordTrail, limitedBy: body.endIndex) ?? body.endIndex
            while end < body.endIndex, body[end].isLetter { end = body.index(after: end) }
            return String(body[proseStart..<end]) + (end < body.endIndex ? " …" : "")
        case nil:
            return nil
        }
    }

    /// Each anchor's tier in `stemTiers`, 0 the most telling, in the order the tiers list them.
    nonisolated private static func tiers(of stemTiers: [[KeywordAnchor]]) -> [Int] {
        stemTiers.enumerated().flatMap { tier, anchors in anchors.map { _ in tier } }
    }

    /// The characters of `body` at `bytes` of its UTF-8.
    nonisolated private static func characters(of bytes: Range<Int>, in body: String) -> Range<String.Index> {
        let start = body.utf8.index(body.startIndex, offsetBy: bytes.lowerBound)
        return start..<body.utf8.index(start, offsetBy: bytes.count)
    }

    /// ``keywordSnippet(body:header:dateline:sourceNote:stemTiers:)`` with every stem in one tier: the
    /// window at the prose's first word that any of them matches, A10b's rule.
    nonisolated static func keywordSnippet(
        body: String,
        header: String,
        dateline: String?,
        sourceNote: String?,
        stemmedTerms: [String]
    ) -> String? {
        keywordSnippet(body: body, header: header, dateline: dateline, sourceNote: sourceNote,
                       stemTiers: [stemmedTerms.map { .stem($0) }])
    }

    /// Builds a `<b>…</b>`-marked context snippet from a document body string.
    ///
    /// The first match from `start` on of the best tier of `stemTiers` that the body holds (``KeywordMatcher/passage(in:from:tiers:heading:)``)
    /// is wrapped in `<b>…</b>`, with about `before` characters ahead of it and `after` behind it (#1760: with one tier, the
    /// first match of any). Ahead, the window goes back to a space, so that it opens on a whole word ("Bonn’s",
    /// not its "s"), and never before `start`; behind, it goes on to the end of the word it reaches.
    /// "… " opens a window that starts after `start`, and " …" ends one that stops before the body does.
    ///
    /// Returns `nil` if nothing in `body` from `start` on is what the query looks for.
    ///
    /// - Parameters:
    ///   - body: The unstemmed, plain-text document body to search.
    ///   - stemTiers: The query's words as the index reads them, in tiers, the most telling first.
    ///   - start: Where the scan and the window may begin, in characters: a keyword row passes where
    ///     its prose starts (``keywordSnippet(body:header:dateline:sourceNote:stemTiers:)``).
    ///   - before: About how many characters to keep ahead of the match.
    ///   - after: About how many characters to keep behind it. A keyword row keeps ``keywordTrail``,
    ///     so the result string can fill up to the 10-line maximum the UI's adjustable `.lineLimit`
    ///     may request (#189-C); the visible length is clamped at render time.
    nonisolated static func makeContextSnippet(
        body: String,
        stemTiers: [[KeywordAnchor]],
        from start: Int = 0,
        before: Int = keywordLead,
        after: Int = keywordTrail
    ) -> String? {
        guard !body.isEmpty, stemTiers.contains(where: { !$0.isEmpty }) else { return nil }
        // What stands before `start` is no part of the text here, so a word it falls inside starts there.
        var text = start > 0 ? String(body.dropFirst(start)) : body
        let matcher = KeywordMatcher(stemTiers.flatMap { $0 })
        guard case .match(let bytes) = text.withUTF8({
            matcher.passage(in: $0, from: 0, tiers: Self.tiers(of: stemTiers), heading: nil)
        }) else { return nil }
        return window(in: text, around: Self.characters(of: bytes, in: text), from: text.startIndex, before: before,
                      after: after)
    }

    /// ``makeContextSnippet(body:stemTiers:from:before:after:)`` with every stem in one tier: the window
    /// at the first word that any of `stemmedTerms` matches.
    nonisolated static func makeContextSnippet(
        body: String,
        stemmedTerms: [String],
        from start: Int = 0,
        before: Int = keywordLead,
        after: Int = keywordTrail
    ) -> String? {
        makeContextSnippet(body: body, stemTiers: [stemmedTerms.map { .stem($0) }], from: start, before: before,
                           after: after)
    }

    /// The window ``makeContextSnippet(body:stemTiers:from:before:after:)`` describes, around a
    /// match already found.
    nonisolated private static func window(
        in body: String,
        around match: Range<String.Index>,
        from start: String.Index,
        before: Int,
        after: Int
    ) -> String {
        // Back to a space, not only across letters: a 30-character lead otherwise opens "… s 3463"
        // on "Bonn’s 3463", whose apostrophe is not a letter.
        var low = body.index(match.lowerBound, offsetBy: -before, limitedBy: start) ?? start
        while low > start, !body[body.index(before: low)].isWhitespace { low = body.index(before: low) }
        var high = body.index(match.upperBound, offsetBy: after, limitedBy: body.endIndex) ?? body.endIndex
        while high < body.endIndex, body[high].isLetter { high = body.index(after: high) }
        var out = low > start ? "… " : ""
        out += body[low..<match.lowerBound]
        out += "<b>" + body[match] + "</b>"
        out += body[match.upperBound..<high]
        if high < body.endIndex { out += " …" }
        return out
    }
}
