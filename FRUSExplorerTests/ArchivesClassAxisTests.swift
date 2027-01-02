// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
#endif

@testable import FRUSExplorer

// MARK: - ArchivesClassAxisTests

/// The Archives axis's class lens, divided by filing era (#1255).
///
/// Version history:
///   1.0 — #1255: initial implementation
///   1.1 — 2026-12-29 (row L188): the pages of one class, which Archival Analytics' Flows opens for a central file
///   1.2 — 2026-12-31 (row L215): the names of 1950 to 1963, each by its own volumes' years
@Suite("Archives — central-file classes by filing era")
struct ArchivesClassAxisTests {

    /// What the axis calls a key in an era, cited over all of the era's years.
    private func named(_ key: String, _ era: ArchivesClassAxis.FilingEra) -> DecimalClassLabelTable.FileName {
        ArchivesClassAxis.name(of: key, era: era, citedIn: FileYears(era.span))
    }

    // MARK: One class's pages (row L188)

    @Test("A class has a page in each era whose volumes cite it, the one its row in that era's list opens")
    func pagesOfOneClass() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let coverage = ArchivalVolumeCoverage.map(from: try testManifestEntries())
        func pages(_ key: String) -> [ArchivesClassAxis.ClassPage] {
            ArchivesClassAxis.pages(forKey: key, usage: usage, coverage: coverage)
        }
        #expect(pages("793.94").map(\.era.title) == ["Decimal file · 1910–1949"])
        // Used before and after the Department changed what its numbers mean, so its two pages have two meanings.
        let china = pages("893.00")
        #expect(china.map(\.era.title) == ["Decimal file · 1910–1949", "Decimal file · 1950–1959"])
        #expect(china.map(\.row.gloss) == ["China — Political affairs", "China — Economic matters"])
        #expect(pages("POL 27 VIET S").map(\.era.system) == [.subjectNumeric, .subjectNumeric])
        // Cited only in volumes of 1958 to 1960, which cross two eras, so no list has it and it has no page to open.
        #expect(pages("770B.2614").isEmpty && pages("no such class").isEmpty)
        // A file whose number had two meanings has the pages of its own years, so Flows opens China's politics or its economy at once
        // (row L215, the owner's answer 1122).
        func own(_ key: String, _ years: ClosedRange<Int>) -> [String?] {
            ArchivesClassAxis.pages(forKey: key, years: years, usage: usage, coverage: coverage).map { "\($0.era.span.lowerBound) \($0.row.gloss ?? "")" }
        }
        #expect(own("893.00", 1910...1949) == ["1910 China — Political affairs"] && own("893.00", 1950...1963) == ["1950 China — Economic matters"])
        #expect(own("396.1-BE", 1950...1959) == ["1950 International conferences at Berlin"])
        #expect(own("396.1-BE", 1960...1963) == ["1960 International conferences at Belgrade"])
        // The same row the era's own list has, for each of the classes above.
        var compared = 0
        for era in ArchivesClassAxis.eras() {
            let rows = Dictionary(uniqueKeysWithValues: ArchivesClassAxis.rows(inEra: era, usage: usage, coverage: coverage).map { ($0.key, $0) })
            for key in ["793.94", "893.00", "POL 27 VIET S", "751G.00"] {
                #expect(pages(key).first { $0.era == era }?.row == rows[key], "\(key), \(era.title)")
                compared += rows[key] == nil ? 0 : 1
            }
        }
        #expect(compared == 8, "compared \(compared) rows")
    }

    /// The volumes a file with years of its own can have documents in, which *Show Archival Neighbors* keeps to (row L215, the owner's answer
    /// 1122): with every volume downloaded, the list has as many documents as the ranking says.
    @Test("A file whose number had two meanings has the volumes of its own years, and each volume is one file's (L215)")
    func volumesOfAFilesOwnYears() throws {
        let usage = try #require(CollectionUsageIndexStore.shared), flows = try #require(ProvenanceFlowIndexStore.shared)
        let coverage = ArchivalVolumeCoverage.map(from: try testManifestEntries())
        let data = ArchivalCollectionsData.make(authority: [], usage: usage, coverage: coverage)
        var ranked: [String: Int] = [:]
        for band in ArchivalEraBand.all {
            for row in data.ranking(band: band, lens: .centralFileClasses, weight: .documents, hidingUmbrella: false, limit: .max).rows {
                ranked[row.id, default: 0] += row.value
            }
        }
        #expect(flows.renumbered.count == 102)
        for (number, periods) in flows.renumbered {
            let cited = usage.documentsByVolume(forClassKey: number), volumes = periods.map { ArchivesClassAxis.volumes(ofFileIn: $0, coverage: coverage) }
            for (period, own) in zip(periods, volumes) {
                let documents = cited.filter { own.contains($0.key) }.values.reduce(0, +)
                #expect(documents == ranked[CentralFileID(number: number, years: period).text], "\(number) \(period)")
            }
            #expect(volumes.reduce(0) { $0 + $1.count } == Set(volumes.joined()).count, "\(number): no volume is in two of its files")
            #expect(Set(cited.keys).isSubset(of: volumes.joined()), "\(number): nor in none")
        }
    }

    /// A page handed to Browse is taken once, by the window it's addressed to, and it is the page of that file and era.
    @MainActor
    @Test("Flows hands a file's page to Browse in the window it was asked from")
    func aFilesPageIsHandedToBrowse() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let coverage = ArchivalVolumeCoverage.map(from: try testManifestEntries())
        let page = try #require(ArchivesClassAxis.pages(forKey: "793.94", usage: usage, coverage: coverage).first)
        let spec = ArchivesClassAxis.spec(for: page.row, era: page.era, usage: usage)
        #expect(spec.axisKey == "class:decimal:1910-1949:793.94" && spec.title == "793.94 — China and Japan")
        let state = AppState(), window = SceneID("one"), other = SceneID("two")
        state.openBrowseArchives(spec, from: window)
        #expect(state.consumeHandoff(\.pendingBrowseArchives, for: other, orAnyWindow: true) == nil)
        #expect(state.consumeHandoff(\.pendingBrowseArchives, for: window, orAnyWindow: true) == spec)
        #expect(state.pendingBrowseArchives == nil, "taken once")
    }

    @Test("The eras are the shipped schedules' own spans, earliest first")
    func erasComeFromTheSchedules() throws {
        let eras = ArchivesClassAxis.eras()
        #expect(eras.count == 5, """
            Three decimal schedules and two subject-numeric ones. A count that moved without a \
            schedule being added means this lens has stopped reading their coverage blocks.
            """)
        #expect(eras.map(\.span.lowerBound) == eras.map(\.span.lowerBound).sorted())
        // The systems interleave in time rather than following one another cleanly: the decimal
        // file runs to 1963 and the subject-numeric one opens in 1963.
        #expect(eras.first?.system == .decimal)
        #expect(eras.last?.system == .subjectNumeric)
        #expect(eras.contains { $0.system == .subjectNumeric && $0.span.contains(1970) })
    }

    /// #1543: the 1963 handbook's schedule spans one year, and its heading printed that year as a
    /// range, "Subject-numeric file · 1963–1963". A one-year span prints the year once; every
    /// longer span still prints both ends.
    @Test("A one-year era prints its year once")
    func oneYearEraPrintsOneYear() throws {
        let eras = ArchivesClassAxis.eras()
        let single = eras.filter { $0.span.lowerBound == $0.span.upperBound }
        #expect(single.count == 1, "the 1963 Subject-Numeric schedule is the one-year era; got \(single.map(\.title))")
        #expect(single.first?.title == "Subject-numeric file · 1963")
        var ranged = 0
        for era in eras where era.span.lowerBound != era.span.upperBound {
            ranged += 1
            #expect(era.title.hasSuffix("\(era.span.lowerBound)–\(era.span.upperBound)"), "\(era.title)")
        }
        #expect(ranged == 4, "four eras span more than a year; read \(ranged)")
        #expect(!eras.contains { $0.title.contains("1963–1963") })
        // Through the type itself, for each system.
        let decimal = ArchivesClassAxis.FilingEra(id: "d", scheduleId: "s", system: .decimal, span: 1955...1955)
        #expect(decimal.title == "Decimal file · 1955")
        let subject = ArchivesClassAxis.FilingEra(id: "s", scheduleId: "s", system: .subjectNumeric, span: 1964...1973)
        #expect(subject.title == "Subject-numeric file · 1964–1973")
    }

    @Test("A volume straddling two schedules is counted in neither")
    func straddlingVolumesAreUnplaced() throws {
        let eras = ArchivesClassAxis.eras()
        let decimal = try #require(eras.first { $0.system == .decimal && $0.span.upperBound == 1949 })
        let fifties = try #require(eras.first { $0.system == .decimal && $0.span.lowerBound == 1950 })
        // 1948–1955 crosses the renumbering, where the same digits mean different things. Placing
        // it in either era would put its keys under a schedule that misreads half of them.
        #expect(ArchivesClassAxis.governs(decimal, 1948...1955) == false)
        #expect(ArchivesClassAxis.governs(fifties, 1948...1955) == false)
        // A volume wholly inside one schedule is placed.
        #expect(ArchivesClassAxis.governs(fifties, 1952...1958))
        // AND THE CLAMP: a volume opening before the decimal file existed is still placed in the
        // first schedule, because it holds no earlier keys to mislabel.
        #expect(ArchivesClassAxis.governs(decimal, 1861...1947))
    }

    /// A16 (#1691's third line, the owner's decision of 2026-10-20): the subject-numeric file
    /// closed in 1973, so a volume running past it holds no later key to mislabel and belongs to
    /// the 1964–1973 era, as a volume opening before 1963 belongs to the first. Measured on the
    /// manifest: 30 volumes, running from 1969 or later to 1974–1980, were unplaced for this
    /// alone. A volume straddling 1963 and 1964 still belongs to neither era, since Browse lists
    /// each edition by itself; one wholly after 1973 belongs to neither either.
    @Test("A volume running past 1973 is placed in the last subject-numeric era (A16)")
    func volumesRunningPastTheFileAreStillPlaced() throws {
        let eras = ArchivesClassAxis.eras()
        let first = try #require(eras.first { $0.system == .subjectNumeric && $0.span.upperBound == 1963 })
        let later = try #require(eras.first { $0.system == .subjectNumeric && $0.span.contains(1970) })
        #expect(ArchivesClassAxis.governs(later, 1969...1977), "frus1969-76v10's span")
        #expect(ArchivesClassAxis.governs(later, 1973...1976))
        #expect(ArchivesClassAxis.governs(later, 1964...1973))
        #expect(ArchivesClassAxis.governs(later, 1961...1969) == false, "crosses the editions")
        #expect(ArchivesClassAxis.governs(first, 1961...1969) == false)
        #expect(ArchivesClassAxis.governs(later, 1975...1980) == false, "wholly after the file")
        #expect(ArchivesClassAxis.governs(first, 1958...1963), "the floor clamp, as before")
        // Through the volume set the era lists.
        let coverage = [
            "past": ArchivalVolumeCoverage(firstYear: 1969, lastYear: 1977),
            "inside": ArchivalVolumeCoverage(firstYear: 1964, lastYear: 1968),
            "straddling": ArchivalVolumeCoverage(firstYear: 1961, lastYear: 1969),
            "after": ArchivalVolumeCoverage(firstYear: 1977, lastYear: 1980),
        ]
        #expect(ArchivesClassAxis.volumes(inEra: later, coverage: coverage) == ["past", "inside"])
        #expect(ArchivesClassAxis.volumes(inEra: first, coverage: coverage).isEmpty)
        // The ceiling is the table's own last year, not a constant in this file.
        #expect(ArchivesClassAxis.subjectNumericCeiling == 1973)
        #expect(ArchivesClassAxis.subjectNumericCeiling
                    == SubjectNumericLabelStore.shared?.schedules.map(\.endYear).max())
    }

    // MARK: What no era lists (row L175, the owner's answer 820)

    /// The caption's two paragraphs, at each count. It said that a volume spanning two schedules is in neither section, while 22
    /// volumes are in two, and nothing said how much is in none.
    @Test("The caption says how much no section lists, and nothing at none", arguments: [
        (14_947, 44, " Not listed: 14,947 documents in 44 volumes whose years don’t fit inside one period."),
        (14, 1, " Not listed: 14 documents in 1 volume whose years don’t fit inside one period."),
        (1, 1, " Not listed: 1 document in 1 volume whose years don’t fit inside one period."),
        (0, 0, ""),
    ])
    func captionSaysWhatIsNotListed(_ documents: Int, _ volumes: Int, _ expected: String) {
        let paragraphs = ArchivesClassAxis.caption(unlisted: .init(documents: documents, volumes: volumes))
        #expect(paragraphs == [
            "These are the classes of the Department of State’s central files that FRUS’s source notes cite. The meanings shown are from "
                + "the Department’s filing manuals. A class can mean different things in different filing periods, so each period has "
                + "its own section.",
            "The app puts a volume in the section for the years it covers. One that runs to 1963, when the Department changed systems, "
                + "can be in two." + expected,
        ])
    }

    /// Over the shipped data, what the sections list and what the caption says they don't is every document that cites a class.
    @Test("What no section lists is the rest of the documents that cite a class")
    func unlistedIsTheRest() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        let coverage = ArchivalVolumeCoverage.map(from: entries)
        let listed = ArchivesClassAxis.eras().reduce(0) { sum, era in
            sum + ArchivesClassAxis.rows(inEra: era, usage: usage, coverage: coverage).reduce(0) { $0 + $1.documents }
        }
        let all = usage.classKeys.reduce(0) { $0 + usage.documentsByVolume(forClassKey: $1).values.reduce(0, +) }
        let unlisted = ArchivesClassAxis.unlisted(usage: usage, coverage: coverage)
        #expect(listed > 100_000 && unlisted.documents > 0 && unlisted.volumes > 0, "listed \(listed), left \(unlisted)")
        #expect(listed + unlisted.documents == all, "listed \(listed), left \(unlisted.documents), of \(all)")
    }

    /// Counted by document: a volume that spans the renumbering of 1950 is in no section, and one of 1958 to 1963 is in the section for
    /// 1963 alone, so its documents that cite decimal classes are in none, as *FRUS*, 1961–1963, Volume XXII's are.
    @Test("What no section lists is counted by document, not by volume")
    func unlistedIsCountedByDocument() throws {
        let json = """
        {
          "schemaVersion": 1, "generated": "x",
          "volumes": ["inside", "straddling", "late"],
          "volumeNoteCounts": [5, 3, 6],
          "collectionIds": [], "classKeys": ["611.51", "POL 7"], "categories": [], "collections": [],
          "classes": [{"k": 0, "v": [0, 1, 2], "n": [5, 3, 4]}, {"k": 1, "v": [2], "n": [2]}],
          "volumeCategories": [],
          "coverage": {"volumesScanned": 3, "volumesWithNotes": 3, "noteCount": 14, "notesInACollection": 0,
                       "notesWithAClassKey": 14, "authorityCollectionCount": 1, "authorityCollectionsReached": 0}
        }
        """
        let usage = try JSONDecoder().decode(CollectionUsageIndex.self, from: Data(json.utf8))
        let coverage = ["inside": ArchivalVolumeCoverage(firstYear: 1951, lastYear: 1954),
                        "straddling": ArchivalVolumeCoverage(firstYear: 1948, lastYear: 1955),
                        "late": ArchivalVolumeCoverage(firstYear: 1958, lastYear: 1963)]
        #expect(ArchivesClassAxis.unlisted(usage: usage, coverage: coverage) == .init(documents: 7, volumes: 2))
        #expect(ArchivesClassAxis.unlisted(usage: usage, coverage: coverage.filter { $0.key == "inside" }) == .init(documents: 9, volumes: 2),
                "a volume with no years is in no section")
    }

    /// A class's page says which section it was opened from, and what its percentages are, for several volumes and for one.
    @Test("A class's page says what its percentages are")
    func classPageCaption() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let era = ArchivesClassAxis.FilingEra(id: "subject:1963", scheduleId: "1963", system: .subjectNumeric, span: 1963...1963)
        func caption(_ volumes: [String]) -> String? {
            ArchivesClassAxis.spec(for: .init(eraId: era.id, key: "SOC 14-1 S VIET", gloss: nil, glossAlternates: [], documents: 9, volumeIds: volumes),
                                   era: era, usage: usage).caption
        }
        #expect(caption(["frus1961-63v04", "frus1961-63v03"])
                == "Under Subject-numeric file · 1963, 2 volumes cite this class in their source notes. The volume with the most documents "
                + "comes first. Each percentage is the share of a volume’s source notes that cite the class.")
        #expect(caption(["frus1961-63v03"])
                == "Under Subject-numeric file · 1963, 1 volume cites this class in its source notes. The percentage is the share of the "
                + "volume’s source notes that cite the class.")
    }

    @Test("Each era admits only its own filing system's keys")
    func systemsDoNotMix() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self,
                                               from: Data(contentsOf: url))
        let coverage = ArchivalVolumeCoverage.map(from: entries)
        for era in ArchivesClassAxis.eras() {
            let rows = ArchivesClassAxis.rows(inEra: era, usage: usage, coverage: coverage)
            for row in rows {
                #expect(CollectionKeying.isSubjectNumericClass(row.key)
                        == (era.system == .subjectNumeric), """
                    \(row.key) listed under \(era.title), whose schedule cannot read it. Without \
                    the system test the section fills with unglossed rows that look like a \
                    failure of the labels rather than a category error.
                    """)
            }
        }
    }

    @Test("The same designator reads differently in two eras, which is the point")
    func oneKeyTwoReadings() throws {
        let eras = ArchivesClassAxis.eras()
        let early = try #require(eras.first {
            $0.system == .subjectNumeric && $0.span.upperBound == 1963
        })
        let later = try #require(eras.first {
            $0.system == .subjectNumeric && $0.span.contains(1970)
        })
        // The 1965 arrangement reused this designator and moved subversion to POL 23-7. A single
        // flat list would have to pick one of these and be wrong for the other era's documents.
        #expect(named("POL 24", early).name == "SUBVERSION. ESPIONAGE. SABOTAGE.")
        #expect(named("POL 24", later).name == "SANCTIONS")

        // The same holds across the 1950 decimal renumbering, on the class the reader is most
        // likely to meet.
        let preWar = try #require(eras.first { $0.system == .decimal && $0.span.upperBound == 1949 })
        let sixties = try #require(eras.first {
            $0.system == .decimal && $0.span.lowerBound == 1960
        })
        #expect(named("748.00", preWar).name == "British Africa and The World")
        #expect(named("748.00", sixties).name == "Poland — Political affairs")
    }

    @Test("The co-claimants come from the era's own schedule too")
    func alternatesFollowTheEraTheGlossCameFrom() throws {
        let eras = ArchivesClassAxis.eras()
        let preWar = try #require(eras.first { $0.system == .decimal && $0.span.upperBound == 1949 })
        let sixties = try #require(eras.first {
            $0.system == .decimal && $0.span.lowerBound == 1960
        })
        let subjectNumeric = try #require(eras.first { $0.system == .subjectNumeric })

        // `91` is Iran under the pre-1950 arrangement and India after the renumbering, and the
        // places filed under it differ with the name. Asking one schedule for the gloss and
        // another for its alternates would list one era's territories beside the other era's
        // country — the #1257 counterpart of the renumbering trap the gloss test above pins.
        #expect(named("891.00", preWar).otherNames.contains("Persia"))
        #expect(named("891.00", sixties).otherNames.contains("Mahe"))
        #expect(named("891.00", preWar).otherNames != named("891.00", sixties).otherNames)

        // The subject-numeric system has its own country table and no claimant question, so the
        // decimal lookup is refused by the SYSTEM, not by the key failing to parse. The fixture
        // has to collide for that to be tested: the 1963 subject-numeric era spans a single year
        // that the 1960–63 DECIMAL schedule also governs, so without the system guard a decimal
        // key asked under it comes back with India's territories.
        let sixtyThree = try #require(eras.first {
            $0.system == .subjectNumeric && $0.span.upperBound == 1963
        })
        #expect(named("891.00", sixtyThree).otherNames.isEmpty)
        #expect(named("POL 27 VIET S", subjectNumeric).otherNames.isEmpty)
    }

    /// Under the 1950–1959 and 1960–1963 schedules, a conference's file and a subject heading are listed with no place
    /// beside them (plan of record row L158; the owner's answer 703, decision 1109).
    ///
    /// Both later manuals file class 3 by conference and organization, and print `601` to `603`, and in 1950
    /// `501`, as subject headings with the countries after the point. Read as a
    /// class and a country, `396.1-GE`, the Geneva Conference of 1954, was the Philippines and `601.6111`, the Soviet
    /// Union's diplomatic representation in the United States, Outer Space. Asked with each era's own span, and over the rows it
    /// lists. Until row L215 they had no name, and since then they have the manuals' own.
    @Test("The 1950s' and 1960s' classes list a conference's file and a subject heading by their own names, and no place (L158, L215)")
    func laterErasNameNoPlaceForAConferenceOrASubjectHeading() throws {
        let eras = ArchivesClassAxis.eras()
        let fifties = try #require(eras.first { $0.system == .decimal && $0.span == 1950...1959 })
        let sixties = try #require(eras.first { $0.system == .decimal && $0.span == 1960...1963 })
        #expect(named("396.1-GE", fifties).name == "International conferences at Geneva")
        #expect(named("320", sixties).name == "United Nations General Assembly")
        #expect(named("601.6111", fifties).name == "Diplomatic representation of the Soviet Union in the United States")
        #expect(named("601.6111", fifties).otherNames.isEmpty)
        #expect(named("702.022", fifties).name == "Antarctic — Territory", """
            In class 7 the later manuals file by country throughout, and 02 is the Antarctic: its territorial file \
            keeps its place.
            """)

        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        let coverage = ArchivalVolumeCoverage.map(from: entries)
        let headings: [Int: Set<String>] = [1950: ["501", "601", "602", "603"], 1960: ["601", "602", "603"]]
        for era in [fifties, sixties] {
            let rows = ArchivesClassAxis.rows(inEra: era, usage: usage, coverage: coverage)
            let unread = rows.filter { row in
                let head = String(row.key.prefix { $0 != "." })
                return row.key.hasPrefix("3") || headings[era.span.lowerBound]?.contains(head) == true
            }
            let places = Set(try #require(DecimalClassLabelStore.shared).schedules.flatMap { $0.countries.values })
            let placed = unread.filter { row in
                !row.glossAlternates.isEmpty || row.countryNumber != nil || row.gloss.map { places.contains($0.components(separatedBy: " — ")[0]) } == true
            }
            #expect(placed.isEmpty, """
                \(era.title) lists \(placed.count) of its \(unread.count) conference files and subject headings beside a \
                place: \(placed.prefix(5).map { "\($0.key) \($0.gloss ?? "")" })
                """)
            let bare = unread.filter { $0.gloss == nil }
            #expect(unread.count > 50 && bare.count * 5 < unread.count && bare.allSatisfy { $0.documents < 3 },
                    "\(era.title) has no name for \(bare.map { "\($0.key) (\($0.documents))" })")
            // `400` is a subject heading as well, a country's export trade, and its files name the exporter (row L187).
            let exports = rows.filter { $0.key.hasPrefix("400.") }
            #expect(exports.count >= 4, "\(era.title) lists \(exports.map(\.key))")
            for row in exports where !row.key.hasPrefix("400.00") {
                #expect(row.gloss?.contains(" — ") == true, "\(row.key) reads \(row.gloss ?? "nil")")
            }
            #expect(!exports.contains { $0.gloss?.contains("The World") == true })
        }
    }

    /// Every decimal era lists a head of 00 in a relations class with no second country (plan of record row L158; the
    /// owner's answer 710).
    ///
    /// In a relations class, 7 under the 1910–1949 schedule and 6 under the later ones, a key names two countries, the
    /// second after the point. Code 00 is the World, so a head of 00 names no second: `700.00` was listed as *The World
    /// and The World* and `600.12` as *The World and Mexico*. Asked with each era's own span, over the rows it lists.
    /// 00 after the point is still a country. A subject can follow the World, as it can two countries: `600.0012` is *The World —
    /// Limitation of arms* (row L209).
    @Test("Every decimal era lists a head of 00 in a relations class with no second country (L158)")
    func decimalErasListTheWorldsFilesWithNoSecondCountry() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        let coverage = ArchivalVolumeCoverage.map(from: entries)
        let relationsClass = ["1910-1949": "7", "1950-1959": "6", "1960-1963": "6"]
        let eras = ArchivesClassAxis.eras().filter { $0.system == .decimal }
        #expect(eras.map(\.scheduleId).sorted() == relationsClass.keys.sorted())
        var listed = 0
        for era in eras {
            let worldHead = (relationsClass[era.scheduleId] ?? "") + "00"
            let rows = ArchivesClassAxis.rows(inEra: era, usage: usage, coverage: coverage)
                .filter { $0.key.prefix { $0 != "." } == worldHead }
            listed += rows.count
            let paired = rows.filter { $0.gloss != "The World" && $0.gloss?.hasPrefix("The World — ") != true }
            #expect(paired.isEmpty, """
                \(era.title) lists \(paired.count) of its \(rows.count) files under \(worldHead) beside a second \
                country: \(paired.map { "\($0.key) \($0.gloss ?? "nil") (\($0.documents))" })
                """)
        }
        #expect(listed > 0, "no era lists a file under a head of 00 to check")
        let early = try #require(eras.first { $0.scheduleId == "1910-1949" })
        #expect(named("711.00", early).name == "United States and The World")
    }

    /// The Department's manuals of 1950 and 1955 share the section for 1950–1959, and number transportation, trade and the United Nations'
    /// commissions differently. A row is named by the years of its own volumes there.
    @Test("The section for 1950–1959 names each class by its own volumes' years, and nearly all of them (L215)")
    func aRowIsNamedByItsOwnVolumes() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let coverage = ArchivalVolumeCoverage.map(from: try testManifestEntries())
        let fifties = try #require(ArchivesClassAxis.eras().first { $0.system == .decimal && $0.span == 1950...1959 })
        let rows = Dictionary(uniqueKeysWithValues: ArchivesClassAxis.rows(inEra: fifties, usage: usage, coverage: coverage).map { ($0.key, $0) })
        for (key, name) in [("795.00", "Korea — Political affairs"), ("740.5", "Europe — National defense"), ("974.7301", "Egypt — Rivers and canals"),
                            ("974.5301", "Egypt — Rivers and canals"), ("411.0041", "United States and The World — Trade relations"),
                            ("357.AC", "United Nations Conciliation Commission for Palestine"), ("711.56396", "United States — Bases in the Philippines"),
                            ("110.11-DU", "Secretary of State Dulles"), ("033.4111", "Visits of officials of Great Britain to the United States")] {
            #expect(rows[key]?.gloss == name, "\(key) reads \(rows[key]?.gloss ?? "nil")")
        }
        #expect(rows["795.00"]?.countryNumber == "95" && rows["795.00"]?.glossAlternates == ["Chosen"], "with the other name of Korea's number")
        #expect(rows.count == 2_289 && rows.values.count { $0.gloss != nil } == 2_223)
    }

    /// The Mac's list tells its rows apart by their identities, whatever section they are in. By the file's number alone, 1950–1959
    /// showed 1960–1963's count and name for a file that stands in both, or the first period's in each (L187's find 17, in 1.1.1 too).
    /// A pass here says the identities are right, and not what the Mac draws: `l187/tools/mac-periods.zsh` reads that.
    @Test("No two rows of the page share an identity, though a class of two periods has a row in each (L209)")
    func aRowIsOneOfThePage() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let coverage = ArchivalVolumeCoverage.map(from: try testManifestEntries())
        let sections = ArchivesClassAxis.eras().map { ArchivesClassAxis.rows(inEra: $0, usage: usage, coverage: coverage) }
        let rows = sections.flatMap { $0 }
        #expect(rows.count > 9_000 && Set(rows.map(\.id)).count == rows.count)
        let repeated = Dictionary(grouping: rows, by: \.key).values.filter { $0.count > 1 }
        #expect(repeated.count > 300, "precondition: \(repeated.count) classes stand in two sections or more")
        #expect(repeated.contains { Set($0.map(\.documents)).count > 1 && Set($0.map(\.gloss)).count > 1 }, "with other counts and other names")
    }

    @Test("Over the real corpus every era carries rows, and they are ordered and drillable")
    func realCorpusRows() throws {
        let usage = try #require(CollectionUsageIndexStore.shared)
        let url = try #require(Bundle.main.url(forResource: "manifest", withExtension: "json"))
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self,
                                               from: Data(contentsOf: url))
        let coverage = ArchivalVolumeCoverage.map(from: entries)
        var seen = 0
        for era in ArchivesClassAxis.eras() {
            let rows = ArchivesClassAxis.rows(inEra: era, usage: usage, coverage: coverage)
            guard !rows.isEmpty else { continue }
            seen += 1
            // Heaviest first, then by key — a total order, so the list is stable across launches.
            let ordered = rows.sorted {
                $0.documents == $1.documents ? $0.key < $1.key : $0.documents > $1.documents
            }
            #expect(rows.map(\.key) == ordered.map(\.key), "\(era.title) is not in a total order")
            #expect(rows.allSatisfy { $0.documents > 0 && !$0.volumeIds.isEmpty })

            let spec = ArchivesClassAxis.spec(for: rows[0], era: era, usage: usage)
            #expect(spec.volumeIds == rows[0].volumeIds)
            #expect(spec.caption?.isEmpty == false, "every counting axis owes a caption")
            #expect(spec.namesItselfInPage, "the caption says this class, and not which")
            #expect(spec.axisKey.hasPrefix("class:\(era.id):"))
        }
        #expect(seen >= 3, "only \(seen) eras carried any rows")
    }
}

// MARK: - AnalyticsMenusTests

/// The analytics' menus as the Mac draws them, Chronology's among them, and two outside the analytics, read from the source: on
/// an iPhone and an iPad, where these tests run, neither fault shows.
///
/// On the Mac a menu's button has an arrow of its own, so a label that drew one too had two, and a picker in a menu is a menu one
/// level down, so a menu of choices opened to a single item. 1.1.1 had the first in 11 of these menus, and the second in five: *Era*,
/// *Show* and *Count by* in Archival Analytics' ranking, and *Link strength* and *Central Files* in its network. Row L188 mended
/// those, and row L196 the three it left and the one more arrow: *Chart colors* in Corpus Analytics and in Chronology, the preview
/// length in a collection's *Add Documents*, and *Set tier* in an Archives Visit (the owner's answer 1035).
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): initial implementation
///   1.1 — 2026-12-30 (row L196): reads Chronology too, leaves out no menu, and takes `listedInMacMenu()` for the inline style, which
///          it is on the Mac alone; and two menus outside the analytics
@Suite("L188 — a menu in the analytics has one arrow on the Mac, and one level")
struct AnalyticsMenusTests {

    @Test("A menu whose label draws an arrow hides the Mac's, and one that is a picker alone lists its choices")
    func oneArrowAndOneLevel() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let files = AppSourceTree.swiftFiles(in: root, directories: ["FRUSExplorer/Analytics", "FRUSExplorer/SeriesAnalytics",
                                                                     "FRUSExplorer/Chronology"])
        let read = try files.map { (name: $0.lastPathComponent, menus: Self.menus(in: try String(contentsOf: $0, encoding: .utf8))) }
        var arrows = 0
        var choices = 0
        for (name, menus) in read {
            for menu in menus {
                if menu.drawsAnArrow {
                    arrows += 1
                    #expect(menu.modifiers.contains(".menuIndicator(.hidden)"), "\(name):\(menu.line) has two arrows on the Mac")
                }
                if menu.isOnePicker {
                    choices += 1
                    #expect(menu.listsItsChoices, "\(name):\(menu.line) opens to one item on the Mac")
                }
            }
        }
        #expect(arrows == 13 && choices == 9, "read \(arrows) menus whose label draws an arrow, and \(choices) that are one picker")
    }

    /// The preview length's picker is a view of its own, and an Archives Visit's filters are an iPhone's and an iPad's alone, so
    /// neither file is one the scan above can read whole.
    @Test("Add Documents' preview length lists its choices, and Set tier in an Archives Visit has one arrow")
    func theTwoOutsideTheAnalytics() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func menus(_ file: String) throws -> [MenuCall] {
            Self.menus(in: try String(contentsOf: root.appending(path: "FRUSExplorer/\(file)"), encoding: .utf8))
        }
        let length = try menus("Collections/CollectionAddDocumentsSheet.swift").filter { $0.content.contains("SnippetLengthOverridePicker(") }
        #expect(length.map(\.listsItsChoices) == [true], "the preview length opens to one item on the Mac")
        let tier = try menus("TripPacket/ArchiveVisitEditorView.swift").filter(\.drawsAnArrow)
        #expect(tier.map { $0.modifiers.contains(".menuIndicator(.hidden)") } == [true], "Set tier has two arrows on the Mac")
    }

    /// The style is the Mac's alone: an iPhone and an iPad list such a picker's choices at once, and in that style they would put
    /// its name over them.
    @Test("listedInMacMenu() is the inline style on the Mac, and nothing elsewhere")
    func listedInMacMenuIsTheMacsAlone() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let theme = try String(contentsOf: root.appending(path: "FRUSExplorer/Theme/FRUSTheme.swift"), encoding: .utf8)
        let start = try #require(theme.range(of: "func listedInMacMenu() -> some View {"))
        let body = try #require(WindowTargetingTests.balancedBlock(in: theme, from: start.lowerBound))
        let lines = body.split(separator: "\n").dropFirst().dropLast().map { $0.trimmingCharacters(in: .whitespaces) }
        #expect(lines == ["#if os(macOS)", "pickerStyle(.inline)", "#else", "self", "#endif"])
    }

    /// One `Menu` in a source.
    struct MenuCall {
        /// The line it begins on.
        let line: Int
        /// What it holds, in its braces.
        let content: Substring
        /// Its label's closure, or nothing.
        let label: Substring
        /// The modifiers after it.
        let modifiers: Substring

        /// Whether the label has an arrow in it: its own, or the one that both of Archival Analytics' chips draw.
        var drawsAnArrow: Bool { ["\"chevron.", "chip(", "chipLabel("].contains { label.contains($0) } }

        /// Whether the picker in it lists its choices at the menu's first level on the Mac.
        var listsItsChoices: Bool { [".pickerStyle(.inline)", ".listedInMacMenu()"].contains { content.contains($0) } }

        /// Whether a picker is all it holds.
        var isOnePicker: Bool {
            let held = String(content.dropFirst().dropLast())
            let start = AnalyticsMenusTests.afterComments(in: held, from: held.startIndex)
            guard held[start...].hasPrefix("Picker("),
                  let arguments = WindowTargetingTests.balancedBlock(in: held, from: start, open: "(", close: ")") else { return false }
            var end = arguments.endIndex
            while let next = held[end...].firstIndex(where: { !$0.isWhitespace }),
                  held[next] == "{" || held[next...].hasPrefix("label:"),
                  let closure = WindowTargetingTests.balancedBlock(in: held, from: next) { end = closure.endIndex }
            let after = AnalyticsMenusTests.modifiers(in: held, from: end).endIndex
            return AnalyticsMenusTests.afterComments(in: held, from: after) == held.endIndex
        }
    }

    /// Every `Menu { … } label: { … }` in a source, in its order.
    static func menus(in source: String) -> [MenuCall] {
        source.ranges(of: "Menu {").compactMap { found in
            let before = found.lowerBound == source.startIndex ? " " : source[source.index(before: found.lowerBound)]
            let line = source[..<found.lowerBound].split(separator: "\n", omittingEmptySubsequences: false)
            guard !(before.isLetter || before.isNumber || "._".contains(before)), line.last?.contains("//") != true,
                  let content = WindowTargetingTests.balancedBlock(in: source, from: found.lowerBound) else { return nil }
            var end = content.endIndex
            var label = source[end..<end]
            let next = afterComments(in: source, from: end)
            if source[next...].hasPrefix("label:"), let closure = WindowTargetingTests.balancedBlock(in: source, from: next) {
                label = closure
                end = closure.endIndex
            }
            return MenuCall(line: line.count, content: content, label: label, modifiers: modifiers(in: source, from: end))
        }
    }

    /// The run of modifiers at `start`, each with its arguments and its closure, with the comments and the compiler's conditions
    /// between them.
    static func modifiers(in source: String, from start: String.Index) -> Substring {
        var end = start
        while true {
            let dot = afterComments(in: source, from: end)
            guard dot < source.endIndex, source[dot] == "." else { return source[start..<end] }
            let name = source[source.index(after: dot)...].prefix { $0.isLetter || $0.isNumber || $0 == "_" }
            end = name.endIndex
            if end < source.endIndex, source[end] == "(",
               let arguments = WindowTargetingTests.balancedBlock(in: source, from: end, open: "(", close: ")") { end = arguments.endIndex }
            if source[end...].hasPrefix(" {"), let closure = WindowTargetingTests.balancedBlock(in: source, from: end) { end = closure.endIndex }
        }
    }

    /// The first place at or after `start` that isn't space, a comment to the end of its line, or a compiler's condition.
    static func afterComments(in source: String, from start: String.Index) -> String.Index {
        var place = start
        while let next = source[place...].firstIndex(where: { !$0.isWhitespace }) {
            guard source[next] == "#" || source[next...].hasPrefix("//") else { return next }
            place = source[next...].firstIndex(of: "\n") ?? source.endIndex
        }
        return source.endIndex
    }
}

#if canImport(UIKit)
// MARK: - NarrowControlsTests

/// A control whose names don't fit its row is a menu, and segments wherever they do (row L188, #2382). An iPhone cut all five
/// names over a document's cross-reference graph, both of Person Analytics' values, and *Provenance Types* on a screen
/// narrower than an iPhone 17's.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): initial implementation
@Suite("L188 — names that don't fit side by side are in a menu (#2382)")
@MainActor
struct NarrowControlsTests {

    /// What a row 32 points narrower than the screen leaves on an iPhone SE, an iPhone 17e and an iPhone 17.
    private static let rows: [(name: String, width: CGFloat)] = [("SE", 343), ("17e", 358), ("17", 370)]

    @Test("The rule's width lies between the rows that cut a name and the one that didn't")
    func theRulesWidth() {
        let lenses = SegmentedNames.width(ArchivesIndexView.Lens.allCases.map(\.label))
        #expect(lenses > 358 && lenses <= 370, "\(lenses): Provenance Types was whole on an iPhone 17 alone")
        #expect(SegmentedNames.width(["1 hop", "2 hops", "3 hops"]) > 100, "three names, and not one")
        #expect(SegmentedNames.width(["Raw count", "% of documents"]) == SegmentedNames.width(["% of documents", "Raw count"]))
    }

    @Test("At the rule's width every name is whole, whichever is chosen, and a little less cuts one")
    func theRulesWidthIsEnough() async throws {
        let sets = [ArchivesIndexView.Lens.allCases.map(\.label), ["Timeline", "Network"], ["1 hop", "2 hops", "3 hops"], ["Raw count", "% of documents"]]
        func cut(_ names: [String], chosen: Int, width: CGFloat) async throws -> [String] {
            let host = try HostedView(Picker("", selection: .constant(chosen)) {
                ForEach(names.indices, id: \.self) { Text(verbatim: names[$0]).tag($0) }
            }.pickerStyle(.segmented).frame(width: width), in: WarningColorContrastTests.Setting.all[0])
            defer { host.close() }
            try await Task.sleep(for: .milliseconds(80))
            host.window.layoutIfNeeded()
            let drawn = Self.names(in: Self.all(UISegmentedControl.self, in: host.window))
            #expect(Set(drawn.compactMap(\.text)) == Set(names), "the control drew \(drawn.map(\.text))")
            return drawn.filter(Self.isCut).compactMap(\.text)
        }
        for names in sets {
            for chosen in names.indices {
                #expect(try await cut(names, chosen: chosen, width: SegmentedNames.width(names)).isEmpty, "\(names), with \(names[chosen]) chosen")
            }
        }
        // A control: this test can see a cut.
        #expect(try await cut(sets[0], chosen: 0, width: SegmentedNames.width(sets[0]) - 4.5) == ["Provenance Types"])
    }

    @Test("Archives shows segments with every name whole on an iPhone 17, and a menu on a narrower one")
    func archivesControl() async throws {
        for (name, row) in Self.rows {
            let host = try HostedView(
                ArchivesIndexView(entries: [], onSelectCategory: { _ in }, onSelectCollection: { _ in })
                    .frame(width: row + 32).environment(AppState()), in: WarningColorContrastTests.Setting.all[0])
            defer { host.close() }
            try await Task.sleep(for: .milliseconds(600))
            host.window.layoutIfNeeded()
            let controls = Self.all(UISegmentedControl.self, in: host.window)
            #expect(controls.isEmpty == (name != "17"), "\(name): \(controls.count) segmented controls")
            for label in Self.names(in: controls) { #expect(!Self.isCut(label), "\(name) cuts \(label.text ?? "")") }
        }
    }

    @Test("At the largest text size the menu wraps, where one that kept its width made the page wider than an iPhone")
    func theMenuKeepsToItsRow() {
        func width(_ view: some View) -> CGFloat { Self.size(of: view.dynamicTypeSize(.accessibility5), 343).width }
        let menu = ChoiceMenu(label: "Browse By", choices: [(name: "Provenance Types", tag: 0)], chosen: .constant(0))
        #expect(width(menu) <= 343, "\(width(menu)) of the 343 an iPhone SE has")
        #expect(width(menu.fixedSize()) > 343, "a control: the name has no room on one line, so there is something to wrap")
    }

    @Test("The cross-reference graph's bar is one line from an iPhone SE up, two on a narrower page, and never wider than its page")
    func graphsBar() {
        let widths = stride(from: CGFloat(320), through: 1_000, by: 5)
        for size in [UserInterfaceSizeClass.compact, .regular] {
            let oneLine = Self.size(of: Self.graphsBar(size), 1_000).height
            let wrapped = widths.filter { $0 >= 375 && Self.size(of: Self.graphsBar(size), $0).height > oneLine + 1 }
            #expect(wrapped.isEmpty, "\(size): a name takes a second line at \(wrapped)")
            // Display Zoom makes an iPhone 320 points wide. The depth goes under the layout there, a line of its own and 8 points.
            let tallest = widths.filter { $0 < 375 }.map { Self.size(of: Self.graphsBar(size), $0).height }.max() ?? 0
            #expect(tallest <= oneLine + 32, "\(size): \(tallest) for two lines, where one is \(oneLine)")
            for type in [DynamicTypeSize.large, .xxxLarge, .accessibility1, .accessibility5] {
                let wider = widths.filter { Self.size(of: Self.graphsBar(size).dynamicTypeSize(type), $0).width > $0 + 0.5 }
                #expect(wider.isEmpty, "\(size), \(type): the bar is wider than its page at \(wider)")
            }
        }
    }

    @Test("A menu that shares its row out equally wraps on an iPhone SE, though the row has room: what the bar is held to")
    func aSharedRowWraps() {
        func row(keepingWidths: Bool) -> some View {
            let timeline = ChoiceMenu(label: "Graph layout", choices: [(name: "Timeline", tag: 0)], chosen: .constant(0))
            let depth = HStack(spacing: 8) {
                Text("Depth:").font(.subheadline).fixedSize()
                ChoiceMenu(label: "Reference depth", choices: [(name: "1 hop", tag: 0)], chosen: .constant(0))
            }
            return HStack(spacing: 12) {
                if keepingWidths { timeline.fixedSize(); depth.fixedSize() } else { timeline; depth }
                Spacer(minLength: 0)
                Color.clear.frame(width: 88, height: 10)
            }
        }
        #expect(Self.size(of: row(keepingWidths: false), 343).height > Self.size(of: row(keepingWidths: true), 343).height + 10)
        #expect(Self.size(of: row(keepingWidths: true), 343).width <= 343.5, "the row has room for each at its own width")
    }

    @Test("Where the graph's bar is segments, in an iPad's narrow window and its wide one, each name is whole")
    func graphsSegments() async throws {
        var segmented: [CGFloat] = []
        for width in stride(from: CGFloat(400), through: 760, by: 20) {
            let host = try HostedView(Self.graphsBar(.compact).frame(width: width), in: WarningColorContrastTests.Setting.all[0])
            defer { host.close() }
            try await Task.sleep(for: .milliseconds(150))
            host.window.layoutIfNeeded()
            let names = Self.names(in: Self.all(UISegmentedControl.self, in: host.window))
            if !names.isEmpty { segmented.append(width) }
            for name in names { #expect(!Self.isCut(name), "\(width) cuts \(name.text ?? "")") }
        }
        #expect(segmented.first.map { $0 > 402 && $0 < 560 } == true, "segments from \(segmented.first ?? 0): menus on an iPhone, and not on an iPad")
        #expect(segmented.last == 760)
    }

    @Test("Person Analytics' values are a menu on an iPhone, and segments with both names whole where there's room")
    func valuesControl() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("L188-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("index.sqlite")
        // The page draws its charts' controls once it has the people to chart, and an index with none will do.
        let pipeline = try IndexingPipeline(fts5Store: FTS5Store(databaseURL: url), databaseURL: url, volumesDirectory: folder, concurrencyLimit: 1)
        let state = AppState()
        state.personMentionStore = try PersonMentionStore(databaseURL: url)
        let names = Set(PersonTrajectoryNormalization.allCases.map(\.pickerLabel))
        var segmented: [CGFloat] = []
        for width in [CGFloat(375), 390, 402] + stride(from: CGFloat(420), through: 760, by: 20) {
            let host = try HostedView(PersonAnalyticsView().environment(\.horizontalSizeClass, .compact).environment(state).frame(width: width),
                                      in: WarningColorContrastTests.Setting.all[0])
            defer { host.close() }
            try await Task.sleep(for: .milliseconds(250))
            host.window.layoutIfNeeded()
            let drawn = Self.all(UISegmentedControl.self, in: host.window).flatMap { Self.all(UILabel.self, in: $0) }.filter { names.contains($0.text ?? "") }
            if !drawn.isEmpty { segmented.append(width) }
            for name in drawn { #expect(!Self.isCut(name), "\(width) cuts \(name.text ?? "")") }
        }
        withExtendedLifetime(pipeline) {}
        #expect(segmented.first.map { $0 > 402 && $0 < 560 } == true, "segments from \(segmented.first ?? 0): menus on an iPhone, and not on an iPad")
        #expect(segmented.last == 760)
    }

    /// The bar over the graph, on a page of one width class.
    private static func graphsBar(_ size: UserInterfaceSizeClass) -> some View {
        GraphControlBar(vm: CrossReferenceGraphViewModel(centralDocumentId: "d1", centralVolumeId: "vol1"), content: .constant(.list))
            .environment(\.horizontalSizeClass, size)
    }

    /// The size `view` takes on a page `width` points wide.
    private static func size(of view: some View, _ width: CGFloat) -> CGSize {
        UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 2_000))
    }

    /// The labels that draw the names of `controls`.
    private static func names(in controls: [UISegmentedControl]) -> [UILabel] {
        controls.flatMap { all(UILabel.self, in: $0) }.filter { !($0.text ?? "").isEmpty }
    }

    /// Whether a label draws its text short: it's drawn once more, alone, as wide as it is and again with room to spare, and the
    /// two are compared. Widths can't say it. One name was cut that was a third of a point too wide, and another a seventh too
    /// wide wasn't.
    private static func isCut(_ label: UILabel) -> Bool {
        func ink(_ width: CGFloat) -> Data? {
            let copy = UILabel(frame: CGRect(x: 0, y: 0, width: width, height: label.bounds.height))
            copy.attributedText = label.attributedText
            copy.lineBreakMode = label.lineBreakMode
            copy.textAlignment = .left
            copy.allowsDefaultTighteningForTruncation = label.allowsDefaultTighteningForTruncation
            let page = CGRect(x: 0, y: 0, width: label.bounds.width + 60, height: label.bounds.height)
            return UIGraphicsImageRenderer(bounds: page).image { copy.layer.render(in: $0.cgContext) }.pngData()
        }
        return ink(label.bounds.width) != ink(label.bounds.width + 40)
    }

    private static func all<View: UIView>(_ type: View.Type, in view: UIView) -> [View] {
        ((view as? View).map { [$0] } ?? []) + view.subviews.flatMap { all(type, in: $0) }
    }
}
#endif
