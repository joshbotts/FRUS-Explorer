// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionCrossReferences

/// Where a cross-reference in a collection's export leads (L68; decision 248's candidate, which the owner took on
/// 2026-11-29): to the cited document's place in the export where the collection holds it, and to its page on
/// history.state.gov where it does not. The web page, Word and the PDF each read their references' destinations here, so
/// the three formats lead a reference to the same place; each says what a place is in it (an anchor, a bookmark, a named
/// destination). Until L68 the web page wrote 1.0's `frusexplorer://doc/…` link, which only the app's reader follows, and
/// Word and the PDF printed a reference as its words.
///
/// A reference's target is read by the kit's one grammar, `FRUSURLScheme.resolveCrossRefTarget(_:volumeId:)`, and each
/// kind it reads leads by the owner's rule:
/// - **A document** leads to its first entry where the collection holds it: a document entered twice is two places
///   (#2004), and a reference leads to the first, as a term's link leads to the first row that lists it (L52). Where the
///   collection does not hold it, to its page on history.state.gov (`FRUSCanonicalURL.url(volumeId:documentId:)`), which
///   names any division by its id: a chapter or a front-matter section, as a document.
/// - **A note of a document** leads to the note where the collection holds the document and prints the note at its first
///   entry, else to the document, as above: history.state.gov names a note by its place in its page, not by its id.
/// - **A printed page** leads to the document the index settled it to (decision 190: `one`, `range`, `number` or `day`),
///   as a reference to that document does, where every row the index stores for the citing document's references to that
///   page settled the same one (``settledPages(_:)``). Otherwise — a page several documents share whose note names none
///   (`first`, the index's pick, set aside), a page the index left on its page ("ff.", a range across documents, a page
///   naming nothing), or a page the citing document cites twice with two outcomes — to the page itself on
///   history.state.gov, `…/{volume}/pg_{n}`, the address the site gives a page as it gives a document its own (200 for
///   `frus1961-63v06/pg_315` on 2026-11-29, which shows the page and offers *Show Documents on this Page*, 404 for a page
///   the volume does not have). A page is never led to the index's pick as though the editors had cited it.
/// - **A page of the front matter** (`#pg_III`) leads to that page on history.state.gov, by the anchor as the reference
///   writes it, the page break's own id.
/// - **A page break a reference names by its id** (`CrossRefDestination.pageAnchor`: `frus1943CairoTehran`'s two charts,
///   `#pg-seq-299-chart-1`, plates inside d225) leads where a printed page leads (L75, the owner's answer of 2026-11-29
///   refusing decision 344, "Link them in exports"): to the place of the document that holds the break, where the
///   collection holds it, by the index's `page_break_holders` (the export document's `settledPages` holds it, which the
///   assembly fills from the host's pipeline); and
///   otherwise to the break's own page on history.state.gov, `…/{volume}/{break id}`, which shows the plate's scan and
///   offers *Show Documents on this Page* (200 for both charts on 2026-11-29). A document's place is the finest the three
///   formats name; the chart prints in its subenclosure there.
/// - **A whole volume** leads to the volume's page on history.state.gov (`FRUSCanonicalURL.volumeURL(volumeId:)`), which
///   answers for a volume the catalogue does not hold too.
/// - **An index's "See" reference** leads to its entry where the citing document prints it, which only an index does; a
///   format that holds no place for an entry writes the reference's words.
/// - **An outside address** (`http`, `https`, `mailto`) leads to itself.
/// - **Nothing navigable** (a note of the same document by its bare id, a figure, an anchor the grammar does not read),
///   and a reference the index marks broken, lead nowhere: each format writes the reference's words, as the web page
///   writes a term it has no row for (L52).
///
/// Measured by L51 over a full index at version 76: of the references not marked broken, 79,555 name a document (70,262
/// in their own volume), 74,430 a page a pass settled to one, 12,492 a page several documents share whose note names
/// none, 19,355 a page left on its page, and 7,179 a whole volume. Of the 102,426 pairs of a citing document and a page
/// it cites, 258 hold rows with two outcomes (547 rows), and their references lead to the page.
///
/// Version history:
///   1.0 — L68: initial implementation
///   1.1 — L72 (#2075), on merging v2: a page break named by its id (`CrossRefDestination.pageAnchor`) leads
///          nowhere, as it did while the grammar read it as `.unresolved`
///   1.2 — L75 (the owner's answer refusing decision 344): a page break named by its id leads to the document that
///          holds it where the collection holds that document, else to the break's page on history.state.gov
///   1.3 — L107 (#2105): `Destination.indexEntry`'s documentation says where on the page an entry is: in the citing
///          document itself, so in each copy of an index entered twice its own
///   1.4 — L113 (#2107): a page the index did not settle leads to the address `FRUSCanonicalURL.pageURL(volumeId:page:)`
///          gives, the one rule the readers' offer of a printed page reads too; the address is the one it was
///   1.5 — L173: `forEachNode(in:_:)` walks into words of the book's own (`.printedMark`)
public struct CollectionCrossReferences: Sendable, Equatable {

    /// Where a reference leads.
    public enum Destination: Sendable, Equatable {
        /// The place of the export's document numbered `number`, the export's documents counted from 1 in their order:
        /// the first entry of the document cited.
        case document(number: Int)
        /// A note the export prints: the note keyed `key` (`FRUSRenderNode.footnoteDOMKey(id:sequentialNumber:)`,
        /// `x-d16fn2`) of the document numbered `number`, at that document's place.
        case note(number: Int, key: String)
        /// An entry of a back-of-volume index that the citing document prints: the item whose `xml:id` is `id`, in the
        /// citing document itself, so in each copy of an index entered twice its own (L107).
        case indexEntry(id: String)
        /// An address outside the export: a document's, a page's or a volume's page on history.state.gov, or the
        /// reference's own address.
        case web(URL)
    }

    /// A page a reference cites, as the index stores it: the page's volume and its anchor (`pg_387`).
    public struct Page: Hashable, Sendable {
        /// The volume the page is in.
        public let volumeId: String
        /// The page's anchor, its page break's id, as the reference names it after its `#`.
        public let pageId: String

        /// A page as given.
        public init(volumeId: String, pageId: String) {
            self.volumeId = volumeId
            self.pageId = pageId
        }
    }

    /// A note a reference leads to: the document's number in the export and the note's key.
    public struct Note: Hashable, Sendable {
        /// The number of the document whose first entry prints the note.
        public let number: Int
        /// The note's key (`FRUSRenderNode.footnoteDOMKey(id:sequentialNumber:)`).
        public let key: String

        /// A note as given.
        public init(number: Int, key: String) {
            self.number = number
            self.key = key
        }
    }

    /// The number of each document's first entry, by its volume, then by its id.
    private var numbers: [String: [String: Int]] = [:]
    /// The keys of the notes each document prints at its first entry, by `"volumeId/documentId"`.
    private var printedNotes: [String: Set<String>] = [:]
    /// The document each document's page references settle to, by `"volumeId/documentId"` (``settledPages(_:)``).
    private var pages: [String: [Page: String]] = [:]
    /// The ids of the index entries each document prints, by `"volumeId/documentId"`.
    private var indexEntries: [String: Set<String>] = [:]

    /// The notes a reference on the page leads to, which a format that names each note's place names: Word's bookmarks,
    /// the PDF's destinations. The web page's notes carry their ids whether or not a reference leads to one.
    public private(set) var notesLinked: Set<Note> = []

    /// No document: every reference leads to history.state.gov or to its own address.
    public init() {}

    /// The destinations of `plan`'s references: its documents, numbered in its order, each held at its first entry, with
    /// the notes that entry's plan prints (its text's `FootnotePrinting`, of the notes its render model holds at the top
    /// level; a note printed inside another is no place of its own), the index entries it prints, and the pages its
    /// references settle to (`CollectionExportDocument.settledPages`).
    ///
    /// - Parameter plan: The export's plan.
    public init(plan: CollectionExportPlan) {
        var number = 0
        var held: [CollectionExportDocument] = []
        for planned in plan.items {
            guard case .document(let doc) = planned.item else { continue }
            number += 1
            guard numbers[doc.volumeId]?[doc.documentId] == nil else { continue }
            numbers[doc.volumeId, default: [:]][doc.documentId] = number
            held.append(doc)
            let key = Self.key(doc.volumeId, doc.documentId)
            pages[key] = doc.settledPages
            guard let model = doc.renderModel,
                  let drawing = planned.document?.lines.first(where: { $0.role == .text })?.drawing else { continue }
            printedNotes[key] = Set(model.footnotes.compactMap { note -> String? in
                guard case .footnoteBody(let id, _, _, let seq, _, _) = note else { return nil }
                let noteKey = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
                return drawing.footnotes.prints(noteKey) ? noteKey : nil
            })
            indexEntries[key] = Self.indexEntryIds(in: model.bodyNodes)
        }
        for doc in held {
            guard let model = doc.renderModel else { continue }
            for target in Self.targets(in: model) {
                if case .note(let number, let key)? = destination(of: target, inDocumentOf: doc.volumeId, doc.documentId) {
                    notesLinked.insert(Note(number: number, key: key))
                }
            }
        }
    }

    /// Where a reference whose target is `target`, as the document writes it, in the document `documentId` of
    /// `volumeId`, leads; `nil` where it leads nowhere and the formats write its words (the type's comment has the rule).
    /// A reference the index marks broken is not asked: it leads nowhere.
    ///
    /// - Parameters:
    ///   - target: The reference's `@target`, verbatim: `#d7`, `#d16fn2`, `frus1961-63v14#pg_387`, `frus1961-63v05`.
    ///   - volumeId: The citing document's volume, which a target with no volume of its own names.
    ///   - documentId: The citing document's id.
    public func destination(of target: String, inDocumentOf volumeId: String, _ documentId: String) -> Destination? {
        let citing = Self.key(volumeId, documentId)
        switch FRUSURLScheme.resolveCrossRefTarget(target, volumeId: volumeId) {
        case .document(let volume, let document):
            return place(of: document, in: volume ?? volumeId)
        case .footnote(let volume, let document, let anchor):
            let volume = volume ?? volumeId
            let key = FRUSRenderNode.footnoteDOMKey(id: anchor, sequentialNumber: 0)
            if let number = numbers[volume]?[document], printedNotes[Self.key(volume, document)]?.contains(key) == true {
                return .note(number: number, key: key)
            }
            return place(of: document, in: volume)
        case .page(let volume, let page):
            let volume = volume ?? volumeId
            if let settled = pages[citing]?[Page(volumeId: volume, pageId: Self.anchor(of: target))] {
                return place(of: settled, in: volume)
            }
            return FRUSCanonicalURL.pageURL(volumeId: volume, page: String(page)).map(Destination.web)
        case .romanPage(let volume, _):
            return FRUSCanonicalURL.url(volumeId: volume ?? volumeId, documentId: Self.anchor(of: target))
                .map(Destination.web)
        case .volume(let volume):
            return FRUSCanonicalURL.volumeURL(volumeId: volume).map(Destination.web)
        case .indexEntry(_, let anchor):
            return indexEntries[citing]?.contains(anchor) == true ? .indexEntry(id: anchor) : nil
        case .external(let url):
            return .web(url)
        case .pageAnchor(let volume, let anchor):
            let volume = volume ?? volumeId
            if let holder = pages[citing]?[Page(volumeId: volume, pageId: anchor)], let number = numbers[volume]?[holder] {
                return .document(number: number)
            }
            return FRUSCanonicalURL.url(volumeId: volume, documentId: anchor).map(Destination.web)
        case .unresolved:
            return nil
        }
    }

    /// The document `documentId` of `volumeId`: its first entry's place where the collection holds it, else its page on
    /// history.state.gov.
    private func place(of documentId: String, in volumeId: String) -> Destination? {
        if let number = numbers[volumeId]?[documentId] { return .document(number: number) }
        return FRUSCanonicalURL.url(volumeId: volumeId, documentId: documentId).map(Destination.web)
    }

    /// The document each page `references` cite settles to (decision 190), by the page: where every row the index stores
    /// for a reference to that page settled the same document (`one`, `range`, `number` or `day`). A page any of whose
    /// rows is the index's pick (`first`), or left on its page, or which two rows settle to two documents, is not listed,
    /// so its references lead to the page itself. `references` are one document's, as
    /// `CrossReferenceStore.citedReferences(forDocuments:)` reads them; a row that names no page is passed over.
    ///
    /// - Parameter references: The citing document's references.
    /// - Returns: The settled document's id by page.
    public static func settledPages(_ references: [CitedReference]) -> [Page: String] {
        var outcomes: [Page: Set<String>] = [:]
        let settling: Set<PageSpanResolver.PageResolution> = [.one, .range, .number, .day]
        for reference in references {
            let pageId: String
            let outcome: String
            if let cited = reference.citedPageId {
                pageId = cited
                // An empty outcome stands for a page left open: no document id is empty.
                outcome = reference.pageResolution.map(settling.contains) == true ? reference.targetDocumentId : ""
            } else if reference.targetDocumentId.hasPrefix("pg") {
                pageId = reference.targetDocumentId
                outcome = ""
            } else {
                continue
            }
            outcomes[Page(volumeId: reference.targetVolumeId, pageId: pageId), default: []].insert(outcome)
        }
        return outcomes.compactMapValues { found in
            guard found.count == 1, let only = found.first, !only.isEmpty else { return nil }
            return only
        }
    }

    /// The target of every cross-reference `model` holds that the index does not mark broken, in its body and its
    /// notes, each once, in the order they come.
    public static func targets(in model: FRUSDocumentRenderModel) -> [String] {
        var targets: [String] = []
        var seen: Set<String> = []
        forEachNode(in: model.bodyNodes + model.footnotes) { node in
            if case .crossRefLink(let target, _, .none, _, _) = node, seen.insert(target).inserted {
                targets.append(target)
            }
        }
        return targets
    }

    /// The `xml:id` of every list item among `nodes`, at any depth: the entries of an index, which its "See"
    /// references name.
    static func indexEntryIds(in nodes: [FRUSRenderNode]) -> Set<String> {
        var ids: Set<String> = []
        forEachNode(in: nodes) { node in
            if case .listBlock(_, _, let items, _) = node { ids.formUnion(items.compactMap(\.id)) }
        }
        return ids
    }

    /// Calls `visit` with each of `nodes` and each node inside one, in document order: the contents of formatting, links,
    /// blocks, a note's body, a table's caption and cells, a list's heading, labels and items, and a figure's head and
    /// captions.
    static func forEachNode(in nodes: [FRUSRenderNode], _ visit: (FRUSRenderNode) -> Void) {
        func walk(_ nodes: [FRUSRenderNode]) {
            for node in nodes {
                visit(node)
                switch node {
                case .heading(let c), .dateline(let c), .letterOpener(let c), .letterCloser(let c),
                     .salutation(let c), .paragraph(let c), .boldText(let c), .italicText(let c),
                     .smallCapsText(let c), .underlineText(let c), .termText(let c), .suppliedText(let c),
                     .sicText(let c), .corrText(let c), .editorialNoteBlock(let c), .titlePageBlock(let c),
                     .attachmentHeading(let c), .attachmentBlock(_, let c), .unknown(_, let c), .printedMark(let c),
                     .persNameLink(_, let c, _), .glossLink(_, let c, _), .crossRefLink(_, _, _, _, let c),
                     .footnoteBody(_, _, _, _, _, let c):
                    walk(c)
                case .tableBlock(let caption, let rows):
                    walk(caption ?? [])
                    for row in rows { for cell in row { walk(cell.children) } }
                case .listBlock(_, let heading, let items, let trailing):
                    walk(heading ?? [])
                    for item in items {
                        for lead in item.lead {
                            switch lead { case .label(let c), .other(let c): walk(c) }
                        }
                        walk(item.children)
                    }
                    for lead in trailing {
                        switch lead { case .label(let c), .other(let c): walk(c) }
                    }
                case .figureBlock(let figure):
                    walk(figure.head ?? [])
                    figure.captions.forEach(walk)
                case .plainText, .formulaText, .lineBreak, .elementSpace, .pageBreak, .footnoteMarker:
                    break
                }
            }
        }
        walk(nodes)
    }

    /// The part of `target` after its `#`, or the whole of it where it has none: the anchor the index stores.
    static func anchor(of target: String) -> String {
        let trimmed = target.trimmingCharacters(in: .whitespaces)
        guard let hash = trimmed.firstIndex(of: "#") else { return trimmed }
        return String(trimmed[trimmed.index(after: hash)...])
    }

    /// A document's key in the maps: `"volumeId/documentId"`.
    private static func key(_ volumeId: String, _ documentId: String) -> String { "\(volumeId)/\(documentId)" }
}
