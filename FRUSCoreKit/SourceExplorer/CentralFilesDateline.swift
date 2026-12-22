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
            guard let named = names(in: words, from: missionPlaces).first else { return nil }
            return DatelineMission(isUS: true, geoKeys: despatchGeoKeys[named.country] ?? [named.country],
                                   isAtRome: ["rome", "borne"].contains(named.name))
        }
        guard !legationWords.isDisjoint(with: words) else { return nil }
        let countries = names(in: words, from: countryNames).map(\.country)
        let isAtAnotherCapital = names(in: words, from: missionPlaces).contains { countryNames[$0.name] == nil }
        guard !countries.isEmpty,
              !isAtAnotherCapital || secretaryOfStateAddressee(inHeader: header.lowercased()) else { return nil }
        return DatelineMission(isUS: false, geoKeys: countries.flatMap {
            centralAmericanStates.contains($0) ? [$0, "central america"] : [$0]
        }, isAtRome: false)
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
        "central america": ["san jose", "managua", "mamagua", "managud", "leon", "bluefields", "san salvador",
                            "san salvadory", "son salvador", "la libertad", "tegucigalpa", "gautemala", "guatqrnola"],
        "chile": ["santiago", "valparaiso"],
        "china": ["peking", "pekin", "pelting", "shanghai"],
        "colombia": ["bogota"],
        "cuba": ["habana", "havana"],
        "denmark": ["copenhagen"],
        "ecuador": ["quito"],
        "france": ["paris", "versailles"],
        "germany": ["berlin"],
        "great britain": ["london"],
        "greece": ["athens"],
        "haiti": ["port au prince"],
        "hawaii": ["honolulu"],
        "italy": ["rome", "borne", "florence", "turin"],
        "japan": ["yokohama", "yedo", "tokei", "tokio", "tokyo"],
        "korea": ["seoul"],
        "liberia": ["monrovia"],
        "netherlands": ["hague"],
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
        "costa rica": ["central america"], "el salvador": ["central america"], "guatemala": ["central america"],
        "honduras": ["central america"], "nicaragua": ["central america"],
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

    // MARK: Places in the United States

    /// How a place in the United States ends in the datelines that no mission's name opens, folded: a state, a town
    /// printed without one, or an office here. With Newport, they place 596 letters of the 39,273.
    private static let unitedStatesPlaces: Set = [
        // States.
        "cal", "california", "conn", "fla", "illinois", "indiana", "la", "long island", "maryland", "mass", "md", "me",
        "minn", "minnesota", "n h", "n j", "n y", "new hampshire", "new jersey", "new york", "ohio", "pa", "r i",
        "texas", "va", "vt", "wash",
        // Towns, and two streets in New York.
        "atlantic city", "bar harbor", "beverly", "boston", "brattle borough", "brazos santiago", "broad street",
        "brooklyn", "catskill station", "chicago", "detroit", "front street", "gloucester", "grand street",
        "harrisburg", "key west", "lenox", "mouse river", "new london", "new orleans", "new york city", "newburyport",
        "north hampton", "oakland", "oyster bay", "philadelphia", "portland", "saint louis", "san francisco",
        "saratoga", "sharon springs", "trenton", "west camp", "west gamp",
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
