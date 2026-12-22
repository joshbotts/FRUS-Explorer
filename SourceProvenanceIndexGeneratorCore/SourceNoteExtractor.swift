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

/// Extracts every per-document source note from a FRUS volume's TEI XML.
///
/// A FRUS document's source note is a TEI element carrying `type="source"` — primarily
/// `<note type="source">`, but also head-nested notes and `<p>`/`<seg type="source">`
/// (the app's `IndexingPipeline` locator chain is head/note/p/seg[@type="source"] then
/// head/note[@type="source"] then a top-level inline note). This delegate collects the
/// text content of *every* element whose `type` attribute equals `"source"`, which
/// captures the vast majority of the corpus's document source notes (a prior scan found
/// 268,750 across 522 volumes). Each note's text is whitespace-collapsed.
///
/// Nested source elements are handled by tracking the depth at which a source element
/// opened: characters accumulate into the outermost open source element, and a note is
/// emitted when that outermost element closes, so a `<note type="source">` wrapping an
/// inner typed element yields one note (its full text), not two overlapping ones.
///
/// ## A document not yet released has no source note (decision 906)
/// Where a chapter waits for clearance, the Office prints a division for each of its documents, tagged
/// `type="document-pending"`, with a heading ("Document 1") and a notice: "This document will be published once its
/// chapter has been cleared for publication." The notice carries `type="source"` as a source note does, and cites
/// nothing. So what stands in such a division isn't collected. The division decides, not the notice's words.
///
/// Version history:
///   1.0 — SA-3a (Session 2026-07-04): initial implementation
///   1.1 — 2026-11-10 (FRUS Explorer Light, S22b): `XMLParser` from FoundationXML behind `canImport`,
///         where Linux keeps it, and `parse()`'s unused result discarded with `_ =`, which Linux's
///         Foundation warns of, so the web edition compiles this core for check 8's comparator;
///         nothing changes on Apple platforms
///   1.2 — 2026-12 (plan of record row L171, decision 906): the notices the Office prints for documents not yet
///         released aren't collected
///   1.3 — 2026-12-22 (L171, the owner's answer 795): the caller passes the volume's id, and a volume of 1906 or
///         earlier yields nothing
///   1.4 — 2026-12-22 (L171, the owner's answer 795): a mark of the book's own ("[Attachment]") is no source note in a
///         later volume either
public final class SourceNoteExtractor: NSObject, XMLParserDelegate, @unchecked Sendable {

    /// Extracts the whitespace-collapsed text of every `type="source"` element from a
    /// volume's TEI XML. Returns an empty array when the volume has no source notes.
    ///
    /// A volume of 1906 or earlier has none, whatever it tags as one
    /// (`SourceNoteParser.volumeCanHaveSourceNotes(_:)`, the owner's answer 795). A later one tags 1,930 marks of the book's
    /// own as source notes, most of them over an attachment, and they aren't collected
    /// (`SourceNoteParser.isPrintedMark(_:)`).
    ///
    /// - Parameters:
    ///   - data: The raw TEI XML bytes.
    ///   - volumeId: The volume's id, the name of its file.
    /// - Returns: One string per source note, in document order.
    public static func extract(fromXML data: Data, volumeId: String) -> [String] {
        guard SourceNoteParser.volumeCanHaveSourceNotes(volumeId) else { return [] }
        let delegate = SourceNoteExtractor()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        _ = parser.parse()
        return delegate.notes
    }

    private var notes: [String] = []

    /// Current nesting depth of every open element.
    private var elementDepth = 0
    /// The depth at which the outermost currently-open source element started, or `nil`
    /// when not inside a source element.
    private var sourceDepth: Int?
    /// Accumulated characters for the currently-open source element.
    private var buffer = ""
    /// Those of them that stand in no footnote inside it: a mark can hold one, "[Attachment]" with the note *Top Secret*.
    private var ownWords = ""
    /// The depth at which the outermost footnote inside the source element started, or `nil` outside one.
    private var footnoteDepth: Int?
    /// The depth at which the open division of a document not yet released started, or `nil` outside one.
    private var pendingDepth: Int?

    public func parser(_ parser: XMLParser,
                       didStartElement elementName: String,
                       namespaceURI: String?,
                       qualifiedName qName: String?,
                       attributes attributeDict: [String: String] = [:]) {
        elementDepth += 1
        let type = attributeDict["type"]?.lowercased()
        if pendingDepth == nil, type == "document-pending" { pendingDepth = elementDepth }
        // Only latch the outermost source element; inner typed elements just contribute
        // their characters to the already-open buffer.
        if sourceDepth == nil, pendingDepth == nil, type == "source" {
            sourceDepth = elementDepth
            buffer = ""
            ownWords = ""
        } else if sourceDepth != nil, footnoteDepth == nil, elementName == "note" {
            footnoteDepth = elementDepth
        }
    }

    public func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard sourceDepth != nil else { return }
        buffer += string
        if footnoteDepth == nil { ownWords += string }
    }

    public func parser(_ parser: XMLParser,
                       didEndElement elementName: String,
                       namespaceURI: String?,
                       qualifiedName qName: String?) {
        defer { elementDepth -= 1 }
        if pendingDepth == elementDepth { pendingDepth = nil }
        if footnoteDepth == elementDepth { footnoteDepth = nil }
        if let depth = sourceDepth, elementDepth == depth {
            let text = Self.collapseWhitespace(buffer)
            if !text.isEmpty, !SourceNoteParser.isPrintedMark(ownWords) { notes.append(text) }
            sourceDepth = nil
            buffer = ""
        }
    }

    /// Collapses all runs of whitespace to single spaces and trims the ends.
    static func collapseWhitespace(_ s: String) -> String {
        s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
