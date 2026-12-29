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
public struct DecimalClassLabelTable: Decodable, Sendable {

    /// Artifact schema version.
    let schemaVersion: Int
    /// The artifact's own build stamp.
    let generated: String
    /// What was parsed, from which publications, and what a reader must know about them.
    let provenance: String
    /// The era schedules, earliest first.
    let schedules: [Schedule]

    /// One era's classification schedule.
    struct Schedule: Decodable, Sendable {
        /// Stable id (`"1910-1949"`).
        let id: String
        /// First year governed.
        let startYear: Int
        /// Last year governed.
        let endYear: Int
        /// The publication the classes and subjects were read from.
        let source: String
        /// `"7"` → `"Political Relations of States"`.
        let classes: [String: String]
        /// The classes whose suffix is a second COUNTRY rather than a subject.
        let relationsClasses: [String]
        /// The classes a key decomposes in at all.
        let countryArrangedClasses: [String]
        /// The heads, a class digit and the figures before the point, that the schedule files by
        /// SUBJECT though their class is arranged by country (plan of record row L158).
        ///
        /// `601` is diplomatic representation, with the countries in the suffix (`601.6111`, the
        /// Soviet Union's in the United States), and its `01` is also the code for Outer Space; `400`
        /// is a country's export trade, with the exporter in the suffix, and its `00` is the World's.
        /// Absent from artifacts before L158, so it decodes to empty rather than failing.
        let subjectHeads: [String]?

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
        let subjects: [String: [String: String]]

        /// Whether this schedule governs every year in `span`, given where the decimal file opens.
        ///
        /// Containment at **both** ends, on a span first clamped at `floor` — the earliest year
        /// any schedule covers.
        ///
        /// The renumbering in 1950 is the hazard at the top: a span reaching past this schedule's
        /// end also covers the era where the same digits mean something else, so a key drawn from
        /// it could be read either way and labelling it would be a confident guess.
        ///
        /// The clamp is what lets the bottom be tested at all. The central decimal file BEGINS in
        /// 1910, so a span opening earlier — the first era band runs from 1861, where the *series*
        /// opens — carries no decimal keys in those years to mislabel, and requiring literal
        /// containment there silenced the whole first band, the one era #828 exists to label.
        /// Clamping says that precisely, instead of dropping the lower bound and hoping.
        ///
        /// Dropping it was live while one schedule shipped and would have become a mislabel with
        /// the second: a key cited by volumes covering 1945–1955 has an upper bound inside
        /// 1950–59, and an upper-bound-only test would label it from a schedule that governs half
        /// its documents. It has to stay bare.
        ///
        /// - Parameters:
        ///   - span: The years the caller's figures cover.
        ///   - floor: The first year the classification exists at all.
        /// - Returns: `true` when this schedule can speak for every decimal key in the span.
        func governs(_ span: ClosedRange<Int>, floor: Int) -> Bool {
            // A span ending before the file opens holds no decimal keys, so no schedule speaks
            // for it. Without this the clamp would lift such a span INTO the first schedule.
            guard span.upperBound >= floor else { return false }
            return max(span.lowerBound, floor) >= startYear && span.upperBound <= endYear
        }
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
    /// ## This is deliberately NOT `gloss(for:coveringYears:) != nil`
    /// `gloss` additionally requires the class to be country-ARRANGED, the head not one the schedule
    /// files by subject, and a span one schedule governs, because it is producing words for a
    /// reader. Indexing must admit every well-formed key, so reusing `gloss` here would silently
    /// refuse classes 0-5 and 9 — and the bundled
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

    /// A key's reading in plain words, or `nil` when this table cannot say.
    ///
    /// Silence is the designed outcome for anything uncertain: a wrong gloss on an archival
    /// citation is worse than a bare number, because the reader cannot tell that it is wrong. A
    /// key renders exactly as it does today whenever the schedule, the class, or the country is
    /// not one this table carries, and whenever its head is one the schedule files by subject.
    ///
    /// ## A head of 00 names no second country (plan of record row L158)
    /// In a relations class (7 under 1910-1949, 6 under the later schedules) a key names two
    /// countries, the second after the point. Code 00 is the World, so a head of 00 has no country
    /// to stand beside a second: `700.00` read "The World and The World", and `600.12`, very likely
    /// a shortened `600.0012`, "The World and Mexico". Such a key reads as its head does, "The
    /// World" (the owner's answer 710; answer 709 keeps `600` so). 00 after the point is still the
    /// second country: `711.00` reads "United States and The World".
    ///
    /// ## A file on export trade names the exporter (row L187, the owner's answers 934 and 957)
    /// `400.11` is the United States' export trade. The country before the point is the importing one, which such a file has
    /// none of, so nothing here names it (answer 708). The manuals divide the exporter's figures further, and three of those
    /// headings are its own measures over its exports, which say more than "Export trade" does: 7, 8 and 9
    /// (``exportSubject(_:in:)``). Where the exporter is code 00 too, the file is on every country's trade, and reads as its
    /// heading alone: `400.009` is export controls in general.
    ///
    /// - Parameters:
    ///   - key: A decimal class key as a source note wrote it (`"793.94"`).
    ///   - span: The coverage years the surface's figures describe.
    /// - Returns: `"China and Japan"`, `"Mexico — Petroleum"`, or `nil`.
    func gloss(for key: String, coveringYears span: ClosedRange<Int>) -> String? {
        guard let floor = schedules.map(\.startYear).min(),
              let schedule = schedules.first(where: { $0.governs(span, floor: floor) })
        else { return nil }
        let parts = key.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard let head = parts.first, let first = head.first, first.isNumber else { return nil }
        let digit = String(first)
        let country = String(head.dropFirst()).lowercased()
        let suffix = parts.count > 1 ? String(parts[1]) : nil
        if let exporter = schedule.exporter(head: head, suffix: suffix) {
            let measure = Self.exportSubject(exporter.figures, in: schedule)
            guard exporter.code != Self.worldCode, let nation = schedule.countries[exporter.code] else { return measure }
            return String(format: String(localized: "archival.classLabel.subject %@ %@", defaultValue: "%1$@ — %2$@"),
                          Self.readable(nation),
                          measure ?? String(localized: "archival.classLabel.exportTrade", defaultValue: "Export trade"))
        }
        guard schedule.countryArrangedClasses.contains(digit),
              !schedule.filesBySubject(head),
              let nation = schedule.countries[country]
        else { return nil }

        // A head of 00 is the World, which has no second country to stand beside (L158).
        if schedule.relationsClasses.contains(digit), country != Self.worldCode, let suffix,
           let other = schedule.countries[suffix.lowercased()] {
            return String(format: String(localized: "archival.classLabel.relations %@ %@",
                                         defaultValue: "%1$@ and %2$@"),
                          Self.readable(nation), Self.readable(other))
        }
        if let suffix, let subject = schedule.subjects[digit]?[suffix] {
            // The subject keeps the manual's own capitalisation. It was lower-cased while the
            // table held 61 subject headings, all of them common nouns ("Political affairs"); the
            // nested subdivisions are full of proper nouns, and any rule that lower-cases a first
            // word turns `.00N` into "Haiti — nazi. nazi activities" and `.142` into "United
            // States — red cross". These are headings in a filing manual, and reading them as the
            // manual prints them is both correct and the only rule with no wrong cases.
            return String(format: String(localized: "archival.classLabel.subject %@ %@",
                                         defaultValue: "%1$@ — %2$@"),
                          Self.readable(nation), subject)
        }
        return Self.readable(nation)
    }

    /// The other places this key's country code also names, or empty.
    ///
    /// ## Why a key can name more than one place
    /// The Department filed a territory under the number of the power holding it, so one code
    /// carries a parent and its dependencies — `44e` is the Bahamas and twenty-one of its cays,
    /// `11f` the Panama Canal Zone and four islands in it. The table can vend only one name, and
    /// measured over the shipped corpus **a quarter of the documents a schedule can gloss sit on
    /// a code with more than one claimant**. Before #1257 the others were dropped at generation
    /// time, so a reader saw one name with no sign that it stood for several.
    ///
    /// Answered through the same schedule the gloss came from, so the list a surface shows can
    /// never belong to a different era than the name beside it.
    ///
    /// - Parameters:
    ///   - key: A class key as a source note wrote it.
    ///   - span: The coverage years the surface's figures describe.
    /// - Returns: The other names, alphabetically; empty when the code names one place.
    func alternates(for key: String, coveringYears span: ClosedRange<Int>) -> [String] {
        guard let floor = schedules.map(\.startYear).min(),
              let schedule = schedules.first(where: { $0.governs(span, floor: floor) })
        else { return [] }
        let parts = key.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        // `first.isNumber` is subsumed by the class-set test against every schedule that
        // ships — all three list digits — and a mutation sweep duly survives its removal. It
        // stays because `gloss(for:coveringYears:)` above reads the key through exactly these
        // tests, the subject heads' included (L158), and the two must agree about which keys are
        // readable: a row cannot be given a name by one rule and its co-claimants by another.
        if let head = parts.first, let exporter = schedule.exporter(head: head, suffix: parts.count > 1 ? String(parts[1]) : nil),
           exporter.code != Self.worldCode {
            return schedule.countryAlternates?[exporter.code] ?? []
        }
        guard let head = parts.first, let first = head.first, first.isNumber,
              schedule.countryArrangedClasses.contains(String(first)),
              !schedule.filesBySubject(head)
        else { return [] }
        return schedule.countryAlternates?[String(head.dropFirst()).lowercased()] ?? []
    }

    /// What the figures after an exporting country's code name, or `nil` where "Export trade" says as much.
    ///
    /// Read on the scans of both later manuals, whose headings for the exporter's own measures agree (the 1950–59 manual's pages 27
    /// and 28, the 1960–63 one's 34 and 35): `7` is "Export tariff. Tax. Duty.", with bounties and subsidies in the first and "Other
    /// charges" in the second; `8` "Arms traffic. Control over exportation of arms and ammunition.", with `83` its unlawful
    /// shipments; and `9` "Other administrative measures affecting export trade", which are embargoes, export licenses and end-use
    /// checks. Thirty-one of the thirty-eight documents filed under `400` have one of the three, twenty-seven of them a 9. `41` is
    /// "Trade relations" in the 1960–63 manual alone (its page 34; `31` in the one before), and one of the thirty-eight has it.
    private static func exportSubject(_ figures: String, in schedule: Schedule) -> String? {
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

    /// Un-inverts the table's index forms — `"World, The"` reads as `"The World"`.
    ///
    /// NARA's table alphabetises, so it stores the article at the end. Left alone, `795.00` came
    /// out as "Korea and World, The".
    static func readable(_ name: String) -> String {
        for article in [", The", ", the", ", A", ", An"] where name.hasSuffix(article) {
            let stem = String(name.dropLast(article.count))
            let word = article.dropFirst(2)
            return "\(word) \(stem)"
        }
        return name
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
