// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import PDFKit

// MARK: - DecimalClassLabelRunner

/// Builds `decimal-class-labels.json` from NARA's published classification manuals (#828).
///
/// ## The sources stay local, and that is deliberate
/// The manuals are public-domain NARA publications of a few megabytes each. They are read from
/// paths given in the environment rather than committed, the same convention `VOLUMES_DIR` and
/// `HARVEST_DIR` already follow: the artifact is the reproducible product, the scans are the
/// input. Every emitted vocabulary carries the title of the document it came from, so a reader
/// checking a label knows which publication to open even though the repo does not hold it.
///
/// ## It throws rather than emitting a thin table
/// A label table that silently lost the country column would render every decimal class as a bare
/// number again — the exact state #828 exists to end — while the build exited 0. Each schedule
/// must reach floors the parse has actually been measured against.
public enum DecimalClassLabelRunner {

    /// A parse that could not meet its own floor.
    public struct GenerationError: Error, CustomStringConvertible {
        /// What went wrong.
        public let description: String
    }

    /// One era's inputs.
    private struct Source {
        let id: String
        let start: Int
        let end: Int
        /// Which column of the country table this era reads (0-based).
        let countryColumn: Int
        let manualPath: String
        let title: String
        /// Floors, measured on the shipped scans.
        let minClasses: Int
        let minSubjects: Int
        /// Whether this manual's subject-suffix layer is trustworthy enough to ship (#1210).
        ///
        /// The 1910–49 manual states its subdivisions in a subdivision TREE, which
        /// ``parseSubjects`` reads cleanly: 693 suffixes, of which 6 carry a `**` — and those six
        /// are the manual's own placeholder for a country ("Naval and coaling stations of country
        /// ** in country ††"), not parse noise.
        ///
        /// The 1950–59 and 1960–63 handbooks also carry an **alphabetical index**, which pairs a
        /// subject NAME with a class reference (`Silk 8**.355`). The same pattern reads those
        /// backwards, filing a class-8 subject under whatever digit precedes it: measured, **399 of
        /// 507** entries for 1950–59 and **205 of 311** for 1960–63 carry a stray class reference,
        /// and the damage is not cosmetic — `795.00` glossed as *Korea — Amusements 8\*\*.45*.
        ///
        /// So the layer is refused wholesale rather than shipped mislabelling. The class, country
        /// and relations layers are verified and DO ship, which is what makes `611.93` read
        /// *United States and China*. The two handbooks' subjects are typed from the pages instead, in ``LaterNames`` (row L215), as the
        /// headings that follow a SECOND country are in ``PairedHeadings`` (row L209).
        let shipsSubjects: Bool
    }

    /// Runs the generator.
    ///
    /// - Parameter environment: Process environment.
    /// - Throws: ``GenerationError`` when a parse misses a measured floor.
    public static func run(environment: [String: String] = ProcessInfo.processInfo.environment) throws {
        func path(_ key: String, _ fallback: String) -> String { environment[key] ?? fallback }
        let downloads = path("SCHEDULE_DIR", NSHomeDirectory() + "/Downloads")
        let countryPath = path("COUNTRY_NUMBERS", downloads + "/country-numbers-list.pdf")
        let output = path("OUTPUT", "FRUSExplorer/Resources/decimal-class-labels.json")

        let sources = [
            Source(id: "1910-1949", start: 1910, end: 1949, countryColumn: 0,
                   manualPath: path("MANUAL_1910_49", downloads + "/manual-1910-49.pdf"),
                   title: "RG 59 Department of State Classification of Correspondence, "
                        + "August 1910 – December 1949 (National Archives and Records Administration)",
                   // NINE, not ten: the 1910–49 schedule HAS no class 9. Its summary runs 000
                   // through 800 and the string "900" appears nowhere in the manual — the class
                   // arrives with the 1950 renumbering, as "Other Internal Affairs". A floor of
                   // ten here would reject a complete parse of a complete source.
                   // 693 subject suffixes parse: 62 stems plus 631 nested subdivisions. The floor
                   // sits just under that rather than at the old 60, because 60 is met by the
                   // stem pass ALONE — a nested pass that silently stopped matching would leave a
                   // table that still passes, still ships, and still labels `812.6363` "Mexico".
                   minClasses: 9, minSubjects: 650, shipsSubjects: true),
            Source(id: "1950-1959", start: 1950, end: 1959, countryColumn: 1,
                   manualPath: path("MANUAL_1950_59", downloads + "/manual-1950-59.pdf"),
                   title: "Records Codification Manual, Department of State "
                        + "(adopted 1 January 1950) (National Archives and Records Administration)",
                   minClasses: 10, minSubjects: 0, shipsSubjects: false),
            Source(id: "1960-1963", start: 1960, end: 1963, countryColumn: 2,
                   manualPath: path("MANUAL_1960_63", downloads + "/manual-1960-63.pdf"),
                   title: "Records Classification Handbook, Department of State (1960–1963) "
                        + "(National Archives and Records Administration)",
                   minClasses: 10, minSubjects: 0, shipsSubjects: false),
        ]

        let countryTitle = "Department of State 1910–1963 Central Decimal File Country Numbers "
            + "(National Archives and Records Administration)"
        let countries = try parseCountries(at: countryPath)
        print("[DecimalClassLabels] country table: \(countries.count) rows")

        var schedules: [DecimalClassLabels.Schedule] = []
        // #1204: the refusals are recorded, not merely printed. A consumer asking "is there a
        // 1958 schedule?" gets `no, and here is how short it fell` rather than a silence
        // indistinguishable from an era nobody attempted.
        var omissions: [DecimalClassLabels.Coverage.Omission] = []
        for source in sources {
            let text = try plainText(of: source.manualPath)
            var classes = parseClasses(text)
            // #1210: when the flattened text layer cannot pair a label with its gloss, read the
            // block off the PAGE instead. Only when the text pass came up short, so a manual that
            // parses cleanly is never re-read by a geometry pass that could only agree with it.
            if classes.count < source.minClasses,
               let byGeometry = classesByGeometry(of: source.manualPath),
               byGeometry.count > classes.count {
                print("[DecimalClassLabels] \(source.id): text layer gave \(classes.count) classes, "
                      + "page geometry gave \(byGeometry.count)")
                classes = byGeometry
            }
            // Curated class glosses override the parse, the same precedence the country table uses:
            // a hand-checked reading beats OCR damage, and each override is printed for review.
            var glossed = classes
            for (digit, entry) in Self.classCorrections[source.id] ?? [:] {
                if glossed[digit] != entry.name {
                    print("[DecimalClassLabels] \(source.id) class \(digit) corrected: "
                          + "\(glossed[digit] ?? "(absent)") -> \(entry.name)")
                }
                glossed[digit] = entry.name
            }
            var subjects = parseSubjects(text)
            // The stem pass runs FIRST so the 62 entries it already ships keep their values
            // exactly, and the nested pass adds only suffixes it left unclaimed.
            //
            // 1910–49 ONLY. The nested idiom is a property of a manual's typography, not of the
            // decimal file, and the two later manuals have neither been read nor measured — run
            // blind against them this pass yields 507 and 311 further suffixes, numbers that mean
            // nothing until someone has looked at what they say. Those schedules are skipped
            // below for unrelated reasons, so admitting the pass would cost nothing today and
            // ship silently the moment either one starts parsing.
            if source.id == "1910-1949" {
                for (suffix, gloss) in nestedSubjects(text, ofClass: "8")
                where subjects["8"]?[suffix] == nil {
                    subjects["8", default: [:]][suffix] = gloss
                }
                for slip in Self.subjectSlips {
                    guard subjects[slip.digit]?[slip.figures] == slip.printed else {
                        throw GenerationError(description: "\(source.id): `\(slip.digit)**.\(slip.figures)` no longer reads "
                            + "“\(slip.printed)”, which a correction is for")
                    }
                    subjects[slip.digit]?[slip.figures] = slip.reads
                }
            }
            // The COLUMN SPAN of each claim — how many eras this row holds this code across.
            // A head entry keeps its number as the file is reissued; a redirect row takes it in
            // one era only. That is the document distinguishing them, and it is the signal the
            // tie-break below reads first.
            let era: [(name: String, code: String, span: Int)] = countries.compactMap { row in
                guard let code = row.codes[source.countryColumn] else { return nil }
                let span = row.codes.filter { $0?.lowercased() == code.lowercased() }.count
                return (name: row.name, code: code, span: span)
            }
            // Several names legitimately share one code — 65 is both `Italy` and `Rhodes Island`,
            // because Italy held the Dodecanese for the period this schedule covers. First-wins
            // over a Dictionary resolved that by hash order, which is how the table came to gloss
            // 65 as "Rhodes Island".
            //
            // **THE COLUMN SPAN IS TRIED BEFORE THE NAME LENGTH, and reading the columns is what
            // made that necessary.** Shortest-name alone prefers the sovereign state over the
            // territory filed under it often enough to look like a rule — `France` over `Corsica`
            // — but it is a proxy, and once #1256 stopped inventing columns the proxy started
            // losing: `75` gained its redirect rows and came back as `Galla` (5 letters) rather
            // than `Ethiopia` (8), and `51f` as `Mahe` rather than `French India`. The span says
            // the same thing the length was standing in for, and says it from the document:
            // Ethiopia holds 75 in two eras where Galla holds it in one.
            //
            // Length remains the second key and alphabetical order the third, so the result is
            // still total and deterministic.
            var byCode: [String: String] = [:]
            var displaced: [String: [String]] = [:]
            // EVERY name the table files under a code, winner included. `displaced` cannot serve:
            // it is built during the tie-break, before the curated corrections override a winner,
            // so a corrected code would list its own vended name as an alternate and omit the
            // name it replaced. Measured, that shipped `11f = Panama Canal Zone (also: … Panama
            // Canal Zone)`.
            var claimants: [String: Set<String>] = [:]
            var shared = 0
            // Sorted by the NAME's length — `lhs.key` — not the code's. Sorting on `value`
            // ordered by code length, which is nearly constant, so the tie-break never ran and
            // 51 came back as "Corsica" rather than "France".
            for (name, code, _) in era.sorted(by: { lhs, rhs in
                if lhs.span != rhs.span { return lhs.span > rhs.span }
                if lhs.name.count != rhs.name.count { return lhs.name.count < rhs.name.count }
                return lhs.name < rhs.name
            }) {
                let key = code.lowercased()
                claimants[key, default: []].insert(name)
                if byCode[key] == nil {
                    byCode[key] = name
                } else {
                    shared += 1
                    // **Which names lost, not just how many.** The count alone said 190 names
                    // shared a taken code and named none of them, so a wrong winner — `60f` as
                    // "Ruthenia" over "Czechoslovakia", 82 documents — was invisible in the log
                    // and had to be found by reading the artifact. #1201.
                    displaced[key, default: []].append(name)
                }
            }
            // **A curated row overrides the heuristic, it does not merely fill a gap.**
            // `where byCode[code] == nil` meant a code the shortest-name rule had already answered
            // wrongly could not be corrected at all — `60f` came back as "Ruthenia" over
            // "Czechoslovakia" and the curated entry beside it was silently inert. The tie-break is
            // a heuristic; an entry here is hand-verified against the source and carries the
            // quotation that establishes it, so it is the better evidence and wins.
            var corrected = 0
            var overrode = 0
            for (code, entry) in Self.corrections(for: source.id) {
                if let sitting = byCode[code] {
                    guard sitting != entry.name else { continue }
                    overrode += 1
                } else {
                    corrected += 1
                }
                byCode[code] = entry.name
            }
            if corrected > 0 || overrode > 0 {
                print("[DecimalClassLabels] \(source.id): \(corrected) curated corrections "
                    + "applied for codes this scan mangles, \(overrode) overriding a parsed name")
            }
            if shared > 0 {
                print("[DecimalClassLabels] \(source.id): \(shared) further names share a code "
                    + "already taken (territories filed under the power holding them)")
                // The contested codes, so a wrong winner can be seen rather than discovered later
                // in the artifact. Sorted for a reproducible log.
                //
                // Printed from the SHIPPED list, not from `displaced`: the two differ on exactly
                // the codes curation touched, and the scans are not in the repository, so this
                // log is the review surface. Printing `displaced` had `91` reading
                // `India (also: India, Karikal, …)` — the vended name among its own alternates
                // and `Mahe`, the name curation replaced, missing — while the artifact beside it
                // was right.
                let shipped = Self.alternates(claimants: claimants, vended: byCode,
                                              alreadySaid: Self.namesAlreadySaid(for: source.id))
                for key in shipped.keys.sorted() {
                    print("[DecimalClassLabels]   \(key) = \(byCode[key]!) "
                        + "(also: \(shipped[key]!.joined(separator: ", ")))")
                }
            }

            // A schedule that does not parse COMPLETELY is omitted rather than shipped thin.
            // Half a class table is worse than none: the keys it does not name render as bare
            // numbers indistinguishable from the ones it cannot reach, so a reader cannot tell
            // an unlabelled class from an unlabellable one. The omission is printed, and
            // `coverage.notShipped` records it with these counts, so nothing about it is silent.
            //
            // #1204 found the floor is sound for a REASON THIS COMMENT DID NOT STATE, and the
            // difference matters to anyone tempted to lower it. `DecimalClassLabelTable.file(_:citedIn:)`
            // never names a file by `classes` — it needs a manual of the file's years,
            // `countryArrangedClasses` and `countries`, and its last line returns a BARE COUNTRY
            // NAME, shaped exactly like a complete gloss. The country table comes from a
            // different, born-digital PDF that parses cleanly for all three eras (200 and 215
            // codes here, both over the floor). So lowering `minClasses` would not yield a table
            // that stays mostly silent; it would yield one that glosses nearly every post-1950
            // country-arranged key, most of them down to that bare-country fallback. The
            // thinness measured is not the thinness that gates display.
            // Refused layers are emptied BEFORE the floor is measured, so the count that gates
            // and the table that ships are the same object — a floor reported over rows nobody
            // will read is the kind of number that looks like verification and is not.
            let shippableSubjects = source.shipsSubjects ? subjects : [:]
            let subjectCount = shippableSubjects.values.reduce(0) { $0 + $1.count }
            // `classes`, NOT `glossed`: the floor measures what the PARSER achieved. Counting the
            // curated map instead would let a hand list buy its way past a floor that exists to say
            // the scan was not read well enough — and the floor would then be measuring curation
            // effort rather than parse quality. Both current corrections repair a gloss the parser
            // already found, so the two counts agree today; the distinction is for the day they
            // would not.
            guard classes.count >= source.minClasses,
                  subjectCount >= source.minSubjects,
                  byCode.count >= Self.minCountries
            else {
                let reason = "This scan needs a pass of its own — its text layer letter-spaces "
                    + "every word, and a partially-named class table would mislabel rather than "
                    + "label."
                print("[DecimalClassLabels] SKIPPING \(source.id): \(classes.count) classes "
                    + "(floor \(source.minClasses)), \(subjectCount) subjects "
                    + "(floor \(source.minSubjects)), \(byCode.count) countries "
                    + "(floor \(Self.minCountries)). " + reason)
                omissions.append(.init(
                    scheduleId: source.id, startYear: source.start, endYear: source.end,
                    source: source.title, reason: reason,
                    parsed: .init(classes: classes.count, subjects: subjectCount,
                                  countries: byCode.count),
                    floors: .init(classes: source.minClasses, subjects: source.minSubjects,
                                  countries: Self.minCountries)))
                continue
            }

            // The headings under a second country (row L209). A class read short would name some files by both their countries and the
            // next by the first alone, with nothing to say so, and it is this schedule's text that they are read from.
            let paired = PairedHeadings.headings(for: source.id, in: text)
            for (digit, floor) in PairedHeadings.floors.sorted(by: { $0.key < $1.key }) where source.id == "1910-1949" {
                let found = paired[digit]?.count ?? 0
                guard found >= floor else {
                    throw GenerationError(description: "\(source.id): class \(digit) gave \(found) headings under a second country, and its "
                        + "pages print \(floor)")
                }
            }

            // The names typed from the later manuals' pages (row L215), and what one of the two that cover 1950–59 has alone.
            let later = LaterNames.names(for: source.id)

            print("[DecimalClassLabels] \(source.id): \(classes.count) classes, "
                + "\(byCode.count) countries, \(subjectCount) subject suffixes, "
                + "\(paired.values.reduce(0) { $0 + $1.count }) headings under a second country, "
                + "\(later.all.subjects.values.reduce(0) { $0 + $1.count }) typed subjects, \(later.all.headings.count) numbers of their own "
                + "and \(later.all.forms.count) forms, with \(later.editions.count) editions")
            schedules.append(DecimalClassLabels.Schedule(
                id: source.id, startYear: source.start, endYear: source.end, source: source.title,
                classes: glossed,
                countryArrangedClasses: countryArranged(for: source.id),
                relationsClasses: relationsClasses(for: source.id),
                subjectHeads: subjectHeads(for: source.id),
                pairClasses: PairedHeadings.classes(for: source.id),
                pairSubjects: paired.merging(later.all.pairSubjects) { $0.merging($1) { $1 } },
                ownHeadings: PairedHeadings.ownHeadings(for: source.id).merging(later.all.headings) { $1 },
                forms: later.all.forms, editions: later.editions,
                countries: byCode,
                // The claimants the tie-break did not take. Already computed to be logged; now
                // shipped, so a surface can say a code names more than one place.
                countryAlternates: Self.alternates(claimants: claimants, vended: byCode,
                                                   alreadySaid: Self.namesAlreadySaid(for: source.id)),
                subjects: shippableSubjects.merging(later.all.subjects) { $0.merging($1) { $1 } },
                sources: .init(schedule: source.title, countries: countryTitle)))
        }

        // The 1910–49 schedule is the one #828 exists for — before 1948 the class lens IS the
        // named archival record (3.9% named-collection coverage against 93–98% class-key
        // coverage), and it is the era rendering as bare numbers today. Shipping without it
        // would be shipping the feature's premise unmet.
        guard schedules.contains(where: { $0.id == "1910-1949" }) else {
            throw GenerationError(description:
                "the 1910–1949 schedule did not parse. It is the era this artifact exists to "
                + "label; the later schedules are additions, not substitutes.")
        }

        // #1204: the era contract, built from the schedules that actually shipped rather than
        // asserted, so it cannot drift from them. `renumberedAt` is the one constant — it is a
        // fact about the classification, not about this build.
        let coverage = DecimalClassLabels.Coverage(
            renumberedAt: Self.renumberedAt,
            decimalFileOpensIn: Self.decimalFileOpensIn,
            glossableYears: schedules.map {
                .init(scheduleId: $0.id, startYear: $0.startYear, endYear: $0.endYear)
            },
            keyOutsideGlossableYears: "no-gloss",
            notShipped: omissions,
            note: "A key is glossable only when the document's own date falls inside one of "
                + "`glossableYears`. Outside them this file has NO gloss — do not compose one "
                + "from a schedule that does not govern the key's era. The classification was "
                + "renumbered in \(Self.renumberedAt), so composing across that year returns a "
                + "plausible WRONG reading rather than a miss: `411` reads as Claims under the "
                + "1910–1949 schedule where the editors gloss `411.48` as Poland, and `48` reads "
                + "as British Africa — and `48` is live in TWO of this schedule's vocabularies "
                + "at once (country `British Africa`, class-8 subject `Calamities. Disasters`), "
                + "so a hand-composed reading has more than one way to be wrong. For years "
                + "listed in `notShipped`, gloss from `volume_sources` instead. This governs "
                + "GLOSSING only: whether a key is well-formed is a separate, deliberately "
                + "era-blind test, so a post-1950 key composing against these vocabularies is "
                + "expected and is not a licence to gloss it. If you are gating a whole VOLUME's "
                + "coverage span rather than a document's date, clamp the span's lower bound to "
                + "`decimalFileOpensIn` before testing containment — a volume covering 1861–1947 "
                + "holds no pre-1910 decimal keys to mislabel, and literal containment would "
                + "silence it.")

        let table = DecimalClassLabels(
            // 3 since row L209: `pairClasses`, `pairSubjects` and `ownHeadings`, and classes 2 to 4 among the ones arranged by country.
            // 4 since row L215: `forms` and `editions`, and a key of `ownHeadings` that ends in a dash or a space.
            schemaVersion: 4,
            generated: environment["GENERATED_DATE"] ?? Self.today(),
            provenance: "Parsed from NARA's published classification manuals and the 1910–1963 "
                + "country-number table. The manuals are not redistributed here; every vocabulary "
                + "carries the title of the document it was read from. The classification was "
                + "RENUMBERED in 1950 — class 7 is Political Relations of States before that date "
                + "and Internal Political and National Defense Affairs after it — so a key resolves "
                + "only against the schedule governing its own era. Class 8's subject suffixes run "
                + "the manual's full subdivision tree (`.6363 Petroleum` beneath `.636 Carbon. "
                + "Graphite` beneath `.63 Mines. Mining`). The headings that follow a SECOND "
                + "country are in `pairSubjects`: `724.3415` is Bolivia (24), Paraguay (34) and "
                + "Boundary questions (15). `pairClasses` says what the two countries of a class are to "
                + "each other where they don't stand alike. A few long headings are shortened there. "
                + "From 1950, `ownHeadings` has the files that aren't arranged by country, such as `320`, the General Assembly. "
                + "A key there that ends in a dash or a space stands for the number with any initials or name after it. "
                + "`forms` has the numbers with a country inside, `**` the first and `##` the second: `7**.563##` makes "
                + "`711.56396` a base of the United States in the Philippines. Two manuals cover 1950–1959, and `editions` has what "
                + "each has alone. The subjects and names of 1950 to 1963 are typed from the manuals' pages, for the numbers that "
                + "FRUS cites, and some are shortened or worded from the documents. "
                + "Otherwise a gloss is the manual's wording "
                + "and is not unique — `.711` and `.731` are both Laws and regulations, of postal "
                + "and of cable service — so it supplements the key rather than replacing it.",
            schedules: schedules,
            coverage: coverage)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(table)
        try data.write(to: URL(fileURLWithPath: output))
        print("[DecimalClassLabels] wrote \(output) (\(data.count) bytes)")
    }

    /// The floor a schedule's country table must clear to ship.
    ///
    /// Named rather than inline because `coverage.notShipped` publishes it: a floor a reader can
    /// see beside the count that missed it is a measurement, where a bare `100` in a guard is not.
    static let minCountries = 100

    /// The year the classification was renumbered, after which the same digits mean other things.
    static let renumberedAt = 1950

    /// The year the central decimal file opens. Published so `glossableYears` is reproducible
    /// against a span-gating consumer as well as a document-gating one — see `Coverage`.
    static let decimalFileOpensIn = 1910

    /// The classes a schedule arranges by country.
    ///
    /// Read off the manuals rather than inferred: 1910–49 arranges classes 6, 7 and 8 by country
    /// ("Arranged by countries" in its summary block), and the 1950 renumbering arranges classes 4
    /// to 9 by country. So are extradition, protection and claims, classes 2, 3 and 4 until 1949, and class 2, protection,
    /// from 1950 (row L209): `3**.††` is "Protection in country ** of private and notional [national] interest of country ††",
    /// on the 1910–49 manual's page 38. Class 3 of both later manuals, "International Conferences, Congresses,
    /// Meetings and Organizations", is arranged by conference and organization instead: `310` is
    /// the United Nations, `320` its General Assembly, `357` the pacific settlement of disputes,
    /// and `39d` a conference on class d's subjects (`396.1-GE`, the Geneva conferences). Its
    /// figures read as country codes, so while class 3 was listed here `396.1-GE` read as
    /// "Philippines" and `320` as "South and Central America" (plan of record row L158).
    private static func countryArranged(for id: String) -> [String] {
        id == "1910-1949" ? ["2", "3", "4", "6", "7", "8"] : ["2", "4", "5", "6", "7", "8", "9"]
    }

    /// The heads a schedule files by subject, though their class is arranged by country.
    ///
    /// A head is the class digit and the figures before the point. Both later manuals open class 6
    /// with subject headings whose countries are in the suffix: `601` diplomatic representation
    /// (`601.6111`, the Soviet Union's in the United States), `602` consular representation and
    /// `603` the representation of United States interests by another power. The 1950–59 manual
    /// opens class 5 with `501`, its general heading, which the 1960–63 handbook doesn't have. Their
    /// figures are the country table's codes for Outer Space (`01`), the Antarctic (`02`) and the
    /// Arctic (`03`), so before plan of record row L158 they read as those places. Both manuals also
    /// file a country's export trade under `400`, with the exporter in the suffix (`400.11`, the
    /// United States'), whose `00` read as the World, the importing side (the owner's answer 708).
    /// Class 7 is arranged by country throughout, so `702.022`, the Antarctic's own file, keeps its
    /// reading.
    private static func subjectHeads(for id: String) -> [String] {
        switch id {
        case "1950-1959": ["400", "501", "601", "602", "603"]
        case "1960-1963": ["400", "601", "602", "603"]
        default: []
        }
    }

    /// The classes whose suffix is a second country rather than a subject.
    ///
    /// In 1910–49 that is class 7 alone — "Political Relations of States", read country-to-country
    /// — while class 8, "Internal Affairs of States", is one country and a subject. Class 6, "Commerce", has a second country
    /// too, but the first imports from it, so it is one of ``PairedHeadings/classes(for:)``. They are all arranged by
    /// country and their keys are identically shaped, so the reading cannot be inferred from the
    /// key: treating class 8 as relations turned `893.51` into "China and France" when it means
    /// China's internal affairs, subject .51.
    ///
    /// The 1950 renumbering moves political relations to class 6, "International Political
    /// Relations", where `6**.##` is the relations between country ** and country ## (`611.61`,
    /// the United States and the Soviet Union).
    private static func relationsClasses(for id: String) -> [String] {
        id == "1910-1949" ? ["7"] : ["6"]
    }

    // MARK: - Parsing

    /// Flattens a PDF's text layer, normalising the letter-spacing the 1950s scans carry.
    private static func plainText(of path: String) throws -> String {
        guard let document = PDFDocument(url: URL(fileURLWithPath: path)) else {
            throw GenerationError(description: "cannot open \(path)")
        }
        var text = ""
        for index in 0..<document.pageCount {
            text += document.page(at: index)?.string ?? ""
            text += "\n"
        }
        guard !text.isEmpty else {
            throw GenerationError(description: "\(path) has no text layer to parse")
        }
        return text
    }

    /// `"7"` → `"Political Relations of States"`, from a manual's own headings.
    ///
    /// Two shapes, because the manuals differ. The 1950s handbooks head each division `Class 7`
    /// (rendered `Clas s 7` by their scan's letter-spacing); the 1910–49 manual states its classes
    /// in a SUMMARY block as round hundreds — `700 Political Relations of States`.
    ///
    /// The round-hundred pattern is confined to that summary block, because the manual goes on to
    /// use the same shape in running prose: matched over the whole document it captured "Wireless
    /// Telegraphy has the number 8**…" as the gloss for class 8. A label table that mislabels is
    /// worse than one that omits, so the search window is bounded to the block that is a list of
    /// classes by construction.
    static func parseClasses(_ text: String) -> [String: String] {
        var result: [String: String] = [:]
        // The SUMMARY block runs FIRST because it is authoritative: it is a list of classes by
        // construction. The `Class N` headings are the fallback, and left first they lose — the
        // manual's prose contains "...substantially as Class 8..." mid-sentence, which claimed
        // class 8 for "Wireless Telegraphy has the number 8**.74" before the summary's own
        // "800 Internal Affairs of States" could be read.
        //
        // The summary block: from the heading to the first class body that follows it.
        if let summary = text.range(of: "SUMMARY"),
           let regex = try? NSRegularExpression(pattern: #"(?:^|\s)(\d)00\s+([A-Z][^\n]{4,90})"#) {
            let end = text.range(of: "Class 0", range: summary.upperBound..<text.endIndex)?.lowerBound
                ?? text.index(summary.upperBound, offsetBy: 4000, limitedBy: text.endIndex)
                ?? text.endIndex
            collect(regex, in: String(text[summary.upperBound..<end]), into: &result)
        }
        // BEFORE the line-bounded fallback, for the reason the SUMMARY pass runs before it too: the
        // block is a list of classes by construction, and the fallback stops at end-of-line. Left
        // second, the fallback claimed class 3 as "International Conferences, Congresses, Meetings
        // and" — a gloss ending on the word "and" — and this pass then skipped it as already known.
        collectFromRecordsBlock(text, into: &result)
        if let regex = try? NSRegularExpression(pattern: #"Clas\s*s\s+(\d)\s+([A-Z][^\n]{4,90})"#) {
            collect(regex, in: text, into: &result)
        }
        return result
    }

    /// The post-1950 manuals' `CLASSES OF RECORDS` block, whose glosses WRAP and whose word
    /// "Class" is itself letter-spaced on some rows (#1210).
    ///
    /// ## Two things the `Clas s N` fallback cannot do here
    /// **The word is spaced through, not just once.** The 1960–63 handbook heads most rows `Class 4`
    /// but two of them `C l a s s 4` — measured, exactly classes 4 and 5 — so a pattern that tolerates
    /// one interior space finds eight of ten and reports a schedule that misses precisely
    /// *International Trade and Commerce* and *International Informational and Educational Relations*.
    ///
    /// **The gloss runs past the line.** Class 3's is `International Conferences, Congresses,
    /// Meetings and` / `Organizations.` / `United Nations. Multilateral Treaties.` — a line-bounded
    /// capture ends it on the word "and". Every gloss in the shipped 1910–49 schedule is a complete
    /// phrase, so a truncated one is not a thin label but a wrong one.
    ///
    /// So this pass runs to the NEXT heading rather than to end-of-line, and is bounded to the block
    /// that is a list of classes by construction — the same reasoning the SUMMARY window above rests
    /// on, and for the same reason: matched over the whole document, `Class 3` also catches
    /// `Pacific Salmon Fisheries Commission 611.4261` out of the index.
    ///
    /// Runs AFTER the 1910–49 summary window, so it can never displace it — that manual has no such
    /// block and this pass finds nothing in it — and BEFORE the line-bounded `Clas s N` fallback, which
    /// would otherwise claim class 3 with a gloss ending on the word "and" and leave this pass nothing
    /// to correct.
    static func collectFromRecordsBlock(_ text: String, into result: inout [String: String]) {
        // The block heading is letter-spaced too: `C L A S S E S  O F  R E C O R D S`.
        guard let headingRegex = try? NSRegularExpression(
                pattern: #"C\s*L\s*A\s*S\s*S\s*E\s*S\s+O\s*F\s+R\s*E\s*C\s*O\s*R\s*D\s*S"#),
              let start = headingRegex.firstMatch(
                in: text, range: NSRange(text.startIndex..., in: text)),
              let startRange = Range(start.range, in: text)
        else { return }
        // The block ends at the manual's own note beneath it, or after a bounded window — never at
        // end of document, or class 9's gloss would swallow the rest of the manual.
        let afterHeading = startRange.upperBound
        let cap = text.index(afterHeading, offsetBy: 3_000, limitedBy: text.endIndex) ?? text.endIndex
        let end = text.range(of: "Note:", range: afterHeading..<cap)?.lowerBound ?? cap
        let block = String(text[afterHeading..<end])

        guard let classRegex = try? NSRegularExpression(
                pattern: #"C\s*l\s*a\s*s\s*s\s+(\d)\b"#) else { return }
        let matches = classRegex.matches(in: block, range: NSRange(block.startIndex..., in: block))
        for (index, match) in matches.enumerated() {
            guard let digit = Range(match.range(at: 1), in: block).map({ String(block[$0]) }),
                  let headEnd = Range(match.range, in: block)?.upperBound else { continue }
            let glossEnd = index + 1 < matches.count
                ? (Range(matches[index + 1].range, in: block)?.lowerBound ?? block.endIndex)
                : block.endIndex
            guard headEnd < glossEnd else { continue }
            let cleaned = trimGloss(tightenPunctuation(despace(String(block[headEnd..<glossEnd]))))
            // A run-together label column ("Class 1 Class 2 …") yields an empty or tiny gloss here,
            // because the next heading follows immediately — which is exactly how the 1950–59
            // manual's flattened block declines to be read, rather than being read wrongly.
            if result[digit] == nil, cleaned.count >= 5 { result[digit] = cleaned }
        }
    }

    /// Files every match of `regex` that names a class not already known.
    private static func collect(_ regex: NSRegularExpression, in text: String,
                                into result: inout [String: String]) {
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let digit = Range(match.range(at: 1), in: text).map({ String(text[$0]) }),
                  let gloss = Range(match.range(at: 2), in: text).map({ String(text[$0]) })
            else { continue }
            let cleaned = trimGloss(despace(gloss))
            if result[digit] == nil, cleaned.count >= 5 { result[digit] = cleaned }
        }
    }

    /// `"8"` → (`"72"` → `"Telegraph"`), from the manual's `N**.NN` STEM entries.
    ///
    /// Every entry this pass finds spells its class out, which is how the manual writes the top of
    /// each subdivision and nothing else — the tree beneath a stem drops the class and is read by
    /// ``nestedSubjects(_:ofClass:)`` instead. The two are kept apart because this one scans the
    /// whole document (it is the only route to class 6's single stem, stated outside any class
    /// body) while the nested pass is bounded to one class and cannot be.
    private static func parseSubjects(_ text: String) -> [String: [String: String]] {
        var result: [String: [String: String]] = [:]
        let pattern = #"(\d)\s*\*\s*\*\s*\.\s*(\d{2,5})\s+([A-Z][^\n]{3,80})"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return result }
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            guard let digit = Range(match.range(at: 1), in: text).map({ String(text[$0]) }),
                  let suffix = Range(match.range(at: 2), in: text).map({ String(text[$0]) }),
                  let gloss = Range(match.range(at: 3), in: text).map({ String(text[$0]) })
            else { continue }
            let cleaned = trimGloss(despace(gloss))
            guard cleaned.count >= 3 else { continue }
            if result[digit]?[suffix] == nil { result[digit, default: [:]][suffix] = cleaned }
        }
        return result
    }

    /// The subdivisions a class body writes WITHOUT repeating the class — `.421 Academic.`
    /// beneath `8**.42 Education.` — added to `subjects` under `digit`.
    ///
    /// ## Why the class has to be carried forward
    /// ``parseSubjects`` demands a literal `8**.` on every entry, which is how the manual writes a
    /// stem and how it writes nothing else. The tree below each stem drops the class and the
    /// country and prints the suffix alone, so a pattern requiring the prefix sees 61 entries
    /// where the class has several hundred. Carrying the class digit forward from the last stem is
    /// the whole of the fix.
    ///
    /// ## The scan is LINE-ANCHORED, and that is what makes it safe
    /// The manual writes cross-references mid-entry — "For apprenticeship, see 8**.605", "…are
    /// carried in 8**.46" — and an earlier attempt at this split the text at every suffix
    /// occurrence, which turned each pointer into a fragment whose remainder was the *next* entry's
    /// prose: `8**.42` came back as "Division of Trade Agreements". Measured over the class-8 body,
    /// **not one** of its 755 subdivision lines is a cross-reference and **not one** cross-reference
    /// begins a line, so anchoring at the line start removes the entire failure mode rather than
    /// guarding against it. Only four lines in the body carry anything before a suffix-shaped
    /// token, and three of them are exactly that kind of prose (`For armament control, United
    /// States, see 711.00111 Armament control.`); the fourth is `]8**.77 Railway.`, an OCR bracket,
    /// which is why one leading mark is tolerated and a leading *word* is not.
    ///
    /// ## Class 8 only, and the reason is in the other two classes' grammar
    /// Classes 6 and 7 are country-arranged too, but neither writes a general bare suffix:
    /// - Class 7's bare children belong to the *whole numbers* that head them — `.01 Right of
    ///   residence` sits under `701 Diplomatic representation`, meaning `701.01`, not "suffix .01
    ///   of any country". Filed as a class-7 subject it would gloss `761.01` as the Soviet Union's
    ///   right of residence, which the manual does not say. Its genuinely general subdivisions all
    ///   carry the second-country marker (`.††11 War. Peace. Friendship.`) and so are compound
    ///   keys this table's one-suffix lookup cannot express.
    /// - Class 6's subdivisions are `††`-marked throughout, importing country against exporting.
    ///
    /// ``PairedHeadings/headings(in:ofClass:)`` reads those, and class 3's, since row L209, into a table of their own.
    ///
    /// So the nested idiom is class 8's, and running the pass anywhere else would invent readings.
    ///
    /// - Parameters:
    ///   - text: The whole manual.
    ///   - digit: The class whose body to walk.
    /// - Returns: `suffix` → gloss for every subdivision the body states in its own right.
    static func nestedSubjects(_ text: String, ofClass digit: String) -> [String: String] {
        guard let body = classBody(text, ofClass: digit) else { return [:] }
        // One optional leading mark for the OCR bracket; a `**` stem, a country-scoped stem, or a
        // bare child. The suffix is digits-then-alphanumerics so `.00B` and `.77A` survive while
        // `.††62` and `.58**` — compound keys naming a second country — do not.
        let lead = #"^[^\p{L}\p{N}\s.]?\s*"#
        guard let stem = try? NSRegularExpression(
                pattern: lead + #"(\d)\.?\*\*\.\s*(\d[0-9A-Za-z]*)\s+(\S.*)$"#),
              let scoped = try? NSRegularExpression(pattern: lead + #"\d{2,3}\.\s*\d"#),
              let child = try? NSRegularExpression(
                pattern: lead + #"\.\s*(\d[0-9A-Za-z]*)\s+(\S.*)$"#)
        else { return [:] }

        var result: [String: String] = [:]
        // `nil` while a country-scoped block is open. The body carries exactly one — `800.88
        // Foreign carrying trade.` with eight route termini under it (`.8810 North America.`) —
        // and those are subdivisions of country 00, The World, not of every country. Inherited by
        // the class they would gloss `862.8810` as Germany's North America, a reading the manual
        // does not make. The block ends at the next `8**.` stem.
        var current: String?
        let lines = body.split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        for (index, line) in lines.enumerated() where !line.isEmpty {
            let range = NSRange(line.startIndex..., in: line)
            func group(_ match: NSTextCheckingResult, _ index: Int) -> String {
                Range(match.range(at: index), in: line).map { String(line[$0]) } ?? ""
            }
            // A wrapped entry's tail, when there is one. The manual ends every finished entry with
            // a full stop, so an entry lacking one ran past its line — and a WRAPPED PHRASE
            // RESUMES IN LOWER CASE (`use therein.`, `philanthropic organizations.`) where a
            // sub-descriptor of the entry above starts a new capitalised sentence (`Processing
            // tax.`). Joining on that test recovers five truncated entries and refuses the one
            // case where the following line belongs to a second column instead
            // (`.796104 Inspection. ** Country of regulation,` / `Airworthiness certificates.
            // Wireless. not nationality of aircraft.`).
            let next = index + 1 < lines.count ? lines[index + 1] : ""
            let continuation = next.first?.isLowercase == true
                && child.firstMatch(in: next, range: NSRange(next.startIndex..., in: next)) == nil
                ? next : nil

            if let match = stem.firstMatch(in: line, range: range) {
                current = group(match, 1)
                file(suffix: group(match, 2), gloss: group(match, 3), continuation: continuation,
                     under: current, digit: digit, into: &result)
            } else if scoped.firstMatch(in: line, range: range) != nil {
                current = nil
            } else if let match = child.firstMatch(in: line, range: range) {
                file(suffix: group(match, 1), gloss: group(match, 2), continuation: continuation,
                     under: current, digit: digit, into: &result)
            }
        }
        return result
    }

    /// Files one subdivision, or drops it when the entry is not a definition this table can state.
    ///
    /// ## An entry the manual did not finish is not a label
    /// Every finished entry ends in a full stop. One that does not either wrapped — in which case
    /// `continuation` carries its tail — or ran into the facing column, and the two are not
    /// distinguishable from the fragment alone. So an entry still unterminated after the join is
    /// **dropped**, which is what stops these four from shipping:
    /// ```
    /// .541 Industrial property. ** Country in which protection
    /// .542 Patents is sought. For treaties, conventions,
    /// .543 Trade-marks. Trade names. arrangements, ect., add country number ††,
    /// .796104 Inspection. ** Country of regulation,
    /// ```
    /// Every one of those is a left-column entry with a right-column note welded to it, and
    /// "Patents is sought" is the kind of confident nonsense this table exists not to print. The
    /// same rule costs four entries the manual states perfectly well but forgot to punctuate
    /// (`.512 Taxation`, `.4511 Dress`, `.61345 Soya beans`, `.2222F Foreign Nationals`); their
    /// keys render bare, which is the designed outcome for anything uncertain.
    ///
    /// ## Where the bleed survives punctuation, it is cut
    /// `.544 Copyrights. using smaller number of country for **.` ends in a full stop and is still
    /// two columns. A sentence that resumes in LOWER CASE is the second column starting, and so is
    /// a `**`/`††` marker followed by a capital — while `country **` mid-phrase, which the manual
    /// writes constantly for the subject country, is followed by a lower-case word and is left
    /// alone.
    ///
    /// ## The gloss must begin with a letter
    /// The scan puts a space inside some numbers — `.42 31 Engineering` where the manual prints
    /// `.4231` — and without this rule the suffix `42` is filed with the gloss "31 Engineering",
    /// overwriting `Education` with a fragment. There is no way to tell which of the two numbers
    /// is the real suffix, so the line is dropped.
    private static func file(suffix: String, gloss: String, continuation: String?,
                             under classDigit: String?, digit: String,
                             into result: inout [String: String]) {
        guard classDigit == digit, result[suffix] == nil else { return }
        var text = gloss.trimmingCharacters(in: .whitespaces)
        if !isFinished(text), let continuation { text += " " + continuation }
        guard isFinished(text) else { return }
        let cleaned = trimGloss(despace(columnCut(text)))
        guard let first = cleaned.first, first.isLetter, first.isUppercase,
              cleaned.count >= 3, cleaned.count <= 90
        else { return }
        result[suffix] = cleaned
    }

    /// Whether an entry's text ends where the manual ends one — a full stop, possibly inside a
    /// closing bracket (`Socialism. … (I.W.W.)`, `Corn (maize.)`).
    private static func isFinished(_ text: String) -> Bool {
        var tail = text.trimmingCharacters(in: .whitespaces)
        while tail.hasSuffix(")") { tail.removeLast() }
        return tail.hasSuffix(".")
    }

    /// Cuts a gloss where the facing column's text was welded onto it.
    private static func columnCut(_ text: String) -> String {
        var gloss = text
        for pattern in [#"\s(?:\*\*|††)\s+\p{Lu}"#, #"\.\s+\p{Ll}"#] {
            if let range = gloss.range(of: pattern, options: .regularExpression) {
                gloss = String(gloss[..<range.lowerBound])
            }
        }
        return gloss
    }

    /// The text of one class's division, from its heading to the next class's or the country list.
    ///
    /// Bounded because the manual reuses the shape everywhere else: its own country list prints
    /// `51 France.` and its prose prints `Class 6. Commercial treaties…`, so the heading pattern is
    /// the bare form (`Class 8`, `Class 0.`) on a line of its own, and the body stops at whichever
    /// comes first of the next heading and the `Country Numbers` table that closes the volume.
    static func classBody(_ text: String, ofClass digit: String) -> Substring? {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        func heading(_ line: Substring) -> String? {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.range(of: #"^Class \d\.?$"#, options: .regularExpression) != nil,
                  let value = trimmed.dropFirst(6).first
            else { return nil }
            return String(value)
        }
        guard let start = lines.firstIndex(where: { heading($0) == digit }) else { return nil }
        let end = lines[lines.index(after: start)...].firstIndex {
            let trimmed = $0.trimmingCharacters(in: .whitespaces)
            return (heading($0).map { $0 != digit } ?? false) || trimmed == "Country Numbers"
        } ?? lines.endIndex
        return lines[lines.index(after: start)..<end].joined(separator: "\n")[...]
    }

    /// The country-number table, read by the document's own column geometry (#1256).
    ///
    /// ## The columns are READ, not inferred, and that is the whole change
    /// This table is one document with three code columns, one per era, and every label the
    /// artifact composes depends on knowing which column a code sits in. The text layer discards
    /// that, so the parse this replaces INFERRED it — three codes filled the columns in order, a
    /// partial row was left-aligned when its note said `Discontinued` and right-aligned when it
    /// said `Beginning` or `Established`. `CountryTableGeometry` reads the position instead. The
    /// defects that motivated it, each measured against the source, are documented there.
    ///
    /// The NAME guards below are kept verbatim from the text parse, because they are about OCR
    /// damage rather than about layout and geometry does not make them unnecessary.
    ///
    /// `CountryTableGeometry` takes the asterisk off a code that has one (L171, decision 1157), so a code is digits and at
    /// most one letter here.
    ///
    /// - Parameter path: The country-number PDF.
    /// - Returns: One row per printed entry, its codes placed by column.
    /// - Throws: ``GenerationError`` when the table cannot be opened or parses short.
    private static func parseCountries(at path: String)
        throws -> [(name: String, codes: [String?], note: String?)]
    {
        guard let document = PDFDocument(url: URL(fileURLWithPath: path)) else {
            throw GenerationError(description: "cannot open \(path)")
        }
        guard let codeRegex = try? NSRegularExpression(pattern: #"^\d{1,3}[a-z]?$"#) else {
            throw GenerationError(description: "country-table patterns failed to compile")
        }
        func isCode(_ token: String) -> Bool {
            let bare = token.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:"))
            return codeRegex.firstMatch(
                in: bare, range: NSRange(bare.startIndex..., in: bare)) != nil
        }

        var result: [(name: String, codes: [String?], note: String?)] = []
        var refused = 0
        for row in CountryTableGeometry.rows(in: document, isCode: isCode) {
            let name = row.name
            // A country name is a noun phrase. These reject note prose that the row builder let
            // through: `52` shipped as `Africa."` — the tail of *Formerly "German Southwest
            // Africa."* — and glossed 1,761 documents with it.
            // A hyphen left dangling before a space is a wrap the text layer broke across two
            // column entries — `Transcaucasia-` / `Vitanvalia` are not one country.
            guard !name.contains("\""), !name.contains("- "),
                  !name.hasSuffix("."), !name.hasSuffix(","),
                  name.split(separator: " ").count <= 6,
                  name.count >= 3,
                  name.range(of: #"^[A-Z]"#, options: .regularExpression) != nil,
                  !name.lowercased().hasPrefix("country"),
                  !name.lowercased().contains("number")
            else { refused += 1; continue }
            result.append((name: name, codes: row.codes,
                           note: row.note.isEmpty ? nil : row.note))
        }

        print("[DecimalClassLabels] country rows: \(result.count) placed by column geometry; "
            + "\(refused) refused by the name guards")
        guard result.count >= 400 else {
            throw GenerationError(description:
                "country table parsed \(result.count) rows, expected 400+. The shipped table has "
                + "roughly 700 entries across three eras; a short parse silently narrows every "
                + "label the artifact can compose.")
        }
        return result
    }

    /// One hand-verified row, with the evidence for it.
    struct Correction {
        /// The country as the table names it.
        let name: String
        /// What in the source establishes the pairing. Not decoration: D-2 requires every row to
        /// carry its source, and these rows did not come from the parser.
        let evidence: String
        /// Names the combined table has under the number that no file cited by it is about, so they aren't listed as other places of
        /// its files (row L214).
        var notOfItsFiles: Set<String> = []
    }

    /// The OTHER places a code files, for every code that files more than one.
    ///
    /// Two rules, and each was a shipped defect before it was a rule. The name the schedule vends
    /// is REMOVED here rather than at the tie-break, because a curated correction overrides the
    /// tie-break's winner afterwards — subtracting `displaced` instead would have `11f` listing
    /// *Panama Canal Zone* among the other things `11f` might mean. And a code with nothing left
    /// after the subtraction is ABSENT, not present-and-empty, so a consumer's `isEmpty` test and
    /// its `nil` test agree about whether there is anything to disclose.
    ///
    /// - Parameters:
    ///   - claimants: every name the table files under each code, the vended one included.
    ///   - vended: the name the schedule ships for each code, after curation.
    ///   - alreadySaid: names of a code that the vended one says already, which aren't other places
    ///     (``MainName/alreadySaid``).
    /// - Returns: the remaining names per code, sorted, omitting codes with none.
    static func alternates(claimants: [String: Set<String>],
                           vended: [String: String],
                           alreadySaid: [String: Set<String>] = [:]) -> [String: [String]] {
        claimants.reduce(into: [String: [String]]()) { out, entry in
            guard let name = vended[entry.key] else { return }
            let said = alreadySaid[entry.key] ?? []
            let others = entry.value.filter { $0 != name && !said.contains($0) }.sorted()
            if !others.isEmpty { out[entry.key] = others }
        }
    }

    /// A place whose main name the shortest-name rule doesn't choose, with its number under each schedule.
    struct MainName {
        /// The name to show.
        let name: String
        /// The place's number under each schedule that has one for it, by the schedule's id.
        let numbers: [String: String]
        /// The line of each schedule's own filing manual that gives the number this name, with its page.
        let evidence: String
        /// Names the combined table prints under the number that the shown one says already, so they aren't listed as other
        /// places: a part it names, another spelling of it, or the half of it before a page break.
        var alreadySaid: Set<String> = []
    }

    /// The places for which a filing manual gives another name than the shortest (row L187, the owner's answer 953).
    ///
    /// Each of the three manuals prints a list of its country numbers, in the order of the numbers, with a number's main name
    /// first and its parts, or the names it had before, after that or in brackets: `65c Libya (Libia). Tripoli, Barca, …`.
    /// Pages here are the manuals' own: 73 to 81 of the 1910–49 one, 1 to 6 of the 1950–59 one's list (PDF pages 68 to 73),
    /// and 63 to 68 of the 1960–63 one (PDF pages 54 to 59). The combined table this generator parses has the same names in
    /// one alphabet, and doesn't say which comes first. So the shortest was taken: *Barca* for Libya, and *Israel* for
    /// Palestine's files of 1910 to 1949, over 1,252 documents.
    ///
    /// **The name is the manual's, though it's an old one to a reader today** (*Trans-Jordan*, *Tanganyika Territory*): the
    /// file is the Department's, and its name is evidence.
    ///
    /// Every number a document or a footnote cites was compared with the manual of its own years. A number is here where the
    /// name shown was a part of what that manual says, or one it doesn't have, with the same place's numbers in the other
    /// periods. It isn't here where both names are the place's own (*Korea* for `95 Chosen (Korea)`), nor where the corpus
    /// cites none of its numbers. West Germany's, 62a, is in ``corrections``.
    ///
    /// **Seven places have two spellings in one row of the combined table** (`Roumania/ Rumania`), and a file's name had both. Each has
    /// the one that the volumes' own headings of 1910 to 1963 print (row L214, the owner's answer 1103). A search in Flows finds the
    /// file by the other as well (`DecimalClassLabelTable.inOtherSpellings(_:)`).
    static let mainNames: [MainName] = [
        MainName(name: "Argentina", numbers: ["1910-1949": "35", "1950-1959": "35", "1960-1963": "35"],
                 evidence: "`35 Argentine Republic.` (p. 74); `35 Argentina` (p. 1; p. 63). The volumes' headings have Argentina "
                    + "2,394 times and Argentine Republic twice.",
                 alreadySaid: ["Argentine Republic/ Argentina"]),
        MainName(name: "Rumania", numbers: ["1910-1949": "71", "1950-1959": "66", "1960-1963": "66"],
                 evidence: "`71 Rumania (Roumania).` (p. 80); `66 Rumania (Roumania)` (p. 5; p. 67). The volumes' headings have "
                    + "Rumania 612 times, Roumania 77 and Romania 52.",
                 alreadySaid: ["Roumania/ Rumania"]),
        MainName(name: "Tunisia", numbers: ["1910-1949": "51s", "1950-1959": "72", "1960-1963": "72"],
                 evidence: "`51s Tunis.` (p. 77); `72 Tunis` (p. 5); `72 Tunisia` (p. 67). The volumes' headings have Tunisia 57 times, "
                    + "and Tunis for the city.",
                 alreadySaid: ["Tunis/Tunisia"]),
        MainName(name: "Baltic Provinces", numbers: ["1910-1949": "60n"],
                 evidence: "`60n Baltic Providences.` (p. 78, so spelled). The volumes' headings have Baltic Provinces 15 times, all by "
                    + "1922.",
                 alreadySaid: ["Baltic Provinces/States"]),
        MainName(name: "Baltic States", numbers: ["1950-1959": "60a", "1960-1963": "60a"],
                 evidence: "`60a Baltic States` (p. 5; p. 66), as the volumes from the 1930s on print it.",
                 alreadySaid: ["Baltic Provinces/States"]),
        MainName(name: "Kwantung Leased Territory", numbers: ["1910-1949": "94c"],
                 evidence: "`94c Kwantung Leased Territory.` (p. 81).",
                 alreadySaid: ["Kwan-tung/ Kwantung Leased Territory"]),
        MainName(name: "Macao", numbers: ["1910-1949": "53e", "1950-1959": "53e", "1960-1963": "53e"],
                 evidence: "`53e Macao (Macau).` (p. 77); `53e Macao (Macau)` (p. 4; p. 66).",
                 alreadySaid: ["Macao/Macau"]),
        MainName(name: "Tuamotu", numbers: ["1910-1949": "51n", "1950-1959": "51p", "1960-1963": "51p"],
                 evidence: "`51n Lesser groups. Tuamotu (Tumotu) or Low Archipelago, …` (p. 76), and 51p in the later two (p. 3; p. 65). The "
                    + "one file cited is on the Tuamotu Islands (851N.014, frus1939v02).",
                 alreadySaid: ["Tuamotu/Tumoto"]),
        MainName(name: "Palestine", numbers: ["1910-1949": "67n"],
                 evidence: "`67n Palestine.` (p. 80). The combined table adds `Israel 67n 84a 84a Beginning in 1948.`"),
        MainName(name: "Netherlands Indies", numbers: ["1910-1949": "56d"],
                 evidence: "`56d Netherlands Indies. (Formerly Dutch East Indies, Netherlands East Indies, Netherlands "
                    + "India.)` (p. 78). The combined table adds `Indonesia 56d 56d Beginning 1948.`"),
        MainName(name: "Ireland", numbers: ["1910-1949": "41d", "1950-1959": "40a", "1960-1963": "40a"],
                 evidence: "`41d Ireland (Irish Free State, Eire.)` (p. 74); `40a Ireland (Eire) (Irish Free State)` (p. 1; p. "
                    + "63)."),
        MainName(name: "Balkan States", numbers: ["1910-1949": "70"],
                 evidence: "`70 Balkan States.` (p. 80)."),
        MainName(name: "Union of South Africa", numbers: ["1910-1949": "48a", "1950-1959": "45a", "1960-1963": "45a"],
                 evidence: "`48a Union of South Africa (British South Africa).` (p. 75); `45a Union of South Africa (Cape of "
                    + "Good Hope, Transvaal, Orange Free State, Natal)` (p. 2; p. 64).",
                 alreadySaid: ["South Africa, Union of"]),
        MainName(name: "Netherlands (Dutch) West Indies", numbers: ["1910-1949": "56b"],
                 evidence: "`56b Netherlands (Dutch) West Indies. Curacao, Bonaire, Aruba, St. Martin, St. Eustatius, Saba.` "
                    + "(p. 78).",
                 alreadySaid: ["Dutch West Indies", "Netherlands West Indies"]),
        MainName(name: "Netherlands West Indies", numbers: ["1950-1959": "56b"],
                 evidence: "`56b Netherlands West Indies (formerly Curacao)` (p. 4)."),
        MainName(name: "Netherlands Antilles", numbers: ["1960-1963": "56b"],
                 evidence: "`56b Netherlands Antilles (formerly Netherlands West Indies)` (p. 66)."),
        MainName(name: "French Guiana", numbers: ["1910-1949": "51d", "1950-1959": "51d", "1960-1963": "51d"],
                 evidence: "`51d French Guiana (Cayenne).`, then `Inini`, in all three (p. 76; p. 3; p. 65)."),
        MainName(name: "St. Pierre and Miquelon", numbers: ["1910-1949": "51a", "1950-1959": "51a", "1960-1963": "51a"],
                 evidence: "`51a St. Pierre and Miquelon`, in all three (p. 76; p. 3; p. 65). The combined table has a row for "
                    + "each.",
                 alreadySaid: ["St. Pierre", "Miquelon"]),
        MainName(name: "French West Africa and the Sahara", numbers: ["1910-1949": "51t", "1950-1959": "51t", "1960-1963": "51t"],
                 evidence: "`51t French West Africa and the Sahara`, with Senegal, French Guinea, Ivory Coast, Dahomey and the "
                    + "rest as its parts, in all three (p. 77; p. 4; p. 65).",
                 alreadySaid: ["French West Africa and Sahara"]),
        MainName(name: "Italian East Africa", numbers: ["1910-1949": "65d"],
                 evidence: "`65d Italian East Africa. Amhara, Eritrea, Galla and Sidamo, Harrar, Somaliland.` (p. 80). The "
                    + "combined table's row for it, `Italian East Africa/ Italian Colonies in East Africa 65d 77`, runs over "
                    + "four lines and isn't parsed."),
        MainName(name: "Italian Colonies in East Africa", numbers: ["1950-1959": "77"],
                 evidence: "`77 Italian Colonies in East Africa (Amhara, Eritrea, Galla and Sidamo, Harrar, Somaliland)` (p. "
                    + "5)."),
        MainName(name: "German East Africa", numbers: ["1910-1949": "62s"],
                 evidence: "`62s German East Africa. Tanganyika Territory. Ruanda-Urundi.` (p. 79)."),
        MainName(name: "Tanganyika Territory", numbers: ["1950-1959": "78", "1960-1963": "78"],
                 evidence: "`78 Tanganyika Territory (Ruanda-Urundi) formerly German East Africa` (p. 5; p. 67).",
                 alreadySaid: ["Tanganyika"]),
        MainName(name: "French Equatorial Africa", numbers: ["1910-1949": "51u", "1950-1959": "51u", "1960-1963": "51u"],
                 evidence: "`51u French Equatorial Africa (French Congo).`, with Gabon, Middle Congo, Ubangi-Shari and Chad as "
                    + "its parts, in all three (p. 77; p. 4; p. 65). The combined table breaks the page after *French "
                    + "Equatorial*.",
                 alreadySaid: ["French Equatorial"]),
        MainName(name: "Libya", numbers: ["1910-1949": "65c"],
                 evidence: "`65c Libya (Libia). Tripoli, Barca, Msurata, Bengasi, Derna.` (p. 80).",
                 alreadySaid: ["Libia"]),
        // The manuals' own words were the name until row L215. A longer name had them inside it, "Bases in Tripoli (Libya or Libia)", so the
        // owner gave the country its name from before 1950 (answer 1119, which amends 953). `DecimalClassLabelTable.inOtherSpellings(_:)`
        // has the other two for a search.
        MainName(name: "Libya", numbers: ["1950-1959": "73", "1960-1963": "73"],
                 evidence: "`73 Tripoli (Libya or Libia) Barca, Misurata, …` (p. 5; p. 67).",
                 alreadySaid: ["Tripoli", "Libia"]),
        MainName(name: "New Caledonia and dependencies", numbers: ["1910-1949": "51l", "1950-1959": "51m", "1960-1963": "51m"],
                 evidence: "`51L New Calendonia and dependencies.` (p. 76, so spelled); `51m New Caledonia and dependencies.` "
                    + "(p. 3; p. 65)."),
        MainName(name: "French Somali Coast and dependencies",
                 numbers: ["1910-1949": "51v", "1950-1959": "51v", "1960-1963": "51v"],
                 evidence: "`51v French Somali Coast and dependencies (Somali Coast.)`, then `Djibouti, Issa (Somalis), …`, in "
                    + "all three (p. 77; p. 4; p. 65).",
                 alreadySaid: ["French Somali Coast", "Somali Coast"]),
        MainName(name: "Togoland", numbers: ["1910-1949": "62p"],
                 evidence: "`62p Togoland (Togo), with Little Popo and Porto Seguro.` (p. 79).",
                 alreadySaid: ["Togo/Togoland (British)"]),
        MainName(name: "Trans-Jordan", numbers: ["1910-1949": "90i"],
                 evidence: "`90i Trans-Jordan.` (p. 81)."),
        MainName(name: "Portuguese Guinea", numbers: ["1910-1949": "53i", "1950-1959": "53h", "1960-1963": "53h"],
                 evidence: "`53i Portuguese Guinea (Guinea Coast). Bijagoz Islands and Bolama Island.` (p. 77); `53h "
                    + "Portuguese Guinea (Guinea Coast)` (p. 4; p. 66).",
                 alreadySaid: ["Guinea Coast (Portuguese)"]),
        MainName(name: "Danish West Indies", numbers: ["1910-1949": "59d"],
                 evidence: "`59d Danish West Indies. St. Croix, St. Thomas, St. John. Discontinued, March 31, 1917.` (p. 78)."),
        MainName(name: "Trinidad and Tobago", numbers: ["1910-1949": "44g", "1950-1959": "41m"],
                 evidence: "`44g Trinidad and Tobago.` (p. 74); `41m Trinidad and Tobago` (p. 2). The combined table has a row "
                    + "for each.",
                 alreadySaid: ["Trinidad Island", "Tobago Island"]),
        MainName(name: "Straits Settlements", numbers: ["1910-1949": "46d"],
                 evidence: "`46d Straits Settlements. Singapore, Christmas Island (Indian Ocean).` (p. 75)."),
        MainName(name: "Arabia (Arab League)", numbers: ["1950-1959": "86", "1960-1963": "86"],
                 evidence: "`86 Arabia (Arab League)` (p. 5); `86 Arabia (Arab League) (United Arab states, includes 86b and "
                    + "86h)` (p. 67). Its brackets stay: the files are the Arab states', 379 of the 1950s' 469 documents in "
                    + "684A.86, on Israel and them.",
                 alreadySaid: ["Arabia", "Arab League/Arab States"]),
        MainName(name: "Saudi Arabia", numbers: ["1950-1959": "86a", "1960-1963": "86a"],
                 evidence: "`86a Saudi Arabia (Kingdom of Hejas & Nejd)` (p. 5; p. 67), as 90f is in the schedule before."),
        MainName(name: "Thailand", numbers: ["1950-1959": "92", "1960-1963": "92"],
                 evidence: "`92 Thailand (Siam)` (p. 6; p. 68). The 1910–49 manual has `92 Siam.`, and that schedule keeps "
                    + "it."),
        MainName(name: "Ryukyu Islands", numbers: ["1950-1959": "94c", "1960-1963": "94c"],
                 evidence: "`94c Ryukyu Islands (Okinawa), Nampo Islands (Bonin, Volcano and Marcus)` (p. 68). The number is "
                    + "later than the 1950–59 manual, and the combined table misprints it `Ryuku Islands`.",
                 alreadySaid: ["Ryuku Islands"]),
        MainName(name: "Czechoslovakia", numbers: ["1950-1959": "49", "1960-1963": "49"],
                 evidence: "`49 Czechoslovakia` (p. 3; p. 65), as 60f is in the schedule before."),
        MainName(name: "French Zone of Morocco", numbers: ["1950-1959": "71a"],
                 evidence: "`71 Morocco`, then `71a French Zone` (p. 5); `Morocco, French Zone 71a` in its list by name. The combined "
                    + "table has the two words the other way round, which no phrase can take: *Bases in Morocco. French Zone*.",
                 alreadySaid: ["Morocco. French Zone", "French Zone (Morocco)"]),
        MainName(name: "Netherlands Miscellaneous Islands", numbers: ["1950-1959": "56c", "1960-1963": "56c"],
                 evidence: "`56c Miscellaneous Islands (Riau-Lingga Archipelago, Bangka-Banca; … Bali and Lombok, Netherlands "
                    + "New Guinea or Western New Guinea)` (p. 4; p. 66). The combined table's name for it says whose islands "
                    + "they are."),
        MainName(name: "Puerto Rico", numbers: ["1910-1949": "11c", "1950-1959": "11c", "1960-1963": "11c"],
                 evidence: "`11c Puerto Rico (Porto Rico).` (p. 73); `11c Puerto Rico` (p. 1; p. 63).",
                 alreadySaid: ["Porto Rico"]),
        MainName(name: "Malaya", numbers: ["1950-1959": "97", "1960-1963": "97"],
                 evidence: "`97 Malaya (Federation of Malaya comprised of the states Pahang, … Kedah, …)` (p. 6; p. 68).",
                 alreadySaid: ["Federation of Malaya"]),
        MainName(name: "Pacific Islands (Mandated)", numbers: ["1950-1959": "99", "1960-1963": "99"],
                 evidence: "`99 Pacific Islands (Mandated) New Guinea, … Samoa (Samoan Islands, Western Samoa), …` (p. 6; p. "
                    + "68).",
                 alreadySaid: ["Pacific Islands (mandated)"]),
        MainName(name: "Portuguese India", numbers: ["1910-1949": "53d", "1950-1959": "53d", "1960-1963": "53d"],
                 evidence: "`53d Portuguese India`, with Goa, Damao and Diu, in all three (p. 77; p. 4; p. 66)."),
        MainName(name: "Somaliland (protectorate)", numbers: ["1910-1949": "48x", "1950-1959": "45u", "1960-1963": "45u"],
                 evidence: "`48x Somaliland (protectorate).` (p. 76); `45u Somaliland (protectorate)` (p. 2; p. 64). The "
                    + "combined table breaks a line inside a word, *(Brit ish)*.",
                 alreadySaid: ["Somaliland (protectorate)(Brit ish)"]),
        MainName(name: "Aden (colony and protectorate)", numbers: ["1910-1949": "46a", "1950-1959": "46c", "1960-1963": "46c"],
                 evidence: "`46a Aden, Colony and Protectorate. Hadramaut, Kamaran, Perim, …` (p. 75); `46c Aden. Colony and "
                    + "Protectorate` (p. 2; p. 64). The words are the manuals', in the combined table's form."),
        MainName(name: "Republic of Indonesia", numbers: ["1960-1963": "98"],
                 evidence: "`98 Republic of Indonesia (Java, Sumatra, Borneo, Celebes)` (p. 68).",
                 alreadySaid: ["Indonesia"]),
        MainName(name: "Mali, Republic of or Federation of", numbers: ["1960-1963": "70e"],
                 evidence: "The number is later than the 1960–63 manual. The combined table has `Mali, Republic of or "
                    + "Federation of 70e Established June 1960.` and Dakar under it."),
    ]

    /// One schedule's curated names: ``corrections``, with the ``mainNames`` that have a number in it.
    ///
    /// - Parameter schedule: The schedule's id.
    /// - Returns: The corrections, by lower-cased number.
    static func corrections(for schedule: String) -> [String: Correction] {
        mainNames.reduce(into: corrections[schedule] ?? [:]) { out, place in
            guard let number = place.numbers[schedule] else { return }
            precondition(out[number] == nil, "\(schedule) \(number) is curated twice")
            out[number] = Correction(name: place.name, evidence: place.evidence)
        }
    }

    /// The names of one schedule's numbers that the shown name says already (``MainName/alreadySaid``).
    ///
    /// - Parameter schedule: The schedule's id.
    /// - Returns: The names, by lower-cased number, with those that are ``Correction/notOfItsFiles``.
    static func namesAlreadySaid(for schedule: String) -> [String: Set<String>] {
        mainNames.reduce(into: (corrections[schedule] ?? [:]).mapValues(\.notOfItsFiles).filter { !$0.value.isEmpty }) { out, place in
            guard let number = place.numbers[schedule], !place.alreadySaid.isEmpty else { return }
            out[number] = place.alreadySaid
        }
    }

    /// Codes the scan mangles beyond recovery, supplied by curation (#828 is curation-led).
    ///
    /// ## Why a hand list exists at all
    /// A few of the country table's pages have a text layer that interleaves columns: `Germany`'s
    /// name is stranded twenty lines above its `62 62 62`, with a reprinted page header between
    /// them. Three parsing strategies were measured against those pages — reading order, x
    /// geometry, and ordered pairing of orphan names to orphan codes — and none recovers them
    /// (the geometry disagrees with the text layer's ordering; ordered pairing fails because a
    /// wrapped name contributes several lines, so names outnumber code lines on every affected
    /// page).
    ///
    /// ## The rule for adding a row
    /// **Every entry but one is established by the source document, never by outside knowledge**, and
    /// carries the quotation that establishes it. The one is `51k` of 1950–59 (row L209), whose entry says why, and which the
    /// owner's page for that row told them of. A code whose pairing the document does not
    /// settle is left out — the table stays silent rather than becoming confidently wrong, which
    /// is the same standard the parser is held to.
    ///
    /// This list is deliberately short. It is not a place to make the coverage number look
    /// better; 124 further codes remain unresolved and are reported as such.
    static let corrections: [String: [String: Correction]] = [
        "1910-1949": [
            "62": Correction(
                name: "Germany",
                evidence: "The orphaned line `62 62 62` carries no name because the page's text "
                    + "layer interleaves. The parent is fixed by the table's own entries under the "
                    + "convention the NARA hints sheet states — a colony or successor takes the "
                    + "parent's number plus a letter: `West Germany 62a 62a`, `Federal Republic of "
                    + "Germany 62a 62a`, `East Germany 62b 62b`, `Administration Germany. Russian "
                    + "Zone 62b 62b`."),
            "52": Correction(
                name: "Spain",
                evidence: "Stranded on the same interleaved page as Germany — the line reads "
                    + "`Spain Spanish Guinea Spanish` with the column headers following it. The "
                    + "parent is fixed by the table's own dependants under the parent-plus-letter "
                    + "convention the NARA hints sheet states: `Adrar 52c`, `Annobon 52e`, "
                    + "`Alhucemas 52f`, `Zaffarin Islands 52f` are all Spanish possessions. Until "
                    + "this entry, 52 was taken by `Africa.\"` — the tail of the note *Formerly "
                    + "\"German Southwest Africa.\"* — which glossed 1,761 documents."),
            "15": Correction(name: "Honduras",
                             evidence: "`Honduras 15 15 15`, a complete three-column row."),
            "83": Correction(
                name: "Egypt",
                evidence: "`Egypt 83 74* 74*  *See 86b. Use after October 1961.` — 83 is the "
                    + "1910–49 column; the starred 74 belongs to the later schedules."),
            "96": Correction(
                name: "Philippines",
                evidence: "`Philippines 96 96 96 Beginning July 1946`, beside the superseded "
                    + "`Philippines 11b Discontinued July 1946. See 96.`"),
            "60f": Correction(
                name: "Czechoslovakia",
                evidence: "Three names carry 60f in the table and two of them are the state: "
                    + "`Czechoslovakia 60f 49 49`, `Czecho-Slovak Republic 60f`, and `Ruthenia 60f "
                    + "49 49`. The shortest-name tie-break took Ruthenia — a region filed under the "
                    + "state's own number, which is what the table's parent-plus-letter convention "
                    + "produces when 60 is a REGION (`Eastern Continental Europe`) and its letters "
                    + "are the states within it. FRUS files 82 documents on `611.60F31`, US–"
                    + "Czechoslovak commerce."),
            "10": Correction(
                name: "America. Pan-America",
                evidence: "The name wraps as `America. Pan-` / `America` with `10` on the "
                    + "following line."),
            "11e": Correction(
                name: "American Samoa",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 11e carries Tutuilla, "
                    + "American Samoa, Manua Islands and Swains Island; Tutuila is American Samoa's main "
                    + "island."),
            "11f": Correction(
                name: "Panama Canal Zone",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 11f carries Naos Island, "
                    + "Culebra Island, Flamenco Island, Perico Island and the Panama Canal Zone; the four "
                    + "islands are all in the Zone."),
            "11g": Correction(
                name: "Virgin Islands (U.S.)",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 11g carries St. John Island, "
                    + "St. Croix Island, St. Thomas Island and Virgin Islands (U.S.); the three islands are "
                    + "the Virgin Islands."),
            "46i": Correction(
                name: "British Borneo",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 46i carries Brunei, British "
                    + "Borneo, North Borneo and Sarawak; the other three are the territories British Borneo "
                    + "comprised."),
            "51g": Correction(
                name: "Indo China",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 51g carries Annam, Cambodia, "
                    + "Cochin China, Indo China, Laos, Tongking and Vietnam; Annam is one region of French "
                    + "Indo-China and the rest are its neighbours within it."),
            "90f": Correction(
                name: "Saudi Arabia",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 90f carries Nejd, Hedjaz, "
                    + "Hejaz and Nejd, Kuwait, Muscat, Saudi Arabia and the Trucial Coast; Nejd is the "
                    + "central region of Saudi Arabia."),
        ],
        "1950-1959": [
            "62a": Correction(
                name: "Federal Republic of Germany",
                evidence: "This schedule's own filing manual prints `62a Federal Republic of Germany (West Germany)` "
                    + "(p. 5) in its list of country numbers, the main name first. The combined table "
                    + "has a row for each name, and `Saar Basin 62u 62a 62a Discontinued November 1935. See 62. "
                    + "Established January 1957.`: the shortest-name tie-break took the Saar, which has the number from "
                    + "January 1957 alone. FRUS files 492 documents of the two later eras on the code, 762A.00 most of "
                    + "them (row L187)."),
            "11e": Correction(
                name: "American Samoa",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Same claimant set as the "
                    + "1910-1949 column: Tutuilla against American Samoa, Manua Islands and Swains Island."),
            "11f": Correction(
                name: "Panama Canal Zone",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Same claimant set as the "
                    + "1910-1949 column: Naos Island against the Panama Canal Zone it sits in."),
            "11g": Correction(
                name: "Virgin Islands (U.S.)",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Same claimant set as the "
                    + "1910-1949 column: St. John Island against the Virgin Islands (U.S.)."),
            "51g": Correction(
                name: "Indo China",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Annam against Indo China, of "
                    + "which it is a region."),
            "51k": Correction(
                name: "Vietnam",
                evidence: "FOR THE DOCUMENTS, AGAINST THE TABLE. The combined table prints `Vietnam 51g 51g 51k`, and 51k for Australasia "
                    + "and Oceania (French), `Discontinued 1960. See 51y.`, as this schedule's own manual does. So by the manuals a file "
                    + "under 51k is Vietnam's from 1960 alone. FRUS cites 312 documents under a number with 51k, each in a chapter on "
                    + "Vietnam or Cambodia, and all but one of 1960 or later (frus1955-57v01 d150, of April 29, 1955). Ten of those files, "
                    + "277 documents, are in volumes that begin before 1960, so this table is asked about them too, and 751K.00, 172 of "
                    + "them, had no name (counted 2026-12-31; row L209).",
                notOfItsFiles: ["Australasia and Oceania"]),
            "91": Correction(
                name: "India",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 91 carries Mahe, India, "
                    + "Karikal, Pondicherry and Yanaon; Mahe and the others are the French enclaves in "
                    + "India, and India is the code's own term. FRUS files 1,721 documents on this code in "
                    + "each of the later eras."),
        ],
        "1960-1963": [
            "62a": Correction(
                name: "Federal Republic of Germany",
                evidence: "This schedule's own filing manual prints `62a Federal Republic of Germany (West Germany) (Saar)` "
                    + "(p. 67) in its list of country numbers, the main name first. The combined table "
                    + "has a row for each name, and `Saar Basin 62u 62a 62a Discontinued November 1935. See 62. "
                    + "Established January 1957.`: the shortest-name tie-break took the Saar, which has the number from "
                    + "January 1957 alone. FRUS files 492 documents of the two later eras on the code, 762A.00 most of "
                    + "them (row L187)."),
            "11e": Correction(
                name: "American Samoa",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Same claimant set as the "
                    + "1910-1949 column: Tutuilla against American Samoa, Manua Islands and Swains Island."),
            "11f": Correction(
                name: "Panama Canal Zone",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Same claimant set as the "
                    + "1910-1949 column: Naos Island against the Panama Canal Zone it sits in."),
            "11g": Correction(
                name: "Virgin Islands (U.S.)",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Same claimant set as the "
                    + "1910-1949 column: St. John Island against the Virgin Islands (U.S.)."),
            "51g": Correction(
                name: "Indo China",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. Annam against Indo China, of "
                    + "which it is a region."),
            "91": Correction(
                name: "India",
                evidence: "A PART STANDING FOR THE WHOLE. The table files several places under one number and "
                    + "the tie-break takes the shortest name, which here is a constituent of one of its own "
                    + "co-claimants rather than the term the code stands for. 91 carries Mahe, India, "
                    + "Karikal, Pondicherry and Yanaon; Mahe and the others are the French enclaves in "
                    + "India, and India is the code's own term. FRUS files 1,721 documents on this code in "
                    + "each of the later eras."),
            "51j": Correction(
                name: "Laos",
                evidence: "The born-digital country table prints this row's name twice, so the "
                    + "parse reads `Laos Laos`. Not repaired by a rule: a name whose words repeat "
                    + "is not by itself an error — Pago Pago and Walla Walla are real places — so "
                    + "collapsing repeats mechanically would license a rewrite the source does not "
                    + "support. The 1950–59 column of the same table reads `Laos` once."),
        ],
    ]

    /// The column headers reprinted on every page of the country table.
    ///
    /// Not content: a row that straddles a page break has these lines dropped into the middle of
    /// it, and treating them as name fragments or note text severed the name from its codes.
    private static let pageFurniture: Set<String> = [
        "Country", "Number", "Notes", "1910-1949", "1950-1959", "1960-1963",
    ]

    /// The last year each schedule column covers, in column order.
    static let columnSpans: [(start: Int, end: Int)] = [(1910, 1949), (1950, 1959), (1960, 1963)]

    /// The year a `Discontinued …` note names, or `nil` when it names none.
    ///
    /// Only `Discontinued` is read. `Established`/`Beginning` are handled by the right-alignment
    /// rule above and mean the opposite thing — a code that starts mid-period cannot be in the
    /// earliest column, where one that ENDS mid-period must be.
    static func discontinuedYear(in note: String) -> Int? {
        guard note.contains("Discontinued") else { return nil }
        guard let match = note.range(of: #"Discontinued[^.]*?(19\d\d)"#,
                                     options: .regularExpression) else { return nil }
        return Int(note[match].suffix(4))
    }

    /// Whether a line is nothing but reprinted column headers, however they were glued together.
    ///
    /// **`Country Country` is the whole of a bug worth more than the one-line fix suggests**
    /// (#1201). The header block is emitted once per page, and on nineteen of them the text layer
    /// runs two header cells into a single line. `pageFurniture` held only the single words, so
    /// that line fell through to the name builder, was kept as a name fragment, and the NEXT row's
    /// name became `Country Country <Name>` — which `close()` then rejected by its own
    /// `hasPrefix("country")` guard.
    ///
    /// Measured against the shipped table, that silently dropped **Switzerland (54), Newfoundland
    /// (43), Estonia, Jordan, Palestine, Principe, Les Saintes, Abaco Island and Marianne
    /// Islands** — and `Honduras (15)`, which had been hand-curated as unrecoverable when it is a
    /// complete three-column row the parser was throwing away.
    ///
    /// Tested by composition rather than by listing the glued forms: any line made only of header
    /// words is furniture, so a future scan that runs three of them together is already handled.
    static func isPageFurniture(_ line: String) -> Bool {
        let tokens = line.split(separator: " ")
        guard !tokens.isEmpty else { return false }
        return tokens.allSatisfy { pageFurniture.contains(String($0)) }
    }

    /// Collapses the letter-spacing NARA's 1950s scans carry (`"Clas s 0"` → `"Class 0"`).
    private static func despace(_ text: String) -> String {
        let collapsed = text.replacingOccurrences(of: #"(?<=\b\w) (?=\w\b)"#, with: "",
                                                  options: .regularExpression)
        return collapsed.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    /// Trims a gloss at the first sentence-ending or cross-reference, so a label stays a label.
    private static func trimGloss(_ text: String) -> String {
        var gloss = text
        for marker in [". For ", ". See ", ". Divided as ", ". Use "] {
            if let range = gloss.range(of: marker) { gloss = String(gloss[..<range.lowerBound]) }
        }
        return gloss.trimmingCharacters(in: CharacterSet(charactersIn: " .,;:"))
    }

    /// Class glosses the scan mangles beyond mechanical recovery, supplied by curation (#1210).
    ///
    /// The same posture as ``corrections`` for countries, and for the same reason: these rows did
    /// not come from the parser, so each carries the evidence that establishes it. Both entries are
    /// single-word OCR damage in the 1960–63 handbook's `CLASSES OF RECORDS` block — the parse is
    /// otherwise complete and correct, and neither could be repaired by a rule without licensing a
    /// rule that rewrites words, which is how a label table starts inventing readings.
    ///
    /// Deliberately NOT applied to 1910–49: that manual's glosses parse clean, and an empty table
    /// for it is the honest statement that nothing there needed a hand.
    static let classCorrections: [String: [String: Correction]] = [
        "1960-1963": [
            "1": Correction(
                name: "Administration of the United States Government",
                evidence: "The scan renders the final word `Governinenl`; the 1950–59 manual's "
                    + "same block reads `Administration of the United States Government,` and the "
                    + "1910–49 schedule's class 1 is `Administrations, United States Government`."),
            "5": Correction(
                name: "International Informational and Educational Relations. Cultural Affairs. "
                    + "Psychological Warfare",
                evidence: "The scan splits the first word as `Inte rnational`; the 1950–59 manual's "
                    + "same block reads `International Informational and Educational Relations,`."),
        ],
    ]

    /// Headings for one country in the 1910–49 manual that a reader of the app can't take as they stand, with what they say (row L215).
    ///
    /// The manual is the National Archives' own typing of the Department's, and has slips in it: a word mistyped (*towns* for
    /// *towers*), *ect*, a heading that breaks off where its subheadings begin (`.111 Residence, trade, travel, …`), and the marks for
    /// the two countries where the app has put their names. `printed` is what the text gives, and the
    /// run stops where it gives something else. The numbers are on the manual's pages 43 to 68.
    static let subjectSlips: [(digit: String, figures: String, printed: String, reads: String)] = [
        ("6", "00", "Import trade of country", "Import trade"),
        ("8", "0492", "Requirements of country ** regarding authentication of documents for use therein",
         "Requirements regarding authentication of documents for use therein"),
        ("8", "11", "Regulations governing –", "Regulations governing residence, trade, and travel"),
        ("8", "1243", "Hygiene of schools, ect", "Hygiene of schools"),
        ("8", "208", "Tender of services to country ** by person, corporations, ect", "Tender of services"),
        ("8", "2423", "Trench mortars. Bombs. Grenades. Flame throwers, ect", "Trench mortars. Bombs. Grenades. Flame throwers"),
        ("8", "345", "Naval and coaling stations of country ** in country ††", "Naval and coaling stations"),
        ("8", "44", "Special mention of citizens or subjects of country ** not", "Special mention of citizens or subjects"),
        ("8", "46", "Entertainment in country **", "Entertainment"),
        ("8", "5037", "Commercial agencies for determining and ascertaining financial standing, ect",
         "Commercial agencies for determining and ascertaining financial standing"),
        ("8", "7962", "Stations. Landing fields. Mooring towns. Seadromes. Fueling. Fuel stations",
         "Stations. Landing fields. Mooring towers. Seadromes. Fueling. Fuel stations"),
    ]

    /// The `CLASSES OF RECORDS` block read off the PAGE, for a scan whose text layer flattens it.
    ///
    /// ## Why geometry is needed at all
    /// The 1950–59 manual sets this block in two columns, and `PDFPage.string` flattens them into a
    /// single run: the nine labels arrive together as `Class 1 Class 2 … Class 9` followed by nine
    /// unlabelled glosses. No pattern over that string can pair a class with its own gloss — matched
    /// anyway, `Class 3` binds to `Pacific Salmon Fisheries Commission 611.4261` out of the index.
    ///
    /// ## Why `characterBounds(at:)` alone does NOT work, which this file warned about
    /// The index that `string` uses and the index that `characterBounds` uses **disagree** on this
    /// page. Pairing the i-th character with the i-th box reconstructs lines like `s 1 Clas` — the
    /// letters of "Class 1" redistributed across columns. Verified before this was written.
    ///
    /// What *is* reliable is `selection(for:)`: ask the page for the text inside a RECTANGLE and it
    /// answers correctly. So this reads bands rather than characters — the label strip down the left
    /// to find each `Class N` and its y, then the full-width band from that y to the next label's,
    /// which captures a wrapped gloss without needing to guess where one ends.
    ///
    /// The strip is a FRACTION of the page's own width, never a fixed coordinate, so a differently
    /// sized scan is read on its own terms.
    ///
    /// - Parameter path: the manual.
    /// - Returns: digit → gloss, or `nil` when the page holding the block cannot be found.
    static func classesByGeometry(of path: String) -> [String: String]? {
        guard let document = PDFDocument(url: URL(fileURLWithPath: path)) else { return nil }
        // The block's own page, found on the letter-spacing-tolerant heading.
        guard let headingRegex = try? NSRegularExpression(
                pattern: #"C\s*L\s*A\s*S\s*S\s*E\s*S\s+O\s*F\s+R\s*E\s*C\s*O\s*R\s*D\s*S"#)
        else { return nil }
        var page: PDFPage?
        for index in 0..<document.pageCount {
            guard let candidate = document.page(at: index) else { continue }
            let text = candidate.string ?? ""
            if headingRegex.firstMatch(in: text,
                                       range: NSRange(text.startIndex..., in: text)) != nil {
                page = candidate
                break
            }
        }
        guard let page else { return nil }

        let bounds = page.bounds(for: .mediaBox)
        let labelStripWidth = bounds.width * 0.35
        func read(_ rect: CGRect) -> String {
            (page.selection(for: rect)?.string ?? "")
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespaces)
        }
        guard let labelRegex = try? NSRegularExpression(pattern: #"Class\s+(\d)"#) else { return nil }

        // Walk the page in 1-point bands, recording where each class label first appears.
        var rows: [(digit: String, y: CGFloat)] = []
        var y = bounds.maxY
        while y > bounds.minY {
            let strip = read(CGRect(x: bounds.minX, y: y - 2, width: labelStripWidth, height: 11))
            let ns = strip as NSString
            if let match = labelRegex.firstMatch(in: strip,
                                                 range: NSRange(location: 0, length: ns.length)) {
                let digit = ns.substring(with: match.range(at: 1))
                if !rows.contains(where: { $0.digit == digit }) { rows.append((digit, y)) }
            }
            y -= 1
        }
        guard rows.count >= 2 else { return nil }
        rows.sort { $0.y > $1.y }

        var result: [String: String] = [:]
        for (index, row) in rows.enumerated() {
            // Down to just above the next label, so a wrapped gloss is included whole.
            let bottom = index + 1 < rows.count ? rows[index + 1].y + 9 : max(row.y - 60, bounds.minY)
            guard row.y + 11 > bottom else { continue }
            let band = read(CGRect(x: bounds.minX, y: bottom,
                                   width: bounds.width, height: row.y + 11 - bottom))
            // Drop the label itself; the column boundary can split a word, so this cuts after the
            // matched `Class N` rather than at a fixed offset.
            var gloss = band
            let ns = band as NSString
            if let match = labelRegex.firstMatch(in: band,
                                                 range: NSRange(location: 0, length: ns.length)) {
                gloss = ns.substring(from: match.range.location + match.range.length)
            }
            let cleaned = trimGloss(tightenPunctuation(despace(gloss)))
            if cleaned.count >= 5 { result[row.digit] = cleaned }
        }
        return result.isEmpty ? nil : result
    }

    /// Removes the space a letter-spaced scan leaves before punctuation.
    ///
    /// `despace` rejoins letters split inside a word, but the 1960–63 scan also spaces the mark
    /// itself: `Commerce . Trade`, `Economic , Industrial`, `Affairs .`. The shipped 1910–49 glosses
    /// carry no such spacing, so leaving it would make the two schedules read as different kinds of
    /// data rather than the same field from two manuals.
    ///
    /// Punctuation only — it never joins words, so it cannot invent a reading.
    static func tightenPunctuation(_ text: String) -> String {
        var out = text
        for mark in [".", ",", ";", ":"] {
            out = out.replacingOccurrences(of: " \(mark)", with: mark)
        }
        return out.replacingOccurrences(of: "  ", with: " ")
    }

    /// Today, as `yyyy-MM-dd`.
    private static func today() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return formatter.string(from: Date())
    }
}
