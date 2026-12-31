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
    /// ## A number that gives two countries reads as both, with its subject (row L209)
    /// `724.3415` is Bolivia, Paraguay, and *Boundary questions. Composition of differences*. Until row L209 the second country was
    /// read only where nothing follows it, so this file, the Chaco dispute's, read "Bolivia". `DecimalFileNames.swift` has the rule,
    /// for these, for the World Wars' files, and for the classes on claims, extradition and the protection of citizens.
    ///
    /// - Parameters:
    ///   - key: A decimal class key as a source note wrote it (`"793.94"`).
    ///   - span: The coverage years the surface's figures describe.
    /// - Returns: `"China and Japan"`, `"Mexico — Petroleum"`, or `nil`.
    func gloss(for key: String, coveringYears span: ClosedRange<Int>) -> String? {
        guard let floor = schedules.map(\.startYear).min(),
              let schedule = schedules.first(where: { $0.governs(span, floor: floor) })
        else { return nil }
        return Self.reading(of: key, under: schedule)
    }

    /// A key's reading under one schedule, whatever the years: ``gloss(for:coveringYears:)`` once it has its schedule.
    private static func reading(of key: String, under schedule: Schedule) -> String? {
        let parts = key.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard let head = parts.first else { return nil }
        let digit = String(key.prefix(1)), code = head.dropFirst().lowercased()
        let suffix = parts.count > 1 ? String(parts[1]) : nil
        if let war = schedule.war(of: key) { return Self.named(war.name, subject: war.subject) }
        if let heading = schedule.ownHeadings?[key] { return heading }
        if let exporter = schedule.exporter(head: head, suffix: suffix) {
            let measure = Self.exportSubject(exporter.figures, in: schedule)
            guard exporter.code != Self.worldCode, let nation = schedule.countries[exporter.code] else { return measure }
            return Self.named(Self.readable(nation),
                              subject: measure ?? String(localized: "archival.classLabel.exportTrade", defaultValue: "Export trade"))
        }
        guard let nation = Self.country(of: key, under: schedule) else { return nil }
        if let pair = schedule.pair(of: key), let name = schedule.name(of: pair) { return name }
        // A head of 00 is the World, which has no second country to stand beside (L158).
        if schedule.relationsClasses.contains(digit), code != Self.worldCode, let suffix,
           let other = schedule.countries[suffix.lowercased()] {
            return Self.both(Self.readable(nation), Self.readable(other))
        }
        if let suffix, let subject = schedule.subjects[digit]?[suffix] {
            // The subject keeps the manual's own capitalisation. It was lower-cased while the
            // table held 61 subject headings, all of them common nouns ("Political affairs"); the
            // nested subdivisions are full of proper nouns, and any rule that lower-cases a first
            // word turns `.00N` into "Haiti — nazi. nazi activities" and `.142` into "United
            // States — red cross". These are headings in a filing manual, and reading them as the
            // manual prints them is both correct and the only rule with no wrong cases.
            return Self.named(Self.readable(nation), subject: subject)
        }
        return Self.readable(nation)
    }

    /// The country, as the table lists it, that a key's number files it under in one schedule, the exporting one for a file on
    /// export trade; or `nil` where the schedule arranges the key's class by subject, files its head by subject, or lists no such
    /// country.
    static func country(of key: String, under schedule: Schedule) -> String? {
        schedule.countryCode(of: key).flatMap { schedule.countries[$0] }
    }

    // MARK: Years that more than one schedule covers

    /// The schedules that `span` reaches, where it reaches more than one and none after the last: empty otherwise.
    ///
    /// A span that begins before the file does is read from its first year, as `Schedule.governs(_:floor:)` reads it. One that
    /// runs past the last schedule's end reaches years with no decimal file, and is refused, as `governs` refuses it.
    private func schedulesSharing(_ span: ClosedRange<Int>) -> [Schedule] {
        guard let floor = schedules.map(\.startYear).min(), let ceiling = schedules.map(\.endYear).max(),
              span.upperBound >= floor, span.upperBound <= ceiling else { return [] }
        let reached = schedules.filter { $0.startYear <= span.upperBound && $0.endYear >= max(span.lowerBound, floor) }
        return reached.count > 1 ? reached : []
    }

    /// The country that all of `reached` file a key under, by the latest one's name for it, or `nil`.
    ///
    /// A country renamed between two manuals is one country, and they say so: the 1910–1949 table has Thailand as the other name of
    /// number 92, Siam, and the 1950–1959 one has Siam as Thailand's. The other numbers whose name changed went to another place,
    /// as 68 did from Greece to Yugoslavia, and there neither table lists the other's name.
    private static func agreedCountry(of key: String, under reached: [Schedule]) -> String? {
        let names = reached.compactMap { country(of: key, under: $0) }
        guard names.count == reached.count, let latest = reached.last, let name = names.last else { return nil }
        let isOne = zip(reached, names).allSatisfy { schedule, was in
            was == name || schedule.otherNames(of: key).contains(name) || latest.otherNames(of: key).contains(was)
        }
        return isOne ? name : nil
    }

    /// What the schedules agree a key means, where its years reach more than one of them and ``gloss(for:coveringYears:)``
    /// therefore says nothing: the reading they all give, in the same words, or else both the countries they all give (row L209),
    /// or else the country.
    ///
    /// `893.00` is cited in volumes that cover 1910 to 1960. The first schedule reads it as China's political affairs and the
    /// later two as an economic file of China's, so its subject changed and its country didn't: it reads "China". `740.5`
    /// is Europe's under all three. `868.00` is Greece's in the first and Yugoslavia's from 1950, so it stays a number. `892.00`
    /// was Siam's and is Thailand's, which is one country (``agreedCountry(of:under:)``). `411.4841` is trade between the United
    /// States and Poland in both of the later ones, which number its subject differently, so it reads "United States and Poland". It
    /// is the Subject-Numeric table's rule for years that both its editions cover (`SubjectNumericLabelTable`, decision 68).
    ///
    /// - Parameters:
    ///   - key: A decimal class key as a source note wrote it.
    ///   - span: The coverage years the surface's figures describe.
    /// - Returns: The reading, both countries, the first alone, or `nil`, also where one schedule covers all the years.
    func agreedGloss(for key: String, coveringYears span: ClosedRange<Int>) -> String? {
        let reached = schedulesSharing(span)
        let readings = Set(reached.map { Self.reading(of: key, under: $0) })
        // The same words in all of them, which can name no country: `400.009` is export controls in general.
        if readings.count == 1, let reading = readings.first { return reading }
        let pairs = Set(reached.map { schedule in schedule.pair(of: key).flatMap(schedule.bothCountries(of:)) })
        if pairs.count == 1, let both = pairs.first, let both { return both }
        return Self.agreedCountry(of: key, under: reached).map(Self.readable)
    }

    /// The other places that any of the schedules behind ``agreedGloss(for:coveringYears:)`` files under the key's country, and
    /// the country's earlier name where it was renamed, alphabetically; empty where that is `nil`.
    ///
    /// - Parameters:
    ///   - key: A class key as a source note wrote it.
    ///   - span: The coverage years the surface's figures describe.
    /// - Returns: The other names.
    func agreedAlternates(for key: String, coveringYears span: ClosedRange<Int>) -> [String] {
        let reached = schedulesSharing(span)
        guard let nation = Self.agreedCountry(of: key, under: reached) else { return [] }
        let names = reached.compactMap { Self.country(of: key, under: $0) } + reached.flatMap { $0.otherNames(of: key) }
        return Set(names).subtracting([nation]).sorted()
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
        // The tests that decide whether a number has a country are the ones `gloss(for:coveringYears:)` reads it by, the subject
        // heads' and the exporter's included, and the two must agree about which keys are readable: a row cannot be given a
        // name by one rule and its co-claimants by another.
        return schedule.otherNames(of: key)
    }

    /// The number of a key's country as the key has it, which ``alternates(for:coveringYears:)`` and
    /// ``agreedAlternates(for:coveringYears:)`` list the other places of: `61` of `861.77`, `11F` of `711F.1914`, and the exporter's
    /// in `400.379`. `nil` where the years' schedules read no country in it (row L214, the owner's answer 1102).
    func countryNumber(for key: String, coveringYears span: ClosedRange<Int>) -> String? {
        reached(by: span).first?.countryCode(of: key)?.uppercased()
    }

    /// The schedules that `span` is read by: the one that governs it, or those it reaches together (``schedulesSharing(_:)``).
    private func reached(by span: ClosedRange<Int>) -> [Schedule] {
        let shared = schedulesSharing(span)
        return shared.isEmpty ? schedules.filter { $0.governs(span, floor: schedules.map(\.startYear).min() ?? $0.startYear) } : shared
    }

    /// The names a search finds a file by, beside the one it reads and the other places of its number: what *FRUS* prints for a
    /// World War's (`European War 1939`), and the two countries where its name has neither in those words (row L209).
    ///
    /// - Parameters:
    ///   - key: A class key as a source note wrote it.
    ///   - span: The coverage years the surface's figures describe.
    /// - Returns: The names, the closest first; empty where its name says them, and where the years' schedules don't read the key alike.
    func searchNames(for key: String, coveringYears span: ClosedRange<Int>) -> [String] {
        let reached = reached(by: span)
        guard let first = reached.first, Set(reached.map { Self.reading(of: key, under: $0) }).count == 1 else { return [] }
        return first.searchNames(of: key)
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
    /// out as "Korea and World, The". A state's style stands there too, and since row L215 a subject can follow it.
    static func readable(_ name: String) -> String {
        guard let comma = name.range(of: ", ", options: .backwards) else { return name }
        let last = name[comma.upperBound...]
        guard ["The", "the", "A", "An"].contains(last) || last.hasSuffix(" of") || last.hasSuffix(" of the") else { return name }
        return "\(last) \(name[..<comma.lowerBound])"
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
