// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - Numbers that give two countries (row L209)

/// What a decimal file is called where its number gives two countries, where it is a World War's, and where it is about a claim, an
/// extradition or the protection of citizens.
///
/// ## A number can hold three things, and the reader took two
/// `724.3415` is Bolivia (24), Paraguay (34) and *Boundary questions. Composition of differences* (15). Until row L209 the second
/// country was read only where nothing follows it (`793.94`, "China and Japan"), so this file, the Chaco dispute's, read "Bolivia". The
/// subjects after a second country are the manuals' own headings, in ``Schedule/pairSubjects``; the manual of 1910–49 lists those of
/// political relations on its pages 47 to 49, of protection on 38 and 39, and of trade on 43 to 45.
///
/// ## Code 00 is a country like any other
/// The manuals call it The World, for a matter "of general application", and a name says so wherever it stands: `793.003` is "China
/// and The World — Extraterritoriality" (the owner's answer 1051). Where both are 00 the name says it once.
///
/// ## The World Wars' files go by the war
/// `763.72` says Austria and Serbia, and `740.0011` Europe and The World. The Department filed the two wars there, and the owner's
/// answer 976 calls them by the war. **The plain `740.0011` and `740.00111` aren't the war's**: they hold Locarno (1925) and the Four
/// Power Pact (1933), and the neutrality of 1936 to 1939, so they keep the manual's heading. Each of the other numbers without a
/// war's initials was read by its documents' years.
///
/// ## Figures left over are a misprint, and give no subject
/// `312.52611` is `312.52/611` with its slash lost, so its last figures aren't the heading for cemeteries. A subject is all the
/// figures that follow the second country, or none.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209, the owner's answers 971, 976, 1051 and 1053 to 1055)
///   1.1 — 2026-12-31 (row L214, the owner's answer 1103): the other spellings that a search takes, ``inOtherSpellings(_:)``
///   1.2 — 2026-12-31 (row L215, the owner's answer 1119): the Soviet Union by its short name inside a longer one, and Libya
extension DecimalClassLabelTable {

    /// What a number's two countries are to each other, in a class that a schedule arranges by two that don't stand alike
    /// (``Schedule/pairClasses``).
    enum CountryRoles: String, Sendable {
        /// `6**.††` until 1949 and `4**.††` from 1950: the importing country, then the exporting one.
        case trade
        /// `3**.††` until 1949 and `2**.††` from 1950: where protection was sought, then the country whose interests they are.
        case protection
        /// `4**.††` until 1949: the country a claim is against, then the one that makes it.
        case claims
        /// `2**.††` until 1949: the country that gives a person up, then the one that asks for them.
        case extradition
    }

    /// A key read by its two countries.
    struct CountryPair {
        /// What the two are to each other, or `nil` for political relations, where they stand alike.
        let roles: CountryRoles?
        /// The first country's code: the figures after the class.
        let first: String
        /// The second country's code, which what stands after the point begins with.
        let second: String
        /// What follows the second country: a subject's figures, a case's mark (`422.11G93`), initials, or nothing.
        let rest: Substring
        /// The manual's heading for what follows, or `nil` where it has none.
        let subject: String?

        /// Whether both are the same country: a claim or a protection of its own citizens' (`312.12`), or both The World.
        var isOneCountry: Bool { first == second }

        /// Whether it is one country's export trade: a heading of its own, `600.††`, in the manual of 1910–49 (its page 43), as `400.**`
        /// is in the later ones. Its 00 is every importing country, so the name is the exporter's alone (the owner's answers 708
        /// and 934): `600.119` is "United States — Export controls".
        var isExportTradeOfOneCountry: Bool {
            roles == .trade && first == DecimalClassLabelTable.worldCode && second != first && subject != nil
        }
    }

    // MARK: Words

    /// "Bolivia and Paraguay".
    static func both(_ first: String, _ second: String) -> String {
        String(format: String(localized: "archival.classLabel.relations %@ %@", defaultValue: "%1$@ and %2$@"), first, second)
    }

    /// A name with its subject, "Mexico — Petroleum", or the name alone where there is none.
    static func named(_ name: String, subject: String?) -> String {
        guard let subject else { return name }
        return String(format: String(localized: "archival.classLabel.subject %@ %@", defaultValue: "%1$@ — %2$@"), name, subject)
    }

    /// The adjectives of the countries that claim, or whose interests are protected, in the names of the files *FRUS* cites: the
    /// form of the volumes' own chapters, "Protection of Chinese interests in Mexico" (1916). A country that isn't here is named: "interests
    /// of British Africa" (the owner's answer 1053).
    static let adjectives = [
        "Argentina": "Argentine", "Austria": "Austrian", "Belgium": "Belgian", "Bolivia": "Bolivian",
        "Bulgaria": "Bulgarian", "Canada": "Canadian", "China": "Chinese", "Colombia": "Colombian", "Costa Rica": "Costa Rican",
        "Cuba": "Cuban", "Denmark": "Danish", "Dominican Republic": "Dominican", "Ecuador": "Ecuadoran", "El Salvador": "Salvadoran",
        "Europe": "European", "France": "French", "Germany": "German", "Great Britain": "British", "Honduras": "Honduran",
        "Israel": "Israeli", "Italy": "Italian", "Japan": "Japanese", "Latvia": "Latvian", "Mexico": "Mexican", "Morocco": "Moroccan",
        "Netherlands": "Dutch", "Nicaragua": "Nicaraguan", "Norway": "Norwegian", "Panama": "Panamanian", "Peru": "Peruvian",
        "Philippines": "Philippine", "Rumania": "Rumanian", "Spain": "Spanish", "Sweden": "Swedish",
        "Switzerland": "Swiss", "Turkey": "Turkish", "Union of Soviet Socialist Republics": "Soviet", "United States": "American",
        "Uruguay": "Uruguayan",
    ]

    /// The other spellings of the countries that a file's name has, each with the name so spelled, which a search finds the file by too:
    /// "Roumania", and "Roumania — Petroleum" (row L214, the owner's answer 1103).
    ///
    /// The filing manuals print both spellings of these countries, and a name has the one that the volumes' headings do. *Romania* is
    /// today's, which 52 of those headings have. Libya is *Tripoli (Libya or Libia)* in the manuals from 1950 on, and the Soviet Union has its
    /// long name in them, which a file's name has where the country stands alone (row L215, the owner's answer 1119).
    static func inOtherSpellings(_ name: String) -> [(spelling: String, name: String)] {
        [("Argentina", ["Argentine Republic"]), ("Rumania", ["Roumania", "Romania"]), ("Tunisia", ["Tunis"]), ("Macao", ["Macau"]),
         ("Baltic Provinces", ["Baltic States"]), ("Baltic States", ["Baltic Provinces"]), ("Kwantung", ["Kwan-tung"]),
         ("Tuamotu", ["Tumotu"]), ("Libya", ["Libia", "Tripoli"]),
         ("the Soviet Union", ["Union of Soviet Socialist Republics"])].flatMap { country, others in
            name.contains(country) ? others.map { ($0, name.replacingOccurrences(of: country, with: $0)) } : []
        }
    }

    /// A country's name inside a phrase, with the article it takes: "the United States", "the Ryukyu Islands", "Mexico". The Soviet Union
    /// has its short name there, as the volumes do: "Bases of the Soviet Union" (row L215, the owner's answer 1119). Alone, or beside
    /// another country, it keeps the manuals'.
    static func inPhrase(_ name: String) -> String {
        guard name != "Union of Soviet Socialist Republics" else { return "the Soviet Union" }
        let openings = ["United ", "Union of ", "Republic of ", "Federal Republic", "Federation of ", "Kingdom of ", "Islamic Republic", "Dominican Rep",
                        "Free ", "Netherlands", "Philippines", "Panama Canal", "Belgian Congo", "Gold Coast", "Bahamas", "Straits Settlements",
                        "Near East", "Baltic Provinces", "Virgin Islands", "Pacific Islands", "West Indian Republics", "Western Hemisphere",
                        "British West Indies", "Danish West Indies", "Antarctic", "Azores", "French Zone", "Spanish Zone"]
        let endings = [" Islands", " States", " Republic"]
        let takesThe = openings.contains { name.hasPrefix($0) } || endings.contains { name.hasSuffix($0) }
        return takesThe ? "the \(name)" : name
    }
}

// MARK: - Reading a number

extension DecimalClassLabelTable.Schedule {

    /// What the two countries of a class are to each other, or `nil` for a class of political relations and for one that isn't
    /// arranged by two.
    func roles(ofClass digit: String) -> DecimalClassLabelTable.CountryRoles? {
        pairClasses?[digit].flatMap(DecimalClassLabelTable.CountryRoles.init)
    }

    /// A key's two countries and what follows them, or `nil` where this schedule doesn't arrange its class by two, files its head by
    /// subject, or lists either country under no such number.
    ///
    /// `710`, the American states' relations, and `713`, the Central American ones', have headings of their own
    /// (``ownHeadings``), and what follows them is read as a second country only where it is their own number again: `713.1311` is
    /// the peace that five Central American states made in 1923, and their conference of 1934.
    func pair(of key: String) -> DecimalClassLabelTable.CountryPair? {
        guard pairSubjects != nil, let digit = key.first.map(String.init), let point = key.firstIndex(of: ".") else { return nil }
        let head = key[..<point], first = head.dropFirst().lowercased(), roles = roles(ofClass: digit)
        guard roles != nil || relationsClasses.contains(digit), countries[first] != nil, !filesBySubject(head),
              let second = secondCountry(in: key[key.index(after: point)...], roles: roles) else { return nil }
        if second.code != first, ownHeadings?.keys.contains(where: { $0.hasPrefix("\(head).") }) ?? false { return nil }
        return .init(roles: roles, first: first, second: second.code, rest: second.rest,
                     subject: heading(for: second.rest, inClass: digit))
    }

    /// The country that what stands after the point begins with, and what follows it.
    ///
    /// A code is two figures, or two and a letter, and a letter can also begin what follows: `711.60D4` is Finland (`60d`) and a 4,
    /// and `793.94Commission` is Japan and a word, not Kwantung (`94c`). So a letter is the code's where nothing, a figure or
    /// initials follow it. A claim's or an extradition's number is divided no further, and there a letter and a figure mark one case:
    /// `422.11G93` is an American company's claim against Ecuador, and `11g` is the Virgin Islands. After `11` a letter alone is a
    /// mark there too.
    private func secondCountry(in suffix: Substring,
                               roles: DecimalClassLabelTable.CountryRoles?) -> (code: String, rest: Substring)? {
        let marksCases = roles == .claims || roles == .extradition
        let two = suffix.prefix(2).lowercased(), three = suffix.prefix(3).lowercased()
        if three.count == 3, three.last?.isLetter == true, countries[three] != nil {
            let after = suffix.dropFirst(3)
            let ends = after.isEmpty || after.first == "-"
            if marksCases ? ends && two != "11" : ends || after.first?.isNumber == true { return (three, after) }
        }
        return two.count == 2 && countries[two] != nil ? (two, suffix.dropFirst(2)) : nil
    }

    /// The manual's heading for the figures that `rest` begins with, or `nil` where it has none for all of them. A letter after them
    /// is the heading's where nothing or initials follow it: `112A` is the United States' list of contraband.
    func heading(for rest: Substring, inClass digit: String) -> String? {
        guard let headings = pairSubjects?[digit] else { return nil }
        let figures = rest.prefix { $0.isASCII && $0.isNumber }, after = rest.dropFirst(figures.count)
        guard !figures.isEmpty else { return nil }
        if let letter = after.first, letter.isASCII, letter.isLetter, after.count == 1 || after.dropFirst().first == "-",
           let named = headings["\(figures)\(letter)".lowercased()] { return named }
        return headings[String(figures)]
    }

    // MARK: Naming it

    /// The two countries of a pair, "United States and Poland", where they stand alike or trade with each other; `nil` for a claim, an
    /// extradition or a protection, for one country, and under a head of 00, which names no second one (the owner's answer 710).
    func bothCountries(of pair: DecimalClassLabelTable.CountryPair) -> String? {
        guard pair.roles == nil || pair.roles == .trade, !pair.isOneCountry, pair.first != DecimalClassLabelTable.worldCode,
              let words = countriesInWords(pair) else { return nil }
        // `611.00` is the United States' import trade, from every country.
        if pair.roles == .trade, pair.second == DecimalClassLabelTable.worldCode, pair.rest.isEmpty { return nil }
        return DecimalClassLabelTable.both(words.first, words.second)
    }

    /// What a file is called by its two countries, or `nil` where they add nothing to its first one's name or to the older reading.
    ///
    /// - Parameter pair: The key, read by ``pair(of:)``.
    /// - Returns: `"Bolivia and Paraguay — Boundary questions. Composition of differences"`, `"American claims against China"`, or
    ///   `nil`.
    func name(of pair: DecimalClassLabelTable.CountryPair) -> String? {
        typealias Table = DecimalClassLabelTable
        guard let (first, second) = countriesInWords(pair) else { return nil }
        switch pair.roles {
        case nil, .trade:
            if let both = bothCountries(of: pair) { return Table.named(both, subject: pair.subject) }
            if pair.isExportTradeOfOneCountry { return Table.named(second, subject: pair.subject) }
            // One country, or a head of 00. With nothing after it the older reading stands, but for a country printed twice.
            return pair.rest.isEmpty && (pair.first == Table.worldCode || !pair.isOneCountry)
                ? nil : Table.named(first, subject: pair.subject)
        case .protection:
            let place = Table.inPhrase(first)
            let name = Table.adjectives[second].map {
                String(format: String(localized: "archival.classLabel.protection %@ %@",
                                      defaultValue: "Protection of %1$@ interests in %2$@"), $0, place)
            } ?? String(format: String(localized: "archival.classLabel.protection.named %@ %@",
                                       defaultValue: "Protection of interests of %1$@ in %2$@"), Table.inPhrase(second), place)
            return Table.named(name, subject: pair.subject)
        case .claims:
            if standAlike(pair) {
                return Table.named(Table.both(first, second),
                                   subject: String(localized: "archival.classLabel.claims", defaultValue: "Claims"))
            }
            let name = Table.adjectives[second].map {
                String(format: String(localized: "archival.classLabel.claims %@ %@",
                                      defaultValue: "%1$@ claims against %2$@"), $0, Table.inPhrase(first))
            } ?? String(format: String(localized: "archival.classLabel.claims.named %@ %@",
                                       defaultValue: "Claims against %1$@ by %2$@"), Table.inPhrase(first), Table.inPhrase(second))
            return Table.named(name, subject: isReparations(pair)
                ? String(localized: "archival.classLabel.reparations", defaultValue: "Reparations") : nil)
        case .extradition:
            if standAlike(pair) {
                return Table.named(Table.both(first, second),
                                   subject: String(localized: "archival.classLabel.extradition", defaultValue: "Extradition"))
            }
            return String(format: String(localized: "archival.classLabel.extradition %@ %@",
                                         defaultValue: "Extradition from %1$@ to %2$@"), Table.inPhrase(first), Table.inPhrase(second))
        }
    }

    /// Whether a claim's or an extradition's two countries stand alike: the smaller number first and no case's mark after them.
    ///
    /// The manual files a treaty, and letters about the claims of both, under the smaller number, and one country's claim or request
    /// under the country it is addressed to (its pages 37 and 40). So `411.12` can be either: 140 of its 162 documents are on the two
    /// commissions that heard the claims of the United States and Mexico against each other. `211.65C38` has a mark, and is one
    /// person's extradition to Italy.
    private func standAlike(_ pair: DecimalClassLabelTable.CountryPair) -> Bool {
        func number(_ code: String) -> (Int, Substring) { (Int(code.prefix(2)) ?? 0, code.dropFirst(2)) }
        let mark = pair.rest.first
        return number(pair.first) < number(pair.second) && !(mark?.isASCII == true && mark?.isLetter == true)
    }

    /// Whether a claim by The World is the reparations, which the Department marked with an R: `462.00R29`, of the First World War. The
    /// volumes print the word, and the manual lists neither.
    private func isReparations(_ pair: DecimalClassLabelTable.CountryPair) -> Bool {
        guard pair.second == DecimalClassLabelTable.worldCode, pair.rest.first == "R" else { return false }
        let number = pair.rest.dropFirst().prefix { $0 != "-" }
        return number.isEmpty
            || number.first == "2" && number.dropFirst().first?.isNumber == true && number.allSatisfy { $0.isLetter || $0.isNumber }
    }

    // MARK: The World Wars

    /// Which of the World Wars' files a key is, or `nil` for any other key.
    ///
    /// The First's are `763.72` and all that begin with it: "Correspondence incident to World War is recorded under 763.72", the
    /// manual says (its page 47). The Second's are under `740.0011`, with the initials that the Department added for its theaters and for
    /// some of its bodies. *FRUS* says what those stand for, and the manual doesn't (the owner's answer 1054). A few have a misprinted
    /// number and the initials (`740.019-EAC`).
    ///
    /// - Parameter key: A class key as a source note wrote it.
    /// - Returns: The war's name, and what the file is on where its number says more than the war itself.
    func war(of key: String) -> (name: String, subject: String?)? {
        guard relationsClasses.contains("7"), pairSubjects != nil else { return nil }
        if key.hasPrefix("763.72") {
            return (String(localized: "archival.classLabel.war.first", defaultValue: "World War I"),
                    heading(for: key.dropFirst(6), inClass: "7"))
        }
        guard key.hasPrefix("740.0") else { return nil }
        let parts = key.dropFirst(4).split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
        let number = parts[0], initials = parts.count > 1 ? String(parts[1]) : nil
        guard number.allSatisfy({ $0.isLetter || $0.isNumber }),
              initials?.allSatisfy({ $0.isASCII && $0.isUppercase }) ?? true, initials != "" else { return nil }
        let isTheWars = number.hasPrefix("0011")
        guard isTheWars ? initials != nil || !["0011", "00111"].contains(number) : ["EW", "PW", "EAC"].contains(initials)
        else { return nil }
        // What follows 00: `11` alone is the war itself.
        let rest = number.dropFirst(2), figures = rest.prefix { $0.isASCII && $0.isNumber }
        let subject = isTheWars && figures != "11" ? heading(for: rest, inClass: "7") : nil
        let second = String(localized: "archival.classLabel.war.second", defaultValue: "World War II")
        switch initials {
        case "EW": return (String(localized: "archival.classLabel.war.europe", defaultValue: "World War II in Europe"), subject)
        case "PW": return (String(localized: "archival.classLabel.war.pacific", defaultValue: "World War II in the Pacific"), subject)
        case "EAC": return (second, String(localized: "archival.classLabel.war.eac", defaultValue: "European Advisory Commission"))
        case "FEAC": return (second, String(localized: "archival.classLabel.war.feac", defaultValue: "Far Eastern Advisory Commission"))
        case "ACI": return (second, String(localized: "archival.classLabel.war.aci", defaultValue: "Advisory Council for Italy"))
        case "MPC": return (second, String(localized: "archival.classLabel.war.mpc", defaultValue: "Military-Political Commission"))
        case "LCC": return (second, String(localized: "archival.classLabel.war.lcc",
                                           defaultValue: "London Political Warfare Coordinating Committee"))
        case "ARNC": return (second, String(localized: "archival.classLabel.war.arnc", defaultValue: "Inter-American Neutrality Committee"))
        case "AR": return (second, String(localized: "archival.classLabel.war.ar", defaultValue: "Neutrality: American republics"))
        default: return (second, subject)
        }
    }

    // MARK: Finding it

    /// The names a search finds a file by that its own name doesn't have: what *FRUS* prints for a World War's file, a commission's
    /// other name, and the two countries of a number whose name has them in other words, or not at all.
    ///
    /// - Parameter key: A class key as a source note wrote it.
    /// - Returns: The names, the closest first.
    func searchNames(of key: String) -> [String] {
        guard war(of: key) != nil else {
            // "Spanish interests" doesn't have the word Spain, nor "the Soviet Union" its long name.
            guard let pair = pair(of: key), pair.roles != nil, pair.roles != .trade, !pair.isOneCountry,
                  let both = countriesInWords(pair), let said = name(of: pair),
                  !said.contains(both.first) || !said.contains(both.second) else { return [] }
            return [DecimalClassLabelTable.both(both.first, both.second)]
        }
        let printed: String? = switch key.split(separator: "-").last {
        case "EW": String(localized: "archival.classLabel.war.europe.printed", defaultValue: "European War 1939")
        case "PW": String(localized: "archival.classLabel.war.pacific.printed", defaultValue: "Pacific War")
        case "FEAC": String(localized: "archival.classLabel.war.feac.later", defaultValue: "Far Eastern Commission")
        case "MPC": String(localized: "archival.classLabel.war.mpc.printed", defaultValue: "Political-Military Commission")
        default: key.hasPrefix("763.72") ? String(localized: "archival.classLabel.war.first.printed", defaultValue: "European War") : nil
        }
        // A misprinted number's second country is the misprint's (`740.019-EAC`).
        guard key.hasPrefix("763.72") || key.hasPrefix("740.0011"), let pair = pair(of: key), let both = countriesInWords(pair)
        else { return [printed].compactMap { $0 } }
        let others = [pair.first, pair.second].flatMap { countryAlternates?[$0] ?? [] }
        return [printed, DecimalClassLabelTable.both(both.first, both.second)].compactMap { $0 } + others
    }

    /// A pair's two countries by name.
    private func countriesInWords(_ pair: DecimalClassLabelTable.CountryPair) -> (first: String, second: String)? {
        guard let first = countries[pair.first], let second = countries[pair.second] else { return nil }
        return (DecimalClassLabelTable.readable(first), DecimalClassLabelTable.readable(second))
    }
}
