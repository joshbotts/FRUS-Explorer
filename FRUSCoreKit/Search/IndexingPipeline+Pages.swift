// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// The package builds SourceNoteKit as a module of its own; Xcode compiles it into the app.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - PagesReaders

/// The two pipelines the app's pages read the index by, beside the one that writes it (row L213): one for their questions, and
/// one for the small questions the main thread asks as it draws. Neither is there until `IndexingPipeline.openPagesReaders()`.
///
/// Version history:
///   1.0 — 2026-12-31 (row L213): initial implementation
final class PagesReaders: @unchecked Sendable {

    /// Guards what follows, which is opened once and read from any thread.
    private let lock = NSLock()
    private var opened: (forQuestions: IndexingPipeline?, forSmallQuestions: IndexingPipeline?) = (nil, nil)

    /// What a page's question is put to (`IndexingPipeline.beside(reading:_:)`), or `nil` where there is none.
    var forQuestions: IndexingPipeline? {
        lock.lock()
        defer { lock.unlock() }
        return opened.forQuestions
    }

    /// What a small question is put to (`IndexingPipeline.smallQuestion(_:)`), or `nil` where there is none.
    var forSmallQuestions: IndexingPipeline? {
        lock.lock()
        defer { lock.unlock() }
        return opened.forSmallQuestions
    }

    /// Takes the two.
    func open(forQuestions questions: IndexingPipeline?, forSmallQuestions small: IndexingPipeline?) {
        lock.lock()
        opened = (questions, small)
        lock.unlock()
    }
}

// MARK: - IndexingPipeline + pages

/// What the app's pages ask the index, answered beside whatever the pipeline is doing (row L213).
///
/// ## Why
/// An actor does one thing at a time, and some of what the pipeline does is long. It groups the index's people after a queue of
/// downloads has ended, after a volume is removed, after a reader joins or separates two people, and at the first launch after
/// an update that groups them by another rule: about a second for a library of 50 volumes, and six for the whole series, on a
/// Mac. Every page asked the same actor. So a document opened meanwhile stood at *Opening document…* until the grouping was
/// over, since its type is asked before its text is drawn; and Browse, Chronology, Corpus Analytics and the word clouds stood
/// still too. Row L199 had seen to a search.
///
/// ## How a page asks
/// As it always did: `try await pipeline.documents(forVolume:)`. Each read below has the name, the arguments and the defaults of
/// one in `IndexingPipeline.swift`, and is `nonisolated` and `async`. From outside the actor Swift takes this one, and inside a
/// function of the pipeline's that isn't `async` the other, which reads what the pipeline has just written and not committed. An
/// `async` function of the pipeline's that calls one with no `await` doesn't compile. So no page has to know of this, and none
/// written later can forget. A read that has no twin here waits in the actor's line: `PagesBesideWritesAppTests` lists the ones
/// that a page asks for all the same, and why.
///
/// ## What it reads by
/// A pipeline of its own (``openPagesReaders()``), and not the one the searches have (``openReader()``). A search counts its
/// panel by that, which takes a second and a half for *treaty* over the whole series and six for *government*, and a document
/// opened from the results would stand behind it.
///
/// ## What the actor's line had promised
/// - **What a reader has just done is there.** A page waits for a removal, and for a corrected type, a tag or a summary where it
///   reads one, counted from the moment each is asked for (``AwaitedWrites``).
/// - **An answer is of one moment.** Each question is one read, whatever number of statements it takes (``answer(_:)``).
/// - **No answer is older than a write that has ended.** Where a volume is stored or removed while a question is being answered,
///   it's asked again (``beside(reading:_:)``). `CorpusAnalyticsService` and the word clouds keep answers, and are told to forget
///   them once a volume has been stored or removed. An answer from before that, given after it, they would have kept.
///
/// ## What still waits
/// Whatever writes: a note, a tag, a corrected type and *Mark Reviewed* are written when their turn comes. A grouping itself, for
/// whoever asked for one. And what the app reads to decide what to index next.
///
/// Version history:
///   1.0 — 2026-12-31 (row L213): initial implementation
extension IndexingPipeline {

    // MARK: How they are asked

    /// Opens what pages read by, beside this pipeline: the app does so once, as it opens the index.
    ///
    /// Two connections to the same file, each as ``openReader()`` opens one, which says what it costs. The second is for the main
    /// thread alone. A question put to the first is one read from its first statement to its last, and a small question asked
    /// meanwhile on the same connection would be answered from the state that read began with: a page could be told that a volume
    /// isn't indexed a moment after it was, and wouldn't ask again.
    ///
    /// Where one can't be opened, its questions go to this pipeline, as all of them did.
    nonisolated func openPagesReaders() {
        pagesReaders.open(forQuestions: openReader(), forSmallQuestions: openReader())
    }

    /// Puts a page's question to the pages' reader, once what it reads has been written that was asked for before it.
    ///
    /// Where a write that it reads has ended by the time it's answered, it's asked again, so that no answer is older than a write
    /// that has ended. In a long pass a volume is stored every second or two, and a question takes a third of a second at the
    /// longest, so the second answer is nearly always the last. After three it stands in this pipeline's line, where no write can
    /// end while it's being answered.
    ///
    /// - Parameters:
    ///   - change: What the question reads that the reader of the app can change, beside which documents there are.
    ///   - question: The question, by a function of the pipeline's that isn't `async`.
    /// - Returns: The answer.
    /// - Throws: What the question throws of this pipeline, where the pages' reader couldn't answer it or there is none.
    nonisolated func beside<Answer: Sendable>(
        reading change: AwaitedWrites.Change = [],
        _ question: @Sendable (isolated IndexingPipeline) throws -> Answer
    ) async throws -> Answer {
        guard let reader = pagesReaders.forQuestions else { return try await answer(question) }
        let read = change.union(.documents)
        for _ in 1...3 {
            await awaitedWrites.wait(for: read)
            let ended = awaitedWrites.endings(of: read)
            do {
                let answer = try await reader.answer(question)
                if awaitedWrites.endings(of: read) == ended { return answer }
            } catch let error as IndexingError {
                FailureCause.note(error, "Reading the index beside the pipeline, for a page")
                break
            }
        }
        return try await answer(question)
    }

    /// Answers a question in this actor's turn, and by one read where another connection may be writing (``beginReading()``).
    func answer<Answer>(_ question: (isolated IndexingPipeline) throws -> Answer) throws -> Answer {
        try beginReading()
        defer { endReading() }
        return try question(self)
    }

    /// Puts a small question to a connection that nothing else asks, so that whoever asks it on the main thread waits for nothing.
    ///
    /// Such a question never stood in this actor's line. But it was put to the connection that writes, and a connection does one
    /// statement at a time. The longest of a grouping's took three quarters of a second over the whole series on a Mac, and the
    /// app stood still for that long where it was drawing a list of volumes.
    ///
    /// - Parameter question: The question, which looks a volume up by its id.
    /// - Returns: The answer, by this pipeline's own connection where there is no other or it couldn't say.
    nonisolated func smallQuestion<Answer>(_ question: (IndexingPipeline) throws -> Answer) throws -> Answer {
        if let reader = pagesReaders.forSmallQuestions, let answer = try? question(reader) { return answer }
        return try question(self)
    }

    // MARK: A volume

    /// ``cachedVolumeStructure(forVolumeId:)``, for a page.
    nonisolated func cachedVolumeStructure(forVolumeId volumeId: String) async throws -> VolumeStructure? {
        try await beside { try $0.cachedVolumeStructure(forVolumeId: volumeId) }
    }

    /// ``documents(forVolume:)``, for a page.
    nonisolated func documents(forVolume volumeId: String) async throws -> [DocumentBrowserEntry] {
        try await beside(reading: .types) { try $0.documents(forVolume: volumeId) }
    }

    /// ``readingSequence(forVolume:)``, for a page.
    nonisolated func readingSequence(forVolume volumeId: String) async throws -> [DocumentBrowserEntry] {
        try await beside(reading: .types) { try $0.readingSequence(forVolume: volumeId) }
    }

    /// ``volumeSources(forVolumeId:)``, for a page.
    nonisolated func volumeSources(forVolumeId volumeId: String) async throws -> [VolumeSourceEntry] {
        try await beside { try $0.volumeSources(forVolumeId: volumeId) }
    }

    /// ``holder(ofPageBreak:inVolume:)``, for a page.
    nonisolated func holder(ofPageBreak pageId: String, inVolume volumeId: String) async throws -> String? {
        try await beside { try $0.holder(ofPageBreak: pageId, inVolume: volumeId) }
    }

    // MARK: A document

    /// ``effectiveIsEditorialNote(volumeId:documentId:)``, for a page.
    nonisolated func effectiveIsEditorialNote(volumeId: String, documentId: String) async throws -> Bool? {
        try await beside(reading: .types) { try $0.effectiveIsEditorialNote(volumeId: volumeId, documentId: documentId) }
    }

    /// ``documentHeader(volumeId:documentId:)``, for a page.
    nonisolated func documentHeader(volumeId: String, documentId: String) async throws -> String? {
        try await beside { try $0.documentHeader(volumeId: volumeId, documentId: documentId) }
    }

    /// ``documentNumber(volumeId:documentId:)``, for a page.
    nonisolated func documentNumber(volumeId: String, documentId: String) async throws -> String? {
        try await beside { try $0.documentNumber(volumeId: volumeId, documentId: documentId) }
    }

    /// ``documentDay(volumeId:documentId:)``, for a page.
    nonisolated func documentDay(volumeId: String, documentId: String) async throws -> DecimalFileSegment.DocumentDay? {
        try await beside { try $0.documentDay(volumeId: volumeId, documentId: documentId) }
    }

    /// ``storedClassification(volumeId:documentId:)``, for a page.
    nonisolated func storedClassification(volumeId: String, documentId: String) async throws -> String? {
        try await beside { try $0.storedClassification(volumeId: volumeId, documentId: documentId) }
    }

    /// ``fetchDocumentBodyText(volumeId:documentId:)``, for a page.
    nonisolated func fetchDocumentBodyText(volumeId: String, documentId: String) async throws -> String? {
        try await beside { try $0.fetchDocumentBodyText(volumeId: volumeId, documentId: documentId) }
    }

    /// ``fetchDocumentSourceNote(volumeId:documentId:)``, for a page.
    nonisolated func fetchDocumentSourceNote(volumeId: String, documentId: String) async throws -> String? {
        try await beside { try $0.fetchDocumentSourceNote(volumeId: volumeId, documentId: documentId) }
    }

    /// ``sourceExplorerFacts(volumeId:documentId:)``, for a page.
    nonisolated func sourceExplorerFacts(volumeId: String, documentId: String) async throws -> SourceExplorerFacts? {
        try await beside { try $0.sourceExplorerFacts(volumeId: volumeId, documentId: documentId) }
    }

    /// ``externalCitations(volumeId:documentId:)``, for a page.
    nonisolated func externalCitations(volumeId: String, documentId: String) async throws -> [ExternalCitation] {
        try await beside { try $0.externalCitations(volumeId: volumeId, documentId: documentId) }
    }

    // MARK: Documents by their keys

    /// ``documentDates(for:)``, for a page.
    nonisolated func documentDates(for keys: [(volumeId: String, documentId: String)]) async throws -> [String: String] {
        try await beside { try $0.documentDates(for: keys) }
    }

    /// ``datesByDocumentKey(_:)``, for a page.
    nonisolated func datesByDocumentKey(_ docs: [(volumeId: String, documentId: String)]) async throws -> [String: String] {
        try await beside { try $0.datesByDocumentKey(docs) }
    }

    /// ``dateMetadataByDocumentKey(_:)``, for a page.
    nonisolated func dateMetadataByDocumentKey(_ docs: [(volumeId: String, documentId: String)])
    async throws -> [String: DocumentDateMetadata] {
        try await beside { try $0.dateMetadataByDocumentKey(docs) }
    }

    /// ``documentSourcesByKey(_:)``, for a page.
    nonisolated func documentSourcesByKey(_ docs: [(volumeId: String, documentId: String)])
    async throws -> [String: DocumentArchivalSource] {
        try await beside { try $0.documentSourcesByKey(docs) }
    }

    /// ``externalCitationsByKey(_:)``, for a page.
    nonisolated func externalCitationsByKey(_ docs: [(volumeId: String, documentId: String)])
    async throws -> [String: [ExternalCitation]] {
        try await beside { try $0.externalCitationsByKey(docs) }
    }

    /// ``documentNumbersByKey(_:)``, for a page.
    nonisolated func documentNumbersByKey(_ docs: [(volumeId: String, documentId: String)]) async throws -> [String: String] {
        try await beside { try $0.documentNumbersByKey(docs) }
    }

    /// ``documentHeadingsByKey(_:)``, for a page.
    nonisolated func documentHeadingsByKey(_ docs: [(volumeId: String, documentId: String)])
    async throws -> [String: (header: String, dateline: String?)] {
        try await beside { try $0.documentHeadingsByKey(docs) }
    }

    /// ``candidateRecords(forKeys:)``, for a page.
    nonisolated func candidateRecords(forKeys keys: [DocumentKey]) async throws -> [DocumentKey: CandidateRecord] {
        try await beside(reading: .types) { try $0.candidateRecords(forKeys: keys) }
    }

    /// ``documentSnippets(forKeys:maxLength:userSource:)``, for a page.
    nonisolated func documentSnippets(forKeys keys: [(volumeId: String, documentId: String)], maxLength: Int = 240,
                                      userSource: SearchUserSource = .index) async throws -> [String: String] {
        try await beside(reading: .summaries) {
            try $0.documentSnippets(forKeys: keys, maxLength: maxLength, userSource: userSource)
        }
    }

    /// ``documentBodyTexts(forKeys:)``, for a page.
    nonisolated func documentBodyTexts(forKeys keys: [WordCloudDocumentKey]) async throws -> [String] {
        try await beside { try $0.documentBodyTexts(forKeys: keys) }
    }

    /// ``documentBodyTextsByKey(forKeys:)``, for a page.
    nonisolated func documentBodyTextsByKey(forKeys keys: [WordCloudDocumentKey]) async throws -> [String: String] {
        try await beside { try $0.documentBodyTextsByKey(forKeys: keys) }
    }

    /// ``numberedPageKeys(among:)``, for a page.
    nonisolated func numberedPageKeys(among keys: [WordCloudDocumentKey]) async throws -> Set<WordCloudDocumentKey> {
        try await beside { try $0.numberedPageKeys(among: keys) }
    }

    // MARK: Documents by their days

    /// ``documentsInDateRange(_:scopeVolumeIds:ascending:limit:userSource:kind:)``, for a page.
    nonisolated func documentsInDateRange(_ range: DateRange, scopeVolumeIds: [String]?, ascending: Bool, limit: Int,
                                          userSource: SearchUserSource = .index, kind: ChronologyRangeKind? = nil)
    async throws -> [ChronologyRow] {
        try await beside(reading: [.types, .summaries]) {
            try $0.documentsInDateRange(range, scopeVolumeIds: scopeVolumeIds, ascending: ascending, limit: limit,
                                        userSource: userSource, kind: kind)
        }
    }

    /// ``documentDatesInDateRange(_:)``, for a page.
    nonisolated func documentDatesInDateRange(_ range: DateRange) async throws -> [ChronologyRangeEntry] {
        try await beside { try $0.documentDatesInDateRange(range) }
    }

    /// ``dateBucketVolumeCounts(_:bucket:scopeVolumeIds:)``, for a page.
    nonisolated func dateBucketVolumeCounts(_ range: DateRange, bucket: DateBucket, scopeVolumeIds: [String]?)
    async throws -> [(bucketKey: String, volumeId: String, count: Int)] {
        try await beside { try $0.dateBucketVolumeCounts(range, bucket: bucket, scopeVolumeIds: scopeVolumeIds) }
    }

    // MARK: Every document

    /// ``documentCacheCount()``, for a page.
    nonisolated func documentCacheCount() async throws -> Int {
        try await beside { try $0.documentCacheCount() }
    }

    /// ``allDocumentKeys()``, for a page.
    nonisolated func allDocumentKeys() async throws -> [WordCloudDocumentKey] {
        try await beside { try $0.allDocumentKeys() }
    }

    /// ``allDocumentDates()``, for a page.
    nonisolated func allDocumentDates() async throws -> [String: String] {
        try await beside { try $0.allDocumentDates() }
    }

    /// ``allDocumentRowidKeys()``, for a page.
    nonisolated func allDocumentRowidKeys() async throws -> [(rowid: Int64, volumeId: String, documentId: String)] {
        try await beside { try $0.allDocumentRowidKeys() }
    }

    /// ``allDocumentKeysWithDates()``, for a page.
    nonisolated func allDocumentKeysWithDates() async throws -> [IndexedDocumentDate] {
        try await beside { try $0.allDocumentKeysWithDates() }
    }

    /// ``documentKeys(forUserTagId:userSource:)``, for a page.
    nonisolated func documentKeys(forUserTagId tagId: String, userSource: SearchUserSource = .index)
    async throws -> [WordCloudDocumentKey] {
        try await beside(reading: .tags) { try $0.documentKeys(forUserTagId: tagId, userSource: userSource) }
    }

    /// ``documentKeysMatching(corpusMatch:userContentMatch:filters:)``, for a page.
    nonisolated func documentKeysMatching(corpusMatch: String?, userContentMatch: String?, filters: SearchSQLFilters)
    async throws -> [String] {
        try await beside(reading: .all) {
            try $0.documentKeysMatching(corpusMatch: corpusMatch, userContentMatch: userContentMatch, filters: filters)
        }
    }

    // MARK: Where documents are kept

    /// ``relatedDocuments(for:limit:documentYear:excludingVolumeId:excludingDocumentId:scopeVolumeIds:rawCitation:ordering:)``,
    /// for a page.
    nonisolated func relatedDocuments(for parsed: ParsedSourceNote, limit: Int = 30, documentYear: Int? = nil,
                                      excludingVolumeId: String? = nil, excludingDocumentId: String? = nil,
                                      scopeVolumeIds: Set<String>? = nil, rawCitation: String? = nil,
                                      ordering: RelatedPoolOrdering = .alphabetical)
    async throws -> (documents: [RelatedDocument], totalCount: Int) {
        try await beside(reading: .types) {
            try $0.relatedDocuments(for: parsed, limit: limit, documentYear: documentYear, excludingVolumeId: excludingVolumeId,
                                    excludingDocumentId: excludingDocumentId, scopeVolumeIds: scopeVolumeIds,
                                    rawCitation: rawCitation, ordering: ordering)
        }
    }

    /// ``archivalNeighbors(forVolumeId:documentId:documentYear:limit:scopeVolumeIds:)``, for a page.
    nonisolated func archivalNeighbors(forVolumeId volumeId: String, documentId: String, documentYear: Int? = nil,
                                       limit: Int = 30, scopeVolumeIds: Set<String>? = nil)
    async throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
        try await beside(reading: .types) {
            try $0.archivalNeighbors(forVolumeId: volumeId, documentId: documentId, documentYear: documentYear, limit: limit,
                                     scopeVolumeIds: scopeVolumeIds)
        }
    }

    /// ``archivalNeighbors(forLotFile:recordGroup:series:repository:decimalClass:jobNumber:aliasFallback:limit:scopeVolumeIds:)``,
    /// for a page.
    nonisolated func archivalNeighbors(forLotFile lotFile: String?, recordGroup: String?, series: String?,
                                       repository: String? = nil, decimalClass: String? = nil, jobNumber: String? = nil,
                                       aliasFallback: CollectionAliasFallback? = nil, limit: Int = 30,
                                       scopeVolumeIds: Set<String>? = nil)
    async throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
        try await beside(reading: .types) {
            try $0.archivalNeighbors(forLotFile: lotFile, recordGroup: recordGroup, series: series, repository: repository,
                                     decimalClass: decimalClass, jobNumber: jobNumber, aliasFallback: aliasFallback, limit: limit,
                                     scopeVolumeIds: scopeVolumeIds)
        }
    }

    /// ``archivalNeighborsWithCohort(forVolumeId:documentId:documentYear:limit:scopeVolumeIds:)``, for a page.
    nonisolated func archivalNeighborsWithCohort(forVolumeId volumeId: String, documentId: String, documentYear: Int? = nil,
                                                 limit: Int = 30, scopeVolumeIds: Set<String>? = nil)
    async throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?, cohortCount: Int) {
        try await beside(reading: .types) {
            try $0.archivalNeighborsWithCohort(forVolumeId: volumeId, documentId: documentId, documentYear: documentYear,
                                               limit: limit, scopeVolumeIds: scopeVolumeIds)
        }
    }

    /// ``archivalNeighborsEmptyState(forVolumeId:documentId:)``, for a page.
    nonisolated func archivalNeighborsEmptyState(forVolumeId volumeId: String, documentId: String)
    async throws -> SourceExplorerPanels.RelatedEmptyState {
        try await beside { try $0.archivalNeighborsEmptyState(forVolumeId: volumeId, documentId: documentId) }
    }

    /// ``archivalNeighborCounts(forKeys:)``, for a page.
    nonisolated func archivalNeighborCounts(forKeys keys: [ArchivalNeighborCountKey])
    async throws -> [ArchivalNeighborCountKey: Int] {
        try await beside { try $0.archivalNeighborCounts(forKeys: keys) }
    }

    /// ``collectionNeighbors(lotFileNorm:repository:recordGroup:names:limit:scopeVolumeIds:)``, for a page.
    nonisolated func collectionNeighbors(lotFileNorm: String?, repository: String?, recordGroup: String?, names: [String],
                                         limit: Int = 30, scopeVolumeIds: Set<String>? = nil)
    async throws -> (documents: [RelatedDocument], totalCount: Int, basis: String?) {
        try await beside(reading: .types) {
            try $0.collectionNeighbors(lotFileNorm: lotFileNorm, repository: repository, recordGroup: recordGroup, names: names,
                                       limit: limit, scopeVolumeIds: scopeVolumeIds)
        }
    }

    /// ``localCollectionStats(lotFileNorm:repository:recordGroup:names:)``, for a page.
    nonisolated func localCollectionStats(lotFileNorm: String?, repository: String?, recordGroup: String?, names: [String])
    async throws -> CollectionLocalStats {
        try await beside {
            try $0.localCollectionStats(lotFileNorm: lotFileNorm, repository: repository, recordGroup: recordGroup, names: names)
        }
    }

    /// ``archivalLibraryGroups()``, for a page.
    nonisolated func archivalLibraryGroups() async throws -> [ArchivalLibraryGroup] {
        try await beside { try $0.archivalLibraryGroups() }
    }

    /// ``archivalLibraryCollectionGroups()``, for a page.
    nonisolated func archivalLibraryCollectionGroups() async throws -> [ArchivalLibraryCollectionGroup] {
        try await beside { try $0.archivalLibraryCollectionGroups() }
    }

    /// ``externalCitationSparsity()``, for a page.
    nonisolated func externalCitationSparsity() async throws -> (documentsWithReferences: Int, indexedDocuments: Int) {
        try await beside { try $0.externalCitationSparsity() }
    }

    // MARK: What an update changed

    /// ``documentRevision(volumeId:documentId:)``, for a page.
    nonisolated func documentRevision(volumeId: String, documentId: String) async throws -> DocumentRevision? {
        try await beside { try $0.documentRevision(volumeId: volumeId, documentId: documentId) }
    }

    /// ``documentRevisions(forVolumeId:)``, for a page.
    nonisolated func documentRevisions(forVolumeId volumeId: String) async throws -> [DocumentRevision] {
        try await beside { try $0.documentRevisions(forVolumeId: volumeId) }
    }

    /// ``unreviewedDocumentRevisions()``, for a page.
    nonisolated func unreviewedDocumentRevisions() async throws -> [DocumentRevision] {
        try await beside { try $0.unreviewedDocumentRevisions() }
    }

    /// ``newDocuments()``, for a page.
    nonisolated func newDocuments() async throws -> [VolumeUpdateReview.NewDocuments] {
        try await beside(reading: .types) { try $0.newDocuments() }
    }

    /// ``vanishedDocumentKeys()``, for a page.
    nonisolated func vanishedDocumentKeys() async throws -> [String] {
        try await beside { try $0.vanishedDocumentKeys() }
    }

    // MARK: The rest

    /// ``glossaryLookup(query:limit:)``, for a page.
    nonisolated func glossaryLookup(query: String, limit: Int = 60) async throws -> [GlossaryEntry] {
        try await beside { try $0.glossaryLookup(query: query, limit: limit) }
    }

    /// ``indexPageStatistics()``, for a page.
    nonisolated func indexPageStatistics() async throws -> IndexPageStatistics? {
        try await beside { try $0.indexPageStatistics() }
    }
}
