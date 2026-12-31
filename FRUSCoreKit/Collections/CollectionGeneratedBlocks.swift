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
///   1.6 — L54: what the three changed blocks read, each with a default, so the packet's source and every stub compile
///          unchanged and print what they printed before but for the grouping (the third review's J35): the
///          Bibliography's ``citationStyle``, ``volumeCitation(volumeId:)`` and ``printedPages(for:)``; Sources &
///          Archives' ``archivalIndexes``, for a class in words and a scan; the Chronology's ``administrations``
///   1.7 — L193: ``documentNumbering``, the collection's own numbers for its documents, and ``shortVolumeName(volumeId:)``,
///          what a list across volumes names a volume by, each with a default, so the packet's source and every stub
///          compile unchanged, number nothing and name a volume by its id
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

    /// A volume by its short form without the series' name (L193; `FRUSShortCitation.volume(in:namesSeries:)`), "1964–1968,
    /// vol. XXIX, pt. 1", in the collection's style: what a list of the collection's documents names each one's volume by where
    /// the collection spans volumes. The default is the volume's id, which the lists printed until then.
    func shortVolumeName(volumeId: String) -> String

    /// The collection's own numbers for its documents (L193), by which every block then names them: "Item 3 (_FRUS_,
    /// 1981–1988, vol. I, doc. 76)" in a row of one document, "Items 10–12, 23, 24" in a row that can name many. `nil`, the
    /// default, where the collection doesn't number its documents, and each block names them by their volumes' numbers.
    var documentNumbering: CollectionDocumentNumbering? { get }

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

    /// The collection's citation style (L54), in whose words the Bibliography names a document under its volume's entry:
    /// "Document 475" in History at State, "doc. 475" in Chicago and Turabian, as each style's citation names it. The
    /// default is History at State, 1.0's.
    var citationStyle: CitationStyle { get }

    /// A volume cited once, in the collection's style (L54; `CitationFormatter.formatVolume(_:)`), its italics as the
    /// exporters read them: the Bibliography's entry, which its documents are listed under. `nil` where the catalogue
    /// does not know the volume, and then the entry is the volume's short form (``shortVolumeCitation(volumeId:)``). The
    /// default is `nil`.
    func volumeCitation(volumeId: String) -> String?

    /// The pages each document is printed on (L54; `PageRangeStore.printedPages(forDocuments:inVolume:)`), keyed
    /// `"volumeId/documentId"`, which the Bibliography prints after each document's number. A document the index cannot
    /// place on a page is absent; the default places none.
    func printedPages(for documents: [(volumeId: String, documentId: String)]) async -> [String: ClosedRange<Int>]

    /// The bundled indexes the host loaded (L54): Sources & Archives reads a central file's class in words from its two
    /// label tables and a document's scan from the Numerical File's rolls and the digitized ranges. The default holds
    /// none, which reads no class and finds no scan.
    var archivalIndexes: ArchivalIndexes { get }

    /// The presidential administrations, each with its term (L54; `administration-profiles-index.json`), which the
    /// Chronology heads its documents by where they fall under more than one. The default is none, which prints no
    /// heading.
    var administrations: [AdministrationProfile] { get }

    /// The days the presidency changed, with the documents dated on them (L168; `presidential-handovers.json`), by which
    /// the Chronology puts such a document under the president in office when it was written. The default is none, and
    /// then a document goes by its first day alone, the incoming president's on a day of change.
    var presidentialHandovers: PresidentialHandovers? { get }

    /// What each of `documents` prints of the hour it was written (L168; ``PrintedDate``), keyed
    /// `"volumeId/documentId"`, read from its volume. The Chronology asks only for a document dated on or beside a day of
    /// change that the list lacks. A document whose volume isn't here is absent; the default gives none.
    func printedDates(for documents: [(volumeId: String, documentId: String)]) async -> [String: PrintedDate]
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

    /// The volume's id (L193), for a data source that makes no short form.
    public func shortVolumeName(volumeId: String) -> String { volumeId }

    /// No numbers of the collection's own (L193), for a data source that resolves no block, the Archives Visit packet's, and
    /// a test's.
    public var documentNumbering: CollectionDocumentNumbering? { nil }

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

    /// History at State (L54), the style 1.0 printed every block in.
    public var citationStyle: CitationStyle { .historyAtState }

    /// No volume's entry (L54): the Bibliography names each volume by its short form.
    public func volumeCitation(volumeId: String) -> String? { nil }

    /// No pages (L54): the Bibliography names each document by its number alone.
    public func printedPages(for documents: [(volumeId: String, documentId: String)]) async
        -> [String: ClosedRange<Int>] { [:] }

    /// No indexes (L54): no class is read in words and no scan is found.
    public var archivalIndexes: ArchivalIndexes { ArchivalIndexes() }

    /// No administrations (L54): the Chronology prints no heading.
    public var administrations: [AdministrationProfile] { [] }

    /// No list (L168): the Chronology goes by each document's first day.
    public var presidentialHandovers: PresidentialHandovers? { nil }

    /// No hours (L168): a document of a day of change that the list lacks goes by Washington's working day.
    public func printedDates(for documents: [(volumeId: String, documentId: String)]) async -> [String: PrintedDate] { [:] }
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
/// - **Bibliography** — each volume cited once in the collection's style (`volumeCitation`, L54), its documents
///   beneath by number and the pages each is printed on, deduplicated by `(volumeId, documentId)` and sorted by
///   volume then document number (series order — FRUS citations have no author-first form, so alphabetical-by-author
///   doesn't apply).
/// - **Chronology** — `document_dates` metadata, formatted at its true precision
///   (year/month/day); date order, membership order breaking ties; undated documents in
///   a trailing "Undated" group; a heading for each president where the documents fall under more than one (L54), with
///   a document of a day the presidency changed under the one in office when it was written (L168).
/// - **Sources & Archives** — `document_sources` structured rows grouped by archival
///   collection, a central file by its class (L54), enriched with the bundled NARA Catalog resolutions (lot file
///   first, else record group); referencing documents listed beneath at indent 1, with a scan where there is one.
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
///   1.13 — L54: three of 1.0's blocks print differently, with no switch (decision 171): Sources & Archives groups a
///          central file by its class and classification, with the class in words and a document's scan (A8); the
///          Bibliography cites each volume once, its documents and their pages beneath (A10); the Chronology heads each
///          president's documents where there is more than one, with a heading for a day of change and a line (A11)
///   1.14 — L72 (the owner's answer of 2026-11-29, "By class"): Sources & Archives groups the Paris Peace Conference's
///          own file, Record Group 256, by the class of the Commission's scheme, "Paris Peace Conference Records,
///          184.01102, RG 256", with no class in words and no scan; and the Numerical File's case numbers by case
///          (the owner's answer "Take L72's picks", D), "Numerical File, case 4478, RG 59"
///   1.15 — 2026-12-09: row Copy-5 — the empty row reads "This collection’s documents provide nothing for this list."
///          (the voice guide's rules 12 and 17: no dash, and not "block", the app's own word), and a page's several
///          documents are named in two sentences, split at the owner's semicolon (rule 11, decision 615)
///   1.16 — L134 (#2277, decision 886): a row of *Documents Cited, Not Included* that names one document, or one page,
///          leads to it on history.state.gov, and a row of several pages to their volume's (the owner's answer 595)
///   1.17 — L134 (#2228, the owner's answer 593): where the Persons Index's rule leaves no one, its row says the rule
///          (`personsIndexBelowThresholdText`), where it said the documents had nothing to list
///   1.18 — L167 (the owner's answer 741): Sources & Archives lists a lot the index stores under a bare "Files" by the
///          name its notes print before the number (``PrintedLotName``), as an Archives Visit names every lot; and the
///          Central Intelligence Agency's job number is a "Job" in both, where it was a "Lot"
///   1.19 — L168 (the owner's answers 717 to 723, 729 and 743): the Chronology puts a document dated on the day the
///          presidency changed, or to a span of a month or less that includes it, under the president in office when it
///          was written (``PresidentialHandovers``), where it gave the day a heading of its own
///   1.20 — L168 (the owner's answer 846): the Chronology prints a date of one month or one year once, "April 1865",
///          where it printed its two ends, "April 1865 – April 1865"
///   1.21 — L193 (the owner's answers 1044 and 1048): where the collection numbers its documents, every list names them by
///          those numbers (``CollectionDocumentNumbering``), but for the Bibliography, a list of volumes, which gives them
///          after the volume's own. Where it doesn't and the collection spans volumes, the Persons Index, the Thematic Index
///          and Sources & Archives name each volume by its short form, "Document 330 (1964–1968, vol. XXIX, pt. 1)", where
///          they gave its code on history.state.gov, "(frus1964-68v29p1)"
///   1.22 — L212: *Archival Files Cited* lists a note once under a file that it names and then says *Ibid.* of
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
        // How the Chronology's headings fall, where it heads its documents by administration (L54).
        var chronologyLine: String?
        switch type {
        case .bibliography:
            rows = await bibliographyRows(documents: documents, numbers: numbers, dataSource: dataSource)
        case .chronology:
            let chronology = await chronologyRows(documents: documents, numbers: numbers,
                                                  dataSource: dataSource, locale: locale)
            rows = chronology.rows
            chronologyLine = chronology.line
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
        // What the block lists, said on every page that prints it (L53): *Archival Files Cited*'s kinds of file by years;
        // and how the Chronology's headings fall, wherever it prints one (L54).
        let statement = type == .archivalFilesCited ? archivalFilesCitedLine : chronologyLine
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
               defaultValue: "None of this collection’s documents has anything to list here.")
    }

    /// The Persons Index's row where its rule leaves no one (#2228, L134, the owner's answer 593): a collection of
    /// four or more documents lists only the people the editors tagged in at least two of them (`personsIndexRows`),
    /// and nobody is. Its numbers are the rule's, in words, so a change to the threshold changes this text.
    public static var personsIndexBelowThresholdText: String {
        String(localized: "collection.generated.personsIndex.belowThreshold",
               defaultValue: "In a collection of four or more documents, FRUS Explorer lists only the people the editors tagged in at least two of them. No one in this collection is tagged in more than one.")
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
        /// The central file's class the index stored for the note (`document_sources.decimal_class`, L54): `861.00`,
        /// `POL 27 VIET S`. Sources & Archives groups a central file by it. `nil` where the index read none, or the
        /// source does not say.
        public let decimalClass: String?

        /// Creates a source record.
        public init(volumeId: String, documentId: String, repository: String?,
             recordGroup: String?, lotFile: String?, seriesName: String?, rawText: String,
             citationEra: String? = nil, decimalClass: String? = nil) {
            self.volumeId = volumeId
            self.documentId = documentId
            self.repository = repository
            self.recordGroup = recordGroup
            self.lotFile = lotFile
            self.seriesName = seriesName
            self.rawText = rawText
            self.citationEra = citationEra
            self.decimalClass = decimalClass
        }

        /// The record with `name` as its series.
        fileprivate func withSeries(_ name: String?) -> SourceRecord {
            SourceRecord(volumeId: volumeId, documentId: documentId, repository: repository, recordGroup: recordGroup,
                         lotFile: lotFile, seriesName: name, rawText: rawText, citationEra: citationEra,
                         decimalClass: decimalClass)
        }
    }

    /// A scan of what a document was printed from (L54): the link a document's row in Sources & Archives carries, and the
    /// caveat Source Explorer gives its route (the third review's J47), since a scan is a file's and never a document's.
    public struct ArchivalScan: Sendable, Equatable {
        /// What was scanned.
        public enum Route: Sendable, Equatable {
            /// A roll of the Numerical File of 1906–1910, which holds the case.
            case numericalFileRoll
            /// A digitized range of the decimal file, which the document's serial falls in.
            case decimalRange
        }

        /// What was scanned.
        public let route: Route
        /// The scan: the roll's or the range's PDF where it publishes one, else its catalog record, which holds the
        /// viewer.
        public let urlString: String
        /// How many scans hold the file: a case split across rolls, or ranges laid over one another, of which the
        /// link is the first roll, or the narrowest range.
        public let count: Int

        /// Creates a scan.
        public init(route: Route, urlString: String, count: Int) {
            self.route = route
            self.urlString = urlString
            self.count = count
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
    ///
    /// **By volume** (L54; the Collections design's A10): each volume is cited once, its entry in the collection's style
    /// (`volumeCitation(volumeId:)`, the bibliography's entry of decision 161's desk check), linked to its page on
    /// history.state.gov, and its documents follow at indent 1, each by its number in the style's words and the pages
    /// it is printed on: "doc. 475, pp. 696–709" (``bibliographyDocumentLine(_:numbers:pages:style:)``). Until L54 each
    /// document was a full citation of its own, so the eight telegrams of Run 1 were eight entries of some 200
    /// characters that differed in their last number.
    @MainActor
    private static func bibliographyRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> [CollectionGeneratedRow] {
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
        let pages = await dataSource.printedPages(for: sorted)
        let style = dataSource.citationStyle
        let numbering = dataSource.documentNumbering
        var rows: [CollectionGeneratedRow] = []
        var volume: String?
        for document in sorted {
            if document.volumeId != volume {
                volume = document.volumeId
                // A volume the catalogue knows is cited in full and linked; another by its short form, unlinked.
                if let entry = dataSource.volumeCitation(volumeId: document.volumeId) {
                    rows.append(CollectionGeneratedRow(
                        text: entry, url: FRUSCanonicalURL.volumeURL(volumeId: document.volumeId)?.absoluteString))
                } else {
                    rows.append(CollectionGeneratedRow(text: dataSource.shortVolumeCitation(volumeId: document.volumeId)))
                }
            }
            rows.append(CollectionGeneratedRow(
                text: bibliographyDocumentLine(document, numbers: numbers, pages: pages[documentKey(document)],
                                               style: style, numbering: numbering),
                indentLevel: 1))
        }
        return rows
    }

    /// A document under its volume's entry in the Bibliography (L54): its number in the words of the style's citation,
    /// "Document 475" in History at State and "doc. 475" in Chicago and Turabian, and the pages it is printed on, "p.
    /// 689" or "pp. 696–709", where the index places it. A document the volume prints without a number is "Unnumbered
    /// (d710a-1)" (#1493), and one whose number this device has not read is named by its id in the number's place, as
    /// every block's list names it ("Document eta_d1"). The collection's own number follows where it has one (L193),
    /// "Document 245, pp. 642–646 (Item 28)": this is a list of volumes, so the volume's number stays first.
    static func bibliographyDocumentLine(_ document: (volumeId: String, documentId: String), numbers: [String: String],
                                         pages: ClosedRange<Int>?, style: CitationStyle,
                                         numbering: CollectionDocumentNumbering? = nil) -> String {
        let own = numbering?.name(volumeId: document.volumeId, documentId: document.documentId).map { " (\($0))" } ?? ""
        let token = referenceToken(document, numbers: numbers)
        let name: String
        if !token.isNumber {
            name = token.text
        } else {
            switch style {
            case .historyAtState:
                name = documentRef(token.text)
            case .chicago, .turabian:
                name = String(localized: "collection.generated.bibliography.doc", defaultValue: "doc. \(token.text)")
            }
        }
        guard let pages else { return name + own }
        let printedOn = pages.lowerBound == pages.upperBound
            ? String(localized: "collection.generated.bibliography.page", defaultValue: "p. \(String(pages.lowerBound))")
            : String(localized: "collection.generated.bibliography.pages",
                     defaultValue: "pp. \(String(pages.lowerBound))–\(String(pages.upperBound))")
        return "\(name), \(printedOn)\(own)"
    }

    // MARK: - Chronology

    /// Chronology rows: dated documents ascending by `date_iso` (membership order
    /// breaking ties), each as a precision-honest date + the document's short form (L49;
    /// `shortCitation(volumeId:documentId:printedNumber:)`), since the collection prints the document in full, after its own
    /// number where it has one (L193; ``citedDocument(_:numbers:dataSource:)``);
    /// undated documents follow in a trailing "Undated" group (a heading row with the
    /// documents indented beneath it).
    ///
    /// **By administration** (L54; the Collections design's A11): where the dated documents fall under more than one
    /// president, a heading opens each president's documents, "Harry S. Truman, 1945–1953", and they follow at indent
    /// 1, as the undated do; a collection under one president prints as it did (``AdministrationHeading``). With the
    /// rows, the block's line, which says how the headings fall, or `nil` where it prints none
    /// (``chronologyByAdministrationLine(placesSharedDays:)``).
    ///
    /// **A document of a day the presidency changed goes under the president in office when it was written** (L168;
    /// decisions 1135 to 1143): by the list its host passes, or by the list's rule where it isn't on it
    /// (``PresidentialHandovers``), which may read the hour the document prints. A document dated to a span of a month or
    /// less that includes such a day goes the same way. Every other document goes by its first day.
    @MainActor
    private static func chronologyRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource,
        locale: Locale
    ) async -> (rows: [CollectionGeneratedRow], line: String?) {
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

        // The heading each dated document falls under, and whether a day of change decided it (L168).
        let terms = dataSource.administrations.sorted { $0.start < $1.start }
        let handovers = terms.isEmpty ? nil : dataSource.presidentialHandovers
        let days = dated.map { (first: String($0.meta.dateISO.prefix(10)),
                                last: String(($0.meta.dateISOMax ?? $0.meta.dateISO).prefix(10))) }
        let unlisted = zip(dated, days).filter { item, day in
            handovers?.needsPrintedDate(volumeId: item.doc.volumeId, documentId: item.doc.documentId,
                                        first: day.first, last: day.last) ?? false
        }.map { $0.0.doc }
        let printed = unlisted.isEmpty ? [:] : await dataSource.printedDates(for: unlisted)
        var entries = zip(dated, days).map { item, day in
            let id = handovers?.administrationID(volumeId: item.doc.volumeId, documentId: item.doc.documentId,
                                                 first: day.first, last: day.last, printed: printed[documentKey(item.doc)])
            let term = id.flatMap { id in terms.firstIndex { $0.id == id } }
            return (item: item, heading: term.map(AdministrationHeading.term) ?? AdministrationHeading(day: day.first, terms: terms),
                    placedByHandover: term != nil)
        }
        // By president first, since two documents of one day may fall under two and each president's stay together; then
        // by date (ISO `yyyy-MM-dd` strings sort correctly as strings); membership order breaks ties.
        entries.sort {
            ($0.heading?.order ?? 0, $0.item.meta.dateISO, $0.item.index)
                < ($1.heading?.order ?? 0, $1.item.meta.dateISO, $1.item.index)
        }

        // A heading opens each president's documents only where there is more than one president (L54).
        let headsByAdministration = Set(entries.compactMap { $0.heading }).count > 1
        var rows: [CollectionGeneratedRow] = []
        var current: AdministrationHeading?
        for (item, heading, _) in entries {
            if headsByAdministration, let heading, heading != current {
                rows.append(CollectionGeneratedRow(text: heading.text(terms: terms, locale: locale)))
                current = heading
            }
            rows.append(CollectionGeneratedRow(
                text: dateLabel(for: item.meta, locale: locale),
                secondaryText: citedDocument(item.doc, numbers: numbers, dataSource: dataSource),
                indentLevel: headsByAdministration ? 1 : 0))
        }
        if !undated.isEmpty {
            rows.append(CollectionGeneratedRow(
                text: String(localized: "collection.generated.chronology.undated",
                             defaultValue: "Undated")))
            rows.append(contentsOf: undated.map {
                CollectionGeneratedRow(text: citedDocument($0, numbers: numbers, dataSource: dataSource), indentLevel: 1)
            })
        }
        let line = headsByAdministration
            ? chronologyByAdministrationLine(placesSharedDays: entries.contains { $0.placedByHandover }) : nil
        return (rows, line)
    }

    /// The heading a dated document falls under in the Chronology (L54; the Collections design's A11): a president's
    /// term, or the days before the first term the app holds.
    ///
    /// ## By its first day, but for a day of change
    /// A term runs from its first day to the day the next begins, so the first day a document is dated says who was in
    /// office, except on the day the presidency changed. Until L168 a document of such a day had a heading of the day's
    /// own, between the two presidents', which named both and claimed neither (the third review's J48). Each of those
    /// documents has since been read and placed, and ``PresidentialHandovers`` gives its president before this type is
    /// asked. Where a host passes no list, the day is the incoming president's.
    ///
    /// **A range, or a date known only to its month or year, falls under its first day** (the padded start the index
    /// stores), and the block's line says so: 3,774 ranges run across a change (a full index at version 76, 2026-11-28).
    /// A range of a month or less that includes one is placed with the day's documents (L168). **A day before the first
    /// term** the app holds, Lincoln's of 4 March 1861, falls under a heading of those days: 507 documents are dated before
    /// it, from 1620 on.
    enum AdministrationHeading: Hashable {
        /// Before the first term.
        case before
        /// The term at this index of the sorted terms.
        case term(Int)

        /// The heading `day` (`yyyy-MM-dd`) falls under among `terms`, sorted by their first day; `nil` where there are
        /// no terms.
        init?(day: String, terms: [AdministrationProfile]) {
            guard let first = terms.first else { return nil }
            // The last term to begin on or before the day.
            self = day < first.start ? .before : .term(terms.lastIndex { $0.start <= day } ?? 0)
        }

        /// Where the heading stands in the block, the days before the first term ahead of every president.
        var order: Int {
            switch self {
            case .before: return -1
            case .term(let index): return index
            }
        }

        /// The heading's text: "Harry S. Truman, 1945–1953"; "Before March 4, 1861".
        func text(terms: [AdministrationProfile], locale: Locale) -> String {
            switch self {
            case .before:
                let day = CollectionGeneratedBlocks.dateLabel(iso: terms.first?.start ?? "", precision: .day, locale: locale)
                return String(localized: "collection.generated.chronology.before",
                              defaultValue: "Before \(day)")
            case .term(let index):
                // "1945–1953"; Garfield's "1881", a term of one year; the sitting president's "2025–".
                let term = terms[index]
                let start = String(term.start.prefix(4))
                let end = term.end.map { String($0.prefix(4)) }
                let years = end == start ? start : start + "–" + (end ?? "")
                return String(localized: "collection.generated.chronology.administration",
                              defaultValue: "\(term.president), \(years)")
            }
        }
    }

    /// The Chronology's line where it heads its documents by administration (L54): how the headings fall, by date, and,
    /// where the block holds a document of a day of change, how that one was placed (L168). The words are the owner's, from
    /// row *1.1's copy pass* (answer 370) and L168 (answer 743), and are reviewed in `Docs/EditableContent/`.
    ///
    /// - Parameter placesSharedDays: Whether the list of the days two presidents share, or its rule, placed a document in
    ///   the block.
    /// - Returns: The line, one paragraph.
    static func chronologyByAdministrationLine(placesSharedDays: Bool) -> String {
        let byDate = String(localized: "collection.generated.chronology.line",
                            defaultValue: "FRUS Explorer lists each document under the president in office on the first day it is dated.")
        guard placesSharedDays else { return byDate }
        return byDate + " " + String(
            localized: "collection.generated.chronology.line.sharedDays",
            defaultValue: "A document dated on the day the presidency changed, or to a span of a month or less that includes it, goes under the president in office when it was written. If the document does not show when that was, it goes under the president who held office for most of that working day or span.")
    }

    /// Formats a date at its true stored precision — "1969", "February 1969", or the
    /// long day form — honest to the source TEI rather than the padded ISO value.
    /// A range (`dateISOMax` differing from `dateISO`) renders as "start – end", or once
    /// where the two read the same, as Search prints it (`SearchResultDate.text`): a date of
    /// one month is stored as its first and last days, and reads "April 1865" (L168).
    private static func dateLabel(for meta: DocumentDateMetadata, locale: Locale) -> String {
        let start = dateLabel(iso: meta.dateISO, precision: meta.precision, locale: locale)
        guard let maxISO = meta.dateISOMax, maxISO != meta.dateISO else { return start }
        let end = dateLabel(iso: maxISO, precision: meta.precision, locale: locale)
        return end == start ? start : "\(start) – \(end)"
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
    ///
    /// **A central file is grouped by its class** (L54; the Collections design's A8), where 1.0 made each file number a
    /// group of its own, so Run 1's eight telegrams of `frus1946v06` were eight groups, four of them in 861.00
    /// (``CentralFile``):
    /// - **The class is the one the index stored** for the note (`document_sources.decimal_class`, a read that until L54
    ///   did not select it), for a note the index read as a central file: `citation_era` decimal, subject_numeric or
    ///   cfpf. The 170 other notes that store a class name it in a later sentence of a library's note (measured over a
    ///   full index at version 76), and keep 1.0's grouping.
    /// - **And by the classification it was filed under** (the third review's J47): the Department renumbered the
    ///   decimal classes on 1 January 1950, and 761.00 is a file of Soviet relations before that day and of Soviet
    ///   internal affairs after it; 141 classes are cited on both sides of it. The year is the file's own where its number
    ///   carries one, else the document's (`DecimalFileSegment.filingYear`, Source Explorer's *Filing Period*).
    /// - **The class in words** follows its label, from the label table of its system over the group's years
    ///   (``classReading(_:coveringYears:indexes:)``), with the classification it was read in; where the table cannot say,
    ///   the classification alone.
    /// - **The Central Foreign Policy File is one file**, as *Archival Files Cited* lists it (L53).
    /// - **Each document's row names its own file number** under a class or the Foreign Policy File, since the group no
    ///   longer does.
    /// - **The Paris Peace Conference's own file**, Record Group 256, is grouped by the class of the Commission's scheme
    ///   (L72, the owner's answer of 2026-11-29, "By class"), "Paris Peace Conference Records, 184.01102, RG 256", read
    ///   from its number (`ParisPeaceRecords.commissionClass(ofFileNumber:)`) and keyed with its record group, since 49 of
    ///   the 147 classes its notes print are the Department's numbers too, letter case aside. No class in words, since the
    ///   Department's table does not describe the Commission's file, and no scan, since a scan's two routes are the
    ///   Department's.
    /// - **The Numerical File's case numbers** (L72, the owner's answer "Take L72's picks", D), in the volumes of 1907 to
    ///   1911, are grouped by case, "Numerical File, case 4478, RG 59" (`CollectionKeying.numericalFileCase(ofFileNumber:
    ///   volumeYear:)`), each row naming its number and the roll's scan where one is known.
    /// - **A central file whose class the index did not read** is a group of its own, as 1.0 made every file, named by its
    ///   number, "Central Files, 5727/165, RG 59", a Numerical File case until L72: 7,149 of the 190,813 decimal notes of a full
    ///   index at version 76, and 196 of 190,901 at 77, which reads more forms of a decimal number 76 refused (#2079), d470's
    ///   `811.20200(D)/2–546` of Run 1 among them, and whose Commission's notes and Numerical File cases group by their
    ///   readings (above); the 196 print a misprint or no class (`7601.61/17`). Reading their classes is the index's, not
    ///   this block's.
    /// - **A scan** of what the document was printed from, where one is known, is its row's link, with the caveat Source
    ///   Explorer gives its route (``scan(of:filingYear:indexes:)``, J47).
    /// - **A lot the index stores under a bare "Files"** (L167, the owner's answer 741), "File" or "Folder" is listed by the
    ///   name FRUS prints for it, "S/S–NSC Files, Lot 72 D 316" (``withLotNames(_:)``): 549 of the 13,984 notes that cite a
    ///   lot in a full index at version 80. A box keeps a group of its own.
    @MainActor
    private static func archivalSourceRows(
        documents: [(volumeId: String, documentId: String)],
        numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) async -> Listing {
        let records = withLotNames(await dataSource.documentSources(for: documents))
        guard !records.isEmpty else { return Listing() }
        let recordsByKey = Dictionary(records.map { (documentKey(($0.volumeId, $0.documentId)), $0) },
                                      uniquingKeysWith: { first, _ in first })
        // The documents' dates, for the year each central file was filed in.
        let dates = await dataSource.dateMetadata(for: documents)
        let indexes = dataSource.archivalIndexes

        // Group in membership order so document lists come out in collection order.
        var groups: [String: SourceGroup] = [:]
        var order: [String] = []
        var volumes: Set<String> = []
        for doc in documents {
            let key = documentKey(doc)
            guard let record = recordsByKey[key] else { continue }
            let year = filingYear(of: record, date: dates[key])
            let file = CentralFile(record, filingYear: year)
            let groupKey = file?.groupKey ?? groupKey(for: record)
            if groups[groupKey] == nil {
                groups[groupKey] = SourceGroup(record: record, centralFile: file)
                order.append(groupKey)
            }
            groups[groupKey]?.members.append(SourceGroup.Member(document: doc, record: record, filingYear: year))
            volumes.insert(doc.volumeId)
        }

        let multiVolume = spansMultipleVolumes(documents)
        // By label; one class under its two classifications shares a label, and the earlier goes first (L54).
        let sortedGroups = order
            .compactMap { key in groups[key].map { (key: key, group: $0, label: label(for: $0)) } }
            .sorted { a, b in
                let order = a.label.localizedStandardCompare(b.label)
                return order == .orderedSame ? a.key < b.key : order == .orderedAscending
            }
            .map(\.group)

        var rows: [CollectionGeneratedRow] = []
        for group in sortedGroups {
            if let file = group.centralFile {
                let years = group.members.compactMap(\.filingYear)
                let span = years.min().flatMap { low in years.max().map { low...$0 } }
                rows.append(CollectionGeneratedRow(text: label(for: group),
                                                   secondaryText: file.description(coveringYears: span, indexes: indexes)))
            } else {
                let link = dataSource.archivalResolution(recordGroup: group.record.recordGroup,
                                                         lotFile: group.record.lotFile)
                rows.append(CollectionGeneratedRow(
                    text: label(for: group),
                    secondaryText: link?.title,
                    url: link?.urlString))
            }
            rows.append(contentsOf: group.members.map { member in
                // Under a class or the Foreign Policy File the row names the file number; under any other group the
                // group's label is the file, as in 1.0.
                let number = group.centralFile?.rowsNameTheirFiles == true ? CitedFile.trimmed(member.record.seriesName) : nil
                // A scan is a central file's of the Department's: a lot's or a library's series is never read as a file
                // number, and the Commission's file is not on either route (L72).
                let scan = group.centralFile?.hasDepartmentScans == true
                    ? scan(of: member.record, filingYear: member.filingYear, indexes: indexes) : nil
                let secondary = [number, scan.map(scanCaveat)].compactMap { $0 }.joined(separator: ". ")
                return CollectionGeneratedRow(text: referenceRowText(member.document, multiVolume: multiVolume,
                                                                     numbers: numbers, dataSource: dataSource),
                                              secondaryText: secondary.isEmpty ? nil : secondary,
                                              url: scan?.urlString,
                                              indentLevel: 1)
            })
        }
        return Listing(rows: rows, volumes: volumes)
    }

    /// `records`, with a name in place of each lot's bare "Files", "File" or "Folder" (L167): the one that the lot's notes
    /// stored so agree on (``PrintedLotName/agreed(in:)``). Where they print none, or don't agree, those notes are given no
    /// series, and so join the lot's documents that have none.
    private static func withLotNames(_ records: [SourceRecord]) -> [SourceRecord] {
        func isBare(_ record: SourceRecord) -> Bool {
            record.lotFile?.isEmpty == false && PrintedLotName.isKindAlone(record.seriesName ?? "")
        }
        func lotKey(_ record: SourceRecord) -> String { groupKey(for: record.withSeries(nil)) }
        let names = Dictionary(grouping: records.filter(isBare), by: lotKey).mapValues { notes in
            PrintedLotName.agreed(in: notes.map { ($0.lotFile, $0.rawText) })
        }
        return records.map { isBare($0) ? $0.withSeries(names[lotKey($0)] ?? nil) : $0 }
    }

    /// The year a document's central file was filed in (L54): the file number's own year where it carries one, else the
    /// document's, as Source Explorer's *Filing Period* reads it (`DecimalFileSegment.filingYear`); `nil` for neither.
    private static func filingYear(of record: SourceRecord, date: DocumentDateMetadata?) -> Int? {
        DecimalFileSegment.filingYear(for: record.seriesName,
                                      documentDay: DecimalFileSegment.DocumentDay(iso: date?.dateISO,
                                                                                  precision: date?.precision),
                                      documentYear: date.flatMap { Int($0.dateISO.prefix(4)) })
    }

    /// A central file as Sources & Archives groups it (L54): by its class and the classification it was filed under,
    /// or, for the Central Foreign Policy File, as one file; the Paris Peace Conference's own file by the class of the
    /// Commission's scheme (L72). `nil` for every other source, which keeps 1.0's group.
    private struct CentralFile {
        /// What the group is.
        enum Kind {
            /// A class of the decimal or the subject-numeric file: `861.00`, `POL 27 VIET S`.
            case classed(String)
            /// The Central Foreign Policy File, from 1973.
            case foreignPolicyFile
            /// A central file of RG 59 whose class the index did not read, by its number, a group of its own as 1.0
            /// made every file: `6993/3`, a number of 1917.
            case file(String)
            /// A case of the Numerical File, 1906–1910 (L72, the owner's answer "Take L72's picks", D): `4478`, read from
            /// the note's number (`CollectionKeying.numericalFileCase(ofFileNumber:volumeYear:)`), never stored as a class.
            case numericalFileCase(String)
            /// A class of the decimal file the American Commission to Negotiate Peace kept, Record Group 256 (L72, the
            /// owner's answer of 2026-11-29, "By class"): `184.01102`, read from the note's number
            /// (`ParisPeaceRecords.commissionClass(ofFileNumber:)`) and never stored as the Department's class.
            case parisPeaceConference(String)
        }

        /// The decimal file's two classifications (the third review's J47): the Department renumbered its classes on 1
        /// January 1950.
        enum Classification: String {
            /// The classification of 1910, in force to the end of 1949.
            case of1910 = "1910"
            /// The classification of 1950, and its handbook of 1960, to the decimal file's close in 1963.
            case of1950 = "1950"

            /// "classification of 1910–1949", as the class's line names it.
            var phrase: String {
                switch self {
                case .of1910:
                    return String(localized: "collection.generated.sources.classification1910",
                                  defaultValue: "classification of 1910–1949")
                case .of1950:
                    return String(localized: "collection.generated.sources.classification1950",
                                  defaultValue: "classification of 1950–1963")
                }
            }
        }

        /// What the group is.
        let kind: Kind
        /// The decimal classification its documents were filed under; `nil` for a subject-numeric class, the Foreign
        /// Policy File, and a decimal file whose year is not known.
        let classification: Classification?

        /// The file `record` names, filed in `filingYear`, or `nil` where the index did not read it as a central file
        /// with a class, or as the Foreign Policy File.
        init?(_ record: SourceRecord, filingYear: Int?) {
            guard let era = record.citationEra, Self.centralFileEras.contains(era) else { return nil }
            if ParisPeaceRecords.applies(recordGroup: record.recordGroup ?? ""),
               let number = CitedFile.trimmed(record.seriesName),
               let cls = ParisPeaceRecords.commissionClass(ofFileNumber: number) {
                kind = .parisPeaceConference(cls)
                classification = nil
            } else if let cls = CitedFile.trimmed(record.decimalClass) {
                kind = .classed(cls)
                if CollectionKeying.isSubjectNumericClass(cls) {
                    classification = nil
                } else {
                    classification = filingYear.map { $0 < 1950 ? .of1910 : .of1950 }
                }
            } else if era == "cfpf" {
                kind = .foreignPolicyFile
                classification = nil
            } else if CollectionKeying.bareRG(record.recordGroup) == "59", let number = CitedFile.trimmed(record.seriesName) {
                if let numericalCase = CollectionKeying.numericalFileCase(
                    ofFileNumber: number, volumeYear: SourceNoteParser.volumeYear(ofVolumeId: record.volumeId)) {
                    kind = .numericalFileCase(numericalCase)
                } else {
                    kind = .file(number)
                }
                classification = nil
            } else {
                return nil
            }
        }

        /// Whether each document's row names its own file number: under a class or the Foreign Policy File, which the
        /// label does not; never under a file the label names.
        var rowsNameTheirFiles: Bool {
            if case .file = kind { return false }
            return true
        }

        /// Whether a document's row may link a scan: a file of the Department's, on the Numerical File's rolls or a
        /// digitized range of its decimal file (``CollectionGeneratedBlocks/scan(of:filingYear:indexes:)``); never the
        /// Commission's, whose numbers are often the Department's and would match its ranges (L72).
        var hasDepartmentScans: Bool {
            if case .parisPeaceConference = kind { return false }
            return true
        }

        /// The `citation_era`s of the notes the index read as a central file (`IndexingPipeline.baseDocumentSourceRow`).
        static let centralFileEras: Set<String> = ["decimal", "subject_numeric", "cfpf"]

        /// What the documents of one group share.
        var groupKey: String {
            switch kind {
            case .classed(let cls): return "c|\(cls)|\(classification?.rawValue ?? "")"
            case .foreignPolicyFile: return "cfpf"
            case .file(let number): return "f|\(number)"
            // Keyed with the record group (L72): the Commission's 861.00 is not the Department's.
            case .parisPeaceConference(let cls): return "rg256|\(cls)"
            case .numericalFileCase(let numericalCase): return "nf|\(numericalCase)"
            }
        }

        /// The group's label: "Central Files, 861.00", "Central Foreign Policy File", "Central Files, 5727/165",
        /// "Paris Peace Conference Records, 184.01102", "Numerical File, case 4478", before the record group.
        var name: String {
            switch kind {
            case .classed(let designation), .file(let designation):
                return String(localized: "collection.generated.sources.centralFiles",
                              defaultValue: "Central Files, \(designation)")
            case .foreignPolicyFile:
                return ExternalCitation.centralForeignPolicyFileName
            case .parisPeaceConference(let cls):
                return String(localized: "collection.generated.sources.parisPeaceConference",
                              defaultValue: "Paris Peace Conference Records, \(cls)")
            case .numericalFileCase(let numericalCase):
                return String(localized: "collection.generated.sources.numericalFileCase",
                              defaultValue: "Numerical File, case \(numericalCase)")
            }
        }

        /// The class in words over `span`, the years the group's documents were filed in, with the classification it was
        /// read in: "Union of Soviet Socialist Republics — Political affairs (classification of 1910–1949)"; the
        /// classification alone where the table cannot say; `nil` for the Foreign Policy File, and a class neither names.
        func description(coveringYears span: ClosedRange<Int>?, indexes: ArchivalIndexes) -> String? {
            guard case .classed(let cls) = kind else { return nil }
            let reading = span.flatMap { CollectionGeneratedBlocks.classReading(cls, coveringYears: $0, indexes: indexes) }
            switch (reading, classification?.phrase) {
            case (let reading?, let phrase?):
                return String(localized: "collection.generated.sources.classReading",
                              defaultValue: "\(reading) (\(phrase))")
            case (let reading?, nil):
                return reading
            case (nil, let phrase?):
                return phrase.prefix(1).uppercased() + phrase.dropFirst()
            case (nil, nil):
                return nil
            }
        }
    }

    /// A central file's class in words (L54), over `span`, the years its documents were filed in: the decimal table's
    /// reading for a decimal class (`DecimalClassLabelTable.gloss`), the subject-numeric table's for a subject class
    /// (`SubjectNumericLabelTable.leafGloss`), each by the schedule its own rules choose for the years, and silent where
    /// they cannot say, as on every other surface that reads them (Archival Analytics, Browse's Archives axis).
    static func classReading(_ key: String, coveringYears span: ClosedRange<Int>, indexes: ArchivalIndexes) -> String? {
        if CollectionKeying.isSubjectNumericClass(key) {
            return indexes.subjectNumericLabels?.leafGloss(for: key, coveringYears: span)
        }
        return indexes.decimalClassLabels?.gloss(for: key, coveringYears: span)
    }

    /// The scan of what `record`'s document was printed from (L54; the third review's J47), or `nil`. The two routes
    /// Source Explorer opens:
    /// - **The Numerical File**, for a document of 1906 to 1910: the rolls `central-files-index.json` names for its file
    ///   number, each roll's PDF where the harvest has one, else its catalog record; 2,449 documents resolve to one.
    /// - **A digitized range of the decimal file**, for a number with a serial after its slash and no date there: the
    ///   ranges whose serials hold it, narrowest first, as Source Explorer lists them; 5,326 citations, nearly all in
    ///   763.72, the file of the war of 1914–1918. A date-form number (`861.00/2–2246`, from 1945) has no serial, and its
    ///   month is never read as one.
    static func scan(of record: SourceRecord, filingYear: Int?, indexes: ArchivalIndexes) -> ArchivalScan? {
        guard let file = CitedFile.trimmed(record.seriesName) else { return nil }
        if let year = filingYear, (1906...1910).contains(year),
           let rolls = indexes.centralFiles?.numericalFile.rolls(forFileNumber: file), let roll = rolls.first {
            let url = indexes.rollScans?.scan(forNaId: roll.naId)?.rollPDFURL?.absoluteString ?? roll.catalogURL
            return ArchivalScan(route: .numericalFileRoll, urlString: url, count: rolls.count)
        }
        guard let ranges = indexes.digitizedRanges, DecimalFileSegment.dateFormItem(from: file) == nil,
              let (cls, serial) = DigitizedRangeIndex.classAndSerial(fromFileIdentifier: file) else { return nil }
        let found: [DigitizedRange]
        switch ranges.match(decimalClass: CitedFile.trimmed(record.decimalClass) ?? cls, serial: serial) {
        case .resolved(let range): found = [range]
        case .multipleRanges(let narrowestFirst): found = narrowestFirst
        case .classDigitizedButSerialNotCovered, .none: found = []
        }
        guard let range = found.first, let url = range.rollPDFURL ?? range.catalogURL else { return nil }
        return ArchivalScan(route: .decimalRange, urlString: url.absoluteString, count: found.count)
    }

    /// What a scan's row says of it (L54): the caveat Source Explorer gives its route, since a scan is a file's and never
    /// a document's, and where several hold the file, which one the link is.
    static func scanCaveat(_ scan: ArchivalScan) -> String {
        switch scan.route {
        case .decimalRange:
            // Source Explorer's own sentence for a range (`SourceExplorerPanels.scanCaveat`).
            let caveat = SourceExplorerPanels.scanCaveat
            guard scan.count > 1 else { return caveat }
            return caveat + " " + String(localized: "collection.generated.sources.scan.narrowest",
                                         defaultValue: "The link is the narrowest of the \(scan.count) scanned ranges that contain it.")
        case .numericalFileRoll:
            let caveat = String(localized: "collection.generated.sources.scan.roll",
                                defaultValue: "This is the scan of the entire microfilm roll that holds the case, not a link to this specific document. The roll’s documents are filed in numeric order by case.")
            guard scan.count > 1 else { return caveat }
            return caveat + " " + String(localized: "collection.generated.sources.scan.firstRoll",
                                         defaultValue: "The link is the first of the \(scan.count) rolls that hold it.")
        }
    }

    /// The display label, shared with the trip packet (#830 T-2) so a packet target reads
    /// like a Sources-block group. The grouping KEY is no longer shared: Archive Visits
    /// Phase 1 moved the packet to form-aware unit-grain keys (`TripPacketBuilder.targetKey`),
    /// because this block's key rides the per-document file identifier for central files —
    /// document grain, which is right for a per-volume outline and wrong for a research target.
    ///
    /// The packet spells out the name of the Central Foreign Policy File, which the index stores as "CFPF" with the film number
    /// after it (row L175): "Central Foreign Policy File, film P800005–0443, RG 59, Department of State".
    static func tripPacketLabel(for record: SourceRecord) -> String {
        let stored = "CFPF"
        guard let series = record.seriesName, series == stored || series.hasPrefix(stored + " ") else { return label(for: record) }
        let film = series.dropFirst(stored.count).trimmingCharacters(in: .whitespaces)
        return label(for: record.withSeries("Central Foreign Policy File" + (film.isEmpty ? "" : ", film \(film)")))
    }

    /// A lot's label in the trip packet, "Marshall Mission Files, Lot 54–D270, RG 59, Department of State" (L167, the owner's
    /// answer 741): `lotName`, which ``PrintedLotName`` read from the notes that cite it, where the label has the stored
    /// series, or the number first where there is none. What the index stores as a lot's series is most often a box.
    static func tripPacketLabel(for record: SourceRecord, lotName: String?) -> String {
        label(for: record.withSeries(lotName))
    }

    /// A group's label (L54): a central file's, "Central Files, 861.00, RG 59", its class and record group, whatever
    /// wording each note gives its repository; any other group's, 1.0's, its record's label.
    private static func label(for group: SourceGroup) -> String {
        guard let file = group.centralFile else { return label(for: group.record) }
        guard let rg = CollectionKeying.bareRG(group.record.recordGroup), !rg.isEmpty else { return file.name }
        return [file.name, String(localized: "collection.generated.sources.recordGroup", defaultValue: "RG \(rg)")]
            .joined(separator: ", ")
    }

    private static func groupKey(for record: SourceRecord) -> String {
        let structured = [record.repository, record.recordGroup,
                          record.lotFile, record.seriesName]
        if structured.contains(where: { !($0 ?? "").isEmpty }) {
            return "s|" + structured.map { $0 ?? "" }.joined(separator: "|")
        }
        return "r|" + record.rawText
    }

    /// The display label for an archival collection group: series name, lot file (or the Central
    /// Intelligence Agency's job, L167), record group, and repository in that order (most to least
    /// specific), joined with commas. Falls back to the truncated raw note text when nothing was
    /// parsed.
    private static func label(for record: SourceRecord) -> String {
        var parts: [String] = []
        if let series = record.seriesName, !series.isEmpty { parts.append(series) }
        if let lot = record.lotFile, !lot.isEmpty {
            // The index keeps the Agency's job number where it keeps a lot's (#808), and its notes print "Job 83–00036".
            parts.append(record.repository == "Central Intelligence Agency"
                ? String(localized: "collection.generated.sources.job", defaultValue: "Job \(lot)")
                : String(localized: "collection.generated.sources.lot", defaultValue: "Lot \(lot)"))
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
    /// numbers, falling back to ids; volume-qualified when the collection spans volumes), or "Items N, M, …", the
    /// collection's own numbers, where it has them (L193; ``referenceListText(_:multiVolume:numbers:dataSource:)``).
    /// With the rows, the volumes whose documents they list (L50). Each row carries the editors' ids its identity's
    /// mentions name (L52), which its name's links on the web page lead to it by (decision 202).
    ///
    /// **Where the rule leaves no one, the block says the rule** (#2228, L134): its one row is
    /// ``personsIndexBelowThresholdText``. It said "None of this collection’s documents has anything to list here.", which
    /// is untrue where the editors tagged people, each in one document: *R12 L112*'s four documents, in one of which
    /// they tagged ten.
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
        // Everyone named is below the threshold: the block says so, and why (#2228).
        if listed.isEmpty, threshold > 1 {
            return Listing(rows: [CollectionGeneratedRow(text: personsIndexBelowThresholdText)])
        }
        var volumes: Set<String> = []
        let rows = listed.map { identity in
            // Reference list in collection order (the reader's order).
            let named = documents.filter { identity.documentKeys.contains(documentKey($0)) }
            volumes.formUnion(named.map(\.volumeId))
            let refList = referenceListText(named, multiVolume: multiVolume, numbers: numbers, dataSource: dataSource)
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
                                                              numbers: numbers, dataSource: dataSource),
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
    /// - **A row leads to what it cites on history.state.gov** (#2277, L134; decision 886): a document's row to the
    ///   document's page (`FRUSCanonicalURL.url(volumeId:documentId:)`), a page's to the page's own, the scan with the
    ///   documents on it (`pageURL(volumeId:page:)`), and a row of several pages, no one of which is the row, to their
    ///   volume's page (`volumeURL(volumeId:)`, the owner's answer 595). A row of one page of a volume that numbers its
    ///   pages afresh in each document leads nowhere, where the page map says so
    ///   (``PageSpanResolver/Claim/numberedPerDocument``): the site names a page by its break's id, and those volumes'
    ///   breaks carry none of that form (the E-volumes' `d1-01`, `frus1981-88v16`'s none), so its address would lead
    ///   nowhere. The index leaves a broken reference out (`citedReferences(forDocuments:)`), so a row's address is one
    ///   the site answers for: a microfiche supplement's documents are on the site where a reference to one is not
    ///   broken (`frus1961-63v07-09mSupp/d300` answered 200 on 2026-12-17, and the one broken reference's,
    ///   `frus1958-60v05mSupp/d302`, 404), and no reference in R12's index cites a supplement's page, whose address
    ///   answers 404. The documents citing a row lead nowhere, as before.
    ///
    /// Rows run most cited first, by the number of the collection's documents citing them, then in series order: by
    /// volume, and in a volume its documents by number before its pages by page. Under each, at indent 1, the documents
    /// citing it, in collection order, each by its short form (decision 238), after its own number where it has one (L193). With the rows, the volumes of the documents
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
                if onPage?.claim == .numberedPerDocument { item.isNumberedPerDocument = true }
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
            merged.isNumberedPerDocument = group.contains(where: \.isNumberedPerDocument)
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
                rows.append(CollectionGeneratedRow(
                    text: citations[key] ?? dataSource.citation(
                        volumeId: item.volumeId, documentId: documentId, printedNumber: citedNumbers[key]),
                    url: FRUSCanonicalURL.url(volumeId: item.volumeId, documentId: documentId)?.absoluteString))
            } else {
                // Several pages lead to their volume's page (the owner's answer 595), and one to its own, but for a
                // volume that numbers its pages afresh in each document, whose page the site names by no number.
                let url: URL? = item.pages.count > 1 ? FRUSCanonicalURL.volumeURL(volumeId: item.volumeId)
                    : item.isNumberedPerDocument ? nil
                    : item.pages.first.flatMap { FRUSCanonicalURL.pageURL(volumeId: item.volumeId, page: String($0)) }
                rows.append(CollectionGeneratedRow(
                    text: pageCitation(volume: dataSource.shortVolumeCitation(volumeId: item.volumeId), pages: item.pages),
                    secondaryText: item.onPage.map { pageDocumentsText($0, volumeId: item.volumeId, numbers: citedNumbers) },
                    url: url?.absoluteString))
            }
            // The documents citing it, in collection order, each by its short form.
            let citers = item.citers.sorted { (position[$0] ?? .max) < (position[$1] ?? .max) }
            for citer in citers {
                guard let index = position[citer] else { continue }
                let document = documents[index]
                volumes.insert(document.volumeId)
                rows.append(CollectionGeneratedRow(
                    text: citedDocument(document, numbers: numbers, dataSource: dataSource), indentLevel: 1))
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
        /// Whether the page map says the volume numbers its pages afresh in each document, whose pages the site names by
        /// no page number, so a row of one such page leads nowhere (#2277).
        var isNumberedPerDocument = false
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
    /// 660 begin on this page. The note does not say which one the editors meant.", the numbers its volume's. The second
    /// sentence is the owner's (row *1.1's copy pass*, answer 367), given to all three plurals alike.
    private static func pageDocumentsText(_ onPage: CitedPageMap.Entry, volumeId: String,
                                          numbers: [String: String]) -> String {
        let tokens = onPage.documentIds.map {
            referenceToken((volumeId: volumeId, documentId: $0), numbers: numbers).text
        }
        let list = CollectionNoteOnTheText.joined(tokens)
        let one = tokens.count == 1
        switch onPage.claim {
        case .begins:
            return one
                ? String(localized: "collection.generated.documentsCited.begins.one",
                         defaultValue: "Document \(list) begins on this page.")
                : String(localized: "collection.generated.documentsCited.begins.many",
                         defaultValue: "Documents \(list) begin on this page. The note does not say which one the editors meant.")
        case .printed:
            return one
                ? String(localized: "collection.generated.documentsCited.printed.one",
                         defaultValue: "Document \(list) is printed on this page.")
                : String(localized: "collection.generated.documentsCited.printed.many",
                         defaultValue: "Documents \(list) are printed on this page. The note does not say which one the editors meant.")
        case .numberedPerDocument:
            return one
                ? String(localized: "collection.generated.documentsCited.numbered.one",
                         defaultValue: "Document \(list) prints a page of this number.")
                : String(localized: "collection.generated.documentsCited.numbered.many",
                         defaultValue: "Documents \(list) each print a page of this number. The note does not say which one the editors meant.")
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
    /// stand alone; or "Items 28, 29" where the collection has numbers of its own (L193). Rows run by term, as the volumes order their lists, then by volume in series order, then by id. Each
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
            let refList = referenceListText(named, multiVolume: false, numbers: numbers, dataSource: dataSource)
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
    ///   read: the document by its short form (decision 238), after its own number where it has one (L193), and the note by the number its volume printed, only where it
    ///   printed one (the design's third rule: `ExternalCitation.noteLabel`, which is no position); then the editors'
    ///   words, the clause the pointer was read from. A clause that only says *Ibid.*, or repeats the file's label, is left
    ///   out, and a box or film number the clause does not carry stands in its place. Two pointers that print alike are one
    ///   row, and so are a note's own words for a file and its *Ibid.* for the same one, unless the *Ibid.* has a box or film
    ///   number that the words don't give (L212). In the series 1,234 rows only named a note again, and 12 give another number.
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
            let short = citedDocument(document, numbers: numbers, dataSource: dataSource)
            for citation in citations {
                var file = files[CitedFile.id(of: citation)] ?? CitedFile(citation)
                let clause = editorsClause(of: citation, fileLabel: file.label)
                let note = CitedFile.Note(text: noteCitation(short, label: citation.noteLabel),
                                          words: clause ?? CitedFile.trimmed(citation.fileId), isEditors: clause != nil)
                if !file.notes.contains(where: { $0.text == note.text && $0.words == note.words }) { file.notes.append(note) }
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
            rows.append(contentsOf: file.notes.filter { note in !file.notes.contains { $0.says(all: note) } }.map {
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
        /// The notes that name it.
        var notes: [Note] = []

        /// A note that names the file.
        struct Note {
            /// The document and the note.
            let text: String
            /// The editors' words, or the box or film number of a note that only says *Ibid.*, or `nil` where it has none.
            let words: String?
            /// Whether they're the editors' words.
            let isEditors: Bool

            /// Whether this row, in the editors' words, says all that `other` does (L212), the same note's *Ibid.*: it has the box
            /// or film number too, or there's none to have. "Box 29" isn't in "Box 293".
            func says(all other: Note) -> Bool {
                guard isEditors, !other.isEditors, text == other.text, let words else { return false }
                guard let number = other.words else { return true }
                return words.range(of: NSRegularExpression.escapedPattern(for: number) + #"(?!\w)"#, options: .regularExpression) != nil
            }
        }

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
    /// 474, note 39.", or "Item 9 (_FRUS_, 1945, vol. II, doc. 266), note 4." after the collection's own number (L193); the
    /// document alone where the volume printed no number for the note, or the index recorded none.
    private static func noteCitation(_ short: String, label: String?) -> String {
        guard let label = CitedFile.trimmed(label) else { return short }
        return String(localized: "collection.generated.archivalFilesCited.note",
                      defaultValue: "\(CitationPunctuation.withoutTerminalPeriod(short)), note \(label).")
    }

    /// The editors' words for a pointer: the clause the index read it from, "861.00/2–1246", "S/P Files: Lot 66 D 487";
    /// `nil` where the clause only says *Ibid.* or repeats the file's label.
    private static func editorsClause(of citation: ExternalCitation, fileLabel: String) -> String? {
        guard let clause = CitedFile.trimmed(citation.rawText), clause != fileLabel,
              clause.range(of: #"^ibid[.,]*$"#, options: [.regularExpression, .caseInsensitive]) == nil else { return nil }
        return clause
    }

    /// *Archival Files Cited*'s line (L53; decisions 191 and 196): which kinds of file the footnote grammar reads, for
    /// which years, and what it does not read; then that a file is listed wherever a footnote cites it, the file a
    /// document was printed from included. Worded by the owner in row *1.1's copy pass* (answer 368), from the owner's
    /// own draft (Wave 6 prep, "Archival Files Cited + line") and the row's third sentence after Source Explorer's
    /// footer (decision 255). The owner reviews them in `Docs/EditableContent/`.
    static var archivalFilesCitedLine: String {
        [String(localized: "collection.generated.archivalFilesCited.line.kinds",
                defaultValue: "This list names the archival files that the documents’ footnotes cite. They are lot files, presidential library collections, the Department’s central files (by decimal number to 1963, and by subject from 1963 to 1973), and the Central Foreign Policy File (from 1973)."),
         String(localized: "collection.generated.archivalFilesCited.line.unread",
                defaultValue: "A subject file cited without a number, such as POL US–USSR, is not listed."),
         String(localized: "collection.generated.archivalFilesCited.line.ownFile",
                defaultValue: "A file is listed wherever a footnote cites it, even when the document itself was printed from that file.")]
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
        /// One document of the group, with its own note and the year its file was filed in (L54).
        struct Member {
            /// The document.
            let document: (volumeId: String, documentId: String)
            /// Its parsed source row: under a class, its own file number.
            let record: SourceRecord
            /// The year its central file was filed in, or `nil`.
            let filingYear: Int?
        }

        /// The representative parsed source row (labels + resolution keys).
        let record: SourceRecord
        /// The central file the group is (L54), or `nil` for a group keyed as 1.0 keyed it.
        let centralFile: CentralFile?
        /// The referencing documents, in collection order.
        var members: [Member] = []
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
    /// document not indexed whose id is not `d` + a number), `"12"`, `"373a"`. A document the volume prints WITHOUT a
    /// number reads "Unnumbered (d710a-1)" (#1493, decision D5), or with `volumeName`, its volume's in a list across
    /// volumes, "Unnumbered (d710a-1, 1946, vol. VI)" — it used to read as its id dressed as a number, "Document d710a-1".
    private static func referenceToken(
        _ doc: (volumeId: String, documentId: String), numbers: [String: String], volumeName: String? = nil
    ) -> ReferenceToken {
        if documentNumber(doc, numbers: numbers) == nil,
           CitableDocumentNumber.isUnnumbered(printed: numbers[documentKey(doc)]) {
            return ReferenceToken(
                text: CitableDocumentNumber.unnumberedLabel(
                    documentId: doc.documentId, volumeId: volumeName.map(CollectionDocumentNumbering.bracketed)),
                isNumber: false)
        }
        return ReferenceToken(text: documentNumber(doc, numbers: numbers) ?? doc.documentId, isNumber: true)
    }

    /// One of the collection's documents by its short form (L49), "_FRUS_, 1946, vol. VI, doc. 475.", after the collection's
    /// own number for it where it has one, "Item 26 (_FRUS_, 1946, vol. VI, doc. 475)" (L193; answer 1044): what a row that
    /// names one document in full prints.
    @MainActor
    private static func citedDocument(
        _ doc: (volumeId: String, documentId: String), numbers: [String: String],
        dataSource: some CollectionGeneratedBlockDataSource
    ) -> String {
        let short = dataSource.shortCitation(volumeId: doc.volumeId, documentId: doc.documentId,
                                             printedNumber: numbers[documentKey(doc)])
        return dataSource.documentNumbering?.named(short, volumeId: doc.volumeId, documentId: doc.documentId) ?? short
    }

    /// A short reference row for indent-1 document lists (sources & thematic blocks): "Document 12", with its volume's short
    /// form when the collection spans volumes, "Document 330 (1964–1968, vol. XXIX, pt. 1)" (L193; answer 1048), where it
    /// was the volume's id — or, for a document the volume prints without a number, its "Unnumbered (id)" label alone
    /// (#1493). Where the collection numbers its documents, the row is ``citedDocument(_:numbers:dataSource:)``'s.
    @MainActor
    private static func referenceRowText(
        _ doc: (volumeId: String, documentId: String), multiVolume: Bool,
        numbers: [String: String], dataSource: some CollectionGeneratedBlockDataSource
    ) -> String {
        if dataSource.documentNumbering != nil {
            return citedDocument(doc, numbers: numbers, dataSource: dataSource)
        }
        let volume = multiVolume ? dataSource.shortVolumeName(volumeId: doc.volumeId) : nil
        let token = referenceToken(doc, numbers: numbers, volumeName: volume)
        guard token.isNumber else { return token.text }
        let qualified = volume.map { "\(token.text) \(CollectionDocumentNumbering.inParentheses($0))" } ?? token.text
        return documentRef(qualified)
    }

    /// "Document 12": a document by its number, with its volume after it where the caller gives one.
    private static func documentRef(_ number: String) -> String {
        String(localized: "collection.generated.documentRef", defaultValue: "Document \(number)")
    }

    /// An inline list of documents — a Persons index entry's: "Document 12" or "Documents 12, 373a", in the
    /// order given. The word goes before the list only when it names at least one number (#1493): a list of
    /// unnumbered documents alone reads "Unnumbered (d710a-1), Unnumbered (d710a-2)", since "Documents
    /// Unnumbered (…)" says nothing true; a mixed list keeps it, "Documents 373, Unnumbered (d710a-1)".
    ///
    /// **Across volumes, the documents of one volume share its name** (L193; answer 1048), at the place of the first of
    /// them, and the volumes are set apart by semicolons: "Documents 152 (1977–1980, vol. XVII, pt. 3); 115, 123 (1977–1980,
    /// vol. XI, pt. 1)". Until then each number had its volume's id beside it. An unnumbered document's label has parentheses
    /// of its own, which hold its volume.
    ///
    /// **Where the collection numbers its documents** (L193; answer 1044) the list is of those numbers alone, "Items 10–12,
    /// 23, 24", since each leads to the document's head, which cites it.
    @MainActor
    private static func referenceListText(
        _ documents: [(volumeId: String, documentId: String)], multiVolume: Bool,
        numbers: [String: String], dataSource: some CollectionGeneratedBlockDataSource
    ) -> String {
        if let own = dataSource.documentNumbering?.list(of: documents) { return own }
        // What stands between the list's separators: a document, or across volumes a volume's documents.
        var parts: [(texts: [String], volumeName: String?)] = []
        var partOfVolume: [String: Int] = [:]
        var namesANumber = false
        for document in documents {
            let volume = multiVolume ? dataSource.shortVolumeName(volumeId: document.volumeId) : nil
            let token = referenceToken(document, numbers: numbers, volumeName: volume)
            guard token.isNumber else {
                parts.append(([token.text], nil))
                continue
            }
            namesANumber = true
            if volume != nil, let part = partOfVolume[document.volumeId] {
                parts[part].texts.append(token.text)
            } else {
                partOfVolume[document.volumeId] = parts.count
                parts.append(([token.text], volume))
            }
        }
        let joined = parts.map { part in
            let texts = part.texts.joined(separator: ", ")
            return part.volumeName.map { "\(texts) \(CollectionDocumentNumbering.inParentheses($0))" } ?? texts
        }.joined(separator: multiVolume ? "; " : ", ")
        guard namesANumber else { return joined }
        return documents.count == 1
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
/// - which numbers its documents go by (L193): the collection's own, *Item 1*, *Item 2* and so on, where it numbers its
///   documents, and that a number after *Document* or *doc.* is the volume's (answer 1047); otherwise, where the Note calls a
///   document by its number at all, that the number is the contents list's (answer 1049);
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
/// their numbers in the contents list (#1993): "document 3", or "Item 3" where the collection numbers its documents, since
/// the two are one number. **Its sentences are the owner's to choose** (the plan of record's L58):
/// these are the row's proposal.
///
/// Version history:
///   1.0 — L58: initial implementation
///   1.1 — L51: ``joined(_:)`` is internal, so *Documents Cited, Not Included* writes its lists as the Note does
///   1.2 — L46: the selected passages depth: the documents given in passages and the sign, those with no passage to
///          print, and the passages left out because their words are not found (``Document/passages``)
///   1.3 — 2026-12-09: row Copy-5 (decision 568) — the reworded labels' paragraph says "FRUS Explorer’s default", the
///          name an export gives the app, where it said "the app’s default"
///   1.4 — L193 (the owner's answers 1047 and 1049): it says which numbers its documents go by, where it said nothing and
///          *documents 2 and 5* could be read as the volumes' numbers; and it names them as the collection does where the
///          collection numbers them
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
    /// Whether the collection numbers its documents itself (L193; ``CollectionDocumentNumbering``).
    public var numbersDocuments: Bool

    /// Creates the Note's reading of a collection.
    public init(documents: [Document], quotedPassageCount: Int = 0, wording: CollectionWording = CollectionWording(),
                numbersDocuments: Bool = false) {
        self.documents = documents
        self.quotedPassageCount = quotedPassageCount
        self.wording = wording
        self.numbersDocuments = numbersDocuments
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

    /// The Note's paragraphs, in order: which numbers its documents go by, the compiler's titles, what is left out, the
    /// headnotes, the quoted passages, the reworded labels. Empty when it has nothing to say. `_…_` marks italics, as every
    /// format reads it.
    public var paragraphs: [String] {
        var names = DocumentNames(
            numbering: numbersDocuments ? CollectionDocumentNumbering(documents: [], wording: wording) : nil)
        let paragraphs = [titlesParagraph(&names), leftOutParagraph(&names), headnotesParagraph(&names),
                          quotedPassagesParagraph, labelsParagraph].compactMap { $0 }
        // Written last, since the sentence about the contents list's numbers is said only where one is used.
        return [numbersParagraph(names)].compactMap { $0 } + paragraphs
    }

    /// How the Note's sentences name documents (L193): by the collection's own numbers where it has them, "Item 3", else by
    /// the contents list's, "document 3"; and whether any sentence has named one.
    private struct DocumentNames {
        /// The collection's own numbers, for their words; `nil` where it doesn't number its documents.
        let numbering: CollectionDocumentNumbering?
        /// Whether a sentence has named a document by its number.
        private(set) var hasNamedOne = false

        /// The documents numbered `numbers`, inside a sentence.
        mutating func phrase(_ numbers: [Int]) -> String {
            hasNamedOne = true
            return numbering?.phrase(numbers) ?? CollectionNoteOnTheText.documentsPhrase(numbers)
        }

        /// The documents numbered `numbers`, opening a sentence.
        mutating func opening(_ numbers: [Int]) -> String {
            CollectionNoteOnTheText.capitalized(phrase(numbers))
        }
    }

    // MARK: The paragraphs

    /// Which numbers the documents go by (L193): the collection's own, which are said to be so wherever it has them (answer
    /// 1047); or the contents list's, said only where a sentence of the Note names a document by one (answer 1049).
    private func numbersParagraph(_ names: DocumentNames) -> String? {
        guard let numbering = names.numbering else {
            return names.hasNamedOne
                ? String(localized: "collection.note.numbers.contents",
                         defaultValue: "This note numbers the documents as the contents list does, not as their volumes do.")
                : nil
        }
        guard !documents.isEmpty else { return nil }
        let (first, second) = (numbering.phrase([1]), numbering.phrase([2]))
        return String(localized: "collection.note.numbers.own",
                      defaultValue: "This collection numbers its documents in its own order, as _\(first)_, _\(second)_, and so on. A number after _Document_ or _doc._ is the document’s number in its volume.")
    }

    /// The compiler's titles and the date lines under them. The collection's author is each sentence's subject, as the
    /// owner worded them in row *1.1's copy pass* (answer 371).
    private func titlesParagraph(_ names: inout DocumentNames) -> String? {
        let titled = documents.filter(\.hasTitle).map(\.number)
        guard !titled.isEmpty else { return nil }
        var sentences: [String] = []
        if titled.count > 1, titled.count == documents.count {
            sentences.append(String(localized: "collection.note.titles.all",
                                    defaultValue: "This collection’s author set every document’s title; under each, the _As published:_ line shows the document’s heading as its volume printed it."))
        } else if titled.count == 1 {
            sentences.append(String(localized: "collection.note.titles.one",
                                    defaultValue: "This collection’s author set the title of \(names.phrase(titled)); under that title, the _As published:_ line shows the document’s heading as its volume printed it."))
        } else {
            sentences.append(String(localized: "collection.note.titles.some",
                                    defaultValue: "This collection’s author set the titles of \(names.phrase(titled)); under each, the _As published:_ line shows the document’s heading as its volume printed it."))
        }
        let dated = documents.filter(\.hasDateLine).map(\.number)
        // Each of these follows one of the three sentences above, and its "The author also" takes up their "This
        // collection’s author".
        if !dated.isEmpty {
            if dated == titled {
                sentences.append(titled.count == 1
                    ? String(localized: "collection.note.dateLines.underIt",
                             defaultValue: "The author also set the date line under that title.")
                    : String(localized: "collection.note.dateLines.underEach",
                             defaultValue: "The author also set the date line under each title."))
            } else if dated.count == 1 {
                sentences.append(String(localized: "collection.note.dateLines.one",
                                        defaultValue: "The author also set the date line under the title of \(names.phrase(dated))."))
            } else {
                sentences.append(String(localized: "collection.note.dateLines.some",
                                        defaultValue: "The author also set the date lines under the titles of \(names.phrase(dated))."))
            }
        }
        return sentences.joined(separator: " ")
    }

    /// What the collection leaves out of its documents: the text, where a summary or the citation stands in its place;
    /// the footnotes; the archival source notes.
    private func leftOutParagraph(_ names: inout DocumentNames) -> String? {
        var sentences: [String] = []
        let all = documents.count
        let summaries = documents.filter { $0.bodyDepth == .summaryOnly }.map(\.number)
        // Apple Intelligence is the subject, as the owner worded it in row *1.1's copy pass* (answer 372).
        if !summaries.isEmpty {
            if summaries.count == all, all > 1 {
                sentences.append(String(localized: "collection.note.summaries.all",
                                        defaultValue: "Apple Intelligence summarized every document; each summary stands in place of its text."))
            } else if summaries.count == 1 {
                sentences.append(String(localized: "collection.note.summaries.one",
                                        defaultValue: "Apple Intelligence summarized \(names.phrase(summaries)); the summary stands in place of its text."))
            } else {
                sentences.append(String(localized: "collection.note.summaries.some",
                                        defaultValue: "Apple Intelligence summarized \(names.phrase(summaries)); each summary stands in place of its text."))
            }
        }
        // L46: the documents given in selected passages, and the sign that stands where their text is left out; those
        // with no passage to print, which print their headings only (answer 3); and the passages whose words are not found.
        if let passages = passagesParagraph(&names) { sentences.append(passages) }
        let citations = documents.filter { $0.bodyDepth == .index }.map(\.number)
        if !citations.isEmpty {
            if citations.count == all, all > 1 {
                sentences.append(String(localized: "collection.note.citations.all",
                                        defaultValue: "Every document is listed by its citation alone."))
            } else if citations.count == 1 {
                sentences.append(String(localized: "collection.note.citations.one",
                                        defaultValue: "\(names.opening(citations)) is listed by its citation alone."))
            } else {
                sentences.append(String(localized: "collection.note.citations.some",
                                        defaultValue: "\(names.opening(citations)) are listed by their citations alone."))
            }
        }
        let footnotes = documents.filter(\.leavesOutFootnotes).map(\.number)
        if !footnotes.isEmpty {
            sentences.append(footnotes.count == all
                ? String(localized: "collection.note.footnotes.all",
                         defaultValue: "Footnotes’ text is left out; their numbers remain in the text.")
                : String(localized: "collection.note.footnotes.some",
                         defaultValue: "Footnotes’ text is left out of \(names.phrase(footnotes)); their numbers remain in the text."))
        }
        let sourceNotes = documents.filter(\.leavesOutSourceNote).map(\.number)
        if !sourceNotes.isEmpty {
            if sourceNotes.count == all, all > 1 {
                sentences.append(String(localized: "collection.note.sourceNotes.all",
                                        defaultValue: "The archival source notes are left out."))
            } else if sourceNotes.count == 1 {
                sentences.append(String(localized: "collection.note.sourceNotes.one",
                                        defaultValue: "The archival source note of \(names.phrase(sourceNotes)) is left out."))
            } else {
                sentences.append(String(localized: "collection.note.sourceNotes.some",
                                        defaultValue: "The archival source notes of \(names.phrase(sourceNotes)) are left out."))
            }
        }
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }

    /// What the selected passages depth leaves out (L46): the documents given in passages, with the sign that marks where
    /// their text is left out (the owner's answer 1); those with no passage to print, given by their citations alone
    /// (answer 3); and the passages whose words are not found in their documents' text as it now reads (answer 4). `nil`
    /// where no document is at that depth.
    private func passagesParagraph(_ names: inout DocumentNames) -> String? {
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
                                        defaultValue: "\(names.opening(inPassages)) is given in selected passages; the words _Left out of this collection._ stand where its text is left out."))
            } else {
                sentences.append(String(localized: "collection.note.passages.some",
                                        defaultValue: "\(names.opening(inPassages)) are given in selected passages; the words _Left out of this collection._ stand where their text is left out."))
            }
        }
        if !headingOnly.isEmpty {
            sentences.append(headingOnly.count == 1
                ? String(localized: "collection.note.passages.none.one",
                         defaultValue: "\(names.opening(headingOnly)) has no passage to print, and is included with its citation alone.")
                : String(localized: "collection.note.passages.none.some",
                         defaultValue: "\(names.opening(headingOnly)) have no passage to print, and are included with their citations alone."))
        }
        let notFound = documents.filter { ($0.passages?.notFound ?? 0) > 0 }
        let count = notFound.reduce(0) { $0 + ($1.passages?.notFound ?? 0) }
        if count > 0 {
            let phrase = names.phrase(notFound.map(\.number))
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
    /// for every headnote where a single writer wrote them all. The writer is the subject of each, as the owner worded
    /// them in row *1.1's copy pass* (answer 373), so each writer has a whole sentence for each scope.
    private func headnotesParagraph(_ names: inout DocumentNames) -> String? {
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
            // The documents are named only in a sentence that names them, which is what `names` counts.
            let scope: HeadnoteScope = groups.count == 1 && group.numbers.count > 1 ? .all
                : group.numbers.count == 1 ? .one(names.phrase(group.numbers)) : .some(names.phrase(group.numbers))
            return Self.headnotesSentence(group.writer, scope)
        }.joined(separator: " ")
    }

    /// The headnotes a sentence names: every one, where a single writer wrote them all; one document's; or several
    /// documents', each with its documents' phrase ("document 470", "documents 470 and 474").
    private enum HeadnoteScope {
        case all
        case one(String)
        case some(String)
    }

    /// The sentence that says who wrote the headnotes in `scope`. A writer named by nobody is the collection's author.
    private static func headnotesSentence(_ writer: CollectionHeadnoteWriter, _ scope: HeadnoteScope) -> String {
        switch (writer, scope) {
        case (.appleIntelligence, .all):
            return String(localized: "collection.note.headnotes.appleIntelligence.all",
                          defaultValue: "Apple Intelligence wrote the headnotes.")
        case (.appleIntelligence, .one(let documents)):
            return String(localized: "collection.note.headnotes.appleIntelligence.one",
                          defaultValue: "Apple Intelligence wrote the headnote to \(documents).")
        case (.appleIntelligence, .some(let documents)):
            return String(localized: "collection.note.headnotes.appleIntelligence.some",
                          defaultValue: "Apple Intelligence wrote the headnotes to \(documents).")
        case (.person(let name?), .all):
            return String(localized: "collection.note.headnotes.person.all",
                          defaultValue: "\(name) wrote the headnotes.")
        case (.person(let name?), .one(let documents)):
            return String(localized: "collection.note.headnotes.person.one",
                          defaultValue: "\(name) wrote the headnote to \(documents).")
        case (.person(let name?), .some(let documents)):
            return String(localized: "collection.note.headnotes.person.some",
                          defaultValue: "\(name) wrote the headnotes to \(documents).")
        case (.person(nil), .all):
            return String(localized: "collection.note.headnotes.byHand.all",
                          defaultValue: "This collection’s author wrote the headnotes by hand, without Apple Intelligence.")
        case (.person(nil), .one(let documents)):
            return String(localized: "collection.note.headnotes.byHand.one",
                          defaultValue: "This collection’s author wrote the headnote to \(documents) by hand, without Apple Intelligence.")
        case (.person(nil), .some(let documents)):
            return String(localized: "collection.note.headnotes.byHand.some",
                          defaultValue: "This collection’s author wrote the headnotes to \(documents) by hand, without Apple Intelligence.")
        case (.personFromDraft(let name?), .all):
            return String(localized: "collection.note.headnotes.fromDraftByPerson.all",
                          defaultValue: "Apple Intelligence drafted the headnotes, and \(name) edited them.")
        case (.personFromDraft(let name?), .one(let documents)):
            return String(localized: "collection.note.headnotes.fromDraftByPerson.one",
                          defaultValue: "Apple Intelligence drafted the headnote to \(documents), and \(name) edited it.")
        case (.personFromDraft(let name?), .some(let documents)):
            return String(localized: "collection.note.headnotes.fromDraftByPerson.some",
                          defaultValue: "Apple Intelligence drafted the headnotes to \(documents), and \(name) edited them.")
        case (.personFromDraft(nil), .all):
            return String(localized: "collection.note.headnotes.fromDraftByHand.all",
                          defaultValue: "Apple Intelligence drafted the headnotes, and this collection’s author edited them.")
        case (.personFromDraft(nil), .one(let documents)):
            return String(localized: "collection.note.headnotes.fromDraftByHand.one",
                          defaultValue: "Apple Intelligence drafted the headnote to \(documents), and this collection’s author edited it.")
        case (.personFromDraft(nil), .some(let documents)):
            return String(localized: "collection.note.headnotes.fromDraftByHand.some",
                          defaultValue: "Apple Intelligence drafted the headnotes to \(documents), and this collection’s author edited them.")
        }
    }

    /// The quoted passages, and how the app checks them (`ExcerptVerifier`). The count goes through `CountCopy`, whose
    /// one form names no number: "The passage quoted…".
    private var quotedPassagesParagraph: String? {
        guard quotedPassageCount > 0 else { return nil }
        return CountCopy.phrase(
            quotedPassageCount,
            one: String(localized: "collection.note.excerpts.one",
                        defaultValue: "The passage quoted in this collection is an excerpt from its cited document, with any omission marked. FRUS Explorer looks for it in that document’s text, allowing for differences of spacing, quotation marks, dashes, and capitals, and for the omissions marked, but not for any difference of wording."),
            many: String(localized: "collection.note.excerpts.many",
                         defaultValue: "The %@ passages quoted in this collection are excerpts from their cited documents, with any omission marked. FRUS Explorer looks for each in its document’s text, allowing for differences of spacing, quotation marks, dashes, and capitals, and for the omissions marked, but not for any difference of wording."))
    }

    /// The labels the compiler reworded, each with the app's word it stands for. The two words before a number are named only
    /// where the collection numbers its documents, since they print nowhere else, and by the word for one alone where that
    /// one is reworded: *Reading for Item* says enough of *Readings* (L193).
    private var labelsParagraph: String? {
        let labels = wording.rewordedLabels.filter {
            !$0.isDocumentNumbers
                || (numbersDocuments && !($0 == .items && wording.ownWord(for: .item) != nil))
        }
        let reworded = labels.compactMap { label -> String? in
            guard let word = wording.ownWord(for: label) else { return nil }
            return String(localized: "collection.note.labels.pair",
                          defaultValue: "_\(word)_ for \(label.appWord)")
        }
        guard !reworded.isEmpty else { return nil }
        let list = Self.joined(reworded)
        return reworded.count == 1
            ? String(localized: "collection.note.labels.one",
                     defaultValue: "One label uses the collection author’s own word in place of FRUS Explorer’s default: \(list).")
            : String(localized: "collection.note.labels.some",
                     defaultValue: "These labels use the collection author’s own words in place of FRUS Explorer’s defaults: \(list).")
    }

    // MARK: Naming documents

    /// The documents named by their numbers in the contents list: "document 3", "documents 2 and 5", "documents 1–4
    /// and 7". A run of three or more numbers is written as a range (``CollectionDocumentNumbering/ranges(_:)``).
    public static func documentsPhrase(_ numbers: [Int]) -> String {
        let list = joined(CollectionDocumentNumbering.ranges(numbers))
        return Set(numbers).count == 1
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
    fileprivate static func capitalized(_ phrase: String) -> String {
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
/// person, so a Persons Index over them is the one row *Nothing to list*; 75, all but one of them from 1861 to 1906,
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
/// adapted"), after the People browser's caption as it was until row L205 (`AnnotationsAxisViews.swift`, *People are tagged
/// in 288 of 553 volumes, and only those volumes' people appear here.*); the one-volume form, and each other layer's words in the same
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

// MARK: - PrintedLotName

/// The name FRUS prints for a lot file, read from the words just before its number: "Marshall Mission Files" in "Marshall
/// Mission Files, Lot 54–D270: Telegram" (L167, the owner's answer 741, decision 1150).
///
/// The index keeps no such name. Of the 13,984 source notes that cite a lot in a full index at version 80, 11,557 store no
/// series, 1,576 a box ("Box 2057"), 549 only "Files", "File" or "Folder", and 302 other words. So an Archives Visit's lots read
/// it from the notes themselves (`TripPacketBuilder`), and so does Sources & Archives for a note that stores the bare word.
///
/// **What is read:** the last words before "Lot" that a comma, a colon, a semicolon or a full stop sets apart, past any date
/// ("Files of Alexander M. Haig, Jr., 1981–1982, Lot 82D370"). They are a name when they hold a word for a kind of record and
/// something more ("CFM Files", never "Files"), and are not a sentence, a file number or another body of records ("Central
/// Files"). A name FRUS prints after the number ("Lot M–88: CFM Files") is not read: as often, a folder stands there.
///
/// **Measured** over that index, by volume, as a visit usually meets a lot: of the 3,946 lots a volume's source notes or
/// footnotes cite, 3,583 have a name. The source notes name 2,661 of them, the footnotes 23 whose source notes print none or
/// don't agree, and 899 that no source note cites.
enum PrintedLotName {

    /// The name more than half of the notes printing one agree on, in its commonest spelling, or `nil` where they print none
    /// or don't agree. Spellings that differ only in case, spaces or punctuation are one name ("C.F.M. Files", "CFM files");
    /// of two printed equally often the first in order is taken, so the documents' order never decides.
    ///
    /// - Parameter notes: The notes that cite the lot, each with the lot's number as it prints it.
    static func agreed(in notes: [(lot: String?, text: String)]) -> String? {
        agreed(among: notes.compactMap { note in note.lot.flatMap { printed(before: $0, in: note.text) } })
    }

    /// The name more than half of the notes agree on for a records center's accession, read just before its "FRC" as a lot's
    /// is before its "Lot": "Files of Under Secretary Volcker" of "…, Files of Under Secretary Volcker: FRC 56 79 15" (row L182).
    ///
    /// - Parameter notes: The notes that cite the accession, each with the number as it prints it.
    static func agreed(beforeAccession notes: [(number: String, text: String)]) -> String? {
        agreed(among: notes.compactMap { printed(before: $0.number, in: $0.text, past: centerWord) }).map(recordGroup.removed)
    }

    /// `words` with no space at a slash or a dash, as a name is given (``printed(before:in:)``).
    static func closedUp(_ words: String) -> String { joint.replaced(in: words, by: "$1") }

    /// The name more than half of `names` are, in its commonest spelling.
    private static func agreed(among names: [String]) -> String? {
        guard let agreed = Dictionary(grouping: names, by: compared).values.first(where: { $0.count * 2 > names.count })
        else { return nil }
        let spellings = Dictionary(grouping: agreed, by: { $0 }).mapValues(\.count)
        return spellings.min { ($1.value, $0.key) < ($0.value, $1.key) }?.key
    }

    /// The name `note` prints just before `lot`, with no space at a slash or a dash, or `nil` where it prints none.
    ///
    /// The spaces are the index's: `PrintedText` puts one between two marked-up pieces, so "S/S–NSC Files" is stored as "S/S –
    /// NSC Files". Of 1,937 source notes whose lot's name has such a space, the volume's file has none in 1,931.
    static func printed(before lot: String, in note: String) -> String? { printed(before: lot, in: note, past: lotWord) }

    /// The name `note` prints just before `number`, past the word or the letters that lead up to it.
    private static func printed(before number: String, in note: String, past leadingUp: Pattern) -> String? {
        let text = oneSpaced(note), number = oneSpaced(number)
        guard !number.isEmpty, let cited = text.range(of: number, options: .literal) else { return nil }
        let lead = sourceWord.removed(from: leadingUp.removed(from: String(text[..<cited.lowerBound])))
        guard var words = clauses(of: lead).last(where: { !$0.isEmpty && !wholeDate.matches($0) }) else { return nil }

        // A sentence around the name: "(SWNCC Files", "located in the Moscow Embassy Files for 1946".
        if let bracket = words.lastIndex(of: "("), !words[bracket...].contains(")") {
            words = String(words[words.index(after: bracket)...])
        }
        if let place = within.ranges(in: words).last, kind.matches(String(words[place.upperBound...])) {
            words = String(words[place.upperBound...])
        }
        if words.hasSuffix("."), !words.hasSuffix("Jr.") { words.removeLast() }
        words = misprint.replaced(in: words, by: "Files").trimmingCharacters(in: .whitespaces)

        // The last of several citations: ", and Conference Files", or what follows a number that is no date, "Microfilm Box 50
        // and S/S–I Miscellaneous Files".
        if let and = conjunction.ranges(in: words).last {
            let before = String(words[..<and.lowerBound]), name = String(words[and.upperBound...])
            if before.isEmpty || date.removed(from: before).contains(where: \.isNumber), isName(name) { words = name }
        }
        return isName(words) ? joint.replaced(in: words, by: "$1") : nil
    }

    /// Whether `series` is only a word for a kind of record, as the parser stores "Files" for "CFM Files: Lot M–88".
    static func isKindAlone(_ series: String) -> Bool { kindAlone.matches(series.trimmingCharacters(in: .whitespaces)) }

    /// Whether `words` name a body of records. Of the corpus's lots, what runs past 90 letters describes the files instead.
    private static func isName(_ words: String) -> Bool {
        !words.isEmpty && words.count <= 90 && kind.matches(words)
            && ![kindAlone, holder, centralFiles, notInAName, lowerCase].contains { $0.matches(words) }
    }

    /// What two spellings of one name share: its letters and digits, in lower case.
    private static func compared(_ name: String) -> String {
        name.lowercased().replacingOccurrences(of: "&", with: " and ")
            .split { !($0.isASCII && ($0.isLetter || $0.isNumber || $0 == "/")) }
            .map { $0 == "file" ? "files" : String($0) }.joined()
    }

    /// `text` cut at its commas, colons, semicolons and full stops.
    private static func clauses(of text: String) -> [String] {
        let stops = clauseEnd.ranges(in: text)
        return zip([text.startIndex] + stops.map(\.upperBound), stops.map(\.lowerBound) + [text.endIndex])
            .map { text[$0..<$1].trimmingCharacters(in: CharacterSet(charactersIn: " ,:;–—-(")) }
    }

    /// `text` with each run of spaces and line ends as one space.
    private static func oneSpaced(_ text: String) -> String { spaces.replaced(in: text, by: " ") }

    // MARK: What the rule reads by

    /// The words for a kind of record. "Briefing books" is one too, but is a name by itself.
    private static let kinds = "files?|records?|papers|memoranda|memorandums?|memcons|memos|correspondence|letters|diary|diaries|meetings|minutes|documents|collection|cables|telegrams|messages|summaries|chron(?:ological)?|notebooks?|reports"
    /// The month, the day or both that may stand before a year.
    private static let monthAndDay = #"(?:(?:\d{1,2}\s+)?(?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|June?|July?|Aug(?:ust)?|Sept?(?:ember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)\.?\s+)?(?:\d{1,2},?\s+)?"#
    /// A year, or a month or a day with its year.
    private static let day = monthAndDay + #"(?:19|20)?\d{2}"#

    private static let spaces = Pattern(#"\s+"#)
    /// "Lot", as the notes lead up to a number with it: ", Lot", ": FRC Lot", " Lot Files", " lot no.".
    private static let lotWord = Pattern(#"[\s(,:;–—-]*\b(?:FRC\s+)?lots?(?:\s+files?)?(?:\s+(?:no|nos|number)s?\.?)?\s*[:,]?\s*$"#)
    /// "FRC", as the notes lead up to an accession with it: ": FRC", ", FRC:", " FRC #".
    private static let centerWord = Pattern(#"[\s(,:;.–—-]*\b(?:FRCs?|FR)\b[\s:.#–—-]*$"#)
    /// A record group that no comma parts from the name after it: "RG 330 OASD/ISA Files" (`frus1969-76v02` d157).
    private static let recordGroup = Pattern(#"^(?:RG|Record Group)\s*\d+\s+"#)
    private static let sourceWord = Pattern(#"^\s*\[?source:?\]?\s*"#)
    /// Where a clause ends. The stop of an initial ("C.F.M. Files") ends none, nor does the comma before "Jr.", nor its stop.
    private static let clauseEnd = Pattern(#"[,:;]\s+(?!Jr\b)|(?<!\b[A-Za-z])(?<!\bJr)\.\s+(?=[A-Z])"#, matchingCase: true)
    private static let wholeDate = Pattern("^\(day)(?:\\s*[–—-]\\s*\(day))?$")
    /// A date among other words, where two digits alone are a box or a file ("Microfilm Box 50"): its year has the century, and
    /// only the end of a span goes without ("1972–73").
    private static let date = Pattern("\\b\(monthAndDay)(?:19|20)\\d{2}\\b(?:\\s*[–—-]\\s*\(day)\\b)?")
    private static let within = Pattern(#"(?:^|\s)in\s+(?:the\s+)?"#)
    private static let conjunction = Pattern(#"(?:^|\s)and\s+(?:the\s+)?"#)
    private static let kind = Pattern("\\b(?:\(kinds)|briefing books)\\b")
    private static let kindAlone = Pattern("^(?:\(kinds)|folders?)$")
    /// The volumes' misprints of "Files".
    private static let misprint = Pattern(#"\b(?:flies|fites|piles|flles)\b"#)
    /// Who holds the records, which names none.
    private static let holder = Pattern(#"^(?:(?:RG|Record Group)\s*\d+|(?:the )?Department of State|(?:the )?National Archives(?: and Records Administration)?|Washington National Records Center|WNRC|FRC|Federal Records Center)$"#)
    private static let centralFiles = Pattern(#"^(?:Department of State )?Central (?:Foreign Policy |Decimal )?Files?$"#)
    /// A sentence's verb, a word left hanging, a quotation, a file number or another lot.
    private static let notInAName = Pattern(#"\b(?:is|are|was|were|located|filed|furnished|ibid|no)\b|^See |\b(?:in|and|of|the|from)$|[“”"]|\d\.\d|\bLot \d"#, matchingCase: true)
    /// The middle of a sentence, unless an office's letters open it ("p/ppr files").
    private static let lowerCase = Pattern("^[a-z](?![a-z]*/)", matchingCase: true)
    private static let joint = Pattern(#"\s*([/–—-])\s*"#)

    /// A pattern of the rule's, compiled once. It ignores case unless told not to.
    private struct Pattern {
        private let regex: NSRegularExpression?

        init(_ pattern: String, matchingCase: Bool = false) {
            regex = try? NSRegularExpression(pattern: pattern, options: matchingCase ? [] : .caseInsensitive)
        }

        /// Every match in `text`, in order.
        func ranges(in text: String) -> [Range<String.Index>] {
            (regex?.matches(in: text, range: NSRange(text.startIndex..., in: text)) ?? []).compactMap { Range($0.range, in: text) }
        }

        /// Whether `text` holds a match.
        func matches(_ text: String) -> Bool { regex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil }

        /// `text` with every match replaced by `template`.
        func replaced(in text: String, by template: String) -> String {
            regex?.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template) ?? text
        }

        /// `text` without its matches.
        func removed(from text: String) -> String { replaced(in: text, by: "") }
    }
}
