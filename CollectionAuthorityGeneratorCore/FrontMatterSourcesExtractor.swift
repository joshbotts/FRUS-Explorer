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

/// One row of a volume's front-matter Sources section, with the Phase-3 match keys.
///
/// Mirrors the app's `VolumeSourceEntry` (`FRUSDocumentParser.swift`): the same
/// `kind` / `depth` / `isHeading` structure and the same key columns
/// (`lotFileNorm` via `SourceNoteParser.lotFileNorm`, `decimalClass` via
/// `SourceNoteParser.decimalClassKey`, repository / record-group **inheritance** down
/// the outline), so authority identity always agrees with the keys the app writes to
/// `volume_sources` at index time.
public struct FrontSourceRow: Sendable, Equatable {
    /// Row kind, mirroring the app's `VolumeSourceKind`.
    public enum Kind: String, Sendable { case prose, item, bibliography }
    /// Row kind.
    public let kind: Kind
    /// Outline nesting depth (0 = a top-level collection).
    public let depth: Int
    /// Whether the item wrapped a `<hi rend="strong">` heading.
    public let isHeading: Bool
    /// Repository keyword (own or inherited from ancestor headings).
    public let repository: String?
    /// Record-group number (own or inherited).
    public let recordGroup: String?
    /// Raw lot-file number (formatting preserved), from the shared lot grammar.
    public let lotFile: String?
    /// Canonical compact lot key (`SourceNoteParser.lotFileNorm`).
    public let lotFileNorm: String?
    /// Decimal / subject-numeric class key (`SourceNoteParser.decimalClassKey` form).
    public let decimalClass: String?
    /// The row's own text as the page prints it (`CollectionKeying.printedRow`), excluding nested child items.
    public let text: String
    /// The text of the `<hi>` the row's text opens with — printed as a heading — or `nil`.
    /// `ReferenceBuilder` keeps the same sibling scope from it that the extractor does (#1466).
    public var styledLead: String?
}

/// Parses a FRUS volume's front-matter Sources section into flat, document-order rows
/// with the Phase-3 match keys.
///
/// A faithful port of the app's post-Phase-3 `SourcesParserDelegate`
/// (`FRUSDocumentParser.swift`), kept as a standalone port because the app's delegate is
/// private to the app target (the established generator precedent —
/// `VolumeSourcesIndexGeneratorCore.VolumeSourcesExtractor` is the pre-Phase-3 port that
/// feeds the schema-v2 `volume-sources-index.json`; this one carries the Phase-3
/// grammar). **All key-producing rules live in `SourceNoteKit`** — the shared lot
/// grammar (`firstLotReference`), `lotFileNorm`, and `decimalClassKey` — so a key
/// derived here and the same row keyed by the app at index time are identical by
/// construction, and so do the rule for a volume's published works,
/// `CollectionKeying.PublishedSourcesPart` (decision 1154), and the one for the spaces in a row's text,
/// `CollectionKeying.printedRow` (the owner's answer 797). Ported structure: outline inheritance
/// (repository / record group walk up the open-item stack), bibliography detection (whole-section
/// `listofworks` / published-sources heads, and the published part), heading flags, and pre-order
/// emission. **Not ported:** the promotion of flush-left paragraphs to collection rows in a volume
/// with no `<item>` (#668), so such a volume's collections stay `.prose` here.
public final class FrontMatterSourcesExtractor: NSObject, XMLParserDelegate, @unchecked Sendable {

    /// Extracts the Sources rows from a volume's TEI XML. Returns an empty array when
    /// the volume has no recognizable sources section.
    public static func extract(fromXML data: Data) -> [FrontSourceRow] {
        let delegate = FrontMatterSourcesExtractor()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        _ = parser.parse()
        return delegate.entries
    }

    /// Flat, document-order rows accumulated across all matching sections.
    public private(set) var entries: [FrontSourceRow] = []

    private var inSourcesSection = false
    private var elementDepth = 0
    private var sectionDepth = -1

    private var sectionIsBibliography = false
    /// The published part of the section, open or not — the app delegate's `publishedPart`.
    private var publishedPart = CollectionKeying.PublishedSourcesPart()

    private var inSectionHead = false
    private var sectionHeadBuffer = ""

    private var openCounter = 0
    private var collected: [(order: Int, row: FrontSourceRow)] = []

    private var inProse = false
    private var proseBuffer = ""
    private var proseOrder = 0

    private struct ItemFrame {
        var text = ""
        var isHeading = false
        let depth: Int
        let order: Int
        /// The childless repository heading printed before this item in its own list (#1466).
        let siblingHeading: String?
        /// Whether a child `<item>` opened inside this one.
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

    /// A `<p>` open inside an item, whose words may be the published part's heading — the app delegate's
    /// `ItemParagraph`.
    private struct ItemParagraph {
        let item: Int
        let order: Int
        let textBefore: String
    }
    private var itemParagraph: ItemParagraph?

    /// Per open list, the childless repository heading now scoping the items after it (#1466) —
    /// the app delegate's `siblingHeadings`.
    private var siblingHeadings: [String?] = [nil]

    /// The element depth of a nested apparatus division being skipped (#1469), else `nil` — the
    /// app delegate's `apparatusDepth`.
    private var apparatusDepth: Int?

    private static let rgPat = try? NSRegularExpression(
        pattern: #"\bRG\s+(\d+\w*)\b|\bRecord Group\s+(\d+)\b"#, options: .caseInsensitive)

    // Matches the app delegate (excludes "listofabbreviations", a terms glossary).
    private static let sourceSectionTypes: Set<String> = [
        "sources", "listofworks", "sources-and-abbreviations"
    ]

    /// Opens the sources section, tracks lists/items/heads, and flags headings.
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
            if let item = itemStack.indices.last {
                openCounter += 1
                itemParagraph = ItemParagraph(item: item, order: openCounter, textBefore: itemStack[item].text)
            } else {
                openCounter += 1
                proseOrder = openCounter
                inProse = true
                proseBuffer = ""
            }
        case "hi":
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

    /// Adds to the innermost open item, the section head or the paragraph what a tag leaves there, where an element opens and
    /// where it closes (`CollectionKeying.rowEdge`). `CollectionKeying.printedRow` settles whether it's a space.
    ///
    /// With nothing added, a row that another element interrupts ran its two halves together: `frus1969-76ve07`'s "Lot 72 D
    /// 70<p>Pakistan political files" was "Lot 72 D 70Pakistan political files" (#832a). With a space at every tag, which this
    /// reader put there until index version 81, "INR/GGI Files" was "INR /GGI Files", and 503 of the list's names and 104 of
    /// its sub-series held a space that no page prints.
    private func appendEdge(of element: String) {
        let edge = CollectionKeying.rowEdge(of: element)
        if let item = itemStack.indices.last {
            itemStack[item].text += edge
            if itemStack[item].leadDepth != nil { itemStack[item].styledLead? += edge }
        } else if inSectionHead {
            sectionHeadBuffer += edge
        } else if inProse {
            proseBuffer += edge
        }
    }

    /// Routes character data to the innermost open item, the section head, or prose.
    public func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inSourcesSection, apparatusDepth == nil else { return }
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

    /// Emits rows on item/paragraph close and finishes the section in pre-order.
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
                    let row: FrontSourceRow
                    if sectionIsBibliography || frame.isPublishedWork {
                        row = FrontSourceRow(kind: .bibliography, depth: frame.depth,
                                             isHeading: frame.isHeading, repository: nil,
                                             recordGroup: nil, lotFile: nil, lotFileNorm: nil,
                                             decimalClass: nil, text: text)
                    } else {
                        // A childless heading printed before an item scopes it too (#1466).
                        let ancestors = CollectionKeying.scopeTexts(
                            open: itemStack.map(\.scope), closing: frame.scope)
                        row = frame.opensPublishedPart
                            ? Self.makeProseRow(text)
                            : Self.makeItemRow(text: text, textWithSpaces: Self.withSpaceAtEveryTag(frame.text),
                                               depth: frame.depth,
                                               isHeading: frame.isHeading,
                                               ancestorTexts: ancestors,
                                               styledLead: frame.scope.styledLead)
                        siblingHeadings[siblingHeadings.count - 1] = CollectionKeying.siblingHeading(
                            after: frame.scope, hadChildItems: frame.hasChildItems,
                            current: siblingHeadings.last ?? nil)
                    }
                    collected.append((frame.order, row))
                }
            }
        case "p":
            if inProse && itemStack.isEmpty {
                let text = CollectionKeying.printedRow(proseBuffer)
                if !text.isEmpty {
                    collected.append((proseOrder, Self.makeProseRow(text, kind: proseKind(for: text))))
                }
                inProse = false
                proseBuffer = ""
            } else if let paragraph = itemParagraph, paragraph.item == itemStack.count - 1 {
                itemParagraph = nil
                let words = CollectionKeying.printedRow(
                    String(itemStack[paragraph.item].text.dropFirst(paragraph.textBefore.count)))
                if publishedPart.read(words, inItem: paragraph.item) == .published {
                    itemStack[paragraph.item].text = paragraph.textBefore
                    collected.append((paragraph.order, Self.makeProseRow(words)))
                }
            }
        default:
            break
        }

        if elementDepth <= sectionDepth {
            entries.append(contentsOf: collected.sorted { $0.order < $1.order }.map(\.row))
            collected.removeAll()
            inSourcesSection = false
            sectionDepth = -1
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

    /// Prose-vs-bibliography routing for top-level paragraphs — the app delegate's `proseKind(for:)`.
    private func proseKind(for text: String) -> FrontSourceRow.Kind {
        if sectionIsBibliography { return .bibliography }
        if publishedPart.read(text, inItem: nil) != nil { return .prose }
        return publishedPart.isOpen ? .bibliography : .prose
    }

    /// A row for a paragraph, or for a heading, which carries no keys.
    private static func makeProseRow(_ text: String, kind: FrontSourceRow.Kind = .prose) -> FrontSourceRow {
        FrontSourceRow(kind: kind, depth: 0, isHeading: false, repository: nil, recordGroup: nil,
                       lotFile: nil, lotFileNorm: nil, decimalClass: nil, text: text)
    }

    /// A row's text with a space at every tag, where ``CollectionKeying/printedRow(_:)`` leaves most of them out.
    static func withSpaceAtEveryTag(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Builds an `.item` row: keys from the node's own text, with record group and
    /// repository inherited from ancestor headings (innermost first) — the app
    /// delegate's `makeItemEntry` without the series-name heuristic (the authority
    /// clusters on leading segments, not the heuristic tail). `ancestorTexts` includes the
    /// childless headings `CollectionKeying.scopeTexts` lets reach the row (#1466), and
    /// `styledLead` rides on the row so `ReferenceBuilder` can keep the same scope.
    ///
    /// `textWithSpaces` is the row's text with a space at every tag, and a file class is read from it first. The documents'
    /// notes keep a space beside a dash at a tag, so 14 of them store the class `INCO DRUGS TUR` ("INCO –DRUGS TUR"). Read
    /// from the printed text the row would be `INCO-DRUGS TUR`, a class that no document has.
    static func makeItemRow(text: String, textWithSpaces: String? = nil, depth: Int, isHeading: Bool,
                            ancestorTexts: [String], styledLead: String? = nil) -> FrontSourceRow {
        var rg = extractRecordGroup(from: text)
        var repo = extractRepository(from: text)
        let lot = SourceNoteParser.firstLotReference(in: text)?.lotNumber

        if rg == nil || repo == nil {
            for ancestor in ancestorTexts.reversed() {
                if rg == nil { rg = extractRecordGroup(from: ancestor) }
                // A heading's full name where it carries no keyword (`Princeton University
                // Library`), as the app's parser reads it (2026-09-28 audit, folded into #1514).
                if repo == nil {
                    repo = extractRepository(from: ancestor)
                        ?? CollectionKeying.bridgedRepository(ofHeading: ancestor)
                }
                if rg != nil && repo != nil { break }
            }
        }

        let decimalClass = (lot == nil) ? textWithSpaces.flatMap(classLeafKey(from:)) ?? classLeafKey(from: text) : nil

        return FrontSourceRow(kind: .item, depth: depth, isHeading: isHeading,
                              repository: repo, recordGroup: rg, lotFile: lot,
                              lotFileNorm: lot.map { SourceNoteParser.lotFileNorm($0) },
                              decimalClass: decimalClass, text: text, styledLead: styledLead)
    }

    /// Extracts a record-group number (`RG 59`, `Record Group 84`) from `text`, or `nil`.
    static func extractRecordGroup(from text: String) -> String? {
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

    /// Repository keywords in match-priority order — identical to the app delegate's
    /// `repoKeywords`, so inherited repository identity matches the runtime rows.
    /// Shared through `SourceNoteKit.CollectionKeying` (Phase 4 step 2) so the app's
    /// authority lookups canonicalize repositories with the same list.
    public static let repoKeywords = CollectionKeying.repositoryKeywords

    /// Extracts the first repository keyword found in `text`, or `nil`.
    static func extractRepository(from text: String) -> String? {
        for keyword in repoKeywords where text.range(of: keyword, options: .caseInsensitive) != nil {
            return keyword
        }
        return nil
    }

    /// The decimal / subject-numeric class key for a class-leaf entry — the app
    /// delegate's `classLeafKey` (after-final-colon candidate first, then
    /// before-first-colon; semicolon lists; comma-described leading segment), gated by
    /// the shared `SourceNoteParser.frontMatterClassKey`, which since index version 70 reads a
    /// Subject-Numeric file with no subject number and one continued after a slash as the app's
    /// delegate does.
    static func classLeafKey(from text: String) -> String? {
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
        // Index version 70: a file with no subject number that LEADS the row, as the app's delegate
        // reads it, and never one named inside a row's prose or list.
        let leading = text.components(separatedBy: CharacterSet(charactersIn: ":;,")).first ?? text
        return SourceNoteParser.frontMatterPrimarySubjectKey(leading: leading)
    }
}
