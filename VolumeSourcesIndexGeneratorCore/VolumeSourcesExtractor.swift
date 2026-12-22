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
import SourceNoteKit

/// One row extracted from a volume's front-matter Sources section: a narrative prose
/// paragraph, a node in the archival-collection outline, or a published work.
///
/// Mirrors the app's `VolumeSourceEntry` (`FRUSDocumentParser.swift`) so the harvested
/// authority matches what the app parses at index time. Kept as a standalone port because
/// the app's parser lives in the app target, and the generators reimplement TEI parsing
/// (as `ManifestGeneratorCore` does for volume headers).
public struct SourceRow: Sendable, Equatable {
    /// Row kind, mirroring the app's `VolumeSourceKind`. The runner builds its outline from the `.item` rows alone, so a
    /// `.bibliography` row reaches nothing in `volume-sources-index.json` (decision 1154).
    public enum Kind: String, Sendable { case prose, item, bibliography }
    public let kind: Kind
    public let depth: Int
    public let isHeading: Bool
    public let recordGroup: String?
    public let lotFile: String?
    public let repository: String?
    /// The raw CIA Job number (#733), formatting and dash variant preserved — a container
    /// identifier in its own right, kept out of `lotFile` because `lotFile` is looked up
    /// against `central-files-index.json`'s lot table and a job number is not a lot.
    public var jobNumber: String? = nil
    /// The row's own text as the page prints it (`CollectionKeying.printedRow`), excluding any nested child items.
    public let text: String
}

/// Parses a FRUS volume's front-matter Sources section into flat, document-order rows.
///
/// A faithful port of the app's corrected `SourcesParserDelegate`: it separates narrative
/// `<p>` prose from the nested `<list>`/`<item>` archival-collection tree, captures each
/// item's own text (excluding child items), flags `<hi rend="strong">` headings, and emits
/// rows in document (pre-order) order (items close inner-first, so it sorts by an
/// open-order index). A volume's published works are `.bibliography`, by the rule all three Sources
/// parsers follow, `CollectionKeying.PublishedSourcesPart`, and a row's text is joined by their one
/// rule too, `CollectionKeying.printedRow`.
public final class VolumeSourcesExtractor: NSObject, XMLParserDelegate, @unchecked Sendable {

    /// Extracts the Sources rows from a volume's TEI XML. Returns an empty array when the
    /// volume has no recognizable sources section.
    public static func extract(fromXML data: Data) -> [SourceRow] {
        let delegate = VolumeSourcesExtractor()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        _ = parser.parse()
        return delegate.entries
    }

    private var entries: [SourceRow] = []

    private var inSourcesSection = false
    private var elementDepth = 0
    private var sectionDepth = -1

    private var openCounter = 0
    private var collected: [(order: Int, row: SourceRow)] = []

    private var inProse = false
    private var proseBuffer = ""
    private var proseOrder = 0

    /// Whether this section emitted any `<item>` row (#668).
    private var sawItemRow = false
    /// Orders of the prose rows this section produced from a `<p rend="flushleft">`.
    private var flushLeftOrders: Set<Int> = []
    /// Whether the paragraph currently open carries `rend="flushleft"`.
    private var proseIsFlushLeft = false
    /// Whether the current section is entirely a published-works bibliography — the app delegate's
    /// `sectionIsBibliography`: a `listofworks` div, or a `Published sources` `<head>`.
    private var sectionIsBibliography = false
    /// The published part of the section, open or not — the app delegate's `publishedPart`. Its rows are
    /// `.bibliography`, which also keeps them from being promoted below: omitting it would file
    /// `Dean Acheson, Present at the Creation` as an archival collection.
    private var publishedPart = CollectionKeying.PublishedSourcesPart()
    /// Whether a `<head>` is open at section level, and its accumulating text.
    private var inSectionHead = false
    private var sectionHeadBuffer = ""

    private struct ItemFrame {
        var text = ""
        var isHeading = false
        let depth: Int
        let order: Int
        /// Whether a child `<item>` opened inside this one.
        var hasChildItems = false
        /// Whether the item opened inside the published part, and so is a published work.
        var isPublishedWork: Bool
        /// Whether the item's own words are the published part's heading, with the books in its list.
        var opensPublishedPart = false
    }
    private var itemStack: [ItemFrame] = []
    private var listDepth = 0

    /// A `<p>` open inside an item, whose words may be the published part's heading — the app delegate's
    /// `ItemParagraph`.
    private struct ItemParagraph {
        let item: Int
        let order: Int
        let textBefore: String
    }
    private var itemParagraph: ItemParagraph?

    /// The element depth of a nested apparatus division being skipped (#1469), else `nil`.
    private var apparatusDepth: Int?

    private static let rgPat = try? NSRegularExpression(
        pattern: #"\bRG\s+(\d+\w*)\b|\bRecord Group\s+(\d+)\b"#, options: .caseInsensitive)
    // The lot grammar is NOT declared here any more (#733). It used to be
    // `#"\bLot\s+([\w\s\-]+?D\s*\d+)\b"#` — D-designator only — which is the regex the app
    // replaced at index version 18, and keeping the old one here meant this generator and the app
    // disagreed about what a lot is. Measured against the app's own table: **249 rows across 75
    // volumes** carry a lot this pattern cannot see, 225 of them F-designator posts
    // (`London Embassy Files, Lot 59 F 59`), plus A, M and B designators. Those collections were
    // simply absent from the bundled index. `SourceNoteParser.firstLotReference(in:)` is the one
    // grammar both sides now use.

    // Matches the app's post-review set (excludes "listofabbreviations", a terms glossary).
    private static let sourceSectionTypes: Set<String> = [
        "sources", "listofworks", "sources-and-abbreviations"
    ]

    public func parser(_ parser: XMLParser,
                       didStartElement elementName: String,
                       namespaceURI: String?,
                       qualifiedName qName: String?,
                       attributes attributeDict: [String: String] = [:]) {
        elementDepth += 1
        if !inSourcesSection {
            let type    = attributeDict["type"]?.lowercased() ?? ""
            let subtype = attributeDict["subtype"]?.lowercased() ?? ""
            let xmlId   = attributeDict["xml:id"]?.lowercased() ?? ""
            let matchedKind: String? = elementName == "div"
                ? [type, subtype, xmlId].first { Self.sourceSectionTypes.contains($0) }
                : nil
            if matchedKind != nil || elementName == "listBibl" {
                inSourcesSection = true
                sectionDepth     = elementDepth
                sectionIsBibliography = (matchedKind == "listofworks")
                return
            }
        }
        guard inSourcesSection, apparatusDepth == nil else { return }
        // A persons or abbreviations list nested inside the division is not a list of sources
        // (#1469) — the shared rule the app's `SourcesParserDelegate` applies.
        if elementName == "div" {
            if CollectionKeying.isApparatusDivision(attributeDict) {
                apparatusDepth = elementDepth
                return
            }
            publishedPart.divisionOpened()
        }
        appendEdge(of: elementName)
        switch elementName {
        case "list":
            listDepth += 1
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
        case "item":
            openCounter += 1
            if !itemStack.isEmpty { itemStack[itemStack.count - 1].hasChildItems = true }
            itemStack.append(ItemFrame(depth: max(0, listDepth - 1), order: openCounter,
                                       isPublishedWork: publishedPart.isOpen))
        case "head":
            if itemStack.isEmpty {
                inSectionHead = true
                sectionHeadBuffer = ""
            }
        case "p":
            if let item = itemStack.indices.last {
                openCounter += 1
                itemParagraph = ItemParagraph(item: item, order: openCounter, textBefore: itemStack[item].text)
            } else {
                openCounter += 1
                proseOrder = openCounter
                inProse = true
                proseBuffer = ""
                proseIsFlushLeft = attributeDict["rend"]?.lowercased()
                    .contains("flushleft") ?? false
            }
        case "hi":
            if attributeDict["rend"]?.lowercased() == "strong", !itemStack.isEmpty {
                itemStack[itemStack.count - 1].isHeading = true
            }
        default:
            break
        }
    }

    public func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inSourcesSection, apparatusDepth == nil else { return }
        append(string)
    }

    /// Adds what a tag leaves in the open row's text (`CollectionKeying.rowEdge`), where an element opens and where it closes.
    private func appendEdge(of element: String) {
        append(CollectionKeying.rowEdge(of: element))
    }

    /// Adds `string` to the innermost open item, else to the section head or the open paragraph.
    private func append(_ string: String) {
        if !itemStack.isEmpty {
            itemStack[itemStack.count - 1].text += string
        } else if inSectionHead {
            sectionHeadBuffer += string
        } else if inProse {
            proseBuffer += string
        }
    }

    public func parser(_ parser: XMLParser,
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
        appendEdge(of: elementName)

        switch elementName {
        case "list":
            listDepth = max(0, listDepth - 1)
        case "head":
            if inSectionHead {
                // A whole published-works section (`<head>Published sources</head>` —
                // frus1969-76v34/v36, whose books are flushleft paragraphs with no `<item>`
                // in sight). Without this the promotion below would turn every one of them
                // into an archival collection.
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
                    let row: SourceRow
                    if sectionIsBibliography || frame.isPublishedWork {
                        row = Self.makePlainRow(.bibliography, text, depth: frame.depth, isHeading: frame.isHeading)
                    } else if frame.opensPublishedPart {
                        row = Self.makePlainRow(.prose, text)
                    } else {
                        row = Self.makeItemRow(text: text, depth: frame.depth, isHeading: frame.isHeading)
                    }
                    collected.append((frame.order, row))
                    sawItemRow = true
                }
            }
        case "p":
            if inProse && itemStack.isEmpty {
                let text = CollectionKeying.printedRow(proseBuffer)
                if !text.isEmpty {
                    collected.append((proseOrder, Self.makePlainRow(rowKind(for: text), text)))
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
                    collected.append((paragraph.order, Self.makePlainRow(.prose, words)))
                }
            }
        default:
            break
        }

        if elementDepth <= sectionDepth {
            promoteFlushLeftHeadingsIfSectionHasNoItems()
            entries.append(contentsOf: collected.sorted { $0.order < $1.order }.map(\.row))
            collected.removeAll()
            inSourcesSection = false
            sectionDepth = -1
            inProse = false
            proseBuffer = ""
            proseIsFlushLeft = false
            sawItemRow = false
            flushLeftOrders.removeAll()
            sectionIsBibliography = false
            publishedPart = CollectionKeying.PublishedSourcesPart()
            inSectionHead = false
            sectionHeadBuffer = ""
            itemStack.removeAll()
            itemParagraph = nil
            listDepth = 0
            apparatusDepth = nil
        }
    }

    /// Promotes `<p rend="flushleft">` paragraphs to collection rows in a sources section
    /// that has no `<item>` outline at all (#668).
    ///
    /// The port of the app's `promoteFlushLeftHeadingsIfSectionHasNoItems()`, and it must
    /// stay one: the app parses this at index time while this builds
    /// `volume-sources-index.json`, and a volume that resolves in one and not the other is
    /// the exact split #668 reported. See the app's copy for the corpus measurement
    /// (15 volumes, 637 headings, 290 with a lot number) and the reasoning.
    ///
    /// Only `.prose` rows are promoted, so a published work, which is `.bibliography`, never is.
    ///
    /// ## One deliberate divergence from the app's copy
    /// Introduced by the #668 follow-up and **intended**; do not "restore parity" without reading
    /// this. The app absorbs each collection's following description paragraph into
    /// `VolumeSourceEntry.note`, so the browser can render the two together. This extractor leaves it
    /// a `.prose` row: `volume-sources-index.json` carries collections and their resolved NAIDs, never
    /// descriptions, so absorbing it here would change the row stream for no consumer.
    private func promoteFlushLeftHeadingsIfSectionHasNoItems() {
        guard !sawItemRow, !flushLeftOrders.isEmpty else { return }
        for index in collected.indices where flushLeftOrders.contains(collected[index].order) {
            let row = collected[index].row
            guard row.kind == .prose, !Self.isSectionTitle(row.text) else { continue }
            collected[index].row = Self.makeItemRow(text: row.text, depth: 0, isHeading: false)
        }
    }

    /// Whether a flushleft paragraph is one of the series' boilerplate section titles
    /// (`Sources for the Foreign Relations Series`) rather than a collection name.
    ///
    /// Measured over the promoted corpus: **6 of 30,920 item rows begin `Sources for `, and
    /// all six are those titles**. The app's `SourcesParserDelegate.isSectionTitle` is the
    /// same test; keep them together.
    public static func isSectionTitle(_ text: String) -> Bool {
        text.lowercased().hasPrefix("sources for ")
    }

    /// Whether a closing top-level paragraph is narrative or a published work — the app delegate's `proseKind(for:)`.
    private func rowKind(for text: String) -> SourceRow.Kind {
        if sectionIsBibliography { return .bibliography }
        if publishedPart.read(text, inItem: nil) != nil { return .prose }
        return publishedPart.isOpen ? .bibliography : .prose
    }

    /// A row that carries no keys: a paragraph, a heading or a published work.
    private static func makePlainRow(_ kind: SourceRow.Kind, _ text: String, depth: Int = 0,
                                     isHeading: Bool = false) -> SourceRow {
        SourceRow(kind: kind, depth: depth, isHeading: isHeading, recordGroup: nil, lotFile: nil,
                  repository: nil, text: text)
    }

    private static func makeItemRow(text: String, depth: Int, isHeading: Bool) -> SourceRow {
        var rg: String?
        if let regex = rgPat {
            let ns = NSRange(text.startIndex..., in: text)
            if let m = regex.firstMatch(in: text, range: ns) {
                if m.range(at: 1).location != NSNotFound, let r = Range(m.range(at: 1), in: text) {
                    rg = String(text[r])
                } else if m.range(at: 2).location != NSNotFound, let r = Range(m.range(at: 2), in: text) {
                    rg = String(text[r])
                }
            }
        }

        let lot = SourceNoteParser.firstLotReference(in: text)?.lotNumber

        // #733: the CIA Job number, from the same shared grammar the app and the document side
        // use. Read from the row's own text only — a job number identifies one container, so
        // inheriting it would key every sibling to the first child's collection.
        let job = SourceNoteParser.firstJobNumber(in: text)

        let repoKeywords = [
            "National Archives", "Library of Congress", "Washington National Records Center",
            "Kennedy Library", "Johnson Library", "Nixon", "Ford Library", "Carter Library",
            "Reagan Library", "Bush Library", "Clinton Library", "Eisenhower Library",
            "Truman Library", "Roosevelt Library", "Hoover Institution",
            "Central Intelligence Agency", "Department of State",
            "Department of Defense", "Naval Historical", "Center of Military History",
        ]
        var repo: String?
        for keyword in repoKeywords where text.range(of: keyword, options: .caseInsensitive) != nil {
            repo = keyword
            break
        }

        return SourceRow(kind: .item, depth: depth, isHeading: isHeading,
                         recordGroup: rg, lotFile: lot, repository: repo,
                         jobNumber: job, text: text)
    }
}
