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

// MARK: - PairedHeadingsTests

/// The headings that the manuals print under a second country (row L209).
///
/// The parser is driven over lines transcribed from the 1910–49 manual, each kept for the way it is printed. What it reads from the whole
/// manual is held by the floors that stop the generator, and by `DecimalFileNameTests` over the shipped file.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209): initial implementation
@Suite("Decimal class labels — headings after a second country (L209)")
struct PairedHeadingsTests {

    /// Three divisions of the manual, as its text layer has them.
    private static let manual = """
        Class 3
        Protection of Interests
        3**.†† Protection in country ** of private and notional interest of
        country ††.
        3**.††1 Ill treatment at the hand of unofficial person.
        Bigamy.
        . ††11 Abduction and kidnapping.
        For whereabouts of American citizens in the United States, see 011.
        3**. ††3 Death in country ** of nationals of country ††.
        For victims of homicide, see 3**.††13.
        3**.††4 Rights of property and engagement in trade, as jeopardized by
        acts of unofficial person.
        . ††42 Recovery of lost or stolen property or papers; stolen or misappropriated
        funds.
        . ††61 Cemeteries. (Graves. Soldiers and sailors.)
        Class 4
        Claims
        Class 6.
        Commerce. Customs Administration.
        600.†† Export trade of country.
        6**††1 General conditions affecting trade
        As import trade --
        .††171 Commercial Associations in interest of export trade.
        600. .††171 Chambers of commerce, ect., in home country.
        6**..††171 Changers of commerce, ect., in country ** for development of export trade
        therewith of country ††.
        .†† 175 Packing of goods. Tare allowance.
        6**.††2 Customs laws and regulations. Customs administration.
        . ††31 Commercial relations. Commercial treaties, conventions, commercial and
        trade agreements.
        611. ††5 Quarantine measures of the United States against country indicated, with note of any
        similar measures of a third country.
        6**.††9 Other administrative measures affecting export trade.
        Class 7
        Political Relations of States
        701 Diplomatic representation.
        .01 Right of residence, transit, ect.
        7**.†† Relations; bi-lateral treaties.
        Class 2. Extradition treaties.
        .††11 War. Peace. Friendship. Alliance. Non-aggression.
        (Correspondence incident to World War is recorded under 763.72).
        .††112a United States list of contraband and trading with enemy list.
        For export embargo, see 6**.††9.
        .††13 Limitation of armaments.
        Permission for naval vessels to enter Great Lakes, see 711.42131.
        .††14 Cession of territory; disputed sovereignty over noncontiguous territory.
        .††62 Patents. Discontinued, 1920. See 8**.541††, et seq.
        Class 8
        8**.00 Political affairs.
        """

    private func headings(_ digit: String) -> [String: String] { PairedHeadings.headings(in: Self.manual, ofClass: digit) }

    @Test("A heading is read however its line begins: with the class, a point, a space, or no point at all")
    func howALineBegins() {
        let protection = headings("3"), trade = headings("6"), relations = headings("7")
        #expect(protection["1"] == "Ill treatment at the hand of unofficial person" && protection["11"] == "Abduction and kidnapping")
        #expect(trade["1"] == "General conditions affecting trade", "`6**††1` has no point, and its line no stop")
        #expect(trade["175"] == "Packing of goods. Tare allowance", "`.†† 175` has a space before its figures")
        #expect(relations["11"] == "War. Peace. Friendship. Alliance. Non-aggression")
        #expect(relations["112a"] == "United States list of contraband and trading with enemy list")
    }

    @Test("A heading that runs past its line is read to its end, and the lines beneath it are not")
    func whereAHeadingEnds() {
        let protection = headings("3")
        #expect(protection["42"] == "Recovery of lost or stolen property or papers; stolen or misappropriated funds")
        #expect(protection["1"]?.contains("Bigamy") == false, "what goes under a heading stands on lines of its own")
        #expect(protection["61"] == "Cemeteries. (Graves. Soldiers and sailors.)")
        #expect(headings("7")["62"] == "Patents", "the note that it was discontinued is not its name")
    }

    @Test("A line that only mentions a number, or is one country's or another number's, gives no heading")
    func whatIsNoHeading() {
        #expect(headings("3").keys.sorted() == ["1", "11", "3", "4", "42", "61"], "13 is only mentioned")
        #expect(headings("6").keys.sorted() == ["1", "171", "175", "2", "31", "9"], "`611. ††5` is the United States' own")
        #expect(headings("6")["171"] == "Commercial Associations in interest of export trade", "the first of the three lines for 171")
        #expect(headings("7").keys.sorted() == ["11", "112a", "13", "14", "62"], "701's .01 has no second country, and 9 is class 6's")
        #expect(PairedHeadings.headings(in: "no manual at all", ofClass: "7").isEmpty)
    }

    @Test("The headings the owner shortened are said shorter, and none that is shown names the manual's own marks")
    func shortened() {
        #expect(headings("3")["3"] == "Death. Estates and their settlement")
        #expect(headings("3")["4"] == "Rights of property and engagement in trade")
        #expect(headings("6")["31"] == "Commercial treaties and trade agreements" && headings("6")["9"] == "Export controls")
        #expect(headings("7")["14"] == "Cession of territory")
        for (printed, shown) in PairedHeadings.shortened {
            #expect(!shown.contains("*") && !shown.contains("†") && shown.count < printed.count, "\(printed) → \(shown)")
        }
    }

    @Test("The number the manual gives to the Great Lakes' naval vessels has the heading it stands under")
    func theGreatLakes() {
        let all = PairedHeadings.headings(for: "1910-1949", in: Self.manual)
        #expect(all["7"]?["131"] == "Limitation of armaments")
        #expect(all.keys.sorted() == ["3", "6", "7"], "claims and extraditions are divided no further")
    }

    /// The manual of 1950 was revised in 1955, and one schedule covers both. A heading that either gives to other figures is left out, or
    /// `411.9631`, on trade with the Philippines in 1950, would be on free entry for officials.
    @Test("For the 1950s only the headings on which the two editions agree are here, and the 1960s have their own")
    func theLaterManuals() {
        let fifties = PairedHeadings.headings(for: "1950-1959", in: ""), sixties = PairedHeadings.headings(for: "1960-1963", in: "")
        for renumbered in ["3", "31", "4", "41", "5", "24"] { #expect(fifties["4"]?[renumbered] == nil, "class 4, \(renumbered)") }
        for changed in ["92", "221"] { #expect(fifties["6"]?[changed] == nil, "class 6, \(changed)") }
        #expect(fifties["4"]?["9"] == "Export controls" && fifties["6"]?["97"] == "Peaceful uses of atomic energy")
        #expect(sixties["4"]?["41"] == "Trade relations" && sixties["6"]?["45"] == "Peaceful uses of atomic energy" && sixties["6"]?["97"] == nil)
        #expect(fifties["2"]?["13"] == "Assault. Homicide" && sixties["2"]?["13"] == "Assault")
    }

    @Test("A class says what its two countries are to each other, by its schedule")
    func whatTheTwoAre() {
        #expect(PairedHeadings.classes(for: "1910-1949") == ["2": "extradition", "3": "protection", "4": "claims", "6": "trade"])
        for later in ["1950-1959", "1960-1963"] {
            #expect(PairedHeadings.classes(for: later) == ["2": "protection", "4": "trade"])
            #expect(PairedHeadings.ownHeadings(for: later).isEmpty)
        }
        #expect(PairedHeadings.ownHeadings(for: "1910-1949").keys.sorted() == ["710.001", "713.001"])
    }
}
