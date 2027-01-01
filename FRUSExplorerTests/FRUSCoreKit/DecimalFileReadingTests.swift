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

// MARK: - One run of years

/// What the suites ask most: a file cited by volumes of one run of years.
extension DecimalClassLabelTable {

    /// The file's name.
    func gloss(for key: String, coveringYears span: ClosedRange<Int>) -> String? { file(key, citedIn: FileYears(span)).name }

    /// The other places of its country's number.
    func alternates(for key: String, coveringYears span: ClosedRange<Int>) -> [String] { file(key, citedIn: FileYears(span)).otherNames }
}

// MARK: - DecimalFileReadingTests

/// What the central files of 1950 to 1963 are called, and what a file is called where the years that cite it reach several of the
/// Department's filing manuals, or was two files (row L215).
///
/// The files in the lists are real ones, over the years of the volumes that cite them, or over one manual's part of them. The names are
/// the ones the owner read (answer 1113 and the page after it).
///
/// Version history:
///   1.0 — 2026-12-31 (row L215): initial implementation
///   1.1 — 2026-12-31 (row L215, the owner's answer 1122): a number that the Department gave two meanings
@Suite("Archival analytics — the central files of 1950 to 1963 (L215)")
struct DecimalFileReadingTests {

    /// A file, the years it is cited in, and what it is called.
    typealias File = (key: String, years: ClosedRange<Int>, reads: String)

    private static let onePlace: [File] = [
        ("795.00", 1950...1963, "Korea — Political affairs"), ("740.5", 1950...1963, "Europe — National defense"),
        ("888.2553", 1951...1954, "Iran — Petroleum"), ("762.0221", 1950...1963, "Germany — Territory occupied by foreign military forces"),
        ("850.33", 1950...1963, "Western Continental Europe — Iron and steel and related industries"),
        ("702.022", 1950...1957, "Antarctic — Territory"), ("884A.2614", 1955...1957, "Israel — Public utilities. Electricity. Water. Gas. Power dams"),
        // Initials with a heading of their own, and initials that leave the figures'.
        ("751G.5-MSP", 1952...1954, "Indo China — Mutual Security Program"), ("740.5-MAP", 1950...1951, "Europe — Military Aid Program"),
        ("800.00-TA", 1950...1957, "The World — Technical assistance"), ("862B.181-LE", 1958...1960, "East Germany — Residence, trade and travel of aliens. Foreign visas. Tourism"),
        // The manual's words need the ones above them: "Equipment and supplies", "Personnel", "Cane".
        ("774.56", 1955...1957, "Egypt — Military equipment and supplies"), ("837.2351", 1958...1960, "Cuba — Sugar cane"),
        // A president's letters are his, after a number that is a country's chief executive's.
        ("711.11-EI", 1952...1960, "United States — President Eisenhower"), ("751G.11", 1952...1954, "Indo China — Chief Executive"),
    ]

    private static let conferences: [File] = [
        ("396.1-GE", 1952...1963, "International conferences at Geneva"), ("396.1", 1950...1960, "International conferences"),
        ("396.1-ISG", 1951...1951, "Intergovernmental Study Group on Germany"), ("399.731", 1955...1963, "Law of the Sea"),
        ("320", 1950...1963, "United Nations General Assembly"), ("310.2", 1950...1957, "United Nations — Membership of states"),
        ("303", 1961...1963, "United Nations — Membership of states"), ("310", 1950...1957, "United Nations"),
        ("310", 1961...1963, "United Nations — Administration. Secretariat"), ("375", 1960...1963, "North Atlantic Treaty Organization"),
        ("394.31", 1950...1954, "General Agreement on Tariffs and Trade"), ("394.41", 1955...1963, "General Agreement on Tariffs and Trade"),
        ("357.AD", 1950...1951, "United Nations Commission on Korea"), ("357.AB", 1950...1954, "United Nations Commission for India and Pakistan"),
        // The letters' meaning isn't printed, and 18 documents are on the contracts with West Germany: the number's own heading.
        ("398.10-GDC", 1951...1951, "International conferences — Financial matters"),
        // Two letters are Berlin's in the 1950s and Belgrade's in 1961.
        ("396.1-BE", 1952...1954, "International conferences at Berlin"), ("396.1-BE", 1961...1963, "International conferences at Belgrade"),
        // Misprinted, and named by what it is.
        ("396.1-GB", 1952...1954, "International conferences at Geneva"),
    ]

    private static let theDepartment: [File] = [
        ("110.11-DU", 1952...1960, "Secretary of State Dulles"), ("110.12-HE", 1955...1960, "Under Secretary of State"),
        ("123 Heath, Donald R.", 1950...1954, "Foreign Service personnel"), ("032 Kalongi, Isaac", 1960...1960, "Visits of unofficial persons"),
        ("033.1100-NI", 1952...1960, "Visits of Vice President Nixon"), ("033.1100-FU", 1958...1960, "Visits of officials of the United States"),
        ("103.XMB", 1950...1952, "Export-Import Bank"), ("120.201", 1955...1960, "Foreign Service — Administration. Conduct of office"),
        ("125.456", 1950...1950, "American consulate at Hanoi"),
    ]

    private static let withACountryInside: [File] = [
        ("711.56396", 1952...1960, "United States — Bases in the Philippines"), ("741.56374", 1952...1957, "Great Britain — Bases in Egypt"),
        ("782.56311", 1958...1960, "Turkey — Bases of the United States"), ("711.56353B", 1952...1957, "United States — Bases in the Azores"),
        ("711.56371A", 1950...1957, "United States — Bases in the French Zone of Morocco"),
        ("033.9411", 1951...1963, "Visits of officials of Japan to the United States"), ("120.1580", 1957...1963, "Special missions to the Near East"),
        ("310.361", 1950...1957, "United Nations — Delegation of the Soviet Union"), ("325.84", 1960...1963, "United Nations — Matters relating to Palestine"),
        ("511.61", 1952...1963, "United States — Cultural and informational activities in the Soviet Union"),
        ("601.6111", 1950...1963, "Diplomatic representation of the Soviet Union in the United States"),
        ("601.0084A", 1952...1957, "Diplomatic corps in Israel"), ("603.4193", 1951...1951, "Representation of United States interests by Great Britain in China"),
        ("790.5856", 1958...1960, "Asia and Netherlands — Military personnel and equipment"),
        ("949.5262A", 1951...1951, "Czechoslovakia and Federal Republic of Germany — Air transportation"),
        // The form with more figures of its own: the legation's staff, and not the legation.
        ("124.66", 1950...1950, "American embassy or legation in Rumania"), ("124.663", 1950...1950, "American embassy or legation in Rumania — Personnel"),
        // The World is said in no phrase: "in The World", "Matters relating to The World".
        ("511.00", 1950...1963, "United States — Cultural and informational activities"), ("320.5700", 1955...1960, "United Nations"),
        ("711.5200", 1952...1954, "United States — Intelligence activities"),
        // One country twice.
        ("794.5894", 1952...1954, "Japan — Military personnel and equipment"),
    ]

    @Test("Each file reads as the owner approved it, and none has another place's name beside it but its own country's", arguments: [
        ("one place", onePlace), ("conferences and organizations", conferences), ("the Department", theDepartment),
        ("a country inside", withACountryInside),
    ])
    func names(kind: String, files: [File]) throws {
        let table = try #require(DecimalClassLabelStore.shared)
        for file in files {
            let named = table.file(file.key, citedIn: FileYears(file.years))
            #expect(named.name == file.reads, "\(kind): \(file.key) over \(file.years)")
            #expect(named.otherNames.isEmpty == (named.countryNumber == nil), "\(file.key): \(named.otherNames), \(named.countryNumber ?? "no number")")
            if kind == "conferences and organizations" || kind == "the Department" { #expect(named.otherNames.isEmpty, "\(file.key): \(named.otherNames)") }
        }
    }

    // MARK: Which manual

    @Test("The two manuals of 1950 to 1959 each name the files of their own years")
    func theTwoManualsOfTheFifties() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        #expect(table.manuals.map { "\($0.schedule.startYear)–\($0.schedule.endYear)" } == ["1910–1949", "1950–1954", "1955–1959", "1960–1963"])
        // Transportation was 5 and is 7, where science had been. The Suez Canal's files are on both sides of 1955.
        #expect(table.gloss(for: "974.5301", coveringYears: 1952...1954) == "Egypt — Rivers and canals")
        #expect(table.gloss(for: "974.7301", coveringYears: 1955...1957) == "Egypt — Rivers and canals")
        #expect(table.gloss(for: "974.7301", coveringYears: 1952...1954) == "Egypt" && table.gloss(for: "974.5301", coveringYears: 1955...1957) == "Egypt",
                "the other manual has no such number, so the country is all it says")
        // Trade relations were 31, which is the free entry of officials' goods from 1955.
        #expect(table.gloss(for: "411.0031", coveringYears: 1950...1954) == "United States and The World — Trade relations")
        #expect(table.gloss(for: "411.0041", coveringYears: 1955...1957) == "United States and The World — Trade relations")
        #expect(table.gloss(for: "411.0031", coveringYears: 1955...1957) == "United States and The World — Free entry for officials")
        // Television took 50 from transportation.
        #expect(table.gloss(for: "911.50", coveringYears: 1950...1954) == "United States — Transportation")
        #expect(table.gloss(for: "911.50", coveringYears: 1955...1957) == "United States — Television")
    }

    @Test("A base's number gives its owner first until 1959, and the country that has it first from 1960")
    func theOrderTurnedRound() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        #expect(table.gloss(for: "737.56361", coveringYears: 1961...1963) == "Cuba — Bases of the Soviet Union")
        #expect(table.gloss(for: "737.56361", coveringYears: 1955...1957) == "Cuba — Bases in the Soviet Union", "as a clerk of 1956 would have meant it")
        #expect(table.gloss(for: "741.56374", coveringYears: 1961...1963) == "Great Britain — Bases of Egypt")
        // America's own bases abroad kept the old order, and 7**.56311 is America's in any year.
        for years in [1952...1954, 1955...1957, 1961...1963] {
            #expect(table.gloss(for: "711.56396", coveringYears: years) == "United States — Bases in the Philippines")
            #expect(table.gloss(for: "782.56311", coveringYears: years) == "Turkey — Bases of the United States")
        }
    }

    @Test("A number that one manual alone reads to its last figure has that manual's name")
    func theManualThatReadsItAll() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        // Indonesia was 56d until 1959. The handbook of 1960 reads the Netherlands' 56 and a d.
        #expect(table.gloss(for: "756D.00", coveringYears: 1958...1960) == "Indonesia — Political affairs")
        #expect(table.gloss(for: "656.56D13", coveringYears: 1958...1960) == "Netherlands and Indonesia — Transfer of territory")
        // 94 is no heading of a class 7 that is one country's politics.
        #expect(table.gloss(for: "793.94", coveringYears: 1948...1960) == "China and Japan")
        // A place that only the later manuals number is theirs, though none has a heading for the rest.
        #expect(table.gloss(for: "862B.9999", coveringYears: 1948...1955) == "East Germany")
    }

    @Test("Where the manuals differ, the file has the name of the years most of its documents are from")
    func mostOfItsDocumentsDecide() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        func name(_ key: String, _ cited: [(ClosedRange<Int>, Int)]) -> String? {
            table.file(key, citedIn: cited.reduce(into: FileYears()) { $0.add($1.1, in: $1.0) }).name
        }
        // Europe's relations with the world until 1949, and its political affairs after.
        #expect(name("740.00", [(1936...1941, 275), (1950...1954, 110)]) == "Europe and The World")
        #expect(name("740.00", [(1936...1941, 110), (1950...1954, 275)]) == "Europe — Political affairs")
        #expect(name("740.00", [(1936...1941, 110), (1950...1950, 100), (1952...1954, 60)]) == "Europe — Political affairs", "two spans, one name")
        // Greece's number until 1949, and Yugoslavia's after.
        #expect(name("868.00", [(1945...1948, 9), (1951...1951, 1)]) == "Greece — Political affairs")
        #expect(name("868.00", [(1945...1948, 1), (1951...1951, 9)]) == "Yugoslavia — Economic matters")
        // Half isn't most: what the manuals share, or nothing.
        #expect(name("740.00", [(1936...1941, 5), (1950...1954, 5)]) == "Europe")
        #expect(name("868.00", [(1945...1948, 5), (1951...1951, 5)]) == nil)
        // A volume whose own years cross 1950 says neither.
        #expect(name("740.00", [(1948...1951, 9), (1952...1954, 5)]) == "Europe")
        #expect(name("740.00", [(1948...1951, 4), (1952...1954, 5)]) == "Europe — Political affairs")
        // One past the last manual has another system's numbers, and still counts against a majority.
        #expect(name("740.00", [(1936...1941, 5), (1964...1968, 9)]) == "Europe and The World", "no other manual is reached, so nothing differs")
        #expect(name("740.00", [(1936...1941, 5), (1950...1954, 3), (1964...1968, 9)]) == "Europe")
    }

    @Test("A class whose numbers the table hasn't for 1910 to 1949 is silent there, and in years that reach it")
    func aManualWithNumbersTheTableLacks() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        // The United Nations' file until 1949, which nothing here says, and the Department's bulletin after.
        #expect(table.gloss(for: "501", coveringYears: 1946...1949) == nil && table.gloss(for: "501", coveringYears: 1946...1950) == nil)
        #expect(table.gloss(for: "501", coveringYears: 1950...1950) == "Radio bulletin. Wireless bulletin")
        #expect(table.gloss(for: "033.4111", coveringYears: 1938...1957) == nil)
        func visits(_ before: Int, _ after: Int) -> String? {
            var years = FileYears(1938...1943)
            years.add(before - 1, in: 1938...1943)
            years.add(after, in: 1952...1957)
            return table.file("033.4111", citedIn: years).name
        }
        #expect(visits(32, 20) == nil && visits(20, 32) == "Visits of officials of Great Britain to the United States")
        // Classes that it does have say what they say.
        #expect(table.gloss(for: "611.61", coveringYears: 1941...1963) == "United States and Union of Soviet Socialist Republics")
    }

    // MARK: A number that was two files

    @Test("A number that the manuals give two meanings is two files, each with the years of the manuals that give it")
    func twoMeaningsAreTwoFiles() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        func periods(_ key: String, _ cited: [ClosedRange<Int>: Int]) -> [ClosedRange<Int>]? { table.periods(of: key, citedIn: cited)?.all }
        // One document from the other side of 1950 is enough, and the years are the manuals', whatever FRUS cites.
        #expect(periods("868.00", [1945...1948: 540, 1951...1951: 1]) == [1910...1949, 1950...1963])
        #expect(periods("893.00", [1949...1949: 1, 1962...1962: 1]) == [1910...1949, 1950...1963])
        #expect(periods("868.00", [1945...1948: 540]) == nil && periods("868.00", [1951...1951: 1]) == nil, "in one manual's years it is one file")
        // The handbook of 1960 changed some too. The manual of 1955 has no conferences at BE, so its years go with Berlin's, and the
        // handbook has no 56D, so Indonesia's file ends before it.
        #expect(periods("310", [1952...1954: 30, 1961...1963: 2]) == [1950...1959, 1960...1963])
        #expect(periods("396.1-BE", [1953...1954: 300, 1961...1961: 8]) == [1950...1959, 1960...1963])
        #expect(periods("856D.00", [1949...1949: 9, 1950...1950: 9]) == [1910...1949, 1950...1959])
        // Where no manual reads the figures, the countries they place it in are compared.
        #expect(periods("868.9999", [1947...1947: 1, 1951...1951: 1]) == [1910...1949, 1950...1963])
        // Manuals that agree, one that reads what the others only place, and a class this table has no numbers for until 1949: one file.
        #expect(periods("611.61", [1941...1941: 1, 1962...1962: 1]) == nil)
        #expect(periods("656.9813", [1949...1949: 1, 1962...1962: 9]) == nil)
        #expect(periods("501", [1946...1949: 90, 1950...1950: 9]) == nil)
        // A volume whose years reach both meanings is evidence of neither.
        #expect(periods("868.00", [1945...1948: 540, 1948...1951: 20]) == nil && periods("868.00", [1948...1951: 20]) == nil)
        #expect(periods("868.00", [1945...1948: 540, 1948...1951: 20, 1952...1954: 1]) == [1910...1949, 1950...1963])
    }

    @Test("A document is in the file of its own years, and one whose volume reaches both is in the file that most of the others are in")
    func whichOfTheTwo() throws {
        let table = try #require(DecimalClassLabelStore.shared), greece = 1910...1949, yugoslavia = 1950...1963
        func files(_ cited: [ClosedRange<Int>: Int]) throws -> CentralFilePeriods { try #require(table.periods(of: "868.00", citedIn: cited)) }
        let mostlyGreece = try files([1945...1948: 9, 1951...1951: 1]), mostlyYugoslavia = try files([1945...1948: 1, 1951...1951: 9])
        for either in [mostlyGreece, mostlyYugoslavia] {
            #expect(either.period(of: 1949...1949) == greece && either.period(of: 1945...1948) == greece && either.period(of: 1950...1950) == yugoslavia)
            #expect(either.period(of: 1900...1905) == greece && either.period(of: 1964...1968) == yugoslavia, "before the files began, and after the last manual")
        }
        #expect(mostlyGreece.period(of: 1948...1951) == greece && mostlyYugoslavia.period(of: 1948...1951) == yugoslavia)
        #expect(try files([1945...1948: 5, 1951...1951: 5]).period(of: 1948...1951) == greece, "the earlier, where they have as many")
        #expect(try files([1945...1948: 2, 1948...1951: 50, 1951...1951: 3]).period(of: 1948...1951) == yugoslavia, "its own fifty say nothing of which")
        // Indonesia's file ends with the last manual that has the number, and a later document is still in it.
        #expect(table.periods(of: "856D.00", citedIn: [1949...1949: 9, 1950...1950: 9])?.period(of: 1961...1961) == 1950...1959)
    }

    @Test("Each of a number's files has the name that the manuals of its own years give, and what else its country's number is there")
    func theNameOfEach() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        #expect(table.file("868.00", in: 1910...1949).name == "Greece — Political affairs" && table.file("868.00", in: 1950...1963).name == "Yugoslavia — Economic matters")
        #expect(table.file("396.1-BE", in: 1950...1959).name == "International conferences at Berlin" && table.file("396.1-BE", in: 1960...1963).name == "International conferences at Belgrade")
        let before = table.file("861.00", in: 1910...1949), after = table.file("861.00", in: 1950...1963)
        #expect(before.otherNames == ["Russia"] && before.countryNumber == "61" && after.otherNames.isEmpty && after.countryNumber == nil)
        #expect(table.file("868.00", in: 1964...1968) == DecimalClassLabelTable.FileName(), "no manual of those years")
        #expect(DecimalClassLabelTable.dated("Greece — Political affairs", 1910...1949) == "Greece — Political affairs (1910–1949)")
    }

    @Test("A file's identity is its number, with its years where the number has another")
    func identity() {
        let greece = CentralFileID(number: "868.00", years: 1910...1949)
        #expect(greece.text == "868.00|1910-1949" && CentralFileID(greece.text) == greece && greece != CentralFileID("868.00|1950-1963"))
        #expect(CentralFileID("396.1-BE|1950-1959") == CentralFileID(number: "396.1-BE", years: 1950...1959), "a number's own dash isn't its years'")
        for number in ["868.00", "740.00119-EW", "123 Heath, Donald R", "POL 27-14 VIET", ""] {
            #expect(CentralFileID(number) == CentralFileID(number: number) && CentralFileID(number).text == number)
        }
        // A text that gives no two years is all number, so nothing is dropped from it.
        for text in ["868.00|", "868.00|1950", "868.00|1950-", "868.00|1963-1950", "868.00|1910-1949|x"] {
            #expect(CentralFileID(text) == CentralFileID(number: text) && CentralFileID(text).text == text)
        }
    }

    // MARK: Years

    @Test("The years of what cites a file add up, and have a first and a last")
    func years() {
        var years = FileYears()
        #expect(years.span == nil && years.counts.isEmpty)
        years.add(3, in: 1952...1954)
        years.add(2, in: 1952...1954)
        years.add(FileYears(1948...1948))
        #expect(years.counts == [1952...1954: 5, 1948...1948: 1] && years.span == 1948...1954)
        #expect(FileYears(1950...1951).counts == [1950...1951: 1])
    }

    // MARK: Forms

    @Test("A form reads a number with a country in it, and no other")
    func forms() {
        let countries = ["00": "World, The", "11": "United States", "56": "Netherlands", "56d": "Indonesia", "61": "Union of Soviet Socialist Republics", "96": "Philippines"]
        let bases = NumberForm(number: "7**.563##", name: "** — Bases[ in the ##]")
        #expect(bases.figures == 5 && bases.opening == "7")
        #expect(bases.name(of: "711.56396", countries: countries) == "United States — Bases in the Philippines")
        #expect(bases.name(of: "756D.56361", countries: countries) == "Indonesia — Bases in the Soviet Union", "the longer number is the country's")
        #expect(bases.name(of: "756.56311", countries: countries) == "Netherlands — Bases in the United States")
        #expect(bases.name(of: "711.56300", countries: countries) == "United States — Bases", "The World is said in no phrase")
        #expect(bases.name(of: "711.56396-LE", countries: countries) == "United States — Bases in the Philippines", "initials leave the name as it is")
        for other in ["711.563", "711.5639", "711.563966", "711.56399", "799.56396", "811.56396", "711", ""] {
            #expect(bases.name(of: other, countries: countries) == nil, "\(other)")
        }
        // The first country can be the one in brackets, and one country twice is said once.
        #expect(NumberForm(number: "310.3**", name: "United Nations — Delegation[ of the **]").name(of: "310.300", countries: countries) == "United Nations — Delegation")
        #expect(NumberForm(number: "7**.58##", name: "** and ## — Military personnel and equipment").name(of: "711.5811", countries: countries)
                == "United States — Military personnel and equipment")
        // The one with more figures of its own is asked first, and two with as many go by number.
        let legation = NumberForm(number: "124.**", name: "The **"), staff = NumberForm(number: "124.**3", name: "The ** — Personnel")
        #expect(NumberForm.isAskedBefore(staff, legation) && !NumberForm.isAskedBefore(legation, staff))
        #expect(NumberForm.isAskedBefore(NumberForm(number: "120.2**", name: ""), NumberForm(number: "121.**2", name: "")))
    }

    // MARK: What a reader sees

    /// Every decimal file *FRUS* cites in a source note, named over all of its volumes, and in each of the three periods Browse lists.
    @Test("No name in the series shows a mark of the manuals', an empty phrase or a state's name turned round")
    func everyNameCanBeShown() throws {
        let usage = try #require(CollectionUsageIndexStore.shared), labels = try #require(DecimalClassLabelStore.shared)
        let coverage = ArchivalVolumeCoverage.map(from: try testManifestEntries())
        let names = CentralFileNames(usage: usage, coverage: coverage, labels: labels, subjectNumericLabels: nil)
        var read = 0
        for key in usage.classKeys where key.first?.isNumber == true {
            let years = usage.documentsByVolume(forClassKey: key).compactMap { volume, count in coverage[volume].map { ($0.firstYear...$0.lastYear, count) } }
            let byPeriod = [1910...1949, 1950...1959, 1960...1963].map { period in
                labels.file(key, citedIn: years.filter { period.contains($0.0.lowerBound) && period.contains($0.0.upperBound) }
                    .reduce(into: FileYears()) { $0.add($1.1, in: $1.0) }).name
            }
            for name in Set(([names.file(key).name] + byPeriod).compactMap(\.self)) {
                read += 1
                #expect(!name.contains { "*#†[]".contains($0) } && !name.contains("  ") && !name.contains(", Republic of") && !name.contains(", The")
                        && name.first?.isLowercase == false && name.last.map { !$0.isPunctuation || ")”".contains($0) } == true, "\(key): \(name)")
                #expect(!name.contains("in The World") || name.hasPrefix("Protection of "), "\(key): \(name)")
            }
        }
        #expect(read > 7_800, "\(read) names, where there were 7,889 on January 1, 2027")
    }

    @Test("Each typed heading of 1950 to 1963 can be shown, and each form can be read")
    func typedHeadingsCanBeShown() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        for manual in table.manuals.dropFirst() {
            let schedule = manual.schedule, forms = schedule.forms ?? [:]
            #expect(["7", "8", "9"].allSatisfy { schedule.subjects[$0]?.isEmpty == false } && (schedule.ownHeadings ?? [:]).count > 150 && forms.count > 40,
                    "\(schedule.startYear): \(schedule.subjects.mapValues(\.count)), \(schedule.ownHeadings?.count ?? 0), \(forms.count)")
            for heading in schedule.subjects.values.flatMap(\.values) + (schedule.ownHeadings ?? [:]).values {
                #expect(!heading.contains { "*#†[]".contains($0) } && heading.first?.isUppercase == true && !heading.hasSuffix(".") && !heading.hasSuffix(","),
                        "\(schedule.startYear): \(heading)")
            }
            for (number, name) in forms {
                let has = { (place: String) in (number.contains(place), name.contains(place)) }
                #expect(has("**") != (true, false) && has("**") != (false, true) && has("##") != (false, true), "\(number): \(name)")
            }
        }
    }
}
