// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import CollectionAuthorityGeneratorCore
import CrossRefKit
import CrossRefValidationGeneratorCore
import FRUSCoreKit
import GeneratorKit
import SourceExplorerExportGeneratorCore
import SourceNoteKit

// MARK: - ProvenanceFlowIndexRunner

/// Builds `provenance-flow-index.json` (#764): the archival units FRUS's editors sent readers
/// *between* when they cross-referenced one document from another.
///
/// Two passes over the shippable corpus, both reusing code the app is already pinned to:
/// `DocumentNoteExtractor` + `SourceNoteParser` + `AuthorityLookup` +
/// `ExportClassification.derivedKeys` for each document's archival unit (the same four surfaces
/// `CollectionUsageIndexGenerator` uses, so the two artifacts agree on what a document belongs
/// to), and `RefHarvester` + `CrossRefGrammar` for the references (the same two the validator
/// uses, so an edge here is an edge there). A reference that gives a printed page leads where the
/// app's index placed it (``CitedPagePlacements``), and nowhere when the app left it on the page. A central file whose number had two
/// meanings is two units, by the year each document was filed in (``DocumentFilings``).
///
/// Entirely offline and deterministic.
///
/// Version history:
///   1.0 — Session 2026-08-08: #764
///   1.1 — #1693: an edge is a reference to a document or to a note in one
///   1.2 — 2026-12-13 (L128): a note's class is read by its volume's year, as the index reads it
///          (`RefDestination.citedDocument`), now that the grammar's twin reads a footnote anchor as
///          the app does, by the app's widened pattern
///   1.3 — 2026-12-22 (row L171, the owner's answer 739): a reference to a printed page counts where the app places it
///          on a document, read from a full index (`INDEX_DB`, or one the run builds)
///   1.4 — 2026-12-30 (row L208, the owner's answers 969 and 1003): the references between a collection and a central file
///   1.5 — 2026-12-31 (row L215, the owner's answer 1122): a number that the Department gave two meanings is two files
///          (``separateRenumbered(_:labels:filings:volumeYears:)``)
public enum ProvenanceFlowIndexRunner {

    /// The artifact schema version: 2 since a class key can end in its years.
    public static let schemaVersion = 2

    /// Reads configuration from the environment and runs the build.
    public static func run() async throws {
        let env = ProcessInfo.processInfo.environment
        try await run(
            volumesDir: URL(fileURLWithPath: env["VOLUMES_DIR"]
                ?? "/Users/jbotts/Development/frus/volumes", isDirectory: true),
            manifestPath: env["MANIFEST"] ?? "FRUSExplorer/Resources/manifest.json",
            collectionAuthorityPath: env["COLLECTION_AUTHORITY"]
                ?? "FRUSExplorer/Resources/collection-authority.json",
            decimalLabelsPath: env["DECIMAL_LABELS"] ?? "FRUSExplorer/Resources/decimal-class-labels.json",
            outputPath: env["OUTPUT"] ?? "FRUSExplorer/Resources/provenance-flow-index.json",
            generated: generatorDateStamp(override: env["GENERATED_DATE"]),
            index: indexSource(environment: env))
    }

    /// The full index a run reads: the one `INDEX_DB` names, or one it builds with the data files in `RESOURCES_DIR`, kept
    /// in `INDEX_DIR` when that is set.
    static func indexSource(environment env: [String: String]) -> CitedPagePlacements.IndexSource {
        if let database = env["INDEX_DB"] { return .existing(URL(fileURLWithPath: database)) }
        return .build(
            keptIn: env["INDEX_DIR"].map { URL(fileURLWithPath: $0, isDirectory: true) },
            resources: URL(fileURLWithPath: env["RESOURCES_DIR"] ?? "FRUSExplorer/Resources", isDirectory: true))
    }

    /// The parameterized build.
    public static func run(volumesDir: URL, manifestPath: String,
                           collectionAuthorityPath: String, decimalLabelsPath: String, outputPath: String,
                           generated: String, index source: CitedPagePlacements.IndexSource) async throws {
        let authority = try AuthorityLookup(
            indexURL: URL(fileURLWithPath: collectionAuthorityPath))
        let labels = try DecimalClassLabelTable(contentsOf: URL(fileURLWithPath: decimalLabelsPath))
        let shippable = try shippableVolumeIds(manifestPath: manifestPath)
        let allFiles = try VolumeCorpusEnumerator.volumeFiles(in: volumesDir)
        let files = allFiles.filter { shippable.contains(VolumeCorpusEnumerator.volumeId(for: $0)) }
        guard !files.isEmpty else { throw GeneratorError.noVolumes(volumesDir.path) }
        generatorLog("[ProvenanceFlow] \(files.count) shippable volumes")

        let read = try await CitedPagePlacements.withIndex(from: source, files: files) {
            (pages: try CitedPagePlacements.read(database: $0), filings: try DocumentFilings.read(database: $0))
        }
        let index = try build(files: files, authority: authority, pages: read.pages, labels: labels, filings: read.filings,
                              volumeYears: try volumeYears(manifestPath: manifestPath), generated: generated)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(index)
        try data.write(to: URL(fileURLWithPath: outputPath))

        let coverage = index.coverage
        generatorLog("""
        [ProvenanceFlow] done — \(data.count) bytes
          references:  \(coverage.referencesScanned) scanned, \
        \(coverage.referencesInsideDocuments) inside a document
          edges:       \(coverage.documentEdges) document-to-document, \
        \(coverage.pageEdges) of them by a printed page, \
        \(coverage.footnoteEdges) of them in footnotes, from \(coverage.volumesWithEdges) volumes
          collections: \(coverage.collections.joinedReferences) joined, \
        \(coverage.collections.betweenUnitReferences) between units, \
        \(coverage.collections.pairCount) pairs over \(coverage.collections.unitCount) units, \
        those between units from \(coverage.collections.volumesBetweenUnits) volumes
          classes:     \(coverage.classes.joinedReferences) joined, \
        \(coverage.classes.betweenUnitReferences) between units, \
        \(coverage.classes.pairCount) pairs over \(coverage.classes.unitCount) units, \
        those between units from \(coverage.classes.volumesBetweenUnits) volumes
          crossing:    \(index.crossing.toFiles.reduce(0) { $0 + $1.count }) from a collection to a file, \
        \(index.crossing.fromFiles.reduce(0) { $0 + $1.count }) from a file to a collection, \
        \(index.crossing.toFiles.count) and \(index.crossing.fromFiles.count) pairs over \
        \(index.crossing.collectionIds.count) collections and \(index.crossing.classKeys.count) files, \
        from \(index.crossing.volumes) volumes; \(index.crossing.alsoBetweenCollections) of them are between collections too
          two files:   \(index.renumbered.count) numbers had two meanings
          output: \(outputPath)
        """)
    }

    // MARK: - The build

    /// Scans `files` and aggregates. Pure apart from reading the volume bytes.
    ///
    /// - Parameters:
    ///   - files: The volumes.
    ///   - authority: What tells a document's collection.
    ///   - pages: Where the app places each reference to a printed page.
    ///   - labels: What the Department's manuals say a number means, or `nil`, which leaves each number one file.
    ///   - filings: When each document was filed.
    ///   - volumeYears: The years each volume covers.
    ///   - generated: The day to write.
    /// - Returns: The index.
    public static func build(files: [URL], authority: AuthorityLookup, pages: CitedPagePlacements,
                             labels: DecimalClassLabelTable? = nil, filings: DocumentFilings = DocumentFilings(),
                             volumeYears: [String: ClosedRange<Int>] = [:], generated: String) throws -> ProvenanceFlowIndex {
        let parser = SourceNoteParser()

        // Pass 1: every document's archival unit, and every volume's document-id inventory.
        var collectionOf: [String: String] = [:]      // "volume/document" → authority id
        var classOf: [String: String] = [:]           // "volume/document" → class key
        var documentIds: [String: Set<String>] = [:]  // volume → document xml:ids
        for file in files {
            let data = try Data(contentsOf: file)
            let volumeId = VolumeCorpusEnumerator.volumeId(for: file)
            documentIds[volumeId] = DocumentIdInventory.documentIds(in: data)
            let volumeYear = SourceNoteParser.volumeYear(ofVolumeId: volumeId)
            for note in DocumentNoteExtractor.extract(fromXML: data, volumeId: volumeId) where !note.documentId.isEmpty {
                let key = "\(volumeId)/\(note.documentId)"
                let parsed = parser.parse(note.note)
                if let record = authority.record(forParsed: parsed, note: note.note) {
                    collectionOf[key] = record.id
                }
                if let cls = ExportClassification
                    .derivedKeys(for: parsed, note: note.note, volumeYear: volumeYear).decimalClass {
                    classOf[key] = cls
                }
            }
        }

        // A number that had two meanings is two files, and each document counts under its own.
        let renumbered = labels.map {
            separateRenumbered(&classOf, labels: $0, filings: filings, volumeYears: volumeYears)
        } ?? [:]

        // Pass 2: every reference, resolved to a target document and joined to both units.
        var collectionFlows: [Pair: Int] = [:]
        var classFlows: [Pair: Int] = [:]
        var referencesScanned = 0
        var referencesInsideDocuments = 0
        var documentEdges = 0
        var pageEdges = 0
        var sameVolumeEdges = 0
        var footnoteEdges = 0
        var volumesWithEdges = 0
        var collectionJoined = 0, collectionSame = 0, collectionVolumes = 0
        var classJoined = 0, classSame = 0, classVolumes = 0
        var toFiles: [Pair: Int] = [:], fromFiles: [Pair: Int] = [:]
        var crossingVolumes = 0, crossingAlsoBetweenCollections = 0

        for volume in try references(in: files, documentIds: documentIds, pages: pages) {
            referencesScanned += volume.scanned
            referencesInsideDocuments += volume.insideDocuments
            documentEdges += volume.toDocuments.count
            if !volume.toDocuments.isEmpty { volumesWithEdges += 1 }
            let collectionsBefore = collectionJoined - collectionSame, classesBefore = classJoined - classSame
            var crosses = false

            for reference in volume.toDocuments {
                if reference.givesPage { pageEdges += 1 }
                if reference.isWithinOneVolume { sameVolumeEdges += 1 }
                // A footnote reference is the editor annotating the source document, not the
                // document's own text citing another. Counted because it is 95% of the corpus and
                // it is what the matrix actually measures.
                if reference.isInsideNote { footnoteEdges += 1 }

                let source = (collection: collectionOf[reference.source], file: classOf[reference.source])
                let target = (collection: collectionOf[reference.target], file: classOf[reference.target])
                if let from = source.collection, let to = target.collection {
                    collectionJoined += 1
                    if from == to { collectionSame += 1 }
                    collectionFlows[Pair(from: from, to: to), default: 0] += 1
                }
                if let from = source.file, let to = target.file {
                    classJoined += 1
                    if from == to { classSame += 1 }
                    classFlows[Pair(from: from, to: to), default: 0] += 1
                }
                // From one to the other: a document whose note gives a number counts under its file, and one whose note gives none
                // under its collection. Where the file's note names that very collection too, the reference stays inside it: five
                // do in index version 81, such as `frus1964-68v32`'s from d220 to d217, both of Central Files 1967–69.
                if let from = source.collection, source.file == nil, let to = target.file, target.collection != from {
                    toFiles[Pair(from: from, to: to), default: 0] += 1
                    crosses = true
                    if target.collection != nil { crossingAlsoBetweenCollections += 1 }
                } else if let from = source.file, let to = target.collection, target.file == nil, source.collection != to {
                    fromFiles[Pair(from: from, to: to), default: 0] += 1
                    crosses = true
                    if source.collection != nil { crossingAlsoBetweenCollections += 1 }
                }
            }
            if crosses { crossingVolumes += 1 }
            if collectionJoined - collectionSame > collectionsBefore { collectionVolumes += 1 }
            if classJoined - classSame > classesBefore { classVolumes += 1 }
        }

        // A run that joins nothing is a broken lookup, not an empty corpus.
        guard !collectionFlows.isEmpty else {
            throw ProvenanceFlowError.noFlows(edges: documentEdges, volumes: files.count)
        }

        let (collectionIds, collectionRows) = intern(collectionFlows)
        let (classKeys, classRows) = intern(classFlows)

        return ProvenanceFlowIndex(
            schemaVersion: schemaVersion,
            generated: generated,
            collectionIds: collectionIds,
            classKeys: classKeys,
            collectionFlows: collectionRows,
            classFlows: classRows,
            coverage: ProvenanceFlowIndex.Coverage(
                volumesScanned: files.count,
                volumesWithEdges: volumesWithEdges,
                referencesScanned: referencesScanned,
                referencesInsideDocuments: referencesInsideDocuments,
                documentEdges: documentEdges,
                pageEdges: pageEdges,
                sameVolumeEdges: sameVolumeEdges,
                footnoteEdges: footnoteEdges,
                collections: ProvenanceFlowIndex.AxisCoverage(
                    joinedReferences: collectionJoined, sameUnitReferences: collectionSame,
                    pairCount: collectionRows.count, unitCount: collectionIds.count,
                    volumesBetweenUnits: collectionVolumes),
                classes: ProvenanceFlowIndex.AxisCoverage(
                    joinedReferences: classJoined, sameUnitReferences: classSame,
                    pairCount: classRows.count, unitCount: classKeys.count, volumesBetweenUnits: classVolumes)),
            crossing: crossing(toFiles: toFiles, fromFiles: fromFiles, volumes: crossingVolumes,
                               alsoBetweenCollections: crossingAlsoBetweenCollections),
            renumbered: renumbered)
    }

    // MARK: - The references

    /// One reference from a document to a document.
    struct DocumentReference {
        /// The document it is printed in, as `"volume/document"`.
        let source: String
        /// The document it leads to, the same way.
        let target: String
        /// Whether the two are in one volume.
        let isWithinOneVolume: Bool
        /// Whether it is printed in a footnote and not in the document's text.
        let isInsideNote: Bool
        /// Whether it gives a printed page, which the app places on `target`, and not the document itself.
        let givesPage: Bool
    }

    /// One volume's references.
    struct VolumeReferences {
        /// Every `<ref target>` in the file.
        var scanned = 0
        /// Those inside a document.
        var insideDocuments = 0
        /// Those that lead from a document to a document.
        var toDocuments: [DocumentReference] = []
    }

    /// Each file's references, in `files`' order, those that give a printed page placed by `pages`.
    ///
    /// What the artifact and `ProvenanceFlowMeasurement` both count. Throws when `pages` was read from an index of other
    /// files, in either direction.
    static func references(in files: [URL], documentIds: [String: Set<String>],
                           pages: CitedPagePlacements) throws -> [VolumeReferences] {
        var pages = pages
        let volumes = try files.map { file in
            let sourceVolume = VolumeCorpusEnumerator.volumeId(for: file)
            let refs = RefHarvester.harvest(from: try Data(contentsOf: file))
            var volume = VolumeReferences(scanned: refs.count)
            for ref in refs {
                guard let sourceDocument = ref.enclosingDocument else { continue }
                volume.insideDocuments += 1
                let destination = CrossRefGrammar.resolveDestination(ref.rawTarget, volumeId: sourceVolume)
                let targetVolume: String, targetDocument: String, givesPage: Bool
                if let cited = destination.citedDocument {
                    // A document, or the document holding a footnote (#1693): the app's index stores
                    // a reference to a note as one to its document (#1613).
                    (targetVolume, targetDocument, givesPage) = (cited.volumeId ?? sourceVolume, cited.documentId, false)
                } else if case .page(let volumeId, let page) = destination {
                    let cited = volumeId ?? sourceVolume
                    guard let document = try pages.take(.init(
                        sourceVolume: sourceVolume, sourceDocument: sourceDocument, targetVolume: cited, page: page))
                    else { continue }
                    (targetVolume, targetDocument, givesPage) = (cited, document, true)
                } else {
                    continue
                }
                // The target must be a real document div in a shippable volume. Without this the
                // index-entry anchors the grammar reports as documents become phantom nodes, and so
                // do the sections the app places a few pages on.
                guard documentIds[targetVolume]?.contains(targetDocument) == true else { continue }
                volume.toDocuments.append(DocumentReference(
                    source: "\(sourceVolume)/\(sourceDocument)", target: "\(targetVolume)/\(targetDocument)",
                    isWithinOneVolume: targetVolume == sourceVolume, isInsideNote: ref.isInsideNote, givesPage: givesPage))
            }
            return volume
        }
        try pages.requireAllTaken { documentIds[$0]?.contains($1) == true }
        return volumes
    }

    // MARK: - Support

    /// An ordered unit pair, before interning.
    struct Pair: Hashable {
        let from: String
        let to: String
    }

    /// Interns a flow accumulator into a sorted vocabulary and sorted rows.
    static func intern(_ flows: [Pair: Int]) -> ([String], [ProvenanceFlowIndex.Flow]) {
        var units: Set<String> = []
        for pair in flows.keys {
            units.insert(pair.from)
            units.insert(pair.to)
        }
        let vocabulary = units.sorted()
        let indexOf = Dictionary(uniqueKeysWithValues: vocabulary.enumerated().map { ($1, $0) })
        let rows = flows
            .compactMap { pair, count -> ProvenanceFlowIndex.Flow? in
                guard let from = indexOf[pair.from], let to = indexOf[pair.to] else { return nil }
                return ProvenanceFlowIndex.Flow(source: from, target: to, count: count)
            }
            .sorted { ($0.source, $0.target) < ($1.source, $1.target) }
        return (vocabulary, rows)
    }

    /// Interns the references between collections and central files, both ways over one pair of vocabularies.
    static func crossing(toFiles: [Pair: Int], fromFiles: [Pair: Int], volumes: Int,
                         alsoBetweenCollections: Int) -> ProvenanceFlowIndex.Crossing {
        let collectionIds = Set(toFiles.keys.map(\.from)).union(fromFiles.keys.map(\.to)).sorted()
        let classKeys = Set(toFiles.keys.map(\.to)).union(fromFiles.keys.map(\.from)).sorted()
        let collectionAt = Dictionary(uniqueKeysWithValues: collectionIds.enumerated().map { ($1, $0) })
        let fileAt = Dictionary(uniqueKeysWithValues: classKeys.enumerated().map { ($1, $0) })
        func rows(_ flows: [Pair: Int], collection: KeyPath<Pair, String>, file: KeyPath<Pair, String>)
            -> [ProvenanceFlowIndex.Crossing.Link] {
            flows.compactMap { pair, count in
                guard let c = collectionAt[pair[keyPath: collection]], let f = fileAt[pair[keyPath: file]] else { return nil }
                return ProvenanceFlowIndex.Crossing.Link(collection: c, file: f, count: count)
            }
            .sorted { ($0.collection, $0.file) < ($1.collection, $1.file) }
        }
        return ProvenanceFlowIndex.Crossing(
            collectionIds: collectionIds, classKeys: classKeys,
            toFiles: rows(toFiles, collection: \.from, file: \.to), fromFiles: rows(fromFiles, collection: \.to, file: \.from),
            volumes: volumes, alsoBetweenCollections: alsoBetweenCollections)
    }

    /// The manifest's shippable volume-id set.
    public static func shippableVolumeIds(manifestPath: String) throws -> Set<String> {
        struct ManifestVolume: Decodable { let volumeId: String }
        let url = URL(fileURLWithPath: manifestPath)
        return Set(try JSONDecoder().decode([ManifestVolume].self,
                                            from: Data(contentsOf: url)).map(\.volumeId))
    }
}

// MARK: - ProvenanceFlowError

/// The fatal conditions this generator adds: each would write a file that counts too little, while the run reported success.
public enum ProvenanceFlowError: Error, CustomStringConvertible {
    /// The scan produced no joined flows at all.
    case noFlows(edges: Int, volumes: Int)
    /// The full index can't be read, with what SQLite said.
    case unreadableIndex(String, String)
    /// The full index was built at another version.
    case staleIndex(found: String, current: String)
    /// The full index was built without the page map, so it places no page of another volume.
    case noPageMap(String, references: Int)
    /// The full index was built from other files, with the first difference.
    case otherFiles(String)

    public var description: String {
        switch self {
        case .noFlows(let edges, let volumes):
            return """
            Refusing to write an empty flow index: \(edges) document-to-document references across \
            \(volumes) volumes joined to no collection pair at all. Check the authority path — an \
            index of zeroes disables the feature while the build exits 0.
            """
        case .unreadableIndex(let path, let message):
            return "The index at \(path) can't be read: \(message)"
        case .staleIndex(let found, let current):
            return "The index is at version \(found), not \(current). Build it again, or leave INDEX_DB out and the run builds one."
        case .noPageMap(let path, let references):
            return """
            The index at \(path) places none of its \(references) references to a page of another volume, so it was \
            built without cited-page-map.json. Build it with the app's data files (RESOURCES_DIR).
            """
        case .otherFiles(let difference):
            return "The index wasn't built from these volumes: \(difference)."
        }
    }
}
