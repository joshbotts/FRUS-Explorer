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
// And SourceNoteKit, for the note a neighbour is looked for by.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - IndexWithEverything

/// A small index with a row in every table the app reads, made by the pipeline and filled by hand, for the tests that ask what
/// each read answers once its table can't be read (row L210).
///
/// By hand, because a volume's file that gives a row to every table is a long one, and what the tables hold isn't in question
/// here: only whether a read that loses its rows says so.
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
enum IndexWithEverything {

    /// The reader's one tag, on the first document.
    static let tag = "7C9E6679-7425-40DE-944B-E07FC1F90AE7"

    /// Makes the index in `dir` and gives its file, with nothing left in its write-ahead log.
    static func make(in dir: URL) throws -> URL {
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let made = dir.appendingPathComponent("made.db")
        // The schema is made as the two open.
        let store = try FTS5Store(databaseURL: made)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: made, volumesDirectory: volumes)
        withExtendedLifetime(pipeline) {}
        try run(rows, in: made)
        let index = dir.appendingPathComponent("frus.db")
        try DamagedIndexFile.make(from: made, at: index, ruining: nil)
        return index
    }

    /// Runs `sql` over the index at `url`, through a connection of its own.
    static func run(_ sql: String, in url: URL) throws {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        try #require(sqlite3_open(url.path, &db) == SQLITE_OK)
        try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "\(String(cString: sqlite3_errmsg(db)))")
    }

    /// Three volumes: `v1` and `v2`, whose last passes finished, and `v3`, whose was cut short.
    private static let rows = """
        INSERT INTO document_cache (volume_id, document_id, document_number, header, dateline, source_note, body_text,
                                    user_tag_ids, summary_text, note_text, is_editorial_note, is_front_matter, document_order) VALUES
         ('v1', 'sources', NULL, 'Sources', NULL, NULL, 'A list of sources.', NULL, NULL, NULL, 0, 1, 1),
         ('v1', 'd1', '1', '1. Telegram From the Embassy in Germany', 'Bonn, March 2, 1970.', 'Source: 611.61/1–2450.',
          'The Ambassador discussed Berlin with Kissinger.', '\(tag)', 'A summary of Berlin.', 'A note on Berlin.', 0, 0, 2),
         ('v1', 'd2', '2', '2. Editorial Note', 'Washington, undated.', 'Source: Lot 64 D 199.', 'A note on Berlin.', NULL, NULL,
          NULL, 1, 0, 3),
         ('v2', 'd1', '1', '1. Memorandum of Conversation', 'Washington, April 1, 1970.', 'Source: 611.61/2–1250.',
          'Talks on Berlin.', NULL, NULL, NULL, 0, 0, 1),
         ('v2', 'd2', '2', '2. Letter', 'Paris, April 2, 1970.', 'Source: Lot 64 D 199.', 'A letter.', NULL, NULL, NULL, 0, 0, 2),
         ('v3', 'd1', '1', '1. Letter', NULL, NULL, 'Its pass was cut short.', NULL, NULL, NULL, 0, 0, 1);
        INSERT INTO document_dates (volume_id, document_id, date_iso, date_iso_max, date_precision) VALUES
         ('v1', 'd1', '1970-03-02', '1970-03-02', 'day'), ('v1', 'd2', '1970-03-03', '1970-03-03', 'day'),
         ('v2', 'd1', '1970-04-01', '1970-04-01', 'day'), ('v2', 'd2', '1970-04-02', '1970-04-02', 'day');
        INSERT INTO volume_structures VALUES ('v1', '{"volumeId":"v1","sections":[]}', 'aa', 10),
                                             ('v2', '{"volumeId":"v2","sections":[]}', 'bb', 20);
        INSERT INTO document_sources (volume_id, document_id, repository, record_group, lot_file, lot_file_norm, series_name,
                                      citation_era, raw_text, classification, decimal_class) VALUES
         ('v1', 'd1', 'National Archives', '59', NULL, NULL, '611.61/1-2450', 'decimal', '611.61/1–2450.', 'Secret', '611.61'),
         ('v2', 'd1', 'National Archives', '59', NULL, NULL, '611.61/2-1250', 'decimal', '611.61/2–1250.', 'Secret', '611.61'),
         ('v1', 'd2', 'National Archives', '59', 'Lot 64 D 199', '64D199', 'Office Files', 'lot_file', 'Lot 64 D 199.', NULL, NULL),
         ('v2', 'd2', 'National Archives', '59', 'Lot 64 D 199', '64D199', 'Office Files', 'lot_file', 'Lot 64 D 199.', NULL, NULL);
        INSERT INTO volume_sources (volume_id, repository, entry_text, sort_order) VALUES ('v1', 'National Archives', 'Central Files', 1);
        INSERT INTO external_citations (volume_id, document_id, note_ordinal, note_label, citation_index, anchor, repository,
                                        collection, lot_file, lot_file_norm, raw_text) VALUES
         ('v1', 'd1', 1, '2', 0, 'lot', 'National Archives', 'Office Files', 'Lot 64 D 199', '64D199', 'Lot 64 D 199');
        INSERT INTO document_subject_volumes VALUES ('v1', 'the vocabulary');
        INSERT INTO document_revisions (volume_id, document_id, content_hash, body_hash, changed_at, change_kind, reviewed_at) VALUES
         ('v1', 'd1', 'h1', 'b1', '2026-12-01T00:00:00Z', 'body', NULL),
         ('v1', 'd2', 'h2', 'b2', '2026-12-01T00:00:00Z', 'apparatus', '2026-12-02T00:00:00Z'),
         ('v1', 'd9', 'h9', 'b9', '2026-12-01T00:00:00Z', 'vanished', NULL),
         ('v2', 'd1', 'h3', 'b3', '2026-12-03T00:00:00Z', 'added', NULL);
        INSERT INTO persons (volume_id, ref, name, description) VALUES
         ('v1', 'p1', 'Kissinger, Henry A.', 'Assistant to the President'), ('v1', 'p2', 'Nixon, Richard M.', 'President'),
         ('v2', 'p9', 'Kissinger, Henry', 'Assistant to the President');
        INSERT INTO person_mentions (volume_id, document_id, person_ref) VALUES
         ('v1', 'd1', 'p1'), ('v1', 'd1', 'p2'), ('v1', 'd2', 'p1'), ('v2', 'd1', 'p9');
        INSERT INTO person_rollup (rollup_id, namekey, canonical_name, mention_count) VALUES
         (1, 'kissinger henry a', 'Kissinger, Henry A.', 3), (2, 'nixon richard m', 'Nixon, Richard M.', 1);
        INSERT INTO person_rollup_member VALUES ('v1', 'p1', 1), ('v2', 'p9', 1), ('v1', 'p2', 2);
        INSERT INTO person_cluster_candidate VALUES (1, 2, 'the same office');
        INSERT INTO terms VALUES ('v1', 't1', 'NSC', 'National Security Council');
        INSERT INTO term_mentions VALUES ('v1', 'd1', 't1', 1);
        INSERT INTO page_ranges (volume_id, document_id, section_id, page_number_type, page_number_int, page_number_raw, is_start) VALUES
         ('v1', 'sources', '', 'roman', 3, 'III', 1), ('v1', 'd1', '', 'arabic', 1, '1', 1), ('v1', 'd1', '', 'arabic', 2, '2', 0),
         ('v1', 'd2', '', 'arabic', 3, '3', 1);
        INSERT INTO division_start_pages VALUES ('v1', 'index', 1, 'arabic', 315, '315');
        INSERT INTO page_break_holders VALUES ('v1', 1, 'pg_316', 'index', 'arabic', 316, '316'),
                                              ('v1', 2, 'pg-seq-1-chart-1', 'd1', 'unparseable', NULL, 'Chart 1');
        """
}

// MARK: - UnreadIndexTests

/// Every read of the index says so when it fails (row L210).
///
/// ## What broke
/// Each read stepped its statement for as long as a step gave a row, and took every other result for the end. So a page that
/// can't be read, or a disk that fails, made a volume with no documents, a person nobody mentions, a day on which nothing
/// happened: a screen said so, and a pass went on by it. `CrossReferenceStore` alone had been put right (#2083).
///
/// ## What these drive
/// For each read, a copy of ``IndexWithEverything`` with that read's table ruined, its indexes with it, opened as a host opens
/// an index to read it. Over the sound index each read must find something, so that none passes for having had nothing to lose;
/// over the ruined one it must throw SQLite's own error, with the code a log needs.
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
@Suite("FRUSCoreKit — a read of the index that fails says so (L210)")
struct UnreadIndexTests {

    /// One question of one of the index's readers.
    private struct Question<Reader: Sendable>: Sendable {
        /// What asks it.
        let name: String
        /// The table that is ruined for it: one it can't answer without.
        let table: String
        /// Asks it, and says whether the answer holds anything.
        let ask: @Sendable (Reader) async throws -> Bool

        init(_ name: String, _ table: String, _ ask: @escaping @Sendable (Reader) async throws -> Bool) {
            self.name = name
            self.table = table
            self.ask = ask
        }
    }

    /// Asks each of `questions` over the sound index, which has to answer, and over one with its table ruined, which has to throw.
    private func check<Reader: Sendable>(_ questions: [Question<Reader>], opening open: (URL) throws -> Reader) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("unread-index-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let index = try IndexWithEverything.make(in: dir)
        let whole = try open(index)
        for question in questions {
            do {
                let found = try await question.ask(whole)
                #expect(found, "\(question.name) finds nothing in the sound index, so it has nothing to lose")
            } catch {
                Issue.record("\(question.name) fails over the sound index: \(error)")
                continue
            }
            let ruined = dir.appendingPathComponent("\(UUID().uuidString).db")
            defer { try? FileManager.default.removeItem(at: ruined) }
            try DamagedIndexFile.make(from: index, at: ruined, ruining: question.table, withItsIndexes: true)
            do {
                let found = try await question.ask(try open(ruined))
                Issue.record("\(question.name) can't read \(question.table), and \(found ? "gives a part of it" : "says there is nothing")")
            } catch {
                #expect(FailureCause.trace(of: error).hasPrefix("SQLite "), "\(question.name): the log gets \(FailureCause.trace(of: error))")
            }
        }
    }

    private static let documents = [(volumeId: "v1", documentId: "d1"), (volumeId: "v1", documentId: "d2")]
    private static let keys = documents.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
    private static let spring = DateRange(earliest: "1970-01-01", latest: "1970-12-31")

    // MARK: The pipeline's reads

    @Test("The pipeline's reads of a volume's documents and of what a pass left")
    func documents() async throws {
        try await check([
            Question("documentsWithNoteText", "document_cache") { try !$0.documentsWithNoteText().isEmpty },
            Question("documentsWithUserTagIds", "document_cache") { try !$0.documentsWithUserTagIds().isEmpty },
            Question("currentUserTagIds", "document_cache") { try await !$0.currentUserTagIds(volumeId: "v1", documentId: "d1").isEmpty },
            Question("donatedDocuments", "document_cache") { try await !$0.donatedDocuments(afterRowId: 0, limit: 5).documents.isEmpty },
            Question("documents(forVolume:)", "document_cache") { try await !$0.documents(forVolume: "v1").isEmpty },
            Question("readingSequence", "document_cache") { try await !$0.readingSequence(forVolume: "v1").isEmpty },
            Question("document(forDocumentNumber:)", "document_cache") {
                try await $0.document(forDocumentNumber: "1", inVolume: "v1") != nil },
            Question("document(forDocumentId:)", "document_cache") { try await $0.document(forDocumentId: "d1", inVolume: "v1") != nil },
            Question("isVolumeIndexed", "document_cache") { try $0.isVolumeIndexed("v1") },
            Question("isStoreUnfinished, its documents", "document_cache") { try $0.isStoreUnfinished("v3") },
            Question("isStoreUnfinished, its record", "volume_structures") { try $0.isStoreUnfinished("v3") },
            Question("canShow, people", "persons") { try $0.canShow(.persons, of: "v1") },
            Question("canShow, sources", "volume_sources") { try $0.canShow(.sources, of: "v1") },
            Question("volumesWithUnfinishedStore, their documents", "document_cache") { try !$0.volumesWithUnfinishedStore().isEmpty },
            Question("volumesWithUnfinishedStore, their records", "volume_structures") { try !$0.volumesWithUnfinishedStore().isEmpty },
            Question("indexedVolumeFiles", "volume_structures") { try !$0.indexedVolumeFiles().isEmpty },
            Question("indexedVolumeFile", "volume_structures") { try $0.indexedVolumeFile(forVolumeId: "v1") != nil },
            Question("cachedVolumeStructure", "volume_structures") { try await $0.cachedVolumeStructure(forVolumeId: "v1") != nil },
            Question("allIndexedVolumeIds", "document_cache") { try $0.allIndexedVolumeIds().count == 3 },
            Question("documentSubjectDigests", "document_subject_volumes") { try !$0.documentSubjectDigests().isEmpty },
            Question("documentCacheCount", "document_cache") { try await $0.documentCacheCount() == 6 },
            Question("allDocumentKeys", "document_cache") { try await !$0.allDocumentKeys().isEmpty },
            Question("allDocumentRowidKeys", "document_cache") { try await !$0.allDocumentRowidKeys().isEmpty },
            Question("documentKeys(forUserTagId:)", "document_cache") {
                try await !$0.documentKeys(forUserTagId: IndexWithEverything.tag).isEmpty },
            Question("documentBodyTexts", "document_cache") { try await !$0.documentBodyTexts(forKeys: Self.keys).isEmpty },
            Question("documentBodyTextsByKey", "document_cache") { try await !$0.documentBodyTextsByKey(forKeys: Self.keys).isEmpty },
            Question("numberedPageKeys", "document_cache") { try await !$0.numberedPageKeys(among: Self.keys).isEmpty },
            Question("candidateRecords", "document_cache") {
                try await !$0.candidateRecords(forKeys: [DocumentKey(volumeId: "v1", documentId: "d1")]).isEmpty },
            Question("documentSnippets", "document_cache") { try await !$0.documentSnippets(forKeys: Self.documents).isEmpty },
            Question("semanticResultRows", "document_cache") { try await !$0.semanticResultRows(forKeys: Self.documents).isEmpty },
            Question("documentKeysMatchingFilters", "document_cache") {
                try await $0.documentKeysMatchingFilters(SearchSQLFilters(volumeIds: ["v1"]))?.isEmpty == false },
            Question("fetchDocumentBodyText", "document_cache") { try await $0.fetchDocumentBodyText(volumeId: "v1", documentId: "d1") != nil },
            Question("documentNumber", "document_cache") { try await $0.documentNumber(volumeId: "v1", documentId: "d1") != nil },
            Question("documentNumbersByKey", "document_cache") { try await !$0.documentNumbersByKey(Self.documents).isEmpty },
            Question("documentHeadingsByKey", "document_cache") { try await !$0.documentHeadingsByKey(Self.documents).isEmpty },
            Question("documentHeader", "document_cache") { try await $0.documentHeader(volumeId: "v1", documentId: "d1") != nil },
            Question("effectiveIsEditorialNote", "document_cache") {
                try await $0.effectiveIsEditorialNote(volumeId: "v1", documentId: "d2") != nil },
            Question("glossaryLookup", "terms") { try await !$0.glossaryLookup(query: "NSC").isEmpty },
        ] as [Question<IndexingPipeline>], opening: Self.pipeline)
    }

    @Test("The pipeline's reads of the documents' dates")
    func dates() async throws {
        try await check([
            Question("documentKeysInDateRange", "document_dates") {
                try await !$0.documentKeysInDateRange(Self.spring, limitToVolumeIds: nil).isEmpty },
            Question("documentsInDateRange", "document_dates") {
                try await !$0.documentsInDateRange(Self.spring, scopeVolumeIds: nil, ascending: true, limit: 10).isEmpty },
            Question("documentDatesInDateRange", "document_dates") { try await !$0.documentDatesInDateRange(Self.spring).isEmpty },
            Question("dateBucketCounts", "document_dates") {
                try await !$0.dateBucketCounts(Self.spring, bucket: .month, scopeVolumeIds: nil).isEmpty },
            Question("dateBucketVolumeCounts", "document_dates") {
                try await !$0.dateBucketVolumeCounts(Self.spring, bucket: .month, scopeVolumeIds: nil).isEmpty },
            Question("datesByDocumentKey", "document_dates") { try await !$0.datesByDocumentKey(Self.documents).isEmpty },
            Question("dateMetadataByDocumentKey", "document_dates") { try await !$0.dateMetadataByDocumentKey(Self.documents).isEmpty },
            Question("allDocumentDates", "document_dates") { try await !$0.allDocumentDates().isEmpty },
            Question("allDocumentKeysWithDates", "document_dates") { try await !$0.allDocumentKeysWithDates().isEmpty },
            Question("documentDates(for:)", "document_dates") { try await !$0.documentDates(for: Self.documents).isEmpty },
            Question("documentDay", "document_dates") { try await $0.documentDay(volumeId: "v1", documentId: "d1") != nil },
            Question("sourceExplorerFacts", "document_dates") { try await $0.sourceExplorerFacts(volumeId: "v1", documentId: "d1") != nil },
        ] as [Question<IndexingPipeline>], opening: Self.pipeline)
    }

    @Test("The pipeline's reads of where the documents are filed")
    func archives() async throws {
        let decimal = SourceNoteParser().parse("Source: Department of State, Central Files, 611.61/1–2450. Secret.")
        try await check([
            Question("documentSourcesByKey", "document_sources") { try await !$0.documentSourcesByKey(Self.documents).isEmpty },
            Question("storedClassification", "document_sources") { try await $0.storedClassification(volumeId: "v1", documentId: "d1") != nil },
            Question("fetchDocumentSourceNote", "document_cache") { try await $0.fetchDocumentSourceNote(volumeId: "v1", documentId: "d1") != nil },
            Question("archivalNeighborCounts, a lot", "document_sources") {
                try await $0.archivalNeighborCounts(forKeys: [.lotFile(norm: "64D199")]).values.contains { $0 > 0 } },
            Question("archivalNeighborCounts, a class", "document_sources") {
                try await $0.archivalNeighborCounts(forKeys: [.decimalClass(key: "611.61")]).values.contains { $0 > 0 } },
            Question("archivalNeighbors", "document_sources") {
                try await !$0.archivalNeighbors(forVolumeId: "v1", documentId: "d1").documents.isEmpty },
            Question("relatedDocuments(for:)", "document_sources") { try await !$0.relatedDocuments(for: decimal).documents.isEmpty },
            Question("collectionNeighbors, by its lot", "document_sources") {
                try await !$0.collectionNeighbors(lotFileNorm: "64D199", repository: nil, recordGroup: nil, names: []).documents.isEmpty },
            Question("collectionNeighbors, by its name", "document_sources") {
                try await !$0.collectionNeighbors(lotFileNorm: nil, repository: "National Archives", recordGroup: "59",
                                                  names: ["Office Files"]).documents.isEmpty },
            Question("localCollectionStats", "document_sources") {
                try await $0.localCollectionStats(lotFileNorm: "64D199", repository: nil, recordGroup: nil, names: []).documentCount > 0 },
            Question("archivalLibraryGroups", "document_sources") { try await !$0.archivalLibraryGroups().isEmpty },
            Question("archivalLibraryCollectionGroups", "document_sources") { try await !$0.archivalLibraryCollectionGroups().isEmpty },
            Question("volumeSources", "volume_sources") { try await !$0.volumeSources(forVolumeId: "v1").isEmpty },
            Question("externalCitations", "external_citations") { try await !$0.externalCitations(volumeId: "v1", documentId: "d1").isEmpty },
            Question("externalCitationsByKey", "external_citations") { try await !$0.externalCitationsByKey(Self.documents).isEmpty },
            Question("externalCitationStats", "external_citations") {
                try await $0.externalCitationStats(lotFileNorm: "64D199", repository: nil, collection: nil).documents > 0 },
            Question("externalCitationSparsity", "external_citations") { try await $0.externalCitationSparsity().documentsWithReferences > 0 },
        ] as [Question<IndexingPipeline>], opening: Self.pipeline)
    }

    @Test("The pipeline's reads of what an update changed, and of a volume's pages")
    func revisionsAndPages() async throws {
        try await check([
            Question("vanishedDocumentKeys", "document_revisions") { try await $0.vanishedDocumentKeys() == ["v1/d9"] },
            Question("reviewedDocumentRevisions", "document_revisions") { try await !$0.reviewedDocumentRevisions().isEmpty },
            Question("documentRevisions(forVolumeId:)", "document_revisions") { try await !$0.documentRevisions(forVolumeId: "v1").isEmpty },
            Question("unreviewedDocumentRevisions", "document_revisions") { try await !$0.unreviewedDocumentRevisions().isEmpty },
            Question("newDocuments", "document_revisions") { try await !$0.newDocuments().isEmpty },
            Question("documentRevision", "document_revisions") { try await $0.documentRevision(volumeId: "v1", documentId: "d1") != nil },
            Question("divisions(startingOn:)", "division_start_pages") {
                try await $0.divisions(startingOn: .arabic(315), inVolume: "v1") == ["index"] },
            Question("divisions(printing:)", "page_break_holders") {
                try await $0.divisions(printing: .arabic(316), inVolume: "v1") == ["index"] },
            Question("holder(ofPageBreak:)", "page_break_holders") {
                try await $0.holder(ofPageBreak: "pg-seq-1-chart-1", inVolume: "v1") == "d1" },
        ] as [Question<IndexingPipeline>], opening: Self.pipeline)
    }

    // MARK: The stores beside it

    @Test("The reads of the people")
    func people() async throws {
        try await check([
            Question("documents(volumeId:ref:)", "person_mentions") { try await !$0.documents(volumeId: "v1", ref: "p1").isEmpty },
            Question("personRefs", "person_mentions") { try await !$0.personRefs(forDocumentId: "d1", volumeId: "v1").isEmpty },
            Question("documentCount", "person_mentions") { try await $0.documentCount(volumeId: "v1", ref: "p1") > 0 },
            Question("rollupEntry", "person_rollup_member") { try await $0.rollupEntry(forVolumeId: "v1", ref: "p1") != nil },
            Question("documentKeys(forRollupId:)", "person_mentions") { try await !$0.documentKeys(forRollupId: 1).isEmpty },
            Question("volumeMentionCounts", "person_mentions") { try await !$0.volumeMentionCounts(forRollupId: 1).isEmpty },
            Question("rollupMentions", "person_mentions") { try await !$0.rollupMentions(forDocuments: Self.documents).isEmpty },
            Question("rollupMentionsWithRefs", "person_mentions") { try await !$0.rollupMentionsWithRefs(forDocuments: Self.documents).isEmpty },
            Question("candidates", "person_cluster_candidate") { try await !$0.candidates(forRollupId: 1).isEmpty },
            Question("members", "person_rollup_member") { try await !$0.members(forRollupId: 1).isEmpty },
            Question("rollupIdsWithCandidates", "person_cluster_candidate") { try await !$0.rollupIdsWithCandidates().isEmpty },
            Question("representativeMember", "person_rollup_member") { try await $0.representativeMember(forRollupId: 1) != nil },
            Question("mainEntries", "person_rollup_member") { try await !$0.mainEntries(of: [1]).isEmpty },
            Question("topPeopleByMentions", "person_mentions") {
                try await !$0.topPeopleByMentions(inYearRange: 1969...1971, limit: 5).isEmpty },
            Question("peopleMatchingName", "person_rollup") { try await !$0.peopleMatchingName("Kissinger").people.isEmpty },
            Question("spellings", "person_rollup") { try await $0.spellings().matching("Kissinger") != .found([:]) },
            Question("person(rollupId:)", "person_rollup") {
                try await $0.person(rollupId: 1, name: "Kissinger, Henry A.", anchor: nil) != nil },
            Question("people(withEntry:)", "person_rollup_member") { try await !$0.people(withEntry: "p1").isEmpty },
            Question("holdsPeople", "person_rollup") { try await $0.holdsPeople() },
            Question("datedDocumentsInTaggedVolumesByYear", "document_dates") { try await !$0.datedDocumentsInTaggedVolumesByYear().isEmpty },
            Question("mentioningDocumentTrajectories", "person_mentions") {
                try await $0.mentioningDocumentTrajectories(rollupIds: [1]).values.contains { !$0.isEmpty } },
            Question("topCoMentionedPeople", "person_mentions") { try await !$0.topCoMentionedPeople(forRollupId: 1, limit: 5).isEmpty },
            Question("coMentionEdges", "person_mentions") { try await !$0.coMentionEdges(amongRollupIds: [1, 2]).isEmpty },
            Question("coMentionTimeline", "person_mentions") { try await !$0.coMentionTimeline(rollupA: 1, rollupB: 2).isEmpty },
            Question("personName", "persons") { try await $0.personName(volumeId: "v1", ref: "p1") != nil },
            Question("person(forRef:)", "persons") { try await $0.person(forRef: "p1", volumeId: "v1") != nil },
            Question("allPersons", "persons") { try await !$0.allPersons(forVolumeId: "v1").isEmpty },
            Question("allPersonsSortedByName", "person_rollup") { try await !$0.allPersonsSortedByName().isEmpty },
            Question("allTerms", "terms") { try await !$0.allTerms(forVolumeId: "v1").isEmpty },
            Question("term(forRef:)", "terms") { try await $0.term(forRef: "t1", volumeId: "v1") != nil },
            Question("termsLinked(inDocument:)", "term_mentions") { try await !$0.termsLinked(inDocument: "d1", volumeId: "v1").isEmpty },
            Question("termsLinked(inDocuments:)", "term_mentions") { try await !$0.termsLinked(inDocuments: Self.documents).isEmpty },
        ] as [Question<PersonMentionStore>], opening: { try PersonMentionStore(readingDatabaseAt: $0) })
    }

    /// What a saved table of people asks for its last column: who they are, and where each volume prints its list of persons.
    private struct EntryAddresses: Sendable {
        let people: PersonMentionStore, volumes: IndexingPipeline

        /// Whether the person the fixture's documents name most has an address.
        func isFound() async throws -> Bool {
            try await !PersonAnalyticsExport.entryAddresses(of: [1], people: people, structures: volumes).isEmpty
        }
    }

    @Test("The reads of the addresses that a saved table of people ends with")
    func entryAddresses() async throws {
        try await check([
            Question("entryAddresses, the people", "person_rollup_member") { try await $0.isFound() },
            Question("entryAddresses, their volumes' lists", "volume_structures") { try await $0.isFound() },
        ] as [Question<EntryAddresses>], opening: {
            EntryAddresses(people: try PersonMentionStore(readingDatabaseAt: $0), volumes: try Self.pipeline(readingIndexAt: $0))
        })
    }

    @Test("The reads of a volume's pages")
    func pages() async throws {
        try await check([
            Question("documents(forPage:)", "page_ranges") { try await $0.documents(forPage: 1, inVolume: "v1") != nil },
            Question("document(forPage:)", "page_ranges") { try await $0.document(forPage: 1, inVolume: "v1") == "d1" },
            Question("citedDocumentFacts", "document_cache") { try await !$0.citedDocumentFacts(inVolume: "v1").isEmpty },
            Question("printedPages(forDocument:)", "page_ranges") { try await $0.printedPages(forDocument: "d1", inVolume: "v1") == 1...2 },
            Question("printedPages(forDocuments:)", "page_ranges") { try await !$0.printedPages(forDocuments: ["d1"], inVolume: "v1").isEmpty },
            Question("divisions(startingOn:)", "division_start_pages") {
                try await $0.divisions(startingOn: .arabic(315), inVolume: "v1") == ["index"] },
            Question("document(forRomanPage:)", "page_ranges") { try await $0.document(forRomanPage: 3, inVolume: "v1") == "sources" },
            Question("divisions(printing:)", "page_break_holders") {
                try await $0.divisions(printing: .arabic(316), inVolume: "v1") == ["index"] },
            Question("holder(ofPageBreak:)", "page_break_holders") {
                try await $0.holder(ofPageBreak: "pg-seq-1-chart-1", inVolume: "v1") == "d1" },
        ] as [Question<PageRangeStore>], opening: { try PageRangeStore(readingDatabaseAt: $0) })
    }

    @Test("The reads of the words in the index")
    func words() async throws {
        try await check([
            Question("vocabularyEntry", "frus_documents_data") { try await $0.vocabularyEntry(stem: "berlin") != nil },
            Question("vocabularySize", "frus_documents_data") { try await $0.vocabularySize() > 0 },
            Question("termOccurrencesByDocument", "frus_documents_data") { try await !$0.termOccurrencesByDocument(stem: "berlin").isEmpty },
            Question("lexicalCandidates", "frus_documents_data") {
                try await !$0.lexicalCandidates(terms: ["Berlin"], dfCeiling: 100, limit: 5).candidates.isEmpty },
        ] as [Question<FTS5Store>], opening: { try FTS5Store(readingDatabaseAt: $0) })
    }

    /// The pipeline as a host opens it to read an index: it makes nothing and changes nothing, so what it finds is what a
    /// copy holds.
    private static func pipeline(readingIndexAt index: URL) throws -> IndexingPipeline {
        try IndexingPipeline(readingIndexAt: index, fts5Store: try FTS5Store(readingDatabaseAt: index), resources: .none,
                             volumesDirectory: index.deletingLastPathComponent().appendingPathComponent("volumes", isDirectory: true))
    }

    // MARK: An index from an earlier version

    /// The page index grew by two tables, and an index that hasn't them is an earlier version's: a host can open one to read
    /// it, and nothing brings it up to date. That's no failure, and the link goes on to what else it has.
    @Test("An index from before a table says that there's nothing, and doesn't fail")
    func anEarlierIndexAnswersNothing() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("earlier-index-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let index = try IndexWithEverything.make(in: dir)
        try IndexWithEverything.run("DROP TABLE division_start_pages; DROP TABLE page_break_holders; PRAGMA wal_checkpoint(TRUNCATE)", in: index)
        let pages = try PageRangeStore(readingDatabaseAt: index)
        #expect(try await pages.divisions(startingOn: .arabic(315), inVolume: "v1").isEmpty)
        #expect(try await pages.divisions(printing: .arabic(316), inVolume: "v1").isEmpty)
        #expect(try await pages.holder(ofPageBreak: "pg-seq-1-chart-1", inVolume: "v1") == nil)
        #expect(try await pages.document(forRomanPage: 3, inVolume: "v1") == "sources", "what the index does have is still found")
        #expect(try await pages.document(forPage: 1, inVolume: "v1") == "d1")
    }
}

// MARK: - UnreadIndexPassTests

/// A read that fails while a volume is being indexed stops the volume's pass, and the volume isn't marked as finished (row L210).
///
/// ## What broke
/// A pass settles the volume's own page links last: it reads the links, reads the volume's pages, and stores the document each
/// link names. Each read ended quietly at a page of the index that couldn't be read. So the pass stored part of them or none, and
/// then wrote the volume's record, which says that its last pass finished. Nothing indexed it again, and its links went to
/// pages for good.
///
/// ## How the read is made to fail
/// The pass clears the volume's pages and writes them before it reads them, so a ruined table would stop it there. The table is
/// put behind a view instead, which passes both on to it and whose page numbers can't be computed. SQLite prepares the read and
/// fails at its first row, as it does at a page it can't read. The test looks at what stopped the pass, since a view that refused
/// the delete or the write would stop it too, and prove nothing.
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
@Suite("FRUSCoreKit — a read that fails in a pass leaves the volume unfinished (L210)")
struct UnreadIndexPassTests {

    private static let volumeId = "frus1969-76v01"

    /// A volume whose first document links to its second page, where its second document begins.
    private static let volume = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt>
          <publicationStmt><date>1970</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
            <pb n="1" xml:id="pg_1"/>
            <div type="document" xml:id="d1" n="1"><head>1. Telegram</head><p>See <ref target="#pg_2">page 2</ref>.</p></div>
            <pb n="2" xml:id="pg_2"/>
            <div type="document" xml:id="d2" n="2"><head>2. Letter</head><p>Short.</p></div>
          </div></body></text>
        </TEI>
        """

    /// Puts `page_ranges` behind a view whose page numbers can't be computed. What is cleared or written goes through to the table.
    private static let hidePages = """
        ALTER TABLE page_ranges RENAME TO page_ranges_kept;
        CREATE VIEW page_ranges AS
            SELECT rowid AS rowid, id, volume_id, document_id, section_id, page_number_type,
                   abs(-9223372036854775808) + page_number_int AS page_number_int, page_number_raw, is_start
              FROM page_ranges_kept;
        CREATE TRIGGER page_ranges_written INSTEAD OF INSERT ON page_ranges BEGIN
            INSERT INTO page_ranges_kept (volume_id, document_id, section_id, page_number_type, page_number_int, page_number_raw, is_start)
            VALUES (NEW.volume_id, NEW.document_id, NEW.section_id, NEW.page_number_type, NEW.page_number_int, NEW.page_number_raw, NEW.is_start);
        END;
        CREATE TRIGGER page_ranges_cleared INSTEAD OF DELETE ON page_ranges BEGIN
            DELETE FROM page_ranges_kept WHERE id = OLD.id;
        END;
        """

    /// Takes the view away again.
    private static let showPages = "DROP VIEW page_ranges; ALTER TABLE page_ranges_kept RENAME TO page_ranges;"

    @Test("A volume whose pages can't be read back is left unfinished, and is whole once they can be")
    func aPassThatCannotReadIsNotFinished() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("unread-pass-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data(Self.volume.utf8).write(to: volumes.appendingPathComponent("\(Self.volumeId).xml"))
        let index = dir.appendingPathComponent("frus.db")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: index), databaseURL: index, volumesDirectory: volumes)

        try IndexWithEverything.run(Self.hidePages, in: index)
        do {
            try await pipeline.indexVolume(Self.volumeId)
            Issue.record("the pass says that it finished, and the link to page 2 names \(try links(in: index))")
        } catch {
            #expect(FailureCause.trace(of: error).hasPrefix("SQLite ") && "\(error)".contains("integer overflow"),
                    "the pass was stopped by something else than the read: \(error)")
        }
        #expect(try pipeline.isVolumeIndexed(Self.volumeId), "precondition: the volume's documents were stored before the read")
        #expect(try pipeline.isStoreUnfinished(Self.volumeId), "the volume is marked as finished")
        #expect(try pipeline.volumesWithUnfinishedStore() == [Self.volumeId], "nothing would index it again")

        try IndexWithEverything.run(Self.showPages, in: index)
        try await pipeline.indexVolume(Self.volumeId)
        #expect(try !pipeline.isStoreUnfinished(Self.volumeId))
        #expect(try links(in: index) == ["d2"])
    }

    /// What the volume's links name, as the index stores them.
    private func links(in index: URL) throws -> [String] {
        try DamagedIndexFile.rows("SELECT target_document_id FROM cross_references", in: index)
    }
}

// MARK: - UnreadIndexConsumerTests

/// What the kit makes of a read that fails: where a page link goes, what Related Documents gives, and what an Archives Visit's
/// packet keeps (row L210).
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
@Suite("FRUSCoreKit — what isn't read isn't taken for nothing (L210)")
struct UnreadIndexConsumerTests {

    /// An index with `table` ruined, or none, for `body`, which runs where its caller does.
    private func withIndex(ruining table: String?, isolation: isolated (any Actor)? = #isolation,
                           _ body: (URL) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("unread-consumer-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let sound = try IndexWithEverything.make(in: dir)
        let index = dir.appendingPathComponent("consumer.db")
        try DamagedIndexFile.make(from: sound, at: index, ruining: table, withItsIndexes: true)
        try await body(index)
    }

    private static func pipeline(_ index: URL) throws -> IndexingPipeline {
        try IndexingPipeline(readingIndexAt: index, fts5Store: try FTS5Store(readingDatabaseAt: index), resources: .none,
                             volumesDirectory: index.deletingLastPathComponent().appendingPathComponent("volumes", isDirectory: true))
    }

    // MARK: A page link

    /// The bundled map as it stands for page 1 of the fixture's volume: d1 begins there.
    private static func map() throws -> CitedPageMap {
        try CitedPageMap(schemaVersion: 1, generated: "2026-12-30", indexVersion: 81, volumes: ["v1"], documents: [["d1"]],
                         pages: [[[1, CitedPageMap.claimCode(.begins), 0]]], facts: [[]])
    }

    /// Where the four kinds of page link go, with `store` for the device's index.
    private func destinations(_ store: PageRangeStore?, onDevice: Bool = true, map: CitedPageMap? = nil) async -> [PageLink] {
        let citation = await PageLink.destination(page: 1, volumeId: "v1", citing: nil, onDevice: onDevice, store: store, map: { map })
        let contents = await PageLink.destination(page: 1, volumeId: "v1", citing: nil, onDevice: onDevice, store: store, map: { map },
                                                  fromContents: true)
        let roman = await PageLink.destination(romanPage: 3, volumeId: "v1", onDevice: onDevice, store: store)
        let anchor = await PageLink.destination(pageAnchor: "pg-seq-1-chart-1", volumeId: "v1", onDevice: onDevice, store: store)
        return [citation, contents, roman, anchor]
    }

    @Test("A page link whose page can't be read goes to the volume's page and says so, and never that nothing is printed there")
    func aPageLinkThatCannotLook() async throws {
        func document(_ id: String) -> PageLink { .document(volumeId: "v1", documentId: id) }
        func unread(_ page: String?) -> PageLink { .unreadPage(volumeId: "v1", page: page) }
        try await withIndex(ruining: nil) { index in
            let store = try PageRangeStore(readingDatabaseAt: index)
            #expect(await destinations(store) == [document("d1"), document("d1"), document("sources"), document("d1")])
            #expect(await PageLink.destination(page: 99, volumeId: "v1", citing: nil, onDevice: true, store: store, map: { nil })
                    == .unopenedPage(volumeId: "v1", page: "99"), "a sound index that has nothing on the page goes on saying so")
        }
        try await withIndex(ruining: "page_ranges") { index in
            let store = try PageRangeStore(readingDatabaseAt: index)
            #expect(await destinations(store) == [unread("1"), unread("1"), unread("III"), document("d1")])
            // The bundled map still answers for a citation. It can't for a line of the Contents, which names what begins there.
            let map = try Self.map()
            #expect(await destinations(store, map: map) == [document("d1"), unread("1"), unread("III"), document("d1")])
        }
        try await withIndex(ruining: "page_break_holders") { index in
            let store = try PageRangeStore(readingDatabaseAt: index)
            #expect(await destinations(store).last == unread(nil))
        }
        // No index at all is no answer either, for a volume on the device. One that isn't on it was never asked about.
        #expect(await destinations(nil) == [unread("1"), unread("1"), unread("III"), unread(nil)])
        #expect(await destinations(nil, onDevice: false)
                == [.volume(volumeId: "v1", page: 1), .volume(volumeId: "v1", page: 1), .volume(volumeId: "v1", page: nil),
                    .volume(volumeId: "v1", page: nil)])
    }

    @Test("A page that couldn't be read is offered on the site by the rule for one that nothing opens")
    func anUnreadPageIsOfferedOnTheSite() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("printed-\(UUID().uuidString).xml")
        try Data("<pb n=\"7\" xml:id=\"pg_7\"/>".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let volumeId = "frus1969-76v01"
        for page in ["7", "8"] {
            let offered = await PageLink.unreadPage(volumeId: volumeId, page: page).printedPage(inCatalogue: true, volumeFile: file)
            #expect(await PageLink.unopenedPage(volumeId: volumeId, page: page).printedPage(inCatalogue: true, volumeFile: file) == offered)
            #expect((offered != nil) == (page == "7"), "the volume prints page 7 and not page 8")
        }
    }

    // MARK: Related Documents

    private struct NoManifest: VolumeManifestLookup {
        func entry(forVolumeId id: String) -> VolumeManifestEntry? { nil }
    }

    @MainActor
    @Test("Related Documents names the axis it couldn't read, and gives what the others found")
    func anUnreadAxisIsNamed() async throws {
        func rank(_ pipeline: IndexingPipeline?) async -> RelatedDocumentsResult {
            await RelatedDocumentsEngine.rank(
                anchor: DocumentKey(volumeId: "v1", documentId: "d1"), anchorYear: 1970, weights: .default, scopeVolumeIds: nil, limit: 10,
                dependencies: RelatedDocumentsDependencies(
                    indexingPipeline: pipeline, crossReferenceStore: nil, personMentionStore: nil, documentSubjectIndex: nil,
                    manifestStore: NoManifest(), searchService: nil, indexedVolumeIds: ["v1", "v2"], lexicalStopwords: [], semantic: nil))
        }
        try await withIndex(ruining: nil) { index in
            let found = await rank(try Self.pipeline(index))
            #expect(found.rows.map(\.key.compositeString) == ["v2/d1"], "the same file number, in the same filing period")
            #expect(found.unreadAxes.isEmpty)
        }
        try await withIndex(ruining: "document_sources") { index in
            let found = await rank(try Self.pipeline(index))
            #expect(found.rows.isEmpty && found.unreadAxes == [.archivalProvenance], "\(found.unreadAxes)")
        }
        // An axis that only scores what the others found counts as well, and the rows stand without it.
        try await withIndex(ruining: "document_dates") { index in
            let found = await rank(try Self.pipeline(index))
            #expect(found.unreadAxes.contains(.dateProximity) || found.unreadAxes.contains(.archivalProvenance), "\(found.unreadAxes)")
        }
        let none = await rank(nil)
        #expect(none.rows.isEmpty && none.unreadAxes.contains(.archivalProvenance), "with no index open, nothing was looked for")
    }

    // MARK: An Archives Visit

    @MainActor
    @Test("A visit's packet keeps what stopped its reads, and an index from before a table stops none")
    func aPacketKeepsItsFailure() async throws {
        let documents = [(volumeId: "v1", documentId: "d1")]
        for table in [nil, "document_sources", "document_dates", "external_citations", "document_cache"] {
            try await withIndex(ruining: table) { index in
                let source = TripPacketDataSource(pipeline: try Self.pipeline(index))
                let sources = await source.documentSources(for: documents)
                let dates = await source.dateMetadata(for: documents)
                let citations = await source.externalCitations(for: documents)
                let numbers = await source.documentNumbers(for: documents)
                let lost = [sources.isEmpty, dates.isEmpty, citations.isEmpty, numbers.isEmpty].filter { $0 }.count
                #expect((source.reads.failure == nil) == (table == nil), "\(table ?? "a sound index"): \(String(describing: source.reads.failure))")
                #expect(lost == (table == nil ? 0 : 1), "\(table ?? "a sound index"): \(lost) of the four reads found nothing")
            }
        }
        try await withIndex(ruining: nil) { index in
            try IndexWithEverything.run("DROP TABLE external_citations; PRAGMA wal_checkpoint(TRUNCATE)", in: index)
            let source = TripPacketDataSource(pipeline: try Self.pipeline(index))
            #expect(await source.externalCitations(for: documents).isEmpty)
            #expect(source.reads.failure == nil, "an index from an earlier version was taken for a damaged one")
        }
    }

    // MARK: What asks and remembers

    @MainActor
    @Test("The first failure is kept and the rest go on; a stop is none, nor is an earlier version's index; and it starts again")
    func theFirstFailureIsKept() async {
        struct Broken: Error { let number: Int }
        let reads = IndexReads()
        #expect(await reads.answer("Reading a test’s number", else: 0) { 7 } == 7)
        #expect(await reads.answer("Reading a test’s number", else: 0) { throw CancellationError() } == 0)
        #expect(await reads.answer("Reading a test’s number", else: 0) {
            throw IndexingError.sqliteError(code: 1, message: "no such table") } == 0)
        #expect(reads.failure == nil)
        for number in [1, 2] {
            #expect(await reads.answer("Reading a test’s number", else: 0) { throw Broken(number: number) } == 0)
        }
        #expect((reads.failure as? Broken)?.number == 1)
        reads.begin()
        #expect(reads.failure == nil)
        #expect(FailureCause.isFromAnEarlierIndex(IndexingError.sqliteError(code: 1, message: "no such column")))
        #expect(!FailureCause.isFromAnEarlierIndex(IndexingError.sqliteError(code: 11, message: "malformed")))
        #expect(!FailureCause.isFromAnEarlierIndex(IndexingError.sqliteError(code: 5, message: "locked")))
    }
}

// MARK: - RawStepScanTests

/// Nothing in the shared code, or in the app, steps a statement of SQLite's by itself, but for the places below (row L210).
///
/// ## Why a scan
/// SQLite's own step gives one code for a row, another for the end and others for a failure, and a loop that asks only for the
/// first takes the rest for the end. Eighty-three places did, each written after the one before it. Each store
/// has one function now that tells the three apart, and nothing else may ask SQLite. A new statement goes through it; a place
/// that has a reason not to is added here, with the reason.
///
/// Version history:
///   1.0 — 2026-12-30 (row L210): initial implementation
@Suite("Every step of a statement is one that can fail aloud (L210)")
struct RawStepScanTests {

    /// Who may call SQLite's own step: the file, the function, and why.
    private static let allowed: [String: String] = [
        "FRUSCoreKit/Search/IndexingPipeline.swift step": "the pipeline's one step, which throws",
        "FRUSCoreKit/Search/IndexingPipeline.swift attach": "gives SQLite's message, which its caller throws",
        "FRUSCoreKit/Search/PhraseAcrossHeading.swift register": "asks SQLite for its text functions; without them a search for a phrase fails and says so",
        "FRUSCoreKit/Models/PersonMentionStore.swift step": "the people's one step, which throws",
        "FRUSCoreKit/Citation/PageRangeStore.swift step": "the pages' one step, which throws",
        "FRUSCoreKit/CrossReference/CrossReferenceStore.swift step": "the cross-references' one step, which throws (#2083)",
        "FTS5Store/FTS5Connection.swift step": "the text index's one step, which throws",
        "FRUSExplorer/Export/ResearchDataExporter.swift writeProvenance": "a write, which throws where it isn't done",
        "FRUSExplorer/Export/ResearchDataExporter.swift verify": "looks at the code its check ended with, and calls a copy whole only at the end",
        "FRUSExplorer/App/UITestVolumeSeeder.swift run": "a UI test's fixture, which stops where a write isn't done",
    ]

    @Test("Only the places on the list call SQLite's own step, and each of them still does")
    func onlyTheListedPlacesStep() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        // A declaration's own line: its modifiers, and then `func` and its name, or `init`.
        let function = try NSRegularExpression(pattern: #"^\s*(?:@?\w+(?:\([^)]*\))?\s+)*(?:func\s+(\w+)|(init)\b)"#)
        var found: [String: [Int]] = [:]
        var files = 0
        for folder in ["FRUSCoreKit", "FTS5Store", "SourceNoteKit", "TEIHeaderKit", "SemanticVectorsKit", "WordCloudKit", "FRUSExplorer"] {
            let walk = try #require(FileManager.default.enumerator(at: root.appendingPathComponent(folder), includingPropertiesForKeys: nil))
            for case let file as URL in walk where file.pathExtension == "swift" {
                files += 1
                let text = try String(contentsOf: file, encoding: .utf8)
                guard text.contains("sqlite3_step") else { continue }
                let path = file.path.replacingOccurrences(of: root.path + "/", with: "")
                var enclosing = "no function"
                for (number, line) in text.components(separatedBy: "\n").enumerated() {
                    let code = line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line
                    if let match = function.firstMatch(in: code, range: NSRange(code.startIndex..., in: code)) {
                        let named = Range(match.range(at: 1), in: code) ?? Range(match.range(at: 2), in: code)
                        enclosing = named.map { String(code[$0]) } ?? enclosing
                    }
                    if code.contains("sqlite3_step(") { found["\(path) \(enclosing)", default: []].append(number + 1) }
                }
            }
        }
        #expect(files > 700, "the scan read \(files) files, so it isn't looking at the whole of the code")
        for (place, lines) in found.sorted(by: { $0.key < $1.key }) where Self.allowed[place] == nil {
            Issue.record("""
                \(place) calls sqlite3_step itself, at line \(lines.map(String.init).joined(separator: ", ")). A step that fails ends its \
                loop as the last row does, so the read gives a part of its answer, or none, as if that were all. Step it through \
                the file's own step, which throws. If it has a reason not to, add it to this list with the reason.
                """)
        }
        for place in Self.allowed.keys.sorted() where found[place] == nil {
            Issue.record("\(place) is on the list and steps nothing any more: take it off")
        }
    }
}
