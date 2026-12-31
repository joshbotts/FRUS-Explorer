// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - FileYears

/// The years of what cites a file, with how much each span of them does: the volumes' whose documents are from it, or its documents' own.
///
/// A file's number means what the manual of its own day says, and one file can be cited in volumes from before and after the Department
/// changed its numbers. So the name asks not only from which year to which, but how many documents are from each (row L215).
struct FileYears: Equatable, Sendable {

    /// How many documents, or citations, each span of years gives.
    private(set) var counts: [ClosedRange<Int>: Int] = [:]

    /// No years yet.
    init() {}

    /// One span, with one document in it.
    init(_ years: ClosedRange<Int>) { counts = [years: 1] }

    /// Adds `count` documents from volumes that cover `years`.
    mutating func add(_ count: Int, in years: ClosedRange<Int>) { counts[years, default: 0] += count }

    /// Adds another file's, or the same file's in another era.
    mutating func add(_ other: FileYears) { counts.merge(other.counts, uniquingKeysWith: +) }

    /// From the first year to the last, or `nil` where there are none.
    var span: ClosedRange<Int>? {
        guard let low = counts.keys.map(\.lowerBound).min(), let high = counts.keys.map(\.upperBound).max() else { return nil }
        return low...high
    }
}

// MARK: - Reading a number

/// Which manual a number is read by, and what it says by each.
///
/// Version history:
///   1.0 — 2026-12-31 (row L215, the owner's answers 1113 and 1118): from `DecimalClassLabelTable.swift`, where a schedule was read by the
///          first year and the last. The manuals of 1950 and 1955 are told apart, a number can have a name or a form of its own, and most of
///          a file's documents decide where the manuals differ
extension DecimalClassLabelTable {

    /// What a file is called, and what else its number is.
    struct FileName: Equatable, Sendable {
        /// The name, or `nil` where the manuals of its years give none.
        var name: String?
        /// The other places that its country's number is, and the country's earlier name where it was renamed, alphabetically.
        ///
        /// The Department filed a territory under the number of the power holding it, so one code carries a parent and its
        /// dependencies: `44e` is the Bahamas and twenty-one of its cays, `11f` the Panama Canal Zone and four islands in it. A quarter
        /// of the documents that a schedule can name are on a code with more than one place, measured for #1257, before which a reader
        /// saw one name with no sign that it stood for several. They come from the manuals behind the name, so never from another era's.
        var otherNames: [String] = []
        /// That country's number as the key has it, or `nil` where there are no others: `61` of `861.77`, `11F` of `711F.1914`, and the
        /// exporter's in `400.379` (row L214, the owner's answer 1102).
        var countryNumber: String?
        /// The names a search finds it by, beside the one it has: what *FRUS* prints for a World War's (`European War 1939`), and the two
        /// countries where its name has neither in those words (row L209).
        var searchNames: [String] = []
    }

    /// One filing manual, as a number is read by it: a schedule, or one of the two that cover 1950 to 1959, whose own headings are among
    /// the schedule's here (row L215).
    struct Manual: Sendable {
        /// The schedule, for the years this manual was used.
        let schedule: Schedule
        /// Its numbers with a country in them, by the figure each begins with.
        private let forms: [Character: [NumberForm]]
        /// The classes whose numbers this table has none of, though the manual does: 0, 1 and 5 of the one for 1910–49, on official
        /// visits, the Department itself and international congresses.
        private let unread: Set<Character>

        private init(_ schedule: Schedule) {
            self.schedule = schedule
            var forms: [Character: [NumberForm]] = [:]
            for (number, name) in schedule.forms ?? [:] {
                let form = NumberForm(number: number, name: name)
                forms[form.opening, default: []].append(form)
            }
            self.forms = forms.mapValues { $0.sorted(by: NumberForm.isAskedBefore) }
            let read = Set(forms.keys).union((schedule.ownHeadings ?? [:]).keys.compactMap(\.first))
                .union(schedule.countryArrangedClasses.compactMap(\.first))
            unread = Set(schedule.classes.keys.compactMap(\.first)).subtracting(read)
        }

        /// A schedule's manuals: itself, or one for each of its editions.
        static func manuals(of schedule: Schedule) -> [Manual] {
            guard let editions = schedule.editions, !editions.isEmpty else { return [Manual(schedule)] }
            return editions.map { Manual(schedule.during($0)) }
        }

        /// Whether a number that this manual has no reading for may still have been one of its own.
        func mayHave(_ key: String) -> Bool { key.first.map(unread.contains) ?? false }

        /// The name that a number with a country in it has by its form: `711.56396`, by `711.563##`. The form with the most figures of
        /// its own is asked first, so `124.493`, a legation's personnel, isn't its legation alone.
        func name(byFormOf key: String) -> String? {
            guard let first = key.first else { return nil }
            return forms[first]?.lazy.compactMap { $0.name(of: key, countries: schedule.countries) }.first
        }
    }

    /// What a key is by one manual.
    struct Reading: Hashable {
        /// Its name: `"Korea — Political affairs"`, or its country alone.
        let name: String
        /// Whether the name takes in all the figures. `656.56D13` is the Netherlands, Indonesia and a transfer of territory by the
        /// manuals until 1959, and by the handbook of 1960, which has no country 56D, the Netherlands and figures it can't read.
        let isWhole: Bool
    }

    // MARK: A file's name

    /// What a file is called, by the manuals of the years it is cited in.
    ///
    /// Silence is the designed outcome for anything uncertain: a wrong name on an archival citation is worse than a bare number,
    /// because the reader cannot tell that it is wrong. A key has none whenever no manual of its years has its class, its country or a
    /// heading for it.
    ///
    /// ## One manual, or manuals that agree
    /// Most files are cited in the years of one manual, and have its name. Where the years reach several, a number that only one of them
    /// can read to its last figure was given by that one: `756D.00` is Indonesia's political affairs, though the handbook of 1960 has no
    /// 56D, and *FRUS* cites it in volumes for 1958 to 1960. And where all that can read it say the same, that is the name.
    ///
    /// ## Where they differ, most of its documents decide
    /// `740.00` was Europe's political relations with the world until 1949, and is its political affairs from 1950. Each span of years
    /// is asked for the name that its own manuals give, and the one that more than half of the documents have is the file's (the owner's
    /// answer 1113). Where none has that many, the name is what all the manuals still share: both countries, or the one (row L188).
    ///
    /// - Parameters:
    ///   - key: A decimal class key as a source note wrote it.
    ///   - years: The years it is cited in.
    /// - Returns: The name with the rest, all of it by the same manuals.
    func file(_ key: String, citedIn years: FileYears) -> FileName {
        let spans = years.counts.map { (count: $0.value, manuals: reached(by: $0.key)) }.filter { !$0.manuals.isEmpty }
        let all = manuals.filter { manual in spans.contains { $0.manuals.contains { $0.schedule.startYear == manual.schedule.startYear } } }
        if let agreed = Self.agreed(key, by: all) { return Self.fileName(agreed.name, of: key, by: agreed.manuals, isAgreed: true) }
        var votes: [String: Int] = [:]
        for span in spans {
            if let agreed = Self.agreed(key, by: span.manuals) { votes[agreed.name, default: 0] += span.count }
        }
        if let most = votes.first(where: { $0.value * 2 > years.counts.values.reduce(0, +) })?.key {
            let behind = all.filter { Self.reading(of: key, by: $0)?.name == most }
            return Self.fileName(most, of: key, by: behind, isAgreed: true)
        }
        let known = all.filter { Self.reading(of: key, by: $0) != nil }
        let pairs = Set(known.map { manual in manual.schedule.pair(of: key).flatMap(manual.schedule.bothCountries(of:)) })
        if pairs.count == 1, let both = pairs.first, let both { return Self.fileName(both, of: key, by: known, isAgreed: false) }
        return Self.fileName(Self.sharedCountry(of: key, by: known).map(Self.readable), of: key, by: known, isAgreed: false)
    }

    /// The manuals of the years in `span`, or none where it ends before the file began or runs past its end: such a volume's
    /// numbers may be another system's.
    private func reached(by span: ClosedRange<Int>) -> [Manual] {
        guard let floor = manuals.first?.schedule.startYear, let ceiling = manuals.last?.schedule.endYear,
              span.upperBound >= floor, span.upperBound <= ceiling else { return [] }
        return manuals.filter { $0.schedule.startYear <= span.upperBound && $0.schedule.endYear >= max(span.lowerBound, floor) }
    }

    /// The name that `manuals` agree on, and those that give it; `nil` where two that read all of a key read it differently, where none
    /// reads it, where they can only place it, in different countries, and where one of them has numbers that this table doesn't: `501`
    /// was the United Nations until 1949, which nothing here says, and the Department's radio bulletin after.
    private static func agreed(_ key: String, by manuals: [Manual]) -> (name: String, manuals: [Manual])? {
        guard !manuals.contains(where: { $0.mayHave(key) }) else { return nil }
        let read = manuals.compactMap { manual in reading(of: key, by: manual).map { (reading: $0, manual: manual) } }
        let whole = read.filter(\.reading.isWhole), asked = whole.isEmpty ? read : whole
        guard let name = asked.first?.reading.name, asked.allSatisfy({ $0.reading.name == name }) else { return nil }
        return (name, asked.map(\.manual))
    }

    /// The country that all of `manuals` file a key under, by the latest one's name for it, or `nil`.
    ///
    /// A country renamed between two manuals is one country, and they say so: the 1910–1949 table has Thailand as the other name of
    /// number 92, Siam, and the later ones have Siam as Thailand's. The other numbers whose name changed went to another place, as 68
    /// did from Greece to Yugoslavia, and there neither table lists the other's name.
    private static func sharedCountry(of key: String, by manuals: [Manual]) -> String? {
        let named = manuals.compactMap { manual in country(of: key, under: manual.schedule).map { (name: $0, schedule: manual.schedule) } }
        guard named.count == manuals.count, let latest = named.last else { return nil }
        let isOne = named.allSatisfy {
            $0.name == latest.name || $0.schedule.otherNames(of: key).contains(latest.name) || latest.schedule.otherNames(of: key).contains($0.name)
        }
        return isOne ? latest.name : nil
    }

    /// A name with what else its number is, by the manuals that give it.
    private static func fileName(_ name: String?, of key: String, by manuals: [Manual], isAgreed: Bool) -> FileName {
        guard let latest = manuals.last?.schedule, name != nil else { return FileName() }
        let names = manuals.compactMap { country(of: key, under: $0.schedule) } + manuals.flatMap { $0.schedule.otherNames(of: key) }
        let others = Set(names).subtracting([country(of: key, under: latest)].compactMap(\.self)).sorted()
        return FileName(name: name, otherNames: others, countryNumber: others.isEmpty ? nil : latest.countryCode(of: key)?.uppercased(),
                        searchNames: isAgreed ? latest.searchNames(of: key) : [])
    }

    // MARK: By one manual

    /// A key's reading by one manual, or `nil` where it can't even place it: `"China and Japan"`, `"Mexico — Petroleum"`.
    ///
    /// ## A head of 00 names no second country (plan of record row L158)
    /// In a relations class (7 until 1949, 6 after) a key names two countries, the second after the point. Code 00 is the World, so a
    /// head of 00 has no country to stand beside a second: `700.00` read "The World and The World", and `600.12`, very likely a
    /// shortened `600.0012`, "The World and Mexico". Such a key reads as its head does, "The World" (the owner's answer 710; answer 709
    /// keeps `600` so). 00 after the point is still the second country: `711.00` reads "United States and The World".
    ///
    /// ## A file on export trade names the exporter (row L187, the owner's answers 934 and 957)
    /// `400.11` is the United States' export trade. The country before the point is the importing one, which such a file has none of, so
    /// nothing here names it (answer 708). The manuals divide the exporter's figures further, and three of those headings are its own
    /// measures over its exports, which say more than "Export trade" does: 7, 8 and 9 (``exportSubject(_:in:)``). Where the exporter is
    /// code 00 too, the file is on every country's trade, and reads as its heading alone: `400.009` is export controls in general.
    ///
    /// ## A number that gives two countries reads as both, with its subject (row L209)
    /// `724.3415` is Bolivia, Paraguay, and *Boundary questions. Composition of differences*, the Chaco dispute's file.
    /// `DecimalFileNames.swift` has the rule, for these, for the World Wars' files, and for the classes on claims, extradition and the
    /// protection of citizens.
    ///
    /// ## From 1950, a heading of its own, a subject, or a form (row L215)
    /// `320` is the General Assembly, `795.00` Korea's political affairs, and `711.56396` a base of the United States in the Philippines
    /// (``NumberForm``). A country alone is the last resort, and says that the manual can't read the rest.
    static func reading(of key: String, by manual: Manual) -> Reading? {
        let schedule = manual.schedule
        let parts = key.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard let head = parts.first else { return nil }
        let digit = String(key.prefix(1)), code = head.dropFirst().lowercased()
        let suffix = parts.count > 1 ? String(parts[1]) : nil
        if let war = schedule.war(of: key) { return Reading(name: named(war.name, subject: war.subject), isWhole: true) }
        if let heading = schedule.ownHeading(of: key) { return Reading(name: heading, isWhole: true) }
        if let exporter = schedule.exporter(head: head, suffix: suffix) {
            let measure = exportSubject(exporter.figures, in: schedule)
            guard exporter.code != worldCode, let nation = schedule.countries[exporter.code] else {
                return measure.map { Reading(name: $0, isWhole: true) }
            }
            let trade = String(localized: "archival.classLabel.exportTrade", defaultValue: "Export trade")
            return Reading(name: named(readable(nation), subject: measure ?? trade), isWhole: measure != nil || exporter.figures.isEmpty)
        }
        let nation = country(of: key, under: schedule)
        if let nation {
            if let pair = schedule.pair(of: key), let name = schedule.name(of: pair) {
                // A claim's number is divided no further, and what follows its countries marks one case.
                let isOneCase = pair.roles == .claims || pair.roles == .extradition
                return Reading(name: name, isWhole: isOneCase || pair.subject != nil || pair.rest.isEmpty || pair.rest.first == "-")
            }
            // A head of 00 is the World, which has no second country to stand beside (L158).
            if schedule.relationsClasses.contains(digit), code != worldCode, let suffix, let other = schedule.countries[suffix.lowercased()] {
                return Reading(name: both(readable(nation), readable(other)), isWhole: true)
            }
            if let suffix, let subject = schedule.subject(of: suffix, inClass: digit) {
                // The subject keeps the manual's own capitalisation. It was lower-cased while the
                // table held 61 subject headings, all of them common nouns ("Political affairs"); the
                // nested subdivisions are full of proper nouns, and any rule that lower-cases a first
                // word turns `.00N` into "Haiti — nazi. nazi activities" and `.142` into "United
                // States — red cross". These are headings in a filing manual, and reading them as the
                // manual prints them is both correct and the only rule with no wrong cases.
                return Reading(name: named(readable(nation), subject: subject), isWhole: true)
            }
        }
        if let name = manual.name(byFormOf: key) { return Reading(name: name, isWhole: true) }
        return nation.map { Reading(name: readable($0), isWhole: suffix == nil) }
    }
}

// MARK: - A schedule's own headings and years

extension DecimalClassLabelTable.Schedule {

    /// The heading that a whole number has of its own. One that ends in a dash is for the number with any initials or none, and one
    /// that ends in a space for the number with any name: `110.12-HE` is an Under Secretary, and `123 Heath, Donald R` a file on one of
    /// the Foreign Service.
    func ownHeading(of key: String) -> String? {
        guard let ownHeadings else { return nil }
        if let heading = ownHeadings[key] ?? ownHeadings[key + "-"] ?? ownHeadings[key + " "] { return heading }
        guard let end = key.firstIndex(where: { $0 == "-" || $0 == " " }) else { return nil }
        return ownHeadings[String(key[...end])]
    }

    /// The heading for the figures after one country. From 1950, initials after them that have none of their own leave the figures'
    /// (`862B.181-LE`), and `5-MSP`, the Mutual Security Program, has its own.
    func subject(of suffix: String, inClass digit: String) -> String? {
        guard let headings = subjects[digit] else { return nil }
        if let heading = headings[suffix] { return heading }
        guard startYear >= 1950, let dash = suffix.firstIndex(of: "-") else { return nil }
        return headings[String(suffix[..<dash])]
    }

    /// The schedule for one edition's years, with the edition's headings among its own.
    func during(_ edition: Edition) -> Self {
        var out = self
        out.startYear = edition.startYear
        out.endYear = edition.endYear
        out.subjects.merge(edition.subjects) { $0.merging($1) { $1 } }
        out.pairSubjects = (pairSubjects ?? [:]).merging(edition.pairSubjects) { $0.merging($1) { $1 } }
        out.ownHeadings = (ownHeadings ?? [:]).merging(edition.ownHeadings) { $1 }
        out.forms = (forms ?? [:]).merging(edition.forms) { $1 }
        out.editions = nil
        return out
    }
}

// MARK: - NumberForm

/// A number with a country in it, as a filing manual writes it, and the name it makes: `7**.563##`, "** — Bases[ in the ##]" (row L215).
struct NumberForm: Sendable {

    /// A run of the number: figures of its own, or the place of a country.
    private enum Piece: Sendable { case figures(String), first, second }

    /// The number as the manual writes it.
    let number: String
    /// How many figures of its own it has, its point among them.
    let figures: Int
    /// The figure it begins with.
    let opening: Character
    private let pieces: [Piece]
    /// The name, with `**` and `##` for the countries.
    private let name: String

    /// The order forms are asked in: the one with more figures of its own first, then by number, so that it is the same on every launch.
    static func isAskedBefore(_ one: NumberForm, _ other: NumberForm) -> Bool {
        one.figures == other.figures ? one.number < other.number : one.figures > other.figures
    }

    /// Reads a form.
    init(number: String, name: String) {
        var pieces: [Piece] = [], run = "", rest = Substring(number)
        while !rest.isEmpty {
            let isFirst = rest.hasPrefix("**")
            guard isFirst || rest.hasPrefix("##") else {
                run.append(rest.removeFirst())
                continue
            }
            if !run.isEmpty { pieces.append(.figures(run)) }
            run = ""
            pieces.append(isFirst ? .first : .second)
            rest = rest.dropFirst(2)
        }
        if !run.isEmpty { pieces.append(.figures(run)) }
        self.number = number
        self.name = name
        self.pieces = pieces
        figures = number.count { $0 != "*" && $0 != "#" }
        opening = number.first ?? " "
    }

    /// The name this form gives a key, or `nil` where the key isn't one of its numbers. Initials after it leave the name as it is:
    /// `033.1100-NI` is an official's visits.
    ///
    /// - Parameters:
    ///   - key: The key.
    ///   - countries: The manual's countries, by number.
    /// - Returns: `"United States — Bases in the Philippines"`.
    func name(of key: String, countries: [String: String]) -> String? {
        guard let found = codes(in: Substring(key), from: 0, countries: countries, first: nil, second: nil) else { return nil }
        var out = name
        // What stands in brackets goes where the country in it is The World.
        if let open = out.firstIndex(of: "["), let close = out.firstIndex(of: "]") {
            let inside = String(out[out.index(after: open)..<close])
            let isTheWorld = (inside.contains("**") && found.first == DecimalClassLabelTable.worldCode)
                || (inside.contains("##") && found.second == DecimalClassLabelTable.worldCode)
            out.replaceSubrange(open...close, with: isTheWorld ? "" : inside)
        }
        // One country twice is said once.
        if let first = found.first, first == found.second { out = out.replacingOccurrences(of: "** and ##", with: "**") }
        for (place, code) in [("**", found.first), ("##", found.second)] {
            guard let code, let listed = countries[code] else { continue }
            let country = DecimalClassLabelTable.readable(listed)
            out = out.replacingOccurrences(of: "the \(place)", with: DecimalClassLabelTable.inPhrase(country))
                .replacingOccurrences(of: place, with: country)
        }
        return out
    }

    /// The countries' numbers in `rest`, from one of the form's pieces on, or `nil` where it doesn't fit. A number is two figures, or
    /// two and a letter, and the longer is tried first.
    private func codes(in rest: Substring, from piece: Int, countries: [String: String],
                       first: String?, second: String?) -> (first: String?, second: String?)? {
        guard piece < pieces.count else { return rest.isEmpty || rest.first == "-" ? (first, second) : nil }
        if case .figures(let own) = pieces[piece] {
            guard rest.hasPrefix(own) else { return nil }
            return codes(in: rest.dropFirst(own.count), from: piece + 1, countries: countries, first: first, second: second)
        }
        for length in [3, 2] {
            let code = rest.prefix(length).lowercased()
            guard code.count == length, countries[code] != nil else { continue }
            let isFirst = if case .first = pieces[piece] { true } else { false }
            if let found = codes(in: rest.dropFirst(length), from: piece + 1, countries: countries,
                                 first: isFirst ? code : first, second: isFirst ? second : code) { return found }
        }
        return nil
    }
}
