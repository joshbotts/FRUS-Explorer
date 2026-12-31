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

// MARK: - DecimalClassLabelTable

/// The bundled label table for State Department central-file decimal classes (#828).
///
/// Mirrors the artifact `DecimalClassLabelGenerator` writes. The vocabularies are stored
/// separately and composed at read time, because a decimal file number is not an opaque
/// identifier: `761.62` is *class 7, political relations, between country 61 and country 62*.
///
/// Version history:
///   1.0 — 2026-08-11 (#828): initial implementation, in the app; FRUSCoreKit, part 2 moved it here
///   1.1 — 2026-11-12 (FRUS Explorer Light, S24c): public with its decoder, and loaded from a URL the host
///          gives (`init(contentsOf:)`), as `SubjectNumericLabelTable` is, for
///          `ArchivalCollectionsData.make`; `DecimalClassLabelStore`, which reads the app's bundle,
///          stays in the app
///   1.2 — 2026-12-19 (plan of record row L144): `composes` admits a key under any of the schedules,
///          not the 1910-1949 one alone (the owner's answer 701)
///   1.3 — 2026-12-19 (plan of record row L158): `gloss` and `alternates` name no place for a key
///          under one of a schedule's `subjectHeads` (`601.6111`, `400.11`), and the later schedules
///          no longer list class 3 as arranged by country (the owner's answers 703 and 708); and
///          `gloss` names no second country beside a head of 00 (`700.00`, `600.12`; answer 710)
///   1.4 — 2026-12-28 (row L187, the owner's answers 934 and 957): a key under `400`, a country's export trade, names the
///          exporting country, which stands after its point (`400.11`, "United States — Export trade")
///   1.5 — 2026-12-29 (row L188, the owner's answer 947): `agreedGloss` and `agreedAlternates`, what the schedules give alike
///          where a key's years reach more than one of them, for Flows between central files
///   1.6 — 2026-12-31 (row L209, the owner's answers 971, 976, 1051 and 1053 to 1055): a number that gives two countries reads as
///          both, with the subject that follows them (`724.3415`, "Bolivia and Paraguay — Boundary questions. Composition of
///          differences"); the files of the two World Wars go by the war; and files on claims, extradition and the protection of
///          citizens have names. The rule is in `DecimalFileNames.swift`, over three lists that a table made before it hasn't
///   1.7 — 2026-12-31 (row L214, the owner's answer 1102): `countryNumber(for:coveringYears:)`, the number of a file's country
///   2.0 — 2026-12-31 (row L215, the owner's answer 1113): one function names a file, ``file(_:citedIn:)``, by the years of all that
///          cites it and how much of it each has, in `DecimalFileReading.swift`. It took the place of `gloss`, `agreedGloss`, their
///          two lists of other places, `countryNumber` and `searchNames`, which were asked by the first year and the last. The table
///          has the names of 1950 to 1963: a subject for a file on one place, and the files of conferences, organizations, official
///          visits and the Department itself
public struct DecimalClassLabelTable: Decodable, Sendable {

    /// Artifact schema version.
    let schemaVersion: Int
    /// The artifact's own build stamp.
    let generated: String
    /// What was parsed, from which publications, and what a reader must know about them.
    let provenance: String
    /// The era schedules, earliest first.
    let schedules: [Schedule]
    /// The filing manuals that a number is read by, earliest first: the schedules, but for 1950–1959, which two of them cover (row L215).
    let manuals: [Manual]

    private enum CodingKeys: String, CodingKey { case schemaVersion, generated, provenance, schedules }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try values.decode(Int.self, forKey: .schemaVersion)
        generated = try values.decode(String.self, forKey: .generated)
        provenance = try values.decode(String.self, forKey: .provenance)
        schedules = try values.decode([Schedule].self, forKey: .schedules)
        manuals = schedules.flatMap(Manual.manuals(of:))
    }

    /// One era's classification schedule.
    struct Schedule: Decodable, Sendable {
        /// Stable id (`"1910-1949"`).
        let id: String
        /// First year governed.
        var startYear: Int
        /// Last year governed.
        var endYear: Int
        /// The publication the classes and subjects were read from.
        let source: String
        /// `"7"` → `"Political Relations of States"`.
        let classes: [String: String]
        /// The classes whose suffix is a second COUNTRY rather than a subject.
        let relationsClasses: [String]
        /// The classes a key decomposes in at all.
        let countryArrangedClasses: [String]
        /// The classes arranged by two countries that don't stand alike, with what the two are to each other
        /// (``DecimalClassLabelTable/CountryRoles``): `"3"` → `"protection"` until 1949 (row L209). A class of political relations is
        /// in ``relationsClasses`` instead, where the two do.
        ///
        /// Absent from a table made before row L209, whose keys read as they did.
        let pairClasses: [String: String]?
        /// `classDigit` → (the figures after a second country → the manual's heading), as `subjects` has those after one:
        /// `"7"` → `"15"` → `"Boundary questions. Composition of differences"`.
        ///
        /// Absent from a table made before row L209.
        var pairSubjects: [String: [String: String]]?
        /// The numbers to which the manual gives a heading of their own: `710.001`, the Pan American Union. What follows their
        /// heads isn't a second country, but where it is the head's own again (``pair(of:)``).
        ///
        /// From 1950 they are the files that aren't arranged by country too: `320`, the General Assembly (``ownHeading(of:)``, row L215).
        ///
        /// Absent from a table made before row L209.
        var ownHeadings: [String: String]?
        /// The numbers with a country in them that the classes don't read, as the manual writes them, with the name each makes:
        /// `"7**.563##"` → `"** — Bases[ in the ##]"` (``NumberForm``).
        ///
        /// Absent from a table made before row L215.
        var forms: [String: String]?
        /// What one of the two manuals that cover 1950 to 1959 has alone. The schedule's own tables hold what is true in all its years.
        ///
        /// Absent from a table made before row L215.
        var editions: [Edition]?

        /// What one manual has alone, of the two that cover a schedule's years: its headings, as the schedule's own tables have them.
        struct Edition: Decodable, Sendable {
            /// First and last year the manual was used.
            let startYear: Int, endYear: Int
            let subjects: [String: [String: String]], pairSubjects: [String: [String: String]]
            let ownHeadings: [String: String], forms: [String: String]
        }
        /// The heads, a class digit and the figures before the point, that the schedule files by
        /// SUBJECT though their class is arranged by country (plan of record row L158).
        ///
        /// `601` is diplomatic representation, with the countries in the suffix (`601.6111`, the
        /// Soviet Union's in the United States), and its `01` is also the code for Outer Space; `400`
        /// is a country's export trade, with the exporter in the suffix, and its `00` is the World's.
        /// Absent from artifacts before L158, so it decodes to empty rather than failing.
        let subjectHeads: [String]?

        /// The code of the country that a key's number files it under: the figures after its class, or the exporter's in a key
        /// under `400`, and in one under `600` until 1949; `nil` where this schedule arranges the class or the head by subject, and
        /// for every country's trade.
        func countryCode(of key: String) -> String? {
            let parts = key.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
            guard let head = parts.first, let first = head.first, first.isNumber else { return nil }
            if let exporter = exporter(head: head, suffix: parts.count > 1 ? String(parts[1]) : nil) {
                return exporter.code == DecimalClassLabelTable.worldCode ? nil : exporter.code
            }
            guard countryArrangedClasses.contains(String(first)), !filesBySubject(head) else { return nil }
            // A head alone, in a class that says whose protection, claim or extradition it is, says neither (`312`).
            if parts.count == 1, let roles = roles(ofClass: String(first)), roles != .trade { return nil }
            if let pair = pair(of: key), pair.isExportTradeOfOneCountry { return pair.second }
            return head.dropFirst().lowercased()
        }

        /// The other names this schedule lists under the number of a key's country, or none. A World War's file has none: it goes
        /// by the war, and "and 1 other" beside *World War I* would be Austria-Hungary.
        func otherNames(of key: String) -> [String] {
            guard war(of: key) == nil else { return [] }
            return countryCode(of: key).flatMap { countryAlternates?[$0] } ?? []
        }

        /// The exporting country's code in a key under `400`, and the figures after it, or `nil` for any other key and where
        /// this schedule has no such heading (row L187).
        ///
        /// Both later manuals file a country's export trade as `400.**` (the 1950–59 manual's page 25, the 1960–63 one's page
        /// 33). A code is two figures, or two and a letter: `400.46E9` is Ceylon's (`46e`), and then a 9.
        ///
        /// - Parameters:
        ///   - head: The key's figures before its point.
        ///   - suffix: What stands after the point.
        func exporter(head: Substring, suffix: String?) -> (code: String, figures: String)? {
            guard head == "400", filesBySubject(head), let suffix = suffix?.lowercased() else { return nil }
            return [3, 2].lazy.map { (code: String(suffix.prefix($0)), figures: String(suffix.dropFirst($0))) }
                .first { countries[$0.code] != nil }
        }

        /// Whether `head`, the part of a key before its point, is one of ``subjectHeads``.
        func filesBySubject(_ head: Substring) -> Bool {
            subjectHeads?.contains(head.lowercased()) ?? false
        }
        /// `"62"` → `"Germany"`, for this era only.
        let countries: [String: String]
        /// The OTHER names the table files under a code `countries` already answers (#1257).
        ///
        /// Absent from schema-1 artifacts, so it decodes to empty rather than failing — a table
        /// without it simply has nothing more to say.
        let countryAlternates: [String: [String]]?
        /// `classDigit` → (`suffix` → gloss).
        ///
        /// Class 8's entries run the manual's whole tree, not just its ten stems: `.6363` is
        /// Petroleum, beneath `.636` Carbon. Graphite, beneath `.63` Mines. Mining. That depth is
        /// what lets `812.6363` read as Mexico's oil files rather than as "Mexico".
        ///
        /// **A gloss is not unique.** 99 of the 693 suffixes share wording with another — `.711`
        /// and `.731` are both "Laws and regulations", of postal and of cable service, and `.2225`
        /// and `.3225` are both "Discharge", from the army and from the navy. Qualifying them by
        /// their parent was measured and dropped: it does not separate the largest family (the
        /// military/naval pairs differ two levels up, so the qualifier would have to be the whole
        /// chain) and the key itself is always displayed beside the gloss, which is the
        /// discriminator a reader needs.
        var subjects: [String: [String: String]]
    }

    /// Whether `key` composes under any of the schedules — the **indexing** test, not the display
    /// one (#834).
    ///
    /// ## Under any schedule, not the 1910-1949 one alone (plan of record row L144)
    /// Footnotes, nearly all in volumes from the 1940s on, cite files whose numbers compose only under
    /// the later schedules: `501.BB`, `888.2553`, `962A.7162B`. Asked of the 1910-1949 schedule alone,
    /// 3,988 class rows of the corpus's footnotes were refused for composing only in a later one
    /// (measured over the corpus before this); the owner's answer 701 admits them. It asks whether the
    /// key composes in some schedule, not in the one that governs the citing volume's years, which
    /// would also refuse rows the 1910-1949 test admits (737, among them `674`, `774` and `683`,
    /// measured before answer 698's rules): a file number keeps the schedule it was filed under,
    /// whatever years the volume that prints it covers.
    ///
    /// ## This is deliberately NOT "``file(_:citedIn:)`` has a name"
    /// A name additionally needs a country or a heading that the table has, and years that a manual covers, because it
    /// is words for a reader. Indexing must admit every well-formed key, so asking for a name here would silently
    /// refuse a class the table can't name (0, 1 and 5 until 1949), and the bundled
    /// artifact, which uses the shared rule, would then count citations the indexed table refused.
    /// The two surfaces would disagree about the same footnote with nothing on screen to explain it.
    ///
    /// Delegates to `SourceNoteKit.DecimalScheduleComposition` so the app and the generator apply
    /// one rule; the schedules are injected rather than re-read.
    func composes(_ key: String) -> Bool {
        schedules.contains { schedule in
            DecimalScheduleComposition.composes(
                key,
                classes: Set(schedule.classes.keys),
                countries: Set(schedule.countries.keys.map { $0.lowercased() }))
        }
    }

    /// The country, as the table lists it, that a key's number files it under in one schedule, the exporting one for a file on
    /// export trade; or `nil` where the schedule arranges the key's class by subject, files its head by subject, or lists no such
    /// country.
    static func country(of key: String, under schedule: Schedule) -> String? {
        schedule.countryCode(of: key).flatMap { schedule.countries[$0] }
    }

    /// What the figures after an exporting country's code name, or `nil` where "Export trade" says as much.
    ///
    /// Read on the scans of both later manuals, whose headings for the exporter's own measures agree (the 1950–59 manual's pages 27
    /// and 28, the 1960–63 one's 34 and 35): `7` is "Export tariff. Tax. Duty.", with bounties and subsidies in the first and "Other
    /// charges" in the second; `8` "Arms traffic. Control over exportation of arms and ammunition.", with `83` its unlawful
    /// shipments; and `9` "Other administrative measures affecting export trade", which are embargoes, export licenses and end-use
    /// checks. Thirty-one of the thirty-eight documents filed under `400` have one of the three, twenty-seven of them a 9. `41` is
    /// "Trade relations" in the 1960–63 manual alone (its page 34; `31` in the one before), and one of the thirty-eight has it.
    static func exportSubject(_ figures: String, in schedule: Schedule) -> String? {
        switch figures.first {
        case "7": return String(localized: "archival.classLabel.exportDuties", defaultValue: "Export duties and subsidies")
        case "8": return String(localized: "archival.classLabel.armsTraffic", defaultValue: "Arms traffic")
        case "9": return String(localized: "archival.classLabel.exportControls", defaultValue: "Export controls")
        case "4" where figures == "41" && schedule.startYear >= 1960:
            return String(localized: "archival.classLabel.tradeRelations", defaultValue: "Trade relations")
        default: return nil
        }
    }

    /// Code 00, the World, in all three schedules: in a relations class a head of 00 names no
    /// second country (plan of record row L158; the owner's answer 710).
    static let worldCode = "00"

    /// Un-inverts the table's index forms — `"World, The"` reads as `"The World"`, and `"Congo, Republic of the"` as `"Republic of the Congo"`.
    ///
    /// NARA's table alphabetises, so it stores the article at the end. Left alone, `795.00` came
    /// out as "Korea and World, The". A state's style stands there too, and since row L215 a subject can follow it. One state has two:
    /// `"Mali, Republic of or Federation of"` reads as `"Republic or Federation of Mali"`.
    static func readable(_ name: String) -> String {
        guard let comma = name.range(of: ", ", options: .backwards) else { return name }
        let last = name[comma.upperBound...]
        guard ["The", "the", "A", "An"].contains(last) || last.hasSuffix(" of") || last.hasSuffix(" of the") else { return name }
        return "\(last.replacingOccurrences(of: " of or ", with: " or ")) \(name[..<comma.lowerBound])"
    }
}

// MARK: - Loading

extension DecimalClassLabelTable {

    /// The table in the `decimal-class-labels.json` at `url`, decoded as `DecimalClassLabelStore` decodes
    /// the copy bundled with the app, for a host that keeps the file elsewhere.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(DecimalClassLabelTable.self, from: Data(contentsOf: url))
    }
}
