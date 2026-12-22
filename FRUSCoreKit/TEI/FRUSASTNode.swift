// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - Document AST

/// A single parsed FRUS document extracted from a volume XML file.
///
/// One `FRUSDocumentAST` corresponds to one `<div type="document">` in the TEI source.
/// Each volume XML file contains many documents; `FRUSDocumentParser` returns an array.
///
/// Version history:
///   1.0 — Session 06: initial implementation
///   1.1 — Session 76: `dateTimeMin`/`dateTimeMax` added to carry `frus:doc-dateTime-min`
///          and `frus:doc-dateTime-max` attribute values set by the HistoryAtState TEI
///          pipeline. These are the authoritative editorial date bounds for each document.
///   1.2 — #1503: `startPage`, the page the document begins on — the last `<pb>` before its first
///          printed text, which is often a break between documents that no document's `nodes` hold.
///   1.3 — #1503 review round 1: `startPage` is a document's or an editorial note's alone — `nil`
///          for a prose section the parser promotes to a quasi-document.
///   1.4 — #1510: `carriedPages`, the breaks a container left out of the index, or narrowed to its
///          own text, gives the section that begins after them. Review round 1:
///          `applyingClassificationOverride` keeps them.
///   1.5 — #1599: `annotatedReferences`, the pointers of the document div's `@ana`, which is how
///          1981–88 vol. XVI names the people and terms a document mentions.
///   1.6 — 2026-12-22 (L171, index version 81, decision 1155): `isSection`, which tells a chapter the
///          parser gives a page of its own from a document.
///   1.7 — 2026-12-22 (L171, index version 81, the owner's answer 822): `isHistoricalFrontMatter`, which tells a
///          President's message printed in front of a volume from the preface its editors wrote.
public struct FRUSDocumentAST: Sendable {
    /// The value of the `xml:id` attribute on the `<div type="document">` element.
    /// e.g. `"d1"`, `"d42"`. Stable identifier used to locate documents within a volume.
    public let documentId: String

    /// Top-level child nodes of the document div.
    public let nodes: [FRUSASTNode]

    /// Value of the `frus:doc-dateTime-min` attribute on the document div, if present.
    ///
    /// Set by the HistoryAtState `update-frus-doc-dates.xsl` pipeline. Represents the
    /// earliest bound of the document date range as a full xs:dateTime string, normalized
    /// to a consistent timezone offset. Derived from `@from`, `@notBefore`, or `@when`
    /// on the first dateline `<date>` element. Absent on volumes not yet processed by
    /// the pipeline.
    public let dateTimeMin: String?

    /// Value of the `frus:doc-dateTime-max` attribute on the document div, if present.
    ///
    /// The latest bound of the document date range. Derived from `@to`, `@notAfter`, or
    /// `@when` (expanded to end-of-period). Stored alongside `dateTimeMin` so the
    /// indexing pipeline can use interval overlap rather than point comparison for
    /// date-range filtering.
    public let dateTimeMax: String?

    /// `true` when this document was promoted from a prose-only front-matter structural
    /// div (e.g. `<div type="preface">`, `<div type="prefatoryNote">`).
    ///
    /// Used by `IndexingPipeline` to populate the `is_front_matter` column in
    /// `document_cache`, which in turn powers the "Include front matter" search
    /// scope toggle in Phase 4.
    ///
    /// `false` for primary-source documents (`<div type="document">`) and editorial
    /// notes (`<div type="editorialNote">`).
    public let isFrontMatter: Bool

    /// `true` when this front matter is a historical text the volume prints, and not a page its editors wrote: a
    /// President's message to Congress, a statement of a case (`VolumeSection.historicalFrontMatterKinds`, the owner's
    /// answer 822). ``isFrontMatter`` is `true` too wherever this is, and an ordinary document has neither.
    ///
    /// `IndexingPipeline` stores it as 2 in `document_cache.is_front_matter`.
    public let isHistoricalFrontMatter: Bool

    /// `true` when this is a section of the volume that the parser gives a page of its own, and not a
    /// document: a chapter with words of its own, a preface, a list opened by its id (decision 1155).
    ///
    /// history.state.gov numbers documents and editorial notes only, so the number that opens a
    /// section's heading is the section's own (`IndexingPipeline.documentNumber(of:)`): *7. The
    /// President’s Log at Tehran* is chapter 7 of `frus1943CairoTehran`, whose Document 7 is a message
    /// from Stalin.
    public let isSection: Bool

    /// Canonical document number from the document div's `@n` attribute (e.g. `"17"`).
    ///
    /// This is the **history.state.gov document number** — every document on HSG carries
    /// one, so citing it lets a reader resolve directly to the canonical source. It is
    /// preferred over parsing the leading number out of the `<head>` text: in early volumes
    /// the printed edition was unnumbered (heads are titles), but the HSG digital edition /
    /// TEI assigns each document an `@n`, and that is the number readers use to locate it.
    public let printedNumber: String?

    /// The page the document begins on: the `@n` of the last `<pb>` the parser met before the
    /// document's first printed (non-whitespace) text, wherever that break sits (#1503).
    ///
    /// It is a break between documents, just before this div, when the document begins at the top
    /// of a page — outside every document, so no document's `nodes` hold it; the previous
    /// document's last break, when it begins part-way down a page; or a break inside this div ahead
    /// of its heading. `nil` when no `<pb>` precedes its first text anywhere in the parse.
    /// `IndexingPipeline` records it as the document's `page_ranges` start row, which is how a
    /// page-only citation, and a `<ref target="#pg_N">`, reach the document that begins on page N.
    ///
    /// Recorded for a document (`type="document"`, editorial notes included) and a legacy
    /// `type="editorialNote"` div only — `nil` for a prose section the parser promotes to a
    /// quasi-document (#1503 review round 1). A page names the documents printed on it, and a
    /// section that begins on one — a referral stub reading "[Printed under Russia, p. 807.]", an
    /// errata list, a President's message printed under a pagination of its own — would otherwise be
    /// its answer. Measured over the 548 volumes that are not microfiche supplements at `550a8c5c5`
    /// by `tools/page-citations/quasi_starts.py`, over a SAX replica of this parser's promotion
    /// rule as it stood (`replica.py` with `RULE=v62`): 1,425 such sections begin on an arabic page
    /// (1,263 since index v63 leaves heading-only containers out, #1510), and recording their
    /// starts moves the first answer for 309 pages in 96 volumes from a document to one of them —
    /// for 201, from the one document printed there (the same under v63). A section's own breaks
    /// are still recorded.
    public let startPage: PageNumber?

    /// Page breaks the section is given by a container around it, in source order, ahead of the
    /// breaks its own `nodes` hold (#1510). Empty for every document and for most sections.
    ///
    /// A compilation, chapter or subchapter that holds sections the parser promotes is a container:
    /// history.state.gov shows its page as a list of what it holds. One with nothing of its own but
    /// a heading is not indexed (owner decision D1), and one with text of its own keeps the breaks
    /// within that text. The breaks either leaves are breaks between sections, so each is given to
    /// the section whose div opens first after it (`TEIParserDelegate.finishParse`):
    /// `frus1919Parisv13`'s comp3 holds `[56]` and 57 before the Preamble (ch9) begins on 57, which
    /// takes both, and 69 before Part I (ch10), which holds only its heading and is left out too, so
    /// 69 goes two levels down, to its first section, ch10subch1. `IndexingPipeline` stores them as
    /// that section's `page_ranges` rows.
    public let carriedPages: [PageNumber]

    /// The pointers of the document div's `@ana`, as written and in the order written
    /// (`#p_ARVD_1`, `#t_EXDIS_1`), or none (#1599).
    ///
    /// One volume uses it: since the Office of the Historian's corrections of 2026-09-14,
    /// `frus1981-88v16` names the people and terms each of its documents mentions here and marks
    /// none of them in the text. At corpus `99d851c79` all 88 of its documents carry the
    /// attribute, with 1,041 pointers, 622 to its persons list and 419 to its terms, every one
    /// naming an `xml:id` in the volume; no other of the corpus's 744 files has `ana` on a `<div>`.
    /// history.state.gov lists them beside the document, as Persons and as Abbreviations & Terms.
    ///
    /// A pointer says what it names only through the list that holds its target, so nothing here
    /// sorts them: `IndexingPipeline` stores a mention for each one in the volume's persons list,
    /// and `ASTToRenderNodeConverter` lists each one the reader's lookups resolve. Both read the
    /// id through ``annotatedId(_:)``.
    public let annotatedReferences: [String]

    public init(
        documentId: String,
        nodes: [FRUSASTNode],
        dateTimeMin: String? = nil,
        dateTimeMax: String? = nil,
        isFrontMatter: Bool = false,
        isHistoricalFrontMatter: Bool = false,
        isSection: Bool = false,
        printedNumber: String? = nil,
        startPage: PageNumber? = nil,
        carriedPages: [PageNumber] = [],
        annotatedReferences: [String] = []
    ) {
        self.documentId = documentId
        self.nodes = nodes
        self.dateTimeMin = dateTimeMin
        self.dateTimeMax = dateTimeMax
        self.isFrontMatter = isFrontMatter
        self.isHistoricalFrontMatter = isHistoricalFrontMatter
        self.isSection = isSection
        self.printedNumber = printedNumber
        self.startPage = startPage
        self.carriedPages = carriedPages
        self.annotatedReferences = annotatedReferences
    }

    /// The pointers an `@ana` value holds: its whitespace-separated tokens, in order.
    static func annotatedPointers(_ ana: String?) -> [String] {
        (ana ?? "").split(whereSeparator: \.isWhitespace).map(String.init)
    }

    /// The `xml:id` in the document's own volume that `pointer` names (`#p_ARVD_1` → `p_ARVD_1`),
    /// or `nil` for an empty pointer and for one into another file (`frus1981-88v11#p_X`), whose
    /// target is not in this volume's lists. A pointer written without its `#` is read as the id.
    public static func annotatedId(_ pointer: String) -> String? {
        guard let hash = pointer.firstIndex(of: "#") else { return pointer.isEmpty ? nil : pointer }
        guard hash == pointer.startIndex else { return nil }
        let id = String(pointer[pointer.index(after: hash)...])
        return id.isEmpty ? nil : id
    }

    /// This AST with `pages` added after any pages a container already carried to it (#1510).
    func carrying(_ pages: [PageNumber]) -> FRUSDocumentAST {
        FRUSDocumentAST(documentId: documentId, nodes: nodes, dateTimeMin: dateTimeMin,
                        dateTimeMax: dateTimeMax, isFrontMatter: isFrontMatter,
                        isHistoricalFrontMatter: isHistoricalFrontMatter, isSection: isSection,
                        printedNumber: printedNumber, startPage: startPage,
                        carriedPages: carriedPages + pages,
                        annotatedReferences: annotatedReferences)
    }
}

// MARK: - Classification override (#279 / W-4)

extension FRUSDocumentAST {

    /// Whether this document's AST is SHAPED as an editorial note — the exact rule
    /// `IndexingPipeline` applies at index time (the first node is `.editorialNote`), kept
    /// here so the two cannot drift.
    public var isShapedAsEditorialNote: Bool {
        guard let first = nodes.first, case .editorialNote = first else { return false }
        return true
    }

    /// The AST with a user's classification override applied to its SHAPE (#279, owner
    /// decision: the override restyles the body, not only the metadata).
    ///
    /// - Overriding to a DOCUMENT unwraps the `.editorialNote` container, splicing its
    ///   children in place, so the body renders as ordinary document prose.
    /// - Overriding to an EDITORIAL NOTE wraps the whole body in one `.editorialNote`
    ///   node, exactly the shape the parser produces for `subtype="editorial-note"`.
    ///
    /// Idempotent: an override matching the AST's own shape returns the AST unchanged, so
    /// callers can apply the EFFECTIVE classification unconditionally.
    public func applyingClassificationOverride(isEditorialNote: Bool) -> FRUSDocumentAST {
        guard isEditorialNote != isShapedAsEditorialNote else { return self }
        let newNodes: [FRUSASTNode]
        if isEditorialNote {
            newNodes = [.editorialNote(nodes)]
        } else {
            newNodes = nodes.flatMap { node -> [FRUSASTNode] in
                if case .editorialNote(let children) = node { return children }
                return [node]
            }
        }
        return FRUSDocumentAST(
            documentId: documentId,
            nodes: newNodes,
            dateTimeMin: dateTimeMin,
            dateTimeMax: dateTimeMax,
            isFrontMatter: isFrontMatter,
            isHistoricalFrontMatter: isHistoricalFrontMatter,
            isSection: isSection,
            printedNumber: printedNumber,
            startPage: startPage,
            carriedPages: carriedPages,
            annotatedReferences: annotatedReferences)
    }
}

// MARK: - AST Node

/// A node in the FRUS document abstract syntax tree.
///
/// Layer 1 of the three-layer rendering pipeline. Produced by `FRUSDocumentParser`
/// from the TEI XML source; consumed by `ASTToRenderNodeConverter` (Layer 2).
///
/// ## Unknown Element Handling
/// Any TEI element not explicitly handled is represented as `.unknown(name:attributes:children:)`
/// rather than being dropped. This ensures forward compatibility: documents using elements
/// added in future FRUS.odd revisions parse without crashing and their content is preserved.
///
/// Version history:
///   1.0 — Session 06: initial implementation (core elements)
///   1.1 — Session 07: full element coverage (page breaks, tables, lists, editorial notes, etc.)
///   1.2 — Session 36: `.date` case added for structured date attribute extraction
///   1.2 — Session 42: `.footnote` gains `printedNumber: String?` for TEI `@n` attribute
///   1.3 — Session 78: `.attachment` added for `<frus:attachment>` sub-document blocks
///   1.4 — #1516 fold-in: `.elementSpace`, the whitespace-only run between two inline elements
///          the parser used to discard. It carries no text, so nothing the index stores moves.
///   1.5 — 2026-12-05 (#2071, plan of record row L105): `.date` carries `@ana`, where the Office of the
///          Historian marks a dateline's date as an apparent typo; nothing renders it
///   1.6 — L112: `.tableRow` carries the row's `@role`; the printed text and the reader's HTML do not read it
public indirect enum FRUSASTNode: Sendable {

    // MARK: Document Structure

    /// `<div type="document">` — the top-level container for a single FRUS document.
    /// `id` is the `xml:id` attribute value (e.g. `"d1"`).
    case document(id: String, attributes: [String: String], children: [FRUSASTNode])

    /// `<head>` — document heading, typically the document title or number.
    case head(children: [FRUSASTNode])

    /// `<dateline>` — date and location line at the top of a document.
    case dateline(children: [FRUSASTNode])

    /// `<date>` — a date element, typically inside a `<dateline>` or document body.
    ///
    /// Preserves machine-readable ISO 8601 values from TEI date attributes so the
    /// indexing pipeline can extract structured dates without heuristic parsing.
    ///
    /// - `when`:      Exact point-in-time value (`@when`), e.g. `"1969-01-15"`.
    /// - `from`/`to`: Inclusive range endpoints (`@from`, `@to`).
    /// - `notBefore`/`notAfter`: Approximate bounds (`@notBefore`, `@notAfter`).
    /// - `ana`: The Office of the Historian's pointers (`@ana`), which say how the editors dated the
    ///   document: `#date_undated-inferred-from-document-head`, or `#date_apparent-typo-based-on-sibling-dates`
    ///   where they read the printed date as a typo (#2071). Rendering never reads it.
    /// - `children`:  Original display text nodes (used for rendering; unchanged).
    case date(
        when: String?,
        from: String?,
        to: String?,
        notBefore: String?,
        notAfter: String?,
        ana: String?,
        children: [FRUSASTNode]
    )

    /// `<opener>` — opening block of a letter or memorandum.
    case opener(children: [FRUSASTNode])

    /// `<closer>` — closing block of a letter or memorandum.
    case closer(children: [FRUSASTNode])

    /// `<salute>` — salutation line within an opener or closer.
    case salute(children: [FRUSASTNode])

    // MARK: Content

    /// `<p>` — paragraph.
    case paragraph(children: [FRUSASTNode])

    /// `<note>` — footnote, editorial note, or source note embedded in the document.
    /// `id` is the `xml:id` attribute (may be absent). `type` classifies the note.
    /// `printedNumber` is the `@n` attribute value as it appears in the printed volume.
    /// May differ from the sequential display number assigned by the converter when
    /// footnotes are renumbered or have gaps in the source TEI.
    case footnote(id: String?, type: FootnoteType, printedNumber: String?, children: [FRUSASTNode])

    // MARK: Inline Links

    /// `<persName>` — a personal name that links to the volume's List of Persons.
    /// `ref` is the `ref` attribute value matching a `<person xml:id>` entry.
    case persName(ref: String?, children: [FRUSASTNode])

    /// `<gloss>` — a term that links to the volume's Terms and Abbreviations list.
    /// `ref` is the `ref` attribute value matching a `<term xml:id>` entry.
    case gloss(ref: String?, children: [FRUSASTNode])

    /// `<ref>` — a cross-reference to another FRUS document.
    /// `target` is the raw `target` attribute (e.g. `"#d42"` or `"frus1969-76v01#d42"`).
    /// `targetVolumeId` is extracted when `target` includes a volume identifier.
    case crossReference(target: String, targetVolumeId: String?, children: [FRUSASTNode])

    // MARK: Inline Formatting

    /// `<hi>` — typographic emphasis. `style` is derived from the `rend` attribute.
    case emphasis(style: EmphasisStyle, children: [FRUSASTNode])

    /// `<term>` — a technical term or abbreviation, rendered with subtle visual distinction.
    case term(children: [FRUSASTNode])

    // MARK: Text

    /// A run of character data. Whitespace is normalized by the parser.
    case text(String)

    // MARK: Page Breaks (Session 07)

    /// `<pb>` — page break. Carries the normalized page number from the `@n` attribute.
    /// Not rendered visually; required by Session 30 (Citation Lookup) for page range resolution.
    case pageBreak(pageNumber: PageNumber)

    // MARK: Tables (Session 07)

    /// `<table>` — every child in order: `.tableRow`s, the `<head>` caption as `.head` (#1495), `<pb/>`s.
    case table([FRUSASTNode])

    /// `<row>` — a row within a table. Children are `.tableCell` nodes. `role` is the row's `@role`, which TEI gives
    /// as the kind of information all its cells hold: `label` for a title across the table or its columns' headings
    /// (362 of the corpus's 21,501 tables begin with one, in 67 volumes), else `nil` for data (L112).
    case tableRow([FRUSASTNode], role: String? = nil)

    /// `<cell>` — a cell within a table row.
    /// `rowSpan` / `colSpan` come from the TEI `@rows` / `@cols` spanning attributes (default 1).
    case tableCell(rowSpan: Int, colSpan: Int, children: [FRUSASTNode])

    // MARK: Lists (Session 07)

    /// `<list>` — every child of the element, in document order (#1371).
    ///
    /// Not only `.listItem`s, whatever the `items` label suggests: the list's `<head>` arrives as
    /// `.head`, each `<label>` — a SIBLING of the item it numbers, TEI's label/item pairing — as
    /// `.unknown(name: "label")`, and the corpus also puts `<pb/>`, `<lb/>`, `<note>`, `<salute>`,
    /// `<closer>`, `<gap/>` and `<figure>` directly in a list. `ASTToRenderNodeConverter` sorts
    /// them into a `.listBlock`'s heading, items and ``ListLead``s; until #1371 it kept the
    /// items alone. `type` is `nil` for every `@type` but `ordered`, `unordered` and `simple` —
    /// and the corpus uses neither of the first two.
    case list(type: ListType?, items: [FRUSASTNode])

    /// `<item>` — a single list item, with its `xml:id` where it has one: the entries of a
    /// back-of-volume index carry ids (`in2`) that its "See" references name (Lane 2 of
    /// `Planning/Editors-Annotations-Followups-2026-11-08.md`; 18,809 such items in the 553
    /// volumes at corpus `6170e4b32`, and 34,537 items with an id in all).
    case listItem(id: String?, children: [FRUSASTNode])

    // MARK: Structural Divisions (Session 07)

    /// `<div type="editorialNote">` — an editorial note block.
    case editorialNote([FRUSASTNode])

    /// `<titlePage>` — the title page element in front matter.
    case titlePage([FRUSASTNode])

    // MARK: Inline Editorial Marks (Session 07)

    /// `<supplied>` — text supplied by the editor to fill a gap in the source.
    case supplied([FRUSASTNode])

    /// `<sic>` — an error in the source text, preserved as-is.
    case sic([FRUSASTNode])

    /// `<corr>` — a correction replacing an error in the source.
    case corr([FRUSASTNode])

    // MARK: Figures and Formulas (Session 07)

    /// `<figure>` — a figure element. `graphic` is the URL from a nested `<graphic url="..."/>`.
    case figure(graphic: String?, children: [FRUSASTNode])

    /// `<formula>` — a mathematical or chemical formula. Contains the raw formula text.
    case formula(String)

    // MARK: Line Breaks (Session 07)

    /// `<lb>` — a line break within flowing text.
    case lineBreak

    // MARK: Spaces between inline elements (#1516 fold-in)

    /// A whitespace-only run between two inline elements — `<placeName>Washington,</placeName>`,
    /// a line break, `<date>February 28, 1861</date>` — which the page prints as a space.
    ///
    /// The parser discards whitespace-only character data, which is right between two blocks and
    /// wrong here: `frus1861` d2's dateline read "Washington,February 28, 1861". This node marks
    /// where it dropped one (`TEIParserDelegate.keepsElementSpace`). **It is no text.**
    /// `PrintedText` appends nothing for it, so `body_text`, the title, the dateline and every
    /// other string the index stores are what they were (they already spaced such a seam by the
    /// printed rule), and the converter emits a render leaf that every renderer draws as a space
    /// and no offset walker counts, so `renderingVersion` and `body_hash` do not move either.
    case elementSpace

    // MARK: Attachments (Session 78)

    /// `<frus:attachment>` — a sub-document attached to a FRUS document.
    ///
    /// Appears at the end of a `<div type="document">`, after all body content.
    /// Multiple siblings may follow one another. `n` carries the `@n` attribute
    /// if present (ordinal label). The element cannot contain child `<tei:div>`
    /// elements; its content model mirrors a stripped document div.
    case attachment(n: String?, children: [FRUSASTNode])

    // MARK: Unknown (Forward Compatibility)

    /// Any TEI element not explicitly handled above. Never dropped.
    /// `name` is the local element name. Children are preserved.
    case unknown(name: String, attributes: [String: String], children: [FRUSASTNode])
}

// MARK: - Supporting Enums

/// Certainty of a structured date value extracted from a `.date` AST node.
///
/// Derived from which TEI date attributes are present on the `<date>` element.
/// Used by `IndexingPipeline.extractStructuredDate(from:)` to rank candidates.
///
/// Version history:
///   1.0 — Session 36: initial implementation
public enum DateCertainty: Sendable, Comparable {
    /// `@when` present — an exact point-in-time date.
    case exact
    /// `@from` and/or `@to` present — a defined date range.
    case range
    /// Only `@notBefore` and/or `@notAfter` — an approximate bound.
    case approximate
    /// No machine-readable attributes; content is display text only.
    case textOnly

    /// Stable lowercase string used to persist this value in the `document_dates`
    /// table. Kept separate from the case names so the storage format is decoupled
    /// from any future case renames.
    public var storageValue: String {
        switch self {
        case .exact:       return "exact"
        case .range:       return "range"
        case .approximate: return "approximate"
        case .textOnly:    return "textOnly"
        }
    }

    /// Reconstructs a `DateCertainty` from its `storageValue`. Returns `nil` for an
    /// unrecognized or `NULL` string (e.g. a row indexed before certainty was stored).
    public init?(storageValue: String?) {
        switch storageValue {
        case "exact":       self = .exact
        case "range":       self = .range
        case "approximate": self = .approximate
        case "textOnly":    self = .textOnly
        default:            return nil
        }
    }
}

/// Granularity of a structured date value — how precisely the source TEI pinned the date.
///
/// Derived from the component count of the **raw** `<date>` attribute string before it
/// is padded to a full `yyyy-MM-dd` by the indexing pipeline. Persisted in the
/// `document_dates.date_precision` column so date features can render and place dates
/// honestly (a year-only document should read "1969", not "January 1, 1969") instead of
/// inheriting the false day-level precision created by normalization.
///
/// Version history:
///   1.0 — Session 163: initial implementation
public enum DatePrecision: String, Sendable, Comparable {
    /// Full `yyyy-MM-dd` — an exact calendar day.
    case day
    /// `yyyy-MM` — month known, day unknown.
    case month
    /// `yyyy` — only the year is known.
    case year

    /// Coarse-to-fine ordering (`year < month < day`) so callers can compare precision.
    public static func < (lhs: DatePrecision, rhs: DatePrecision) -> Bool {
        func rank(_ p: DatePrecision) -> Int {
            switch p {
            case .year:  return 0
            case .month: return 1
            case .day:   return 2
            }
        }
        return rank(lhs) < rank(rhs)
    }
}

/// Classification of a `<note>` element by its `type` attribute.
public enum FootnoteType: String, Sendable, Codable {
    case footnote
    case editorial
    case source
    /// Used when the `type` attribute is absent or unrecognized.
    case unclassified
}

/// Visual style for `<hi>` elements, derived from the `rend` attribute.
public enum EmphasisStyle: String, Sendable, Codable {
    case italic
    /// `rend="strong"` in this corpus, which never writes `rend="bold"` (#1323).
    case bold
    case smallCaps  // rend="smallcaps"
    case underline
    /// Used when the `rend` attribute is absent or unrecognized.
    case unspecified
}

// MARK: - Session 07 Supporting Types

/// Normalized page number extracted from a `<pb @n="...">` element.
///
/// Normalization rules:
/// - Leading zeros stripped before arabic conversion.
/// - Roman numerals parsed case-insensitively (i, v, x, l, c, d, m).
/// - Bracketed Roman numerals (e.g. `"[XII]"`) stripped of brackets then parsed as roman.
/// - Prefixed forms (e.g. `"A-12"`) preserved verbatim.
/// - A bracketed arabic number (`"[31]"`, a page printed without its number) is `.unnumbered` when
///   the break's `xml:id` names that page of the volume, `pg_31` (``parse(_:xmlId:)``, #1503
///   review round 1), and unparseable otherwise.
/// - An arabic number on a break whose `xml:id` is a `pg-seq` id is `.otherPagination` (#1511): a
///   page of a pagination the volume prints beside its own.
/// - A misprinted number followed by the editors' reading in brackets (`"254 [524]"`) is
///   `.misnumbered` when the break's `xml:id` names the bracketed page, `pg_524` (#2075).
/// - Unparseable values preserved and logged as a `[TEIParser]` warning.
///
/// Required by Session 30 (Citation Lookup) for page range resolution.
///
/// Version history:
///   1.0 — Session 07: initial implementation
///   1.1 — #1503 review round 1: `.unnumbered`, and ``parse(_:xmlId:)`` to read it
///   1.2 — #1511: `.otherPagination`, which ``parse(_:xmlId:)`` gives a digit break with a `pg-seq` id
///   1.3 — 2026-11-29 (L72, #2075, index version 77): `.misnumbered`, which ``parse(_:xmlId:)`` gives a
///          misprint and the editors' bracketed reading whose page the break's id names
public enum PageNumber: Sendable, Equatable {
    case arabic(Int)
    case roman(Int)
    case prefixed(String)
    case unparseable(String)
    /// A page the volume prints without its number, `<pb n="[31]" xml:id="pg_31"/>` — the first
    /// page of a section, a page of plates — which is page 31 of the volume's own numbering. The
    /// reader shows it as printed, `[31]`; the index stores it as the arabic page 31, so a citation
    /// of page 31 finds the document that begins there (#1503).
    case unnumbered(Int)
    /// A page of another pagination the volume prints beside its own — `frus1871`'s second sequence
    /// (`<pb n="20" xml:id="pg-seq1_20"/>`), and the President's messages `frus1862` (`pg-seq-10` on
    /// `n="4"`) and `frus1865p1` number from 1 — which is not that page of the volume (#1511). The
    /// reader shows the number as printed; the index stores it apart from the volume's arabic pages
    /// (`page_number_type = 'other-pagination'`), so a citation of the volume's page 20 never names
    /// the message printed on the message's own page 20.
    case otherPagination(Int)
    /// A page whose number the volume misprinted, with the editors' reading after it in brackets:
    /// `<pb n="254 [524]" xml:id="pg_524"/>` is page 524 of the volume, which prints "254" (#2075,
    /// index version 77). The reader shows the break as the TEI writes it, `254 [524]`; the index
    /// stores it as the arabic page the bracket and the id name, so a link to page 524 finds what is
    /// printed there. Until 77 the break was unparseable, and the three documents of `frus1895p1`
    /// that begin on it, and d355 of `frus1951v02`, which runs onto `845 [485]`, held no page there:
    /// 42 links to such a page opened nothing.
    case misnumbered(printed: String, page: Int)

    /// `parse(raw)`, except that a bracketed arabic number is ``unnumbered(_:)`` when `xmlId` is the
    /// volume's own id for that page — `"[31]"` with `pg_31`, or `pg_031` as `frus1977-80v20` pads
    /// its ids — and unparseable otherwise, and that an arabic number on a `pg-seq` break is
    /// ``otherPagination(_:)``.
    ///
    /// The id decides because a volume can print a second pagination beside its own, and the
    /// bracket alone does not say which a break belongs to: `frus1865p1`'s President's message
    /// opens on `<pb n="[3]" xml:id="pg-seq-3"/>`, page 3 of the message, while the volume's page 3,
    /// `pg_3`, is inside d2. Measured over the 548 volumes that are not microfiche supplements at
    /// `550a8c5c5` (`tools/page-citations/brackets.py`): 358 documents begin on a bracketed page
    /// whose id is its `pg_N` and 6 on one of a `pg-seq` pagination (`frus1871`'s d1–d6), and all 14
    /// bracketed breaks inside documents are `pg_N`.
    ///
    /// **A digit number on a `pg-seq` break is ``otherPagination(_:)`` (#1511).** The same id says
    /// which numbering a printed number belongs to: `pg-seq` is the id the corpus gives a page outside
    /// the volume's own `pg_N` sequence, and in five volumes such a sequence prints numbers of its own
    /// — `frus1871`'s `pg-seq1_20`…`pg-seq1_156`, and the President's messages in `frus1862`
    /// (`pg-seq-10` on `n="4"`), `frus1863p1`, `frus1865p1` and `frus1866p1`. In three of them —
    /// `frus1871`, `frus1862` and `frus1865p1` — those breaks sit inside an AST, and read as the
    /// volume's pages they made the message, or `frus1871`'s d1–d6, an answer for a page of the
    /// volume that another document is printed on; in `frus1863p1` and `frus1866p1` they sit outside
    /// every AST, so no answer read them (`tools/page-citations/brackets.py`, `v63.py`). The rule is
    /// the id's shape, not "any id other than `pg_N`": two of the volume's own pages carry a mistyped
    /// id of another shape, `frus1977-80v13`'s `pgg_655` (inside d173) and `frus1884`'s `pg_13` on
    /// `n="12"`, and stay the volume's pages. Two `pg-seq` ids are mistyped too — `frus1949v05`'s
    /// `pg-seq-1004` on `n="990"` and `frus1950v01`'s `pg-seq-938` on `n="922"`, each the volume's own
    /// page — but both sit in `<back>` ahead of the index, outside every document and section, so no
    /// answer reads them (measured: `tools/page-citations/brackets.py`).
    public static func parse(_ raw: String, xmlId: String?) -> PageNumber {
        let parsed = parse(raw)
        if case .arabic(let n) = parsed, let xmlId, xmlId.hasPrefix("pg-seq") {
            return .otherPagination(n)
        }
        // A misprint and the editors' reading, `254 [524]`, which the break's id must name (#2075).
        if case .unparseable(let s) = parsed, let match = s.wholeMatch(of: /(\S+)\s+\[(\d+)\]/),
           let page = Int(match.2), namesVolumePage(xmlId, page) {
            return .misnumbered(printed: String(match.1), page: page)
        }
        guard case .unparseable(let s) = parsed, s.hasPrefix("["), s.hasSuffix("]"), s.count > 2 else {
            return parsed
        }
        let digits = s.dropFirst().dropLast()
        guard digits.allSatisfy({ $0.isASCII && $0.isNumber }), let page = Int(digits),
              namesVolumePage(xmlId, page) else { return parsed }
        return .unnumbered(page)
    }

    /// Whether `xmlId` is the volume's own id for page `page`: `pg_` and the page's digits, which
    /// may be zero-padded (`pg_031`).
    private static func namesVolumePage(_ xmlId: String?, _ page: Int) -> Bool {
        guard let xmlId, xmlId.hasPrefix("pg_") else { return false }
        let digits = xmlId.dropFirst(3)
        return !digits.isEmpty && digits.allSatisfy({ $0.isASCII && $0.isNumber }) && Int(digits) == page
    }

    public static func parse(_ raw: String) -> PageNumber {
        let s = raw.trimmingCharacters(in: .whitespaces)
        guard !s.isEmpty else { return .unparseable(raw) }
        if let n = Int(s) { return .arabic(n) }
        // Strip enclosing brackets, e.g. "[XII]" → "XII" (FRUS front-matter convention)
        let unbracketed: String
        if s.hasPrefix("["), s.hasSuffix("]") {
            unbracketed = String(s.dropFirst().dropLast())
        } else {
            unbracketed = s
        }
        let lower = unbracketed.lowercased()
        if !lower.isEmpty, lower.allSatisfy({ "ivxlcdm".contains($0) }), let r = romanToInt(lower), r > 0 {
            return .roman(r)
        }
        // Prefixed: letter(s) + hyphen/en-dash + digits, e.g. "A-12"
        if s.range(of: #"^[A-Za-z]+[-–]\d+"#, options: .regularExpression) != nil {
            return .prefixed(s)
        }
        #if DEBUG
        print("[TEIParser] Warning: unparseable <pb n=\"\(s)\">")
        #endif
        return .unparseable(s)
    }

    private static func romanToInt(_ s: String) -> Int? {
        let map: [Character: Int] = ["i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000]
        var result = 0
        var prev = 0
        for ch in s.reversed() {
            guard let val = map[ch] else { return nil }
            if val < prev { result -= val } else { result += val }
            prev = val
        }
        return result > 0 ? result : nil
    }
}

/// The display style for a `<list>` element.
public enum ListType: String, Sendable, Codable {
    case ordered
    case unordered
    case simple
}

// MARK: - Lookup Types

/// A person entry from the volume's List of Persons (`<div type="persons">`).
///
/// Populated by the `<div type="persons">` parser in Session 07.
/// In Session 06 lookups return `nil` until the volume's persons div is parsed.
///
/// Version history:
///   1.0 — Session 06: initial definition
///   1.1 — Session 07: populated by persons div parser
///   1.2 — Person rollup Phase 1: role + active-year range captured from the persons list
///   1.3 — Audit fix: collapse internal whitespace in `description`/`role`. The TEI List of
///          Persons wraps the trailing role text across indented source lines, so the captured
///          string carries embedded newlines + run-on spaces (e.g. "Assistant\n      to the
///          President…"). Normalizing in the initializer fixes both the stored value on the next
///          index *and* the display of values already in the database, with no version bump.
///   1.4 — #1370: `eraText` prints an entry that names only its end year as "until 1953".
public struct PersonEntry: Sendable, Identifiable {
    /// The `xml:id` attribute value of the `<person>` element, matching the `ref`
    /// attribute of `<persName>` elements in the document body.
    public let ref: String

    /// Full display name.
    public let name: String

    /// Optional biographical description from the List of Persons (the full trailing text after
    /// the name, e.g. "Assistant to the President for National Security Affairs, 1969–1975").
    public let description: String?

    /// The role/title portion of `description` with any trailing year range removed
    /// (e.g. "Assistant to the President for National Security Affairs"). Used for compact
    /// `role · era` subtitles. `nil` when the persons list gives no descriptive text.
    public let role: String?

    /// First year of the person's active range, parsed from the persons-list text when present.
    /// `nil` when the entry names only the year its holder left ("until June 5, 1953").
    public let startYear: Int?

    /// Last year of the person's active range: where a range closes, or the one year an entry gives
    /// as the year its holder left ("until June 5, 1953"). `nil` for an open/"present" range or a
    /// single year the entry gives as a start.
    public let endYear: Int?

    public var id: String { ref }

    public init(ref: String, name: String, description: String? = nil,
                role: String? = nil, startYear: Int? = nil, endYear: Int? = nil) {
        self.ref = ref
        self.name = name
        self.description = PersonEntry.collapsingWhitespace(description)
        self.role = PersonEntry.collapsingWhitespace(role)
        self.startYear = startYear
        self.endYear = endYear
    }

    /// Collapses every run of Unicode whitespace (spaces, tabs, the newlines and indentation the
    /// TEI source wraps role text across) into a single ASCII space and trims the ends. Returns
    /// `nil` for a `nil` input or a value that is entirely whitespace, preserving the "no role"
    /// semantics callers rely on.
    private static func collapsingWhitespace(_ value: String?) -> String? {
        guard let value else { return nil }
        let collapsed = value.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        return collapsed.isEmpty ? nil : collapsed
    }
}

public extension PersonEntry {
    /// A compact active-year string for subtitles: "1969–1975" for a range, "1969" for a single or
    /// open-ended year, "until 1953" for an entry that names only the year its holder LEFT, or `nil`
    /// when no year was parsed.
    ///
    /// The last shape is #1370's (review, round 2). Until v58 the persons list stored every single
    /// year as a start, so an end with no start could not occur and this returned `nil` for it; v58
    /// reads "until June 5, 1953" as the year Abbey left, and 8,130 list entries in 270 volumes now
    /// carry only an end. Printing nothing would have hidden a year the row used to show — the wrong
    /// one, but a year — and printing "1953" alone would read as the year he arrived. A rollup never
    /// has this shape (its span is the least and greatest of every year its members carry), so it
    /// reaches a volume's own persons list and the person sheet opened from one of its entries. Every
    /// surface that shows a person's years goes through here or `roleEraSubtitle`: the People list
    /// row, the person sheet's **Active** row, a volume's front-matter persons list and the
    /// corrections merge picker.
    ///
    /// Grouping is off in the localized form for the reason `PersonLifespan.text(born:died:)` gives:
    /// an interpolated `Int` otherwise renders 1953 as "1,953".
    var eraText: String? {
        switch (startYear, endYear) {
        case let (start?, end?) where end != start:
            return "\(start)–\(end)"
        case let (start?, _):
            return "\(start)"
        case let (nil, end?):
            let plain = IntegerFormatStyle<Int>.number.grouping(.never)
            return String(localized: "people.era.until",
                          defaultValue: "until \(end, format: plain)")
        case (nil, nil):
            return nil
        }
    }

    /// A one-line `role · era` subtitle combining the role title (falling back to `description`)
    /// with `eraText`. `nil` when neither is available.
    var roleEraSubtitle: String? {
        let title = role ?? description
        switch (title, eraText) {
        case let (t?, e?): return "\(t) · \(e)"
        case let (t?, nil): return t
        case let (nil, e?): return e
        default: return nil
        }
    }
}

/// A term entry from the volume's Terms and Abbreviations list (`<div type="terms">`).
///
/// Populated by the `<div type="terms">` parser in Session 07.
///
/// Version history:
///   1.0 — Session 06: initial definition
///   1.1 — Session 07: populated by terms div parser
public struct GlossEntry: Sendable, Identifiable {
    /// The `xml:id` attribute value of the `<term>` element, matching the `ref`
    /// attribute of `<gloss>` elements in the document body.
    public let ref: String

    /// The term or abbreviation.
    public let term: String

    /// The definition or expansion of the abbreviation.
    public let definition: String?

    public var id: String { ref }
}
