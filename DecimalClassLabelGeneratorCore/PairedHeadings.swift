// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - PairedHeadings

/// The headings that each manual prints under a SECOND country, and the classes it arranges by two (row L209).
///
/// ## What they are
/// A manual writes a number's first country as `**` and its second as `††`, or `##` from 1950: `7**.††15 Boundary questions.
/// Composition of differences.` is the heading of `724.3415`, Bolivia's and Paraguay's. ``DecimalClassLabelRunner`` left them out until
/// row L209, since its table of subjects takes one country before them.
///
/// ## Read from the text for 1910–49, and typed for the later manuals
/// The 1910–49 manual is a born-digital PDF, and its lines are regular, so ``headings(in:ofClass:)`` reads them. The later two are
/// scans whose text layers drop figures and split columns (`.##1:.` for `.##13`), so their tables are typed from the pages,
/// which are named beside each.
///
/// ## Two editions for 1950 to 1959
/// The manual adopted on January 1, 1950, was revised on January 1, 1955, and one schedule covers both. A heading is here where both
/// print it for the same figures, or where one alone uses them. Classes 2 and 6 kept theirs but for `221` and `92`, which mean other
/// things in the revision. Class 4, trade, was renumbered: `31` was trade agreements and became free entry for officials. So few of
/// its headings are here, and a number under another names its two countries and no subject.
///
/// ## The words are the manual's, but for the ones the owner shortened
/// ``shortened`` has those that the owner approved in the app's names (answer 1057), with the printed form of each. What a manual
/// prints after a heading, in parentheses or as a list of what goes there, is left out of the typed ones.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209)
enum PairedHeadings {

    // MARK: What the two countries are

    /// The classes a schedule arranges by two countries that don't stand alike, with what the two are to each other. A class of political
    /// relations, where they do, is in the schedule's `relationsClasses`.
    ///
    /// - Parameter id: The schedule's id.
    /// - Returns: The class digit → `"trade"`, `"protection"`, `"claims"` or `"extradition"`, which FRUSCoreKit's
    ///   `DecimalClassLabelTable.CountryRoles` reads.
    static func classes(for id: String) -> [String: String] {
        id == "1910-1949"
            ? ["2": "extradition", "3": "protection", "4": "claims", "6": "trade"]
            : ["2": "protection", "4": "trade"]
    }

    /// The numbers to which the 1910–49 manual gives a heading of their own under `710`, the relations of the American states, and
    /// `713`, those of the Central American ones (its page 47).
    static func ownHeadings(for id: String) -> [String: String] {
        id == "1910-1949"
            ? ["710.001": "Pan American Union", "713.001": "Central American Court of Justice at Cartago"] : [:]
    }

    // MARK: The headings

    /// How many headings each class of the 1910–49 manual gives, as counted on its pages: a parse that finds fewer is refused.
    static let floors = ["3": 34, "6": 52, "7": 50]

    /// A schedule's headings under a second country.
    ///
    /// - Parameters:
    ///   - id: The schedule's id.
    ///   - text: The manual's text, read for 1910–49 alone.
    /// - Returns: The class digit → (the figures after the second country → the heading, as the app shows it).
    static func headings(for id: String, in text: String) -> [String: [String: String]] {
        switch id {
        case "1910-1949":
            var out = floors.keys.reduce(into: [:]) { $0[$1] = headings(in: text, ofClass: $1) }
            // `711.42131`, permission for naval vessels to enter the Great Lakes: the manual names the number under `††13`, the limitation
            // of armaments, and nowhere else.
            let armaments = out["7"]?["13"]
            out["7"]?["131"] = armaments
            return out
        case "1950-1959": return ["2": protection1950, "4": trade1950, "6": relations1950]
        default: return ["2": protection1960, "4": trade1960, "6": relations1960]
        }
    }

    /// The headings that one class of the 1910–49 manual prints under a second country.
    ///
    /// A line that gives one begins with the class or with its point, and with `††` and the figures: `7**.††1 Political.`, `.††11 War. …`
    /// and, on the pages of classes 3 and 6, `. ††11 Abduction and kidnapping.` One that only mentions a number begins with a word ("For
    /// export embargo, see 6**.††9."). A heading that runs past its line goes on in lower case. The first line for a number is its heading.
    ///
    /// - Parameters:
    ///   - text: The whole manual.
    ///   - digit: The class.
    /// - Returns: The figures, with a lower-case letter where they have one → the heading.
    static func headings(in text: String, ofClass digit: String) -> [String: String] {
        guard let body = DecimalClassLabelRunner.classBody(text, ofClass: digit),
              let entry = try? NSRegularExpression(pattern: #"^(?:"# + digit + #"\*\*)?\.{0,2}\s?††\s?(\d+[A-Za-z]?)\s+(\S.*)$"#)
        else { return [:] }
        let lines = body.split(separator: "\n", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
        var out: [String: String] = [:]
        for (index, line) in lines.enumerated() {
            guard let match = entry.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
                  let figures = Range(match.range(at: 1), in: line).map({ line[$0].lowercased() }), out[figures] == nil,
                  var heading = Range(match.range(at: 2), in: line).map({ String(line[$0]) }) else { continue }
            var next = index + 1
            while !heading.hasSuffix("."), next < lines.count, lines[next].first?.isLowercase == true {
                heading += " " + lines[next]
                next += 1
            }
            // `.††62 Patents. Discontinued, 1920. See 8**.541††, et seq.`
            if let note = heading.range(of: " Discontinued") { heading = String(heading[..<note.lowerBound]) }
            while heading.hasSuffix(".") { heading.removeLast() }
            out[figures] = shortened[heading] ?? heading
        }
        return out
    }

    /// The 1910–49 manual's headings that the app shortens: the printed form → the shown one. The owner approved those that a file shows
    /// (answer 1057). The others name `**` and `††`, which mean nothing outside the manual, or run on into a list.
    static let shortened: [String: String] = [
        // Class 7, page 48.
        "Cession of territory; disputed sovereignty over noncontiguous territory": "Cession of territory",
        // Class 3, pages 38 and 39. The first one's estates are on lines of their own beneath it.
        "Death in country ** of nationals of country ††": "Death. Estates and their settlement",
        "Rights of property and engagement in trade, as jeopardized by acts of unofficial person":
            "Rights of property and engagement in trade",
        "Rights of property and engagement in trade, as jeopardized by acts of officials":
            "Rights of property and engagement in trade",
        "Philanthropic institutions maintained in country ** by nationals of country ††": "Philanthropic institutions",
        "Relief from obligations of military or naval service or taxation in connection therewith in country of former allegiance ** by nationals of country ††":
            "Relief from obligations of military or naval service",
        "Fraudulent enterprises carried on in country ** to the detriment of nationals of country ††": "Fraudulent enterprises",
        // Class 6, pages 43 to 45. The last two are what answers 708 and 934 call the same headings under `400`.
        "Billing of goods (as f.o.b, c.i.f.)": "Billing of goods",
        "Customs laws and regulations. Customs administration": "Customs laws and regulations",
        "Preparation of invoices. Description of goods. Market value": "Preparation of invoices",
        "Free entry granted by country ** to officers, ect., of country ††": "Free entry granted to officers",
        "Illegal entry of merchandise into country ** without fraudulent intent": "Illegal entry of merchandise",
        "Smuggling of merchandise into country **": "Smuggling of merchandise",
        "Regulations governing commercial travelers. Conventions, arrangements, ect": "Regulations governing commercial travelers",
        "Commercial relations. Commercial treaties, conventions, commercial and trade agreements": "Commercial treaties and trade agreements",
        "Regulation of importation of meat and live animals into country ** from country ††; prevalence in latter country of diseases of animals":
            "Regulation of importation of meat and live animals",
        "Other administrative measures affecting import trade": "Import controls",
        "Other administrative measures affecting export trade": "Export controls",
    ]

    // MARK: 1950 to 1959

    /// Class 2, protection of interests: the 1950 manual's page 19 and the 1955 revision's 21. The owner shortened `11`, `22` and `41`.
    private static let protection1950 = [
        "1": "Protection of the person against official acts", "11": "Arrest and imprisonment", "12": "Asylum. Right of asylum",
        "13": "Assault. Homicide", "14": "Compulsory military service. Relief", "15": "Extradition",
        "2": "Protection of the person against unofficial acts", "21": "Abduction and kidnaping", "22": "Welfare and whereabouts",
        "23": "Blackmail. Slander. Libel",
        "3": "Death. Removal of remains. Estates. Settlement of estates. Guardianship of minor children",
        "4": "Protection of property against official acts", "41": "Sequestration. Expropriation. Claims", "42": "Robbery by officials",
        "5": "Protection of property against unofficial acts",
        "51": "Recovery of lost or stolen property. Recovery of debt. Recovery of money deposited in banks",
        "52": "Other litigation or controversy between private parties. Fraudulent schemes or enterprises. Swindling schemes",
        "6": "Extraterritorial jurisdiction",
    ]

    /// Class 4, trade: what the 1950 manual's pages 25 to 28 and the 1955 revision's 29 to 31 give the same figures. `6`, `7`, `8`
    /// and `9` are the exporter's and the importer's measures, which `400.**` has too, in the words of answers 934 and 957.
    private static let trade1950 = [
        "1": "General conditions affecting trade", "11": "Government attitude of importing country",
        "15": "Government attitude of exporting country", "16": "Attitude of the trade in exporting country",
        "17": "Commercial methods of exporting country", "2": "Customs laws and regulations", "22": "Ports of entry",
        "6": "Import controls", "7": "Export duties and subsidies", "8": "Arms traffic", "9": "Export controls",
    ]

    /// Class 6, political relations: the 1950 manual's page 31 and the 1955 revision's 35 and 36. The owner shortened `13`, `21`, `231`,
    /// `31` and `322`. The revision alone has `222`, `33`, `331`, `34`, `921` and `97`.
    private static let relations1950 = [
        "01": "International law", "1": "Peace. Friendship. Alliance. Non-aggression", "11": "Arbitration. Conciliation",
        "12": "Limitation of arms", "13": "Transfer of territory", "2": "War. Hostilities", "21": "Neutrality",
        "22": "Neutral commerce. Blockade", "222": "Proclaimed lists. Blacklists; trading with the enemy by neutrals",
        "23": "Enemy property", "231": "Blocked funds", "232": "Real property. Real estate", "233": "Patents. Trademarks. Copyrights",
        "24": "Prisoners of war", "241": "U.S. military and naval personnel taken prisoner by the enemy",
        "25": "Civil prisoners. Enemy aliens", "251": "U.S. civilians interned by the enemy",
        "26": "Illegal and inhuman warfare. War crimes", "27": "Hospital ships", "28": "Military and naval observers",
        "29": "Armistice. Mediation. Termination of war", "3": "Boundary questions", "31": "Land boundary", "311": "Boundary commission",
        "32": "Water boundary", "321": "Navigation on international boundary waters", "322": "Diversion of international waters",
        "323": "Improvement of international waterways", "33": "Air Boundary", "331": "Air Pollution", "34": "Public Health Problems",
        "4": "Treaties of Commerce and Navigation", "41": "Consular functions", "5": "Naturalization and Immigration", "6": "Fisheries",
        "61": "Fisheries Commission", "7": "Fur Seals", "8": "Whaling", "9": "Other relations; other bilateral treaties",
        "91": "Extradition treaties", "921": "Double taxation", "93": "Postal treaties and conventions", "94": "Air Navigation Treaties",
        "95": "Literary, artistic and industrial property", "96": "Military Service Treaties", "97": "Peaceful uses of atomic energy",
    ]

    // MARK: 1960 to 1963

    /// Class 2, protection of interests: the handbook's page 23.
    private static let protection1960 = protection1950.merging([
        "13": "Assault", "52": "Fraudulent schemes or enterprises. Swindling schemes",
        "53": "Other litigation or controversy between private parties",
    ]) { $1 }

    /// Class 4, trade: the headings of the handbook's pages 33 to 35 that a file cites, and the ones they stand under.
    private static let trade1960 = [
        "1": "General conditions affecting trade", "17": "Commercial methods of exporting country", "2": "Customs laws and regulations",
        "41": "Trade relations", "6": "Import controls", "7": "Export duties and subsidies", "8": "Arms traffic", "9": "Export controls",
    ]

    /// Class 6, political relations: the handbook's pages 39 and 40.
    private static let relations1960 = [
        "01": "International law", "1": "Peace. Friendship. Alliance. Non-aggression", "11": "Arbitration. Conciliation",
        "12": "Limitation of arms", "121": "Inspection for controlled disarmament", "13": "Transfer of territory", "2": "War. Hostilities",
        "21": "Neutrality", "22": "Neutral commerce. Blockade",
        "221": "Arming. Armed Guards. Convoy. Attacks on neutral merchant ships and planes",
        "222": "Proclaimed lists. Blacklists; trading with the enemy by neutrals", "23": "Enemy property", "231": "Blocked funds",
        "232": "Real property. Real estate", "233": "Patents. Trademarks. Copyrights", "24": "Prisoners of war",
        "241": "U.S. military and naval personnel taken prisoner by the enemy", "25": "Civil prisoners. Enemy aliens",
        "251": "U.S. civilians interned by the enemy", "26": "Illegal and inhuman warfare. War crimes", "27": "Hospital ships",
        "28": "Military and naval observers", "29": "Armistice. Mediation. Termination of war", "3": "Boundary questions",
        "31": "Land boundary", "311": "Boundary commission", "32": "Water boundary", "321": "Navigation on international boundary waters",
        "322": "Diversion of international waters", "323": "Improvement of international waterways", "33": "Air Boundary",
        "331": "Air Pollution", "34": "Public Health Problems", "4": "Economic treaties and agreements",
        "41": "Trade agreements, treaties and conventions", "42": "Treaties of Friendship, Commerce and Navigation",
        "421": "Consular Functions", "43": "Financial Treaties and Agreements", "431": "Double Taxation",
        "44": "Literary, artistic and industrial property, copyrights and patents", "45": "Peaceful uses of atomic energy",
        "46": "Fisheries", "461": "Fisheries Commission", "47": "Fur Seals", "48": "Whaling", "5": "Cultural Treaties and Agreements",
        "6": "Naturalization and Immigration", "7": "Military and Defense Agreements", "71": "Military Service Treaties",
        "8": "Extradition Treaties",
    ]
}
