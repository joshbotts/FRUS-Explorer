// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - DatelineMission

/// The diplomatic mission a pre-1906 dateline names: whose it is, and whose rolls hold its letters (#2316).
struct DatelineMission: Sendable, Equatable {
    /// Whether it's a mission of the United States abroad, rather than another country's legation or embassy here.
    let isUS: Bool
    /// The geo keys its letters are filed under, its own country's first. The U.S. minister at Athens also served
    /// Rumania, Serbia and Montenegro, so a letter of his may be on their rolls, and one legation in Washington
    /// often spoke for two or three of the Central American states.
    let geoKeys: [String]
    /// Whether it's the U.S. mission at Rome, which was to the Papal States until 1868 and to Italy from 1871.
    let isAtRome: Bool

    /// The titles that a letter of this mission's is looked up by: its document's chapter titles that name one of the
    /// mission's countries, and then those countries.
    ///
    /// A title can say which of a minister's countries his letter was about. One that names another country says
    /// nothing of whose letter it is: Motley's from Vienna, printed in the chapter on Mexico, is Austria's
    /// (frus1865p3/d697). Nor does `Central America` say which state's legation wrote a note, and Salvador's are on a
    /// roll of their own from 1879 (frus1891/d80). For a foreign legation the deepest title comes first, since its own
    /// chapter lies below its country's and says more of its letters.
    func titles(in sectionPath: [String]) -> [String] {
        let own = sectionPath.filter { title in
            GeoKeyNormalizer.keys(from: title).contains { geoKeys.contains($0) && (isUS || $0 != "central america") }
        }
        return (isUS ? own : own.reversed()) + geoKeys
    }
}

// MARK: - DatelinePlace

/// Where a dateline that names no mission says its letter was written (#2316).
enum DatelinePlace: Sendable, Equatable {
    /// Washington, or a department of state's own dateline here: the U.S. one's, or the Confederate one's at Richmond.
    case capital
    /// Anywhere else in the United States.
    case unitedStates
    /// It doesn't say: a date alone, `[undated.]`, `[Telegram. — October 29, 1863.]`.
    case unnamed
    /// Anywhere else, so abroad.
    case abroad
}

// MARK: - What a dateline names

/// What a pre-1906 dateline says about whose letter it is: the mission it names, or else the place (#2316).
///
/// `CentralFilesClassifier.classify` reads one chapter title at a time, and a title gives a country. This file reads
/// the dateline for the same thing. Where the two differ, the dateline decides (the owner's answer 735): the volumes
/// print a letter in the chapter it bears on, and the State Department filed it by the office that wrote it.
///
/// Every table lists what the volumes print, misprints included, as read from the datelines of the 39,273 documents
/// that Source Explorer's pre-1906 section checks (index version 79). None is a pattern, because a pattern loose
/// enough to read our missions' misprints also reads other countries' legations as ours.
///
/// Version history:
///   1.0 — 2026-12-21 (#2316, plan of record row L163): initial implementation
///   1.1 — 2026-12-28 (#2358, row L187): a chapter on one of the five Central American states looks up Central America's rolls as
///         a dateline does (``geoKeys(ofChapter:)``), and both keep the state's own mission's (``centralAmericanRolls(_:ofStates:index:)``);
///         and a letter that names no legation is its writer's, where he was a foreign envoy in Washington at the time
///         (``envoy(writing:dateline:rollDates:)``)
///   1.2 — 2026-12-31 (row L214): a letter from the Department is a note where it went to such an envoy
///         (``envoy(addressedIn:dateline:rollDates:)``), what a legation's chapter in another country's holds, and the mission of a
///         Central American roll that the Catalog gives no title (``states(of:index:)``)
extension CentralFilesClassifier {

    /// The mission a dateline names, or `nil` where it names none, or names no country for the one it has.
    ///
    /// A U.S. mission's country is the first country or legation city its dateline names. `Legation of the United
    /// States to Bolivia, Lima, Peru` is the mission to Bolivia (frus1880/d67), and a telegram from Guatemala that
    /// went by way of the City of Mexico is Guatemala's (frus1890/d75). A foreign legation's countries are all those
    /// its dateline names: `Legation of Honduras and of Nicaragua, Washington` spoke for both (frus1868p2/d376).
    ///
    /// Another country's legation at a third capital writes no note to Washington, so it counts as none unless the
    /// letter goes to the Secretary: `British Legation, Lima` to Lord Stanley (frus1868p1/d187).
    static func mission(inDateline dateline: String, header: String) -> DatelineMission? {
        let words = words(ofDateline: dateline)
        let isUS = isUSMissionDateline(dateline.lowercased())
            || header.hasPrefix("The United States Minister in ")   // frus1865p3/d586, from Paris
        if isUS {
            let places = names(in: words, from: missionPlaces)
            guard let first = places.first else { return nil }
            // `Legation of the United States (Central America), San Jose, Costa Rica` names the region first (frus1898/d725).
            let named = first.country == "central america" ? places.first { centralAmericanStates.contains($0.country) } ?? first : first
            return DatelineMission(isUS: true, geoKeys: despatchGeoKeys[named.country] ?? [named.country],
                                   isAtRome: ["rome", "borne"].contains(named.name))
        }
        guard !legationWords.isDisjoint(with: words) else { return nil }
        let countries = names(in: words, from: countryNames).map(\.country)
        let isAtAnotherCapital = names(in: words, from: missionPlaces).contains { countryNames[$0.name] == nil }
        guard !countries.isEmpty,
              !isAtAnotherCapital || secretaryOfStateAddressee(inHeader: header.lowercased()) else { return nil }
        return DatelineMission(isUS: false, geoKeys: countries.flatMap(withCentralAmerica), isAtRome: false)
    }

    /// A country's geo key, and Central America's after it where it's one of the five states (#2358).
    private static func withCentralAmerica(_ country: String) -> [String] {
        centralAmericanStates.contains(country) ? [country, "central america"] : [country]
    }

    /// The geo keys of the Central American state that a dateline names, or has a town of (`San Salvador, July 6, 1906`): none where it
    /// names another country's instead (`Mexico, July 12, 1906`), and `nil` where it names no country's (row L214).
    static func centralAmericanKeys(inDateline dateline: String) -> [String]? {
        let countries = names(in: words(ofDateline: dateline), from: missionPlaces).map(\.country)
        guard let state = countries.first(where: centralAmericanStates.contains) else { return countries.isEmpty ? nil : [] }
        return withCentralAmerica(state)
    }

    /// The geo keys a chapter's title is looked up by: those of the countries it names, and then Central America's where it names
    /// one of the five states and not the region (#2358).
    ///
    /// The Archives files our despatches and instructions, and the Department's notes, under Central America, and none under a
    /// state. So a chapter titled `Guatemala.` found none, and three hundred letters of these chapters had no answer, though a
    /// dateline that names the state has looked there since #2316. ``centralAmericanRolls(_:ofStates:index:)`` keeps the state's.
    static func geoKeys(ofChapter title: String) -> [String] {
        let keys = GeoKeyNormalizer.keys(from: title)
        return keys.contains("central america") || centralAmericanStates.isDisjoint(with: keys) ? keys : keys + ["central america"]
    }

    /// Where a dateline that names no mission says its letter was written.
    ///
    /// The place is what stands before the date, less the day of the week. It's in the United States only where it
    /// ends with one of ``unitedStatesPlaces``, and unnamed only where nothing stands there or it opens with one of
    /// ``textWords``. Newport is Rhode Island's in a letter to the Secretary, and Wales's in two that aren't
    /// (frus1865p4/d527, d528).
    static func place(inDateline dateline: String, header: String) -> DatelinePlace {
        let dl = dateline.lowercased()
        if dl.contains("washington") || isUSDepartmentDateline(dl) || isConfederateDateline(dl) { return .capital }
        let words = words(ofDateline: dateline)
        let date = words.indices.first {
            HistoricalMonth.number(words[$0]) != nil && !($0 > 0 && words[$0 - 1] == "cape")   // Cape May
        }
        let place = words[..<(date ?? words.endIndex)].filter { !weekdays.contains($0) }
        guard let first = place.first, !textWords.contains(first) else { return .unnamed }
        let isHere = (1...min(5, place.count)).contains {
            unitedStatesPlaces.contains(place.suffix($0).joined(separator: " "))
        }
        if isHere || (place.last == "newport" && secretaryOfStateAddressee(inHeader: header.lowercased())) {
            return .unitedStates
        }
        return .abroad
    }

    /// Whether a letter in a foreign legation's chapter that names no legation is its envoy's, away from Washington
    /// (#2316): one to the Secretary of State from a place in the United States or from none, such as Count
    /// Wydenbruck's from Oakland, Maryland (frus1867p1/d503), or from the road, as Geofroy's from Montreal
    /// (frus1864p3/d291) and Chang Yen Hoon's from Havana (frus1889/d90). Eleven in these chapters are other people's:
    /// six that a U.S. attorney's dateline gives away, and ``otherSendersInLegationChapters``'s five.
    static func isEnvoyAwayFromWashington(header: String, dateline: String) -> Bool {
        let dl = dateline.lowercased(), headerL = header.lowercased()
        guard secretaryOfStateAddressee(inHeader: headerL), !dl.contains("attorney"),
              !otherSendersInLegationChapters.contains(where: { headerL.hasPrefix($0) }) else { return false }
        if ["montreal, canada", "havana"].contains(where: { dl.hasPrefix($0) }) { return true }
        let place = place(inDateline: dateline, header: header)
        return place == .unitedStates || place == .unnamed
    }

    /// How the headers of five letters open whose senders weren't envoys, though their datelines don't show it: two of
    /// the public's (frus1868p1/d204, frus1867p1/d343), one of the U.S. attorney's at New York (frus1863p1/d509), and
    /// two of Santa Anna's, in exile there (frus1866p3/d83, d98).
    private static let otherSendersInLegationChapters = [
        "maria lynch to ", "messrs. conness and ", "mr. smith to ", "señor de santa anna to ",
    ]

    // MARK: A U.S. mission's name

    /// Whether a lower-cased dateline is a U.S. diplomatic mission's: it holds the mission's name as the volumes
    /// usually print it, or opens with one of the forms they print it in otherwise (#2316).
    static func isUSMissionDateline(_ dl: String) -> Bool {
        guard !foreignMissionNames.contains(where: { dl.contains($0) }) else { return false }
        return missionNames.contains { dl.contains($0) } || missionNameVariants.contains { dl.hasPrefix($0) }
    }

    /// A U.S. mission's name as the volumes usually print it, read wherever the dateline holds it.
    private static let missionNames = [
        "legation of the united states", "embassy of the united states", "american legation", "american embassy",
        "united states legation", "u. s. legation", "u.s. legation",
    ]

    /// Other countries' legations whose names hold one of ours: 53 datelines in 18 volumes.
    private static let foreignMissionNames = [
        "legation of the united states of brazil", "legation of the united states of colombia",
        "legation of the united states of venezuela", "mexican legation of the united states",
    ]

    /// The other forms the volumes print a U.S. mission's name in: other styles of it, and misprints (#2316).
    ///
    /// **141 datelines in 47 volumes open with one of these 62 forms, each with only one, and no other dateline
    /// opens with any.** Before, 119 of them were guessed to be a despatch at Possible, 21 had no answer, and one,
    /// Motley's from Vienna, was read as a note from the French legation (frus1865p3/d697).
    ///
    /// Each is read only where it opens the dateline. `Mexican Legation to the United States of America` holds
    /// `legation to the united states`, which opens Adams's from London and Denby's from Peking.
    private static let missionNameVariants = [
        // Other styles.
        "american special embassy", "american, embassy", "american-legation", "embassy of united states",
        "legation des etats unis", "legation of the u s. of america", "legation of the u. s. in central america",
        "legation of the u. s. of america", "legation of united states", "legation to the argentine republic",
        "legation to the united states", "united states embassy", "united states légation", "united-states legation",
        // Misprints.
        "amreican legation", "embassy of the united state,", "embassy of the united statee",
        "embassy of the unted states", "embassy op the united states", "embassy or the united states",
        "emrassy of the united states", "l egation of the united states", "legatici of the united states",
        "legatioin of the united states", "legation gf the united states", "legation o the united states",
        "legation of the ignited states", "legation of the unied states", "legation of the united btates",
        "legation of the united smates", "legation of the united spates", "legation of the united staes",
        "legation of the united stages", "legation of the united state,", "legation of the united state s",
        "legation of the united stated", "legation of the united, states", "legation of the united-states",
        "legation of the united. states", "legation of the united’ states", "legation of the united’states",
        "legation of the unitee states", "legation of the untted states", "legation of the utited states",
        "legation of the. united states", "legation of this united states", "legation of tue united states",
        "legation of. the united states", "legation ofthe united states", "legation on the united states",
        "legation op the united states", "legation or the united states", "legation, of the united states",
        "legationof the united states", "legaton of the united states", "legtion of the united states",
        "ligation of the united states", "united spates legation", "united staites legation",
        "united stated legation", "united states legatinon", "united states. legation",
    ]

    /// The words that make a dateline a legation's or an embassy's, folded.
    private static let legationWords: Set = ["legation", "legations", "legaton", "legacion", "embassy"]

    // MARK: Countries and cities

    /// The countries as datelines name them, each folded and with its geo key: the names ``GeoKeyNormalizer`` reads
    /// in a chapter's title, and what it lacks. Prussia's rolls are Germany's.
    private static let countryNames: [String: String] = {
        var names = [
            "austro": "austria", "brizilian": "brazil", "britannic": "great britain", "chilt": "chile",
            "costa riga": "costa rica", "espana": "spain", "guatemala": "guatemala", "guatemalan": "guatemala",
            "haytien": "haiti", "hungarian": "austria", "most faithful majestys": "portugal", "ottoman": "turkey",
            "turekry": "turkey",
        ]
        for (name, key) in GeoKeyNormalizer.aliases {
            let country = key == "prussia" ? "germany" : key
            names[foldName(name)] = country
            names[key] = country
        }
        return names
    }()

    /// The cities that U.S. missions wrote from, by country, folded, with the volumes' misprints of them.
    private static let citiesByCountry = [
        "argentina": ["buenos ayres", "buenos aires"],
        "austria": ["vienna"],
        "belgium": ["brussels"],
        "bolivia": ["la paz", "cochabamba", "sucre"],
        "brazil": ["rio de janeiro", "rio janeiro", "petropolis"],
        "chile": ["santiago", "valparaiso"],
        "china": ["peking", "pekin", "pelting", "shanghai"],
        "colombia": ["bogota"],
        "costa rica": ["san jose"],
        "cuba": ["habana", "havana"],
        "denmark": ["copenhagen"],
        "ecuador": ["quito"],
        "el salvador": ["san salvador", "san salvadory", "son salvador", "la libertad"],
        "france": ["paris", "versailles"],
        "germany": ["berlin"],
        "great britain": ["london"],
        "greece": ["athens"],
        "guatemala": ["gautemala", "guatqrnola"],
        "haiti": ["port au prince"],
        "hawaii": ["honolulu"],
        "honduras": ["tegucigalpa"],
        "italy": ["rome", "borne", "florence", "turin"],
        "japan": ["yokohama", "yedo", "tokei", "tokio", "tokyo"],
        "korea": ["seoul"],
        "liberia": ["monrovia"],
        "netherlands": ["hague"],
        "nicaragua": ["managua", "mamagua", "managud", "leon", "bluefields"],
        "paraguay": ["asuncion"],
        "persia": ["teheran"],
        "peru": ["lima"],
        "portugal": ["lisbon"],
        "rumania": ["bucharest"],
        "russia": ["petersburg", "petersburgh"],
        "serbia": ["belgrade"],
        "siam": ["bangkok"],
        "spain": ["madrid"],
        "sweden": ["stockholm"],
        "switzerland": ["berne"],
        "turkey": ["constantinople", "therapia"],
        "uruguay": ["montevideo"],
        "venezuela": ["caracas"],
    ]

    /// Every name that places a U.S. mission: a country's, or a city's.
    private static let missionPlaces: [String: String] = {
        var places = countryNames
        for (country, cities) in citiesByCountry {
            for city in cities { places[city] = country }
        }
        return places
    }()

    /// The states whose notes the Archives files with Central America's where they have no roll of their own.
    private static let centralAmericanStates: Set = [
        "costa rica", "el salvador", "guatemala", "honduras", "nicaragua",
    ]

    /// The despatch rolls that hold a U.S. mission's letters, where they aren't filed under its country alone: the
    /// Archives keeps Italy's with the Italian States', the five Central American republics' together, and a minister
    /// who served several countries on the rolls of each.
    private static let despatchGeoKeys = [
        "costa rica": ["costa rica", "central america"], "el salvador": ["el salvador", "central america"],
        "guatemala": ["guatemala", "central america"], "honduras": ["honduras", "central america"],
        "nicaragua": ["nicaragua", "central america"],
        "dominican republic": ["dominican republic", "haiti"], "haiti": ["haiti", "dominican republic"],
        "greece": ["greece", "rumania", "serbia", "montenegro"], "rumania": ["rumania", "serbia", "greece"],
        "serbia": ["serbia", "rumania", "greece"],
        "italy": ["italian states"],
        "norway": ["norway", "sweden"], "sweden": ["sweden", "norway"],
        "panama": ["panama", "colombia"],
        "paraguay": ["paraguay", "uruguay"], "uruguay": ["uruguay", "paraguay"],
    ]

    /// The rolls of the Italian States' despatches that a U.S. mission's own letters are on.
    ///
    /// Two U.S. missions wrote from Italy until 1868, and the Archives files both under the Italian States: the one
    /// at Rome to the Papal States, and the one at Turin and then Florence to Italy. Their rolls overlap by date, so
    /// only the roll's title tells them apart.
    static func italianRolls(_ rolls: [CountryRoll], of mission: DatelineMission) -> [CountryRoll] {
        let isToThePope = mission.isAtRome && rolls.contains { $0.title.hasPrefix("Papal States") }
        return rolls.filter { !$0.title.hasPrefix(isToThePope ? "Italy" : "Papal States") }
    }

    /// The Central American rolls that can hold a letter of a state's: those whose title names the state, and those whose title
    /// names no state (#2358).
    ///
    /// The Archives files the despatches from all five states under Central America, but each roll is one mission's. A minister
    /// served each state until 1873 and one served all five until 1891. After that, one served Guatemala and Honduras, and another
    /// Nicaragua, Costa Rica and El Salvador. A title says whose it is before its dates: `7/Nicaragua/A. B. Dickinson/…`,
    /// `12/Central/America/George Williamson/…`, `38/Central America/Guatemala/and/Honduras/…`. What follows them can name
    /// another (`…/Gautemala, Vol. 6./and/Nicaragua, Vol. 13, Follows`).
    ///
    /// The rolls were matched by date alone until row L187. Of the 869 letters given one, 389 had rolls beside their own that
    /// can't hold them, and 86 had only such rolls: Baker's from Managua in 1896 (frus1896/d357) had Guatemala's. For 85 of them their
    /// own is one of the twelve rolls of this file unit that the Catalog gives no title, which have had their days since row L214.
    static func centralAmericanRolls(_ rolls: [CountryRoll], ofStates geoKeys: [String], index: CentralFilesIndex) -> [CountryRoll] {
        let states = centralAmericanStates.intersection(geoKeys)
        guard !states.isEmpty else { return rolls }
        return rolls.filter { roll in
            guard roll.geoKeys.contains("central america") else { return true }
            let named = Self.states(of: roll, index: index)
            return named.isEmpty || !named.isDisjoint(with: states)
        }
    }

    /// The states whose mission a Central American roll is: those that its title names, before its dates.
    ///
    /// One that the Catalog gives no title is the mission's whose titled roll stands before it on the film. So three of the twelve are
    /// Guatemala's and Honduras's, and nine are Nicaragua's, Costa Rica's and El Salvador's, as the list that gives them their days
    /// has them too (``CountryRoll/datesFrom``).
    private static func states(of roll: CountryRoll, index: CentralFilesIndex) -> Set<String> {
        func place(_ roll: CountryRoll) -> Int { Int(roll.naId) ?? 0 }
        let titled = !roll.isUntitled ? roll : index.series(category: .despatches)?.rolls
            .filter { $0.geoKeys.contains("central america") && !$0.isUntitled && place($0) < place(roll) }
            .max { place($0) < place($1) } ?? roll
        let words = foldName(titled.title).split(separator: " ").map(String.init)
        return centralAmericanStates.intersection(names(in: Array(words.prefix { HistoricalMonth.number($0) == nil }), from: countryNames).map(\.country))
    }

    // MARK: Places in the United States

    /// How a place in the United States ends in the datelines that no mission's name opens, folded: a state, a town
    /// printed without one, or an office here. With Newport, they place 597 letters of the 39,273.
    private static let unitedStatesPlaces: Set = [
        // States.
        "cal", "california", "conn", "fla", "ga", "illinois", "indiana", "la", "long island", "maryland", "mass", "md", "me",
        "minn", "minnesota", "n h", "n j", "n y", "new hampshire", "new jersey", "new york", "ohio", "pa", "r i",
        "texas", "va", "vt", "wash",
        // Towns, and two streets in New York.
        "atlantic city", "bar harbor", "beverly", "boston", "brattle borough", "brazos santiago", "broad street",
        "brooklyn", "catskill station", "chicago", "detroit", "front street", "gloucester", "grand street",
        "harrisburg", "key west", "lenox", "mouse river", "new london", "new orleans", "new york city", "newburyport",
        "north hampton", "oakland", "oyster bay", "philadelphia", "portland", "saint louis", "san francisco",
        "saratoga", "sharon springs", "trenton", "west camp", "west gamp", "cape may",
        // Offices.
        "attorney generals office", "bureau of claims", "collectors office", "harvard university",
        "house of representatives", "senate op the united states",
    ]

    /// The words that open a dateline which names no place: what the text is, or how it came. `th` opens a Masonic
    /// lodge's `24th day of the 3d month, in the year of light 5865` (frus1865p4/d92).
    private static let textWords: Set = [
        "communicated", "concluded", "extract", "handed", "memorandum", "mr", "presented", "received", "telegram",
        "th", "undated",
    ]

    /// The days of the week, which some datelines print before the date.
    private static let weekdays: Set = [
        "sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday",
    ]

    // MARK: Who wrote it, and whom it went to

    /// The foreign envoy who wrote a letter that names no legation, or whom the Department wrote to: whose he was, and whose films
    /// hold his notes and the notes to him (#2358, row L214).
    struct LetterEnvoy: Sendable, Equatable {
        /// The country he represented, as a sentence names it.
        let country: String
        /// The geo keys his notes are looked up by.
        let geoKeys: [String]
        /// Whether the header says it itself (`the Japanese Minister`), rather than give a name that ``envoys`` knows.
        let isNamedByTitle: Bool
    }

    /// The foreign envoy in Washington who wrote a letter to the Department whose dateline names no mission, or `nil` where
    /// neither its header nor ``envoys`` says that one did (#2358).
    ///
    /// Many of an envoy's notes say no more than `Washington, October 17, 1861`, and in summer `Newport`. In his legation's own
    /// chapter the chapter tells whose they are. Elsewhere they had no answer: Lord Lyons's in the chapter on Great Britain
    /// (frus1861/d100), Van Limburg's from Detroit (frus1862/d537) and Pauncefote's among the papers on fur seals
    /// (frus1894app1/d120).
    ///
    /// **A surname isn't enough,** so three things are asked. The letter goes to the Department, from Washington, elsewhere in the
    /// United States or no place it says; its dateline names no other office here; and the writer is one country's envoy that
    /// year, and only one's. The seven letters of `Mr. Herbert` of 1894 to 1896 are the Secretary of the Navy's
    /// (frus1894Nicaragua/d35), and those of the British chargé of that name are of 1888 to 1893 and 1902 to 1903. The Peruvian
    /// minister Garcia's (frus1872p2v1/d266) say whose he is in the header, and `Mr. Smith` of New York (frus1863p1/d509) was
    /// nobody's.
    static func envoy(writing header: String, dateline: String, rollDates: CountrySeriesRollDates?) -> LetterEnvoy? {
        guard let sides = parties(inHeader: header), place(inDateline: dateline, header: header) != .abroad,
              secretaryOfStateAddressee(inHeader: header.lowercased()) || assistantSecretary.contains(where: { sides.addressee.hasPrefix("Mr. \($0)") }),
              classify(header: header, dateline: dateline, chapterCountry: nil).isEmpty
        else { return nil }
        return envoy(sides.sender, dateline: dateline, rollDates: rollDates)
    }

    /// The foreign envoy in Washington whom a letter from the Department went to, or `nil` where neither its header nor ``envoys``
    /// says that it went to one (row L214): `Mr. Seward to Lord Lyons.` (frus1861/d101), `The Secretary of State to the Japanese
    /// Minister.` (frus1905/d908).
    ///
    /// The app offered such a letter as an instruction to our own minister too, and by its chapter's country: Mr. Day's to Sir Julian
    /// Pauncefote of July 1898 (frus1898/d921) had Spain's rolls. Of `Mr. Adams; (same to Mr. Dayton)` the first is read.
    static func envoy(addressedIn header: String, dateline: String, rollDates: CountrySeriesRollDates?) -> LetterEnvoy? {
        parties(inHeader: header).flatMap { sides in
            envoy(String(sides.addressee.prefix { !";([".contains($0) }), dateline: dateline, rollDates: rollDates)
        }
    }

    /// The foreign envoy that one side of a header names, by his title and his country's name, or by a name of ``envoys`` in a year of
    /// his, or `nil`.
    private static func envoy(_ side: String, dateline: String, rollDates: CountrySeriesRollDates?) -> LetterEnvoy? {
        let words = foldName(side).split(separator: " ").map(String.init)
        // `The British Ambassador`, `Mr. Garcia, Peruvian minister`: the header says it. Not `The Siamese Minister of Foreign Affairs`,
        // who is no envoy, nor `Mr. Hauge, late Chargé d'Affaires of Sweden and Norway`, who was one no longer, nor a telegram
        // `received by the Japanese minister from his Government` (frus1904/d415), which he didn't write.
        if let title = words.firstIndex(where: envoyTitles.contains), !words.contains("late"), !words.contains("received"),
           title + 1 == words.count || !["of", "for"].contains(words[title + 1]),
           let country = names(in: Array(words[..<title]), from: countryNames).last?.country {
            return LetterEnvoy(country: envoyCountryNames[country] ?? country.capitalized, geoKeys: withCentralAmerica(country),
                               isNamedByTitle: true)
        }
        guard let day = (rollDates ?? .reading(dateline: dateline, indexed: nil)).span?.from, let year = Int(day.prefix(4)) else { return nil }
        let name = " " + foldName(side.components(separatedBy: ",")[0])
        let found = envoys.filter { $0.years.contains { $0.contains(year) } && name.hasSuffix(" " + $0.name) }
        guard let first = found.first, found.allSatisfy({ $0.geoKey == first.geoKey }) else { return nil }
        return LetterEnvoy(country: first.country, geoKeys: withCentralAmerica(first.geoKey), isNamedByTitle: false)
    }

    /// Whether a letter is printed in the chapter of an envoy's own legation, where the chapter says whose it is.
    static func isInLegationChapter(of envoy: LetterEnvoy, _ sectionPath: [String]) -> Bool {
        sectionPath.contains { title in
            GeoKeyNormalizer.foreignLegationName(inChapterTitle: title) != nil
                && GeoKeyNormalizer.keys(from: title).contains { envoy.geoKeys.contains($0) }
        }
    }

    /// Whether a foreign legation's chapter stands in another country's (row L214): the French legation's in the one on Mexico
    /// (frus1865p3), which holds the papers of ten legations and missions on the French in Mexico, and Denmark's in Korea's
    /// (frus1885), on a treaty.
    static func isLegationInAnotherCountrysChapter(_ sectionPath: [String]) -> Bool {
        guard let at = sectionPath.lastIndex(where: { GeoKeyNormalizer.foreignLegationName(inChapterTitle: $0) != nil }) else { return false }
        let own = GeoKeyNormalizer.keys(from: sectionPath[at])
        return sectionPath[..<at].flatMap(GeoKeyNormalizer.keys).contains { countryNames[foldName($0)] != nil && !own.contains($0) }
    }

    /// How the letters open, less their serials, that the Department sent to someone at home and the volumes print in a foreign
    /// legation's chapter; and whether he was an official, whose letters are in Domestic Letters (row L214).
    ///
    /// The register would take three of these men for ministers of the same surname: Daniel S. Dickinson, the attorney at New York, for
    /// Andrew B. Dickinson in Nicaragua, and General Rousseau, who received Alaska, for Richard H. Rousseau in Honduras.
    static let lettersAtHome: [(opening: String, isToAnOfficial: Bool)] = [
        ("mr. seward to mr. welles", true),                      // the Secretary of the Navy (frus1863p1/d314)
        ("mr. seward to mr. smith", true),                       // the U.S. attorney at New York (frus1863p1/d627)
        ("mr. seward to mr. speed", true),                       // the Attorney General (frus1865p3/d468)
        ("mr. seward to lieutenant general grant", true),        // frus1865p3/d541
        ("mr. seward to mr. dickinson", true),                   // frus1865p3/d542
        ("the secretary of state to clarence a. seward", false), // a lawyer of New York (frus1865p3/d543)
        ("mr. seward to señor de santa anna", false),            // in exile there (frus1866p3/d101)
        ("mr. seward to mr. courtney", true),                    // the U.S. attorney at New York (frus1866p3/d126)
        ("mr. seward to general rousseau", true),                // frus1867p1/d350
        ("mr. seward to getterai grant", true),                  // General, as the scan has it (frus1867p1/d356)
        ("mr. bayard to mr. fairchild", true),                   // the Secretary of the Treasury (frus1888p2/d599)
        ("mr. blaine to the president", false),                  // a report, which has a series of its own (frus1891/d42)
    ]

    /// The Assistant Secretaries of State to whom envoys wrote as they did to the Secretary (`Mr. Assistant Secretary: …`,
    /// frus1876/d249), and whom ``secretaryOfStateAddressee(inHeader:)`` doesn't read, since other men of these names are in the
    /// volumes too. A letter to one of them counts here because its writer is known to be an envoy.
    private static let assistantSecretary = ["Davis", "Cadwalader"]

    /// What makes a sender an envoy, folded, where the country's name comes before it.
    private static let envoyTitles: Set = ["minister", "ambassador", "charge"]

    /// The countries whose name in a sentence isn't their geo key's, for the headers that say whose envoy wrote.
    private static let envoyCountryNames = [
        "austria": "Austria-Hungary", "dominican republic": "the Dominican Republic", "netherlands": "the Netherlands",
    ]

    /// The foreign envoys in Washington whose letters outside their legations' chapters name no legation, by the end of the name the
    /// volumes print, folded, with the years of the notes they print of each (#2358). `Mr. West` is Sir Lionel Sackville West, who
    /// became Lord Sackville in 1888. Two names are here as the volumes misprint them too.
    ///
    /// Read from the notes themselves, in index version 81: each letter these find was read, and its writer signs as that
    /// country's envoy or writes on its behalf. A year here is one in which the volumes print a note of his, or one between two.
    private static let envoys: [(name: String, country: String, geoKey: String, years: [ClosedRange<Int>])] = [
        ("lyons", "Great Britain", "great britain", [1861...1864]),
        ("stuart", "Great Britain", "great britain", [1862...1863]),
        ("burnley", "Great Britain", "great britain", [1864...1865]),
        ("thornton", "Great Britain", "great britain", [1868...1881]),
        ("pakenham", "Great Britain", "great britain", [1871...1871]),
        ("pahenham", "Great Britain", "great britain", [1871...1871]),
        ("watson", "Great Britain", "great britain", [1874...1874]),
        ("drummond", "Great Britain", "great britain", [1879...1881]),
        ("west", "Great Britain", "great britain", [1882...1888]),
        ("sackville", "Great Britain", "great britain", [1888...1888]),
        ("herbert", "Great Britain", "great britain", [1888...1888, 1892...1892, 1902...1903]),
        ("pauncefote", "Great Britain", "great britain", [1889...1902]),
        ("pauneefote", "Great Britain", "great britain", [1889...1902]),
        ("goschen", "Great Britain", "great britain", [1894...1894]),
        ("tower", "Great Britain", "great britain", [1897...1899]),
        ("raikes", "Great Britain", "great britain", [1902...1903]),
        ("berthemy", "France", "france", [1867...1870]),
        ("thiebaut", "France", "france", [1898...1900]),
        ("gerolt", "Prussia", "germany", [1861...1867]),
        ("gerolt", "the North German Union", "germany", [1868...1871]),
        ("arco valley", "Germany", "germany", [1889...1891]),
        ("thielmann", "Germany", "germany", [1895...1897]),
        ("wydenbruck", "Austria", "austria", [1865...1867]),
        ("lederer", "Austria-Hungary", "austria", [1872...1874]),
        ("von callenberg", "Austria-Hungary", "austria", [1901...1901]),
        ("wauters", "Belgium", "belgium", [1901...1901]),
        ("van limburg", "the Netherlands", "netherlands", [1862...1865]),
        ("westenberg", "the Netherlands", "netherlands", [1873...1874]),
        ("van swinderen", "the Netherlands", "netherlands", [1904...1904]),
        ("de wetterstedt", "Sweden and Norway", "sweden", [1865...1865]),
        ("reventlow", "Denmark", "denmark", [1895...1895]),
        ("lardy", "Switzerland", "switzerland", [1901...1901]),
        ("fava", "Italy", "italy", [1885...1900]),
        ("roberts", "Spain", "spain", [1869...1871]),
        ("mantilla", "Spain", "spain", [1875...1878]),
        ("dupuy de lome", "Spain", "spain", [1892...1898]),
        ("polo de barnabe", "Spain", "spain", [1898...1898]),
        ("de arcos", "Spain", "spain", [1899...1901]),
        ("rangabe", "Greece", "greece", [1867...1867]),
        ("aristarchi bey", "Turkey", "turkey", [1874...1882]),
        ("mavroyeni bey", "Turkey", "turkey", [1888...1896]),
        ("shishkin", "Russia", "russia", [1876...1877]),
        ("cantacuzene", "Russia", "russia", [1893...1895]),
        ("cassini", "Russia", "russia", [1898...1904]),
        ("de wollant", "Russia", "russia", [1900...1900]),
        ("nabeshima", "Japan", "japan", [1900...1900]),
        ("takahira", "Japan", "japan", [1900...1904]),
        ("odell", "Hawaii", "hawaii", [1865...1866]),
        ("romero", "Mexico", "mexico", [1861...1868, 1882...1898]),
        ("azpiroz", "Mexico", "mexico", [1900...1904]),
        ("yrisarri", "Guatemala and El Salvador", "guatemala", [1862...1862]),
        ("rodriguez", "the Greater Republic of Central America", "central america", [1896...1897]),
        ("bunau varilla", "Panama", "panama", [1903...1904]),
        ("wos y gil", "the Dominican Republic", "dominican republic", [1894...1898]),
        ("salgar", "Colombia", "colombia", [1865...1867]),
        ("hurtado", "Colombia", "colombia", [1890...1893]),
        ("camacho", "Venezuela", "venezuela", [1881...1881]),
        ("flores", "Ecuador", "ecuador", [1871...1871, 1885...1886]),
        ("garcia", "Peru", "peru", [1865...1868]),
        ("calderon", "Peru", "peru", [1900...1904]),
    ]

    // MARK: Reading the words

    /// A dateline's words, folded, up to its receipt: `(Received at United States embassy at Paris …)` names the
    /// office that forwarded a letter.
    private static func words(ofDateline dateline: String) -> [String] {
        let receipt = dateline.range(of: #"[(\[][^(\[]*\b(?:rec|filed)"#,
                                     options: [.regularExpression, .caseInsensitive])
        let sent = receipt.map { String(dateline[..<$0.lowerBound]) } ?? dateline
        return foldName(sent).split(separator: " ").map(String.init)
    }

    /// The names of a table that a dateline's words hold, in order, each the longest that starts where it does.
    private static func names(in words: [String],
                              from table: [String: String]) -> [(name: String, country: String)] {
        var found: [(name: String, country: String)] = []
        var start = 0
        while start < words.count {
            var length = min(5, words.count - start)
            while length > 0 {
                let name = words[start..<(start + length)].joined(separator: " ")
                if let country = table[name] {
                    found.append((name: name, country: country))
                    break
                }
                length -= 1
            }
            start += max(length, 1)
        }
        return found
    }
}
