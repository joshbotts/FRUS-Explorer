// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - DecimalFileNameTests

/// What a central file is called where its number gives two countries, a World War, a claim, an extradition or a protection (row L209).
///
/// The files in the lists are real ones, each over the years of the volumes that cite it, or over one manual's part of them where
/// they reach two. The names are the ones the owner read (answers 971, 976, 1051 and 1053 to 1057).
///
/// Version history:
///   1.0 — 2026-12-31 (row L209): initial implementation
///   1.1 — 2026-12-31 (row L215): the files whose years reach two manuals, and the figures of the series, as `file(_:citedIn:)` names them
@Suite("Archival analytics — central files on two countries, a war, or a claim (L209)")
struct DecimalFileNameTests {

    /// A file, the years it is cited in, and what it is called.
    typealias File = (key: String, years: ClosedRange<Int>, reads: String)

    private static let twoCountries: [File] = [
        ("724.3415", 1914...1935, "Bolivia and Paraguay — Boundary questions. Composition of differences"),
        ("723.2515", 1913...1929, "Peru and Chile — Boundary questions. Composition of differences"),
        ("711.654", 1914...1933, "United States and Italy — Naturalization"),
        // A letter is the country's where a figure follows it, and a word's where it doesn't.
        ("711.60D4", 1929...1939, "United States and Finland — Naturalization"), ("793.94Commission", 1931...1941, "China and Japan"),
        // The manual names this one number under the limitation of armaments: naval vessels on the Great Lakes.
        ("711.42131", 1923...1923, "United States and Canada — Limitation of armaments"),
        // Trade: into the first country, from the second.
        ("611.4131", 1934...1947, "United States and Great Britain — Commercial treaties and trade agreements"),
        ("660C.11212", 1931...1931, "Poland and United States — Preparation of invoices"),
        // From 1950 political relations are class 6, and trade is class 4.
        ("690B.9321", 1951...1957, "Burma and China — Neutrality"),
        ("684A.85322", 1952...1959, "Israel and Jordan — Diversion of international waters"),
        ("611.5897", 1955...1957, "United States and Sweden — Peaceful uses of atomic energy"),
        ("460.509", 1950...1959, "Eastern Continental Europe and Western Continental Europe — Export controls"),
        // The manual of the 1950s has two editions, which number this subject differently (row L215).
        ("411.9631", 1952...1954, "United States and Philippines — Trade relations"),
        ("411.9641", 1955...1957, "United States and Philippines — Trade relations"),
    ]

    private static let theWorld: [File] = [
        ("793.003", 1919...1947, "China and The World — Extraterritoriality"),
        ("740.0011", 1925...1944, "Europe and The World — War. Peace. Friendship. Alliance. Non-aggression"),
        ("711.00111", 1933...1949, "United States and The World — Neutrality"),
        ("693.002", 1931...1949, "China and The World — Customs laws and regulations"),
        ("694.001", 1950...1954, "Japan and The World — Peace. Friendship. Alliance. Non-aggression"),
        ("411.003", 1950...1954, "United States and The World — Import tariff"),
        // Both are 00, and it's said once.
        ("600.0012", 1951...1959, "The World — Limitation of arms"), ("600.0031", 1936...1937, "The World — Commercial treaties and trade agreements"),
        ("700.00116", 1923...1941, "The World — Illegal and inhumane warfare"),
        // One country's exports, a heading of its own: the exporter alone, as under `400` from 1950 (answers 708 and 934).
        ("600.119", 1914...1949, "United States — Export controls"), ("600.127", 1921...1922, "Mexico — Export tariff"),
        // Its import trade from every country is one too.
        ("641.00", 1915...1915, "Great Britain — Import trade"), ("411.00", 1958...1959, "United States"),
        // A head of 00 names no second country, with a subject as without (answer 710).
        ("600.12", 1958...1959, "The World"),
    ]

    private static let theWars: [File] = [
        ("763.72", 1914...1920, "World War I"), ("763.72119", 1914...1932, "World War I — Termination of war"),
        ("763.72119P43", 1919...1919, "World War I — Termination of war"), ("763.72112A", 1917...1918, "World War I — United States list of contraband and trading with enemy list"),
        ("740.0011-EW", 1933...1949, "World War II in Europe"), ("740.0011-PW", 1936...1949, "World War II in the Pacific"),
        ("740.00119", 1943...1949, "World War II — Termination of war"),
        ("740.00119-EW", 1939...1949, "World War II in Europe — Termination of war"),
        ("740.00111A", 1939...1941, "World War II — Neutrality"),
        ("740.00119-EAC", 1943...1945, "World War II — European Advisory Commission"),
        ("740.00111-AR", 1939...1941, "World War II — Neutrality: American republics"),
        ("740.00119-FEAC", 1945...1949, "World War II — Far Eastern Advisory Commission"),
        ("740.00111-ARNC", 1940...1941, "World War II — Inter-American Neutrality Committee"),
        ("740.00119-ACI", 1943...1946, "World War II — Advisory Council for Italy"),
        ("740.00119-MPC", 1943...1943, "World War II — Military-Political Commission"),
        ("740.0011-LCC", 1944...1944, "World War II — London Political Warfare Coordinating Committee"),
        // Misprinted numbers that have the war's initials: 740.00119 EAC, 740.0011 PW.
        ("740.019-EAC", 1945...1945, "World War II — European Advisory Commission"), ("740.0911-PW", 1942...1942, "World War II in the Pacific"),
    ]

    private static let whose: [File] = [
        // Protection in the first country, of the second's interests.
        ("312.52", 1913...1915, "Protection of Spanish interests in Mexico"),
        ("393.1163", 1926...1949, "Protection of American interests in China — Missions"),
        ("361.1121", 1927...1948, "Protection of American interests in the Soviet Union — Arrest. Bail. Clemency. Imprisonment. Pardon"),
        ("300.115", 1914...1940, "Protection of American interests in The World — Rights of property and engagement in trade"),
        ("393.0015", 1939...1949, "Protection of interests of The World in China — Welfare. Whereabouts. Financial assistance"),
        ("312.12", 1914...1915, "Protection of Mexican interests in Mexico"),
        // The slash of `312.52/611` is lost, and 611 is no heading.
        ("312.52611", 1915...1915, "Protection of Spanish interests in Mexico"),
        // From 1950 protection is class 2.
        ("249.1111", 1951...1954, "Protection of American interests in Czechoslovakia — Arrest and imprisonment"),
        ("211.9741", 1961...1963, "Protection of interests of Malaya in the United States — Sequestration. Expropriation. Claims"),
        // A claim against the first country, by the second, or of both against each other where the smaller number is first.
        ("493.11", 1912...1944, "American claims against China"), ("417.00", 1911...1934, "Claims against Nicaragua by The World"),
        ("462.00R296", 1922...1937, "Claims against Germany by The World — Reparations"), ("411.12", 1921...1938, "United States and Mexico — Claims"),
        // A letter and a figure after 11 are one case's mark, and not the Virgin Islands (11g).
        ("422.11G93", 1912...1936, "American claims against Ecuador"),
        // A request to the first country, or the treaty between the two; a mark makes it one person's case.
        ("251.11", 1933...1934, "Extradition from France to the United States"), ("211.65", 1934...1934, "United States and Italy — Extradition"),
        ("211.65C38", 1910...1917, "Extradition from the United States to Italy"),
    ]

    @Test("Each file reads as the owner approved it", arguments: [
        ("two countries and a subject", twoCountries), ("The World", theWorld), ("the World Wars", theWars), ("whose claim or protection", whose),
    ])
    func names(kind: String, files: [File]) throws {
        let table = try #require(DecimalClassLabelStore.shared)
        for file in files {
            #expect(table.gloss(for: file.key, coveringYears: file.years) == file.reads, "\(kind): \(file.key) over \(file.years)")
        }
    }

    @Test("Where a file's years reach two manuals it reads the subject both print, or both countries, or the one they share")
    func acrossTwoManuals() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        // Trade to 1949 and political relations after it, between the same two.
        #expect(table.gloss(for: "611.61", coveringYears: 1941...1963) == "United States and Union of Soviet Socialist Republics")
        #expect(table.gloss(for: "411.4841", coveringYears: 1955...1963) == "United States and Poland — Trade relations")
        #expect(table.gloss(for: "411.4831", coveringYears: 1950...1959) == "United States and Poland", "trade relations, and then the entry of goods")
        #expect(table.gloss(for: "440.119", coveringYears: 1955...1963) == "Europe and United States — Export controls")
        // 56d is Indonesia's until 1959, and the Netherlands' 56 with a d after it from 1960: the first reads it all (row L215).
        #expect(table.gloss(for: "611.56D", coveringYears: 1955...1963) == "United States and Indonesia")
        // Vietnam's number was 51k from 1960, and the tables of both decades say so for the files that cross that year.
        #expect(table.gloss(for: "751K.00", coveringYears: 1955...1962) == "Vietnam — Political affairs")
        // The 1950s' manual has the number for France's Pacific islands, which no file cited by it is about. So it isn't said to name them (row L214).
        #expect(table.alternates(for: "751K.00", coveringYears: 1955...1962).isEmpty)
        #expect(table.gloss(for: "751K.13", coveringYears: 1958...1958) == "Vietnam — Cabinet. Ministry")
        #expect(table.alternates(for: "751K.13", coveringYears: 1958...1958).isEmpty)
        #expect(table.gloss(for: "611.51K", coveringYears: 1958...1962) == "United States and Vietnam")
        // Claims to 1949, and trade after: the first country is the one it was against, and then the one that imports.
        #expect(table.gloss(for: "493.94", coveringYears: 1945...1955) == "China")
    }

    @Test("710 and 713 keep the headings the manual gives them, and what follows them is a second country only as their own number again")
    func regionsWithHeadingsOfTheirOwn() throws {
        let table = try #require(DecimalClassLabelStore.shared), years = 1910...1949
        #expect(table.gloss(for: "710.001", coveringYears: years) == "Pan American Union")
        #expect(table.gloss(for: "713.001", coveringYears: years) == "Central American Court of Justice at Cartago")
        #expect(table.gloss(for: "713.1311", coveringYears: years) == "Central America — War. Peace. Friendship. Alliance. Non-aggression")
        #expect(table.gloss(for: "710.1012", coveringYears: years) == "America. Pan-America — Arbitration. Conciliation")
        #expect(table.gloss(for: "710.62115", coveringYears: years) == "America. Pan-America", "not Germany's civil prisoners")
        #expect(table.gloss(for: "710.11", coveringYears: years) == "America. Pan-America and United States")
    }

    @Test("A country printed twice is said once in relations and trade, and a number that says nothing of whose has no name")
    func oneCountryAndNone() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        #expect(table.gloss(for: "794.94", coveringYears: 1931...1941) == "Japan", "it read Japan and Japan")
        #expect(table.gloss(for: "661.61", coveringYears: 1950...1950) == "Union of Soviet Socialist Republics")
        for key in ["312", "411", "211"] { #expect(table.gloss(for: key, coveringYears: 1910...1949) == nil, "\(key) has no point") }
        #expect(table.gloss(for: "230", coveringYears: 1961...1963) == nil)
        #expect(table.gloss(for: "712", coveringYears: 1910...1949) == "Mexico", "in a class that says no more, a head is its country's")
        // No file has such a number: a head of 00 and a second country, with a subject (answer 710).
        #expect(table.gloss(for: "600.4111", coveringYears: 1950...1959) == "The World — Arbitration. Conciliation")
    }

    @Test("A World War's file lists no other places, and any other file those of its first country, or of the exporter")
    func otherPlaces() throws {
        let table = try #require(DecimalClassLabelStore.shared), years = 1910...1949
        #expect(table.gloss(for: "863.00", coveringYears: years)?.hasPrefix("Austria") == true
                && table.alternates(for: "863.00", coveringYears: years) == ["Austria-Hungary"], "precondition: 63 is two places'")
        #expect(table.alternates(for: "763.72", coveringYears: years).isEmpty)
        #expect(table.alternates(for: "763.72119", coveringYears: years).isEmpty)
        #expect(table.alternates(for: "251.11", coveringYears: years) == ["Corsica"], "France's number is Corsica's too")
        #expect(table.alternates(for: "600.119", coveringYears: years).isEmpty, "00 is also the Universe, and the file is the United States'")
    }

    /// The three lists came with row L209. A table without them, as every one before it was, and as another host may still hold, reads as it did.
    @Test("A table made before the lists reads as it did")
    func anOlderTable() throws {
        let table = try JSONDecoder().decode(DecimalClassLabelTable.self, from: Data("""
        {"schemaVersion": 2, "generated": "2026-12-28", "provenance": "test", "schedules": [
          {"id": "1910-1949", "startYear": 1910, "endYear": 1949, "source": "test", "classes": {"7": "Political Relations of States"},
           "relationsClasses": ["7"], "countryArrangedClasses": ["6", "7", "8"], "subjectHeads": [],
           "countries": {"00": "World, The", "12": "Mexico", "24": "Bolivia", "34": "Paraguay", "40": "Europe", "52": "Spain", "63": "Austria", "72": "Serbia"},
           "countryAlternates": {"63": ["Austria-Hungary"]}, "subjects": {}}]}
        """.utf8))
        let years = 1910...1949
        #expect(table.gloss(for: "724.3415", coveringYears: years) == "Bolivia")
        #expect(table.gloss(for: "724.34", coveringYears: years) == "Bolivia and Paraguay")
        #expect(table.gloss(for: "763.72", coveringYears: years) == "Austria and Serbia")
        #expect(table.alternates(for: "763.72", coveringYears: years) == ["Austria-Hungary"])
        #expect(table.gloss(for: "740.00119", coveringYears: years) == "Europe")
        #expect(table.gloss(for: "312.52", coveringYears: years) == nil)
        #expect(table.file("763.72", citedIn: FileYears(years)).searchNames.isEmpty)
    }

    // MARK: The words

    @Test("Each adjective is of a country the table names, and a phrase gives each country the article it takes")
    func adjectivesAndArticles() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        let countries = Set(table.schedules.flatMap { $0.countries.values.map(DecimalClassLabelTable.readable) })
        let unknown = DecimalClassLabelTable.adjectives.keys.filter { !countries.contains($0) }
        #expect(DecimalClassLabelTable.adjectives.count == 39 && unknown.isEmpty, "no country is called \(unknown.sorted())")
        let phrased = ["United States": "the United States", "Union of Soviet Socialist Republics": "the Soviet Union",
                       "Federal Republic of Germany": "the Federal Republic of Germany", "Ryukyu Islands": "the Ryukyu Islands",
                       "Netherlands": "the Netherlands", "Dominican Republic": "the Dominican Republic", "Near East": "the Near East",
                       "Azores": "the Azores", "French Zone of Morocco": "the French Zone of Morocco", "Republic of the Congo": "the Republic of the Congo",
                       "Mexico": "Mexico", "The World": "The World", "Germany": "Germany", "Korea": "Korea"]
        for (name, phrase) in phrased { #expect(DecimalClassLabelTable.inPhrase(name) == phrase) }
    }

    @Test("Every heading after a second country can be shown: it names no placeholder of the manual's and ends in no mark")
    func headingsCanBeShown() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        let counts = table.schedules.map { schedule in (schedule.pairSubjects ?? [:]).mapValues(\.count) }
        #expect(counts == [["3": 34, "6": 52, "7": 50], ["2": 18, "4": 15, "6": 46], ["2": 19, "4": 12, "6": 50]])
        // And what each half of the 1950s has alone.
        #expect(table.schedules[1].editions?.map { $0.pairSubjects.mapValues(\.count) } == [["4": 5, "6": 1], ["4": 4, "6": 1]])
        for schedule in table.schedules {
            for (digit, headings) in schedule.pairSubjects ?? [:] {
                for (figures, heading) in headings {
                    #expect(!heading.contains("*") && !heading.contains("†") && !heading.contains("#") && heading.first?.isUppercase == true
                            && !heading.hasSuffix(".") && !heading.hasSuffix(","), "\(schedule.id), class \(digit), \(figures): \(heading)")
                }
            }
        }
    }

    // MARK: Over the whole series

    /// Every decimal file *FRUS* cites, named over the years of the volumes that cite it, as Flows names them.
    private static func everyFile() throws -> [(key: String, name: String?, documents: Int)] {
        let usage = try #require(CollectionUsageIndexStore.shared), labels = try #require(DecimalClassLabelStore.shared)
        let names = CentralFileNames(usage: usage, coverage: ArchivalVolumeCoverage.map(from: try testManifestEntries()),
                                     labels: labels, subjectNumericLabels: nil)
        return usage.classKeys.filter { $0.first?.isNumber == true }.map { key in
            (key, names.file(key).name, usage.documentsByVolume(forClassKey: key).values.reduce(0, +))
        }
    }

    /// The figures are a model's of the rule, in another language, which gave each of the 9,158 files the same name as this code but for four
    /// (`~/Library/Caches/FRUS-Explorer/l209/rule/`). Row L215's are this code's own, over names that the owner read: 511 more files have
    /// one, and the documents of a second reader's count (`l215/tools/rules.py`).
    @Test("Over the series, 7,739 of the 9,158 decimal files have a name, and each kind has the number it should")
    func theSeriesIsNamed() throws {
        let files = try Self.everyFile()
        #expect(files.count == 9_158)
        let named = files.compactMap { file in file.name.map { (key: file.key, name: $0, documents: file.documents) } }
        #expect(named.count == 7_739 && named.reduce(0) { $0 + $1.documents } == 171_544)
        func kind(_ matches: (String) -> Bool) -> [Int] {
            let found = named.filter { matches($0.name) }
            return [found.count, found.reduce(0) { $0 + $1.documents }]
        }
        #expect(kind { $0.hasPrefix("World War") } == [107, 19_892])
        #expect(kind { $0.hasPrefix("Protection of ") } == [420, 6_525])
        #expect(kind { $0.contains(" claims against ") || $0.hasPrefix("Claims against ") } == [97, 2_659])
        #expect(kind { $0.hasSuffix(" — Claims") } == [7, 226])
        #expect(kind { $0.hasPrefix("Extradition from ") } == [21, 135])
        #expect(kind { $0.hasSuffix(" — Extradition") } == [22, 114])
        #expect(kind { $0.hasSuffix(" — Reparations") } == [15, 909])
        // The kinds that row L215 added.
        #expect(kind { $0.hasPrefix("International conferences") || $0.hasPrefix("International economic conferences") } == [40, 1_714])
        #expect(kind { $0.hasPrefix("United Nations") } == [56, 2_475])
        #expect(kind { $0.contains(" — Bases") } == [57, 467])
        #expect(kind { $0.hasSuffix(" — Mutual Security Program") } == [85, 1_435])
        // The plain file of the 1920s and 1930s keeps the manual's heading (answer 976).
        #expect(named.first { $0.key == "740.0011" }?.name == "Europe and The World — War. Peace. Friendship. Alliance. Non-aggression")
    }

    // MARK: Finding a file

    @Test("A search finds a World War's file by what FRUS prints for it, and a claim or a protection by either country's name")
    func searching() throws {
        let usage = try #require(CollectionUsageIndexStore.shared), labels = try #require(DecimalClassLabelStore.shared)
        let index = try #require(ProvenanceFlowIndexStore.shared)
        let names = CentralFileNames(usage: usage, coverage: ArchivalVolumeCoverage.map(from: try testManifestEntries()),
                                     labels: labels, subjectNumericLabels: nil)
        let choices = ArchivalFlowsData.fileChoices(index: index, names: names)
        func found(_ query: String, _ key: String) -> String? {
            ArchivalFlowChoice.matching(query, among: choices).first { $0.file?.key == key }.map { $0.foundBy ?? "by its name" }
        }
        #expect(found("European War 1939", "740.0011-EW") == "European War 1939")
        #expect(found("european war", "763.72") == "European War")
        #expect(found("world war i", "763.72") == "by its name")
        #expect(found("serbia", "763.72119") == "Austria and Serbia")
        #expect(found("austria-hungary", "763.72") == "Austria-Hungary", "as it did before the file went by the war")
        // The manual's names for these two have every word of what FRUS prints, so a search for that finds them by name. With no space
        // typed, only FRUS's own form has the letters in a row.
        #expect(found("Far Eastern Commission", "740.00119-FEAC") == "by its name")
        #expect(found("political-military", "740.00119-MPC") == "by its name")
        #expect(found("fareasterncommission", "740.00119-FEAC") == "Far Eastern Commission")
        #expect(found("spain", "312.52") == "Mexico and Spain", "its name has Spanish interests")
        #expect(found("mexico", "312.52") == "by its name")
        #expect(found("paraguay", "724.3415") == "by its name")
        // "Also names" is for places alone.
        #expect(names.file("763.72").otherNames.isEmpty && names.file("312.52").otherNames.isEmpty)
        #expect(names.file("312.52").countryNumber == nil && names.file("861.77").countryNumber == "61")
    }

    /// The filing manuals print *Roumania* and *Rumania*, and a name had both until row L214 (the owner's answer 1103). It has the one that the
    /// volumes' headings of those years print, and a reader may type the other, or today's.
    @Test("Seven countries go by the spelling FRUS prints, and Libya and the Soviet Union by the names it uses, and a search takes the others (L214, L215)")
    func otherSpellings() throws {
        let usage = try #require(CollectionUsageIndexStore.shared), labels = try #require(DecimalClassLabelStore.shared)
        let index = try #require(ProvenanceFlowIndexStore.shared)
        let names = CentralFileNames(usage: usage, coverage: ArchivalVolumeCoverage.map(from: try testManifestEntries()),
                                     labels: labels, subjectNumericLabels: nil)
        #expect(names.file("871.6363").name == "Rumania — Petroleum" && names.file("835.51").name == "Argentina — Financial conditions")
        #expect(names.file("772.00").name == "Tunisia — Political affairs" && names.file("753E.00").name == "Macao — Political affairs"
                && names.file("851N.014").name?.hasPrefix("Tuamotu") == true)
        #expect(names.file("894C.77").name == "Kwantung Leased Territory — Railway")
        #expect(names.file("860N.01").name == "Baltic Provinces — Government" && names.file("611.60A").name == "United States and Baltic States",
                "the volumes print Baltic Provinces to 1922, and Baltic States from the 1930s")
        #expect(names.file("235.11B76").name == "Extradition from Argentina to the United States", "it took an article as the Argentine Republic")
        #expect(try Self.everyFile().allSatisfy { $0.name?.contains("/") != true }, "a name has one spelling")

        let choices = ArchivalFlowsData.fileChoices(index: index, names: names)
        func found(_ query: String, _ key: String) -> String? {
            ArchivalFlowChoice.matching(query, among: choices).first { $0.file?.key == key }.map { $0.foundBy ?? "by its name" }
        }
        #expect(found("rumania", "871.00") == "by its name")
        #expect(found("roumania", "871.00") == "Roumania" && found("romania", "871.00") == "Romania")
        #expect(found("argentine republic", "835.00") == "Argentine Republic" && found("tunis", "772.00") != nil)
        // Libya is Tripoli in the manuals from 1950 on, and the Soviet Union has its long name in them (row L215, the owner's answer 1119).
        #expect(names.file("773.00").name == "Libya — Political affairs" && names.file("711.56373").name == "United States — Bases in Libya")
        #expect(found("libya", "773.00") == "by its name" && found("tripoli", "773.00") == "Tripoli" && found("libia", "711.56373") == "Libia")
        #expect(found("soviet union", "361.1121") == "by its name")
        #expect(found("union of soviet socialist republics", "361.1121") == "Union of Soviet Socialist Republics and United States")
        #expect(found("union of soviet socialist republics", "737.56361") == "Union of Soviet Socialist Republics")
        // With the file's subject beside it, as its own name is found.
        #expect(found("argentina financial", "835.51") == "by its name" && found("argentine republic financial", "835.51") == "Argentine Republic")
        #expect(found("roumania petroleum", "871.6363") == "Roumania")
    }
}
