// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif
// SourceNoteKit is a module of its own only where a package builds it as one (FRUSCoreKit's SPM
// target); the app compiles its files into the app's own module, where there is nothing to import.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - Parser Actor

/// Converts a FRUS volume XML file into an array of `FRUSDocumentAST` instances.
///
/// ## Architecture
/// `FRUSDocumentParser` is a Swift actor so that callers `await` the result without
/// blocking the main thread. Internally it delegates to `TEIParserDelegate`, a private
/// `NSObject` subclass that satisfies `XMLParserDelegate`.
///
/// ## Stack-Based Parsing
/// The delegate uses an explicit `[ParseFrame]` stack rather than recursion. Each start
/// element pushes a frame; each end element pops it, builds the corresponding `FRUSASTNode`,
/// and appends it to the parent frame's children list. Stack depth tracks the XML nesting,
/// not Swift call depth — this avoids stack-overflow risk in older FRUS volumes that
/// have very deep element hierarchies.
///
/// ## Whitespace Normalization
/// Rules applied during parsing (see `TEIParserDelegate.normalizedText`):
/// - Whitespace-only text nodes are discarded (suppress XML indentation noise).
/// - Leading/trailing whitespace in a non-empty text node is collapsed to a single
///   space, preserving the word-boundary space around inline styled elements
///   (e.g. `"Secretary "` before `<hi rend="italic">Kissinger</hi>`).
/// - Internal whitespace runs are collapsed to a single space.
///
/// ## Unknown Element Handling
/// Any TEI element not in the known-element table produces a `.unknown` AST node.
/// Unknown elements are never dropped and their text/child content is preserved.
/// This ensures forward compatibility when FRUS.odd gains new elements between app releases.
///
/// ## `xml:id` Attribute
/// FRUS TEI uses the `xml:id` attribute (W3C XML namespace). With Foundation's `XMLParser`
/// operating in non-namespace mode (the default), this attribute appears in the `attributes`
/// dictionary under the key `"xml:id"`. The parser also checks `"id"` as a fallback for
/// documents that omit the namespace prefix.
///
/// Version history:
///   1.0 — Session 06: initial implementation (core elements)
///   1.1 — Session 07: full element coverage; parsePersons / parseTerms methods added
///   1.2 — Session 34: structural-section fallback in TEIParserDelegate so front matter
///          (preface, introduction, errata) can be opened by xml:id in DocumentView
///   1.3 — Session 36: `<date>` element mapped to `.date` AST node; captures `@when`,
///          `@from`, `@to`, `@notBefore`, `@notAfter` for structured date indexing
///   1.4 — Session 38: `<div type="editorialNote">` promoted to full `FRUSDocumentAST` entries;
///          `VolumeStructureParserDelegate` records editorial note IDs in parent section's `documentIds`
///   1.5 — Session 42: `@n` attribute captured in `.footnote` as `printedNumber`
///   1.6 — Session 64: `parseVolumeFull` added; `VolumeFullParseResult` and
///          `FullVolumeParserDelegate` introduced to consolidate three passes into one
///   1.7 — Session 76: `frus:doc-dateTime-min`/`max` attributes captured from
///          `<div type="document">` and stored in `FRUSDocumentAST`; prose-only
///          structural sections (preface, introduction, foreword, appendix, etc.)
///          promoted to quasi-documents during full-volume parse so their content
///          is indexed by `IndexingPipeline`; `"foreword"` added to structural
///          type recognition in `VolumeStructureParserDelegate`
///   1.8 — Session 77: `<choice>` handled in `buildNode` — only the preferred form
///          (`<corr>` > `<reg>` > first non-sic child) is returned; `<sic>` suppressed
///   1.9 — Session 78: `<note rend="inline">` made transparent in `isTransparent` so
///          its children flow inline; `<frus:attachment>` handled in `buildNode` as
///          `.attachment(n:children:)` AST node
///   2.0 — Session 79: `<ab>` mapped to `.paragraph` in `buildNode`
///   2.1 — Session 2026-07-03 (people-eval audit, rollup v8 / date-index v13):
///          `PersonListHeuristics.isLikelyPersonName` also rejects back-of-book index
///          artifacts (standalone page-number runs, embedded newlines, >80 chars) —
///          the frus1941-43 index was mis-parsed as a persons list; Format B
///          (colon-delimited) persons-list names collapse interior whitespace at parse
///          time, matching Format A, so hard-wrapped real names are never rejected by
///          the new newline rule
///   2.2 — Source Explorer Phase 3 step 1 (Session 2026-07-03): `SourcesParserDelegate`
///          front-matter keying rework — lot extraction delegates to the shared
///          `SourceNoteParser.firstLotReference(in:)` grammar (designator-agnostic
///          F/W/M lots, `Lot File(s)` infix, run-together boundaries) so both citation
///          sides key identically; children inherit record group / repository from
///          ancestor outline headings; `VolumeSourceEntry` gains `lotFileNorm` and
///          `decimalClass` normalized match keys; the series-name heuristic sits
///          behind a validity gate (junk tails store nil); `listofworks` bibliography
///          rows get the new `.bibliography` kind and carry no keys
///   2.3 — Source Explorer Phase 3 verification fixes (Session 2026-07-03):
///          `classLeafKey` keys the dominant real class-leaf shapes the step-1
///          after-final-colon rule missed — leaf-before-colon entries
///          (`POL 3 UAR: Arab unity`), semicolon class lists
///          (`611.80; 611.86; POL Near East 1: …`), and comma-described leaves
///          (`DEF 9 TUR, military personnel, Turkey`) — and delegates the shape gate
///          and canonical form (Unicode dashes → ASCII hyphen) to the shared
///          `SourceNoteParser.decimalClassKey(_:)`, matching the new
///          `document_sources.decimal_class` column. The 13-volume verification
///          sample keyed 0 class leaves before this fix
///   2.4 — 2026-09-23 (#1389): `VolumeStructureParserDelegate` takes a section's title from
///          its FIRST `<head>` only, so an attached statement's or a list's heading no longer
///          runs into it, and leaves out a footnote inside that head, as document titles do.
///          Index v56.
///   2.5 — 2026-09-23 (#1370): a persons-list role keeps its sentence whole — only a trailing
///          year clause comes off, never a day's own year — and its years are read by the words
///          before them, from the earliest to the latest year named as a post, a death ending a
///          post after "until" and left out without a cue (`extractRoleAndYears`,
///          `yearSpan(in:)`); `cleanTrailingText` keeps a paired bracket. Index v58.
///   2.6 — 2026-09-25 (#1469, #1466): `SourcesParserDelegate` skips a persons or abbreviations
///          list nested inside the Sources division, and carries a childless repository heading
///          printed as a heading to the items after it, through the rules it shares with the
///          authority generator (`CollectionKeying`). Index v60.
///   2.7 — #1503: `TEIParserDelegate` records the page each document begins on
///          (`FRUSDocumentAST.startPage`): the last `<pb>` before the document's first printed
///          text, including a break between documents, which no document holds. Index v61.
///   2.8 — #1503 review round 1: only a document or an editorial note carries its start page —
///          never a prose section promoted to a quasi-document — and a `<pb n="[31]">` is page 31
///          only when its `xml:id` names that page, `pg_31` or `pg_031`
///          (`PageNumber.parse(_:xmlId:)`). Still index v61.
///   2.9 — #1510, #1511 and the persons list: a compilation, chapter or subchapter holding promoted
///          sections and nothing of its own but a heading is no longer indexed, one with text of its
///          own keeps only the breaks within that text, and the breaks either leaves go to the
///          section that begins after them (`FRUSDocumentAST.carriedPages`, `finishParse`); a digit
///          break with a `pg-seq` id is another pagination (`PageNumber.otherPagination`); and a
///          persons-list year after "until" and another event ("until his resignation on") is an end
///          (`endEventCueRegex`). Index v63.
///   2.10 — 2026-10-01 (#1514's fold-in): `SourcesParserDelegate` inherits a repository from a
///          heading that names it in full and carries no keyword (`Princeton University Library`
///          → `Princeton University`, `CollectionKeying.bridgedRepository(ofHeading:)`), the
///          name the authority keys the rows under. Index v64. (Numbered after lane PAGE's 2.9.)
///   2.11 — 2026-10-01 (#1516's fold-in): a whitespace-only run between two inline elements is
///          kept as `.elementSpace` (`TEIParserDelegate.keepsElementSpace`), so the reader draws
///          the space between `<placeName>Washington,</placeName>` and `<date>February 28,
///          1861</date>`. The node is no text: nothing the index stores moves, so no index bump.
///   2.12 — FRUSCoreKit, part 1: moved to `FRUSCoreKit/TEI/`. Imports `FoundationXML` where it
///          exists (Linux) and SourceNoteKit where that is a module of its own, and discards
///          `XMLParser.parse()`'s result explicitly, which Linux does not mark discardable. Nothing
///          it parses changes, so no index version
///   2.13 — 2026-10-11 (#1536, index version 68): a section that holds documents and prints text
///          of its own is emitted as a row for that text (`TEIParserDelegate.sectionDecision`,
///          `ParseFrame.ownChildren`), where the text was passed up to the root and dropped. A
///          parse for one section decides that section as the whole volume's parse does, so
///          `parseDocument` returns the row the index holds, and reads a section the index leaves
///          out a second time to return it whole (`parseTarget`)
///   2.14 — 2026-10-20 (A18, index version 70): a division whose only text of its own is a footnote on
///          its heading has a row (`TEIParserDelegate.headingHoldsNote`); the prose kinds the index
///          left out are promoted (`promotableQuasiDocumentKinds`), an `editorial-note` section under
///          the `.editorialNote` wrapper and front matter where it is printed in `<front>`; a volume's
///          list of sources keys a file with no subject number and one continued after a slash
///          (`SourceNoteParser.frontMatterClassKey`, `frontMatterPrimarySubjectKey`); and the outline
///          records whether a section's first subsection opens before its first document
///          (`VolumeSection.leadsWithSubsections`)
///   2.15 — 2026-11-06 (index version 74): a back-of-book index of persons is not a list of
///          persons. A `<list type="index">` inside a persons section opens no person
///          (`PersonsParserDelegate`), and makes that section an `index` in the outline
///          (`VolumeStructureParserDelegate`), so it opens as printed text. `frus1941-43`'s
///          "Index of Persons" is the only one in the 553 catalogue volumes
///   2.16 — 2026-11-17 (#1909, index version 75): `parseVolumeFull(volumeData:named:)` parses a
///          volume's bytes, which the indexer has read once to hash them, through a stream over them,
///          so the delegates see the events a parse of the file gives (`parseVolumeFull(volumeURL:)`,
///          whose body both now share). Nothing it parses changes
///   2.17 — 2026-11-26 (F7, index version 76): `VolumeFullParseResult.divisionStartPages`, the page
///          each division with an `xml:id` begins on — a division the index gives no row (the
///          Contents, the Sources, the Persons, the Index), a section promoted to a row, and a
///          container — which the parse settled already (#1503) and dropped for all but a document
///          and an editorial note. And a term-list item that lists two spellings or more gives each
///          its own `GlossEntry` under its own id, with the definition printed after the last
///          (decision 189), where it gave one, under its last id with its first word
///   2.18 — 2026-11-29 (L72, #2075, index version 77): `VolumeFullParseResult.pageBreakHolders`, what
///          holds each page break the page index cannot name by its number: the innermost division
///          with an `xml:id` around a break no document holds, and the document around a plate's
///          break. A break whose `@n` is a misprint and the editors' bracketed reading is
///          `PageNumber.misnumbered`; nothing the reader draws changes
///   2.19 — 2026-12-05 (R10c, decision 513, no index version): `acknowledgements`, the corpus
///          schema's spelling, is promoted beside `acknowledgments`. `frus1917-72PubDip` prints it
///          since corpus `e971439bc` (HistoryAtState/frus#477), and its Acknowledgements had no row
///          after the correction; no other file of the corpus's 744 spells it so
///   2.20 — 2026-12-05 (L105, #2071, index version 78): a `<date>`'s `@ana` is kept on `.date`
///          (`FRUSASTNode` 1.5), so the index can store where the Office of the Historian marks a
///          dateline's date as an apparent typo; nothing the reader draws changes
///   2.21 — L112: a `<row>`'s `@role` is kept on `.tableRow` (`FRUSASTNode` 1.6), for Word's header rows. No index
///          version: nothing the index stores or the reader draws reads it
///   2.22 — 2026-12-22 (L171, index version 81): a Sources section's published part is read by the rule the generators
///          share (`CollectionKeying.PublishedSourcesPart`);
///          and a section given a page of its own is marked as one (`FRUSDocumentAST.isSection`)
///   2.23 — 2026-12-22 (L171, index version 81): front matter that is a historical text is marked as one
///          (`FRUSDocumentAST.isHistoricalFrontMatter`, `VolumeSection.historicalFrontMatterKinds`)
///   2.24 — 2026-12-22 (L171, index version 81, the owner's answer 797): a row of a volume's list of sources is joined as the
///          page prints it, by the rule the generators share (`CollectionKeying.printedRow`)
public actor FRUSDocumentParser {

    public init() {}

    /// Parses all `<div type="document">` elements in the volume XML file.
    ///
    /// - Parameter volumeURL: The local file URL of the downloaded volume XML.
    /// - Returns: All documents in order of appearance, each as a `FRUSDocumentAST`.
    /// - Throws: `FRUSParserError` if the file cannot be read or parsed.
    public func parse(volumeURL: URL) async throws -> [FRUSDocumentAST] {
        guard let xmlParser = XMLParser(contentsOf: volumeURL) else {
            throw FRUSParserError.fileUnreadable(volumeURL)
        }
        let delegate = TEIParserDelegate(targetDocumentId: nil)
        xmlParser.delegate = delegate
        let finished = xmlParser.parse()

        if let error = delegate.fatalError {
            throw FRUSParserError.xmlError(error)
        }
        try Self.checkItRead(finished, xmlParser, from: volumeURL)
        delegate.finishParse()

        #if DEBUG
        print("[TEIParser] Parsed \(delegate.documents.count) documents from \(volumeURL.lastPathComponent).")
        #endif

        return delegate.documents
    }

    /// Throws where `parser` read nothing and said nothing of it.
    ///
    /// The system makes a parser for a file that isn't there, or that the app may not read, all the same. It stops at once and
    /// tells its delegate nothing, nor does it for an empty file (measured on macOS 27.3, row L198). So a volume like that read
    /// as one with no documents, and a document of it as one that its volume doesn't hold. An empty file counts as damaged: it
    /// opens, and there's no volume in it.
    ///
    /// Asked after the delegate's own error, and never of a parse that the app stopped itself.
    ///
    /// - Parameters:
    ///   - finished: What `parse()` answered.
    ///   - parser: The parser.
    ///   - file: The volume's file, or `nil` for a parse of bytes already read.
    private static func checkItRead(_ finished: Bool, _ parser: XMLParser, from file: URL?) throws {
        guard !finished else { return }
        if let error = parser.parserError { throw FRUSParserError.xmlError(error) }
        guard let file else { throw FRUSParserError.xmlError(CocoaError(.fileReadCorruptFile)) }
        throw FRUSParserError.fileUnreadable(file)
    }

    /// Parses a single document by ID from the volume XML file.
    ///
    /// Parsing stops immediately after the target element's closing `</div>` tag,
    /// avoiding the cost of processing the remainder of potentially large volume files.
    ///
    /// Handles three cases:
    ///   - `<div type="document" xml:id="...">` — a normal numbered FRUS document.
    ///   - Structural sections (`<div type="preface">`, `<div type="introduction">`, etc.)
    ///     that contain prose directly (no document sub-divs). These are matched by
    ///     `xml:id` and captured as quasi-documents so front matter is accessible via
    ///     `DocumentView` without requiring FTS indexing.
    ///   - A section that holds documents or other sections (#1510, #1536). One the index gives
    ///     a row for its own text is returned as that row: its heading and its own text, and
    ///     none of what it holds. One the index leaves out is returned whole, without its
    ///     documents.
    ///
    /// - Parameters:
    ///   - documentId: The `xml:id` of the target `<div>`.
    ///   - volumeURL: The local file URL of the downloaded volume XML.
    /// - Returns: The parsed document, or `nil` if no element with that ID exists.
    /// - Throws: `FRUSParserError` if the file cannot be read or parsed.
    public func parseDocument(documentId: String, volumeURL: URL) async throws -> FRUSDocumentAST? {
        let delegate = try Self.parseTarget(documentId: documentId, volumeURL: volumeURL,
                                            trailingDocuments: 0)
        let result = delegate.documents.first { $0.documentId == documentId }
        #if DEBUG
        if result == nil {
            print("[TEIParser] Document '\(documentId)' not found in \(volumeURL.lastPathComponent).")
        }
        #endif
        return result
    }

    /// Parses the target document **and a surrounding window** in a single pass.
    ///
    /// SAX parsing must start from the beginning of the file, so by the time the
    /// target document is reached every preceding document has already been parsed —
    /// this method returns them instead of discarding them, plus `trailingDocuments`
    /// additional documents past the target, so callers can warm an AST cache and
    /// make adjacent-document navigation (Read-mode page-turns) instant.
    ///
    /// - Parameters:
    ///   - documentId: The `xml:id` of the target `<div>`.
    ///   - volumeURL: The local file URL of the downloaded volume XML.
    ///   - trailingDocuments: How many documents past the target to include. Default 1.
    /// - Returns: All documents parsed before the abort, in volume order. Empty if
    ///   no element with the target ID exists.
    /// - Throws: `FRUSParserError` if the file cannot be read or parsed.
    public func parseDocumentWindow(
        documentId: String,
        volumeURL: URL,
        trailingDocuments: Int = 1
    ) async throws -> [FRUSDocumentAST] {
        let delegate = try Self.parseTarget(documentId: documentId, volumeURL: volumeURL,
                                            trailingDocuments: trailingDocuments)
        guard delegate.foundTargetDocument else { return [] }
        return delegate.documents
    }

    /// Runs a parse for one document or section, to its close and `trailingDocuments` documents
    /// past it, and returns the delegate that ran it.
    ///
    /// A section the index gives a row is parsed as the whole volume's parse emits it, so the
    /// reader's page is the text the index stored (#1536). A section the index leaves out — a
    /// container that prints nothing but its heading — has no row to agree with, and still opens
    /// when a link asks for it: the file is read a second time with nothing inside the section
    /// decided, which gives the section with everything it holds but its documents, as every
    /// parse for one section did until index version 68.
    ///
    /// - Throws: `FRUSParserError` if the file cannot be read or parsed.
    private static func parseTarget(documentId: String, volumeURL: URL,
                                    trailingDocuments: Int) throws -> TEIParserDelegate {
        func run(decidingTargetSection: Bool) throws -> TEIParserDelegate {
            guard let xmlParser = XMLParser(contentsOf: volumeURL) else {
                throw FRUSParserError.fileUnreadable(volumeURL)
            }
            let delegate = TEIParserDelegate(
                targetDocumentId: documentId,
                trailingDocumentsAfterTarget: trailingDocuments,
                decidesTargetSection: decidingTargetSection
            )
            delegate.parserRef = xmlParser
            xmlParser.delegate = delegate
            let finished = autoreleasepool { xmlParser.parse() }
            // An aborted parse (the target was found) is not a real error. Reaching the end of
            // the file with fewer trailing documents than asked for is fine too: XMLParser
            // reports no error for a clean end.
            if !delegate.foundTargetDocument, !delegate.targetIsLeftOut {
                if let error = delegate.fatalError { throw FRUSParserError.xmlError(error) }
                try checkItRead(finished, xmlParser, from: volumeURL)
            }
            return delegate
        }
        let delegate = try run(decidingTargetSection: true)
        return delegate.targetIsLeftOut ? try run(decidingTargetSection: false) : delegate
    }

    /// Parses all person entries from `<div type="persons">` or `<listPerson>` in the volume.
    ///
    /// Each entry maps to the `xml:id` that `<persName ref="...">` elements reference.
    /// Returns an empty array if the volume contains no persons div.
    public func parsePersons(volumeURL: URL) async throws -> [PersonEntry] {
        guard let xmlParser = XMLParser(contentsOf: volumeURL) else {
            throw FRUSParserError.fileUnreadable(volumeURL)
        }
        let delegate = PersonsParserDelegate()
        xmlParser.delegate = delegate
        _ = xmlParser.parse()
        #if DEBUG
        print("[TEIParser] Parsed \(delegate.entries.count) person entries from \(volumeURL.lastPathComponent).")
        #endif
        return delegate.entries
    }

    /// Parses all term entries from `<div type="terms">` in the volume.
    ///
    /// Each entry maps to the `xml:id` that `<gloss ref="...">` elements reference.
    /// Returns an empty array if the volume contains no terms div.
    public func parseTerms(volumeURL: URL) async throws -> [GlossEntry] {
        guard let xmlParser = XMLParser(contentsOf: volumeURL) else {
            throw FRUSParserError.fileUnreadable(volumeURL)
        }
        let delegate = TermsParserDelegate()
        xmlParser.delegate = delegate
        _ = xmlParser.parse()
        #if DEBUG
        print("[TEIParser] Parsed \(delegate.entries.count) term entries from \(volumeURL.lastPathComponent).")
        #endif
        return delegate.entries
    }

    // MARK: - Combined Full Parse

    /// Parses documents, persons, and terms in a single XML pass over the volume file.
    ///
    /// Replaces three sequential `XMLParser(contentsOf:)` calls with one, using a
    /// composite `FullVolumeParserDelegate` that routes SAX events to the three
    /// existing sub-delegates simultaneously.
    ///
    /// The three sub-delegates are section-guarded (`inPersonsSection`,
    /// `inTermsSection`) so events outside their target `<div>` are no-ops.
    /// `TEIParserDelegate` treats `<div type="persons">` and `<div type="terms">`
    /// as transparent (not structural document divs), so no spurious `FRUSDocumentAST`
    /// entries are produced from front-matter content.
    ///
    /// - Parameter volumeURL: The local file URL of the downloaded volume XML.
    /// - Returns: A `VolumeFullParseResult` containing documents, persons, and terms.
    /// - Throws: `FRUSParserError` if the file cannot be read or the XML is malformed.
    public func parseVolumeFull(volumeURL: URL) async throws -> VolumeFullParseResult {
        guard let xmlParser = XMLParser(contentsOf: volumeURL) else {
            throw FRUSParserError.fileUnreadable(volumeURL)
        }
        return try parseVolumeFull(with: xmlParser, name: volumeURL.lastPathComponent, from: volumeURL)
    }

    /// Parses documents, persons, terms, sources and the outline from a volume's bytes, in one
    /// pass: what `parseVolumeFull(volumeURL:)` gives for a file holding the same bytes (#1909).
    ///
    /// The indexer reads a volume's file once, hashes the bytes for the record of the file it was
    /// indexed from (`IndexedVolumeFile`), and parses the same bytes here, so the record can never
    /// name a file other than the one parsed. They are read through a stream over `volumeData`, not
    /// handed to `XMLParser(data:)`: a stream gives the parser its input in the chunks a file is
    /// read in, and so the delegates the same events, where a whole buffer splits a text node's
    /// characters at other places. Measured on 2026-11-17: on 44 catalogue volumes, the largest
    /// among them, a parse of the file and a parse of a stream over its bytes gave the same events
    /// in the same order, and `XMLParser(data:)` did not, on `frus1958-60v03mSupp`.
    ///
    /// - Parameters:
    ///   - volumeData: The bytes of a volume's TEI XML file.
    ///   - name: The file's name, for the debug log.
    /// - Returns: A `VolumeFullParseResult` containing documents, persons, and terms.
    /// - Throws: `FRUSParserError` if the XML is malformed.
    public func parseVolumeFull(volumeData: Data, named name: String) async throws -> VolumeFullParseResult {
        try parseVolumeFull(with: XMLParser(stream: InputStream(data: volumeData)), name: name, from: nil)
    }

    /// The single pass both `parseVolumeFull` entry points run, over a parser already given its
    /// input; `name` names the file in the debug log, and `file` is `nil` for bytes already read.
    private func parseVolumeFull(with xmlParser: XMLParser, name: String, from file: URL?) throws -> VolumeFullParseResult {
        let composite = FullVolumeParserDelegate()
        xmlParser.delegate = composite
        // `autoreleasepool` ensures the XMLParser's internal Objective-C allocations
        // (NSXMLParser event buffers, NSString attribute dictionaries) are drained as
        // soon as parsing finishes rather than accumulating until the enclosing async
        // task's autorelease pool drains. This is particularly important on iOS where
        // large FRUS volumes (3–15 MB XML) can create tens of thousands of temporary
        // ObjC objects; without a pool, peak RSS can exceed the system's jetsam limit
        // mid-batch and cause the indexer to be killed.
        let finished = autoreleasepool { xmlParser.parse() }

        if let error = composite.teiDelegate.fatalError {
            throw FRUSParserError.xmlError(error)
        }
        try Self.checkItRead(finished, xmlParser, from: file)
        composite.teiDelegate.finishParse()

        #if DEBUG
        print("[TEIParser] parseVolumeFull: \(composite.teiDelegate.documents.count) docs, " +
              "\(composite.personsDelegate.entries.count) persons, " +
              "\(composite.termsDelegate.entries.count) terms, " +
              "\(composite.sourcesDelegate.entries.count) sources from \(name).")
        #endif

        return VolumeFullParseResult(
            documents:     composite.teiDelegate.documents,
            persons:       composite.personsDelegate.entries,
            terms:         composite.termsDelegate.entries,
            volumeSources: composite.sourcesDelegate.entries,
            structureSections: composite.structureDelegate.topLevelSections,
            divisionStartPages: composite.teiDelegate.divisionStartPages,
            pageBreakHolders: composite.teiDelegate.pageBreakHolders
        )
    }

    // MARK: - Volume Structure

    /// Parses the structural outline of a volume without extracting document content.
    ///
    /// Performs a lightweight pass over the TEI XML to build the `VolumeStructure` —
    /// the hierarchy of compilations, chapters, appendices, front matter, and back matter,
    /// together with the `xml:id` values of the `<div type="document">` elements in each
    /// section. Used by the Browser view's Volume and Compilation/Chapter levels.
    ///
    /// - Parameter volumeURL: Path to the downloaded volume XML file.
    /// - Returns: The `VolumeStructure` for the volume.
    /// - Throws: `FRUSParserError` if the file cannot be read or the XML is malformed.
    public func parseVolumeStructure(volumeURL: URL) async throws -> VolumeStructure {
        guard let xmlParser = XMLParser(contentsOf: volumeURL) else {
            throw FRUSParserError.fileUnreadable(volumeURL)
        }
        let delegate = VolumeStructureParserDelegate()
        xmlParser.delegate = delegate
        let finished = xmlParser.parse()
        if let err = delegate.fatalError { throw FRUSParserError.xmlError(err) }
        try Self.checkItRead(finished, xmlParser, from: volumeURL)
        let volumeId = volumeURL.deletingPathExtension().lastPathComponent
        #if DEBUG
        print("[TEIParser] Parsed volume structure for \(volumeId): \(delegate.topLevelSections.count) sections.")
        #endif
        return VolumeStructure(volumeId: volumeId, sections: delegate.topLevelSections)
    }
}

// MARK: - Volume Structure Parser Delegate

/// Stack-based `XMLParserDelegate` that extracts only the structural hierarchy of a
/// FRUS TEI volume: compilations, chapters, appendices, front/back matter, and the
/// `xml:id` values of the `<div type="document">` elements in each section.
///
/// Documents, their content, editorial notes, and teiHeader are intentionally skipped.
private final class VolumeStructureParserDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {

    // MARK: Output

    var topLevelSections: [VolumeSection] = []
    var fatalError: Error? = nil

    // MARK: Private State

    /// Stack frames for currently open structural sections.
    private struct Frame {
        var sectionId: String
        var divType: String
        /// `true` for unrecognised wrapper divs: the frame exists only to keep
        /// open/close events balanced; on pop, its documents and subsections bubble
        /// up to the parent instead of emitting a `VolumeSection`.
        var isTransparent: Bool = false
        var headParts: [String] = []
        /// Whether this section's own title has been captured (#1389). A section's title is its
        /// first `<head>` and nothing else: `<frus:attachment>` and `<list>` push no frame, so
        /// their headings used to be captured into the enclosing section's title too — the
        /// frus1946v06 preface read "PrefacePrinciples for the Compilation and Editing of
        /// “Foreign Relations”", and 176 sections in 88 volumes carried a second heading.
        var titleCaptured: Bool = false
        var documentIds: [String] = []
        var subsections: [VolumeSection] = []
        /// Whether the first subsection was recorded before any direct document (index version
        /// 70): `VolumeSection.leadsWithSubsections`. Set when a subsection is appended to a frame
        /// that holds nothing yet.
        var leadsWithSubsections: Bool = false

        /// Records `sections` as subsections, noting whether they lead the frame's contents.
        mutating func appendSubsections(_ sections: [VolumeSection]) {
            guard !sections.isEmpty else { return }
            if documentIds.isEmpty, subsections.isEmpty { leadsWithSubsections = true }
            subsections.append(contentsOf: sections)
        }
    }

    private var stack: [Frame] = []

    /// Tracks how deep we are inside a `<div type="document">` or `<teiHeader>` so
    /// that nested `<div>` elements inside documents are ignored.
    private var skipDepth: Int = 0

    /// Whether we are capturing text for the innermost section's `<head>`.
    private var capturingHead: Bool = false
    private var headNestDepth: Int = 0
    /// Element depth inside a footnote within the head being captured; its text is not title
    /// (#1389). A chapter's head carries its editorial footnote inline, and capturing it read
    /// "The Greene Mission to the Baltic ProvincesAdditional information regarding…" — 3,918
    /// section titles in 297 volumes, 3,624 of them run together. The rule is the document
    /// parser's: a `<note>` is text only when it is `rend="inline"` and not `type="source"`.
    private var headNoteDepth: Int = 0
    private var autoIdCounter: Int = 0

    // Div types that form structural sections above the document level when they
    // appear as literal `type` values. The real corpus encodes front/back matter as
    // `type="section"` + `subtype` (resolved by `structuralKind`); these literal
    // values cover body structure plus the legacy fixture vocabulary.
    private static let structuralTypes: Set<String> = [
        "compilation", "chapter", "subchapter", "appendix",
        "preface", "intro", "introduction", "errata", "index", "foreword",
        "prefatoryNote", "sources", "persons", "terms",
    ]

    /// Resolves a `<div>`'s effective structural kind from its attributes, or `nil`
    /// when the div is not structural (an unknown wrapper — tracked as a transparent
    /// frame so its children bubble up to the correct parent).
    ///
    /// ## Real corpus encoding (verified against HistoryAtState/frus, 2026-06-10)
    /// Front/back matter is `<div type="section" subtype="…" xml:id="…">`:
    /// `subtype` ∈ {preface, sources, table-of-contents, press-release,
    /// volume-summary, about-frus-series, errata, index, historical-document}.
    /// The Persons and Terms glossaries are `subtype="index"` distinguished by
    /// `xml:id` (`"persons"` / `"terms"` / `"abbreviations"`), matching the pattern
    /// `PersonsParserDelegate` and `TermsParserDelegate` already key on. The 1861-era
    /// volume uses a bare `type="toc"`, normalised to `"table-of-contents"`.
    static func structuralKind(type: String, subtype: String, xmlId: String) -> String? {
        if type == "section" {
            if subtype == "index" {
                switch xmlId.lowercased() {
                case "persons", "persname", "listofpersons":
                    return "persons"
                case "terms", "abbreviations", "listofabbreviations":
                    return "terms"
                default:
                    return "index"
                }
            }
            if !subtype.isEmpty { return subtype }
            if !xmlId.isEmpty { return xmlId.lowercased() }
            return "section"
        }
        if type == "toc" { return "table-of-contents" }
        return structuralTypes.contains(type) ? type : nil
    }

    // MARK: - XMLParserDelegate

    func parser(_ parser: XMLParser,
                didStartElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?,
                attributes attrs: [String: String] = [:]) {

        // Inside a document or header — count depth and ignore structure.
        if skipDepth > 0 {
            skipDepth += 1
            return
        }

        // A footnote inside the head being captured: its text is not part of the title (#1389).
        if headNoteDepth > 0 {
            headNoteDepth += 1
        } else if capturingHead, elementName == "note",
                  attrs["type"] == "source" || attrs["rend"] != "inline" {
            headNoteDepth = 1
        }

        switch elementName {
        case "teiHeader":
            skipDepth = 1

        case "front":
            autoIdCounter += 1
            stack.append(Frame(sectionId: "front-\(autoIdCounter)", divType: "front"))

        case "back":
            autoIdCounter += 1
            stack.append(Frame(sectionId: "back-\(autoIdCounter)", divType: "back"))

        case "div":
            let divType = attrs["type"] ?? ""
            let subtype = attrs["subtype"] ?? ""
            let xmlId   = attrs["xml:id"] ?? attrs["id"] ?? ""

            if divType == "document" || divType == "editorialNote" {
                // Start skipping — we don't descend into document content.
                skipDepth = 1
                // Record the document id in the current structural frame, if any.
                if (divType == "document" || divType == "editorialNote"), !xmlId.isEmpty, var top = stack.last {
                    top.documentIds.append(xmlId)
                    stack[stack.count - 1] = top
                }
            } else if let kind = Self.structuralKind(type: divType, subtype: subtype, xmlId: xmlId) {
                autoIdCounter += 1
                let id = xmlId.isEmpty ? "\(kind)-\(autoIdCounter)" : xmlId
                stack.append(Frame(sectionId: id, divType: kind))
            } else {
                // Unrecognised div type — push a transparent frame so this div's
                // closing tag pops *itself* rather than a real structural frame.
                // (Previously, every unmatched </div> popped the current frame,
                // which detached the <front> wrapper from its sections in every
                // real volume.)
                autoIdCounter += 1
                stack.append(Frame(sectionId: "transparent-\(autoIdCounter)",
                                   divType: divType,
                                   isTransparent: true))
            }

        case "head":
            // Capture head text only when inside a structural section frame, and only the
            // innermost section's FIRST head (#1389): a later `<head>` belongs to an attachment or
            // a list inside the section — a statement the editors attached to a preface, a
            // meeting's "Present" list — and is not part of the section's title.
            if !capturingHead, let top = stack.last, !top.titleCaptured {
                capturingHead = true
                headNestDepth = 1
                stack[stack.count - 1].titleCaptured = true
            } else if capturingHead {
                headNestDepth += 1
            }

        case "list":
            if capturingHead { headNestDepth += 1 }
            // Index version 74: a persons section whose list is an index is an index. The TEI gives
            // `frus1941-43`'s "Index of Persons" a List of Persons' attributes (`xml:id="persons"`,
            // `subtype="index"`); only its `<list type="index">` says what it is. As an `index` it
            // opens as the printed text it is, page references and all, where as `persons` it
            // routed to the persons view (`isPersonsList`), which the parser now gives no entries.
            if attrs["type"] == "index",
               let section = stack.lastIndex(where: { !$0.isTransparent }),
               stack[section].divType == "persons" {
                stack[section].divType = "index"
            }

        default:
            if capturingHead { headNestDepth += 1 }
        }
    }

    func parser(_ parser: XMLParser,
                didEndElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?) {

        if skipDepth > 0 {
            skipDepth -= 1
            return
        }

        if headNoteDepth > 0 { headNoteDepth -= 1 }

        switch elementName {
        case "head":
            if capturingHead {
                headNestDepth -= 1
                if headNestDepth == 0 { capturingHead = false }
            }

        case "front", "back":
            popFrame()

        case "div":
            if !stack.isEmpty {
                popFrame()
            }

        default:
            if capturingHead, headNestDepth > 0 { headNestDepth -= 1 }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard capturingHead, headNoteDepth == 0, !stack.isEmpty else { return }
        stack[stack.count - 1].headParts.append(string)
    }

    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        fatalError = parseError
    }

    // MARK: - Helpers

    /// Collapses interior whitespace runs to single spaces and trims the ends. TEI `<head>`
    /// elements are hard-wrapped in the source XML, and `foundCharacters` delivers the text
    /// in fragments around nested markup, so a joined title otherwise carries embedded
    /// newlines and ragged indentation into the stored section title.
    private static func collapseWhitespace(_ s: String) -> String {
        s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private func popFrame() {
        guard let frame = stack.popLast() else { return }

        if frame.isTransparent {
            // Bubble the unrecognised wrapper's children up to its parent so
            // structure nested inside unknown div types is never lost. Documents
            // attach to the parent (matching the pre-frame behaviour, where they
            // were recorded against the enclosing structural section directly).
            if stack.isEmpty {
                topLevelSections.append(contentsOf: frame.subsections)
                if !frame.documentIds.isEmpty {
                    // Top-level documents inside an unknown wrapper still need a
                    // navigable home; emit the wrapper as a generic section.
                    let rawTitle = Self.collapseWhitespace(frame.headParts.joined())
                    topLevelSections.append(VolumeSection(
                        sectionId: frame.sectionId,
                        divType: "section",
                        title: rawTitle.isEmpty ? humanTitle(for: "section") : rawTitle,
                        documentIds: frame.documentIds,
                        subsections: []
                    ))
                }
            } else {
                // The wrapper's order is kept where it can be: its subsections lead the parent's
                // contents when they led the wrapper's, or the wrapper held no document.
                if frame.documentIds.isEmpty || frame.leadsWithSubsections {
                    stack[stack.count - 1].appendSubsections(frame.subsections)
                    stack[stack.count - 1].documentIds.append(contentsOf: frame.documentIds)
                } else {
                    stack[stack.count - 1].documentIds.append(contentsOf: frame.documentIds)
                    stack[stack.count - 1].appendSubsections(frame.subsections)
                }
            }
            return
        }

        let rawTitle = Self.collapseWhitespace(frame.headParts.joined())
        let title = rawTitle.isEmpty ? humanTitle(for: frame.divType) : rawTitle
        // A section with no direct document has nothing for its subsections to lead (index version
        // 70): the flag is for the 18 that hold both, the other way round from the outline's order.
        let section = VolumeSection(
            sectionId: frame.sectionId,
            divType: frame.divType,
            title: title,
            documentIds: frame.documentIds,
            subsections: frame.subsections,
            leadsWithSubsections: frame.leadsWithSubsections && !frame.documentIds.isEmpty
        )
        if stack.isEmpty {
            topLevelSections.append(section)
        } else {
            stack[stack.count - 1].appendSubsections([section])
        }
    }

    private func humanTitle(for divType: String) -> String {
        switch divType {
        case "front":          return "Front Matter"
        case "back":           return "Back Matter"
        case "compilation":    return "Compilation"
        case "chapter":        return "Chapter"
        case "appendix":       return "Appendix"
        case "preface":        return "Preface"
        case "intro", "introduction": return "Introduction"
        case "errata":         return "Errata"
        case "prefatoryNote":  return "Prefatory Note"
        case "sources":        return "Sources"
        case "persons":        return "Persons"
        case "terms":          return "Terms and Abbreviations"
        case "table-of-contents": return "Contents"
        case "press-release":  return "Press Release"
        case "volume-summary": return "Summary"
        case "about-frus-series": return "About the Series"
        case "historical-document": return "Document"
        case "index":          return "Index"
        case "section":        return "Section"
        default:               return divType.capitalized
        }
    }
}

// MARK: - Combined Parse Result

/// Return value of `FRUSDocumentParser.parseVolumeFull`.
///
/// Bundles the three artefacts produced by a single XML pass so callers
/// (`IndexingPipeline.parseAndExtract`) can replace three separate awaits
/// with one and eliminate two redundant disk reads.
public struct VolumeFullParseResult: Sendable {
    /// All `<div type="document">` and `<div type="editorialNote">` entries.
    public let documents:      [FRUSDocumentAST]
    /// Person entries from `<div type="persons">` or `<listPerson>`.
    public let persons:        [PersonEntry]
    /// Term/abbreviation entries from `<div type="terms">`.
    public let terms:          [GlossEntry]
    /// Archival source entries from the volume front-matter sources list.
    public let volumeSources:  [VolumeSourceEntry]
    /// Top-level structural sections (compilations, chapters, front/back matter)
    /// for the Browser hierarchy. Persisted to `volume_structures` at index time
    /// so browsing an indexed volume never re-parses its XML.
    public let structureSections: [VolumeSection]
    /// The page each division with an `xml:id` begins on, other than a document and an editorial
    /// note, which carry theirs (`FRUSDocumentAST.startPage`): in the order the divisions open
    /// (F7, index version 76). Stored as `division_start_pages`, so a volume's Contents line for
    /// its Preface (`#pg_III`) or its Index (`#pg_315`) can name what begins there.
    public var divisionStartPages: [DivisionStartPage] = []
    /// The page breaks the page index cannot name by their number, each with what holds it, in the
    /// order the volume prints them (#2075, index version 77): every break inside a division with an
    /// `xml:id` and outside every document and editorial note whose page prints something, and a
    /// break inside one of those whose `@n` names no page (a plate's). Stored as `page_break_holders`, so a link to
    /// the Index's second page (`#pg_1875`) or to a chart (`#pg-seq-299-chart-1`) can open what holds it.
    public var pageBreakHolders: [PageBreakHolder] = []
}

/// The page a division begins on, from the parse (F7, index version 76): the last `<pb>` before
/// its first printed text, a break between divisions included, which no division holds.
public struct DivisionStartPage: Sendable, Equatable {
    /// The division's `xml:id`.
    public let divisionId: String
    /// The page it begins on.
    public let page: PageNumber
}

/// A page break the page index cannot name by its number, and what holds it (#2075, index version
/// 77): the innermost division with an `xml:id` around a break that no document or editorial note
/// holds (an Index's second page, a list of sources past its first), or the document or editorial
/// note around a break whose `@n` names no page (a plate, `[Chart 1]`).
public struct PageBreakHolder: Sendable, Equatable {
    /// The break's `xml:id`, or `""` for one with none.
    public let pageId: String
    /// The `xml:id` of the division, document or editorial note that holds it.
    public let holderId: String
    /// The page, as ``PageNumber/parse(_:xmlId:)`` reads the break's `@n`.
    public let page: PageNumber
}

/// Whether a `VolumeSourceEntry` is a narrative "Note on Sources" paragraph, a node in
/// the archival-collection outline, or a published-works bibliography entry.
public enum VolumeSourceKind: String, Sendable {
    /// A narrative paragraph from the section's prose introduction.
    case prose
    /// An archival-collection outline node (a repository, record group, series, or lot file).
    case item
    /// A *published* work (book, memoir, periodical), not an archival collection.
    /// Detected from the encodings the corpus actually uses — a `Published Sources`
    /// heading inside an ordinary sources div, in any of the wordings and places
    /// `CollectionKeying.PublishedSourcesPart` knows (193 volumes; the audit's §2.3
    /// masquerading bucket), a whole published-sources
    /// section head (frus1969-76v34/v36's p-encoded book lists), or a
    /// `<div type="listofworks">` section (the canonical TEI name; unused by the
    /// current 694-volume mirror but kept as the contract). Stored for completeness
    /// but excluded from the collection outline and from every archival-match
    /// affordance; bibliography rows carry no extracted keys (a book citation's
    /// numbers are never archival keys).
    case bibliography
}

/// One row of a FRUS volume's front-matter Sources section.
///
/// The section has two parts: narrative `.prose` paragraphs (the "Note on Sources"
/// introduction) followed by a nested `.item` outline of the archival collections the
/// volume drew on. Rows are produced flat in document (pre-order) order; `depth`
/// (0 = a top-level collection) and `isHeading` (the item wrapped a `<hi rend="strong">` —
/// i.e. a major named collection) let the browser rebuild and render the outline.
///
/// Produced by `SourcesParserDelegate` when it encounters a `<div type="sources">`,
/// `<div type="listofworks">`, or `<listBibl>` section.
public struct VolumeSourceEntry: Sendable {
    public let kind: VolumeSourceKind
    public let depth: Int
    public let isHeading: Bool
    /// The holding repository (keyword form, e.g. "National Archives", "Johnson Library").
    ///
    /// **Inherited from ancestor headings** when the entry's own text names none: in the
    /// front-matter outline, repository and record group live on parent headings while the
    /// children name only their series. Inherited and own values are deliberately
    /// indistinguishable — these columns are archival *match keys*, and a child of a
    /// "Record Group 59" heading identifies exactly the same records as a row that states
    /// RG 59 itself; display always renders `rawText`, so no UI distinction exists either.
    public let repository: String?
    /// The record group number (e.g. "59"). Inherited from ancestor headings when the
    /// entry's own text names none — see `repository` for why no own-vs-inherited flag exists.
    public let recordGroup: String?
    /// The raw lot-file number (formatting preserved, e.g. "64 D 199", "71–D 440"),
    /// recognized by the corpus-wide lot grammar shared with the document side
    /// (`SourceNoteParser.firstLotReference(in:)`).
    public let lotFile: String?
    /// Canonical compact form of `lotFile` (`SourceNoteParser.lotFileNorm`, e.g. "64D199").
    /// The same normal form is written to `document_sources.lot_file_norm`, so the
    /// archival-neighbor matcher is a single indexed equality.
    public let lotFileNorm: String?
    /// The series name within the record group, when a confident capture exists (junk
    /// heuristic tails — prose fragments, bare year ranges — store `nil` instead).
    public let seriesName: String?
    /// The decimal / subject-numeric class key for a class-leaf entry ("POL 27 ARAB-ISR",
    /// "DEF 6 MLF", "711.11"), in the shared canonical form of
    /// `SourceNoteParser.decimalClassKey(_:)`: whitespace collapsed, Unicode dashes
    /// mapped to the ASCII hyphen. The same form is written to
    /// `document_sources.decimal_class` from citing documents' source notes, so the
    /// archival-neighbor matcher is a plain indexed equality/prefix comparison. (The
    /// dash mapping bridges TEI front matter's en-dash against the hyphen the same
    /// files carry in document notes.)
    public let decimalClass: String?
    /// The raw CIA Job number (formatting and dash variant preserved, e.g. "79–R01012A"),
    /// recognized by the corpus-wide Job grammar shared with the document side
    /// (`SourceNoteParser.firstJobNumber(in:)`) — #733.
    ///
    /// A **separate field from `lotFile`**, though the document side stores its job numbers in
    /// `document_sources.lot_file`. That convention predates the normalized lot key and is now
    /// load-bearing in the wrong direction: `lotFile` is fed to the bundled lot resolver and
    /// matched against `central-files-index.json`'s lot table, so a Job number placed there is
    /// looked up as a lot number and can only miss or, worse, hit.
    public let jobNumber: String?
    /// Canonical compact form of `jobNumber` (`SourceNoteParser.jobNumberNorm`, e.g.
    /// "79R01012A"). The corpus spells one job four ways — `79R01012A`, `79-R01012A`,
    /// `79–R01012A`, `79R–01012A` — so the raw form cannot be a join key.
    public let jobNumberNorm: String?
    /// The entry's own text as the page prints it (`CollectionKeying.printedRow`), excluding any nested child items.
    public let rawText: String
    /// The editors' description of this collection, where the encoding separates the two.
    ///
    /// The early-1950s volumes write a collection as a `<p rend="flushleft">` name followed
    /// by an ordinary paragraph describing it (#668). Both are content of the *same* entry,
    /// but the parser emits rows flat and the browser groups them by `kind`, so leaving the
    /// description as its own `.prose` row filed it under "About These Sources" — divorced
    /// from the collection it describes, which is how the volume read after #725.
    ///
    /// It is a separate field rather than an extension of `rawText` because `rawText` is
    /// what the key extraction reads: folding a paragraph of narrative into the collection
    /// name would bury the name and hand the lot/record-group grammars a page of prose.
    /// `nil` wherever the encoding keeps name and description together already.
    public let note: String?

    public init(kind: VolumeSourceKind, depth: Int = 0, isHeading: Bool = false,
                repository: String? = nil, recordGroup: String? = nil, lotFile: String? = nil,
                lotFileNorm: String? = nil, seriesName: String? = nil,
                decimalClass: String? = nil, jobNumber: String? = nil,
                jobNumberNorm: String? = nil, rawText: String, note: String? = nil) {
        self.kind = kind
        self.depth = depth
        self.isHeading = isHeading
        self.repository = repository
        self.recordGroup = recordGroup
        self.lotFile = lotFile
        self.lotFileNorm = lotFileNorm
        self.seriesName = seriesName
        self.decimalClass = decimalClass
        self.jobNumber = jobNumber
        self.jobNumberNorm = jobNumberNorm
        self.rawText = rawText
        self.note = note
    }

    /// A copy of this entry carrying `note` — used when the promotion pass discovers the
    /// description paragraph that belongs to a collection it has just recognised.
    func withNote(_ note: String?) -> VolumeSourceEntry {
        // Every key field must be carried across. This copy is taken *after* extraction, so a
        // field omitted here is silently dropped from exactly the rows the promotion pass
        // touches — the #668 paragraph-encoded collections, which are 45 of the 664 Job rows.
        VolumeSourceEntry(kind: kind, depth: depth, isHeading: isHeading,
                          repository: repository, recordGroup: recordGroup, lotFile: lotFile,
                          lotFileNorm: lotFileNorm, seriesName: seriesName,
                          decimalClass: decimalClass, jobNumber: jobNumber,
                          jobNumberNorm: jobNumberNorm, rawText: rawText, note: note)
    }
}

// MARK: - Parser Error

/// Errors thrown by `FRUSDocumentParser`.
///
/// Until row L198 (issue 2403) a reader who opened a document was told "Cannot read TEI XML file: frus1961-63v14.xml", or
/// "XML parsing error:" and the system's sentence with its number. They say what to do now (the owner's answer 977).
public enum FRUSParserError: Error, ReadableError {
    /// The volume's file isn't there, or can't be read.
    case fileUnreadable(URL)
    /// The volume's file is not whole, or not XML: what the parser said of it, for a log's code alone.
    case xmlError(Error)

    public var errorDescription: String? {
        switch self {
        case .fileUnreadable:
            return String(localized: "volume.file.unreadable",
                          defaultValue: "The app couldn’t open this volume’s file. Try again. If that fails too, remove the volume in Settings → Volumes & Storage, then download it or add it again.")
        case .xmlError:
            return String(localized: "volume.file.damaged",
                          defaultValue: "This volume’s file is damaged. Remove the volume in Settings → Volumes & Storage, then download it or add it again.")
        }
    }

    public var errorBeneath: (any Error)? {
        if case .xmlError(let underlying) = self { return underlying }
        return nil
    }
}

// MARK: - Internal Delegate

/// SAX-style XMLParser delegate that builds `FRUSDocumentAST` instances using an explicit stack.
private final class TEIParserDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {

    // MARK: Output

    var documents: [FRUSDocumentAST] = []
    /// The page each division with an `xml:id` begins on, but a document and an editorial note,
    /// in the order the divisions open (F7, index version 76): recorded as each closes, when its
    /// start page is settled, and sorted by ``ParseFrame/openIndex`` in ``finishParse()``.
    private(set) var divisionStartPages: [DivisionStartPage] = []
    /// Each entry of `divisionStartPages` with the order its division opened in.
    private var divisionStartPagesByOpen: [(openIndex: Int, start: DivisionStartPage)] = []
    /// The page breaks the page index cannot name by their number, with what holds each, in the
    /// order the volume prints them (#2075, index version 77): ``recordPageBreakHolder(page:pageId:)``.
    private(set) var pageBreakHolders: [PageBreakHolder] = []
    /// The index in `pageBreakHolders` of the break a division holds whose page has printed nothing
    /// yet, or `nil` (#2075): a break the next break follows before any text, figure or table is a
    /// blank page, and is dropped, so a link to it opens no division as though the page printed it.
    private var holderAwaitingPrint: Int?
    var fatalError: Error?
    var foundTargetDocument = false
    /// Set when a parse for one section reached that section's close and found it one the index
    /// leaves out (#1536): the caller parses again without deciding it (`decidesTargetSection`).
    private(set) var targetIsLeftOut = false

    // MARK: Configuration

    private let targetDocumentId: String?

    /// Whether a parse for one section decides that section, and the divisions inside it, as the
    /// index does (``sectionTargetDepth``). `false` for the second reading of a section the index
    /// leaves out, which captures it whole.
    private let decidesTargetSection: Bool

    /// Number of additional documents to parse *after* the target before aborting.
    ///
    /// `0` (default) preserves the original `parseDocument` behaviour: abort the
    /// moment the target's closing `</div>` is seen. `parseDocumentWindow` passes
    /// `1` so the next document is captured too, pre-warming the AST cache for the
    /// Read-mode forward page-turn.
    let trailingDocumentsAfterTarget: Int

    /// Trailing documents still to parse once the target has completed.
    private var trailingRemaining: Int = 0

    weak var parserRef: XMLParser?

    // MARK: Stack

    /// One frame per open XML element.
    private var stack: [ParseFrame] = []

    /// Depth of the current `<div type="document">` on the stack, or -1 if not inside one.
    private var documentDivDepth: Int = -1

    /// The last `<pb>` the parse has met, anywhere in the file (#1503) — between documents
    /// included, where no document's frame holds it.
    private var lastPageBreak: PageNumber?

    /// Stack indices of the open `<div>` frames no printed text has reached yet (#1503). Each takes
    /// every `<pb>` met before its first text as its `startPage`, and leaves this list at the first
    /// non-whitespace character data, or when it closes.
    private var divsAwaitingText: [Int] = []

    /// How many `<div>`s the parse has opened so far (#1510): a div's `ParseFrame.openIndex`, and
    /// the position a `<pb>` is recorded at (`ParseFrame.directBreakOpenCounts`).
    private var divsOpened = 0

    /// For each entry of `documents`, the `openIndex` of the div it came from, and whether it is a
    /// promoted section rather than a document or an editorial note (#1510).
    private var emitted: [(openIndex: Int, isSection: Bool)] = []

    /// Page breaks a container the index leaves out, or narrows, gives to the section that begins
    /// after them (#1510): each with the number of divs opened before it. Resolved by
    /// ``finishParse()``, once every section that could begin after them has been emitted.
    private var carriedBreaks: [(divsOpenedBefore: Int, page: PageNumber)] = []

    /// In a parse for one section (`targetDocumentId`), the stack index of that section's frame
    /// once it has opened, when it is a division the index decides (``decidedKind(of:)``);
    /// `nil` otherwise, and always in a parse of the whole volume (#1536).
    ///
    /// Until index version 68 a parse for one section decided nothing: every division inside the
    /// target passed its content up, so the page the reader opened for a section that holds other
    /// sections was that section and everything in them, while the index held its own text alone
    /// (the 33 containers #1510 indexes for their own text, 32 of them in `frus1919Parisv13`).
    /// From the target's opening tag the parse now makes each decision the whole volume's parse
    /// makes, so the two give a section with a row the same nodes. A section the index leaves
    /// out has no row to agree with, and is read again whole (``targetIsLeftOut``).
    private var sectionTargetDepth: Int?

    /// The lists the index keeps in tables of its own or leaves out, which are never given a row
    /// as a section: `promotableQuasiDocumentKinds` says why of each.
    private static let listKinds: Set<String> = ["persons", "sources", "table-of-contents", "index"]

    /// The kind of a `<div>` the index decides, or `nil` for one it does not: a div with no
    /// `xml:id` to open it by, one of no structural kind — a document and a legacy editorial-note
    /// div among them, which have rules of their own — and a list (``listKinds``). A div the
    /// index does not decide is transparent: what it holds passes to the division around it.
    private static func decidedKind(of attributes: [String: String]) -> String? {
        let id = attributes["xml:id"] ?? attributes["id"] ?? ""
        guard !id.isEmpty,
              let kind = VolumeStructureParserDelegate.structuralKind(
                  type: attributes["type"] ?? "", subtype: attributes["subtype"] ?? "", xmlId: id),
              !listKinds.contains(kind)
        else { return nil }
        return kind
    }

    /// The section kinds whose containers the index leaves out when they hold only a heading, and
    /// narrows when they hold text of their own (#1510, owner decision D1): compilation, chapter and
    /// subchapter. A heading-only appendix or historical-document container — seven in the corpus,
    /// such as `frus1917-72PubDip`'s Appendix A, which alone answers its pp. 95–105 — keeps v62's
    /// treatment.
    private static let containerKindsLeftOut: Set<String> = ["compilation", "chapter", "subchapter"]

    /// Section kinds eligible for quasi-document promotion into the FTS5 index.
    ///
    /// The body-structure types (compilation, chapter, …) are included because a
    /// prose-only chapter or appendix is still worth indexing; the section kinds
    /// cover the real corpus front/back matter. Excluded by design:
    /// `"persons"`/`"sources"` (structured data with dedicated views and tables),
    /// `"table-of-contents"`/`"index"` (navigation aids — page numbers and chapter
    /// titles would pollute search results), and `"section"` (unidentifiable).
    ///
    /// **Index version 70 (A18, the owner's decision of 2026-10-20): every prose kind the corpus
    /// prints that the index left out, and none of its lists.** A `type="section"` div with no
    /// subtype takes its `xml:id` as its kind, so some of these name one volume's division.
    /// Measured over the 553 catalogue volumes at corpus `6170e4b32`, each kind's divisions
    /// reached no row: the 45 Notes on U.S. Covert Actions (`note-on-covert-actions`, 866,558
    /// characters), the Presidents' annual messages and proclamations of the 1860s–1890s
    /// (`message`, 9 divisions, and `message1`, 3: 769,068), twelve `editorial-note` sections
    /// (`frus1945-50Intel`'s eight chapter introductions and four notes on the Paris
    /// conference's minutes: 176,510), the Secretary of State's report of 1896 (`report`,
    /// 79,369), the recommendations of 1876 (`recommendations`, 72,998), four statements of
    /// editorial policy (`editorial-policies`, 33,434), two Acknowledgements (`acknowledgments`;
    /// `frus1917-72PubDip`'s is `acknowledgements`, the schema's spelling, since its correction
    /// at corpus `e971439bc`, and is promoted under it too: R10c, decision 513), two abstracts of
    /// the Treaty of Washington papers (`abstract`), a translated memorandum and a report's
    /// title block in `frus1902app2` (`united-states`). Still out, as lists or title lines: a
    /// microfiche supplement's list of documents (`lod`, `documents`), the lists of a subseries'
    /// volumes (`additional-volumes`, 39 divisions, 838 references to other volumes), the lists
    /// of correspondents, a table of citations, a back-of-book index (`indx1`), the title pages
    /// (`title-page1`, `foreign-relations`) and the three map sections (`map-or-chart`).
    private static let promotableQuasiDocumentKinds: Set<String> = [
        "compilation", "chapter", "subchapter", "appendix",
        "preface", "intro", "introduction", "errata", "foreword",
        "prefatoryNote", "terms",
        "press-release", "volume-summary", "about-frus-series",
        "historical-document",
        "note-on-covert-actions", "message", "message1", "editorial-note",
        "editorial-policies", "acknowledgments", "acknowledgements", "report", "recommendations",
        "abstract", "united-states", "translation-of-the-memorandum",
    ]

    // MARK: Init

    init(targetDocumentId: String?, trailingDocumentsAfterTarget: Int = 0,
         decidesTargetSection: Bool = true) {
        self.targetDocumentId = targetDocumentId
        self.trailingDocumentsAfterTarget = trailingDocumentsAfterTarget
        self.decidesTargetSection = decidesTargetSection
    }

    // MARK: - XMLParserDelegate

    func parser(_ parser: XMLParser,
                didStartElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        // Flush any text that accumulated in the current top frame before pushing the new element.
        flushText(before: elementName)
        // #1503: the page each div begins on is the last break before its first printed text. A
        // div opens on the page in effect, and a break met before any text reaches it moves it on.
        if elementName == "pb" {
            let page = PageNumber.parse(attributeDict["n"] ?? "", xmlId: attributeDict["xml:id"])
            lastPageBreak = page
            for index in divsAwaitingText { stack[index].startPage = page }
            recordPageBreakHolder(page: page, pageId: attributeDict["xml:id"] ?? "")
        } else if holderAwaitingPrint != nil, ["figure", "graphic", "table"].contains(elementName) {
            holderAwaitingPrint = nil
        }
        var frame = ParseFrame(elementName: elementName, attributes: attributeDict)
        if elementName == "div" {
            frame.startPage = lastPageBreak
            divsAwaitingText.append(stack.count)
            // #1510: the order divs open in, which is the order sections BEGIN in — unlike the
            // order they are emitted in, where a section follows everything it holds.
            frame.openIndex = divsOpened
            divsOpened += 1
            // #1536: a parse for one section follows the index's rules from here to its close.
            if decidesTargetSection, sectionTargetDepth == nil,
               let target = targetDocumentId, !target.isEmpty,
               (attributeDict["xml:id"] ?? attributeDict["id"]) == target,
               Self.decidedKind(of: attributeDict) != nil {
                sectionTargetDepth = stack.count
            }
        }
        stack.append(frame)
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard !stack.isEmpty else { return }
        stack[stack.count - 1].textBuffer += string
        // #1503: printed text fixes the page every open div not yet reached by any begins on.
        if !divsAwaitingText.isEmpty, string.contains(where: { !$0.isWhitespace }) {
            divsAwaitingText.removeAll()
        }
        // #2075: the page a division's break began has printed something.
        if holderAwaitingPrint != nil, string.contains(where: { !$0.isWhitespace }) {
            holderAwaitingPrint = nil
        }
    }

    func parser(_ parser: XMLParser, foundIgnorableWhitespace whitespaceString: String) {
        // Treat ignorable whitespace identically to character data; normalization will discard it.
        guard !stack.isEmpty else { return }
        stack[stack.count - 1].textBuffer += whitespaceString
    }

    func parser(_ parser: XMLParser,
                didEndElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?) {
        guard var frame = stack.popLast() else { return }
        // A div that closes before any text reached it takes no later break (#1503) — and must
        // leave the list, or the next `<pb>` would index past the end of the stack. The
        // public-diplomacy volumes' XHTML video players are such divs, holding only an <iframe/>.
        if !divsAwaitingText.isEmpty { divsAwaitingText.removeAll { $0 >= stack.count } }
        // F7 (index version 76): a division's start page is settled once it closes.
        if elementName == "div", let start = Self.divisionStartPage(of: frame) {
            divisionStartPagesByOpen.append((frame.openIndex, start))
        }

        // Flush remaining text buffer into children.
        let normalized = normalizedText(frame.textBuffer)
        if !normalized.isEmpty {
            frame.children.append(.text(normalized))
        }

        // #1536: where this division sat among the children of the element around it — the
        // range of what it passes up below, which is empty for one that passes up nothing. A
        // division that holds documents tells its own text from its divisions' by these.
        let divisionPlace = elementName == "div" ? stack.last?.children.count : nil
        defer {
            if let divisionPlace, !stack.isEmpty {
                stack[stack.count - 1].childDivisionRanges.append(
                    divisionPlace..<stack[stack.count - 1].children.count)
            }
        }

        // Handle based on element type.
        if elementName == "div", frame.attributes["type"] == "document" {
            // Complete a FRUSDocumentAST from this document div.
            let docId = frame.attributes["xml:id"] ?? frame.attributes["id"] ?? ""
            // Capture pipeline-computed date range attributes when present.
            // frus:doc-dateTime-min/max are set by update-frus-doc-dates.xsl and represent
            // the authoritative editorial date bounds, normalized to xs:dateTime. Foundation's
            // XMLParser in non-namespace mode exposes namespaced attributes under their
            // qualified name (e.g. "frus:doc-dateTime-min").
            let dateTimeMin = frame.attributes["frus:doc-dateTime-min"]
            let dateTimeMax = frame.attributes["frus:doc-dateTime-max"]
            // The canonical history.state.gov document number is the `@n` on the document
            // div (e.g. n="17"). Present for every document — including early-volume
            // documents that were unnumbered in print. Trimmed and emptied-to-nil so a stray
            // `n=""` falls back to the head-text heuristic downstream.
            let trimmedN = frame.attributes["n"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            let printedNumber = (trimmedN?.isEmpty == false) ? trimmedN : nil
            // The real corpus marks editorial notes as `type="document"
            // subtype="editorial-note"` (the standalone `type="editorialNote"`
            // encoding below exists only in legacy fixtures). Wrap their content in
            // the .editorialNote node so rendering, badges, the document-type search
            // filter, and `document_cache.is_editorial_note` all recognise them.
            let nodes: [FRUSASTNode]
            if frame.attributes["subtype"] == "editorial-note" {
                nodes = [.editorialNote(frame.children)]
            } else {
                nodes = frame.children
            }
            // #1599: the people and terms the div names on `@ana`, which 1981–88 vol. XVI uses in
            // place of inline `persName corresp` and `gloss`.
            let doc = FRUSDocumentAST(documentId: docId, nodes: nodes,
                                      dateTimeMin: dateTimeMin, dateTimeMax: dateTimeMax,
                                      printedNumber: printedNumber, startPage: frame.startPage,
                                      annotatedReferences: FRUSDocumentAST.annotatedPointers(
                                          frame.attributes["ana"]))
            documents.append(doc)
            emitted.append((frame.openIndex, false))
            documentDivDepth = -1
            // Mark the enclosing frame so structural parent sections are not promoted
            // to quasi-documents when they also contain numbered documents.
            if !stack.isEmpty {
                stack[stack.count - 1].hasChildDocuments = true
            }
            if targetDocumentId != nil {
                if foundTargetDocument {
                    // A document completed *after* the target — part of the trailing
                    // window requested via `trailingDocumentsAfterTarget` (used to
                    // pre-warm the AST cache for forward page-turns).
                    trailingRemaining -= 1
                    if trailingRemaining <= 0 {
                        parserRef?.abortParsing()
                        return
                    }
                } else if docId == targetDocumentId {
                    foundTargetDocument = true
                    trailingRemaining = trailingDocumentsAfterTarget
                    if trailingRemaining <= 0 {
                        // No trailing window requested — abort immediately to avoid
                        // processing the rest of the file (original behaviour).
                        parserRef?.abortParsing()
                        return
                    }
                }
            } else {
                foundTargetDocument = true
            }
        } else if elementName == "div",
                  targetDocumentId == nil || sectionTargetDepth != nil,
                  let decision = sectionDecision(for: frame) {
            // A structural division the index decides (#1510, #1536): it is given a row of its
            // own, or it is left out and nothing of it passes to the division around it. The whole
            // volume's parse decides every division this way; a parse for one section
            // (`sectionTargetDepth`) decides that section and everything inside it the same way,
            // so the page the reader opens holds the text the index stored for it.
            let docId = frame.attributes["xml:id"] ?? frame.attributes["id"] ?? ""
            let isTarget = sectionTargetDepth == stack.count
            if isTarget, decision.nodes == nil {
                // The section asked for is one the index leaves out. It still opens, whole: the
                // caller reads the file again without deciding it (`parseTarget`).
                targetIsLeftOut = true
                parserRef?.abortParsing()
                return
            }
            carriedBreaks.append(contentsOf: decision.carried)
            if let nodes = decision.nodes {
                // No start page (#1503 review round 1): a page names the documents printed on it,
                // and a section beginning on one — a referral stub, an errata list, a President's
                // message under its own pagination — would otherwise be the page's answer. Its own
                // breaks, in its nodes, are indexed as they always were.
                documents.append(FRUSDocumentAST(documentId: docId, nodes: nodes,
                                                 isFrontMatter: decision.isFrontMatter,
                                                 isHistoricalFrontMatter: decision.isHistoricalFrontMatter,
                                                 isSection: true))
                emitted.append((frame.openIndex, true))
            }
            if !stack.isEmpty {
                if frame.hasChildDocuments {
                    // What it holds are documents, whether or not it has a row of its own (#1536).
                    stack[stack.count - 1].hasChildDocuments = true
                } else {
                    // The section it sits in now holds a promoted section, or a container left
                    // out of the index (#1510).
                    stack[stack.count - 1].holdsPromotedSection = true
                }
            }
            if isTarget {
                foundTargetDocument = true
                parserRef?.abortParsing()
                return
            }
        } else if elementName == "div",
                  let targetId = targetDocumentId,
                  !targetId.isEmpty,
                  (frame.attributes["xml:id"] ?? frame.attributes["id"]) == targetId {
            // A div whose xml:id is the target of a parse for one section, and which the index's
            // rules do not decide (`sectionTargetDepth` is unset): a list the index keeps in
            // tables of its own (persons, sources, a table of contents, an index), a div of no
            // structural kind, or, on a second reading, a section the index leaves out
            // (`targetIsLeftOut`). Captured whole, with everything inside it but its documents,
            // so the reader can open it by id. A section names no page, so it carries no start
            // page (#1503 review round 1).
            let docId = frame.attributes["xml:id"] ?? frame.attributes["id"] ?? ""
            let doc = FRUSDocumentAST(documentId: docId, nodes: frame.children, isSection: true)
            documents.append(doc)
            emitted.append((frame.openIndex, true))
            foundTargetDocument = true
            parserRef?.abortParsing()
            return
        } else if elementName == "div", frame.attributes["type"] == "editorialNote" {
            // Promote editorial note divs to full FRUSDocumentAST entries (Session 38).
            // The .editorialNote([children]) wrapper ensures DocumentView renders them with
            // the editorial note visual treatment (left-border block).
            let docId = frame.attributes["xml:id"] ?? frame.attributes["id"] ?? ""
            let wrappedChildren: [FRUSASTNode] = [.editorialNote(frame.children)]
            let doc = FRUSDocumentAST(documentId: docId, nodes: wrappedChildren,
                                      startPage: frame.startPage)
            documents.append(doc)
            emitted.append((frame.openIndex, false))
            if !stack.isEmpty {
                stack[stack.count - 1].hasChildDocuments = true
            }
        } else if isTransparent(elementName: elementName, attributes: frame.attributes) {
            // Transparent element: pass children up to the parent frame.
            // Propagate hasChildDocuments so that ancestor structural sections know a
            // descendant section contains documents — preventing the ancestor from being
            // incorrectly promoted to a quasi-document. `holdsPromotedSection` passes up the same
            // way, and the positions of the breaks among the children with them (#1510).
            if !stack.isEmpty {
                if frame.hasChildDocuments {
                    stack[stack.count - 1].hasChildDocuments = true
                }
                if frame.holdsPromotedSection {
                    stack[stack.count - 1].holdsPromotedSection = true
                }
                stack[stack.count - 1].children.append(contentsOf: frame.children)
                stack[stack.count - 1].directBreakOpenCounts.append(contentsOf: frame.directBreakOpenCounts)
            }
        } else if let node = buildNode(elementName: elementName,
                                       attributes: frame.attributes,
                                       children: frame.children) {
            if !stack.isEmpty {
                stack[stack.count - 1].children.append(node)
                // #1510: where a break that is a child of its parent sits among the divs.
                if case .pageBreak = node {
                    stack[stack.count - 1].directBreakOpenCounts.append(divsOpened)
                }
            }
        }
        // If buildNode returns nil and the element is not transparent, the element is silently
        // dropped. This only happens for the root-level wrappers (TEI, text, body, front, back).
    }

    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        // Aborted parsing due to target document found — not a real error.
        if foundTargetDocument || targetIsLeftOut { return }
        fatalError = parseError
        #if DEBUG
        print("[TEIParser] Parse error: \(parseError)")
        #endif
    }

    // MARK: - Sections the index decides (#1510, #1536)

    /// What the index does with one structural division: the nodes of the row it is given, or none
    /// for a division left out, and the breaks it gives the section that begins after them.
    private struct SectionDecision {
        /// The row's nodes, or `nil` for a division the index leaves out.
        var nodes: [FRUSASTNode]?
        /// Whether the row is front matter (`document_cache.is_front_matter`).
        var isFrontMatter = false
        /// Whether that front matter is a historical text, and not a page the volume's editors wrote (the owner's
        /// answer 822). It goes by the section's kind alone, as ``isFrontMatter`` does for these kinds.
        var isHistoricalFrontMatter = false
        /// The breaks a container of sections leaves, for ``finishParse()`` (#1510).
        var carried: [(divsOpenedBefore: Int, page: PageNumber)] = []
    }

    /// Decides a `<div>` that has closed, or returns `nil` for one the index does not decide: a
    /// div of no structural kind, one with no `xml:id` to open it by, a list (``listKinds``), and
    /// a prose section of a kind the index does not promote (``promotableQuasiDocumentKinds``).
    /// Such a div is transparent, and its content passes to the division around it.
    ///
    /// **A division that holds documents (#1536, index version 68).** Text printed at its own
    /// level — a meeting's list of those present above its minutes, a treaty's signature and
    /// ratification dates under its title, a statement of a case above the documents filed with
    /// it — was passed up to the root and dropped: 1,332 divisions in 137 of the 553 catalogue
    /// volumes at corpus `99d851c79`, by a count over the XML. Such a division is now given a row
    /// for that text, under its own `xml:id`: its heading and what is written directly inside it
    /// (`ParseFrame.ownChildren`), and none of what its documents and the divisions inside it
    /// hold. Its kind need not be one the index promotes: the 107 meetings of `frus1952-54v05p1`
    /// and `p2` are `subsection`s. A page break is part of the row only when text of the
    /// division's own follows it before the next division inside it; one between or after what it
    /// holds is the page the next document begins on, as before, and is no part of the row. A
    /// division that prints nothing of its own has no row, as before, and its heading goes
    /// nowhere: passed up, it would now land in the text of a division around it that has a row.
    ///
    /// **A prose section, and a section that holds only sections (#1510),** as before 68.
    ///
    /// **Index version 70 (A18, the owner's decisions of 2026-10-20).** Three things more:
    /// - A division whose only text of its own is a footnote on its heading has a row for the
    ///   heading and the note (``headingHoldsNote(_:)``), whether it holds documents or sections:
    ///   "For previous documentation, see…", which 3,517 chapters, subchapters and compilations in
    ///   280 volumes print and nothing else (857,911 characters of heading and note, 5,174
    ///   references and 71 names on a full index at corpus `6170e4b32`). Until 70 the note was the
    ///   heading's and reached nothing.
    /// - The prose kinds the index did not promote are promoted (``promotableQuasiDocumentKinds``).
    /// - An `editorial-note` section is stored as an editorial note, its nodes under the
    ///   `.editorialNote` wrapper a `subtype="editorial-note"` document gets, so it is badged and
    ///   drawn as one; and it is front matter where the volume prints it in `<front>` or `<back>`,
    ///   not by its kind: `frus1945-50Intel`'s chapter introductions sit in the body and stay
    ///   sections of their chapter, the four Paris notes sit in `<front>`.
    private func sectionDecision(for frame: ParseFrame) -> SectionDecision? {
        guard let kind = Self.decidedKind(of: frame.attributes) else { return nil }
        // Mark as front matter so IndexingPipeline can set is_front_matter in document_cache.
        let isFrontMatter = kind == "editorial-note"
            ? stack.contains { $0.elementName == "front" || $0.elementName == "back" }
            : VolumeSection.frontMatterKinds.contains(kind) && kind != "front"
        // Index version 81: which of it is a historical text, for the choice that leaves the editors' pages out of Search.
        let isHistorical = VolumeSection.historicalFrontMatterKinds.contains(kind)

        if frame.hasChildDocuments {
            // Its own text is what is written directly inside it. What a division inside it
            // passed up is that division's: a table of contents, a persons list, the placeholder
            // of a chapter not yet released. None of that reached the index before, and none
            // does now. A footnote on the heading is its own text too (index version 70).
            let nodes = frame.ownChildren
            guard Self.printsTextOfItsOwn(nodes) || Self.headingHoldsNote(nodes) else {
                return SectionDecision(nodes: nil)
            }
            return SectionDecision(nodes: nodes, isFrontMatter: isFrontMatter, isHistoricalFrontMatter: isHistorical)
        }

        // Prose-only structural section (preface, press release, summary, etc.)
        // with no child document divs. Promote to a quasi-document so the
        // full-volume parse indexes its content and makes it searchable. The
        // section's *kind* is resolved from the real corpus encoding
        // (`type="section"` + `subtype` + `xml:id`); persons, sources, tables of
        // contents, and name indexes are excluded — they are structured data
        // with dedicated views, or navigation aids whose text would only add
        // noise to full-text search. The section becomes its own indexed
        // entity; children are not bubbled to the parent.
        guard Self.promotableQuasiDocumentKinds.contains(kind), !frame.children.isEmpty else { return nil }
        var decision = SectionDecision(nodes: frame.children, isFrontMatter: isFrontMatter,
                                       isHistoricalFrontMatter: isHistorical)
        // #1510 (owner decision D1): a compilation, chapter or subchapter holding a section the
        // parser promotes is a CONTAINER, which history.state.gov shows as a list of what it
        // holds. One that holds nothing but its heading is not indexed at all; one with text of
        // its own is indexed for that text, and the breaks that follow the text — between or
        // after the sections it holds — belong to the section that begins after them.
        if frame.holdsPromotedSection, Self.containerKindsLeftOut.contains(kind) {
            let ownBreaks = Self.directPageBreaks(frame)
            if frame.children.allSatisfy(Self.isHeadingOrPageBreak), !Self.headingHoldsNote(frame.children) {
                // Left out: its breaks are carried, and its heading goes nowhere — passing it up
                // would put "I: The Treaty of Peace…" into the text of a section around it. A
                // heading with a footnote is a row (index version 70), with the breaks after it
                // carried as a container's with text of its own are.
                return SectionDecision(nodes: nil, carried: ownBreaks)
            }
            let trailing = Self.trailingPageBreaks(in: frame.children)
            if trailing > 0 {
                decision.carried = Array(ownBreaks.suffix(trailing))
                decision.nodes?.removeLast(trailing)
            }
        }
        // Index version 70: an editorial-note section is an editorial note, as a document of that
        // subtype is: `document_cache.is_editorial_note`, the badge and the reader's treatment
        // all read the wrapper.
        if kind == "editorial-note", let nodes = decision.nodes {
            decision.nodes = [.editorialNote(nodes)]
        }
        return decision
    }

    /// Whether `children` hold a heading with a footnote in it (index version 70). A footnote on a
    /// heading is inside the `.head`, so ``isHeadingOrPageBreak(_:)`` and ``printsTextOfItsOwn(_:)``
    /// see nothing of it; it is the division's own text all the same, the one thing 3,517
    /// container divisions print of their own.
    private static func headingHoldsNote(_ children: [FRUSASTNode]) -> Bool {
        children.contains { node in
            guard case .head(let inside) = node else { return false }
            return holdsFootnote(inside)
        }
    }

    /// Whether `nodes` hold a footnote at any depth.
    private static func holdsFootnote(_ nodes: [FRUSASTNode]) -> Bool {
        nodes.contains { node in
            if case .footnote = node { return true }
            return holdsFootnote(node.children)
        }
    }

    /// How many page breaks close `nodes`, with nothing printed after them.
    private static func trailingPageBreaks(in nodes: [FRUSASTNode]) -> Int {
        nodes.reversed().prefix { node in
            if case .pageBreak = node { return true }
            return false
        }.count
    }

    /// Whether a division that holds documents prints something of its own (#1536): among its
    /// children that are neither a heading nor a page break, some printed text, or a figure that
    /// names an image. An empty paragraph or an empty table is nothing printed.
    private static func printsTextOfItsOwn(_ children: [FRUSASTNode]) -> Bool {
        let own = children.filter { !isHeadingOrPageBreak($0) }
        guard !own.isEmpty else { return false }
        if FRUSASTNode.printedText(of: own).contains(where: { !$0.isWhitespace }) { return true }
        return own.contains(where: holdsImage)
    }

    /// Whether `node` is, or holds, a figure that names an image.
    private static func holdsImage(_ node: FRUSASTNode) -> Bool {
        if case .figure(let graphic, _) = node, graphic != nil { return true }
        return node.children.contains(where: holdsImage)
    }

    /// Records what holds a `<pb>` the page index cannot name by its number (#2075, index version
    /// 77), as the break opens:
    /// - **outside every document and editorial note**, the innermost open division with an
    ///   `xml:id`: an Index's second page, a list of sources past its first. A break no such division
    ///   holds, between the volume's parts, is not recorded: nothing opens it; nor is one whose page
    ///   prints nothing before the next break (``dropBlankPageHolder()``);
    /// - **inside one**, the document or editorial note, and only for a break whose `@n` names no
    ///   page (`[Chart 1]`, `[Map 2]`): every other break of a document is a `page_ranges` row,
    ///   which names it by its number.
    private func recordPageBreakHolder(page: PageNumber, pageId: String) {
        dropBlankPageHolder()
        func id(of frame: ParseFrame) -> String? {
            let id = frame.attributes["xml:id"] ?? frame.attributes["id"] ?? ""
            return id.isEmpty ? nil : id
        }
        if let row = stack.last(where: {
            $0.elementName == "div"
                && ($0.attributes["type"] == "document" || $0.attributes["type"] == "editorialNote")
        }) {
            switch page {
            case .unparseable, .prefixed:
                if let holder = id(of: row) {
                    pageBreakHolders.append(PageBreakHolder(pageId: pageId, holderId: holder, page: page))
                }
            case .arabic, .roman, .unnumbered, .otherPagination, .misnumbered:
                break
            }
            return
        }
        guard let division = stack.last(where: { $0.elementName == "div" && id(of: $0) != nil }),
              let holder = id(of: division) else { return }
        pageBreakHolders.append(PageBreakHolder(pageId: pageId, holderId: holder, page: page))
        holderAwaitingPrint = pageBreakHolders.count - 1
    }

    /// Drops the break a division holds whose page printed nothing before the next break or the end
    /// of the volume (#2075): `frus1950v04`'s `pg_315`, between two documents of a chapter with
    /// `pg_316` straight after it. A link to such a page opens the volume's page in Browse, which
    /// says nothing is printed there, where the chapter would open at its top. Measured at corpus
    /// `216cdb764`, 50 of the 382 links into a division's page L39 left opening nothing named a blank
    /// page, each in a chapter or a compilation; all 332 in an Index, a list or a section, none.
    private func dropBlankPageHolder() {
        guard let blank = holderAwaitingPrint else { return }
        pageBreakHolders.remove(at: blank)
        holderAwaitingPrint = nil
    }

    /// The page `frame`'s division begins on, for a division with an `xml:id` that is neither a
    /// document nor a legacy editorial note, whose rows carry their own start page (F7, index
    /// version 76); `nil` for those, for one with no id, and for one that begins on no page.
    private static func divisionStartPage(of frame: ParseFrame) -> DivisionStartPage? {
        let type = frame.attributes["type"] ?? ""
        guard type != "document", type != "editorialNote",
              let id = frame.attributes["xml:id"] ?? frame.attributes["id"], !id.isEmpty,
              let page = frame.startPage else { return nil }
        return DivisionStartPage(divisionId: id, page: page)
    }

    // MARK: - Containers (#1510)

    /// Gives each break a container carried (`carriedBreaks`) to the section that begins after it:
    /// the emitted section, document or editorial note whose div opened first after the break. Call
    /// once the whole volume is parsed, since that section may come after the container closes.
    ///
    /// A break whose next beginning is a document or an editorial note is not carried: that break,
    /// or a later one, is already the page the document begins on (`FRUSDocumentAST.startPage`), so
    /// the page has its answer. One followed by nothing the index holds goes nowhere.
    func finishParse() {
        // #2075: a last division-held break that printed nothing is a blank page.
        dropBlankPageHolder()
        // F7: the divisions' start pages in the order they open, where they were recorded as they
        // closed, a division after everything inside it.
        divisionStartPages = divisionStartPagesByOpen.sorted { $0.openIndex < $1.openIndex }.map(\.start)
        guard !carriedBreaks.isEmpty else { return }
        var carried: [Int: [PageNumber]] = [:]
        // Source order: a container closes after the containers inside it, so their breaks were
        // appended first; ordered by position (stably, for breaks with no div between them), they
        // read as printed.
        let ordered = carriedBreaks.enumerated()
            .sorted { ($0.element.divsOpenedBefore, $0.offset) < ($1.element.divsOpenedBefore, $1.offset) }
            .map(\.element)
        for (before, page) in ordered {
            let next = emitted.indices
                .filter { emitted[$0].openIndex >= before }
                .min { emitted[$0].openIndex < emitted[$1].openIndex }
            guard let next, emitted[next].isSection else { continue }
            carried[next, default: []].append(page)
        }
        for (index, pages) in carried {
            documents[index] = documents[index].carrying(pages)
        }
        carriedBreaks.removeAll()
    }

    /// The `.pageBreak` children of `frame`, each with how many divs had opened before it (#1510).
    private static func directPageBreaks(_ frame: ParseFrame) -> [(divsOpenedBefore: Int, page: PageNumber)] {
        let pages = frame.children.compactMap { node -> PageNumber? in
            if case .pageBreak(let page) = node { return page }
            return nil
        }
        return zip(frame.directBreakOpenCounts, pages).map { (divsOpenedBefore: $0, page: $1) }
    }

    /// Whether `node` is a heading or a page break — all a container that holds no text of its own
    /// has among its children (#1510). A footnote in the heading is inside the `.head`, so this sees
    /// nothing of it; since index version 70 ``headingHoldsNote(_:)`` reads it as the container's
    /// own text beside this.
    private static func isHeadingOrPageBreak(_ node: FRUSASTNode) -> Bool {
        switch node {
        case .head, .pageBreak: return true
        default: return false
        }
    }

    // MARK: - Frame Helpers

    /// Flush the current top frame's text buffer by producing a normalized text node
    /// and appending it to the frame's children, then clearing the buffer.
    ///
    /// A buffer holding only whitespace yields no text node. Between two inline elements it
    /// yields `.elementSpace` instead (#1516 fold-in, ``keepsElementSpace(in:before:)``).
    ///
    /// - Parameter next: The name of the element about to open.
    private func flushText(before next: String) {
        guard !stack.isEmpty else { return }
        let raw = stack[stack.count - 1].textBuffer
        let text = normalizedText(raw)
        if !text.isEmpty {
            stack[stack.count - 1].children.append(.text(text))
        } else if !raw.isEmpty, Self.keepsElementSpace(in: stack[stack.count - 1], before: next) {
            stack[stack.count - 1].children.append(.elementSpace)
        }
        stack[stack.count - 1].textBuffer = ""
    }

    // MARK: - Spaces between inline elements (#1516 fold-in)

    /// Elements whose frame holds blocks, or whose children the parser picks among by position,
    /// so a space marker among them has nothing to separate: the structural wrappers, a list, a
    /// table and its rows, a `<choice>` (`buildNode` takes its first child that is not a `<sic>`,
    /// which a marker would become), a `<figure>` and a title page.
    private static let elementSpaceFreeContainers: Set<String> = [
        "TEI", "text", "body", "front", "back", "group", "div", "frus:attachment",
        "list", "table", "row", "choice", "figure", "titlePage",
    ]

    /// Elements the page sets on lines of their own, or that draw nothing beside which a space
    /// could show: no space is kept before or after one. Every other element — `hi`, `persName`,
    /// `placeName`, `gloss`, `date`, `ref`, `del`, `seg`, `note` and whatever the corpus adds —
    /// is drawn inside a line.
    private static let elementSpaceBlockNames: Set<String> = [
        "p", "ab", "div", "head", "opener", "closer", "dateline", "salute", "signed", "postscript",
        "quote", "list", "item", "label", "table", "row", "cell", "frus:attachment", "figure",
        "graphic", "figDesc", "titlePage", "lg", "l", "lb",
    ]

    /// Whether a whitespace-only run in `frame`, met just before an element named `next` opens,
    /// is a space the page prints (#1516 fold-in).
    ///
    /// The parser discards whitespace-only character data, which suppresses the indentation
    /// between blocks. Between two inline elements the run is the space between two words:
    /// `<placeName>Washington,</placeName>`, a line break, `<date>February 28, 1861</date>` read
    /// "Washington,February 28, 1861" in the reader (`frus1861` d2). Measured at corpus `8e5da08c1`
    /// over the 553 manifest volumes: 54,025 such runs between two inline elements inside
    /// documents, 14,193 of them a `<placeName>` then a `<date>` in a dateline (9,884 documents).
    ///
    /// The run is kept when what precedes it in `frame` is drawn inside a line — an inline
    /// element, or a footnote, whose marker is — and so is `next`. A page break draws nothing, so
    /// it is looked past on the left and counts as inline on the right: of
    /// `</persName> <pb/> <gloss>` the first run is kept and the second is not, since the space is
    /// already there. Text beside an element keeps its own boundary space (`normalizedText`), so
    /// a text node precedes a whitespace-only run only across a page break.
    private static func keepsElementSpace(in frame: ParseFrame, before next: String) -> Bool {
        guard !elementSpaceFreeContainers.contains(frame.elementName),
              !elementSpaceBlockNames.contains(next) else { return false }
        var crossedPageBreak = false
        for child in frame.children.reversed() {
            switch child {
            case .pageBreak:
                crossedPageBreak = true
                continue
            case .persName, .gloss, .crossReference, .emphasis, .term, .date, .supplied, .sic, .corr,
                 .formula, .footnote:
                return true
            case .unknown(let name, _, _):
                return !elementSpaceBlockNames.contains(name)
            case .text(let string):
                // Only across a page break: `word<pb/> <hi>` lost the space after the break.
                return crossedPageBreak && string.last?.isWhitespace == false
            case .elementSpace, .lineBreak, .document, .head, .dateline, .opener, .closer, .salute,
                 .paragraph, .table, .tableRow, .tableCell, .list, .listItem, .editorialNote,
                 .titlePage, .figure, .attachment:
                return false
            }
        }
        return false
    }

    /// Normalizes whitespace in character data:
    /// - Whitespace-only nodes are discarded (returns `""`); this suppresses the
    ///   inter-element newlines and indentation that appear throughout FRUS XML.
    /// - Leading and trailing whitespace is collapsed to a single space when present;
    ///   this preserves the single space that separates inline styled runs from
    ///   adjacent text (e.g. the space around `<hi rend="italic">word</hi>`).
    /// - Internal runs of whitespace are collapsed to a single space.
    ///
    /// Version history:
    ///   1.0 — Session 06: trim-and-collapse (uniform block+inline rule)
    ///   1.1 — Session 54: preserve single boundary spaces for inline contexts
    private func normalizedText(_ raw: String) -> String {
        // Whitespace-only nodes are still discarded.
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        // Restore a single space at each boundary where the original had whitespace.
        // This keeps the space between e.g. "Secretary " and "<hi>Kissinger</hi>".
        let lead  = raw.first?.isWhitespace == true ? " " : ""
        let trail = raw.last?.isWhitespace  == true ? " " : ""
        // Collapse internal whitespace runs in the trimmed interior.
        var collapsed = ""
        var prevWasSpace = false
        for ch in trimmed {
            if ch.isWhitespace {
                if !prevWasSpace { collapsed.append(" "); prevWasSpace = true }
            } else {
                collapsed.append(ch); prevWasSpace = false
            }
        }
        return lead + collapsed + trail
    }

    /// Strips leading whitespace from the first text child and trailing whitespace
    /// from the last text child of an inline element's children array.
    ///
    /// `normalizedText` intentionally preserves a single " " at the boundary of a text
    /// run when the raw XML had whitespace there (so "Secretary " + link text + " said"
    /// renders with correct inter-word spacing). For inline links like `<persName>` the
    /// element's OWN content should not carry boundary spaces — those come from the
    /// surrounding text nodes. Stripping here prevents a `<persName>` that wraps its
    /// content onto a separate XML line from contributing an extra space to the flat text
    /// and shifting highlight character offsets.
    private func trimInlineTextBoundaries(_ nodes: [FRUSASTNode]) -> [FRUSASTNode] {
        guard !nodes.isEmpty else { return nodes }
        var result = nodes

        // Trim leading whitespace from first text node
        if case .text(let s) = result[0] {
            let trimmed = s.drop(while: { $0 == " " || $0 == "\t" })
            if trimmed.isEmpty {
                result.removeFirst()
            } else if trimmed.count != s.count {
                result[0] = .text(String(trimmed))
            }
        }

        // Trim trailing whitespace from last text node (after possible removeFirst above)
        if !result.isEmpty, case .text(let s) = result[result.count - 1] {
            var end = s.endIndex
            while end > s.startIndex {
                let prev = s.index(before: end)
                if s[prev] == " " || s[prev] == "\t" { end = prev } else { break }
            }
            let trimmed = String(s[s.startIndex..<end])
            if trimmed.isEmpty {
                result.removeLast()
            } else if trimmed.count != s.count {
                result[result.count - 1] = .text(trimmed)
            }
        }

        return result
    }

    // MARK: - Transparent Elements

    /// Returns `true` for elements whose children should be passed directly to the
    /// parent frame without wrapping in an AST node.
    ///
    /// These are the structural wrappers in the FRUS TEI that carry no rendering meaning
    /// beyond grouping. Document-level `<div>` elements are handled separately above.
    private func isTransparent(elementName: String, attributes: [String: String]) -> Bool {
        switch elementName {
        case "TEI", "text", "body", "front", "back", "group":
            return true
        case "div":
            let divType = attributes["type"] ?? ""
            // "document" and "editorialNote" produce their own AST nodes.
            // All other div types (compilation, chapter, subseries, volume, persons, terms, etc.)
            // pass their children through to the parent — they are structural wrappers.
            return divType != "document" && divType != "editorialNote"
        case "note":
            // <note rend="inline"> renders its children inline in the text flow rather
            // than as a superscript footnote reference. Used for attachment label phrases
            // such as <note rend="inline">Attachment</note> before a frus:attachment heading.
            //
            // Exception: <note type="source" rend="inline"> must NOT be transparent.
            // These are withheld-document provenance notes (e.g. "[Source: Johnson Library,
            // National Security File... Not declassified.]"). Making them transparent
            // hoists their text into the surrounding paragraph as plain characters,
            // which prevents extractSourceNote from finding a .footnote(type: .source)
            // node. The FRUS schema's type="source" attribute is the canonical marker
            // for provenance notes; it takes precedence over the inline rendering hint.
            if attributes["type"] == "source" { return false }
            return attributes["rend"] == "inline"
        default:
            return false
        }
    }

    // MARK: - Node Builder

    /// Converts a closed XML element into an `FRUSASTNode`.
    ///
    /// Returns `nil` for elements that should be completely suppressed (the outermost
    /// volume wrappers handled by `isTransparent`). Returns `.unknown` for any element
    /// not in the known-element table, preserving its content for forward compatibility.
    private func buildNode(elementName: String,
                           attributes: [String: String],
                           children: [FRUSASTNode]) -> FRUSASTNode? {
        switch elementName {

        // MARK: Document structure
        case "head":
            return .head(children: children)

        case "dateline":
            return .dateline(children: children)

        case "date":
            return .date(
                when:      attributes["when"],
                from:      attributes["from"],
                to:        attributes["to"],
                notBefore: attributes["notBefore"],
                notAfter:  attributes["notAfter"],
                ana:       attributes["ana"],
                children:  children
            )

        case "opener":
            return .opener(children: children)

        case "closer":
            return .closer(children: children)

        case "salute":
            return .salute(children: children)

        // MARK: Content
        case "p":
            return .paragraph(children: children)

        case "note":
            let noteId       = attributes["xml:id"] ?? attributes["id"]
            let printedNum   = attributes["n"]
            let type         = FootnoteType(rawValue: attributes["type"] ?? "") ?? .unclassified
            return .footnote(id: noteId, type: type, printedNumber: printedNum, children: children)

        // MARK: Inline links
        case "persName":
            // FRUS TEI uses "corresp" in document body (e.g. corresp="#p_AH1").
            // Fall back to "ref" for volumes that use the alternative attribute.
            let ref = attributes["corresp"] ?? attributes["ref"]
            // Strip boundary whitespace from the first and last text children.
            // normalizedText preserves a leading/trailing " " when the raw XML has
            // whitespace at the element boundary (e.g. when persName content is on its
            // own line). For inline links this spurious space shifts flat-text offsets
            // and can produce a visible extra space in the rendered link.
            return .persName(ref: ref, children: trimInlineTextBoundaries(children))

        case "gloss":
            // FRUS TEI uses "target" for gloss links (e.g. target="#t_NSC1").
            // Fall back to "ref" for volumes that use the alternative attribute.
            let ref = attributes["target"] ?? attributes["ref"]
            return .gloss(ref: ref, children: children)

        case "ref":
            let target = attributes["target"] ?? ""
            let (_, volumeId) = Self.parseRefTarget(target)
            return .crossReference(target: target, targetVolumeId: volumeId, children: children)

        // MARK: Inline formatting
        case "hi":
            let style = EmphasisStyle.from(rend: attributes["rend"])
            return .emphasis(style: style, children: children)

        case "term":
            return .term(children: children)

        // MARK: Page breaks (Session 07)
        case "pb":
            let n = attributes["n"] ?? ""
            return .pageBreak(pageNumber: PageNumber.parse(n, xmlId: attributes["xml:id"]))

        // MARK: Tables (Session 07)
        case "table":
            return .table(children)

        case "row":
            return .tableRow(children, role: attributes["role"])

        case "cell":
            let rowSpan = Int(attributes["rows"] ?? "1") ?? 1
            let colSpan = Int(attributes["cols"] ?? "1") ?? 1
            return .tableCell(rowSpan: rowSpan, colSpan: colSpan, children: children)

        // MARK: Lists (Session 07)
        case "list":
            let listType = ListType(rawValue: attributes["type"] ?? "")
            return .list(type: listType, items: children)

        case "item":
            return .listItem(id: attributes["xml:id"], children: children)

        // MARK: Structural divisions (Session 07)
        case "div":
            // Only "editorialNote" reaches buildNode; "document" is handled in didEndElement.
            return .editorialNote(children)

        case "titlePage":
            return .titlePage(children)

        // MARK: Figures and formulas (Session 07)
        case "figure":
            // Extract the graphic URL from a nested <graphic url="..."/> child if present.
            let graphicUrl: String? = children.compactMap { node -> String? in
                guard case .unknown(let name, let attrs, _) = node, name == "graphic" else { return nil }
                return attrs["url"]
            }.first
            let contentChildren = children.filter {
                guard case .unknown(let name, _, _) = $0 else { return true }
                return name != "graphic"
            }
            return .figure(graphic: graphicUrl, children: contentChildren)

        case "graphic":
            // Preserved as .unknown so the parent <figure> can extract the url attribute.
            return .unknown(name: "graphic", attributes: attributes, children: children)

        case "formula":
            let text = children.compactMap { node -> String? in
                guard case .text(let s) = node else { return nil }
                return s
            }.joined()
            return .formula(text)

        // MARK: Inline editorial marks (Session 07)
        case "supplied":
            return .supplied(children)

        case "sic":
            return .sic(children)

        case "corr":
            return .corr(children)

        // MARK: Anonymous blocks and attachments (Session 79 / 78)
        case "ab":
            // <ab> (anonymous block) is a paragraph-equivalent used for short prose
            // blocks that don't fit <p>, <head>, or <label> — e.g. captions, rubrics,
            // inscriptions. Map directly to .paragraph so it renders as body text.
            return .paragraph(children: children)

        case "frus:attachment":
            // Foundation's XMLParser in non-namespace mode delivers the qualified
            // name ("frus:attachment") as the element name. No div/@type equivalent
            // exists in the FRUS schema; this namespaced element is the sole mechanism.
            return .attachment(n: attributes["n"], children: children)

        // MARK: Choice (Session 77)
        case "choice":
            // Render only the preferred form; suppress <sic> entirely.
            // Priority: <corr> > <reg> > first child.
            // Both <sic> and <corr> are already built as children by the time
            // this case runs, so filtering here is sufficient — no AST or
            // render-node changes required.
            let preferred: FRUSASTNode? =
                children.first { if case .corr = $0 { return true }; return false }
                ?? children.first {
                    if case .unknown(let n, _, _) = $0 { return n == "reg" }; return false
                }
                ?? children.first(where: { if case .sic = $0 { return false }; return true })
            guard let preferred else { return nil }
            if case .corr(let c) = preferred {
                return c.count == 1 ? c[0] : .unknown(name: "choice", attributes: [:], children: c)
            }
            return preferred

        // MARK: Line breaks (Session 07)
        case "lb":
            return .lineBreak

        // MARK: Root-level suppressed wrappers
        case "teiHeader", "fileDesc", "encodingDesc", "profileDesc", "revisionDesc",
             "titleStmt", "publicationStmt", "sourceDesc", "textClass":
            // Suppress — these are header elements, not document content.
            return nil

        // MARK: Unknown (forward compatibility)
        default:
            return .unknown(name: elementName, attributes: attributes, children: children)
        }
    }

    // MARK: - Reference Parsing

    /// Parses a `<ref target="...">` attribute value into its components.
    ///
    /// FRUS `target` attribute forms:
    ///   - `"#d42"` — reference to document `d42` in the same volume; `volumeId` is `nil`.
    ///   - `"frus1969-76v01#d42"` — cross-volume reference; `volumeId` is `"frus1969-76v01"`.
    ///   - `"https://..."` — external URL; `volumeId` is `nil`.
    ///
    /// Returns the original `target` string and the extracted `volumeId` (if present).
    static func parseRefTarget(_ target: String) -> (target: String, volumeId: String?) {
        guard !target.hasPrefix("#"), !target.hasPrefix("http") else {
            return (target, nil)
        }
        if let hashIndex = target.firstIndex(of: "#") {
            let volumeId = String(target[target.startIndex..<hashIndex])
            return (target, volumeId.isEmpty ? nil : volumeId)
        }
        return (target, nil)
    }
}

// MARK: - Parse Frame

private struct ParseFrame {
    let elementName: String
    let attributes: [String: String]
    var children: [FRUSASTNode] = []
    var textBuffer: String = ""
    /// Set to `true` when any `<div type="document">` or `<div type="editorialNote">`
    /// closes while this frame is on the stack, or when a transparent child frame
    /// with `hasChildDocuments = true` bubbles its children up. Used to prevent
    /// prose-only structural sections from being mistakenly promoted to quasi-documents
    /// when they also contain (direct or indirect) child document divs.
    var hasChildDocuments: Bool = false
    /// For a `<div>`: the page it begins on — the last `<pb>` before its first printed text
    /// (#1503). Set when it opens, and moved on by every break met before text reaches it
    /// (`TEIParserDelegate.divsAwaitingText`). `nil` for every other element. Only a document's
    /// and an editorial note's reach `FRUSDocumentAST.startPage` (#1503 review round 1).
    var startPage: PageNumber?
    /// For a `<div>`: how many divs the parse had opened before this one (#1510) — the order
    /// sections begin in. `-1` for every other element.
    var openIndex: Int = -1
    /// Set when a section the parser promotes closes inside this frame, directly or through
    /// transparent wrappers, or when a container left out of the index does (#1510). It makes a
    /// promotable section a container (`TEIParserDelegate.containerKindsLeftOut`).
    var holdsPromotedSection: Bool = false
    /// For each `.pageBreak` in `children`, in order, how many divs the parse had opened before that
    /// `<pb>` (#1510): which section begins after it. A break reaches `children` only from its own
    /// `<pb>` frame or spliced from a transparent child with that child's entries, so the two
    /// always line up.
    var directBreakOpenCounts: [Int] = []
    /// Where each `<div>` inside this element sits among `children`, in order (#1536): the range
    /// of what it passed up — a wrapper of no structural kind, a list, a prose section the index
    /// does not promote — or an empty range at the place of one that passed up nothing: a document,
    /// an editorial note, a section with a row of its own, a section left out. Everything outside
    /// the ranges was written directly inside this element.
    var childDivisionRanges: [Range<Int>] = []

    /// This element's own text (#1536): the children written directly inside it, in order, without
    /// what a `<div>` inside it passed up, and without the page breaks that close a stretch of
    /// them. A break with a division or nothing after it is the page the next division begins on,
    /// and nothing of this element's is printed after it; one with text of this element's after it
    /// is the page that text is on, and stays.
    var ownChildren: [FRUSASTNode] {
        var own: [FRUSASTNode] = []
        var next = 0
        for range in childDivisionRanges where range.lowerBound >= next {
            own.append(contentsOf: Self.withoutClosingBreaks(children[next..<range.lowerBound]))
            next = range.upperBound
        }
        own.append(contentsOf: Self.withoutClosingBreaks(children[next...]))
        return own
    }

    /// `stretch` without the page breaks it ends with.
    private static func withoutClosingBreaks(_ stretch: ArraySlice<FRUSASTNode>) -> ArraySlice<FRUSASTNode> {
        var stretch = stretch
        while case .pageBreak? = stretch.last { stretch.removeLast() }
        return stretch
    }
}

// MARK: - Person List Heuristics

/// Classifies a List-of-Persons entry as a real person vs. an artifact of the surrounding list prose.
///
/// Centralised so the index-time parser (`PersonsParserDelegate`) and the rollup consolidation read
/// path (`IndexingPipeline.consolidatePersonRollup`) apply identical rules. The cross-corpus People
/// browser surfaced parenthetical fragments — e.g. `(together with political, military and technical
/// advisers).` — that a parser-only filter could not retroactively remove from already-indexed
/// `persons` rows; consolidation now reuses this same predicate to purge them without a full reindex.
enum PersonListHeuristics {
    /// Matches a standalone page-number run — a pure-digit token or digit range ("532",
    /// "815–817", "62,") not adjacent to a letter or another digit. Real person names never
    /// contain standalone Arabic numerals (regnal numbers are roman), but back-of-book index
    /// entries mis-parsed as persons lists always do ("Churchill, 532"; "Identity 1, 2, etc.").
    /// Digit+letter ordinals like "2d"/"3d" are NOT matched (the trailing letter fails the
    /// lookahead).
    private static let pageNumberRunPattern = "(?<![\\p{L}0-9])[0-9]+([–—-][0-9]+)?(?![\\p{L}0-9])"

    /// Whether `name` looks like a biographical record rather than list-prose noise.
    ///
    /// Rejects, conservatively (it must never discard a real person):
    /// - empty or letterless strings;
    /// - back-of-book `See …` / `See also …` cross-reference redirects;
    /// - entries whose first meaningful character is an opening bracket (`(`, `[`, `{`) — a
    ///   parenthetical fragment lifted out of the prose;
    /// - (rollup v8, people-eval finding D) back-of-book *index* entries mis-parsed as a
    ///   persons list (the frus1941-43 artifact: 746 zero-mention rows): names containing a
    ///   standalone page-number run ("Churchill, 532", "Eden, 815–817", "Acheson, Dean G.,
    ///   Assistant Secretary of State, 62", subject headings ending in "…, 823–828"), names
    ///   with embedded newlines (multi-line index entries; the parser collapses whitespace in
    ///   real names at parse time), and names longer than 80 characters.
    ///
    /// A name that merely *contains* a parenthetical mid-string ("McKeown (MacEoin), Major General
    /// Sean") starts with a letter and is kept; transliterated names that legitimately open with an
    /// apostrophe or ʿayn are not bracket-led and are likewise kept; generational ordinals
    /// ("2d", "3d") and roman numerals are not page-number runs and are kept.
    ///
    /// Since index version 74 the parser does not read `frus1941-43`'s index at all: its
    /// `<list type="index">` opens no person (`PersonsParserDelegate.indexListDepth`), which the six
    /// names this rule let through ("Meetings", "Views on") showed a name test cannot do alone.
    static func isLikelyPersonName(_ name: String) -> Bool {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard n.contains(where: { $0.isLetter }) else { return false }
        if let first = n.first, first == "(" || first == "[" || first == "{" { return false }
        if n.count > 80 { return false }
        if n.rangeOfCharacter(from: .newlines) != nil { return false }
        if n.range(of: pageNumberRunPattern, options: .regularExpression) != nil { return false }
        let lower = n.lowercased()
        return !(lower.hasPrefix("see ") || lower.hasPrefix("see also "))
    }
}

// MARK: - Persons Parser Delegate

/// Minimal SAX delegate that extracts `PersonEntry` records from a FRUS volume.
///
/// Handles the common structures found across the corpus:
///
/// **`<listPerson>` structure** (modern FRUS, teiHeader or body):
/// ```xml
/// <listPerson>
///   <person xml:id="AlexanderHaig">
///     <persName>Haig, Alexander M.</persName>
///     <note>National Security Advisor</note>
///   </person>
/// </listPerson>
/// ```
///
/// **`<div>` list structure** (older FRUS, front or back matter):
/// ```xml
/// <div type="persons">
///   <list>
///     <item xml:id="AlexanderHaig">Haig, Alexander M.: National Security Advisor</item>
///   </list>
/// </div>
/// ```
///
/// The `<div>` type can be `"persons"`, `"persname"`, or `"listofpersons"` depending
/// on the volume era. All are treated identically.
/// Parses the volume's list of persons into `PersonEntry` values.
///
/// Version history:
///   … — see the file's other delegates for the earlier history
///   2026-08-07 — #740: `correspondents` accepted as a persons-list `xml:id`.
///   2026-09-13 — `correspondence` accepted too: `frus1873p1v2`'s spelling of the same list, which
///          #740 missed while describing both 1873 parts as using `correspondents`.
///          `currentDateIndexVersion` 50 → 51.
///   2026-08-07 — #741: only the OUTERMOST `<item>` is a person. A back-of-book
///          "Index of Persons" nests its sub-entries, so one person is a tree; every nested
///          `<item>` was being emitted as its own person and text accumulation swallowed the
///          whole subtree. Both fixes change parse output, so `currentDateIndexVersion` moved
///          36 → 37 in the same commit.
///   2026-09-23 — #1370: role and years. A year is removed from the role only as a trailing
///          ", 1943–1963" / " (1961–1966)" clause; "until"/"to"/"through"/"till"/"before" mark an
///          END year and "from"/"after"/"since" a start; dated ranges ("January 31, 1956–June 11,
///          1957") parse; a bracket is trimmed only when unpaired. `currentDateIndexVersion`
///          57 → 58.
///   2026-11-06 — no item of a `<list type="index">` is a person (``indexListDepth``):
///          `frus1941-43`'s Index of Persons gave six rows keyed by their text.
///          `currentDateIndexVersion` 73 → 74.
private final class PersonsParserDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {

    var entries: [PersonEntry] = []

    private var inPersonsSection = false
    private var inPersonElement = false
    private var currentId: String?
    private var currentName: String?
    private var textBuffer = ""
    private var elementDepth = 0
    private var personsSectionDepth = -1

    /// How many `<item>` elements are currently open inside the persons section (#741).
    ///
    /// A back-of-book "Index of Persons" nests its sub-entries, so one person's entry is a tree:
    ///
    /// ```xml
    /// <item>Arnold, Henry H., Lieutenant General…:
    ///   <list><item>Meetings:
    ///     <list><item>Casablanca Conference: Combined Chiefs of Staff, 536, 546…</item>
    /// ```
    ///
    /// Treating every `<item>` as a person turned `frus1941-43`'s 749-entry index into rows like
    /// "Casablanca Conference", "Meetings" and "Correspondence with" — sub-headings filed in the
    /// People browser as people. Only depth 1 is a person; deeper items are that person's page
    /// references.
    private var itemDepth = 0

    /// How many `<list>` elements are open *inside* the current person item (#741).
    ///
    /// Used to stop text accumulation at the first nested list: the person's name and role are the
    /// text **before** their sub-entries, and without this the description swallows every page
    /// reference in the subtree.
    private var nestedListDepth = 0

    /// The `itemDepth` at which the open person's `<item>` began, or `nil` when no person is open
    /// or the open person is a `<person>` element rather than an item (#1321).
    ///
    /// #741 fixed the person depth at a literal 1, which is right for a back-of-book index and
    /// wrong for the other shape FRUS prints: a list GROUPED BY INITIAL LETTER, where the depth-1
    /// item is a letter group that says nothing and the people are one level in. Depth is now
    /// relative to where the last person opened, so both shapes read correctly.
    private var personItemDepth: Int?

    /// Whether the open person's `<item>` has yielded any non-whitespace character data yet
    /// (#1321).
    ///
    /// This is what tells a letter GROUP from a person with sub-entries, and it has to be a flag
    /// rather than a look at `textBuffer`, because `</persName>` empties that buffer.
    private var personHasText = false

    /// The element depth of the `<list type="index">` being read, or `nil` outside one (index
    /// version 74).
    ///
    /// A back-of-book index of persons is not a list of persons, though the TEI gives
    /// `frus1941-43`'s "Index of Persons" a List of Persons' `xml:id`. Its 350 entries carry page
    /// references and no id, so nothing can link to them, and the six that passed
    /// `PersonListHeuristics` were stored as people keyed by their text: "Meetings:", "Views on:",
    /// "Gauss, Clarence E., Ambassador in China, 807n". No item inside such a list opens a person.
    /// It is the only `list type="index"` in a persons section of the 553 catalogue volumes
    /// (corpus `6170e4b32`). A list of that type inside a person already open is that person's
    /// sub-entries, which #741's rule reads as it always has.
    private var indexListDepth: Int?

    /// The `xml:id` values that name a volume's list of persons.
    ///
    /// The two 1873 parts each carry a real 57-entry editor list, headed "List of persons whose
    /// correspondence with or from the Department of State is contained in this volume", as a
    /// `<div type="section">` with no `subtype` — and they SPELL THE ID DIFFERENTLY:
    /// `frus1873p1v1` uses `correspondents` (#740) and `frus1873p1v2` uses `correspondence`.
    /// Re-measured 2026-09-13 over all 744 TEI files in the local corpus, which include the 553
    /// manifest volumes: each spelling occurs in exactly one file, so neither can match another
    /// volume's section. #740 added only the first while describing both
    /// parts as using it; the live index then held 57 persons rows for `frus1873p1v1` and none for
    /// `frus1873p1v2`, whose 454 mention rows joined nothing.
    private static let personsSectionIds: Set<String> = [
        "persons", "persname", "listofpersons", "correspondents", "correspondence"
    ]

    /// Returns `true` when the given element starts a persons section.
    ///
    /// FRUS TEI marks the persons section with `xml:id="persons"` on a
    /// `<div type="section">` element — NOT with `type="persons"`. Both
    /// patterns are accepted for forward compatibility.
    private static func isPersonsSection(elementName: String, attributes: [String: String]) -> Bool {
        if elementName == "listPerson" { return true }
        if elementName == "div" {
            // Primary pattern (all modern FRUS volumes): xml:id identifies the section.
            if personsSectionIds.contains(attributes["xml:id"]?.lowercased() ?? "") { return true }
            // Secondary pattern (some older or non-standard volumes): type attribute.
            return personsSectionIds.contains(attributes["type"]?.lowercased() ?? "")
        }
        return false
    }

    func parser(_ parser: XMLParser,
                didStartElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        elementDepth += 1
        if Self.isPersonsSection(elementName: elementName, attributes: attributeDict) {
            inPersonsSection = true
            personsSectionDepth = elementDepth
        }
        guard inPersonsSection else { return }
        // Index version 74: nothing inside an index of persons opens (``indexListDepth``).
        guard indexListDepth == nil else { return }

        if elementName == "list" && inPersonElement {
            // #1321: an `<item>` that reaches its first nested `<list>` without having said
            // anything is a letter GROUP, not a person. Demote it — the items inside it are the
            // people. An item that named someone first keeps #741's rule: its nested list holds
            // that person's page references, and capture stops here.
            if nestedListDepth == 0, !personHasText, personItemDepth != nil {
                inPersonElement = false
                personItemDepth = nil
                currentId = nil
                currentName = nil
                textBuffer = ""
            } else {
                nestedListDepth += 1
            }
        }
        // After the letter-group rule, so an index grouped by initial letter is read as one too.
        if elementName == "list", attributeDict["type"] == "index", !inPersonElement {
            indexListDepth = elementDepth
            return
        }
        if elementName == "item" && personsSectionDepth >= 0 { itemDepth += 1 }

        // The first item opened while no person is open is a person (#1321, replacing #741's
        // literal depth 1). A deeper item is a sub-entry of the person above it — unless that
        // person was demoted as a group, in which case no person is open and this item is one.
        if elementName == "person" || (elementName == "item" && personsSectionDepth >= 0
                                       && !inPersonElement) {
            inPersonElement = true
            personItemDepth = elementName == "item" ? itemDepth : nil
            personHasText = false
            nestedListDepth = 0
            // In FRUS TEI the item's xml:id is on the nested <persName>, not the <item>
            // itself. We initialise currentId to nil here and capture it in the
            // persName handler below; the <item>-level xml:id is also accepted as a
            // fallback for <listPerson> structures.
            currentId = attributeDict["xml:id"] ?? attributeDict["id"]
            currentName = nil
            textBuffer = ""
        }

        // FRUS TEI places the person xml:id on <persName> inside <item>:
        // <item><persName xml:id="p_AH1">Alphand, Herve</persName>,</hi> ...</item>
        if inPersonElement && elementName == "persName" {
            if let id = attributeDict["xml:id"] ?? attributeDict["id"] {
                currentId = id          // takes priority over any item-level id
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        // Stop at the first nested list (#741): everything past it is the person's page
        // references, not their name or role.
        guard inPersonElement, nestedListDepth == 0 else { return }
        // #1321: remember that this item said something, so the `<list>` handler can tell a person
        // with sub-entries from a letter group. `</persName>` empties `textBuffer`, so the buffer
        // itself cannot answer that question.
        if string.contains(where: { !$0.isWhitespace }) { personHasText = true }
        textBuffer += string
    }

    func parser(_ parser: XMLParser,
                didEndElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?) {
        defer { elementDepth -= 1 }
        guard inPersonsSection else { return }
        // Index version 74: inside an index of persons nothing opened, so nothing closes, until
        // the list itself does. The section's own end is never inside the list.
        if let depth = indexListDepth, elementDepth > personsSectionDepth {
            if elementName == "list", elementDepth == depth { indexListDepth = nil }
            return
        }
        if elementName == "persName" && currentName == nil {
            // Collapse interior whitespace (e.g. "Kissinger,\n  Henry A." → "Kissinger, Henry A.")
            // in addition to trimming edges. XML formatting wraps name content across lines in
            // some FRUS volumes; trimmingCharacters alone leaves embedded newlines/spaces in the
            // stored person name.
            currentName = textBuffer
                .components(separatedBy: .whitespacesAndNewlines)
                .filter { !$0.isEmpty }
                .joined(separator: " ")
            textBuffer = ""
        }
        if elementName == "list" && inPersonElement && nestedListDepth > 0 { nestedListDepth -= 1 }

        // Mirror of the start rule (#1321): the item that OPENED this person closes it, at
        // whatever depth that was. A literal depth 1 would never close a person inside a letter
        // group, and would close the group itself.
        let closesPerson = elementName == "person"
            || (elementName == "item" && personsSectionDepth >= 0 && inPersonElement
                && itemDepth == personItemDepth)
        if elementName == "item" && personsSectionDepth >= 0 { itemDepth = max(0, itemDepth - 1) }
        if closesPerson {
            let raw = textBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
            let id = currentId ?? raw
            if !id.isEmpty {
                // Two persons-list shapes appear across FRUS eras:
                //   Format A (modern, persName-wrapped): the name came from <persName>; `raw` is the
                //     trailing role text after </persName> (e.g. ", Assistant to the President…")
                //     that earlier versions discarded.
                //   Format B (older, colon-delimited): a single text run "Name: role".
                let name: String
                let descRaw: String?
                if let cn = currentName {
                    name = cn
                    descRaw = Self.cleanTrailingText(raw)
                } else {
                    let parts = raw.components(separatedBy: ":")
                    // Collapse interior whitespace, matching the persName (Format A) handling
                    // above: hard-wrapped TEI item text otherwise leaves embedded newlines in
                    // the stored name, which `PersonListHeuristics` (rollup v8) would reject
                    // as a back-of-book index artifact.
                    name = (parts.first ?? raw)
                        .components(separatedBy: .whitespacesAndNewlines)
                        .filter { !$0.isEmpty }
                        .joined(separator: " ")
                    descRaw = parts.count > 1
                        ? Self.cleanTrailingText(parts[1...].joined(separator: ":"))
                        : nil
                }
                if !name.isEmpty, PersonListHeuristics.isLikelyPersonName(name) {
                    let (role, startYear, endYear) = Self.extractRoleAndYears(from: descRaw)
                    entries.append(PersonEntry(
                        ref: id, name: name, description: descRaw,
                        role: role, startYear: startYear, endYear: endYear
                    ))
                }
            }
            inPersonElement = false
            personItemDepth = nil
            personHasText = false
            nestedListDepth = 0
            currentId = nil
            currentName = nil
            textBuffer = ""
        }
        // Use <= because elementDepth still equals personsSectionDepth at the
        // start of didEndElement (before the defer runs). This clears the section
        // flag when the persons <div> itself closes, preventing sibling elements
        // (e.g. <div type="terms">) from being captured as person entries.
        if elementDepth <= personsSectionDepth {
            inPersonsSection = false
            personsSectionDepth = -1
            // Defensive only: on XML well-formed enough for `XMLParser` to accept, every `<item>`
            // and `<list>` opened inside the section has already closed, so both counters are
            // zero here. Kept so a malformed volume cannot carry depth into a second persons
            // section. Mutation-testing correctly reports removing these two lines as an
            // equivalent mutant.
            itemDepth = 0
            nestedListDepth = 0
            // #1321: a person left open by a malformed section must not survive into the next
            // one. `inPersonElement` was already reset here only by accident of the old depth
            // rule; now that a person can be open at any depth, reset it explicitly.
            inPersonElement = false
            personItemDepth = nil
            personHasText = false
            // Index version 74: likewise an index list a malformed section left open.
            indexListDepth = nil
        }
    }

    // MARK: - Role / year extraction (person rollup Phase 1; #1370)

    /// Cleans a descriptive fragment: trims whitespace and strips the separators left at either end
    /// by "</persName>, role", and a trailing period. Returns `nil` when nothing with a letter
    /// remains (e.g. "(1923–1990)").
    ///
    /// A bracket is stripped only when it has no partner (#1370). The old rule treated `(` and `)` as
    /// separators at both ends, so a description ending "…(Resigned June 1, 1873.)" or beginning
    /// "(Tommy), U.S. Ambassador…" lost one half of the pair — 1,889 descriptions over the manifest
    /// volumes — and a role cut to "Representative (R–Minnesota" lost its closing half too.
    static func cleanTrailingText(_ s: String) -> String? {
        var t = Substring(s.trimmingCharacters(in: .whitespacesAndNewlines))
        let separators: Set<Character> = [",", ":", ";", "–", "—", "-", "."]
        func count(_ c: Character) -> Int { t.reduce(0) { $1 == c ? $0 + 1 : $0 } }
        while let f = t.first {
            let unpaired = (f == "(" && count("(") > count(")")) || (f == "[" && count("[") > count("]"))
            guard separators.contains(f) || f.isWhitespace || f == ")" || f == "]" || unpaired else { break }
            t.removeFirst()
        }
        while let l = t.last {
            let unpaired = (l == ")" && count(")") > count("(")) || (l == "]" && count("]") > count("["))
            guard separators.contains(l) || l.isWhitespace || l == "(" || l == "[" || unpaired else { break }
            t.removeLast()
        }
        let result = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard result.contains(where: { $0.isLetter }) else { return nil }
        return result
    }

    /// A month as the lists print one: spelled out, or abbreviated with or without a stop.
    private static let monthPattern =
        #"(?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|June?|July?|Aug(?:ust)?|Sept?(?:ember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)"#
    /// A month and, optionally, its day, as it stands before a year: "June 5, ", "Aug. ", "Dec. 11, "
    /// — and as some lists print one without its space: "June1959", "April 17,1956" (#1370 review:
    /// seven entries in six volumes read such an end year as a start because the pattern wanted the
    /// space).
    ///
    /// A month may also carry a comma before its year with no day between: "until January, 1953",
    /// "from October, 1955" (index version 66). The pattern took a comma only after a day, so a cue
    /// word before such a month was not read and an end year was stored as a start.
    private static let monthDayPattern = "(?:" + monthPattern + #"\.?,?\s*(?:\d{1,2}(?:st|nd|rd|th)?,?\s*)?)"#
    /// What may stand between a cue word and its date without changing what the cue says: "until
    /// mid-1969", "until summer 1954", "through spring 1959", "until the winter of 1959", "until the
    /// end of 1953" (#1370 review: 47 entries in 27 volumes put a season or "the end of" there, and
    /// 36 of them read the year as a start).
    ///
    /// "the" is allowed only in "the <season or noun> of": "until the winter of 1959", "until the end
    /// of 1953". Alone it would make "to" a cue in "member, U.S. Delegation to the 1980 United
    /// Nations World Conference on Women", and three such delegates would read a conference year as
    /// the year they left; without the "of" it would do the same to "Delegate to the Spring 1975
    /// session of the Commission". "end", "beginning" and "middle" need "the … of" for the same
    /// reason; a bare season ("until summer 1954") does not.
    private static let cueQualifierPattern = #"(?:the\s+(?:(?:early|mid|late)[\s-]+)?"#
        + #"(?:spring|summer|fall|autumn|winter|end|beginning|middle)\s+of\s+|"#
        + #"(?:(?:early|mid|late)[\s-]+)?(?:spring|summer|fall|autumn|winter)\s+(?:of\s+)?|"#
        + #"(?:early|mid|late)[\s-]+)?"#

    /// A span with both ends: "1943–1963", "1947–49", "1969–present", and — the shape the old
    /// digits-only pattern missed — "January 31, 1956–June 11, 1957". Groups: 1 start; 2 a dated
    /// end's year; 3 a four-digit end; 4 a two-digit end; 5 an open end.
    private static let yearRangeRegex = try? NSRegularExpression(
        pattern: #"(?<!\d)(\d{4})\s*[–—-]\s*(?:"# + monthDayPattern
            + #"(\d{4})(?!\d)|(\d{4})(?!\d)|(\d{2})(?!\d)|(present|pres\b\.?))"#,
        options: [.caseInsensitive])
    /// Any four-digit number; `boundedYear` decides whether it is a year.
    private static let yearRegex = try? NSRegularExpression(pattern: #"(?<!\d)(\d{4})(?!\d)"#)
    /// The word that decides what a single year means, when it stands directly before the year or
    /// before the year's month and day, a season or a qualifier: "until June 5, 1953", "from 1916",
    /// "prior to Dec. 11, 1916", "until the end of 1956".
    private static let cueRegex = try? NSRegularExpression(
        pattern: #"\b(until|till|to|through|thru|before|from|after|since)\s+"# + cueQualifierPattern
            + monthDayPattern + "?$",
        options: [.caseInsensitive])
    /// Cue words that mark the year someone LEFT. Every other cue, and no cue, marks a year they
    /// were there.
    private static let endCues: Set<String> = ["until", "till", "to", "through", "thru", "before"]
    /// One clause that opens with "from" and closes with an end cue around a single year — "from
    /// January 31 until August 25, 1961", "from February 16 to June 11, 1965". The year carries both
    /// cues, so it is both ends.
    private static let fromUntilOneYearRegex = try? NSRegularExpression(
        pattern: #"\bfrom\s+(?:(?:early|mid|late)[\s-]+)?"# + monthPattern
            + #"\.?(?:\s+\d{1,2}(?:st|nd|rd|th)?)?,?\s+(?:until|till|to|through|thru)\s+"#
            + cueQualifierPattern
            + monthDayPattern + "?$",
        options: [.caseInsensitive])
    /// "until" and another event before the date it gives — "until his resignation on April 22,
    /// 1959", "until his defection in January 1951", "until country renamed in October 1964", "until
    /// deposed in a coup on September 11, 1973": the year the post ended, like "until April 22, 1959"
    /// (#1370's left-open item, folded into #1510's lane). One to six words of letters, with no digit
    /// and no clause break, then "in" or "on", then the date as `cueRegex` reads one. Only "until" and
    /// "till": "to" with words before an "in" is a delegate's conference ("Delegation to the
    /// Conference on Disarmament in 1962"), and "before" runs into the next post ("before joining
    /// the Department in 1950"). A death after the cue is `lifeEventCueRegex`'s, which is read first.
    private static let endEventCueRegex = try? NSRegularExpression(
        pattern: #"\b(?:until|till)\s+(?:[A-Za-z’'-]+\s+){1,6}?(?:in|on)\s+"# + cueQualifierPattern
            + monthDayPattern + "?$",
        options: [.caseInsensitive])
    /// The words that end a life rather than a post.
    private static let lifeEventWords = "died|killed|assassinated|murdered|executed|death|shot|hanged|suicide"
    /// The nouns a list writes for that end after a cue word: "until his assassination on July 14,
    /// 1958", "until his murder on February 14, 1979" (#1370 review: 24 entries in 20 volumes, 11
    /// of which read the year as a start because nothing else in them names one).
    private static let lifeEventCueNouns = "assassination|murder|execution"
    /// What may stand between such a word and its year: a place or a manner — "assassinated in
    /// Nicosia, Cyprus, August 1974", "died in a plane crash in 1976" — holding no digit and no
    /// clause break, then a month and day, or a day after a month the source misspells ("died
    /// Novembver 22, 1954"). The 60 characters are counted in the collapsed text
    /// (`extractRoleAndYears(from:)`), so a clause the volume wraps across a line is not longer for
    /// its indentation.
    private static let lifeEventTail = #"\b[^\d;()]{0,60}?(?:\d{1,2}(?:st|nd|rd|th)?,?\s*)?$"#
    /// A cue word that runs into a life event — "until his death on November 22, 1963", "until
    /// assassinated on January 2, 1955", "until he was kidnapped and assassinated at post on April 5,
    /// 1970", "after the death of Ho Chi Minh on September 3, 1969". The cue decides, as it does
    /// before a date; group 1 is the cue.
    private static let lifeEventCueRegex = try? NSRegularExpression(
        pattern: #"\b(until|till|before|after|since)\s+(?:(?:the|his|her)\s+|(?:he|she)\s+(?:was\s+)?)?"#
            + #"(?:[a-z]+\s+and\s+)?(?:"# + lifeEventWords + "|" + lifeEventCueNouns + ")" + lifeEventTail,
        options: [.caseInsensitive])
    /// A year a life event introduces with no cue word — "(died 1896)", "assassinated March 24,
    /// 1860", "shot, January 1937", "followed by execution on August 24, 1936". Such a year is when
    /// the person died, not a year they held a post.
    ///
    /// Of the nouns only "execution" counts here, and only as "execution on" or "execution in" — an
    /// office is also an execution ("Chief, Budget Execution Division, from 1952", which the corpus
    /// prints), and so is carrying out a plan. With no "until his" before it, "murder" names
    /// someone else's death — "indicted for the murder of Orlando Letelier in August 1978" is the
    /// year two Chilean officers were indicted, a year of their own record — and so would
    /// "assassination".
    private static let lifeEventRegex = try? NSRegularExpression(
        pattern: #"\b(?:"# + lifeEventWords + #"|execution(?=\s+(?:on|in)\b))"# + lifeEventTail,
        options: [.caseInsensitive])

    /// A trailing run of clauses that are nothing but year spans: ", 1962", ", 1943–1963",
    /// ", 1947–49", ", 1922–24, 1926–27" — a run comes off whole, never its last span alone.
    private static let trailingCommaYearsRegex = try? NSRegularExpression(
        pattern: #"(?:,\s*\d{4}(?:\s*[–—-]\s*(?:\d{4}|\d{2}|present|pres\.?))?(?!\d))+\s*$"#,
        options: [.caseInsensitive])
    /// The same, in parentheses: " (1961–1966)".
    private static let trailingParenYearsRegex = try? NSRegularExpression(
        pattern: #"\s*\(\s*\d{4}(?:\s*[–—-]\s*(?:\d{4}|\d{2}|present|pres\.?))?\s*\)\s*$"#,
        options: [.caseInsensitive])
    /// A month, and optionally its day, ending the text before a ", YYYY" — which makes the comma
    /// the date's own ("until January 3, 1979") rather than the start of a year clause.
    private static let monthDayAtEndRegex = try? NSRegularExpression(
        pattern: #"\b"# + monthPattern + #"\.?(?:\s+\d{1,2}(?:st|nd|rd|th)?)?\s*$"#,
        options: [.caseInsensitive])
    /// A day ending the text before a ", YYYY", whatever stands before it: a day range ("July 5–15,
    /// 1914"), a day after a cue ("from April 21 until 28, 1975") or after a month the source
    /// misspells ("from Ocobter 1, 1952"). Such a comma is the date's own too.
    private static let dayAtEndRegex = try? NSRegularExpression(
        pattern: #"(?<!\d)\d{1,2}(?:st|nd|rd|th|d)?\s*$"#)

    /// Splits descriptive text into a role title and an active-year range (#1370).
    ///
    /// **The role is the description, less a trailing year clause and nothing else.** Only a clause
    /// that is all year span comes off — ", 1943–1963" or " (1961–1966)" — because that is the one
    /// place removing a year leaves a sentence behind. A year inside the sentence stays where the
    /// volume printed it: the old rule deleted the first year it found wherever it sat and trimmed
    /// only the two ends, which left "…until June 5, ; thereafter Consul General at Barcelona".
    ///
    /// **The years are read by the words in front of them** (`yearSpan(in:)`), so "until January 3,
    /// 1979" is the year Abourezk LEFT the Senate, not the year he began.
    ///
    /// **Both are read from the text as the list prints it, less its line breaks.** A volume wraps an
    /// entry across indented source lines, and `PersonEntry` collapses that whitespace only when it
    /// stores the description — after this has run. Read raw, "died in\n<32 spaces>helicopter
    /// accident during the 1972" was too long for the life-event rule's 60 characters, so Vann's span
    /// ran to his death year, and two assassinations wrapped the same way became start years
    /// (#1370 review). The role is cut from the same collapsed copy; `PersonEntry` collapses it
    /// again, which changes nothing.
    static func extractRoleAndYears(from text: String?) -> (role: String?, startYear: Int?, endYear: Int?) {
        guard let text, !text.isEmpty else { return (nil, nil, nil) }
        let flat = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        guard !flat.isEmpty else { return (nil, nil, nil) }
        let span = Self.yearSpan(in: flat)
        return (Self.roleRemovingTrailingYears(from: flat), span.start, span.end)
    }

    /// The description less a trailing clause that is only a year span; the whole description
    /// otherwise. See `extractRoleAndYears(from:)`.
    ///
    /// A ", YYYY" is a year clause only when what precedes it is not a date missing its year: a
    /// month, or a month and day ("until January 3, 1979"), or any other day ("July 5–15, 1914",
    /// "until 28, 1975"). Cutting there would leave a role ending on a day — the debris #1370
    /// removes. A number that is not a day ("Committee of 24, 1972") is kept whole with it.
    static func roleRemovingTrailingYears(from text: String) -> String? {
        let ns = text as NSString
        let full = NSRange(location: 0, length: ns.length)
        if let m = Self.trailingCommaYearsRegex?.firstMatch(in: text, range: full) {
            let before = ns.substring(to: m.range.location)
            let beforeRange = NSRange(location: 0, length: (before as NSString).length)
            let isDate = Self.monthDayAtEndRegex?.firstMatch(in: before, range: beforeRange) != nil
                || Self.dayAtEndRegex?.firstMatch(in: before, range: beforeRange) != nil
            if !isDate { return Self.cleanTrailingText(before) }
        }
        if let m = Self.trailingParenYearsRegex?.firstMatch(in: text, range: full) {
            return Self.cleanTrailingText(ns.substring(to: m.range.location))
        }
        return Self.cleanTrailingText(text)
    }

    /// The active years a description names, read by the words in front of them (#1370).
    ///
    /// A range gives both ends. A single year is an END when the word before it (or before its month
    /// and day, printed with or without a space, or a season or "the end of") is "until", "till",
    /// "to", "through", "thru" or "before" — "prior to" included — and a START otherwise, cue or none,
    /// as a bare year always was. One clause that opens with "from" and closes with an end cue around
    /// a single year ("from January 31 until August 25, 1961") gives that year as both ends. "until"
    /// with another event before the date — "until his resignation on April 22, 1959", "until
    /// overthrown on January 25, 1971" — is an end too (`endEventCueRegex`, index v63).
    ///
    /// **A death is not a post.** "until his death on November 22, 1963", "until assassinated on
    /// January 2, 1955", "until his assassination on July 14, 1958" are ends like any "until"; "after
    /// the death of Ho Chi Minh on September 3, 1969" is a start like any "after". A year a life event
    /// introduces with NO cue — "(died 1896)", "assassinated March 24, 1860", "shot, January 1937",
    /// "followed by execution on August 24, 1936" — is left out of the span altogether: it is when
    /// the person died, and reading it as a start put Nobel's death year before a 1945 volume.
    ///
    /// **The span runs from the earliest to the latest year the description names as a post.** Two
    /// clauses about two posts can put an end before a start — "until May 7, 1956; Ambassador to
    /// Canada from May 23, 1956" — or a later post after the last "until" — "from 1964 until 1967;
    /// Secretary of State-designate from December 3, 1976" — and taking the earliest start and the
    /// latest END dropped that post (593 entries) or inverted the span. So whenever the description
    /// names two or more distinct years, the span is their minimum and maximum; a single year keeps
    /// its cue's end. A range written backwards keeps its start and drops its end, and a two-digit
    /// end is grafted onto the start's century only when that does not put it earlier.
    static func yearSpan(in text: String) -> (start: Int?, end: Int?) {
        guard let rangeRe = Self.yearRangeRegex, let yearRe = Self.yearRegex, let cueRe = Self.cueRegex,
              let lifeCueRe = Self.lifeEventCueRegex, let lifeRe = Self.lifeEventRegex,
              let fromUntilRe = Self.fromUntilOneYearRegex, let endEventRe = Self.endEventCueRegex else {
            return (nil, nil)
        }
        let ns = text as NSString
        let full = NSRange(location: 0, length: ns.length)
        func boundedYear(_ s: String) -> Int? {
            guard let y = Int(s), y >= 1700, y <= 2099 else { return nil }
            return y
        }
        func group(_ m: NSTextCheckingResult, _ i: Int) -> String? {
            let r = m.range(at: i)
            return r.location == NSNotFound ? nil : ns.substring(with: r)
        }
        var starts: [Int] = []
        var ends: [Int] = []
        var ranges: [NSRange] = []
        for m in rangeRe.matches(in: text, range: full) {
            guard let start = group(m, 1).flatMap(boundedYear) else { continue }
            var end: Int?
            if let four = group(m, 2) ?? group(m, 3) {
                end = boundedYear(four)
            } else if let two = group(m, 4).flatMap({ Int($0) }) {
                // "1973–77" → 1977: graft the start's century.
                end = boundedYear(String(format: "%02d%02d", start / 100, two))
            }
            if let e = end, e < start { end = nil }
            starts.append(start)
            if let end { ends.append(end) }
            ranges.append(m.range)
        }
        for m in yearRe.matches(in: text, range: full) {
            let r = m.range(at: 1)
            guard !ranges.contains(where: { NSLocationInRange(r.location, $0) }),
                  let year = boundedYear(ns.substring(with: r)) else { continue }
            let before = ns.substring(to: r.location)
            let beforeNS = before as NSString
            let beforeRange = NSRange(location: 0, length: beforeNS.length)
            if let life = lifeCueRe.firstMatch(in: before, range: beforeRange) {
                let cue = beforeNS.substring(with: life.range(at: 1)).lowercased()
                if Self.endCues.contains(cue) { ends.append(year) } else { starts.append(year) }
                continue
            }
            if lifeRe.firstMatch(in: before, range: beforeRange) != nil { continue }
            if fromUntilRe.firstMatch(in: before, range: beforeRange) != nil {
                starts.append(year)
                ends.append(year)
                continue
            }
            let cue = cueRe.firstMatch(in: before, range: beforeRange)
                .map { beforeNS.substring(with: $0.range(at: 1)).lowercased() }
            if let cue, Self.endCues.contains(cue) {
                ends.append(year)
            } else if cue == nil, endEventRe.firstMatch(in: before, range: beforeRange) != nil {
                // "until his resignation on April 22, 1959": the end of the post, as "until" is.
                ends.append(year)
            } else {
                starts.append(year)
            }
        }
        let named = starts + ends
        guard let first = named.min(), let last = named.max() else { return (nil, nil) }
        if first != last { return (first, last) }
        return (starts.contains(first) ? first : nil, ends.contains(first) ? first : nil)
    }
}

// MARK: - Terms Parser Delegate

/// Minimal SAX delegate that extracts `GlossEntry` records from a FRUS volume.
///
/// Handles the `<div type="terms">` structure:
///   `<list><item xml:id="t1"><term>Abbr.</term>: definition text</item></list>`
///
/// An item that lists two spellings or more, each a `<term xml:id>` (decision 189, index version
/// 76), gives each its own entry under its own id, each with the definition printed after the last:
/// `HAD or HD, Henry A. Dunlap` is `HAD` and `HD`, both *Henry A. Dunlap*. Until then the item gave
/// one entry, under its last id with its first word, and a link to any other spelling found none.
private final class TermsParserDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {

    var entries: [GlossEntry] = []

    private var inTermsSection = false
    private var inItem = false
    private var currentId: String?
    private var currentTerm: String?
    private var textBuffer = ""
    private var elementDepth = 0
    private var termsSectionDepth = -1
    /// Each `<term xml:id>` of the current item with its own text, in order (decision 189).
    private var itemTerms: [(id: String, text: String)] = []
    /// The text of the `<term>` being read, while one is open.
    private var termText: String?
    /// The `xml:id` of the `<term>` being read, when it has one.
    private var termId: String?
    /// The item's text since its last `</term>`: the definition, where it lists two spellings.
    private var tailBuffer = ""

    func parser(_ parser: XMLParser,
                didStartElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        elementDepth += 1
        // FRUS TEI marks the terms/abbreviations section with xml:id="terms" on a
        // <div type="section"> — NOT with type="terms". Both patterns accepted.
        if elementName == "div" {
            // Primary pattern (all modern FRUS volumes): xml:id identifies the section.
            let xmlId = attributeDict["xml:id"]?.lowercased() ?? ""
            if xmlId == "terms" || xmlId == "abbreviations" || xmlId == "listofabbreviations" {
                inTermsSection = true
                termsSectionDepth = elementDepth
            } else {
                // Secondary pattern: type attribute (older/non-standard volumes).
                let type = attributeDict["type"]?.lowercased() ?? ""
                if type == "terms" || type == "abbreviations" || type == "listofabbreviations" {
                    inTermsSection = true
                    termsSectionDepth = elementDepth
                }
            }
        } else if elementName == "listBibl" && !inTermsSection {
            inTermsSection = true
            termsSectionDepth = elementDepth
        }
        guard inTermsSection else { return }
        if elementName == "item" {
            inItem = true
            // In FRUS TEI the term xml:id is on the nested <term> element, not <item>.
            // Initialise to nil here; it is captured below in the <term> handler.
            currentId = attributeDict["xml:id"] ?? attributeDict["id"]
            currentTerm = nil
            textBuffer = ""
            itemTerms = []
            tailBuffer = ""
            termText = nil
            termId = nil
        }
        // FRUS TEI: <item><term xml:id="t_A1">A</term>, airgram</item>
        // Capture the xml:id from <term> inside an item — this is the canonical id.
        if inItem && elementName == "term" {
            if let id = attributeDict["xml:id"] ?? attributeDict["id"] {
                currentId = id
            }
            termText = ""
            termId = attributeDict["xml:id"] ?? attributeDict["id"]
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inItem else { return }
        textBuffer += string
        tailBuffer += string
        if termText != nil { termText? += string }
    }

    func parser(_ parser: XMLParser,
                didEndElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?) {
        defer { elementDepth -= 1 }
        guard inTermsSection else { return }
        if elementName == "term" && currentTerm == nil {
            // Folded (index version 66): the source wraps a long term across lines, and the break
            // and its indentation were stored inside the term (198 terms in a full index at 65).
            currentTerm = textBuffer.normalizedWhitespace
            textBuffer = ""
        }
        if elementName == "term" && inItem {
            if let id = termId, let text = termText { itemTerms.append((id, text)) }
            termText = nil
            termId = nil
            tailBuffer = ""
        }
        if elementName == "item" && itemTerms.count > 1 {
            // Decision 189: one entry per spelling, each with the definition after the last.
            let definition = Self.definition(after: tailBuffer)
            for (id, text) in itemTerms {
                let word = Self.spelling(text)
                if !word.isEmpty {
                    entries.append(GlossEntry(ref: id, term: word, definition: definition))
                }
            }
        } else if elementName == "item" {
            let raw = textBuffer.trimmingCharacters(in: .whitespacesAndNewlines)
            let id = currentId ?? (currentTerm ?? raw)
            if !id.isEmpty {
                let term: String
                let def: String?
                if let captured = currentTerm {
                    // Canonical FRUS shape: <item><term xml:id="t_POL1">POL</term>,
                    // petroleum, oil, lubricants</item> — after </term> resets the
                    // buffer, everything left in `raw` IS the definition, prefixed
                    // by separator punctuation. The previous code split `raw` on
                    // ":" (a separator FRUS never uses here), so every definition
                    // in the corpus was discarded (Session 162 link audit: all 214
                    // terms of frus1964-68v19 carried NULL definitions).
                    term = captured
                    let separators = CharacterSet(charactersIn: ",;:—–-")
                        .union(.whitespacesAndNewlines)
                    // Folded as the term is: 49,517 of 66,203 stored definitions held the
                    // source's line break (#1582's contributing cause; the lookup folds too).
                    let trimmedDef = raw.trimmingCharacters(in: separators).normalizedWhitespace
                    def = trimmedDef.isEmpty ? nil : trimmedDef
                } else {
                    // Fallback shape without a nested <term>: "TERM: definition".
                    let parts = raw.components(separatedBy: ":")
                    term = parts.first?.normalizedWhitespace ?? raw.normalizedWhitespace
                    let joined = parts.count > 1
                        ? parts[1...].joined(separator: ":").normalizedWhitespace
                        : ""
                    def = joined.isEmpty ? nil : joined
                }
                if !term.isEmpty {
                    entries.append(GlossEntry(ref: id, term: term, definition: def))
                }
            }
        }
        if elementName == "item" {
            inItem = false
            currentId = nil
            currentTerm = nil
            textBuffer = ""
            itemTerms = []
            tailBuffer = ""
            termText = nil
            termId = nil
        }
        if elementDepth <= termsSectionDepth {
            inTermsSection = false
            termsSectionDepth = -1
        }
    }

    /// One spelling's word, where an item lists two or more (decision 189): its text with the space
    /// folded, a comma, semicolon or colon the list printed inside the term taken off its end
    /// (`G–1,`), and parentheses around the whole of it taken off (`(Masjumi)`). A dash is kept,
    /// since a spelling can begin with one (`–2`, after `G–1,`).
    static func spelling(_ text: String) -> String {
        var word = text.normalizedWhitespace
        while let last = word.last, last == "," || last == ";" || last == ":" || last.isWhitespace {
            word.removeLast()
        }
        if word.count > 2, word.hasPrefix("("), word.hasSuffix(")") {
            word = String(word.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
        }
        return word
    }

    /// The definition of an item that lists two spellings or more (decision 189): its text after
    /// the last, with the space folded, the punctuation that joins it to the spellings taken off its
    /// start (a closing parenthesis among it, as in `BMM (or BMMG,) British Military Mission`), and
    /// off its end the separators the one-spelling rule trims. `nil` when nothing is left.
    static func definition(after tail: String) -> String? {
        let lead = CharacterSet(charactersIn: ",;:—–-)").union(.whitespacesAndNewlines)
        let trail = CharacterSet(charactersIn: ",;:—–-").union(.whitespacesAndNewlines)
        let folded = tail.normalizedWhitespace
        guard let start = folded.firstIndex(where: { !$0.unicodeScalars.allSatisfy(lead.contains) }),
              let end = folded.lastIndex(where: { !$0.unicodeScalars.allSatisfy(trail.contains) }),
              start <= end else { return nil }
        return String(folded[start...end])
    }
}

// MARK: - Composite Full-Volume Delegate

/// Composite `XMLParserDelegate` that forwards every SAX event to three
/// sub-delegates simultaneously, enabling a single `XMLParser` pass to
/// produce documents, persons, and terms.
///
/// ## Safety
/// - `PersonsParserDelegate` and `TermsParserDelegate` both guard all
///   mutations on `inPersonsSection` / `inTermsSection`; events outside
///   those sections are no-ops, so forwarding unconditionally is safe.
/// - `TEIParserDelegate(targetDocumentId: nil)` treats `<div type="persons">`
///   and `<div type="terms">` as unrecognised div types (not "document" or
///   "editorialNote") and skips their content — no spurious `FRUSDocumentAST`
///   entries are produced from front-matter material.
/// - `foundIgnorableWhitespace` is forwarded only to `teiDelegate` because
///   the other two delegates don't implement it.
private final class FullVolumeParserDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {

    let teiDelegate:     TEIParserDelegate     = TEIParserDelegate(targetDocumentId: nil)
    let personsDelegate: PersonsParserDelegate = PersonsParserDelegate()
    let termsDelegate:   TermsParserDelegate   = TermsParserDelegate()
    let sourcesDelegate: SourcesParserDelegate = SourcesParserDelegate()
    let structureDelegate: VolumeStructureParserDelegate = VolumeStructureParserDelegate()

    // MARK: - XMLParserDelegate Forwarding

    func parser(_ parser: XMLParser,
                didStartElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        teiDelegate    .parser(parser, didStartElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName, attributes: attributeDict)
        personsDelegate.parser(parser, didStartElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName, attributes: attributeDict)
        termsDelegate  .parser(parser, didStartElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName, attributes: attributeDict)
        sourcesDelegate.parser(parser, didStartElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName, attributes: attributeDict)
        structureDelegate.parser(parser, didStartElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName, attributes: attributeDict)
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        teiDelegate    .parser(parser, foundCharacters: string)
        personsDelegate.parser(parser, foundCharacters: string)
        termsDelegate  .parser(parser, foundCharacters: string)
        sourcesDelegate.parser(parser, foundCharacters: string)
        structureDelegate.parser(parser, foundCharacters: string)
    }

    func parser(_ parser: XMLParser, foundIgnorableWhitespace whitespaceString: String) {
        // Only TEIParserDelegate implements foundIgnorableWhitespace.
        teiDelegate.parser(parser, foundIgnorableWhitespace: whitespaceString)
    }

    func parser(_ parser: XMLParser,
                didEndElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?) {
        teiDelegate    .parser(parser, didEndElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName)
        personsDelegate.parser(parser, didEndElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName)
        termsDelegate  .parser(parser, didEndElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName)
        sourcesDelegate.parser(parser, didEndElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName)
        structureDelegate.parser(parser, didEndElement: elementName, namespaceURI: namespaceURI, qualifiedName: qName)
    }

    func parser(_ parser: XMLParser, parseErrorOccurred parseError: Error) {
        teiDelegate.parser(parser, parseErrorOccurred: parseError)
    }
}

// MARK: - Sources Parser Delegate

/// Minimal SAX delegate that extracts source-list entries from a FRUS volume's
/// front-matter `<div type="sources">`, `<div type="listofworks">`, or similar section.
///
/// FRUS front-matter source lists have a hierarchical structure:
/// ```xml
/// <div type="sources">
///   <list>
///     <item>National Archives and Records Administration, College Park, Maryland</item>
///     <item>  Record Group 59, General Records of the Department of State</item>
///     <item>    Central Files</item>
///     <item>    Lot Files</item>
///     <item>      Lot 64 D 199, Records of the Policy Planning Staff</item>
///   </list>
/// </div>
/// ```
///
/// Each `<item>` becomes a `VolumeSourceEntry`. Repository, record-group, and
/// presidential-library identity live on parent headings in this outline, so children
/// **inherit** them at parse time via a walk up the open-item stack (the parent's own
/// text always precedes its child `<list>` in document order, so it is fully
/// accumulated by the time any child closes). Inherited values are stored in the same
/// row columns as own values — they are archival match keys, and a child of a
/// "Record Group 59" heading identifies exactly the same records as a row stating
/// RG 59 itself (display renders `rawText` only, so no distinction is ever needed).
///
/// Published-works entries are marked `kind == .bibliography` (books and periodicals,
/// not archival collections) and carry no extracted keys. Three things mark them:
/// - a **heading inside an ordinary sources div**, `Published Sources` or another wording of it, printed
///   as a paragraph or as an item. `CollectionKeying.PublishedSourcesPart` holds the rule, which the two
///   generators' extractors follow too (decision 1154): the wordings, the four places the heading is
///   printed (193 volumes), and where the part ends;
/// - a **whole `<div subtype="sources">` section headed** `Published sources`
///   (frus1969-76v34/v36, where the books are `<p rend="flushleft">` paragraphs);
/// - a `<div type="listofworks">` section (no volume in the current 694-volume
///   mirror uses this encoding, but it is the canonical TEI name for the section,
///   so the detection is kept as the contract for future volumes).
private final class SourcesParserDelegate: NSObject, XMLParserDelegate, @unchecked Sendable {

    /// Flat, document-order (pre-order) rows: the narrative `.prose` paragraphs first, then
    /// the archival-collection `.item` outline (parents before their children).
    var entries: [VolumeSourceEntry] = []

    private var inSourcesSection = false
    private var elementDepth = 0
    private var sectionDepth = -1

    /// Whether this section emitted any `<item>` row. Decides, at section close, whether
    /// its `<p rend="flushleft">` paragraphs are the collection outline (#668).
    private var sawItemRow = false

    /// Orders of the prose rows this section produced from a `<p rend="flushleft">`.
    private var flushLeftOrders: Set<Int> = []

    /// Whether the paragraph currently open carries `rend="flushleft"`.
    private var proseIsFlushLeft = false

    /// Whether the current section is entirely a published-works bibliography: a
    /// `listofworks` div, or a sources div whose `<head>` is a published-sources
    /// title (`Published sources` — frus1969-76v34/v36). Every row in such a
    /// section is marked `kind == .bibliography` so display and matching can
    /// exclude it without losing the data.
    private var sectionIsBibliography = false

    /// The published part of an ordinary sources section, open or not: the rows that open inside it are
    /// marked `.bibliography`. The rule is the shared one, `CollectionKeying.PublishedSourcesPart`.
    private var publishedPart = CollectionKeying.PublishedSourcesPart()

    /// Accumulates the section-level `<head>` text (a published-sources head marks
    /// the whole section as bibliography).
    private var inSectionHead = false
    private var sectionHeadBuffer = ""

    /// Monotonic open-order counter. Assigned when a paragraph or item *opens*, so the
    /// final list can be sorted into document (pre-order) order — necessary because
    /// `<item>` elements close inner-first, which would otherwise emit children before
    /// their parents.
    private var openCounter = 0
    private var collected: [(order: Int, entry: VolumeSourceEntry)] = []

    /// A top-level narrative `<p>` being accumulated (outside any collection `<item>`).
    private var inProse = false
    private var proseBuffer = ""
    private var proseOrder = 0

    /// Stack of in-progress collection `<item>`s. Each frame captures the item's *own* text
    /// (characters directly inside it, before/outside its child `<list>`), whether it wrapped
    /// a `<hi rend="strong">` heading, its list-nesting `depth`, and its open order.
    private struct ItemFrame {
        var text = ""
        var isHeading = false
        let depth: Int
        let order: Int
        /// The childless repository heading printed before this item in its own list (#1466).
        let siblingHeading: String?
        /// Whether a child `<item>` opened inside this one — a heading with its own nested list
        /// scopes its children, not the items after it.
        var hasChildItems = false
        /// The text of the `<hi>` the item's text opens with — printed as a heading (#1466) —
        /// or `nil` when it opens with none.
        var styledLead: String?
        /// The element depth of that opening `<hi>` while its text is still being read.
        var leadDepth: Int?
        /// Whether the item opened inside the published part, and so is a published work.
        var isPublishedWork: Bool
        /// Whether the item's own words are the published part's heading, with the books in its list.
        var opensPublishedPart = false

        /// The item as the shared sibling-heading rule reads it.
        var scope: CollectionKeying.OutlineItemScope {
            CollectionKeying.OutlineItemScope(
                text: CollectionKeying.printedRow(text),
                siblingHeading: siblingHeading,
                styledLead: styledLead.map(CollectionKeying.printedRow))
        }
    }
    private var itemStack: [ItemFrame] = []
    private var listDepth = 0

    /// A `<p>` open inside an item. Its words are the item's own, unless they're the published part's heading: then they
    /// leave the item's text and make a row of their own.
    private struct ItemParagraph {
        /// The item's place on `itemStack`.
        let item: Int
        /// The paragraph's open order.
        let order: Int
        /// The item's text before the paragraph.
        let textBefore: String
    }
    private var itemParagraph: ItemParagraph?

    /// Per open `<list>`, the childless repository heading now scoping the items after it (#1466).
    ///
    /// frus1952-54v12p1 prints `Dwight D. Eisenhower Library, Abilene, Kansas` as an `<item>` of its
    /// own and its collections — Dulles Papers, Hagerty Papers, Whitman File — as the items AFTER it,
    /// not inside it. Inheritance read only ancestors, so those rows stored no repository and their
    /// authority lookup could not reach the Eisenhower Library's records. The same rule the
    /// flushleft-paragraph layout has had since #668. The rule itself — which rows it reaches, and
    /// where it stops (a heading with its own list; a row printed as a heading that names no
    /// repository) — is `CollectionKeying.scopeTexts` and `CollectionKeying.siblingHeading(after:…)`,
    /// which the generator's `FrontMatterSourcesExtractor` calls too.
    private var siblingHeadings: [String?] = [nil]

    /// The element depth of a nested apparatus division being skipped (#1469), else `nil`.
    ///
    /// frus1955-57v13's sources division does not close before its List of Abbreviations and List
    /// of Persons, so both sit inside it (and frus1964-68v06 nests the same two after its Published
    /// Sources heading). Every entry was stored as a source row: the lists hold 320 and 212 entries
    /// in v13, drawn as bold collection headings in Browser ▸ Sources, and 197 and 248 in v06, stored
    /// as bibliography. The division is `CollectionKeying.isApparatusDivision`;
    /// `TermsParserDelegate` and `PersonsParserDelegate` still read it, as they always have.
    private var apparatusDepth: Int?

    private static let rgPat = try? NSRegularExpression(
        pattern: #"\bRG\s+(\d+\w*)\b|\bRecord Group\s+(\d+)\b"#, options: .caseInsensitive)

    // Deliberately excludes "listofabbreviations": that glossary is a `terms` section owned
    // by `TermsParserDelegate`; matching it here double-consumed it as bogus source items.
    private static let sourceSectionTypes: Set<String> = [
        "sources", "listofworks", "sources-and-abbreviations"
    ]

    func parser(_ parser: XMLParser,
                didStartElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        elementDepth += 1
        if !inSourcesSection {
            // Real corpus encoding: `<div type="section" subtype="sources"
            // xml:id="sources">`. The bare type values and `<listBibl>` cover
            // legacy fixtures and non-standard volumes.
            let type    = attributeDict["type"]?.lowercased() ?? ""
            let subtype = attributeDict["subtype"]?.lowercased() ?? ""
            let xmlId   = attributeDict["xml:id"]?.lowercased() ?? ""
            let matchedKind: String? = elementName == "div"
                ? [type, subtype, xmlId].first { Self.sourceSectionTypes.contains($0) }
                : nil
            if matchedKind != nil || elementName == "listBibl" {
                inSourcesSection = true
                sectionDepth     = elementDepth
                // A listofworks section is a published-works bibliography, not an
                // archival-collection outline — its rows get the .bibliography kind.
                sectionIsBibliography = (matchedKind == "listofworks")
                return
            }
        }
        guard inSourcesSection, apparatusDepth == nil else { return }
        if elementName == "div" {
            if CollectionKeying.isApparatusDivision(attributeDict) {
                apparatusDepth = elementDepth
                return
            }
            publishedPart.divisionOpened()
        }
        append(CollectionKeying.rowEdge(of: elementName))
        switch elementName {
        case "list":
            listDepth += 1
            siblingHeadings.append(nil)
            // The words before a list may be the published part's heading: an item's own, or those of the paragraph the
            // list is printed in.
            if let item = itemStack.indices.last {
                if !itemStack[item].hasChildItems {
                    let heading = publishedPart.read(CollectionKeying.printedRow(itemStack[item].text), inItem: item)
                    itemStack[item].opensPublishedPart = heading == .published
                    // An item that heads what isn't published opened inside the part that it ends.
                    if heading == .unpublished { itemStack[item].isPublishedWork = false }
                }
            } else if inProse {
                publishedPart.read(CollectionKeying.printedRow(proseBuffer), inItem: nil)
            }
        case "head":
            // The section-level title. A published-sources head (frus1969-76v34/v36's
            // `<head>Published sources</head>` divs) marks the whole section as a
            // bibliography when it closes.
            if itemStack.isEmpty {
                inSectionHead = true
                sectionHeadBuffer = ""
            }
        case "item":
            openCounter += 1
            if !itemStack.isEmpty { itemStack[itemStack.count - 1].hasChildItems = true }
            itemStack.append(ItemFrame(depth: max(0, listDepth - 1), order: openCounter,
                                       siblingHeading: siblingHeadings.last ?? nil,
                                       isPublishedWork: publishedPart.isOpen))
        case "p":
            // A narrative paragraph, but only at the top level. One inside a collection `<item>` is part of
            // the item's text, and treating it as narrative is exactly the bug that turned the
            // "Note on Sources" prose into bogus source rows; the one exception is the published part's
            // heading, which `ItemParagraph` watches for.
            if let item = itemStack.indices.last {
                openCounter += 1
                itemParagraph = ItemParagraph(item: item, order: openCounter, textBefore: itemStack[item].text)
            } else {
                openCounter += 1
                proseOrder = openCounter
                inProse = true
                proseBuffer = ""
                // #668: remembered, not acted on yet — whether a flushleft paragraph is a
                // collection heading or a line of prose depends on whether this section
                // turns out to have an `<item>` outline, which is not known until it closes.
                proseIsFlushLeft = attributeDict["rend"]?.lowercased()
                    .contains("flushleft") ?? false
            }
        case "hi":
            // Bold `<hi rend="strong">` marks a major named collection (Department of State,
            // Record Group 59, Nixon Presidential Materials, …) — the headings a flat parse
            // used to lose. Flag the innermost open item.
            if attributeDict["rend"]?.lowercased() == "strong", !itemStack.isEmpty {
                itemStack[itemStack.count - 1].isHeading = true
            }
            // A `<hi>` before any of the item's own text prints the item as a heading (#1466); its
            // text is the heading the rule reads.
            if !itemStack.isEmpty, itemStack[itemStack.count - 1].styledLead == nil,
               itemStack[itemStack.count - 1].text.allSatisfy(\.isWhitespace) {
                itemStack[itemStack.count - 1].styledLead = ""
                itemStack[itemStack.count - 1].leadDepth = elementDepth
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inSourcesSection, apparatusDepth == nil else { return }
        append(string)
    }

    /// Adds `string` to the innermost open item, else to the section head or the current prose paragraph: characters, or
    /// what a tag leaves there (`CollectionKeying.rowEdge`), where an element opens and where it closes.
    private func append(_ string: String) {
        if !itemStack.isEmpty {
            itemStack[itemStack.count - 1].text += string
            if itemStack[itemStack.count - 1].leadDepth != nil {
                itemStack[itemStack.count - 1].styledLead? += string
            }
        } else if inSectionHead {
            sectionHeadBuffer += string
        } else if inProse {
            proseBuffer += string
        }
    }

    func parser(_ parser: XMLParser,
                didEndElement elementName: String,
                namespaceURI: String?,
                qualifiedName qName: String?) {
        defer { elementDepth -= 1 }
        guard inSourcesSection else { return }
        if let skipped = apparatusDepth {
            // Inside a nested persons / abbreviations list (#1469): nothing here is a source.
            if elementDepth == skipped { apparatusDepth = nil }
            return
        }
        append(CollectionKeying.rowEdge(of: elementName))

        switch elementName {
        case "list":
            listDepth = max(0, listDepth - 1)
            if siblingHeadings.count > 1 { siblingHeadings.removeLast() }
        case "hi":
            if !itemStack.isEmpty, itemStack[itemStack.count - 1].leadDepth == elementDepth {
                itemStack[itemStack.count - 1].leadDepth = nil
            }
        case "head":
            if inSectionHead {
                if CollectionKeying.sourcesHeading(CollectionKeying.printedRow(sectionHeadBuffer)) == .published {
                    sectionIsBibliography = true
                }
                inSectionHead = false
                sectionHeadBuffer = ""
            }
        case "item":
            if let frame = itemStack.popLast() {
                publishedPart.itemClosed(itemStack.count)
                let text = CollectionKeying.printedRow(frame.text)
                if !text.isEmpty {
                    let entry: VolumeSourceEntry
                    if sectionIsBibliography || frame.isPublishedWork {
                        // Published work, not an archival collection: no keys, so no
                        // match affordance can ever attach to it.
                        entry = VolumeSourceEntry(kind: .bibliography, depth: frame.depth,
                                                  isHeading: frame.isHeading, rawText: text)
                    } else {
                        // Ancestor texts for outline inheritance. A parent's own text
                        // precedes its child <list> in document order, so each open
                        // ancestor frame's text is complete here (outermost first); a
                        // childless heading printed before an item scopes it too (#1466).
                        let ancestors = CollectionKeying.scopeTexts(
                            open: itemStack.map(\.scope), closing: frame.scope)
                        // The published part's heading stays in the narrative flow, as it does
                        // where it's printed as a paragraph.
                        entry = frame.opensPublishedPart
                            ? VolumeSourceEntry(kind: .prose, rawText: text)
                            : Self.makeItemEntry(text: text, depth: frame.depth,
                                                 isHeading: frame.isHeading,
                                                 ancestorTexts: ancestors)
                        siblingHeadings[siblingHeadings.count - 1] = CollectionKeying.siblingHeading(
                            after: frame.scope, hadChildItems: frame.hasChildItems,
                            current: siblingHeadings.last ?? nil)
                    }
                    collected.append((frame.order, entry))
                    sawItemRow = true
                }
            }
        case "p":
            if inProse && itemStack.isEmpty {
                let text = CollectionKeying.printedRow(proseBuffer)
                if !text.isEmpty {
                    collected.append((proseOrder,
                                      VolumeSourceEntry(kind: proseKind(for: text), rawText: text)))
                    if proseIsFlushLeft { flushLeftOrders.insert(proseOrder) }
                }
                inProse = false
                proseBuffer = ""
                proseIsFlushLeft = false
            } else if let paragraph = itemParagraph, paragraph.item == itemStack.count - 1 {
                itemParagraph = nil
                let words = CollectionKeying.printedRow(
                    String(itemStack[paragraph.item].text.dropFirst(paragraph.textBefore.count)))
                if publishedPart.read(words, inItem: paragraph.item) == .published {
                    itemStack[paragraph.item].text = paragraph.textBefore
                    collected.append((paragraph.order, VolumeSourceEntry(kind: .prose, rawText: words)))
                }
            }
        default:
            break
        }

        if elementDepth <= sectionDepth {
            // Section closed — append this section's rows in document (pre-order) order.
            // Append (don't assign): a volume can legitimately have more than one matching
            // section (e.g. a bibliography plus a combined sources-and-abbreviations list),
            // and each should accumulate rather than the last overwriting the rest.
            promoteFlushLeftHeadingsIfSectionHasNoItems()
            entries.append(contentsOf: collected.sorted { $0.order < $1.order }.map(\.entry))
            collected.removeAll()
            inSourcesSection = false
            sectionDepth = -1
            sawItemRow = false
            flushLeftOrders.removeAll()
            proseIsFlushLeft = false
            sectionIsBibliography = false
            publishedPart = CollectionKeying.PublishedSourcesPart()
            inSectionHead = false
            sectionHeadBuffer = ""
            inProse = false
            proseBuffer = ""
            itemStack.removeAll()
            itemParagraph = nil
            listDepth = 0
            siblingHeadings = [nil]
            apparatusDepth = nil
        }
    }

    /// Promotes `<p rend="flushleft">` paragraphs to collection rows in a sources section
    /// that has no `<item>` outline at all (#668).
    ///
    /// ## The encoding this exists for
    /// The early-1950s volumes do not write their collection list as a `<list>`. They
    /// alternate a flushleft heading with an ordinary description paragraph:
    ///
    /// ```xml
    /// <p rend="flushleft"><gloss target="#t_CFM1">CFM</gloss> Files, Lot M 88</p>
    /// <p>Consolidated master collection of the records of conferences of heads of state…</p>
    /// <p rend="flushleft">PPS Files, Lot 64 D 563</p>
    /// ```
    ///
    /// Every one of those paragraphs used to become `.prose`, so the volume produced a wall
    /// of narrative and **zero** collection rows — and contributed nothing to
    /// `volume-sources-index.json`. Measured over all 552 manifest volumes: **15 volumes,
    /// 637 flushleft headings, 290 of them carrying a lot or FRC accession number**
    /// (`CFM Files, Lot M 88`, `PPS Files, Lot 64 D 563`, `S/S–NSC Files, Lot 63 D 351`).
    ///
    /// ## Why the gate is the whole section, not the paragraph
    /// 240 volumes already encode the outline with `<item>`, and several of them also use
    /// flushleft paragraphs for other purposes. Gating on "this section emitted no item row"
    /// leaves all 240 untouched **by construction** rather than by measurement, which is the
    /// only version of this rule that cannot regress them. It is also why the decision waits
    /// for the section to close: a streaming parse cannot know whether an `<item>` is coming.
    ///
    /// ## What is deliberately not promoted
    /// Only `.prose` rows. `proseKind(for:)` has already marked the published part's rows
    /// `.bibliography`, and that matters here: **frus1950v07's 39 flushleft rows are books** —
    /// `Dean Acheson, Present at the Creation`, `John M. Allison, Ambassador from the
    /// Prairie` — sitting under a `Published Sources` pseudo-heading. Promoting them would
    /// file a memoir as an archival collection. (The heading test reads the paragraph's
    /// *text*, not its `rend`, which is why it catches that volume's `smallcaps` spelling as
    /// readily as the usual `strong`.)
    ///
    /// The description paragraph after each heading stays `.prose`. Rows keep document order,
    /// so it still reads directly beneath its heading, and folding it into the heading's
    /// `rawText` would bury the collection name in a paragraph of narrative and corrupt the
    /// key extraction that reads that text.
    ///
    /// ## The one shape that had to be excluded by name
    /// Three volumes (frus1952-54Guat, frus1969-76v34, frus1969-76v36) use a flushleft
    /// paragraph for the series' own boilerplate section titles — `Sources for the Foreign
    /// Relations Series` and `Sources for Foreign Relations, 1969–1976, Volume XXXIV`.
    /// They are titles, not collections.
    ///
    /// The exclusion is a prefix test, and it is exact rather than approximate: measured
    /// over the promoted corpus, **6 of 30,920 item rows begin `Sources for `, and all six
    /// are those titles**. No real collection in any volume starts that way, so the guard
    /// costs nothing and takes the false-positive count to zero. Without it those three
    /// volumes each gain two rows carrying no keys and naming nothing findable.
    private func promoteFlushLeftHeadingsIfSectionHasNoItems() {
        guard !sawItemRow, !flushLeftOrders.isEmpty else { return }
        collected.sort { $0.order < $1.order }
        var absorbed = Set<Int>()
        // #668 follow-up: in a flat paragraph list, a row that names a **repository and no
        // lot** is the heading for the rows after it — `Dwight D. Eisenhower Library, Abilene,
        // Kansas` followed by `John Foster Dulles Papers`, `Ann Whitman File`, `James C.
        // Hagerty Papers`. Those three carried no repository at all, and a library collection
        // cannot be resolved without knowing whose library it is: measured over the reindexed
        // store, **541 keyless promoted rows across 8 volumes** sit under such a heading.
        //
        // The inheritance rides `makeItemEntry`'s existing `ancestorTexts` channel, the same
        // one the `<list>`/`<item>` outlines use, so both encodings derive the repository the
        // same way. The heading also takes depth 0 and its children depth 1, which is what
        // lets `buildTree` render the grouping the volume actually describes.
        var repositoryHeading: String?
        for index in collected.indices where flushLeftOrders.contains(collected[index].order) {
            let row = collected[index].entry
            guard row.kind == .prose, !Self.isSectionTitle(row.rawText) else { continue }
            // The following ordinary paragraph is this collection's description — the
            // encoding's other half. Absorbing it is what keeps the two together on screen;
            // a consecutive flushleft heading (the book lists) means there is none.
            let next = index + 1
            var description: String?
            if next < collected.count,
               collected[next].entry.kind == .prose,
               !flushLeftOrders.contains(collected[next].order),
               !Self.isSectionTitle(collected[next].entry.rawText) {
                description = collected[next].entry.rawText
                absorbed.insert(collected[next].order)
            }
            // A repository named without a lot is a heading; a lot-bearing row is a collection
            // even when its text happens to contain a repository keyword (`Department of State
            // Atomic Energy Files, Lot 57 D 688`).
            let namesRepository = Self.extractRepository(from: row.rawText) != nil
                && SourceNoteParser.firstLotReference(in: row.rawText) == nil
            if namesRepository { repositoryHeading = row.rawText }
            let isChild = !namesRepository && repositoryHeading != nil
            collected[index].entry = Self.makeItemEntry(
                text: row.rawText,
                depth: isChild ? 1 : 0,
                isHeading: namesRepository,
                ancestorTexts: isChild ? [repositoryHeading!] : []
            ).withNote(description)
        }
        if !absorbed.isEmpty {
            collected.removeAll { absorbed.contains($0.order) }
        }
    }

    /// Whether a flushleft paragraph is one of the series' boilerplate section titles rather
    /// than a collection name — see `promoteFlushLeftHeadingsIfSectionHasNoItems()`.
    static func isSectionTitle(_ text: String) -> Bool {
        text.lowercased().hasPrefix("sources for ")
    }

    /// Decides whether a closing top-level paragraph is narrative `.prose` or a
    /// published-works `.bibliography` row, and lets it open or end the published part.
    ///
    /// - In a whole-section bibliography (`listofworks`, or a published-sources head), every paragraph is
    ///   `.bibliography` (frus1969-76v34/v36 encode their books as `<p rend="flushleft">`).
    /// - The two headings (`Published Sources`, `Unpublished Sources`, and their variants) stay `.prose`, like
    ///   every other pseudo-heading in the narrative flow.
    /// - Inside the published part, a paragraph is `.bibliography` whatever its length: a book, a periodical
    ///   (`The Christian Science Monitor.`), or the editors' own words about the list, before it (frus1952-54v13's
    ///   "The following publications … were particularly useful") or half-way through it (frus1951v03p1's on
    ///   unofficial publications).
    private func proseKind(for text: String) -> VolumeSourceKind {
        if sectionIsBibliography { return .bibliography }
        if publishedPart.read(text, inItem: nil) != nil { return .prose }
        return publishedPart.isOpen ? .bibliography : .prose
    }

    /// Builds an `.item` entry: record group / lot file / repository / class key from the
    /// node's own text, with record group and repository **inherited** from ancestor
    /// headings when the own text names none (innermost ancestor wins). Inherited values
    /// are stored in the same columns as own values — they are archival match keys, and
    /// no consumer needs the distinction (see the delegate's doc comment).
    private static func makeItemEntry(text: String, depth: Int, isHeading: Bool,
                                      ancestorTexts: [String]) -> VolumeSourceEntry {
        var rg = extractRecordGroup(from: text)
        var repo = extractRepository(from: text)
        // The corpus-wide lot grammar shared with the document side, so both sides key
        // the same lot strings (designator-agnostic, boundary-safe, prefix-clean).
        let lot = SourceNoteParser.firstLotReference(in: text)?.lotNumber

        // Outline inheritance: walk ancestors innermost-first for whatever is missing.
        if rg == nil || repo == nil {
            for ancestor in ancestorTexts.reversed() {
                if rg == nil { rg = extractRecordGroup(from: ancestor) }
                // A heading naming its repository by its full name, which no keyword reads
                // (`Princeton University Library`, `Jimmy Carter Presidential Library`): the row
                // takes the name the authority keyed it under (2026-09-28 audit, folded into #1514).
                if repo == nil {
                    repo = extractRepository(from: ancestor)
                        ?? CollectionKeying.bridgedRepository(ofHeading: ancestor)
                }
                if rg != nil && repo != nil { break }
            }
        }

        // Series heuristic (last comma segment of the own text, "RG n" removed) behind a
        // conservative validity gate — a bad capture stores nil, never junk.
        var seriesName: String? = nil
        if rg != nil || lot != nil {
            var s = text
            if let r = rg { s = s.replacingOccurrences(of: "RG \(r)", with: "", options: .caseInsensitive) }
            s = s.components(separatedBy: ",").last?.trimmingCharacters(in: .whitespaces) ?? s
            seriesName = validatedSeriesName(s)
        }

        // Decimal / subject-numeric class-leaf key; a lot-keyed row is never a class leaf.
        let decimalClass = (lot == nil) ? classLeafKey(from: text) : nil

        // #733: the CIA Job number, from the same shared grammar the document side uses. Read
        // from the row's OWN text only — a job number is a container identifier, and inheriting
        // one from an ancestor would key every sibling row to the first child's collection. That
        // is the opposite of `repository`/`recordGroup` above, which inherit precisely because a
        // parent heading's repository does describe its children.
        let job = SourceNoteParser.firstJobNumber(in: text)

        return VolumeSourceEntry(
            kind: .item, depth: depth, isHeading: isHeading,
            repository: repo, recordGroup: rg, lotFile: lot,
            lotFileNorm: lot.map { SourceNoteParser.lotFileNorm($0) },
            seriesName: seriesName, decimalClass: decimalClass,
            jobNumber: job, jobNumberNorm: job.map { SourceNoteParser.jobNumberNorm($0) },
            rawText: text
        )
    }

    /// Extracts a record-group number (`RG 59`, `Record Group 84`) from `text`, or `nil`.
    private static func extractRecordGroup(from text: String) -> String? {
        guard let regex = rgPat else { return nil }
        let ns = NSRange(text.startIndex..., in: text)
        guard let m = regex.firstMatch(in: text, range: ns) else { return nil }
        if m.range(at: 1).location != NSNotFound, let r = Range(m.range(at: 1), in: text) {
            return String(text[r])
        }
        if m.range(at: 2).location != NSNotFound, let r = Range(m.range(at: 2), in: text) {
            return String(text[r])
        }
        return nil
    }

    /// Repository keywords, in match-priority order. Includes the presidential libraries,
    /// so a child inheriting its repository from a library heading carries the library
    /// identity the presidential-library match path needs. **The one shared list** —
    /// `CollectionKeying.repositoryKeywords` — so front-matter repository identity can
    /// never fork from the collection-authority keying (adversarial review 2026-07-04,
    /// finding 6: this was the last key-producing list not actually shared).
    private static let repoKeywords = CollectionKeying.repositoryKeywords

    /// Extracts the first repository keyword found in `text`, or `nil`.
    private static func extractRepository(from text: String) -> String? {
        for keyword in repoKeywords where text.range(of: keyword, options: .caseInsensitive) != nil {
            return keyword
        }
        return nil
    }

    /// Conservative validity gate for the series-name heuristic. The last-comma-segment
    /// capture is junk-prone (audit §2.3: `"see National Archives and Records
    /// Administration below."`, `"1977–1980"`, `"as maintained by the Executive
    /// Secretariat."`); a series name must lead with an uppercase letter (rejects prose
    /// tails, which begin lowercase, and bare year ranges, which begin with a digit),
    /// contain a letter, not be a cross-reference, and be plausibly sized.
    private static func validatedSeriesName(_ candidate: String) -> String? {
        let s = candidate.trimmingCharacters(in: .whitespaces)
        guard s.count > 3, s.count <= 120 else { return nil }
        guard s.contains(where: \.isLetter) else { return nil }
        guard let first = s.first, first.isUppercase else { return nil }
        guard s.range(of: #"^see\b"#, options: [.regularExpression, .caseInsensitive]) == nil
        else { return nil }
        return s
    }

    /// The decimal / subject-numeric class key for a class-leaf entry, or `nil` when the
    /// text is not a class leaf, in the canonical form of
    /// `SourceNoteParser.decimalClassKey(_:)` (whitespace collapsed, Unicode dashes →
    /// ASCII hyphen — the same form `document_sources.decimal_class` stores, so the
    /// matcher is a plain indexed equality/prefix lookup).
    ///
    /// Both real front-matter shapes are keyed:
    /// - **leaf after a colon-prefixed series** — `Central Files 1967–69: POL 27 ARAB–ISR`
    ///   (the audit §2.3 example; the after-final-colon candidate);
    /// - **leaf leading a described entry** — `POL 3 UAR: Arab unity`,
    ///   `AID (US) 15 JORDAN: PL 480…` (the dominant shape in the 1961–1976 volumes;
    ///   the before-first-colon candidate, tried second so the audit shape keeps
    ///   priority).
    ///
    /// A semicolon-separated candidate lists several classes covering one subject
    /// (`611.80; 611.86; 780.00; POL Near East 1: …`) — the first segment passing the
    /// shared gate keys the row (one key column; the leading class is the most
    /// specific citable form). A comma-described entry (`DEF 9 TUR, military
    /// personnel, Turkey` — the 1969–1976 shape) keys on its leading comma segment
    /// when the whole segment fails the gate.
    private static func classLeafKey(from text: String) -> String? {
        var candidates: [String] = []
        if text.contains(":") {
            let parts = text.components(separatedBy: ":")
            if let last = parts.last { candidates.append(last) }
            if let first = parts.first { candidates.append(first) }
        } else {
            candidates.append(text)
        }
        for candidate in candidates {
            for segment in candidate.components(separatedBy: ";") {
                if let key = SourceNoteParser.frontMatterClassKey(segment) { return key }
                if segment.contains(","),
                   let lead = segment.components(separatedBy: ",").first,
                   let key = SourceNoteParser.frontMatterClassKey(lead) {
                    return key
                }
            }
        }
        // Index version 70: a file with no subject number that LEADS the row (`POL US-USSR: general
        // U.S.-Soviet relations`), and never one named inside a row's prose or list.
        let leading = text.components(separatedBy: CharacterSet(charactersIn: ":;,")).first ?? text
        return SourceNoteParser.frontMatterPrimarySubjectKey(leading: leading)
    }
}

// MARK: - EmphasisStyle Extension

private extension EmphasisStyle {
    /// Maps the TEI `<hi rend="...">` attribute to an `EmphasisStyle`.
    ///
    /// **`strong` is this corpus's bold, and `bold` does not occur in it.** Measured over the 553
    /// manifest volumes: `strong` 158,100, `bold` 0, `b` 0 — against `italic` 1,744,652,
    /// `smallcaps` 884,717 and `underline` 16,339. Session 06 wrote this map against generic TEI
    /// vocabulary, so every bold run in FRUS fell to `.unspecified` and rendered as plain text
    /// (#1323) — attachment labels, terms-list headwords and 34,298 signatures. The `bold`/`b`
    /// spellings are kept as aliases: they cost nothing and the corpus could start using them.
    /// The parser already knew the convention elsewhere — the Sources delegate reads
    /// `rend="strong"` as a collection heading.
    ///
    /// `roman`, `superscript` and `sub` stay unmapped **deliberately**. `roman` needs nothing:
    /// 4,796 of its 5,194 uses sit inside `<p rend="sectiontitleital">`, whose `rend` this parser
    /// ignores, so its host is already upright. `superscript` (3,456) and `sub` (381) would each
    /// need a new `FRUSRenderNode` case across every exhaustive switch and CSS that must not
    /// collide with the footnote-marker superscript — separate work, not a one-line map entry.
    static func from(rend: String?) -> EmphasisStyle {
        switch rend?.lowercased() {
        case "italic", "i": return .italic
        case "strong", "bold", "b": return .bold
        case "smallcaps", "sc": return .smallCaps
        case "underline", "u": return .underline
        default: return .unspecified
        }
    }
}
