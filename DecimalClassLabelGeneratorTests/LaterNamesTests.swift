// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

@testable import DecimalClassLabelGeneratorCore
import Foundation
import Testing

// MARK: - LaterNamesTests

/// The names typed from the filing manuals of 1950, 1955 and 1960 (row L215): that each stands under its own manual's years, and is written so
/// that the app can read it. What each says is held by `DecimalFileReadingTests` over the shipped file.
///
/// Version history:
///   1.0 — 2026-12-31 (row L215): initial implementation
@Suite("Decimal class labels — the names of 1950 to 1963 (L215)")
struct LaterNamesTests {

    /// Every row of a set of names, as "the table | the number" and its name.
    private static func rows(_ names: LaterNames.Names) -> [String: String] {
        var out: [String: String] = [:]
        for (table, part) in [("subject", names.subjects), ("pair", names.pairSubjects)] {
            for (digit, headings) in part { for (figures, name) in headings { out["\(table) | \(digit)**.\(figures)"] = name } }
        }
        for (number, name) in names.headings { out["heading | \(number)"] = name }
        for (number, name) in names.forms { out["form | \(number)"] = name }
        return out
    }

    private static func rows(_ edition: DecimalClassLabels.Schedule.Edition) -> [String: String] {
        rows(.init(subjects: edition.subjects, pairSubjects: edition.pairSubjects, headings: edition.ownHeadings, forms: edition.forms))
    }

    @Test("The two manuals of 1950 to 1959 share the schedule, and each has its own names beside it and no other's")
    func theSplit() {
        let (all, editions) = LaterNames.names(for: "1950-1959")
        #expect(editions.map(\.startYear) == [1950, 1955] && editions.map(\.endYear) == [1954, 1959])
        #expect(editions.allSatisfy { $0.source.hasPrefix("Records Codification Manual, Department of State (adopted 1 January 1950") })
        #expect(editions[0].source != editions[1].source && editions[1].source.contains("revised 1 January 1955"))
        for (edition, manual) in zip(editions, [LaterNames.Manual.of1950, .of1955]) {
            let shared = Self.rows(all), own = Self.rows(edition)
            #expect(!own.isEmpty && Set(shared.keys).isDisjoint(with: own.keys), "\(edition.startYear): \(Set(shared.keys).intersection(own.keys))")
            #expect(shared.merging(own) { $1 } == Self.rows(LaterNames.names(of: manual)), "\(edition.startYear)")
        }
        // The same number with two names is in neither's share: `396.1-BE`, `411.0031`, `911.50`.
        let first = Self.rows(editions[0]), second = Self.rows(editions[1])
        #expect(first["subject | 9**.50"] == "Transportation" && second["subject | 9**.50"] == "Television")
        #expect(first["subject | 9**.5301"] == "Rivers and canals" && second["subject | 9**.7301"] == "Rivers and canals" && second["subject | 9**.5301"] == nil)
        #expect(first["pair | 4**.31"] == "Trade relations" && second["pair | 4**.31"] == "Free entry for officials" && second["pair | 4**.41"] == "Trade relations")
        #expect(first["heading | 357.AD"] != nil && second["heading | 357.AD"] == nil)
    }

    @Test("The schedule of 1910 to 1949 has none, and the handbook of 1960 has its names in one piece")
    func theOtherSchedules() {
        #expect(LaterNames.names(for: "1910-1949").all == LaterNames.Names() && LaterNames.names(for: "1910-1949").editions.isEmpty)
        let sixties = LaterNames.names(for: "1960-1963")
        #expect(sixties.editions.isEmpty && sixties.all == LaterNames.names(of: .of1960))
        #expect(sixties.all.headings["303"] == "United Nations — Membership of states" && sixties.all.headings["310.2"] == nil)
        // The order of the two countries turned round in 1960.
        #expect(sixties.all.forms["7**.563##"] == "** — Bases[ of the ##]")
        #expect(LaterNames.names(of: .of1950).forms["7**.563##"] == "** — Bases[ in the ##]")
        #expect(LaterNames.names(of: .of1955).forms["7**.563##"] == "** — Bases[ in the ##]")
    }

    @Test("Each name can be shown: it begins with a capital, ends in no mark, and has the marks of a form only where its number does", arguments: LaterNames.Manual.allCases)
    func namesCanBeShown(manual: LaterNames.Manual) {
        for (row, name) in Self.rows(LaterNames.names(of: manual)) {
            let number = row.components(separatedBy: " | ")[1], isForm = row.hasPrefix("form")
            let first = name.first { $0 != "*" && $0 != " " && $0 != "—" }
            #expect(first?.isUppercase == true || isForm && first == "a", "\(manual) \(row): \(name)")
            #expect(name.last?.isPunctuation == false || [")", "]", "*", "#", "”"].contains(name.last), "\(manual) \(row): \(name)")
            #expect(!name.contains("  ") && !name.contains("'") && !name.contains(" - ") && !name.contains("†"), "\(manual) \(row): \(name)")
            if isForm {
                // A number has each country once, and its name says every one that it says.
                for place in ["**", "##"] {
                    #expect(number.components(separatedBy: place).count <= 2 && (!name.contains(place) || number.contains(place)), "\(manual) \(row): \(name)")
                }
                #expect(number.contains("**") || number.contains("##"), "\(manual) \(row) has no country in it")
                #expect(name.filter { $0 == "[" }.count == name.filter { $0 == "]" }.count && name.filter { $0 == "[" }.count < 2, "\(manual) \(row): \(name)")
            } else {
                #expect(!name.contains { "*#[]".contains($0) } && (row.hasPrefix("heading") ? !number.contains("*") : true), "\(manual) \(row): \(name)")
            }
        }
    }

    @Test("No whole number has a name that its class would give it too, and no number is typed twice in different letter case")
    func eachNumberOnce() {
        for manual in LaterNames.Manual.allCases {
            let names = LaterNames.names(of: manual)
            // Class 7's own numbers are a president's, and three misprints that keep their country alone.
            #expect(Set(names.headings.keys.filter { "789".contains($0.prefix(1)) })
                    == ["711.11-TR", "711.11-EI", "711.11-KE", "715.04", "751G.5822", "902.802"], "\(manual)")
            for keys in [Array(names.headings.keys), Array(names.forms.keys)] {
                #expect(Set(keys.map { $0.lowercased() }).count == keys.count, "\(manual)")
            }
        }
    }

    // MARK: The slips of the 1910–49 manual

    /// The manual is the National Archives' typing of the Department's, and eleven of its headings can't be shown as they stand.
    @Test("A heading of 1910 to 1949 that is corrected had a mark, a mistyped word or a loose end, and has none after")
    func theSlips() {
        let slips = DecimalClassLabelRunner.subjectSlips
        #expect(slips.count == 11 && Set(slips.map { "\($0.digit) \($0.figures)" }).count == slips.count)
        for slip in slips {
            #expect(slip.printed != slip.reads && slip.reads.first?.isUppercase == true && slip.reads.last?.isLetter == true, "\(slip)")
            #expect(!slip.reads.contains { "*†–".contains($0) } && !slip.reads.hasSuffix("ect") && !slip.reads.contains("towns"), "\(slip)")
        }
        #expect(slips.contains { $0.figures == "7962" && $0.reads.contains("Mooring towers") })
    }
}
