// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import struct FRUSCoreKit.PrintedDate

/// A single FRUS document's extracted date, classified for administration attribution.
///
/// Mirrors the classification `IndexingPipeline.extractDateRange` produces from the same
/// authoritative source (`frus:doc-dateTime-min`/`-max` on the document `<div>`): a
/// document whose interval collapses to one calendar day is a **point** date; one that
/// spans multiple days is a **range** (chiefly editorial notes, but also multi-day
/// historical documents); a document with neither is **undated**.
public enum DocumentDate: Equatable, Sendable {
    /// A single resolvable calendar date (`yyyy-MM-dd`). Attributed to the one
    /// administration whose half-open interval contains it.
    case point(String)
    /// A date range `[start, end]` (both `yyyy-MM-dd`, inclusive). Attributed by
    /// any-overlap to every administration whose interval intersects it.
    case range(start: String, end: String)
    /// No resolvable date. Counted but attributed to no administration.
    case undated
}

/// One FRUS document with its date, and what the `<date>` that gives it prints, which decides the few documents dated on
/// a day two presidents share (row L168).
public struct DatedDocument: Sendable, Equatable {
    /// The document's `xml:id`, or an empty string for one with none, which no list can name.
    public let id: String
    /// Its date.
    public let date: DocumentDate
    /// The `<date>`'s `@when` or else its `@from`, or `nil` where only a bound dates the document or nothing does.
    let printedValue: String?
    /// The same `<date>`'s `@notBefore` and `@notAfter`.
    let printedBounds: [String?]
    /// What that `<date>` prints.
    let printedText: String

    /// Creates a dated document; one made from its date alone prints nothing.
    init(id: String, date: DocumentDate, printedValue: String? = nil, printedBounds: [String?] = [],
         printedText: String = "") {
        self.id = id
        self.date = date
        self.printedValue = printedValue
        self.printedBounds = printedBounds
        self.printedText = printedText
    }

    /// The hour the document prints and its writer's clock, as the kit reads them from a parsed document
    /// (`IndexingPipeline.printedDate(from:)`).
    public var printed: PrintedDate {
        PrintedDate(value: printedValue, bounds: printedBounds, text: printedText)
    }
}

/// Extracts one `DocumentDate` per FRUS document (`<div type="document">`) from a
/// volume's TEI XML.
///
/// **How this mirrors `IndexingPipeline`.** The app's `IndexingPipeline.extractDateRange`
/// prefers the authoritative `frus:doc-dateTime-min`/`-max` attributes the HistoryAtState
/// `update-frus-doc-dates.xsl` pipeline stamps on each document `<div>` (the editors'
/// curated date assessment), falling back to descending the parsed AST's `<dateline>`
/// `<date>` nodes only for volumes that pre-date that pipeline. Across the 694-volume
/// corpus **every** volume that contains `type="document"` divs carries these attributes;
/// the 141 volumes without them are unpublished stubs / index volumes with no document
/// bodies. This extractor therefore reads the same authoritative attributes directly at
/// the XML level (no AST needed): it takes the `yyyy-MM-dd` prefix of `-min` and `-max`
/// (the leading-four-digits / ISO-prefix convention used across the app), and classifies
/// point vs. range by whether the two days are equal — exactly the min/max collapse
/// `extractDateRange` yields.
///
/// Version history:
///   1.0 — SA-2a (Session 2026-07-05): initial implementation
///   1.1 — 2026-09-19 / #1326: reads each document's `<dateline>` `<date>` and takes the day from
///          it when the two name the same instant. The attribute alone put 11,847 documents on the
///          wrong day, two of which changed presidential administration in this very artifact —
///          `frus1923v02/d954` (Harding → Coolidge) and `frus1945v07/d55` (Roosevelt → Truman).
///   1.2 — 2026-12-05 (#2071, plan of record row L105, the owner's answer 212): a document whose two values are
///          one moment is a point on the start's day, as `extractDateRange` reads it at index version 78;
///          `frus1981-88v13` d322 was a range from 3 June 1982 to the 4th
///   1.3 — 2026-12-19 (#2257, plan of record row L144): where the `<date>` attribute that wins a side names no time,
///          that `<date>`'s own bound on the side gives the day when it names the corpus's instant, as
///          `extractDateRange` reads it at index version 79; each dateline `<date>`'s attributes are kept whole
///   1.4 — 2026-12-22 (plan of record row L168): `extractDocuments(fromXML:)`, each document's id and what its `<date>`
///          prints with its date, for a document dated on a day two presidents share
public final class DocumentDateExtractor: NSObject, XMLParserDelegate, @unchecked Sendable {

    /// Extracts one `DocumentDate` per document div, in document order.
    ///
    /// - Parameter data: The raw TEI XML bytes.
    /// - Returns: One `DocumentDate` per `<div type="document">`.
    public static func extract(fromXML data: Data) -> [DocumentDate] {
        extractDocuments(fromXML: data).map(\.date)
    }

    /// Extracts each document div with its date, in document order.
    ///
    /// - Parameter data: The raw TEI XML bytes.
    /// - Returns: One `DatedDocument` per `<div type="document">`.
    public static func extractDocuments(fromXML data: Data) -> [DatedDocument] {
        let delegate = DocumentDateExtractor()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.documents
    }

    private var documents: [DatedDocument] = []

    /// A `<date>` of the open document: its date attributes, kept whole so that a winner's own bounds can be read with it
    /// (#2257, version 1.3), and the text it prints (version 1.4).
    private struct DateElement {
        let attributes: [String: String]
        var text = ""
    }

    /// The open document's id and raw attributes, held until its dateline has been seen (#1326).
    private var pendingID: String?
    private var pendingMin: String?
    private var pendingMax: String?
    /// Whether a document div is open at all — a `<dateline>` outside one is not its.
    private var inDocument = false
    /// Depth inside the open document's `<dateline>`, so a `<date>` elsewhere is ignored.
    private var datelineDepth = 0
    /// Each `<date>` in the open document's dateline, in document order.
    private var datelineDates: [DateElement] = []
    /// The open document's first `<date>` with `@when`, wherever it stands.
    private var firstWhenDate: DateElement?
    /// The `<date>`s open now, outermost first: where each stands in `datelineDates`, if it does, and whether it is
    /// `firstWhenDate`, so that its text reaches both.
    private var openDates: [(dateline: Int?, isFirstWhen: Bool)] = []

    /// The five attributes the date rule reads.
    private static let dateAttributes: Set<String> = ["when", "from", "to", "notBefore", "notAfter"]

    public func parser(_ parser: XMLParser,
                       didStartElement elementName: String,
                       namespaceURI: String?,
                       qualifiedName qName: String?,
                       attributes attributeDict: [String: String] = [:]) {
        let name = localName(elementName, qName)

        // A FRUS document is `<div type="document">`. The `qName` carries the raw element
        // name; `type` is unprefixed, `frus:doc-dateTime-*` is prefixed. `XMLParser` with
        // namespace processing off (the default) reports keys verbatim as written.
        if name == "div", attributeDict["type"] == "document" {
            flushPendingDocument()
            inDocument = true
            pendingID = attributeDict["xml:id"]
            pendingMin = attributeDict["frus:doc-dateTime-min"]
            pendingMax = attributeDict["frus:doc-dateTime-max"]
            return
        }

        guard inDocument else { return }
        if name == "dateline" { datelineDepth += 1; return }
        guard name == "date" else { return }
        let element = DateElement(attributes: attributeDict.filter { Self.dateAttributes.contains($0.key) })
        var open: (dateline: Int?, isFirstWhen: Bool) = (nil, false)
        if datelineDepth > 0 {
            open.dateline = datelineDates.count
            datelineDates.append(element)
        }
        if firstWhenDate == nil, element.attributes["when"] != nil {
            firstWhenDate = element
            open.isFirstWhen = true
        }
        openDates.append(open)
    }

    public func parser(_ parser: XMLParser, foundCharacters string: String) {
        for open in openDates {
            if let place = open.dateline { datelineDates[place].text += string }
            if open.isFirstWhen { firstWhenDate?.text += string }
        }
    }

    public func parser(_ parser: XMLParser,
                       didEndElement elementName: String,
                       namespaceURI: String?,
                       qualifiedName qName: String?) {
        guard inDocument else { return }
        switch localName(elementName, qName) {
        case "dateline" where datelineDepth > 0: datelineDepth -= 1
        case "date" where !openDates.isEmpty: openDates.removeLast()
        default: break
        }
    }

    public func parserDidEndDocument(_ parser: XMLParser) {
        flushPendingDocument()
    }

    /// Closes the open document, classifying it once its dateline has been read (#1326).
    ///
    /// Deferred to the NEXT document's start (or end of file) rather than done at
    /// `didStartElement`, because the `<date>` that decides the day sits INSIDE the div and has
    /// not been parsed yet when the div opens. Documents do not nest, so the next document's
    /// start is the current one's end for this purpose.
    private func flushPendingDocument() {
        guard inDocument else { return }
        // The app's own priority: the dateline's first `<date>` with each attribute in turn, then the first `@when`.
        let minWinner = Self.winner(dateline: datelineDates, firstWhen: firstWhenDate,
                                    keys: ["when", "from", "notBefore"])
        let maxWinner = Self.winner(dateline: datelineDates, firstWhen: firstWhenDate,
                                    keys: ["to", "notAfter", "when"])
        let start = minWinner?.date.attributes ?? [:], end = maxWinner?.date.attributes ?? [:]
        documents.append(DatedDocument(
            id: pendingID ?? "",
            date: Self.classify(
                min: pendingMin, max: pendingMax,
                minAttribute: minWinner?.raw, maxAttribute: maxWinner?.raw,
                minBounds: [start["notBefore"], start["from"]],
                maxBounds: [end["notAfter"], end["to"]]),
            printedValue: start["when"] ?? start["from"],
            printedBounds: [start["notBefore"], start["notAfter"]],
            printedText: minWinner?.date.text ?? ""))
        inDocument = false
        pendingID = nil; pendingMin = nil; pendingMax = nil
        datelineDepth = 0
        datelineDates = []; firstWhenDate = nil; openDates = []
    }

    /// The attribute that wins one side of a document's date, and the `<date>` it stands on: the dateline's first
    /// `<date>` carrying each of `keys` in turn, else the document's first `@when`, as
    /// `IndexingPipeline.winningMinDateAttribute` and `winningMaxDateNode` choose.
    ///
    /// - Parameters:
    ///   - dateline: Each `<date>` in the dateline, in document order.
    ///   - firstWhen: The document's first `<date>` with `@when`.
    ///   - keys: The dateline's attributes in the order they win.
    /// - Returns: The winning value and its `<date>`, or `nil`.
    private static func winner(dateline: [DateElement], firstWhen: DateElement?,
                               keys: [String]) -> (raw: String, date: DateElement)? {
        for key in keys {
            for date in dateline {
                if let raw = date.attributes[key] { return (raw, date) }
            }
        }
        if let date = firstWhen, let raw = date.attributes["when"] { return (raw, date) }
        return nil
    }

    /// Classifies a document's raw `doc-dateTime-min`/`-max` attribute values into a
    /// `DocumentDate`.
    ///
    /// Takes the `yyyy-MM-dd` prefix of each timestamp. Point when both resolve to the
    /// same day; range when they differ; undated when neither yields a day. A lone `-min`
    /// (or lone `-max`) with no partner is treated as a point date on that day.
    ///
    /// - Parameters:
    ///   - min: The raw `frus:doc-dateTime-min` value (e.g. `1945-04-12T00:00:00-05:00`).
    ///   - max: The raw `frus:doc-dateTime-max` value.
    ///   - minAttribute: The `<date>` attribute that wins the start, as the app chooses it.
    ///   - maxAttribute: The `<date>` attribute that wins the end.
    ///   - minBounds: The winning start's `<date>`'s own `@notBefore` and `@from`, tried in that order (#2257).
    ///   - maxBounds: The winning end's `<date>`'s own `@notAfter` and `@to`.
    /// - Returns: The classified `DocumentDate`.
    static func classify(min: String?, max: String?,
                         minAttribute: String? = nil, maxAttribute: String? = nil,
                         minBounds: [String?] = [], maxBounds: [String?] = []) -> DocumentDate {
        // #1326: `frus:doc-dateTime-*` is an INSTANT the corpus normalises to −05:00, so its
        // first ten characters are not the day the document is dated. Where the editors' own
        // `<date>` names the SAME INSTANT, its local rendering is the day they meant. This is the
        // rule `IndexingPipeline.sameInstantDay` applies, mirrored rather than shared: it was written
        // before this target could link the kit, which it does since L168 for the hour a date prints.
        // The app's own tests pin the app side, and this package's pin this one against the same fixtures.
        // #2257 (index version 79): where the attribute that won names no time, that `<date>`'s own bound on the same
        // side, when it names the corpus's instant (`IndexingPipeline.sameInstantBoundDay`).
        let minDay = Self.sameInstantDay(instant: min, attribute: minAttribute)
            ?? Self.sameInstantBoundDay(instant: min, attribute: minAttribute, bounds: minBounds)
            ?? day(from: min)
        let maxDay = Self.sameInstantDay(instant: max, attribute: maxAttribute)
            ?? Self.sameInstantBoundDay(instant: max, attribute: maxAttribute, bounds: maxBounds)
            ?? day(from: max)
        // The owner's answer 212 (#2071), the rule `extractDateRange` applies since index version 78: where the
        // two values are one moment, the document is dated to one day, the start's. `frus1981-88v13` d322's start is
        // its Paris dateline's `when`, the moment both values name, and its end an attachment's `notAfter`, another
        // moment, so the end fell back to the value's −05:00 day and the document spanned 3 and 4 June 1982. The
        // values compare as written, as the app compares them.
        if let min, min == max, min.contains("T"), let minDay { return .point(minDay) }
        switch (minDay, maxDay) {
        case let (m?, x?):
            return m == x ? .point(m) : .range(start: Swift.min(m, x), end: Swift.max(m, x))
        case let (m?, nil):
            return .point(m)
        case let (nil, x?):
            return .point(x)
        case (nil, nil):
            return .undated
        }
    }

    /// The day an editors' `<date>` states, when it denotes the SAME INSTANT as the corpus's
    /// `frus:doc-dateTime-*` attribute — otherwise `nil` (#1326).
    ///
    /// Mirror of `IndexingPipeline.sameInstantDay`. Strict about the offset for the same reason:
    /// a value with no offset has no instant to compare, and reading it as UTC would make two
    /// different moments compare equal and move a day that must not move.
    static func sameInstantDay(instant: String?, attribute: String?) -> String? {
        guard let instant, let attribute,
              let a = isoInstant(instant), let b = isoInstant(attribute), a == b else { return nil }
        return day(from: attribute)
    }

    /// The day of a `<date>`'s own bound, when the attribute that won names no time and the bound names the
    /// corpus's instant, otherwise `nil` (#2257, index version 79).
    ///
    /// Mirror of `IndexingPipeline.sameInstantBoundDay`. `frus1872p2v5` d108's `<date when="1862"
    /// notBefore="1862-01-01T00:00:00-04:56">` begins the year in Washington's mean time, a moment the corpus writes
    /// as *1861-12-31T23:56:00-05:00*; `when` names no instant, so the start was that value's day, the day before.
    ///
    /// - Parameters:
    ///   - instant: The corpus's value for the side.
    ///   - attribute: The `<date>` attribute that won the side.
    ///   - bounds: That `<date>`'s own bounds on the side, in the order they are tried.
    /// - Returns: The bound's local day, or `nil`.
    static func sameInstantBoundDay(instant: String?, attribute: String?, bounds: [String?]) -> String? {
        guard let instant, let attribute, !attribute.contains("T") else { return nil }
        for bound in bounds {
            if let day = sameInstantDay(instant: instant, attribute: bound) { return day }
        }
        return nil
    }

    /// Parses an `xs:dateTime` carrying an explicit offset into an absolute instant, or `nil`.
    static func isoInstant(_ raw: String) -> Date? {
        guard raw.contains("T") else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: raw) { return date }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: raw)
    }

    /// Extracts the `yyyy-MM-dd` prefix of an ISO timestamp, or `nil` when the string does
    /// not begin with a four-digit year.
    static func day(from iso: String?) -> String? {
        guard let iso, iso.count >= 10 else {
            // Accept a bare four-digit year too, padding to Jan 1 (matches the app's
            // `normalizeToFullDate` earliest-in-period convention).
            if let iso, iso.count >= 4 {
                let y = iso.prefix(4)
                if y.allSatisfy(\.isNumber) { return "\(y)-01-01" }
            }
            return nil
        }
        let prefix = iso.prefix(10)
        // yyyy-MM-dd shape check: digits at 0-3, 5-6, 8-9; hyphens at 4, 7.
        let chars = Array(prefix)
        guard chars[0].isNumber, chars[1].isNumber, chars[2].isNumber, chars[3].isNumber,
              chars[4] == "-", chars[5].isNumber, chars[6].isNumber,
              chars[7] == "-", chars[8].isNumber, chars[9].isNumber else {
            // Fall back to a bare year prefix if present.
            let y = prefix.prefix(4)
            if y.allSatisfy(\.isNumber) { return "\(y)-01-01" }
            return nil
        }
        return String(prefix)
    }

    /// Returns the local (unprefixed) element name from the parser's reported name.
    ///
    /// With namespace processing off, `XMLParser` reports the qualified name; this strips
    /// any `prefix:` so `tei:div` and `div` both match.
    private func localName(_ elementName: String, _ qName: String?) -> String {
        let name = qName ?? elementName
        if let colon = name.lastIndex(of: ":") {
            return String(name[name.index(after: colon)...])
        }
        return name
    }
}
