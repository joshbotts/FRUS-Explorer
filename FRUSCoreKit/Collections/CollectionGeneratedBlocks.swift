// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - CollectionGeneratedBlockDataSource

/// Everything the real block resolvers read, injected by `CollectionContentAssembly`
/// (the production implementation is its `AssembledBlockDataSource`, wired to the
/// FTS5 index, the person rollup, the archival indexes the host passes in, and its store).
/// Tests supply a fixture implementation, so per-block resolution logic stays hermetic —
/// no SQLite, no SwiftData, no bundle resources.
///
/// All methods are **read-only** by contract: a data source must never download volumes,
/// never generate content, and answer identically for `.preview` and `.export` resolves.
///
/// Version history:
///   1.0 — Authoring Phase 6 (blocks): initial implementation
///   1.1 — 2026-10-27 (FRUS Explorer Light, S18b): moved into FRUSCoreKit with the blocks, public, so a host
///          outside the app supplies its own index and store
///   1.2 — L49: ``shortCitation(volumeId:documentId:printedNumber:)``, the short form the Chronology's rows print,
///          whose default is ``citation(volumeId:documentId:printedNumber:)``
///   1.3 — L50: ``volumeAnnotations``, the bundled file the line of coverage reads (`CollectionBlockCoverage`), whose
///          default is `nil`, so the Archives Visit packet's source, which resolves no block, and its stubs say nothing
///          of it (the third review's J35)
///   1.4 — L51: ``citedReferences(for:)``, ``citations(ofDocumentsOutside:)`` and ``shortVolumeCitation(volumeId:)``,
///          what *Documents Cited, Not Included* reads, each with a default, so the Archives Visit packet's source and its
///          stubs compile unchanged and list nothing
///   1.5 — L52: ``linkedTerms(for:)`` and ``printedParts(for:)``, what *Abbreviations & Terms* reads, each with a default,
///          so the packet's source and the stubs compile unchanged and list no term; a person mention carries the
///          editors' id (`PersonMention.ref`), which the Persons Index's rows are found by on the web page (decision 202)
@MainActor
public protocol CollectionGeneratedBlockDataSource {

    /// The history.state.gov-style citation for one document — the same manifest +
    /// formatter path document items use (header-independent: the formatter reads only
    /// volume metadata and the document number, so no volume XML is ever needed).
    /// Falls back to `"volumeId/documentId"` for unknown volumes.
    ///
    /// `printedNumber` is what ``documentNumbers(for:)`` returned for the document (`nil` when
    /// the document is not indexed); the citation names `CitableDocumentNumber.resolve` of it
    /// (#1406). A caller that passes `nil` for an indexed document drops every number that only
    /// the volume knows — `eta_d1`'s `ETA–1`, `appA`'s `331` — while `d373a` survives it, because
    /// `resolve` still reads `373a` out of the id (and the Potsdam `d710a-1` is number-less
    /// either way).
    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String

    /// The short form of one document (L49; `FRUSShortCitation`), "_FRUS_, 1946, vol. VI, doc. 475.", which a block
    /// prints where it names a document the collection prints in full: the Chronology's rows. The Bibliography keeps
    /// ``citation(volumeId:documentId:printedNumber:)``. `printedNumber` as for that. The default is the full
    /// citation, for a host that makes no short form; the collection's own data source makes one.
    func shortCitation(volumeId: String, documentId: String, printedNumber: String?) -> String

    /// The printed document numbers the index stores for the documents
    /// (`IndexingPipeline.documentNumbersByKey`), keyed `"volumeId/documentId"` — fetched once
    /// per block or packet and passed back into ``citation(volumeId:documentId:printedNumber:)``
    /// (#1406). Unindexed documents are absent.
    func documentNumbers(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: String]

    /// Structured date metadata (`document_dates`) keyed by `"volumeId/documentId"`.
    /// Documents with no indexed date are simply absent from the result.
    func dateMetadata(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [String: DocumentDateMetadata]

    /// The parsed per-document source-note rows (`document_sources`) for the given
    /// documents. Documents whose source note was never indexed are absent.
    func documentSources(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [CollectionGeneratedBlocks.SourceRecord]

    /// The NARA Catalog resolution for an archival collection, or `nil`: the document resolution
    /// (`ArchivalResolver.documentResolution`), through its lot alone, over the indexes the host loaded.
    func archivalResolution(recordGroup: String?, lotFile: String?)
        -> CollectionGeneratedBlocks.ArchivalLink?

    /// Person mentions in the given documents, resolved through the materialised
    /// People-browser rollup (`person_rollup` — one element per identity × mentioning
    /// document). Empty when the rollup hasn't been built, matching the People browser.
    func personMentions(
        for documents: [(volumeId: String, documentId: String)]
    ) async -> [CollectionGeneratedBlocks.PersonMention]

    /// Every user tag with the documents it reaches — the Phase 3 union of
    /// `ResearchNote.userTagIds` and `DocumentTagAssignment`
    /// (`CollectionGeneratedBlocks.tagDocumentRefs`). The thematic block intersects
    /// each tag's reach with the collection membership itself.
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord]

    /// What each catalogue volume's editors marked, counted by volume: the bundled `volume-annotations-index.json`
    /// (L50), which the line of coverage reads to say what a block can fill from the collection's volumes
    /// (`CollectionBlockCoverage`). `nil` where the host has none, and then no block prints the line. The default is
    /// `nil`; the collection's own data source passes the host's (`CollectionContentDataSource.volumeAnnotations`).
    var volumeAnnotations: VolumeAnnotationsIndex? { get }

    /// The references the documents' notes make (L51), each as the index resolved it, with the page a page pass chose
    /// a document by and how (decision 190): what *Documents Cited, Not Included* lists. The collection's own data source
    /// passes the host's (`CollectionContentDataSource.citedReferences(for:)`). The default is none.
    func citedReferences(for documents: [(volumeId: String, documentId: String)]) async -> [CitedReference]

    /// The full citation of each document of `documents`, which the collection does not hold, keyed
    /// `"volumeId/documentId"` (L51): read as the Bibliography's are, its printed number and, for a Chicago or Turabian
    /// note, its heading, from the index where the device holds the document. The default cites each by
    /// ``citation(volumeId:documentId:printedNumber:)`` with the number ``documentNumbers(for:)`` gives it.
    func citations(ofDocumentsOutside documents: [(volumeId: String, documentId: String)]) async -> [String: String]

    /// A volume's short form (L49's `FRUSShortCitation.volume(in:)`), "_FRUS_, 1943, vol. III", in the collection's
    /// style: what *Documents Cited, Not Included* names a page by (L51), and *Abbreviations & Terms* a definition's
    /// volume by where the collection spans volumes (L52). The default is the volume's id.
    func shortVolumeCitation(volumeId: String) -> String

    /// The terms of their volumes' lists that the documents link (L52; decisions 172 and 189), each with the volume's
    /// definition and the parts of its document that link it (decision 188): index version 76's `term_mentions`, read
    /// as the Persons Index reads the people's, which *Abbreviations & Terms* lists. The default is none.
    func linkedTerms(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.TermMention]

    /// The parts of each document the collection prints (L52; decision 188), keyed `"volumeId/documentId"`: its text,
    /// heading, footnotes and source note as its settings resolve them (`CollectionContentAssembly.printedParts`), which
    /// *Abbreviations & Terms* keeps a term by. A document the answer leaves out prints every part but the `@ana` lists
    /// (``TermMentionParts/printedInFull``), as *Full text with everything* does; the default answers none.
    func printedParts(for documents: [(volumeId: String, documentId: String)]) -> [String: TermMentionParts]
}

extension CollectionGeneratedBlockDataSource {

    /// No references (L51), for a data source that resolves no block, the Archives Visit packet's, and a test's.
    public func citedReferences(for documents: [(volumeId: String, documentId: String)]) async -> [CitedReference] { [] }

    /// Each document by ``citation(volumeId:documentId:printedNumber:)`` with the number the source gives it (L51).
    public func citations(ofDocumentsOutside documents: [(volumeId: String, documentId: String)]) async
        -> [String: String] {
        let numbers = await documentNumbers(for: documents)
        var citations: [String: String] = [:]
        for document in documents {
            let key = "\(document.volumeId)/\(document.documentId)"
            citations[key] = citation(volumeId: document.volumeId, documentId: document.documentId,
                                      printedNumber: numbers[key])
        }
        return citations
    }

    /// The volume's id (L51), for a data source that makes no short form.
    public func shortVolumeCitation(volumeId: String) -> String { volumeId }

    /// No terms (L52), for a data source that resolves no block, the Archives Visit packet's, and a test's.
    public func linkedTerms(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.TermMention] { [] }

    /// No document's settings (L52): every document prints every part but the `@ana` lists.
    public func printedParts(for documents: [(volumeId: String, documentId: String)]) -> [String: TermMentionParts] {
        [:]
    }

    /// The full citation (L49), for a data source that makes no short form: the Archives Visit packet's, which resolves
    /// no Chronology, and a test's.
    public func shortCitation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        citation(volumeId: volumeId, documentId: documentId, printedNumber: printedNumber)
    }

    /// No annotations file (L50), for a data source that resolves no block, the Archives Visit packet's, and a test's:
    /// no block prints the line of coverage.
    public var volumeAnnotations: VolumeAnnotationsIndex? { nil }
}

// MARK: - CollectionGeneratedBlocks

/// The block-resolution seam (Authoring Phase 6): turns a generated entry's block type
/// plus the collection's resolved document membership into the pre-resolved
/// `CollectionGeneratedBlock` payload exporters render. Called by
/// `CollectionContentAssembly` — the single resolve pipeline, which the app's
/// `CollectionContentResolver` runs — so `.preview` and `.export` produce identical blocks
/// by construction (block resolution is read-only: it never downloads volumes and never
/// generates content).
///
/// ## Per-block data paths (all read-only, all already-indexed data)
/// - **Bibliography** — the same citation path document items use, deduplicated by
///   `(volumeId, documentId)` and sorted by volume then document number (series order —
///   FRUS citations have no author-first form, so alphabetical-by-author doesn't apply).
/// - **Chronology** — `document_dates` metadata, formatted at its true precision
///   (year/month/day); date order, membership order breaking ties; undated documents in
///   a trailing "Undated" group.
/// - **Sources & Archives** — `document_sources` structured rows grouped by archival
///   collection, enriched with the bundled NARA Catalog resolutions (lot file first,
///   else record group); referencing documents listed beneath at indent 1.
/// - **Persons Index** — `person_mentions` joined through the materialised People-browser
///   rollup (`person_rollup`); clustering is NEVER reimplemented here. Threshold: a
///   person appears when mentioned in ≥ 2 of the collection's documents if the
///   collection has ≥ 4 documents, else ≥ 1 (no knob — small collections list everyone,
///   larger ones filter walk-on mentions).
/// - **Thematic Index** — user tags via the Phase 3 union (notes + direct assignments),
///   intersected with the membership; tags reaching no collection document are skipped.
/// - **Documents Cited, Not Included** (L51) — the documents' references as the index resolved them
///   (`cross_references`, with index version 76's page and resolution), less what the collection holds; a page the
///   index could not settle to one document is named as the page the editors cited (decision 190).
/// - **Abbreviations & Terms** (L52) — the terms the documents link (`term_mentions`, index version 76), each kept
///   where a part of its document that links it prints (decision 188), one row for each volume's entry and spelling,
///   with the volume's definition; its line says what it leaves out.
/// - **Archival Files Cited** (L53) — the archival files the documents' footnotes name (`external_citations`, read
///   through the Archives Visit packet's refinement of the data source, `TripPacketReferenceDataSource`), grouped by
///   file, each note under its file with the editors' words; its line says which kinds of file the footnote grammar
///   reads, for which years (decisions 191 and 196).
///
/// Rows are **never serialized** (not into `.fruscollection` files, not into SwiftData):
/// only the block TYPE persists, and every device re-resolves rows against its own data.
/// Every block that resolves to nothing renders one localized "nothing to list" row —
/// never an empty section — except where its line of coverage (L50) says that none of the
/// collection's volumes gives it anything, which then stands in that row's place.
///
/// ## The line of coverage (L50)
/// A block that fills from what the volumes' editors marked (`coverageLayer`: the Persons Index from the people they
/// tagged, Sources & Archives from their source notes) carries a line under its title where some of the collection's
/// volumes give it nothing (`CollectionGeneratedBlock.coverageLine`, the rule `CollectionBlockCoverage`'s). The line
/// reads the data source's `volumeAnnotations`, and counts as giving the block every volume it lists something of.
///
/// Version history:
///   1.0 — Authoring Phase 6 (core): the seam + placeholder resolution for all types
///   1.1 — Authoring Phase 6 (blocks): the five real resolvers behind the injected
///          `CollectionGeneratedBlockDataSource`; placeholders removed
///   1.2 — Authoring Phase 6 review fixes: persons-index ordering made deterministic
///          across launches (identity key breaks canonical-name ties — Dictionary
///          iteration order is seeded per launch and `sorted(by:)` is not stable)
///   1.3 — #1406: a block fetches its documents' printed numbers once
///          (`documentNumbers(for:)`) and every citation, "Document N" token and the
///          bibliography's order read them through `CitableDocumentNumber` — so `d373a` is
///          "Document 373a" rather than "Document d373a" or a citation with no number
///   1.4 — 2026-10-25 (FRUS Explorer Light, S18a): the block types' vocabulary, `CollectionGeneratedBlockType`, is
///          FRUSCoreKit's (`FRUSCoreKit/Collections/CollectionGeneratedBlockType.swift`), with the export payloads
///          that name it; resolution stays here
///   1.5 — 2026-10-27 (FRUS Explorer Light, S18b): moved into FRUSCoreKit, public with its data source and records,
///          so a host outside the app resolves the five blocks over its own index and store; the chronology's
///          dates print in the locale the caller passes, `.autoupdatingCurrent` by default, which they always did;
///          `tagDocumentRefs`, the tag union the Thematic Index reads, over values, which the app's
///          `CollectionDocumentDiscovery.tagDocumentRefs` reads too
///   1.6 — 2026-10-28 (FRUS Explorer Light, S18d): `tagDocumentRefs` is public, unchanged, for the Tags tab of
///          a host's Add Documents
///   1.7 — L58: the Note on the Text is a block type the seam does not resolve (the third review's J18): the
///          assembly writes it from the resolved entries (`CollectionNoteOnTheText`), and asked here it lists nothing
///   1.8 — L49: the Chronology's rows name each document by its short form (the data source's `shortCitation`),
///          since the collection prints the document in full; the Bibliography keeps the full citation
///   1.9 — L50: the line of coverage (the Collections design's §8.2, A1): the Persons Index and Sources & Archives say
///          what the collection's volumes give them, and where none gives anything the line is the block's only line
///   1.10 — L51: *Documents Cited, Not Included* (the design's A4), with its line of coverage, the references to
///          documents the volumes give it
///   1.11 — L52: *Abbreviations & Terms* (the design's A2), whose line says too what it leaves out of what the documents
///          link (DATA-7); its rows and the Persons Index's carry what leads to them on the web page
///          (`CollectionGeneratedRow.linkTargets`; decisions 174 and 202)
///   1.12 — L53: *Archival Files Cited* (the design's A3), read from `external_citations` through the packet's refinement
///          of the data source (`TripPacketReferenceDataSource`, J35), so no requirement is added here and every other
///          source lists nothing; its line, which says what the footnote grammar reads, prints whatever it lists
public enum CollectionGeneratedBlocks {

    /// Resolves one generated block from the collection's resolved document membership.
    ///
    /// - Parameters:
    ///   - type: The block type to resolve.
    ///   - documents: The collection's resolved document membership — `(volumeId,
    ///     documentId)` in collection order, deduplicated (the same universe the A10
    ///     related-documents line uses; for smart collections it is the resolved search
    ///     result set, so blocks work there identically).
    ///   - dataSource: The read-only data seam (see
    ///     `CollectionGeneratedBlockDataSource`).
    ///   - locale: The locale the chronology's dates print in: the device's, which the app passes by
    ///     default, or a host's own, so a host on another platform prints the app's dates.
    /// - Returns: The pre-resolved block payload; never empty — a block with nothing to
    ///   list carries one localized explanatory row, or its line of coverage where none of the
    ///   collection's volumes gives it anything (L50).
    @MainActor
    public static func resolve(
        type: CollectionGeneratedBlockType,
        documents: [(volumeId: String, documentId: String)],
        dataSource: some CollectionGeneratedBlockDataSource,
        locale: Locale = .autoupdatingCurrent
    ) async -> CollectionGeneratedBlock {
        // Every block names documents by number — in a citation or a "Document N" token — so the
        // printed numbers are read once, here, for all of them (#1406).
        let numbers = await dataSource.documentNumbers(for: documents)
        let rows: [CollectionGeneratedRow]
        // The volumes the rows list something of (L50): each gives the block its layer, whatever the file says.
        var listedFrom: Set<String> = []
        // What the block leaves out of what the documents give it (L52): *Abbreviations & Terms*' terms the collection
        // does not print, which its line says after the line of coverage.
        var leftOut: TermsLeftOut?
        switch type {
        case .bibliography:
            rows = bibliographyRows(documents: documents, numbers: numbers, dataSource: dataSource)
        case .chronology:
            rows = await chronologyRows(documents: documents, numbers: numbers,
                                        dataSource: dataSource, locale: locale)
        case .archivalSources:
            let listing = await archivalSourceRows(documents: documents, numbers: numbers,
                                                   dataSource: dataSource)
            rows = listing.rows
            listedFrom = listing.volumes
        case .personsIndex:
            let listing = await personsIndexRows(documents: documents, numbers: numbers,
                                                 dataSource: dataSource)
            rows = listing.rows
            listedFrom = listing.volumes
        case .thematicIndex:
            rows = await thematicIndexRows(documents: documents, numbers: numbers,
                                           dataSource: dataSource)
        case .documentsCited:
            let listing = await documentsCitedRows(documents: documents, numbers: numbers,
                                                   dataSource: dataSource)
            rows = listing.rows
            listedFrom = listing.volumes
        case .abbreviations:
            let listing = await abbreviationsRows(documents: documents, numbers: numbers, dataSource: dataSource)
            rows = listing.rows
            listedFrom = listing.volumes
            leftOut = listing.leftOut
        case .archivalFilesCited:
            rows = await archivalFilesCitedRows(documents: documents, numbers: numbers, dataSource: dataSource)
        case .noteOnTheText:
            // Not a list of the documents (the third review's J18): the assembly writes the Note from the resolved
            // entries (`CollectionNoteOnTheText`) and never asks the seam for it. Asked here, with the membership
            // alone, it has nothing to say.
            rows = []
        }
        let coverage = type.coverageLayer.flatMap {
            CollectionBlockCoverage(layer: $0, volumeIds: documents.map(\.volumeId),
                                    index: dataSource.volumeAnnotations, listedFrom: listedFrom)
        }
        // What the block leaves out, after what the volumes give it (L52): one paragraph, as the line has always printed.
        let omission = leftOut?.line(locale: locale)
        // What the block lists, said on every page that prints it (L53): *Archival Files Cited*'s kinds of file by years.
        let statement = type == .archivalFilesCited ? archivalFilesCitedLine : nil
        let line = [coverage?.line(locale: locale), omission, statement].compactMap { $0 }.joined(separator: " ")
        // Where no volume gives the block anything, or it leaves out all it was given, its line says so and why, in the
        // place of "Nothing to list".
        let standsForTheEmptyRow = rows.isEmpty && (coverage?.givesNothing == true || omission != nil)
        return CollectionGeneratedBlock(
            type: type,
            title: type.displayName,
            rows: rows.isEmpty && !standsForTheEmptyRow ? [CollectionGeneratedRow(text: emptyRowText)] : rows,
            coverageLine: line.isEmpty ? nil : line)
    }

    /// The "nothing to list" row every block falls back to — a block never renders as
    /// a bare title over an empty list.
    public static var emptyRowText: String {
        String(localized: "collection.generated.emptyRow",
               defaultValue: "Nothing to list — this collection’s documents provided no entries for this block.")
    }

    // MARK: - Data records

    /// One parsed `document_sources` row: the structured archival-provenance fields the
    /// indexer extracted from a document's source note, plus the raw note text as the
    /// grouping fallback when nothing structured was recognized.
    public struct SourceRecord: Sendable {
        /// The document's volume.
        public let volumeId: String
        /// The document's id within the volume.
        public let documentId: String
        /// The holding repository (e.g. "National Archives"), when parsed.
        public let repository: String?
        /// The NARA record-group number (e.g. `"59"`), when parsed.
        public let recordGroup: String?
        /// The lot-file citation (e.g. `"64 D 199"`), when parsed.
        public let lotFile: String?
        /// The series/collection name, when parsed.
        public let seriesName: String?
        /// The raw source-note text (grouping fallback for unrecognized citations).
        public let rawText: String
        /// The parser's classification of the citation form — see
        /// `DocumentArchivalSource.citationEra`. Carried so the trip packet can reach
        /// `SourceProvenanceCategory` without a second classifier (#830 T-2).
        public let citationEra: String?

        /// Creates a source record.
        public init(volumeId: String, documentId: String, repository: String?,
             recordGroup: String?, lotFile: String?, seriesName: String?, rawText: String,
             citationEra: String? = nil) {
            self.volumeId = volumeId
            self.documentId = documentId
            self.repository = repository
            self.recordGroup = recordGroup
            self.lotFile = lotFile
            self.seriesName = seriesName
            self.rawText = rawText
            self.citationEra = citationEra
        }
    }

    /// A resolved NARA Catalog link for an archival collection: the authority title and
    /// the `catalog.archives.gov` URL string (rows carry URL strings, not `URL`).
    public struct ArchivalLink: Sendable {
        /// The catalog record's authority title.
        public let title: String
        /// The canonical catalog URL string.
        public let urlString: String

        /// Creates an archival link.
        public init(title: String, urlString: String) {
            self.title = title
            self.urlString = urlString
        }
    }

    /// One person identity × mentioning document pair from the People-browser rollup, with the editors' id the document
    /// names the person by, where the source reads it (L52), which the person's row is found by on the web page.
    public struct PersonMention: Sendable {
        /// Stable identity key (the rollup id, stringified) — mentions with the same
        /// key are the same person.
        public let identityKey: String
        /// The rollup's canonical display name.
        public let name: String
        /// The rollup's description (front-matter role text), when available.
        public let description: String?
        /// The rollup's role classification, when available.
        public let role: String?
        /// The mentioning document's volume.
        public let volumeId: String
        /// The mentioning document's id.
        public let documentId: String
        /// The editors' id of the person in the document's volume (`person_mentions.person_ref`), bare, or `nil` where
        /// the source does not read it (L52): a link to that id in the document's text leads to the person's row.
        public let ref: String?

        /// Creates a person-mention record.
        public init(identityKey: String, name: String, description: String?, role: String?,
             volumeId: String, documentId: String, ref: String? = nil) {
            self.identityKey = identityKey
            self.name = name
            self.description = description
            self.role = role
            self.volumeId = volumeId
            self.documentId = documentId
            self.ref = ref
        }
    }

    /// One term a document links (L52; decisions 172, 188 and 189): its volume's entry, by the editors' id, with the
    /// volume's word and definition, and the parts of the document that link it, OR'd over the document. An entry that
    /// lists two spellings is two entries, each its own id and word.
    public struct TermMention: Sendable {
        /// The document's volume, whose list the entry is in.
        public let volumeId: String
        /// The document's id.
        public let documentId: String
        /// The entry's id in the volume's list, bare: `t_Dept1`.
        public let ref: String
        /// The term as the list prints it: `Dept`.
        public let term: String
        /// The list's definition: "Department (usually the Department of State)"; `nil` where it gives none.
        public let definition: String?
        /// The parts of the document that link it.
        public let parts: TermMentionParts

        /// Creates a term-mention record.
        public init(volumeId: String, documentId: String, ref: String, term: String, definition: String?,
                    parts: TermMentionParts) {
            self.volumeId = volumeId
            self.documentId = documentId
            self.ref = ref
            self.term = term
            self.definition = definition
            self.parts = parts
        }
    }

    /// One user tag with every document it reaches (union of note tags and direct
    /// assignments), before intersection with the collection membership.
    public struct TagRecord: Sendable {
        /// The tag's display name.
        public let name: String
        /// The documents the tag reaches, deduplicated.
        public let documents: [(volumeId: String, documentId: String)]

        /// Creates a tag record.
        public init(name: String, documents: [(volumeId: String, documentId: String)]) {
            self.name = name
            self.documents = documents
        }
    }

    // MARK: - Bibliography

    /// Bibliography rows: one full citation per distinct document, sorted by volume id
    /// then document number — series order, the order a reader consults FRUS. (FRUS
    /// document citations have no author-first form, so the classic alphabetical-by-
    /// author bibliography ordering does not apply; volume + document order is the
    /// scholarly-sensible equivalent and is stable across devices.)
    ///
    /// The number is the printed one (`CitableDocumentNumber`), compared the way Finder
    /// compares names, so `373a` sorts between `373` and `374` (#1406 — it used to sort after
    /// every numbered document, because only `d` + an integer had a number at all).
    @MainActor
    private static func bibliographyRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) -> [CollectionGeneratedRow] {
        // Defensive dedupe (membership arrives deduplicated, but the block's contract
        // is "each document cited once" regardless of caller).
        var seen = Set<String>()
        let distinct = documents.filter { seen.insert(documentKey($0)).inserted }
        let sorted = distinct.sorted { a, b in
            if a.volumeId != b.volumeId {
                return a.volumeId.localizedStandardCompare(b.volumeId) == .orderedAscending
            }
            switch (documentNumber(a, numbers: numbers), documentNumber(b, numbers: numbers)) {
            case (let x?, let y?):
                let order = x.localizedStandardCompare(y)
                if order != .orderedSame { return order == .orderedAscending }
                return a.documentId.localizedStandardCompare(b.documentId) == .orderedAscending
            case (_?, nil):        return true
            case (nil, _?):        return false
            case (nil, nil):
                return a.documentId.localizedStandardCompare(b.documentId) == .orderedAscending
            }
        }
        return sorted.map {
            CollectionGeneratedRow(text: dataSource.citation(
                volumeId: $0.volumeId, documentId: $0.documentId,
                printedNumber: numbers[documentKey($0)]))
        }
    }

    // MARK: - Chronology

    /// Chronology rows: dated documents ascending by `date_iso` (membership order
    /// breaking ties), each as a precision-honest date + the document's short form (L49;
    /// `shortCitation(volumeId:documentId:printedNumber:)`), since the collection prints the document in full;
    /// undated documents follow in a trailing "Undated" group (a heading row with the
    /// documents indented beneath it).
    @MainActor
    private static func chronologyRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource,
        locale: Locale
    ) async -> [CollectionGeneratedRow] {
        let metadata = await dataSource.dateMetadata(for: documents)

        var dated: [(index: Int, doc: (volumeId: String, documentId: String),
                     meta: DocumentDateMetadata)] = []
        var undated: [(volumeId: String, documentId: String)] = []
        for (i, doc) in documents.enumerated() {
            if let meta = metadata[documentKey(doc)] {
                dated.append((i, doc, meta))
            } else {
                undated.append(doc)
            }
        }
        // ISO `yyyy-MM-dd` strings sort correctly as strings; membership order breaks ties.
        dated.sort {
            ($0.meta.dateISO, $0.index) < ($1.meta.dateISO, $1.index)
        }

        var rows: [CollectionGeneratedRow] = dated.map { item in
            CollectionGeneratedRow(
                text: dateLabel(for: item.meta, locale: locale),
                secondaryText: dataSource.shortCitation(volumeId: item.doc.volumeId,
                                                        documentId: item.doc.documentId,
                                                        printedNumber: numbers[documentKey(item.doc)]))
        }
        if !undated.isEmpty {
            rows.append(CollectionGeneratedRow(
                text: String(localized: "collection.generated.chronology.undated",
                             defaultValue: "Undated")))
            rows.append(contentsOf: undated.map {
                CollectionGeneratedRow(text: dataSource.shortCitation(
                                            volumeId: $0.volumeId, documentId: $0.documentId,
                                            printedNumber: numbers[documentKey($0)]),
                                       indentLevel: 1)
            })
        }
        return rows
    }

    /// Formats a date at its true stored precision — "1969", "February 1969", or the
    /// long day form — honest to the source TEI rather than the padded ISO value.
    /// A range (`dateISOMax` differing from `dateISO`) renders as "start – end".
    private static func dateLabel(for meta: DocumentDateMetadata, locale: Locale) -> String {
        let start = dateLabel(iso: meta.dateISO, precision: meta.precision, locale: locale)
        if let maxISO = meta.dateISOMax, maxISO != meta.dateISO {
            return "\(start) – \(dateLabel(iso: maxISO, precision: meta.precision, locale: locale))"
        }
        return start
    }

    /// Formats one padded ISO date string (`yyyy-MM-dd`) at the given precision.
    /// `nil` precision (legacy rows) formats at day granularity, matching the stored
    /// normalized value. Falls back to the raw string when it cannot be parsed. `locale` is the
    /// caller's (`resolve`'s), the device's by default.
    private static func dateLabel(iso: String, precision: DatePrecision?, locale: Locale) -> String {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard let year = parts.first else { return iso }
        var comps = DateComponents()
        comps.year = year
        comps.month = parts.count > 1 ? parts[1] : 1
        comps.day = parts.count > 2 ? parts[2] : 1
        guard let date = Calendar(identifier: .gregorian).date(from: comps) else { return iso }
        let formatter = DateFormatter()
        formatter.locale = locale
        switch precision ?? .day {
        case .year:  formatter.dateFormat = "yyyy"
        case .month: formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        case .day:   formatter.dateStyle = .long
        }
        return formatter.string(from: date)
    }

    // MARK: - Sources & Archives

    /// Sources & Archives rows: the documents' `document_sources` rows grouped by
    /// archival collection — key `(repository, recordGroup, lotFile, seriesName)`, with
    /// the raw note text as the grouping fallback when nothing structured was parsed —
    /// sorted by label. Each group row carries the bundled NARA Catalog resolution
    /// (authority title + catalog link) when one exists; the referencing documents
    /// follow at indent 1, in collection order. With the rows, the volumes whose documents they list (L50).
    @MainActor
    private static func archivalSourceRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> Listing {
        let records = await dataSource.documentSources(for: documents)
        guard !records.isEmpty else { return Listing() }
        let recordsByKey = Dictionary(records.map { (documentKey(($0.volumeId, $0.documentId)), $0) },
                                      uniquingKeysWith: { first, _ in first })

        // Group in membership order so document lists come out in collection order.
        var groups: [String: SourceGroup] = [:]
        var order: [String] = []
        var volumes: Set<String> = []
        for doc in documents {
            guard let record = recordsByKey[documentKey(doc)] else { continue }
            let key = groupKey(for: record)
            if groups[key] == nil {
                groups[key] = SourceGroup(record: record)
                order.append(key)
            }
            groups[key]?.docs.append(doc)
            volumes.insert(doc.volumeId)
        }

        let multiVolume = spansMultipleVolumes(documents)
        let sortedGroups = order
            .compactMap { groups[$0] }
            .sorted { label(for: $0.record).localizedStandardCompare(label(for: $1.record))
                == .orderedAscending }

        var rows: [CollectionGeneratedRow] = []
        for group in sortedGroups {
            let link = dataSource.archivalResolution(recordGroup: group.record.recordGroup,
                                                     lotFile: group.record.lotFile)
            rows.append(CollectionGeneratedRow(
                text: label(for: group.record),
                secondaryText: link?.title,
                url: link?.urlString))
            rows.append(contentsOf: group.docs.map {
                CollectionGeneratedRow(text: referenceRowText($0, multiVolume: multiVolume,
                                                              numbers: numbers),
                                       indentLevel: 1)
            })
        }
        return Listing(rows: rows, volumes: volumes)
    }

    /// The display label, shared with the trip packet (#830 T-2) so a packet target reads
    /// like a Sources-block group. The grouping KEY is no longer shared: Archive Visits
    /// Phase 1 moved the packet to form-aware unit-grain keys (`TripPacketBuilder.targetKey`),
    /// because this block's key rides the per-document file identifier for central files —
    /// document grain, which is right for a per-volume outline and wrong for a research target.
    static func tripPacketLabel(for record: SourceRecord) -> String { label(for: record) }

    private static func groupKey(for record: SourceRecord) -> String {
        let structured = [record.repository, record.recordGroup,
                          record.lotFile, record.seriesName]
        if structured.contains(where: { !($0 ?? "").isEmpty }) {
            return "s|" + structured.map { $0 ?? "" }.joined(separator: "|")
        }
        return "r|" + record.rawText
    }

    /// The display label for an archival collection group: series name, lot file,
    /// record group, and repository in that order (most to least specific), joined with
    /// commas. Falls back to the truncated raw note text when nothing was parsed.
    private static func label(for record: SourceRecord) -> String {
        var parts: [String] = []
        if let series = record.seriesName, !series.isEmpty { parts.append(series) }
        if let lot = record.lotFile, !lot.isEmpty {
            parts.append(String(localized: "collection.generated.sources.lot",
                                defaultValue: "Lot \(lot)"))
        }
        // `document_sources.record_group` stores TWO forms, and the difference is provenance,
        // not meaning: where a citation names its record group the parser captures a bare
        // "59"; where it names none (a decimal file number does not) the parser infers one and
        // writes the literal "RG-59". Interpolating the latter after "RG " printed
        // "…, RG RG-59, Department of State". Source Explorer hit this exact bug and patched it
        // (`SourceExplorerView.swift:466`); this surface never got the fix, and 93% of the
        // corpus's export groups carry the prefixed form.
        if let rg = CollectionKeying.bareRG(record.recordGroup), !rg.isEmpty {
            parts.append(String(localized: "collection.generated.sources.recordGroup",
                                defaultValue: "RG \(rg)"))
        }
        if let repo = record.repository, !repo.isEmpty { parts.append(repo) }
        if parts.isEmpty {
            let trimmed = record.rawText.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.count > 140 ? String(trimmed.prefix(140)) + "…" : trimmed
        }
        return parts.joined(separator: ", ")
    }

    // MARK: - Persons Index

    /// Persons Index rows: rollup identities mentioned in the collection's documents,
    /// alphabetical by canonical name (identity key breaks ties, so equal-named
    /// identities keep a stable order across launches). **Threshold heuristic (no knob):** with ≥ 4
    /// documents in the collection a person must be mentioned in ≥ 2 of them (filters
    /// walk-on mentions); smaller collections list every mentioned person (≥ 1) — a
    /// 2-document collection would otherwise produce a near-empty index. Each row is the
    /// name plus description/role and a "Documents N, M, …" reference list (document
    /// numbers, falling back to ids; volume-qualified when the collection spans volumes).
    /// With the rows, the volumes whose documents they list (L50). Each row carries the editors' ids its identity's
    /// mentions name (L52), which its name's links on the web page lead to it by (decision 202).
    @MainActor
    private static func personsIndexRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> Listing {
        let mentions = await dataSource.personMentions(for: documents)
        guard !mentions.isEmpty else { return Listing() }

        var identities: [String: PersonIdentity] = [:]
        for mention in mentions {
            var identity = identities[mention.identityKey]
                ?? PersonIdentity(name: mention.name, description: mention.description,
                                  role: mention.role)
            identity.documentKeys.insert(documentKey((mention.volumeId, mention.documentId)))
            if let ref = mention.ref, !ref.isEmpty {
                identity.targets.insert(CollectionLinkTarget(kind: .person, volumeId: mention.volumeId, ref: ref))
            }
            identities[mention.identityKey] = identity
        }

        // Threshold: ≥ 2 mentioning documents when the collection has ≥ 4 documents,
        // else ≥ 1. Documented heuristic — deliberately not user-configurable.
        let threshold = documents.count >= 4 ? 2 : 1
        let multiVolume = spansMultipleVolumes(documents)

        let listed = identities
            .filter { $0.value.documentKeys.count >= threshold }
            // Deterministic order across launches: name first, identity key breaking
            // ties — Dictionary iteration order is per-launch-seeded and `sorted(by:)`
            // is not stable, so equal-named identities would otherwise swap between
            // runs (same collection, differently ordered exports).
            .sorted { a, b in
                let nameOrder = a.value.name.localizedStandardCompare(b.value.name)
                if nameOrder != .orderedSame { return nameOrder == .orderedAscending }
                return a.key < b.key
            }
            .map(\.value)
        var volumes: Set<String> = []
        let rows = listed.map { identity in
            // Reference list in collection order (the reader's order).
            let named = documents.filter { identity.documentKeys.contains(documentKey($0)) }
            volumes.formUnion(named.map(\.volumeId))
            let refList = referenceListText(named.map { referenceToken($0, multiVolume: multiVolume, numbers: numbers) })
            let detail = identity.description ?? identity.role
            let secondary = [detail, refList].compactMap { $0 }.joined(separator: " — ")
            return CollectionGeneratedRow(text: identity.name, secondaryText: secondary,
                                          linkTargets: identity.targets.sorted { ($0.volumeId, $0.ref) < ($1.volumeId, $1.ref) })
        }
        return Listing(rows: rows, volumes: volumes)
    }

    // MARK: - Thematic Index

    /// Thematic Index rows: the user's tags that reach at least one collection document
    /// (via research notes or direct assignments — the Phase 3 union), alphabetical by
    /// tag name; each tag's collection documents follow at indent 1, in collection
    /// order. Tags reaching no collection document are skipped entirely.
    @MainActor
    private static func thematicIndexRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> [CollectionGeneratedRow] {
        let tags = await dataSource.tagRecords()
        guard !tags.isEmpty else { return [] }
        let multiVolume = spansMultipleVolumes(documents)

        var rows: [CollectionGeneratedRow] = []
        for tag in tags.sorted(by: { $0.name.localizedStandardCompare($1.name) == .orderedAscending }) {
            let reach = Set(tag.documents.map(documentKey))
            let members = documents.filter { reach.contains(documentKey($0)) }
            guard !members.isEmpty else { continue }
            rows.append(CollectionGeneratedRow(text: tag.name))
            rows.append(contentsOf: members.map {
                CollectionGeneratedRow(text: referenceRowText($0, multiVolume: multiVolume,
                                                              numbers: numbers),
                                       indentLevel: 1)
            })
        }
        return rows
    }

    // MARK: - Documents Cited, Not Included

    /// *Documents Cited, Not Included* rows (L51; the Collections design's A4): what the collection's documents cite and
    /// the collection does not hold, read from their references as the index resolved them (`citedReferences(for:)`).
    ///
    /// - **A document** a reference names, or a page the index settled to one document, is a row of its full citation
    ///   (decision 238: a cited document the collection does not hold keeps the full form).
    /// - **A page the reference leaves open** is a row of the page as the editors cited it, never of a document the index
    ///   chose (decision 190): "_FRUS_, 1946, vol. VI, p. 931." Where several documents share the page and the note names
    ///   none of them (`first`), the row names every document on it, with how they stand on it. The pages of one volume
    ///   the index left on their page ("ff.", the ends of a range across documents, a page naming nothing) that the same
    ///   documents cite are one row, "_FRUS_, 1943, vol. III, pp. 531, 532, 542 and 543.", which names none, since a
    ///   range's end page names the document after the one cited.
    /// - **What the collection holds is left out:** a document it holds, and a page that names one, which its *See also*
    ///   line names.
    ///
    /// Rows run most cited first, by the number of the collection's documents citing them, then in series order: by
    /// volume, and in a volume its documents by number before its pages by page. Under each, at indent 1, the documents
    /// citing it, in collection order, each by its short form (decision 238). With the rows, the volumes of the documents
    /// citing them, each of which gives the block its layer (L50).
    @MainActor
    private static func documentsCitedRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> Listing {
        let references = await dataSource.citedReferences(for: documents)
        guard !references.isEmpty else { return Listing() }
        let members = Set(documents.map(documentKey))
        let position = Dictionary(documents.enumerated().map { (documentKey($0.element), $0.offset) },
                                  uniquingKeysWith: { first, _ in first })

        // Each thing cited, with the collection's documents citing it.
        var citedDocuments: [String: CitedItem] = [:]
        var citedPages: [String: CitedItem] = [:]
        for reference in references {
            let citer = documentKey((reference.sourceVolumeId, reference.sourceDocumentId))
            guard members.contains(citer), let citing = reference.citing else { continue }
            switch citing {
            case .document(let volumeId, let documentId):
                let key = documentKey((volumeId, documentId))
                guard !members.contains(key) else { continue }
                citedDocuments[key, default: CitedItem(volumeId: volumeId, documentId: documentId)].citers.insert(citer)
            case .page(let volumeId, let page, let onPage, let isFirstOfSeveral):
                // A page with a document on it the collection holds is the *See also* line's (candidate 10).
                if (reference.documentsOnOpenPage ?? []).contains(where: { members.contains(documentKey((volumeId, $0))) }) {
                    continue
                }
                let key = "\(volumeId)#\(page)"
                var item = citedPages[key] ?? CitedItem(volumeId: volumeId, pages: [page])
                item.citers.insert(citer)
                if isFirstOfSeveral, let onPage { item.onPage = onPage }
                citedPages[key] = item
            }
        }
        guard !citedDocuments.isEmpty || !citedPages.isEmpty else { return Listing() }

        // The pages that name no document, one row for a volume's pages the same documents cite.
        var rowsOfPages = citedPages.values.filter { $0.onPage != nil }
        let unnamed = Dictionary(grouping: citedPages.values.filter { $0.onPage == nil }) {
            "\($0.volumeId)|\($0.citers.sorted().joined(separator: "|"))"
        }
        for group in unnamed.values {
            guard var merged = group.first else { continue }
            merged.pages = group.flatMap(\.pages).sorted()
            rowsOfPages.append(merged)
        }

        // The numbers and citations of what is cited, read once.
        let outside = Array(citedDocuments.values).map { (volumeId: $0.volumeId, documentId: $0.documentId ?? "") }
        let onPages = rowsOfPages.flatMap { item in
            (item.onPage?.documentIds ?? []).map { (volumeId: item.volumeId, documentId: $0) }
        }
        let citations = await dataSource.citations(ofDocumentsOutside: outside)
        let citedNumbers = await dataSource.documentNumbers(for: outside + onPages)

        var items = Array(citedDocuments.values) + rowsOfPages
        items.sort { a, b in
            if a.citers.count != b.citers.count { return a.citers.count > b.citers.count }
            if a.volumeId != b.volumeId {
                return a.volumeId.localizedStandardCompare(b.volumeId) == .orderedAscending
            }
            switch (a.documentId, b.documentId) {
            case (let x?, let y?):
                let left = documentNumber((a.volumeId, x), numbers: citedNumbers) ?? x
                let right = documentNumber((b.volumeId, y), numbers: citedNumbers) ?? y
                let order = left.localizedStandardCompare(right)
                if order != .orderedSame { return order == .orderedAscending }
                return x.localizedStandardCompare(y) == .orderedAscending
            case (_?, nil): return true
            case (nil, _?): return false
            case (nil, nil): return (a.pages.first ?? 0) < (b.pages.first ?? 0)
            }
        }

        var rows: [CollectionGeneratedRow] = []
        var volumes: Set<String> = []
        for item in items {
            if let documentId = item.documentId {
                let key = documentKey((item.volumeId, documentId))
                rows.append(CollectionGeneratedRow(text: citations[key] ?? dataSource.citation(
                    volumeId: item.volumeId, documentId: documentId, printedNumber: citedNumbers[key])))
            } else {
                rows.append(CollectionGeneratedRow(
                    text: pageCitation(volume: dataSource.shortVolumeCitation(volumeId: item.volumeId), pages: item.pages),
                    secondaryText: item.onPage.map { pageDocumentsText($0, volumeId: item.volumeId, numbers: citedNumbers) }))
            }
            // The documents citing it, in collection order, each by its short form.
            let citers = item.citers.sorted { (position[$0] ?? .max) < (position[$1] ?? .max) }
            for citer in citers {
                guard let index = position[citer] else { continue }
                let document = documents[index]
                volumes.insert(document.volumeId)
                rows.append(CollectionGeneratedRow(
                    text: dataSource.shortCitation(volumeId: document.volumeId, documentId: document.documentId,
                                                   printedNumber: numbers[citer]),
                    indentLevel: 1))
            }
        }
        return Listing(rows: rows, volumes: volumes)
    }

    /// One thing *Documents Cited, Not Included* lists: a document (`documentId`), or a volume's pages (`pages`), with the
    /// documents on them where the row names them (`onPage`), and the collection's documents citing it.
    private struct CitedItem {
        /// The volume cited.
        let volumeId: String
        /// The document cited, or `nil` for pages.
        var documentId: String? = nil
        /// The pages cited, ascending; empty for a document.
        var pages: [Int] = []
        /// What a page several documents share names, where the note named none of them (`first`).
        var onPage: CitedPageMap.Entry? = nil
        /// The citing documents' keys.
        var citers: Set<String> = []
    }

    /// A volume's pages as the editors cite them: "_FRUS_, 1946, vol. VI, p. 931.", "_FRUS_, 1943, vol. III, pp. 531,
    /// 532, 542 and 543.".
    private static func pageCitation(volume: String, pages: [Int]) -> String {
        let numbers = pages.map(String.init)
        if numbers.count == 1 {
            return String(localized: "collection.generated.documentsCited.page",
                          defaultValue: "\(volume), p. \(numbers[0]).")
        }
        return String(localized: "collection.generated.documentsCited.pages",
                      defaultValue: "\(volume), pp. \(CollectionNoteOnTheText.joined(numbers)).")
    }

    /// What a page several documents share names, where the note named none of them (decision 190): "Documents 659 and
    /// 660 begin on this page; the note does not say which.", the numbers its volume's.
    private static func pageDocumentsText(_ onPage: CitedPageMap.Entry, volumeId: String,
                                          numbers: [String: String]) -> String {
        let tokens = onPage.documentIds.map {
            referenceToken((volumeId: volumeId, documentId: $0), multiVolume: false, numbers: numbers).text
        }
        let list = CollectionNoteOnTheText.joined(tokens)
        let one = tokens.count == 1
        switch onPage.claim {
        case .begins:
            return one
                ? String(localized: "collection.generated.documentsCited.begins.one",
                         defaultValue: "Document \(list) begins on this page.")
                : String(localized: "collection.generated.documentsCited.begins.many",
                         defaultValue: "Documents \(list) begin on this page; the note does not say which.")
        case .printed:
            return one
                ? String(localized: "collection.generated.documentsCited.printed.one",
                         defaultValue: "Document \(list) is printed on this page.")
                : String(localized: "collection.generated.documentsCited.printed.many",
                         defaultValue: "Documents \(list) are printed on this page; the note does not say which.")
        case .numberedPerDocument:
            return one
                ? String(localized: "collection.generated.documentsCited.numbered.one",
                         defaultValue: "Document \(list) prints a page of this number.")
                : String(localized: "collection.generated.documentsCited.numbered.many",
                         defaultValue: "Documents \(list) each print a page of this number; the note does not say which.")
        }
    }

    // MARK: - Abbreviations & Terms

    /// *Abbreviations & Terms* rows (L52; the Collections design's A2): each term of its volume's list that the collection's
    /// documents link (`linkedTerms(for:)`, index version 76), in the volume's own words.
    ///
    /// - **What prints, not what is linked** (decision 188): a term is listed for a document where a part of it that links
    ///   the term prints (`printedParts(for:)`): a quarter of the document–term pairs are linked only in notes. A term the
    ///   documents link only where the collection does not print, or name only on `@ana` (`frus1981-88v16`), which no
    ///   export prints, is left out, and the block's line says how many and where (`TermsLeftOut`; J40, DATA-7).
    /// - **A row for each of a volume's entries** (the third review's J5): rows are keyed by the volume and the editors' id,
    ///   since one abbreviation means two things in one volume (`frus1946v11`'s *BA*) and across volumes (1,063 do), and an
    ///   entry that lists two spellings is two entries (decision 189). Where the collection spans volumes, a row names its
    ///   volume beside the definition, by its short form (`shortVolumeCitation(volumeId:)`).
    ///
    /// Each row is the term as the list prints it, then the definition and the documents linking it, "Document 475" or
    /// "Documents 470, 475, 477, 486", in collection order: a term's documents are all of its volume, so their numbers
    /// stand alone. Rows run by term, as the volumes order their lists, then by volume in series order, then by id. Each
    /// carries its term (`linkTargets`), which the web page leads the term's links to (decision 174). With the rows, the
    /// volumes whose documents they list (L50), and what was left out.
    @MainActor
    private static func abbreviationsRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> TermsListing {
        let mentions = await dataSource.linkedTerms(for: documents)
        guard !mentions.isEmpty else { return TermsListing() }
        let printed = dataSource.printedParts(for: documents)
        let members = Set(documents.map(documentKey))

        // Each of the volumes' entries the documents link, with the documents that print a link to it.
        var terms: [String: LinkedEntry] = [:]
        for mention in mentions {
            let document = documentKey((mention.volumeId, mention.documentId))
            guard members.contains(document) else { continue }
            let key = "\(mention.volumeId)#\(mention.ref)"
            var entry = terms[key] ?? LinkedEntry(volumeId: mention.volumeId, ref: mention.ref, term: mention.term,
                                                  definition: mention.definition)
            // A row that names no part is listed, as every row was before the parts were stored.
            if !mention.parts.isEmpty, mention.parts.isDisjoint(with: printed[document] ?? .printedInFull) {
                entry.unprintedParts.formUnion(mention.parts)
            } else {
                entry.documentKeys.insert(document)
            }
            terms[key] = entry
        }

        let multiVolume = spansMultipleVolumes(documents)
        let listed = terms.values.filter { !$0.documentKeys.isEmpty }.sorted { a, b in
            let order = a.term.localizedStandardCompare(b.term)
            if order != .orderedSame { return order == .orderedAscending }
            if a.volumeId != b.volumeId { return a.volumeId.localizedStandardCompare(b.volumeId) == .orderedAscending }
            return a.ref < b.ref
        }
        var rows: [CollectionGeneratedRow] = []
        var volumes: Set<String> = []
        for entry in listed {
            // The documents in collection order, each by its number: they are all of the entry's volume.
            let named = documents.filter { entry.documentKeys.contains(documentKey($0)) }
            volumes.insert(entry.volumeId)
            let refList = referenceListText(named.map { referenceToken($0, multiVolume: false, numbers: numbers) })
            let definition = entry.definition.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .flatMap { $0.isEmpty ? nil : $0 }
            let defined: String?
            if multiVolume {
                let volume = dataSource.shortVolumeCitation(volumeId: entry.volumeId)
                defined = definition.map {
                    String(localized: "collection.generated.abbreviations.inVolume",
                           defaultValue: "\($0) (\(volume))")
                } ?? volume
            } else {
                defined = definition
            }
            rows.append(CollectionGeneratedRow(
                text: entry.term,
                secondaryText: [defined, refList].compactMap { $0 }.joined(separator: " — "),
                linkTargets: [CollectionLinkTarget(kind: .term, volumeId: entry.volumeId, ref: entry.ref)]))
        }

        // What was left out: an entry no document prints a link to.
        let unprinted = terms.values.filter { $0.documentKeys.isEmpty }
        let leftOut = TermsLeftOut(
            linked: unprinted.filter { !$0.unprintedParts.subtracting(.annotation).isEmpty }.count,
            linkedIn: unprinted.reduce(TermMentionParts()) { $0.union($1.unprintedParts) }.subtracting(.annotation),
            namedOnly: unprinted.filter { $0.unprintedParts.subtracting(.annotation).isEmpty }.count)
        return TermsListing(rows: rows, volumes: volumes, leftOut: leftOut.isEmpty ? nil : leftOut)
    }

    /// One of a volume's entries that the collection's documents link (L52), while the mentions are read.
    private struct LinkedEntry {
        /// The volume whose list holds it.
        let volumeId: String
        /// The editors' id.
        let ref: String
        /// The term as the list prints it.
        let term: String
        /// The list's definition.
        let definition: String?
        /// The documents that print a link to it.
        var documentKeys: Set<String> = []
        /// The parts that link it in the documents that print none of them.
        var unprintedParts: TermMentionParts = []
    }

    /// What *Abbreviations & Terms* lists (L52): its rows, the volumes they list something of (L50), and what it left out.
    private struct TermsListing {
        /// The block's rows.
        var rows: [CollectionGeneratedRow] = []
        /// The volumes the rows list something of.
        var volumes: Set<String> = []
        /// What it left out, or `nil` for nothing.
        var leftOut: TermsLeftOut?
    }

    /// What *Abbreviations & Terms* leaves out of what the collection's documents give it (L52; decision 188, J40, DATA-7),
    /// which its line says after the line of coverage: the entries the documents link only in parts the collection does
    /// not print, and those the editors name only on a document's `@ana`, the list below each document of
    /// `frus1981-88v16`, which no export prints.
    struct TermsLeftOut: Sendable, Equatable {
        /// How many entries are linked only where the collection does not print.
        let linked: Int
        /// The parts those entries are linked in.
        let linkedIn: TermMentionParts
        /// How many entries are named only on a document's `@ana`.
        let namedOnly: Int

        /// Whether nothing was left out.
        var isEmpty: Bool { linked == 0 && namedOnly == 0 }

        /// The line: "2 terms are not listed: the documents link them only in the footnotes and the source notes, which
        /// this collection does not print.", with a sentence of its own for the entries named only on `@ana`. The counts
        /// are formatted for `locale` (`CountCopy`).
        func line(locale: Locale = .autoupdatingCurrent) -> String? {
            var sentences: [String] = []
            if linked > 0 {
                let parts = CollectionNoteOnTheText.joined(Self.partNames(linkedIn))
                sentences.append(CountCopy.phrase(
                    linked,
                    one: String(localized: "collection.generated.abbreviations.leftOut.one",
                                defaultValue: "%1$@ term is not listed: the documents link it only in %2$@, which this collection does not print."),
                    many: String(localized: "collection.generated.abbreviations.leftOut.many",
                                 defaultValue: "%1$@ terms are not listed: the documents link them only in %2$@, which this collection does not print."),
                    then: [parts], locale: locale))
            }
            if namedOnly > 0 {
                sentences.append(CountCopy.phrase(
                    namedOnly,
                    one: String(localized: "collection.generated.abbreviations.namedOnly.one",
                                defaultValue: "%@ term is not listed: the editors name it only in the list below its document, which no export prints."),
                    many: String(localized: "collection.generated.abbreviations.namedOnly.many",
                                 defaultValue: "%@ terms are not listed: the editors name them only in the list below each document, which no export prints."),
                    locale: locale))
            }
            return sentences.isEmpty ? nil : sentences.joined(separator: " ")
        }

        /// The parts named, in the order a document prints them: "the headings", "the text", "the footnotes", "the source
        /// notes".
        private static func partNames(_ parts: TermMentionParts) -> [String] {
            var names: [String] = []
            if parts.contains(.heading) {
                names.append(String(localized: "collection.generated.abbreviations.part.heading",
                                    defaultValue: "the headings"))
            }
            if parts.contains(.text) {
                names.append(String(localized: "collection.generated.abbreviations.part.text", defaultValue: "the text"))
            }
            if parts.contains(.footnote) {
                names.append(String(localized: "collection.generated.abbreviations.part.footnote",
                                    defaultValue: "the footnotes"))
            }
            if parts.contains(.sourceNote) {
                names.append(String(localized: "collection.generated.abbreviations.part.sourceNote",
                                    defaultValue: "the source notes"))
            }
            return names
        }
    }

    // MARK: - Archival Files Cited

    /// *Archival Files Cited* rows (L53; the Collections design's A3, titled by decision 196): the archival files the
    /// collection's documents' footnotes name, the unprinted material the editors point to, read from the pointers the
    /// index stores for the documents (`external_citations`), through the Archives Visit packet's refinement of this data
    /// source (``TripPacketReferenceDataSource``; the third review's J35). A source that does not conform to it, a host's
    /// that keeps no pointers or a test's, lists nothing.
    ///
    /// - **By file:** a lot by its number, as the index keys it (`lot_file_norm`); a presidential library's collection
    ///   by the library and the collection; a central file by its class, a decimal number to 1963 and a subject-numeric
    ///   designator from 1963 to 1973 (decision 191); and the Central Foreign Policy File, from 1973, as one file, whose
    ///   rows carry its telegrams' film numbers. Files run in the order the block's line names their kinds, then by number
    ///   or name. A kind this build does not know follows, by its label.
    /// - **Under each file, each note that names it** (indent 1), in collection order and then in the order the notes
    ///   read: the document by its short form (decision 238), and the note by the number its volume printed, only where it
    ///   printed one (the design's third rule: `ExternalCitation.noteLabel`, which is no position); then the editors'
    ///   words, the clause the pointer was read from. A clause that only says *Ibid.*, or repeats the file's label, is left
    ///   out, and a box or film number the clause does not carry stands in its place. Two pointers that print alike are one
    ///   row.
    /// - **Whatever the collection prints of a document** (decision 256): each row carries the note's number in its volume
    ///   and the editors' words, so it stands without the note printed, and a collection of citations lists its documents'
    ///   files as one of their texts does.
    ///
    /// The block is never part of Sources & Archives, which lists where each document was printed from: the index keeps
    /// the two claims in tables of their own, so that they are never added (the design's first rule). Its line says what
    /// the footnote grammar reads (``archivalFilesCitedLine``).
    @MainActor
    private static func archivalFilesCitedRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> [CollectionGeneratedRow] {
        guard !documents.isEmpty, let source = dataSource as? any TripPacketReferenceDataSource else { return [] }
        let pointers = await source.externalCitations(for: documents)
        guard !pointers.isEmpty else { return [] }

        // Each file, with its notes in collection order and reading order, as the index sorts each document's.
        var files: [String: CitedFile] = [:]
        var seenDocuments: Set<String> = []
        for document in documents {
            let key = documentKey(document)
            guard seenDocuments.insert(key).inserted, let citations = pointers[key] else { continue }
            let short = dataSource.shortCitation(volumeId: document.volumeId, documentId: document.documentId,
                                                 printedNumber: numbers[key])
            for citation in citations {
                var file = files[CitedFile.id(of: citation)] ?? CitedFile(citation)
                let text = noteCitation(short, label: citation.noteLabel)
                let words = editorsWords(of: citation, fileLabel: file.label)
                if !file.notes.contains(where: { $0.text == text && $0.words == words }) {
                    file.notes.append((text, words))
                }
                files[file.id] = file
            }
        }

        let ordered = files.values.sorted { a, b in
            if a.kind != b.kind { return a.kind < b.kind }
            let order = a.sortKey.localizedStandardCompare(b.sortKey)
            if order != .orderedSame { return order == .orderedAscending }
            return a.id < b.id
        }
        var rows: [CollectionGeneratedRow] = []
        for file in ordered {
            rows.append(CollectionGeneratedRow(text: file.label))
            rows.append(contentsOf: file.notes.map {
                CollectionGeneratedRow(text: $0.text, secondaryText: $0.words, indentLevel: 1)
            })
        }
        return rows
    }

    /// The anchor the index writes for a central file's class (#834), decimal or, from index version 76, subject-numeric:
    /// it is the index's, not the footnote grammar's (`FootnoteArchivalCitation.Anchor`).
    private static let centralFileClassAnchor = "centralFileClass"

    /// One file *Archival Files Cited* lists (L53), while the pointers are read.
    private struct CitedFile {
        /// The kinds of file, in the order the block's line names them.
        enum Kind: Int, Comparable {
            /// A lot file.
            case lot
            /// A presidential library's collection.
            case library
            /// A central file by decimal number, to 1963.
            case decimal
            /// A central file by subject, 1963 to 1973.
            case subject
            /// The Central Foreign Policy File, from 1973.
            case foreignPolicyFile
            /// A kind this build does not know.
            case other

            static func < (lhs: Kind, rhs: Kind) -> Bool { lhs.rawValue < rhs.rawValue }
        }

        /// What the file is.
        let kind: Kind
        /// What the pointers are grouped by.
        let id: String
        /// What files of one kind are ordered by: a lot's number, a class, a collection's name.
        let sortKey: String
        /// The file's row: "Lot 62 D 430", "Central Files, 861.00".
        let label: String
        /// The notes that name it: the document and the note, then the editors' words.
        var notes: [(text: String, words: String?)] = []

        /// The file `citation` names.
        init(_ citation: ExternalCitation) {
            id = Self.id(of: citation)
            switch citation.anchor {
            case FootnoteArchivalCitation.Anchor.lotFile.rawValue:
                let lot = Self.trimmed(citation.lotFile) ?? citation.displayLabel
                kind = .lot
                sortKey = lot
                label = String(localized: "collection.generated.archivalFilesCited.lot", defaultValue: "Lot \(lot)")
            case FootnoteArchivalCitation.Anchor.presidentialLibrary.rawValue:
                kind = .library
                sortKey = citation.displayLabel
                label = citation.displayLabel
            case CollectionGeneratedBlocks.centralFileClassAnchor:
                let designation = Self.trimmed(citation.decimalClass) ?? citation.displayLabel
                kind = CollectionKeying.isSubjectNumericClass(designation) ? .subject : .decimal
                sortKey = designation
                label = String(localized: "collection.generated.archivalFilesCited.centralFiles",
                               defaultValue: "Central Files, \(designation)")
            case FootnoteArchivalCitation.Anchor.centralForeignPolicyFile.rawValue:
                kind = .foreignPolicyFile
                sortKey = ""
                label = ExternalCitation.centralForeignPolicyFileName
            default:
                kind = .other
                sortKey = citation.displayLabel
                label = citation.displayLabel
            }
        }

        /// What `citation`'s file is grouped by: a lot's key, a library's collection without regard to case, a class, or
        /// the one Foreign Policy File.
        static func id(of citation: ExternalCitation) -> String {
            switch citation.anchor {
            case FootnoteArchivalCitation.Anchor.lotFile.rawValue:
                let lot = trimmed(citation.lotFileNorm) ?? trimmed(citation.lotFile)?.lowercased()
                return "lot|" + (lot ?? citation.displayLabel)
            case FootnoteArchivalCitation.Anchor.presidentialLibrary.rawValue:
                return "library|" + citation.displayLabel.lowercased()
            case CollectionGeneratedBlocks.centralFileClassAnchor:
                return "class|" + (trimmed(citation.decimalClass) ?? citation.displayLabel)
            case FootnoteArchivalCitation.Anchor.centralForeignPolicyFile.rawValue:
                return "cfpf"
            default:
                return "other|\(citation.anchor)|" + citation.displayLabel.lowercased()
            }
        }

        /// `value` trimmed, or `nil` where nothing is left.
        static func trimmed(_ value: String?) -> String? {
            guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
            return value
        }
    }

    /// A document's note, by the document's short form and the number its volume printed: "_FRUS_, 1946, vol. VI, doc.
    /// 474, note 39."; the short form alone where the volume printed no number, or the index recorded none.
    private static func noteCitation(_ short: String, label: String?) -> String {
        guard let label = CitedFile.trimmed(label) else { return short }
        return String(localized: "collection.generated.archivalFilesCited.note",
                      defaultValue: "\(CitationPunctuation.withoutTerminalPeriod(short)), note \(label).")
    }

    /// The editors' words for a pointer: the clause the index read it from, "861.00/2–1246", "S/P Files: Lot 66 D 487";
    /// `nil` where the clause only says *Ibid.* or repeats the file's label, and then the box or film number the index
    /// read, where it read one.
    private static func editorsWords(of citation: ExternalCitation, fileLabel: String) -> String? {
        if let clause = CitedFile.trimmed(citation.rawText), clause != fileLabel,
           clause.range(of: #"^ibid[.,]*$"#, options: [.regularExpression, .caseInsensitive]) == nil {
            return clause
        }
        return CitedFile.trimmed(citation.fileId)
    }

    /// *Archival Files Cited*'s line (L53; decisions 191 and 196): which kinds of file the footnote grammar reads, for
    /// which years, and what it does not read; then that a file is listed wherever a note names it, the file a document
    /// was printed from included. The first two sentences are the owner's (Wave 6 prep, "Archival Files Cited + line"),
    /// as drafted; the third is the row's, after Source Explorer's footer (decision 255). The owner reviews them in
    /// `Docs/EditableContent/`.
    static var archivalFilesCitedLine: String {
        [String(localized: "collection.generated.archivalFilesCited.line.kinds",
                defaultValue: "Lists the archival files the documents’ footnotes name: lot files and presidential library collections; the Department’s central files by decimal number (to 1963) and by subject (1963–1973); and the Central Foreign Policy File (from 1973)."),
         String(localized: "collection.generated.archivalFilesCited.line.unread",
                defaultValue: "A subject file named without a number, such as POL US–USSR, is not listed."),
         String(localized: "collection.generated.archivalFilesCited.line.ownFile",
                defaultValue: "A file is listed wherever a note names it, even the file a document was itself printed from.")]
            .joined(separator: " ")
    }

    // MARK: - The tag union

    /// Every document carrying `tagId`, from BOTH annotation types — research notes tagged with it
    /// (`noteTags`, each note's document and its tags) and direct document tag assignments
    /// (`assignments`) — deduplicated, note-derived documents first, each source in its own stable
    /// order. The Phase 3 union the Thematic Index reads, and the Add Documents sheet gathers by
    /// (`CollectionDocumentDiscovery.tagDocumentRefs`, the app's, over its models).
    ///
    /// Public since FRUS Explorer Light's S18d: a host's Add Documents counts and gathers each tag's
    /// documents for its Tags tab as the app's sheet does, from its own notes and assignments. It takes
    /// each document as `(volumeId, documentId)` and answers `(documentId, volumeId)`, the order the
    /// app's appends take, so read the answer by its labels.
    public static func tagDocumentRefs(
        tagId: UUID,
        noteTags: [(volumeId: String, documentId: String, tagIds: [UUID])],
        assignments: [(volumeId: String, documentId: String, tagId: UUID)]
    ) -> [(documentId: String, volumeId: String)] {
        var seen: Set<String> = []
        var refs: [(documentId: String, volumeId: String)] = []
        for note in noteTags where note.tagIds.contains(tagId) {
            if seen.insert(documentKey((note.volumeId, note.documentId))).inserted {
                refs.append((documentId: note.documentId, volumeId: note.volumeId))
            }
        }
        for assignment in assignments where assignment.tagId == tagId {
            if seen.insert(documentKey((assignment.volumeId, assignment.documentId))).inserted {
                refs.append((documentId: assignment.documentId, volumeId: assignment.volumeId))
            }
        }
        return refs
    }

    // MARK: - Shared helpers

    /// What a block that fills from the editors' marks lists (L50): its rows, and the volumes whose documents they name,
    /// each of which gives the block its layer, whatever the annotations file says of it.
    private struct Listing {
        /// The block's rows.
        var rows: [CollectionGeneratedRow] = []
        /// The volumes the rows list something of.
        var volumes: Set<String> = []
    }

    /// Accumulator for one archival-collection group: the representative source record
    /// plus the referencing documents in membership order.
    private struct SourceGroup {
        /// The representative parsed source row (labels + resolution keys).
        let record: SourceRecord
        /// The referencing documents, in collection order.
        var docs: [(volumeId: String, documentId: String)] = []
    }

    /// Accumulator for one person identity while grouping rollup mentions.
    private struct PersonIdentity {
        /// The rollup's canonical display name.
        let name: String
        /// The rollup's description, when available.
        let description: String?
        /// The rollup's role classification, when available.
        let role: String?
        /// The distinct mentioning-document keys.
        var documentKeys: Set<String> = []
        /// The editors' ids the mentions name the person by, each in its document's volume (L52).
        var targets: Set<CollectionLinkTarget> = []
    }

    /// The canonical `"volumeId/documentId"` key.
    private static func documentKey(_ doc: (volumeId: String, documentId: String)) -> String {
        "\(doc.volumeId)/\(doc.documentId)"
    }

    /// The document's number to print — `CitableDocumentNumber.resolve` over the number the
    /// index stores (`numbers`, from `documentNumbers(for:)`) — or `nil` when it has none to cite.
    private static func documentNumber(
        _ doc: (volumeId: String, documentId: String), numbers: [String: String]
    ) -> String? {
        CitableDocumentNumber.resolve(printed: numbers[documentKey(doc)], documentId: doc.documentId)
    }

    /// Whether the membership spans more than one volume — when it does, document
    /// references are volume-qualified, since bare document numbers would be ambiguous.
    private static func spansMultipleVolumes(
        _ documents: [(volumeId: String, documentId: String)]
    ) -> Bool {
        Set(documents.map(\.volumeId)).count > 1
    }

    /// How an inline list names one document: its `text`, and whether it is a NUMBER — a printed number, or the
    /// raw id of a document whose number this device has not read — which a list puts after "Document"; or the
    /// "Unnumbered (id)" label of a document the volume prints without a number (#1493), which stands alone.
    private struct ReferenceToken {
        /// What the list prints for the document.
        let text: String
        /// Whether `text` is read after "Document" / "Documents".
        let isNumber: Bool
    }

    /// A short reference token for inline lists: the printed document number (else the raw id of a
    /// document not indexed whose id is not `d` + a number), volume-qualified when the collection spans
    /// volumes (e.g. `"12 (frus1969-76v01)"`, `"373a"`). A document the volume prints WITHOUT a number reads
    /// "Unnumbered (d710a-1)", or "Unnumbered (d710a-1, frus1945Berlinv02)" across volumes (#1493, decision
    /// D5) — it used to read as its id dressed as a number, "Document d710a-1".
    private static func referenceToken(
        _ doc: (volumeId: String, documentId: String), multiVolume: Bool,
        numbers: [String: String]
    ) -> ReferenceToken {
        if documentNumber(doc, numbers: numbers) == nil,
           CitableDocumentNumber.isUnnumbered(printed: numbers[documentKey(doc)]) {
            return ReferenceToken(
                text: CitableDocumentNumber.unnumberedLabel(documentId: doc.documentId,
                                                            volumeId: multiVolume ? doc.volumeId : nil),
                isNumber: false)
        }
        let base = documentNumber(doc, numbers: numbers) ?? doc.documentId
        return ReferenceToken(text: multiVolume ? "\(base) (\(doc.volumeId))" : base, isNumber: true)
    }

    /// A short reference row for indent-1 document lists (sources & thematic blocks): "Document 12",
    /// volume-qualified when the collection spans volumes — or, for a document the volume prints without a
    /// number, its "Unnumbered (id)" label alone (#1493).
    private static func referenceRowText(
        _ doc: (volumeId: String, documentId: String), multiVolume: Bool,
        numbers: [String: String]
    ) -> String {
        let token = referenceToken(doc, multiVolume: multiVolume, numbers: numbers)
        guard token.isNumber else { return token.text }
        return String(localized: "collection.generated.documentRef",
                      defaultValue: "Document \(token.text)")
    }

    /// An inline list of documents — a Persons index entry's: "Document 12" or "Documents 12, 373a", in the
    /// order given. The word goes before the list only when it names at least one number (#1493): a list of
    /// unnumbered documents alone reads "Unnumbered (d710a-1), Unnumbered (d710a-2)", since "Documents
    /// Unnumbered (…)" says nothing true; a mixed list keeps it, "Documents 373, Unnumbered (d710a-1)".
    private static func referenceListText(_ tokens: [ReferenceToken]) -> String {
        let joined = tokens.map(\.text).joined(separator: ", ")
        guard tokens.contains(where: \.isNumber) else { return joined }
        return tokens.count == 1
            ? String(localized: "collection.generated.persons.document",
                     defaultValue: "Document \(joined)")
            : String(localized: "collection.generated.persons.documents",
                     defaultValue: "Documents \(joined)")
    }
}

// MARK: - CollectionNoteOnTheText

/// The Note on the Text (L58; the Collections design's §3.6): the collection's statement of method, written from what
/// its documents print, and printed where its row is, only when it has something to say.
///
/// **A rule over the resolved entries, outside the block seam** (the third review's J18). The seam gives a block the
/// collection's documents alone and prints *Nothing to list* for an empty one; the Note needs each document's title,
/// date line, depth and switches as the cascade resolves them (its own, its section's, the collection's) and who wrote
/// its headnote, and prints nothing when nothing is left to say. The assembly gives it those for every document of
/// the collection, never a capped preview's prefix, so the preview's Note is the export's; the collection's settings
/// read the same rule for their line (``hasSomethingToSay``).
///
/// It says, each where it applies:
/// - that titles, and the date lines under them, are the compiler's, and that under each the words *As published:*
///   introduce the heading as the volume prints it;
/// - what is left out: a document given as a summary or by its citation in place of its text, a document given in selected
///   passages and the sign that marks its omissions, one with no passage to print, a passage whose words its text no
///   longer holds (L46), footnotes (their numbers remain in the text) and archival source notes;
/// - who wrote the headnotes, by the names they carry (``CollectionHeadnoteWriter``);
/// - that the quoted passages are excerpts, and how the app checks them;
/// - which of the app's labels the compiler reworded (``CollectionWording/rewordedLabels``).
///
/// Each is said for the whole collection where it holds for every document, and otherwise with the documents named by
/// their numbers in the contents list (#1993). **Its sentences are the owner's to choose** (the plan of record's L58):
/// these are the row's proposal.
///
/// Version history:
///   1.0 — L58: initial implementation
///   1.1 — L51: ``joined(_:)`` is internal, so *Documents Cited, Not Included* writes its lists as the Note does
///   1.2 — L46: the selected passages depth: the documents given in passages and the sign, those with no passage to
///          print, and the passages left out because their words are not found (``Document/passages``)
public struct CollectionNoteOnTheText: Sendable, Equatable {

    /// One document as the Note reads it: what the collection prints of it, through the cascade.
    public struct Document: Sendable, Equatable {
        /// Its number among the collection's documents, as the contents list numbers it (#1993).
        public var number: Int
        /// Whether a title of the compiler's leads it.
        public var hasTitle: Bool
        /// Whether a date line of the compiler's prints under its title, which it does only under a title (J41).
        public var hasDateLine: Bool
        /// How much of it prints.
        public var bodyDepth: CollectionBodyDepth
        /// Whether its footnotes print where its text does.
        public var includesFootnotes: Bool
        /// Whether its archival source note is set to print.
        public var includesSourceNote: Bool
        /// Who wrote the headnote it prints, or `nil` where it prints none.
        public var headnote: CollectionHeadnoteWriter?
        /// At the selected passages depth, what it prints (L46): how many of its passages print and how many were not
        /// found; `nil` at another depth, or where the host has not read it.
        public var passages: CollectionSelectedPassages.Resolution?

        /// Creates a document's reading.
        public init(number: Int, hasTitle: Bool = false, hasDateLine: Bool = false, bodyDepth: CollectionBodyDepth = .full,
                    includesFootnotes: Bool = true, includesSourceNote: Bool = true,
                    headnote: CollectionHeadnoteWriter? = nil, passages: CollectionSelectedPassages.Resolution? = nil) {
            self.number = number
            self.hasTitle = hasTitle
            self.hasDateLine = hasTitle && hasDateLine
            self.bodyDepth = bodyDepth
            self.includesFootnotes = includesFootnotes
            self.includesSourceNote = includesSourceNote
            self.headnote = headnote
            self.passages = bodyDepth == .selectedPassages ? passages : nil
        }

        /// Whether it prints its text: all of it, or passages of it (L46).
        var printsText: Bool { bodyDepth == .full || (bodyDepth == .selectedPassages && !printsHeadingOnly) }

        /// Whether it is at the selected passages depth with no passage to print, so that it prints its heading only (the
        /// owner's answer 3 for L46).
        var printsHeadingOnly: Bool { bodyDepth == .selectedPassages && passages?.printsHeadingOnly == true }

        /// Whether its footnotes are left out: its text prints and its footnotes do not.
        var leavesOutFootnotes: Bool { printsText && !includesFootnotes }

        /// Whether its archival source note is left out. Where its text prints with its footnotes, the volume's source
        /// note prints among them whatever the switch says (#1991), so it is left out only where neither prints it.
        var leavesOutSourceNote: Bool { !includesSourceNote && !(printsText && includesFootnotes) }
    }

    /// The collection's documents, in order.
    public var documents: [Document]
    /// How many quoted passages the collection prints.
    public var quotedPassageCount: Int
    /// The collection's own words for the labels.
    public var wording: CollectionWording

    /// Creates the Note's reading of a collection.
    public init(documents: [Document], quotedPassageCount: Int = 0, wording: CollectionWording = CollectionWording()) {
        self.documents = documents
        self.quotedPassageCount = quotedPassageCount
        self.wording = wording
    }

    /// Whether the Note has anything to say: the line in the collection's settings offers one where the collection
    /// has none and it would (the design's §3.6).
    public var hasSomethingToSay: Bool { !paragraphs.isEmpty }

    /// The Note as a block, titled `title`, a row for each paragraph; `nil` when it has nothing to say, and then it
    /// prints nothing at all, not even its title.
    public func block(title: String = CollectionGeneratedBlockType.noteOnTheText.displayName) -> CollectionGeneratedBlock? {
        let paragraphs = self.paragraphs
        guard !paragraphs.isEmpty else { return nil }
        return CollectionGeneratedBlock(type: .noteOnTheText, title: title,
                                        rows: paragraphs.map { CollectionGeneratedRow(text: $0) })
    }

    /// The Note's paragraphs, in order: the compiler's titles, what is left out, the headnotes, the quoted passages,
    /// the reworded labels. Empty when it has nothing to say. `_…_` marks italics, as every format reads it.
    public var paragraphs: [String] {
        [titlesParagraph, leftOutParagraph, headnotesParagraph, quotedPassagesParagraph, labelsParagraph]
            .compactMap { $0 }
    }

    // MARK: The paragraphs

    /// The compiler's titles and the date lines under them.
    private var titlesParagraph: String? {
        let titled = documents.filter(\.hasTitle).map(\.number)
        guard !titled.isEmpty else { return nil }
        var sentences: [String] = []
        if titled.count > 1, titled.count == documents.count {
            sentences.append(String(localized: "collection.note.titles.all",
                                    defaultValue: "Every document’s title is the compiler’s; under each, the words _As published:_ introduce the document’s heading as its volume prints it."))
        } else if titled.count == 1 {
            sentences.append(String(localized: "collection.note.titles.one",
                                    defaultValue: "The title of \(Self.documentsPhrase(titled)) is the compiler’s; under it, the words _As published:_ introduce the document’s heading as its volume prints it."))
        } else {
            sentences.append(String(localized: "collection.note.titles.some",
                                    defaultValue: "The titles of \(Self.documentsPhrase(titled)) are the compiler’s; under each, the words _As published:_ introduce the document’s heading as its volume prints it."))
        }
        let dated = documents.filter(\.hasDateLine).map(\.number)
        if !dated.isEmpty {
            if dated == titled {
                sentences.append(titled.count == 1
                    ? String(localized: "collection.note.dateLines.underIt",
                             defaultValue: "So is the date line under it.")
                    : String(localized: "collection.note.dateLines.underEach",
                             defaultValue: "So is the date line under each title."))
            } else if dated.count == 1 {
                sentences.append(String(localized: "collection.note.dateLines.one",
                                        defaultValue: "So is the date line under the title of \(Self.documentsPhrase(dated))."))
            } else {
                sentences.append(String(localized: "collection.note.dateLines.some",
                                        defaultValue: "So are the date lines under the titles of \(Self.documentsPhrase(dated))."))
            }
        }
        return sentences.joined(separator: " ")
    }

    /// What the collection leaves out of its documents: the text, where a summary or the citation stands in its place;
    /// the footnotes; the archival source notes.
    private var leftOutParagraph: String? {
        var sentences: [String] = []
        let all = documents.count
        let summaries = documents.filter { $0.bodyDepth == .summaryOnly }.map(\.number)
        if !summaries.isEmpty {
            if summaries.count == all, all > 1 {
                sentences.append(String(localized: "collection.note.summaries.all",
                                        defaultValue: "Every document is given as a summary written by Apple Intelligence, in place of its text."))
            } else if summaries.count == 1 {
                sentences.append(String(localized: "collection.note.summaries.one",
                                        defaultValue: "\(Self.capitalized(Self.documentsPhrase(summaries))) is given as a summary written by Apple Intelligence, in place of its text."))
            } else {
                sentences.append(String(localized: "collection.note.summaries.some",
                                        defaultValue: "\(Self.capitalized(Self.documentsPhrase(summaries))) are given as summaries written by Apple Intelligence, in place of their text."))
            }
        }
        // L46: the documents given in selected passages, and the sign that stands where their text is left out; those
        // with no passage to print, which print their headings only (answer 3); and the passages whose words are not found.
        if let passages = passagesParagraph { sentences.append(passages) }
        let citations = documents.filter { $0.bodyDepth == .index }.map(\.number)
        if !citations.isEmpty {
            if citations.count == all, all > 1 {
                sentences.append(String(localized: "collection.note.citations.all",
                                        defaultValue: "Every document is given by its citation alone."))
            } else if citations.count == 1 {
                sentences.append(String(localized: "collection.note.citations.one",
                                        defaultValue: "\(Self.capitalized(Self.documentsPhrase(citations))) is given by its citation alone."))
            } else {
                sentences.append(String(localized: "collection.note.citations.some",
                                        defaultValue: "\(Self.capitalized(Self.documentsPhrase(citations))) are given by their citations alone."))
            }
        }
        let footnotes = documents.filter(\.leavesOutFootnotes).map(\.number)
        if !footnotes.isEmpty {
            sentences.append(footnotes.count == all
                ? String(localized: "collection.note.footnotes.all",
                         defaultValue: "Footnotes are left out; their numbers remain in the text.")
                : String(localized: "collection.note.footnotes.some",
                         defaultValue: "Footnotes are left out of \(Self.documentsPhrase(footnotes)); their numbers remain in the text."))
        }
        let sourceNotes = documents.filter(\.leavesOutSourceNote).map(\.number)
        if !sourceNotes.isEmpty {
            if sourceNotes.count == all, all > 1 {
                sentences.append(String(localized: "collection.note.sourceNotes.all",
                                        defaultValue: "The archival source notes are left out."))
            } else if sourceNotes.count == 1 {
                sentences.append(String(localized: "collection.note.sourceNotes.one",
                                        defaultValue: "The archival source note of \(Self.documentsPhrase(sourceNotes)) is left out."))
            } else {
                sentences.append(String(localized: "collection.note.sourceNotes.some",
                                        defaultValue: "The archival source notes of \(Self.documentsPhrase(sourceNotes)) are left out."))
            }
        }
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }

    /// What the selected passages depth leaves out (L46): the documents given in passages, with the sign that marks where
    /// their text is left out (the owner's answer 1); those with no passage to print, given by their citations alone
    /// (answer 3); and the passages whose words are not found in their documents' text as it now reads (answer 4). `nil`
    /// where no document is at that depth.
    private var passagesParagraph: String? {
        let all = documents.count
        let inPassages = documents.filter { $0.bodyDepth == .selectedPassages && !$0.printsHeadingOnly }.map(\.number)
        let headingOnly = documents.filter(\.printsHeadingOnly).map(\.number)
        var sentences: [String] = []
        if !inPassages.isEmpty {
            if inPassages.count == all, all > 1 {
                sentences.append(String(localized: "collection.note.passages.all",
                                        defaultValue: "Every document is given in selected passages; the words _Left out of this collection._ stand where its text is left out."))
            } else if inPassages.count == 1 {
                sentences.append(String(localized: "collection.note.passages.one",
                                        defaultValue: "\(Self.capitalized(Self.documentsPhrase(inPassages))) is given in selected passages; the words _Left out of this collection._ stand where its text is left out."))
            } else {
                sentences.append(String(localized: "collection.note.passages.some",
                                        defaultValue: "\(Self.capitalized(Self.documentsPhrase(inPassages))) are given in selected passages; the words _Left out of this collection._ stand where their text is left out."))
            }
        }
        if !headingOnly.isEmpty {
            sentences.append(headingOnly.count == 1
                ? String(localized: "collection.note.passages.none.one",
                         defaultValue: "\(Self.capitalized(Self.documentsPhrase(headingOnly))) has no passage to print, and is given by its citation alone.")
                : String(localized: "collection.note.passages.none.some",
                         defaultValue: "\(Self.capitalized(Self.documentsPhrase(headingOnly))) have no passage to print, and are given by their citations alone."))
        }
        let notFound = documents.filter { ($0.passages?.notFound ?? 0) > 0 }
        let count = notFound.reduce(0) { $0 + ($1.passages?.notFound ?? 0) }
        if count > 0 {
            let phrase = Self.documentsPhrase(notFound.map(\.number))
            sentences.append(count == 1
                ? String(localized: "collection.note.passages.notFound.one",
                         defaultValue: "One passage chosen in \(phrase) is left out: its words are not found in the volume’s text as it now reads.")
                // The count is formatted for the locale, as `CountCopy` formats one; a single passage is "One passage".
                : String(format: String(localized: "collection.note.passages.notFound.many",
                                        defaultValue: "%1$@ passages chosen in %2$@ are left out: their words are not found in the volume’s text as it now reads."),
                         count.formatted(.number), phrase))
        }
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }

    /// Who wrote the headnotes: one sentence for each writer, in the order their first headnote prints; one sentence
    /// for every headnote where a single writer wrote them all.
    private var headnotesParagraph: String? {
        var groups: [(writer: CollectionHeadnoteWriter, numbers: [Int])] = []
        for document in documents {
            guard let writer = document.headnote else { continue }
            if let index = groups.firstIndex(where: { $0.writer == writer }) {
                groups[index].numbers.append(document.number)
            } else {
                groups.append((writer, [document.number]))
            }
        }
        guard !groups.isEmpty else { return nil }
        return groups.map { group in
            let wrote = Self.wrote(group.writer)
            if groups.count == 1, group.numbers.count > 1 {
                return String(localized: "collection.note.headnotes.all",
                              defaultValue: "The headnotes were \(wrote).")
            }
            return group.numbers.count == 1
                ? String(localized: "collection.note.headnotes.one",
                         defaultValue: "The headnote to \(Self.documentsPhrase(group.numbers)) was \(wrote).")
                : String(localized: "collection.note.headnotes.some",
                         defaultValue: "The headnotes to \(Self.documentsPhrase(group.numbers)) were \(wrote).")
        }.joined(separator: " ")
    }

    /// The words after "was" or "were" that say who wrote a headnote.
    private static func wrote(_ writer: CollectionHeadnoteWriter) -> String {
        switch writer {
        case .appleIntelligence:
            return String(localized: "collection.note.headnotes.byAppleIntelligence",
                          defaultValue: "written by Apple Intelligence")
        case .person(let name?):
            return String(localized: "collection.note.headnotes.byPerson",
                          defaultValue: "written by \(name)")
        case .person(nil):
            return String(localized: "collection.note.headnotes.byHand",
                          defaultValue: "written by hand, not by Apple Intelligence")
        case .personFromDraft(let name?):
            return String(localized: "collection.note.headnotes.fromDraftByPerson",
                          defaultValue: "drafted by Apple Intelligence and edited by \(name)")
        case .personFromDraft(nil):
            return String(localized: "collection.note.headnotes.fromDraftByHand",
                          defaultValue: "drafted by Apple Intelligence and edited by hand")
        }
    }

    /// The quoted passages, and how the app checks them (`ExcerptVerifier`). The count goes through `CountCopy`, whose
    /// one form names no number: "The passage quoted…".
    private var quotedPassagesParagraph: String? {
        guard quotedPassageCount > 0 else { return nil }
        return CountCopy.phrase(
            quotedPassageCount,
            one: String(localized: "collection.note.excerpts.one",
                        defaultValue: "The passage quoted in this collection is an excerpt from the document cited under it, with any omission marked. FRUS Explorer looks for it in that document’s text, allowing for differences of spacing, quotation marks, dashes and capitals, and for the omissions marked, but not for any difference of wording."),
            many: String(localized: "collection.note.excerpts.many",
                         defaultValue: "The %@ passages quoted in this collection are excerpts from the documents cited under them, with any omission marked. FRUS Explorer looks for each in its document’s text, allowing for differences of spacing, quotation marks, dashes and capitals, and for the omissions marked, but not for any difference of wording."))
    }

    /// The labels the compiler reworded, each with the app's word it stands for.
    private var labelsParagraph: String? {
        let reworded = wording.rewordedLabels.compactMap { label -> String? in
            guard let word = wording.ownWord(for: label) else { return nil }
            return String(localized: "collection.note.labels.pair",
                          defaultValue: "_\(word)_ for \(label.appWord)")
        }
        guard !reworded.isEmpty else { return nil }
        let list = Self.joined(reworded)
        return reworded.count == 1
            ? String(localized: "collection.note.labels.one",
                     defaultValue: "The compiler’s own word stands for the app’s in one label: \(list).")
            : String(localized: "collection.note.labels.some",
                     defaultValue: "The compiler’s own words stand for the app’s in these labels: \(list).")
    }

    // MARK: Naming documents

    /// The documents named by their numbers in the contents list: "document 3", "documents 2 and 5", "documents 1–4
    /// and 7". A run of three or more numbers is written as a range.
    public static func documentsPhrase(_ numbers: [Int]) -> String {
        let sorted = Array(Set(numbers)).sorted()
        var parts: [String] = []
        var index = 0
        while index < sorted.count {
            var end = index
            while end + 1 < sorted.count, sorted[end + 1] == sorted[end] + 1 { end += 1 }
            if end - index >= 2 {
                parts.append("\(sorted[index])–\(sorted[end])")
            } else {
                parts.append(contentsOf: sorted[index...end].map(String.init))
            }
            index = end + 1
        }
        let list = joined(parts)
        return sorted.count == 1
            ? String(localized: "collection.note.document", defaultValue: "document \(list)")
            : String(localized: "collection.note.documents", defaultValue: "documents \(list)")
    }

    /// Items joined as the Note writes a list: "a", "a and b", "a, b and c". *Documents Cited, Not Included* joins its
    /// pages and a page's documents with it too (L51).
    static func joined(_ items: [String]) -> String {
        guard let last = items.last else { return "" }
        guard items.count > 1 else { return last }
        let andWord = String(localized: "collection.note.and", defaultValue: "and")
        return items.dropLast().joined(separator: ", ") + " \(andWord) " + last
    }

    /// A phrase with its first letter capitalized, to open a sentence: "Documents 2 and 5".
    private static func capitalized(_ phrase: String) -> String {
        guard let first = phrase.first else { return phrase }
        return first.uppercased() + phrase.dropFirst()
    }
}

// MARK: - CollectionBlockCoverage

/// The line of coverage (L50; the Collections design's §8.2, A1): what a block can fill from the collection's volumes,
/// said under the block's tick in step 2, on its row in the outline, and on the page under its title where it is empty
/// or partly filled.
///
/// **Why.** A block fills from what a volume's editors marked, and that differs by era. 265 of the 553 volumes tag no
/// person, so a Persons Index over them is the one row *Nothing to list*; 53, all but one of them from 1865 to 1906,
/// print no source note, which Sources & Archives fills from. Run 1 of Wave 6 prep read the first in 1.0 (1861): the
/// eight telegrams of `frus1946v06`, whose editors tagged no one, printed *Nothing to list*, and nothing said why.
///
/// **What it reads:** the bundled `volume-annotations-index.json` (``VolumeAnnotationsIndex``), which counts by volume how
/// many documents carry each layer. A volume gives a block its layer where one of its documents carries it
/// (``Layer/isGiven(by:)``).
///
/// **What it must not say** (the plan of record's L50). The file counts by volume, at one index version and one commit
/// of the corpus. So the line names volumes, never documents, and:
/// - a volume the block lists something of gives it, whatever the file says, so that the line never contradicts the rows
///   under it: a volume corrected since the file was counted can carry what the file says it lacks;
/// - a volume the file does not hold, and the block lists nothing of, leaves the line unsaid, since nothing says what it
///   gives: a side-loaded volume, or one newer than the file.
///
/// **The words.** The two sentences for several volumes are the owner's (Wave 6 prep, decision 6, "The browser's line,
/// adapted"), after the People browser's caption (`AnnotationsAxisViews.swift`, *People are tagged in 288 of 553
/// volumes, and only those volumes' people appear here.*); the one-volume form, and each other layer's words in the same
/// shape, are the row's. The owner reviews them in `Docs/EditableContent/`.
///
/// Version history:
///   1.0 — L50: initial implementation
///   1.1 — L51: *Documents Cited, Not Included* reads ``Layer/documentReferences``, worded since L50
///   1.2 — L52: *Abbreviations & Terms* reads ``Layer/abbreviations``, worded since L50
public struct CollectionBlockCoverage: Sendable, Equatable {

    /// What a block fills from, as the volumes' editors marked it.
    public enum Layer: String, CaseIterable, Sendable {
        /// The people the editors tagged (`AnnotationCategory.people`): the Persons Index.
        case people
        /// A source note of either form, an archival citation or a file number above the heading
        /// (``VolumeAnnotations/sourceNotes``): Sources & Archives.
        case sourceNotes
        /// A reference to another document: by its number, to a printed page or to another volume (`xrefDocuments`,
        /// `xrefPages`, `xrefVolumes`), each of which the index resolves to a document (the third review's J40):
        /// *Documents Cited, Not Included* (L51).
        case documentReferences
        /// A linked abbreviation, in any part of a document or on its `@ana` (`AnnotationCategory.abbreviations`; J40,
        /// DATA-7): *Abbreviations & Terms* (L52), whose own line says where it leaves out a term linked only in a part
        /// the collection does not print (`TermsLeftOut`).
        case abbreviations

        /// Whether `annotations` gives the layer: one of the volume's documents carries it.
        public func isGiven(by annotations: VolumeAnnotations) -> Bool {
            switch self {
            case .people:
                return annotations.count(.people) > 0
            case .sourceNotes:
                return annotations.sourceNotes > 0
            case .documentReferences:
                return annotations.count(.xrefDocuments) + annotations.count(.xrefPages)
                    + annotations.count(.xrefVolumes) > 0
            case .abbreviations:
                return annotations.count(.abbreviations) > 0
            }
        }
    }

    /// The layer the block fills from.
    public let layer: Layer
    /// How many volumes the collection's documents are from.
    public let volumes: Int
    /// Of those, how many give the block its layer.
    public let giving: Int

    /// The coverage of a block that fills from `layer` over the volumes of the collection's documents, or `nil` where
    /// nothing can be said: no annotations file, no document, or a volume the file does not hold and the block lists
    /// nothing of.
    ///
    /// - Parameters:
    ///   - layer: What the block fills from.
    ///   - volumeIds: The volume of each of the collection's documents, in any order, repeats allowed.
    ///   - index: The bundled annotations file, or `nil` where the host has none.
    ///   - listedFrom: The volumes the block lists something of, each of which gives it; empty where the block is not
    ///     resolved, as under a tick and on the outline's row.
    public init?(layer: Layer, volumeIds: [String], index: VolumeAnnotationsIndex?, listedFrom: Set<String> = []) {
        guard let index else { return nil }
        let distinct = Set(volumeIds.filter { !$0.isEmpty })
        guard !distinct.isEmpty else { return nil }
        var giving = 0
        for volumeId in distinct {
            if listedFrom.contains(volumeId) {
                giving += 1
                continue
            }
            guard let annotations = index[volumeId] else { return nil }
            if layer.isGiven(by: annotations) { giving += 1 }
        }
        self.layer = layer
        self.volumes = distinct.count
        self.giving = giving
    }

    /// Whether every volume gives the block its layer, so that there is nothing to say.
    public var isComplete: Bool { giving == volumes }

    /// Whether no volume gives it: the block lists nothing, and its line stands in the place of *Nothing to list*.
    public var givesNothing: Bool { giving == 0 }

    /// The line, or `nil` where every volume gives the layer: "The editors tagged people in 3 of this collection’s 5
    /// volumes, and only those volumes’ people are listed." The counts are formatted for `locale` (`CountCopy`).
    public func line(locale: Locale = .autoupdatingCurrent) -> String? {
        guard !isComplete else { return nil }
        let words = Self.words(for: layer)
        if givesNothing { return volumes == 1 ? words.noneOfOne : words.none }
        return CountCopy.phrase(giving, one: words.someOne, many: words.someMany,
                                then: [volumes.formatted(.number.locale(locale))], locale: locale)
    }

    /// A layer's four sentences: some of the volumes give it, `%1$@` of `%2$@`, with one or several giving it; none of
    /// several does; the collection's one volume does not.
    private struct Words {
        let someOne: String
        let someMany: String
        let none: String
        let noneOfOne: String
    }

    private static func words(for layer: Layer) -> Words {
        switch layer {
        case .people:
            return Words(
                someOne: String(localized: "collection.coverage.people.some.one",
                                defaultValue: "The editors tagged people in %1$@ of this collection’s %2$@ volumes, and only that volume’s people are listed."),
                someMany: String(localized: "collection.coverage.people.some.many",
                                 defaultValue: "The editors tagged people in %1$@ of this collection’s %2$@ volumes, and only those volumes’ people are listed."),
                none: String(localized: "collection.coverage.people.none",
                             defaultValue: "The editors tagged people in none of this collection’s volumes, so no one is listed."),
                noneOfOne: String(localized: "collection.coverage.people.none.oneVolume",
                                  defaultValue: "The editors did not tag people in this collection’s one volume, so no one is listed."))
        case .sourceNotes:
            return Words(
                someOne: String(localized: "collection.coverage.sourceNotes.some.one",
                                defaultValue: "The editors wrote source notes in %1$@ of this collection’s %2$@ volumes, and only that volume’s sources are listed."),
                someMany: String(localized: "collection.coverage.sourceNotes.some.many",
                                 defaultValue: "The editors wrote source notes in %1$@ of this collection’s %2$@ volumes, and only those volumes’ sources are listed."),
                none: String(localized: "collection.coverage.sourceNotes.none",
                             defaultValue: "The editors wrote source notes in none of this collection’s volumes, so no source is listed."),
                noneOfOne: String(localized: "collection.coverage.sourceNotes.none.oneVolume",
                                  defaultValue: "The editors did not write source notes in this collection’s one volume, so no source is listed."))
        case .documentReferences:
            return Words(
                someOne: String(localized: "collection.coverage.documentReferences.some.one",
                                defaultValue: "The editors referred to other documents in %1$@ of this collection’s %2$@ volumes, and only that volume’s references are listed."),
                someMany: String(localized: "collection.coverage.documentReferences.some.many",
                                 defaultValue: "The editors referred to other documents in %1$@ of this collection’s %2$@ volumes, and only those volumes’ references are listed."),
                none: String(localized: "collection.coverage.documentReferences.none",
                             defaultValue: "The editors referred to other documents in none of this collection’s volumes, so no document is listed."),
                noneOfOne: String(localized: "collection.coverage.documentReferences.none.oneVolume",
                                  defaultValue: "The editors did not refer to other documents in this collection’s one volume, so no document is listed."))
        case .abbreviations:
            return Words(
                someOne: String(localized: "collection.coverage.abbreviations.some.one",
                                defaultValue: "The editors linked abbreviations in %1$@ of this collection’s %2$@ volumes, and only that volume’s terms are listed."),
                someMany: String(localized: "collection.coverage.abbreviations.some.many",
                                 defaultValue: "The editors linked abbreviations in %1$@ of this collection’s %2$@ volumes, and only those volumes’ terms are listed."),
                none: String(localized: "collection.coverage.abbreviations.none",
                             defaultValue: "The editors linked abbreviations in none of this collection’s volumes, so no term is listed."),
                noneOfOne: String(localized: "collection.coverage.abbreviations.none.oneVolume",
                                  defaultValue: "The editors did not link abbreviations in this collection’s one volume, so no term is listed."))
        }
    }
}

// MARK: - CollectionGeneratedBlockType.coverageLayer

extension CollectionGeneratedBlockType {

    /// What the block fills from as the volumes' editors marked it, which its line of coverage reads (L50), or `nil` for a
    /// block every volume can fill (the Bibliography and the Chronology list every document), one the author fills (the
    /// Thematic Index, from the author's tags), or one that lists nothing of the documents (the Note on the Text).
    /// *Documents Cited, Not Included* fills from the references to documents the editors made (L51), and *Abbreviations &
    /// Terms* from the abbreviations they linked (L52). *Archival Files Cited* (L53) has none: the annotations file counts
    /// no layer of the footnotes' archival pointers, and its own line says what it lists, for which years, wherever it is.
    public var coverageLayer: CollectionBlockCoverage.Layer? {
        switch self {
        case .personsIndex: return .people
        case .archivalSources: return .sourceNotes
        case .documentsCited: return .documentReferences
        case .abbreviations: return .abbreviations
        case .bibliography, .chronology, .thematicIndex, .archivalFilesCited, .noteOnTheText: return nil
        }
    }
}
