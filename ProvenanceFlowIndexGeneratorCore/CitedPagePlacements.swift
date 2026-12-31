// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CrossRefKit
import Foundation
import FRUSCoreKit
import FTS5Store
import GeneratorKit
import SQLite3

// MARK: - CitedPagePlacements

/// Where the app places each reference to a printed page: on the document there, or nowhere.
///
/// "See p. 178" names no document, so the TEI alone doesn't say where it leads. The app settles that as it indexes a
/// volume: from the volume's own page breaks for a page of the same volume, and from the bundled page map
/// (`cited-page-map.json`) for a page of another. This reads its answers from a full index and decides no page itself,
/// so a reference counted here is an edge of the reader's own cross-reference graph.
///
/// An index keeps a document's references in the order of its text, as `RefHarvester` gives them, so the two are paired
/// one for one: a document's second "p. 12" is its second row for page 12. The order matters where one of the two is
/// placed and the other isn't, since the app leaves "pp. 12 ff." on the page.
///
/// Version history:
///   1.0 — 2026-12-22 (row L171, the owner's answer 739)
///   1.1 — 2026-12-31 (row L215): the index is opened by ``FullIndexFile``, and ``withIndex(from:files:_:)`` lends it to whatever a run
///          reads there (`DocumentFilings` too)
public struct CitedPagePlacements: Sendable {

    /// One document's references to one page.
    struct Key: Hashable, Sendable {
        /// The volume they are printed in.
        let sourceVolume: String
        /// The document they are printed in, or a section's row.
        let sourceDocument: String
        /// The volume the page is in.
        let targetVolume: String
        /// The page.
        let page: Int
    }

    /// The document each of a key's references is placed on, in the text's order: `nil` for one the app leaves on the page.
    private var placements: [Key: ArraySlice<String?>]

    /// Placements given by hand, for a test.
    init(_ placements: [Key: [String?]]) {
        self.placements = placements.mapValues { $0[...] }
    }

    /// The document the next of `key`'s references is placed on, or `nil` when the app leaves it on the page.
    ///
    /// Throws when the index has no row for it, since the index was then built from other files.
    mutating func take(_ key: Key) throws -> String? {
        guard var rows = placements[key], let placement = rows.popFirst() else {
            throw ProvenanceFlowError.otherFiles(
                "\(key.sourceVolume)/\(key.sourceDocument) cites page \(key.page) of \(key.targetVolume), which the index doesn't have")
        }
        placements[key] = rows
        return placement
    }

    /// Throws when the index has a reference, in a document `isDocument` knows, that no file gave.
    func requireAllTaken(_ isDocument: (_ volume: String, _ document: String) -> Bool) throws {
        let left = placements.filter { !$0.value.isEmpty && isDocument($0.key.sourceVolume, $0.key.sourceDocument) }
        guard let first = left.keys.min(by: { ($0.sourceVolume, $0.sourceDocument, $0.page) < ($1.sourceVolume, $1.sourceDocument, $1.page) })
        else { return }
        throw ProvenanceFlowError.otherFiles("""
            the index has \(left.values.reduce(0) { $0 + $1.count }) references to a page that the files don't, the first \
            from \(first.sourceVolume)/\(first.sourceDocument) to page \(first.page) of \(first.targetVolume)
            """)
    }

    // MARK: - The index

    /// Where the full index comes from.
    public enum IndexSource: Sendable, Equatable {
        /// One the run builds with the app's data files in `resources`: in `keptIn`, or in a temporary folder that is
        /// removed after the run.
        case build(keptIn: URL?, resources: URL)
        /// One already built, at the current index version and with the app's data files (`INDEX_DB`).
        case existing(URL)
    }

    /// Reads the placements of a full index of `files`.
    static func load(from source: IndexSource, files: [URL]) async throws -> CitedPagePlacements {
        try await withIndex(from: source, files: files) { try read(database: $0) }
    }

    /// What `read` takes from a full index of `files`, which is built for it where `source` says so, and then removed unless it's kept.
    static func withIndex<Reading>(from source: IndexSource, files: [URL], _ read: (URL) throws -> Reading) async throws -> Reading {
        switch source {
        case .existing(let database):
            return try read(database)
        case .build(let kept, let resources):
            let folder = kept ?? FileManager.default.temporaryDirectory
                .appendingPathComponent("provenance-flow-index-\(UUID().uuidString)", isDirectory: true)
            defer { if kept == nil { try? FileManager.default.removeItem(at: folder) } }
            return try read(try await buildIndex(of: files, in: folder, resources: resources))
        }
    }

    /// Reads the placements of the full index at `database`.
    ///
    /// Refuses an index at another version, and one built without the page map, which places no page of another volume.
    /// Either would count fewer references than a reader's device draws, while the run reported success.
    static func read(database: URL) throws -> CitedPagePlacements {
        let index = try FullIndexFile(database)
        var versions: [String?] = []
        try index.each("SELECT MIN(index_version), MAX(index_version) FROM document_revisions") { versions = $0 }
        let current = String(IndexingPipeline.currentDateIndexVersion)
        guard versions == [current, current] else {
            throw ProvenanceFlowError.staleIndex(found: versions.map { $0 ?? "none" }.joined(separator: "…"), current: current)
        }

        var placements: [Key: [String?]] = [:]
        var intoOtherVolumes = 0, placedInOtherVolumes = 0
        try index.each("""
            SELECT source_volume_id, source_document_id, COALESCE(target_volume_id, source_volume_id),
                   COALESCE(cited_page_id, target_document_id),
                   CASE WHEN cited_page_id IS NULL THEN NULL ELSE target_document_id END
            FROM cross_references
            WHERE cited_page_id IS NOT NULL OR target_document_id LIKE 'pg%' OR target_document_id LIKE 'page%'
            ORDER BY rowid
            """) { row in
            // The page is read from the anchor by the grammar that reads the TEI's, so that the two sides agree on what a page is.
            guard let sourceVolume = row[0], let sourceDocument = row[1], let targetVolume = row[2], let anchor = row[3],
                  case .page(_, let page) = CrossRefGrammar.resolveDestination("#\(anchor)", volumeId: nil) else { return }
            placements[Key(sourceVolume: sourceVolume, sourceDocument: sourceDocument, targetVolume: targetVolume,
                           page: page), default: []].append(row[4])
            guard targetVolume != sourceVolume else { return }
            intoOtherVolumes += 1
            if row[4] != nil { placedInOtherVolumes += 1 }
        }
        guard intoOtherVolumes == 0 || placedInOtherVolumes > 0 else {
            throw ProvenanceFlowError.noPageMap(database.path, references: intoOtherVolumes)
        }
        return CitedPagePlacements(placements)
    }

    /// Builds a full index of `files` in `folder` through the kit's own pipeline, as `ResolvedEdgeIndexRunner.buildIndex`
    /// does, but with the app's data files in `resources`: without the page map among them, a reference to a page of
    /// another volume stays a reference to the volume.
    static func buildIndex(of files: [URL], in folder: URL, resources: URL) async throws -> URL {
        let volumes = folder.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        for file in files {
            let copy = volumes.appendingPathComponent(file.lastPathComponent)
            if FileManager.default.fileExists(atPath: copy.path) { try FileManager.default.removeItem(at: copy) }
            try FileManager.default.copyItem(at: file, to: copy)
        }
        let database = folder.appendingPathComponent("frus.db")
        let pipeline = try IndexingPipeline(
            fts5Store: try FTS5Store(databaseURL: database), databaseURL: database, volumesDirectory: volumes,
            resources: try IndexingResources.loading(fromDirectory: resources),
            concurrencyLimit: 6, defaults: InMemoryIndexingStampStore())
        generatorLog("[ProvenanceFlow] indexing \(files.count) volumes at version \(IndexingPipeline.currentDateIndexVersion) in \(folder.path)…")
        let started = Date()
        try await pipeline.indexAllVolumes()
        generatorLog("[ProvenanceFlow] indexed in \(Int(Date().timeIntervalSince(started))) s")
        return database
    }
}

// MARK: - FullIndexFile

/// A full index, open to be read.
final class FullIndexFile {

    private let path: String
    private var handle: OpaquePointer?

    /// Opens the index at `database`, or throws where there is none that SQLite can read.
    init(_ database: URL) throws {
        path = database.path
        guard sqlite3_open_v2(path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { throw unreadable }
    }

    deinit { sqlite3_close(handle) }

    /// Runs `sql` and gives each row's columns as text, a NULL as `nil`.
    func each(_ sql: String, _ body: ([String?]) -> Void) throws {
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        var step = sqlite3_prepare_v2(handle, sql, -1, &statement, nil)
        if step == SQLITE_OK { step = sqlite3_step(statement) }
        while step == SQLITE_ROW {
            body((0..<sqlite3_column_count(statement)).map { column in
                sqlite3_column_text(statement, column).map { String(cString: $0) }
            })
            step = sqlite3_step(statement)
        }
        guard step == SQLITE_DONE else { throw unreadable }
    }

    private var unreadable: ProvenanceFlowError {
        .unreadableIndex(path, handle.map { String(cString: sqlite3_errmsg($0)) } ?? "")
    }
}
