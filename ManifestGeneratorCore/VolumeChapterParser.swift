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
import TEIHeaderKit

// MARK: - VolumeChapterParser

/// Reads the chapters of a volume that the Office of the Historian publishes in parts, from the volume's whole text (row L211).
///
/// ## Why the text and not the header
/// The header has a line for a chapter, with its state and its day, and calls it `ch2`. Its title stands only in the text, over the
/// chapter itself or over the notice the Office leaves in its place: `<div type="chapter-pending" xml:id="ch2"><head>Argentina</head>`.
/// And the header can leave a chapter out: `frus1977-80v27`'s names eight, and its text holds nine (corpus `e971439bc`).
///
/// A chapter's state is still the header's. The app reads a header alone, and compares what it finds there with what the manifest
/// says, so the two have to come from the same line.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
public struct VolumeChapterParser {

    /// A chapter as the text has it.
    struct Chapter: Equatable {
        /// The chapter's `xml:id`: `ch2`.
        let id: String
        /// Its heading, on one line, or empty where it has none.
        var title = ""
        /// Whether the text holds the Office's notice in its place, and not the chapter.
        let isPending: Bool
    }

    private init() {}

    /// The chapters in a volume's text, in its order.
    ///
    /// - Parameter volume: The whole file.
    /// - Returns: Every `<div>` whose `type` is `chapter` or `chapter-pending` and that has an identifier.
    /// - Throws: `TEIHeaderParserError.xmlParseError` where the file is not well formed.
    static func chapters(in volume: Data) throws -> [Chapter] {
        let delegate = Delegate()
        let parser = XMLParser(data: volume)
        parser.delegate = delegate
        guard parser.parse() else {
            throw TEIHeaderParserError.xmlParseError(parser.parserError?.localizedDescription ?? "unknown XML error")
        }
        return delegate.chapters
    }

    /// The chapters as the manifest gives them: the text's, each with the day the header says the Office published it.
    ///
    /// Where the two disagree on whether a chapter is out, the header's word stands and the disagreement is printed, so that
    /// whoever makes the manifest reads the file. None of the three volumes disagrees today.
    ///
    /// - Parameters:
    ///   - header: What the file's header says.
    ///   - volume: The whole file.
    ///   - volumeId: The volume, for the log.
    /// - Returns: `nil` for a volume that doesn't come out in parts, whose chapters nobody waits for.
    /// - Throws: `TEIHeaderParserError.xmlParseError` where the file is not well formed.
    static func chapters(of header: ParsedTEIHeader, in volume: Data, volumeId: String) throws -> [VolumeChapter]? {
        guard header.isPartiallyPublished else { return nil }
        let published = Dictionary(header.publishedParts.map { ($0.id, $0.when) }, uniquingKeysWith: { first, _ in first })
        let inText = try chapters(in: volume)
        for chapter in inText where chapter.isPending == (published[chapter.id] != nil) {
            print("[ManifestGenerator] ⚠︎ \(volumeId): \(chapter.id) (\(chapter.title)) is "
                + (chapter.isPending ? "published by the header and still to come in the text"
                                     : "in the text and not published by the header")
                + ". The header's word is recorded; read the file.")
        }
        for part in header.publishedParts where !inText.contains(where: { $0.id == part.id }) {
            print("[ManifestGenerator] ⚠︎ \(volumeId): the header publishes \(part.id), which is no chapter of the text. "
                + "It is left out.")
        }
        return inText.map { VolumeChapter(id: $0.id, title: $0.title.isEmpty ? nil : $0.title, published: published[$0.id]) }
    }

    /// Walks the text for its chapters and the heading of each.
    private final class Delegate: NSObject, XMLParserDelegate {

        /// The chapters met, in order.
        var chapters: [Chapter] = []

        /// The open elements: each one's name, and the place among ``chapters`` of the chapter it is, where it is one.
        private var open: [(name: String, chapter: Int?)] = []
        /// The chapter whose heading is being read, with how deep the heading's element stands.
        private var heading: (chapter: Int, depth: Int)?
        /// How many `<note>`s are open inside the heading. A footnote's text is no part of a title.
        private var notes = 0

        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?,
                    attributes: [String: String] = [:]) {
            var chapter: Int?
            if name == "div", let type = attributes["type"], type == "chapter" || type == "chapter-pending",
               let id = attributes["xml:id"], !id.isEmpty {
                chapters.append(Chapter(id: id, isPending: type == "chapter-pending"))
                chapter = chapters.count - 1
            } else if name == "head", heading == nil, let place = open.last?.chapter, chapters[place].title.isEmpty {
                heading = (place, open.count + 1)
            } else if heading != nil {
                if name == "note" { notes += 1 }
                if name == "lb", notes == 0 { append(" ") }
            }
            open.append((name, chapter))
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            if notes == 0 { append(string) }
        }

        func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
            if let place = heading {
                if name == "note" { notes -= 1 }
                if open.count == place.depth {
                    chapters[place.chapter].title = chapters[place.chapter].title
                        .split(whereSeparator: \.isWhitespace).joined(separator: " ")
                    heading = nil
                }
            }
            open.removeLast()
        }

        /// Adds to the heading being read.
        private func append(_ text: String) {
            guard let heading else { return }
            chapters[heading.chapter].title += text
        }
    }
}
