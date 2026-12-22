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

// MARK: - DigitizedRange

/// One digitised NARA file unit, keyed by the decimal file range its title states (#663).
///
/// The app-side mirror of `DigitizedRangeIndexGeneratorCore.DigitizedRange`; the JSON is the
/// contract between them.
public struct DigitizedRange: Codable, Sendable, Equatable, Identifiable {
    /// The decimal class, lower-cased and dot-normalised (`763.72119`).
    public let decimalClass: String
    /// First and last document serial the file unit's title claims, inclusive.
    public let low: Int
    public let high: Int
    /// The file unit's NARA Archival Identifier.
    public let naId: String
    /// How many scanned images the unit holds.
    public let objectCount: Int
    /// The scan's own URL on `catalog.archives.gov`, when the unit publishes one.
    public let objectUrl: String?
    /// The scan's filename, which names the microfilm publication and roll
    /// (`M367_Roll20.pdf`) — often the most legible thing about the record.
    public let objectFilename: String?
    /// NARA's own title for the range, shown verbatim rather than reconstructed.
    public let title: String

    public var id: String { naId }

    /// The file unit's catalog record — always offered, because it is the page with the image
    /// viewer on it.
    public var catalogURL: URL? { URL(string: "https://catalog.archives.gov/id/\(naId)") }

    /// The direct scan link, **only when it is a whole microfilm roll**.
    ///
    /// 440 of the 624 ranges publish a `.pdf` — a complete roll, which is worth opening
    /// directly. The other 184 publish a `.tif` or `.jpg`: that is the *first image* of the
    /// unit, and sending a researcher to one frame of 802 is worse than sending them to the
    /// viewer that holds all of them. So the direct link is withheld there rather than made
    /// to look equivalent.
    public var rollPDFURL: URL? {
        guard let objectUrl, let objectFilename,
              objectFilename.lowercased().hasSuffix(".pdf") else { return nil }
        return URL(string: objectUrl)
    }

    /// Whether `serial` falls inside this range.
    public func contains(serial: Int) -> Bool { serial >= low && serial <= high }
}

// MARK: - DigitizedRangeMatch

/// What the index can say about one decimal citation (#663).
///
/// Three outcomes, and the distinction between the first two carries the honesty.
///
/// Measured over the shipped artifact and the owner's index, of the 5,323 documents this
/// reaches, **2,550 land in exactly one range and 2,773 land in more than one** — because
/// NARA's digitisation is layered, not because its titles disagree. A single file unit,
/// `763.72/354-13348A`, spans 12,994 serials and overlaps every narrow roll in the class. So a
/// multi-range answer lists them narrowest first and claims nothing about which is *the* one.
public enum DigitizedRangeMatch: Sendable, Equatable {
    /// Exactly one digitised range claims this serial.
    case resolved(DigitizedRange)
    /// More than one claims it, **narrowest first**.
    ///
    /// This is not a contradiction in the catalogue — it is how the digitisation is layered.
    /// `763.72/354-13348A` is one file unit spanning 12,994 serials, and it overlaps every
    /// narrow roll in the class, so a citation legitimately sits inside both. Ordering by span
    /// puts the most specific scan first without asserting that the wider one is wrong.
    case multipleRanges([DigitizedRange])
    /// The class has digitised ranges but none contains this serial — worth saying, because
    /// "scans exist for this file, just not this part of it" is useful and is not "no scans".
    case classDigitizedButSerialNotCovered(rangeCount: Int)
    /// Nothing digitised for this class.
    case none
}

// MARK: - DigitizedRangeIndex

/// The bundled index of digitised decimal-file ranges (#663).
///
/// ## What this reaches, and what it does not
/// The NARA harvest carries `digitalObjects` on 17,985 records — 10.1M individual scans. The
/// slice a FRUS decimal citation can actually land in is much narrower than that number
/// suggests, and the honest figure matters more than the impressive one.
///
/// Measured over the shipped artifact and the owner's index (185,694 decimal citations carrying
/// a parsed class):
///
/// | | documents | share |
/// |---|---|---|
/// | class has any digitised numeric range | 5,791 | 3.1% |
/// | citation's serial lands **inside** a range | **5,326** | 2.9% |
///
/// And it is concentrated almost entirely in one file: `763.72` — the European War 1914–1918
/// decimal file — plus its sub-classes account for over 5,000 of those. In practice this is
/// *the WWI supplements get their microfilm*, which is worth having and is not a corpus-wide
/// capability. The UI says "file range", never "this document".
///
/// The classes FRUS cites most have **zero** digitised units — 893 (China, internal) at 10,876
/// documents, 611 at 6,767, 793 at 5,780 — because NARA's RG 59 digitisation followed the
/// microfilm publications, which concentrate on 1910–1929 and on the visa classes FRUS barely
/// touches.
///
/// Version history:
///   1.0 — Session 2026-08-07: #663
///   1.1 — 2026-11-08 (FRUS Explorer Light, S22a): moved into FRUSCoreKit, public with its decoder, and
///          loaded from a URL the host gives (`init(contentsOf:)`); `DigitizedRangeIndexStore`, which
///          reads the app's bundle, stays in the app (`DigitizedRangeIndexStore.swift`)
///   1.2 — 2026-11-11 (FRUS Explorer Light, S22c): `DigitizedRange` and `DigitizedRangeMatch` public, and
///          `match(decimalClass:serial:)` and `classAndSerial(fromFileIdentifier:)`, which both Source Explorer
///          views read while they draw, for a host that draws what they draw
///   1.3 — 2026-12-22 (plan of record row L171, the owner's answer 766): `classAndSerial(fromFileIdentifier:)` reads a
///          file's mark printed apart from its class (`763.72119 P 43/916`), and gives the class as printed
public struct DigitizedRangeIndex: Codable, Sendable {
    let schemaVersion: Int
    let generated: String
    let seriesNaIds: [String]
    let note: String
    let ranges: [DigitizedRange]

    /// `ranges` grouped by class, built once at decode. Source Explorer asks once per opened
    /// document; the corpus browser could ask per row.
    private let byClass: [String: [DigitizedRange]]

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, generated, seriesNaIds, note, ranges
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        generated = try c.decodeIfPresent(String.self, forKey: .generated) ?? ""
        seriesNaIds = try c.decodeIfPresent([String].self, forKey: .seriesNaIds) ?? []
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        ranges = try c.decodeIfPresent([DigitizedRange].self, forKey: .ranges) ?? []
        byClass = Dictionary(grouping: ranges, by: \.decimalClass)
    }

    /// What the index can say about a decimal citation.
    ///
    /// - Parameters:
    ///   - decimalClass: The citation's class as `document_sources.decimal_class` stores it.
    ///   - serial: The document serial after the `/`.
    public func match(decimalClass: String, serial: Int) -> DigitizedRangeMatch {
        let key = Self.canonicalClass(decimalClass)
        guard let candidates = byClass[key], !candidates.isEmpty else { return .none }
        let hits = candidates.filter { $0.contains(serial: serial) }
        switch hits.count {
        case 0:  return .classDigitizedButSerialNotCovered(rangeCount: candidates.count)
        case 1:  return .resolved(hits[0])
        default: return .multipleRanges(hits.sorted {
            ($0.high - $0.low, $0.low, $0.naId) < ($1.high - $1.low, $1.low, $1.naId)
        })
        }
    }

    /// The class key both sides join on. The harvest titles write `131.` and `131`
    /// interchangeably, so the trailing dot cannot be part of the key or half a class's ranges
    /// become unreachable.
    static func canonicalClass(_ raw: String) -> String {
        raw.trimmingCharacters(in: CharacterSet(charactersIn: " ."))
            .lowercased()
    }

    /// The class and serial a decimal file identifier states, or `nil`.
    ///
    /// `763.72/1476` → `("763.72", 1476)`. A citation with no serial after the slash cannot be
    /// placed in a range, and gets `nil` rather than being matched on class alone — the class
    /// is not the document.
    ///
    /// A file's mark is read with its class however it is printed, as the index stores it since version 81
    /// (`FootnoteCitationScanner.joiningFileMarks(_:)`): `763.72119 P 43/916`, a file of the Paris Peace Conference, is
    /// in the scan the National Archives calls *763.72119P43/743-1052*. Until then the class read there was `43`. The
    /// class is given as printed, for a sentence to name, and ``match(decimalClass:serial:)`` folds it.
    public static func classAndSerial(fromFileIdentifier identifier: String) -> (String, Int)? {
        let identifier = FootnoteCitationScanner.joiningFileMarks(identifier)
        guard let match = citationRegex?.firstMatch(
            in: identifier, range: NSRange(identifier.startIndex..., in: identifier)),
              let classRange = Range(match.range(at: 1), in: identifier),
              let serialRange = Range(match.range(at: 2), in: identifier),
              let serial = Int(identifier[serialRange])
        else { return nil }
        return (identifier[classRange].trimmingCharacters(in: CharacterSet(charactersIn: " .")), serial)
    }

    private static let citationRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"([0-9][0-9A-Za-z.\-]*?)\s*/\s*(\d+)"#)
}

// MARK: - Loading

extension DigitizedRangeIndex {

    /// The index in the `digitized-ranges-index.json` at `url`, decoded as `DigitizedRangeIndexStore` decodes
    /// the copy bundled with the app, for a host that keeps the file elsewhere.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(DigitizedRangeIndex.self, from: Data(contentsOf: url))
    }
}
