// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app
// target (project.yml), where its types are already in this module and the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - PresidentialHandovers

/// The days the presidency passed from one president to the next, each with its moment, and the documents dated on
/// them, each with the administration in office when it was written: the bundled `presidential-handovers.json` (row
/// L168 of the plan of record from 2026-12-12; decisions 1135 to 1143 and 1151).
///
/// ## Why a list
/// A term ends on the day the next one begins, at an hour that the day alone doesn't give. `frus1945v05` d174, sent at
/// 2 p.m. on April 12, 1945, was written under Roosevelt, and d973, sent at 8 p.m., under Truman. Until L168 the
/// administration profiles and the semantic map gave the whole day to the incoming president, and a collection's
/// Chronology gave it a heading of its own. So each of the 135 documents dated on such a day was read and placed, with
/// the 11 dated to a span of a month or less that includes one.
///
/// ## The rule for a document the list lacks
/// A volume published after the list was made, or one a reader adds, may hold others.
/// ``administrationID(volumeId:documentId:first:last:printed:)`` places each of those by the same decisions:
/// - **By the time it prints,** against the handover's moment, even where the writer's calendar had reached the next day
///   or was still at the day before: a telegram sent from Chungking at 2 a.m. on April 13, 1945 was sent before
///   Roosevelt died.
/// - **Where it prints none,** by the working day it was written in, 9 a.m. to 6 p.m.: it goes to the president who held
///   office for most of it. The clock is the writer's where the document's date gives one, and Washington's otherwise.
/// - **A span of a month or less,** to the president who held office for most of it.
///
/// ## Who reads it
/// `AdministrationProfilesIndexGenerator` and a collection's Chronology (``CollectionGeneratedBlocks``) take the list and
/// the rule. The semantic map's scope by president takes the list alone, since the map holds only the documents it was
/// made from. A document dated to a span follows the list in the Chronology only, which has to put each document under
/// one heading; the profiles and the map count a span in every term it meets, and say so (decision 1151).
///
/// The kit reads no bundle, so a host passes the file's URL.
///
/// Version history:
///   1.0 — 2026-12-22: L168 — initial implementation
public struct PresidentialHandovers: Sendable {

    // MARK: Handover

    /// A day the presidency passed from one president to the next.
    public struct Handover: Sendable, Hashable {
        /// The day by Washington's calendar, `yyyy-MM-dd`: the day the outgoing term ends and the incoming one begins.
        public let day: String
        /// The outgoing administration's id, as `administrations.json` and the profiles name it (`"f-roosevelt"`).
        public let outgoing: String
        /// The incoming administration's id.
        public let incoming: String
        /// When one term gave way to the next: noon at an inauguration, and otherwise the death or the resignation.
        public let moment: Date
        /// How far Washington's clock stood from UTC that day, in seconds.
        public let washingtonOffset: Int
        /// Where the hour comes from.
        public let source: String

        /// The president in office for most of a stretch of time: the outgoing administration's id or the incoming one's,
        /// or `nil` where each held office for exactly half of it.
        ///
        /// - Parameters:
        ///   - start: When the stretch begins.
        ///   - end: When it ends.
        /// - Returns: The id, or `nil` at a tie.
        func holder(from start: Date, to end: Date) -> String? {
            let before = max(0, min(moment, end).timeIntervalSince(start))
            let after = max(0, end.timeIntervalSince(max(moment, start)))
            if before == after { return nil }
            return before > after ? outgoing : incoming
        }
    }

    // MARK: Listing

    /// A document the list places.
    public struct Listing: Sendable, Hashable {

        /// How a listed document is dated.
        public enum Dating: String, Decodable, Sendable {
            /// On the handover's day itself.
            case day
            /// To a span of a month or less that includes it.
            case span
        }

        /// What placed a listed document.
        public enum Basis: String, Decodable, Sendable {
            /// A printed time, the document's own words or its place.
            case evidence
            /// None of those: it goes to the president who held office for most of the working day or the span.
            case largerShare = "default"
        }

        /// The document's volume.
        public let volumeId: String
        /// The document's id in its volume.
        public let documentId: String
        /// The handover's day, `yyyy-MM-dd`.
        public let day: String
        /// Whether the document is dated on the day or to a span that includes it.
        public let dating: Dating
        /// The administration in office when it was written.
        public let administrationID: String
        /// What placed it there.
        public let basis: Basis
    }

    // MARK: Properties

    /// The handovers, in order.
    public let handovers: [Handover]
    /// The listed documents, in the file's order.
    public let documents: [Listing]
    /// The listed documents by `"volumeId/documentId"`.
    private let listings: [String: Listing]
    /// Each handover by its day, the day before and the day after. No two fall within three days of each other.
    private let beside: [String: Handover]

    /// A list of handovers and documents.
    ///
    /// - Parameters:
    ///   - handovers: The handovers, in order.
    ///   - documents: The documents the list places.
    init(handovers: [Handover], documents: [Listing]) {
        self.handovers = handovers
        self.documents = documents
        listings = Dictionary(documents.map { ("\($0.volumeId)/\($0.documentId)", $0) }, uniquingKeysWith: { first, _ in first })
        beside = Dictionary(handovers.flatMap { handover -> [(String, Handover)] in
            guard let number = Self.number(of: handover.day) else { return [] }
            return (-1...1).map { (SeriesMapArtifacts.isoDay(Int32(number + $0)), handover) }
        }, uniquingKeysWith: { first, _ in first })
    }

    // MARK: Placing a document

    /// The administration in office when a document was written, where a handover makes that a question: for a document
    /// dated on a handover's day, for one dated to a span of a month or less that includes it, and for one dated the day
    /// before or after whose printed time falls on the other side of the moment.
    ///
    /// - Parameters:
    ///   - volumeId: The document's volume.
    ///   - documentId: The document's id in its volume.
    ///   - first: The first day it is dated, `yyyy-MM-dd`.
    ///   - last: The last day, the same as `first` for a document of one day.
    ///   - printed: What its date says of the hour, read only where the rule needs it
    ///     (``needsPrintedDate(volumeId:documentId:first:last:)``).
    /// - Returns: The administration's id, or `nil` where the days it is dated already say who was in office.
    public func administrationID(volumeId: String, documentId: String, first: String, last: String,
                                 printed: @autoclosure () -> PrintedDate? = nil) -> String? {
        if let listing = listing(volumeId: volumeId, documentId: documentId, first: first, last: last) {
            return listing.administrationID
        }
        guard first == last else { return holder(from: first, to: last) }
        return beside[first].flatMap { holder(on: first, beside: $0, printed: printed()) }
    }

    /// Whether ``administrationID(volumeId:documentId:first:last:printed:)`` needs the hour a document prints: whether it
    /// is dated to one day, on a handover's day or beside it, and isn't on the list.
    ///
    /// - Parameters:
    ///   - volumeId: The document's volume.
    ///   - documentId: The document's id in its volume.
    ///   - first: The first day it is dated, `yyyy-MM-dd`.
    ///   - last: The last day.
    /// - Returns: Whether the document's own date should be read.
    public func needsPrintedDate(volumeId: String, documentId: String, first: String, last: String) -> Bool {
        first == last && listing(volumeId: volumeId, documentId: documentId, first: first, last: last) == nil
            && beside[first] != nil
    }

    /// The list's entry for a document, while the document is still dated as it was when it was read: on the entry's day,
    /// or to a span that includes it. A volume the Office has corrected since may date it elsewhere, and then the list
    /// says nothing of it.
    ///
    /// - Parameters:
    ///   - volumeId: The document's volume.
    ///   - documentId: The document's id in its volume.
    ///   - first: The first day it is dated, `yyyy-MM-dd`.
    ///   - last: The last day.
    /// - Returns: The entry, or `nil`.
    public func listing(volumeId: String, documentId: String, first: String, last: String) -> Listing? {
        guard let listing = listings["\(volumeId)/\(documentId)"] else { return nil }
        switch listing.dating {
        case .day: return first == listing.day && last == listing.day ? listing : nil
        case .span: return first < last && first <= listing.day && listing.day <= last ? listing : nil
        }
    }

    /// Whether `day` is a handover's.
    ///
    /// - Parameter day: The day, `yyyy-MM-dd`.
    /// - Returns: Whether the presidency changed on it.
    public func isHandover(_ day: String) -> Bool { beside[day]?.day == day }

    // MARK: The rule

    /// The rule for a document of one day: by the time it prints, else by the working day it was written in.
    ///
    /// - Parameters:
    ///   - day: The day.
    ///   - handover: The handover on that day, or on the day before or after it.
    ///   - printed: What its date says of the hour.
    /// - Returns: The administration's id, or `nil` where the day alone says who was in office.
    private func holder(on day: String, beside handover: Handover, printed: PrintedDate?) -> String? {
        guard let number = Self.number(of: day) else { return nil }
        let byItsDay = day < handover.day ? handover.outgoing : handover.incoming
        let holder: String
        if let moment = printed?.moment {
            holder = moment < handover.moment ? handover.outgoing : handover.incoming
        } else {
            let midnight = Self.midnight(number, offset: printed?.utcOffset ?? handover.washingtonOffset)
            holder = handover.holder(from: midnight + Self.workingDay.lowerBound, to: midnight + Self.workingDay.upperBound)
                ?? byItsDay
        }
        // Beside the day itself, the rule speaks only where it moves the document.
        return day == handover.day || holder != byItsDay ? holder : nil
    }

    /// The rule for a document of several days: a span of a month or less that includes a handover goes to the president
    /// who held office for most of it, by Washington's clock.
    ///
    /// - Parameters:
    ///   - first: The first day.
    ///   - last: The last day.
    /// - Returns: The administration's id, or `nil` for a longer span or one that includes no handover.
    private func holder(from first: String, to last: String) -> String? {
        guard first < last, last <= Self.aMonthLater(than: first),
              let handover = handovers.first(where: { first <= $0.day && $0.day <= last }),
              let start = Self.number(of: first), let end = Self.number(of: last) else { return nil }
        return handover.holder(from: Self.midnight(start, offset: handover.washingtonOffset),
                               to: Self.midnight(end + 1, offset: handover.washingtonOffset))
            ?? (first < handover.day ? handover.outgoing : handover.incoming)
    }

    /// The working day a document with no printed time could have been written in, 9 a.m. to 6 p.m., in seconds from
    /// midnight (decision 1138).
    private static let workingDay: Range<TimeInterval> = 9 * 3_600 ..< 18 * 3_600

    /// A day's number, the days since January 1, 1970, or `nil` where `day` isn't one (`yyyy-MM-dd`).
    private static func number(of day: String) -> Int? {
        let parts = day.split(separator: "-", omittingEmptySubsequences: false).compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return Int(SeriesMapArtifacts.day(year: parts[0], month: parts[1], day: parts[2]))
    }

    /// The moment a day begins by a clock `offset` seconds from UTC.
    private static func midnight(_ number: Int, offset: Int) -> Date {
        Date(timeIntervalSince1970: TimeInterval(number) * 86_400 - TimeInterval(offset))
    }

    /// The same day of the next month, for comparing with another day as a string: a span is a month or less when it ends
    /// no later. It may name a day its month doesn't have ("1969-02-31"), which still sorts after that month's last.
    private static func aMonthLater(than day: String) -> String {
        let parts = day.split(separator: "-", omittingEmptySubsequences: false).compactMap { Int($0) }
        guard parts.count == 3 else { return day }
        let (year, month) = parts[1] == 12 ? (parts[0] + 1, 1) : (parts[0], parts[1] + 1)
        return String(format: "%04d-%02d-%02d", year, month, parts[2])
    }
}

// MARK: - Loading

extension PresidentialHandovers {

    /// The list in the `presidential-handovers.json` at `url`.
    ///
    /// - Parameter url: The file's location.
    /// - Throws: The read's or the decode's error.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(PresidentialHandovers.self, from: Data(contentsOf: url))
    }
}

extension PresidentialHandovers: Decodable {

    private enum CodingKeys: String, CodingKey { case handovers, documents }

    /// Decodes the file, or throws: a list read in part would place some documents by hand and others by the rule.
    ///
    /// - Parameter decoder: The decoder to read from.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(handovers: try container.decode([Handover].self, forKey: .handovers),
                  documents: try container.decode([Listing].self, forKey: .documents))
    }
}

extension PresidentialHandovers.Handover: Decodable {

    private enum CodingKeys: String, CodingKey { case day, outgoing, incoming, moment, source }

    /// Decodes a handover. The file writes its moment by Washington's clock, `1865-04-15T07:22:00-05:08`, which gives that
    /// clock's offset too.
    ///
    /// - Parameter decoder: The decoder to read from.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        day = try container.decode(String.self, forKey: .day)
        outgoing = try container.decode(String.self, forKey: .outgoing)
        incoming = try container.decode(String.self, forKey: .incoming)
        source = try container.decode(String.self, forKey: .source)
        let written = try container.decode(String.self, forKey: .moment)
        guard let moment = PrintedDate.instant(written), let offset = PrintedDate.utcOffset(of: written) else {
            throw DecodingError.dataCorruptedError(forKey: .moment, in: container,
                                                   debugDescription: "not a time with its offset from UTC: \(written)")
        }
        self.moment = moment
        washingtonOffset = offset
    }
}

extension PresidentialHandovers.Listing: Decodable {

    private enum CodingKeys: String, CodingKey {
        case volumeId = "volume", documentId = "document", day, dating = "dated"
        case administrationID = "administration", basis
    }
}

// MARK: - PrintedDate

/// What a document's `<date>` says of the hour it was written: the moment, where it prints a time, and how far the
/// writer's clock stood from UTC, where it gives an offset. ``PresidentialHandovers`` places a document by it.
///
/// **A printed "midnight" is the end of the printed day** (decision 1151). The corpus writes it as the day's first moment:
/// `frus1945v03` d42, "Moscow, April 13, 1945—midnight", is `1945-04-13T00:00:00+03:00`, and Washington received it at
/// 8:40 p.m. that day. Of the 2,085 dates written at a day's first moment (the corpus at `e971439bc`), 1,975 print
/// "midnight", and 77 print "12 a.m." or "0000Z", which name that moment. The other 33 print no such hour ("undated",
/// a day alone, "12 a.m. [noon]"), so they are read as printing none.
///
/// Version history:
///   1.0 — 2026-12-22: L168 — initial implementation
public struct PrintedDate: Sendable, Equatable {

    /// The moment the date names, or `nil` where it prints no time.
    public let moment: Date?
    /// How far the writer's clock stood from UTC, in seconds, or `nil` where the date doesn't say.
    public let utcOffset: Int?

    /// Reads a `<date>`.
    ///
    /// - Parameters:
    ///   - value: The attribute that dates the document, its `@when` or else its `@from`; `nil` where only a bound does.
    ///   - bounds: The same `<date>`'s `@notBefore` and `@notAfter`, which may give an offset where `value` is a day alone.
    ///   - text: What the date prints.
    public init(value: String?, bounds: [String?] = [], text: String) {
        utcOffset = ([value] + bounds).lazy.compactMap { $0.flatMap(Self.utcOffset(of:)) }.first
        guard let value, let instant = Self.instant(value) else {
            moment = nil
            return
        }
        if !value.contains("T00:00:00") {
            moment = instant
        } else if text.range(of: "midnight", options: .caseInsensitive) != nil {
            moment = instant + 86_400
        } else {
            moment = Self.namesTheFirstMoment(text) ? instant : nil
        }
    }

    /// Whether a date's text names the first moment of its day by a clock, "12 a.m." or "0000Z", and doesn't correct it
    /// ("12 a.m. [noon]").
    private static func namesTheFirstMoment(_ text: String) -> Bool {
        text.range(of: #"\b12(:00)?\s*a\.?\s*m\b|\b0000\s*Z"#, options: [.regularExpression, .caseInsensitive]) != nil
            && text.range(of: "noon", options: .caseInsensitive) == nil
    }

    /// The moment an `xs:dateTime` with an offset names, or `nil` for a day alone or a time with no offset.
    static func instant(_ value: String) -> Date? {
        value.contains("T") ? ISOInstantReader.shared.instant(value) : nil
    }

    /// How far from UTC the clock of an `xs:dateTime` stood, in seconds: −18,480 for `…-05:08`, 0 for `…Z`, and `nil` for
    /// a value that gives no offset.
    static func utcOffset(of value: String) -> Int? {
        guard value.contains("T") else { return nil }
        if value.hasSuffix("Z") { return 0 }
        let suffix = value.suffix(6)
        guard suffix.count == 6, let sign = suffix.first, sign == "+" || sign == "-" else { return nil }
        let parts = suffix.dropFirst().split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let hours = Int(parts[0]), let minutes = Int(parts[1]) else { return nil }
        return (sign == "-" ? -1 : 1) * (hours * 3_600 + minutes * 60)
    }
}
