// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Testing
@testable import DecimalClassLabelGeneratorCore

/// The co-claimant list, which exists because one country number files several places (#1257).
///
/// The Department filed a territory under the number of the power holding it, so `11g` is three
/// islands and `51g` is a federation of five. One name has to be vended; these tests pin what the
/// other names do afterwards.
@Suite("Country co-claimants")
struct CountryAlternatesTests {

    /// The defect this function was extracted to make testable.
    ///
    /// A curated correction overrides the tie-break's winner AFTER the tie-break has recorded who
    /// it displaced, so a list built from the displaced names carries the vended one and omits the
    /// name it replaced. Measured on the real table, that shipped
    /// `11f = Panama Canal Zone (and others: … Panama Canal Zone)`.
    @Test("A curated winner is subtracted, and the name it replaced is not")
    func curatedWinnerIsNotItsOwnAlternate() {
        // The tie-break took "Naos Island" (shortest); curation replaced it with the whole.
        let claimants = ["11f": Set(["Naos Island", "Perico Island", "Panama Canal Zone"])]
        let vended = ["11f": "Panama Canal Zone"]

        let out = DecimalClassLabelRunner.alternates(claimants: claimants, vended: vended)

        #expect(out["11f"] == ["Naos Island", "Perico Island"])
        #expect(out["11f"]?.contains("Panama Canal Zone") == false, "a code is never its own other")
        // Subtracting the tie-break's `displaced` set instead is the shipped bug: it holds
        // ["Perico Island", "Panama Canal Zone"] here — the vended name present, the replaced one
        // gone — and the two lists differ, which is what makes this fixture a control.
        #expect(out["11f"] != ["Panama Canal Zone", "Perico Island"])
    }

    @Test("A code naming one place discloses nothing")
    func singleClaimantIsAbsent() {
        let out = DecimalClassLabelRunner.alternates(
            claimants: ["42": Set(["Canada"]), "60f": Set(["Czechoslovakia", "Ruthenia"])],
            vended: ["42": "Canada", "60f": "Czechoslovakia"])

        // ABSENT, not present-and-empty: a consumer testing `!= nil` and one testing `!isEmpty`
        // must reach the same verdict, or one surface shows an "and 0 others" link.
        #expect(out["42"] == nil)
        #expect(out["60f"] == ["Ruthenia"])
        #expect(out.count == 1)
    }

    @Test("A claimant set with no vended name is dropped, not vended from")
    func unvendedCodeIsDropped() {
        // `74` (Bulgaria) was structurally unanswerable until #1256, and a code the schedule does
        // not name has no gloss for a link to hang off. Emitting alternates for it would put a
        // bare "and 2 others" beside a number with no reading at all.
        let out = DecimalClassLabelRunner.alternates(
            claimants: ["74": Set(["Bulgaria", "Roumania"])], vended: [:])

        #expect(out.isEmpty)
    }

    /// The table has a row for each island of `51a` and no name for both, and three spellings of what `73` is. A name from the
    /// filing manual says them all, so listing them beside it would read as other places (row L187).
    @Test("A name the vended one says already isn't another place")
    func aNameSaidAlreadyIsNotListed() {
        let claimants = ["51a": Set(["St. Pierre", "Miquelon"]), "73": Set(["Barca", "Libia", "Libya", "Tripoli"])]
        let vended = ["51a": "St. Pierre and Miquelon", "73": "Libya"]
        let out = DecimalClassLabelRunner.alternates(
            claimants: claimants, vended: vended,
            alreadySaid: ["51a": ["St. Pierre", "Miquelon"], "73": ["Libia", "Tripoli"]])

        #expect(out["51a"] == nil, "nothing is left to list, so the number is absent")
        #expect(out["73"] == ["Barca"])
        // The control: with nothing said to be the same, every row is another place.
        let all = DecimalClassLabelRunner.alternates(claimants: claimants, vended: vended)
        #expect(all["51a"] == ["Miquelon", "St. Pierre"])
    }

    /// The places named from the filing manuals (``DecimalClassLabelRunner/mainNames``): one name to a number, and a page for it.
    @Test("A number is named once, from a page of its manual")
    func mainNamesAreOneToANumber() {
        var named: [String: String] = [:]
        for place in DecimalClassLabelRunner.mainNames {
            #expect(!place.numbers.isEmpty, "\(place.name) has no number")
            // The Federation of Mali's number is later than the last manual, and the combined table alone has it.
            #expect(place.evidence.contains("(p. ") || place.numbers == ["1960-1963": "70e"], "\(place.name) names no page")
            #expect(!place.alreadySaid.contains(place.name), "\(place.name) is its own other name")
            #expect(!place.name.contains("/"), "\(place.name) has two spellings")
            for (schedule, number) in place.numbers {
                #expect(["1910-1949", "1950-1959", "1960-1963"].contains(schedule), "\(place.name): \(schedule)")
                #expect(number == number.lowercased(), "\(place.name): the table's numbers are lower-case")
                #expect(DecimalClassLabelRunner.corrections[schedule]?[number] == nil,
                        "\(schedule) \(number) is curated twice")
                let other = named.updateValue(place.name, forKey: "\(schedule) \(number)")
                #expect(other == nil, "\(schedule) \(number) is \(other ?? "") and \(place.name)")
            }
        }
        #expect(named.count == 97)
        // Each schedule's own list has them, beside the ones curated for other reasons.
        #expect(DecimalClassLabelRunner.corrections(for: "1910-1949")["67n"]?.name == "Palestine")
        #expect(DecimalClassLabelRunner.corrections(for: "1910-1949")["62"]?.name == "Germany")
        #expect(DecimalClassLabelRunner.corrections(for: "1950-1959")["67n"] == nil,
                "Palestine's number is the first schedule's")
        #expect(DecimalClassLabelRunner.namesAlreadySaid(for: "1950-1959")["73"] == ["Libia", "Tripoli"])
        #expect(DecimalClassLabelRunner.namesAlreadySaid(for: "1910-1949")["65c"] == ["Libia"], "Tripoli was a part of Libya's number then")
    }

    /// The combined table has both spellings of seven countries in one row, which a file's name had whole: "Roumania/ Rumania — Petroleum" (row
    /// L214, the owner's answer 1103). The row is that country's alone, so it isn't another place of its number either.
    @Test("A country with two spellings in one row has the one FRUS prints, under each manual's number for it", arguments: [
        ("35", "35", "Argentina", "Argentine Republic/ Argentina"), ("71", "66", "Rumania", "Roumania/ Rumania"),
        ("51s", "72", "Tunisia", "Tunis/Tunisia"), ("53e", "53e", "Macao", "Macao/Macau"), ("51n", "51p", "Tuamotu", "Tuamotu/Tumoto"),
    ])
    func oneSpelling(_ first: String, _ later: String, _ name: String, _ row: String) {
        for (schedule, number) in [("1910-1949", first), ("1950-1959", later), ("1960-1963", later)] {
            #expect(DecimalClassLabelRunner.corrections(for: schedule)[number]?.name == name, "\(schedule) \(number)")
            #expect(DecimalClassLabelRunner.alternates(claimants: [number: [row]], vended: [number: name],
                                                       alreadySaid: DecimalClassLabelRunner.namesAlreadySaid(for: schedule)).isEmpty)
        }
    }

    @Test("The Baltic goes by the name of its years")
    func theBaltic() {
        #expect(DecimalClassLabelRunner.corrections(for: "1910-1949")["60n"]?.name == "Baltic Provinces")
        #expect(DecimalClassLabelRunner.corrections(for: "1950-1959")["60a"]?.name == "Baltic States")
        #expect(DecimalClassLabelRunner.corrections(for: "1910-1949")["94c"]?.name == "Kwantung Leased Territory")
    }

    /// `51k` is Vietnam's from 1960, and FRUS cites it for nothing else (row L209). The 1950s' own manual has it for France's Pacific islands, so
    /// *Vietnam* had a link to *Australasia and Oceania* (row L214).
    @Test("A place that no file of a number is about isn't listed beside its name")
    func notOfItsFiles() {
        let claimants = ["51k": Set(["Australasia and Oceania"])], vended = ["51k": "Vietnam"]
        #expect(DecimalClassLabelRunner.alternates(claimants: claimants, vended: vended,
                                                   alreadySaid: DecimalClassLabelRunner.namesAlreadySaid(for: "1950-1959")).isEmpty)
        #expect(DecimalClassLabelRunner.namesAlreadySaid(for: "1910-1949")["51k"] == nil, "it was those islands' then")
    }

    @Test("The list is sorted, so a rebuild that changed nothing is a no-op")
    func sortedForReproducibility() {
        // `claimants` is a Set, whose iteration order is not stable across runs. Unsorted, a
        // rebuild would diff against itself and every consumer would re-fetch the artifact.
        let out = DecimalClassLabelRunner.alternates(
            claimants: ["51g": Set(["Tongking", "Annam", "Laos", "Cambodia", "Indo China"])],
            vended: ["51g": "Indo China"])

        #expect(out["51g"] == ["Annam", "Cambodia", "Laos", "Tongking"])
    }
}
