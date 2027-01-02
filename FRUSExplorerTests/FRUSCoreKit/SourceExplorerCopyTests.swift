// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SourceNoteKit as a module of its own; Xcode compiles it into the app.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - SourceExplorerCopyTests

/// Source Explorer's sentences that follow what a source note gives, each form against the state it is for (row L175, the owner's
/// answers 806 to 809).
///
/// Each was a `Text` inside a private view builder until then, so what no test could ask is what these ask: that a sentence
/// pointing at a row "above" is printed only where the row is, that a document the National Archives doesn't hold isn't
/// requested from it, and that one roll isn't "these rolls".
///
/// Version history:
///   1.0 — 2026-12-23: row L175
///   1.1 — 2026-12-28: row L187, a roll whose title misprints a year
@Suite("Source Explorer's sentences")
struct SourceExplorerCopyTests {

    // MARK: What kind of source it is

    @Test("Only a library the National Archives runs is a presidential library")
    func libraryType() {
        for library in ["Johnson Library", "Nixon Presidential Materials", "Harry S. Truman Library", "Hoover Library"] {
            #expect(SourceExplorerCopy.libraryTypeValue(repository: library) == "Presidential Library", "\(library)")
            #expect(SourceExplorerCopy.libraryRowLabel(repository: library) == "Library", "\(library)")
        }
        for other in ["Library of Congress", "National Defense University", "Hoover Institution", "Naval Historical Center"] {
            #expect(SourceExplorerCopy.libraryTypeValue(repository: other) == "Library or Archive", "\(other)")
            #expect(SourceExplorerCopy.libraryRowLabel(repository: other) == "Repository", "\(other)")
        }
    }

    @Test("The Paris Peace Conference's records aren't the State Department's central files")
    func centralFilesType() {
        #expect(SourceExplorerCopy.centralFilesTypeValue(recordGroup: "RG-59") == "State Dept. Central Files (RG 59)")
        #expect(SourceExplorerCopy.centralFilesTypeValue(recordGroup: "RG-256") == "Paris Peace Conference Records (RG 256)")
        // The record group the parser gives a real note of the conference, not one written for this test.
        guard case .centralFiles(let group, _) = SourceNoteParser().parse("Paris Peace Conf. 180.03101/45") else {
            Issue.record("the conference's note is no central file"); return
        }
        #expect(SourceExplorerCopy.centralFilesTypeValue(recordGroup: group).hasPrefix("Paris Peace Conference Records"))
    }

    /// The record group that the parser gives each note, so that the row says what the note says.
    @Test("The Type row names whose lot it is", arguments: [
        ("Source: Department of State, S/P Files: Lot 69 D 121, BNSP 1962. Top Secret.", "State Dept. Lot File"),
        ("Bangkok Embassy Files, Lot 67 F 117: 350 SEATO", "State Dept. Post Records Lot File (RG 84)"),
        // Not the Department's lots: frus1958-60v06 d95 and frus1961-63v07 d57.
        ("Source: Washington National Records Center, RG 330, OSD Files: Lot 63 A 1770, McElroy Letters. Top Secret.", "Lot File"),
        ("Source: Washington National Records Center, RG 383, ACDA/DD Files: Lot 77 A 17, McGeorge Bundy. Secret.", "Lot File"),
        // The Department's, though the National Archives keeps it in Record Group 43 now.
        ("CFM Files: Lot M-88: CFM London Documents", "State Dept. Lot File"),
    ])
    func lotType(_ note: String, _ expected: String) {
        guard case .lotFile(let group, _, _) = SourceNoteParser().parse(note) else { Issue.record("no lot in \(note)"); return }
        #expect(SourceExplorerCopy.lotFileTypeValue(noteRecordGroup: group) == expected, "\(note): \(group ?? "no group")")
    }

    @Test("A lot whose note gives no record group is called the Department's, as before")
    func lotTypeWithNoGroup() {
        #expect(SourceExplorerCopy.lotFileTypeValue(noteRecordGroup: nil) == "State Dept. Lot File")
    }

    // MARK: What to give an archivist

    /// "The file number above" is said only with a number above, and no sentence says that the note gives the document's date,
    /// which 1.5% of the decimal file's notes do.
    @Test("A request points at a number above only where the app shows one")
    func requestsPointAtWhatIsShown() {
        let numbered = [SourceExplorerCopy.centralFilesRequest(fileIdentifier: "611.93/7–554"),
                        SourceExplorerCopy.subjectNumericRequest(designation: "POL 27 VIET S")]
            + custodies.map { SourceExplorerCopy.foreignPolicyFile(custody: $0, fileIdentifier: "P820123–0667").request }
        let without = [SourceExplorerCopy.centralFilesRequest(fileIdentifier: nil),
                       SourceExplorerCopy.subjectNumericRequest(designation: nil)]
            + custodies.map { SourceExplorerCopy.foreignPolicyFile(custody: $0, fileIdentifier: nil).request }
        for sentence in numbered { #expect(sentence.contains(" above"), "\(sentence)") }
        for sentence in without {
            #expect(!sentence.contains(" above"), "\(sentence)")
            #expect(sentence.contains("the whole note"), "\(sentence)")
        }
        for sentence in numbered + without {
            #expect(!sentence.contains("from the source note"), "\(sentence)")
            #expect(sentence.contains("the document’s date"), "\(sentence)")
        }
        #expect(Set(numbered + without).count == 9, "a Subject-Numeric note with no designation shares the central files' sentence")
    }

    // MARK: The Central Foreign Policy File

    /// Every custody, as `CaseIterable` would give them.
    private let custodies: [ForeignPolicyFileCustody] = [.nationalArchives, .stateDepartmentByDate, .stateDepartmentByFilm]

    /// The rule against real notes. The film decides only for a document from before 1980, a D- or an N-Reel alone doesn't, and
    /// neither does a number that a remark cites.
    @Test("The Department of State holds what is dated from 1980 on, or filmed from 1980 on", arguments: [
        ("Source: Department of State, Central Foreign Policy File, P820123–0667. Secret.", 1982, ForeignPolicyFileCustody.stateDepartmentByDate),
        ("Source: Department of State, Central Foreign Policy File. Secret.", 1980, .stateDepartmentByDate),
        // frus1977-80v19 d479, and the same with a dash after the letter (frus1969-76ve12 d133's form).
        ("Source: National Archives, RG 59, Central Foreign Policy File, P800005–0443. Secret; Nodis.", 1979, .stateDepartmentByFilm),
        ("Source: National Archives, RG 59, Central Foreign Policy Files, P–820123–1427. Secret; Nodis.", 1973, .stateDepartmentByFilm),
        // frus1977-80v21 d109: a digit too many, so the app shows no number, and the year is still there to read.
        ("Source: National Archives, RG 59, Central Foreign Policy File, P8501901–1668. Secret; Nodis.", 1977, .stateDepartmentByFilm),
        ("Source: National Archives, RG 59, Central Foreign Policy File, P780123–0667. Secret.", 1978, .nationalArchives),
        // Both kinds: the Archives holds the earlier film.
        ("Source: National Archives, RG 59, Central Foreign Policy File, P840076–0684, D780225–0373. Secret.", 1978, .nationalArchives),
        ("Source: National Archives, RG 59, Central Foreign Policy File, D800123–0667. Secret.", 1979, .nationalArchives),
        ("Source: National Archives, RG 59, Central Foreign Policy File. Secret.", 1978, .nationalArchives),
        // Another telegram's number, in a remark.
        ("Source: National Archives, RG 59, Central Foreign Policy File, D750110–1006. Secret. Telegram 3961 is ibid., P820123–0695.", 1975, .nationalArchives),
    ])
    func custody(note: String, year: Int, expected: ForeignPolicyFileCustody) {
        #expect(ForeignPolicyFileCustody(note: note, year: year) == expected)
        #expect(expected.isStateDepartment == (expected != .nationalArchives))
        // With no year known, the film alone decides.
        #expect(ForeignPolicyFileCustody(note: note, year: nil)
                == (SourceNoteParser.citesOnlyFilmFrom1980(note) ? .stateDepartmentByFilm : .nationalArchives))
    }

    @Test("A document the Department of State holds is never requested from the National Archives")
    func foreignPolicyFileText() {
        let archives = SourceExplorerCopy.foreignPolicyFile(custody: .nationalArchives, fileIdentifier: "P780123–0667")
        #expect(archives.typeValue == "State Dept. Central Foreign Policy File (1973–1979)")
        #expect(archives.request.hasPrefix("To request the original record from NARA, give them the file identifier above."))
        #expect(archives.offersAAD)
        // The D-Reels are a backup copy, still classified, so no printout of them is offered.
        #expect(archives.resourcesNote.contains("P-Reels and N-Reels") && !archives.resourcesNote.contains("D-Reels"))

        let from1980 = SourceExplorerCopy.foreignPolicyFile(custody: .stateDepartmentByDate, fileIdentifier: "P820123–0667")
        #expect(from1980.typeValue == "State Dept. Central Foreign Policy File (from 1980 on)")
        #expect(!from1980.offersAAD, "the AAD database stops at 1979")
        #expect(!from1980.resourcesNote.contains("AAD"))

        let filmed = SourceExplorerCopy.foreignPolicyFile(custody: .stateDepartmentByFilm, fileIdentifier: "P800005–0443")
        #expect(filmed.typeValue == archives.typeValue)
        #expect(filmed.offersAAD && filmed.resourcesNote.contains("dated through 1979"))

        for custody in custodies where custody.isStateDepartment {
            for number in ["P820123–0667", nil] {
                let request = SourceExplorerCopy.foreignPolicyFile(custody: custody, fileIdentifier: number).request
                #expect(request.contains("send the Department a request under the Freedom of Information Act"), "\(request)")
                #expect(!request.contains("from NARA"), "\(request)")
            }
        }
    }

    // MARK: The National Archives' pages by period

    /// One sentence stood under all five links and fitted none: the page for 1910–1963 only describes the purport indexes, and the
    /// one for 1906–1910 has no manual.
    @Test("The sentence under a filing period's link says what that page has")
    func findingAidsNotes() {
        func note(_ year: Int, _ id: String? = nil) -> String {
            SourceExplorerCopy.findingAidsNote(for: NARACatalogClient(keyProvider: NoKey()).centralFilesPage(year: year, fileIdentifier: id))
        }
        #expect(note(1898) == "The linked NARA page describes the finding aids for this period.")
        #expect(note(1908, "13329/6–7") == note(1898))
        #expect(note(1951, "794.00/5–151").hasPrefix("The filing manual for this period is available on the linked NARA page, which also describes the purport indexes."))
        #expect(note(1963, "POL 27 VIET S").hasPrefix("The filing manuals for this period are available on the linked NARA page."))
        #expect(note(1963, "611.61/1–263") == note(1951, "794.00/5–151"), "a decimal number of January 1963 is the decimal file's")
        #expect(note(1990) == "The linked NARA page covers the central files of 1973 to 1979, and says that the Department of State still holds later ones.")
        // One page for each, and every page has a sentence.
        #expect(Set(CentralFilesPage.allCases.map(SourceExplorerCopy.findingAidsNote(for:))).count == 4)
    }

    /// The Department kept two files in 1910, and the year alone gave every document of it the second one's period, page and manual
    /// (row L175, the owner's answer 821). The number's form tells which file a document is in, and a case number that a document
    /// dated earlier cites was given to it later.
    @Test("A document's file number says which of 1910's two files it is in", arguments: [
        (1910, "11302/123A", CentralFilesPage.numericalFile, "1906–1910", nil),
        (1910, "23905–1", .numericalFile, "1906–1910", nil),
        (1910, "893.77/800", .decimalFile, "1910–1929", "manual-1910-49.pdf"),
        (1910, "811B.5034", .decimalFile, "1910–1929", "manual-1910-49.pdf"),
        (1910, nil, .decimalFile, "1910–1929", "manual-1910-49.pdf"),
        (1911, "815/1245A", .decimalFile, "1910–1929", "manual-1910-49.pdf"),
        (1909, "10044/128", .numericalFile, "1906–1910", nil),
        (1905, "2160", .numericalFile, "1906–1910", nil),
        (1905, nil, .countrySeries, "1789–1906", nil),
    ] as [(Int, String?, CentralFilesPage, String, String?)])
    func filesOf1910(_ year: Int, _ id: String?, _ page: CentralFilesPage, _ period: String, _ manual: String?) {
        let client = NARACatalogClient(keyProvider: NoKey())
        #expect(client.centralFilesPage(year: year, fileIdentifier: id) == page)
        #expect(client.decimalFilePeriodURL(year: year, fileIdentifier: id).lastPathComponent == page.rawValue)
        #expect(client.decimalFilePeriodLabel(year: year, fileIdentifier: id) == period)
        #expect(client.filingManualURL(year: year, fileIdentifier: id)?.lastPathComponent == manual)
    }

    /// The rule behind the digitized rolls, the page, its label and its manual. The Department opened the decimal file in the middle of
    /// 1910, so both files hold that year's documents, and the number tells which.
    @Test("Which documents are in the Numerical File", arguments: [
        (1907, "4478/1", true), (1909, "10044/128", true),
        (1910, "11302/123A", true), (1910, "893.77/800", false), (1910, "File No. 811.0412/6", false),
        (1911, "4478/1", false),
        // Dated before the file began, and filed in it later: *FRUS*, 1907.
        (1905, "2160", true),
    ] as [(Int, String, Bool)])
    func numericalFileRule(_ year: Int, _ number: String, _ expected: Bool) {
        #expect(NARACatalogClient(keyProvider: NoKey()).isNumericalFile(year: year, fileIdentifier: number) == expected, "\(year), \(number)")
    }

    /// The link and the sentence come from one rule, so they can't be about different pages.
    @Test("The period's link opens the page its sentence is about")
    func pageAndLinkAgree() {
        let client = NARACatalogClient(keyProvider: NoKey())
        for (year, id) in [(1898, nil), (1908, "13329/6–7"), (1951, "794.00/5–151"), (1963, "611.61/1–263"), (1963, "POL 27 VIET S"),
                           (1970, "POL 27 VIET S"), (1976, nil)] as [(Int, String?)] {
            #expect(client.decimalFilePeriodURL(year: year, fileIdentifier: id).lastPathComponent
                    == client.centralFilesPage(year: year, fileIdentifier: id).rawValue, "\(year) \(id ?? "")")
        }
    }

    /// A key provider with no key: these pages are asked for without one.
    private struct NoKey: NARACatalogKeyProvider {
        func naraCatalogAPIKey() async throws -> String? { nil }
        func recordNARACatalogAPICall() async {}
    }

    // MARK: A document with no source note

    /// The Numerical File began in August 1906, and 892 of the documents the second sentence is on are from before then.
    @Test("A document with no source note is told how the Department filed in its year")
    func likelyFiling() {
        let before = SourceExplorerCopy.likelyFiling(year: 1885), after = SourceExplorerCopy.likelyFiling(year: 1908)
        #expect(before == "Until August 1906, the Department of State filed its diplomatic correspondence by country. Those records are at the National Archives, in Record Group 59.")
        #expect(after?.contains("From then to 1910, its main file was the Numerical File, arranged by case number.") == true)
        #expect(after == SourceExplorerCopy.likelyFiling(year: 1906) && after == SourceExplorerCopy.likelyFiling(year: 1910))
        #expect(SourceExplorerCopy.likelyFiling(year: 1911) == nil && SourceExplorerCopy.likelyFiling(year: nil) == nil)
    }

    // MARK: Rolls and scans

    @Test("One roll holds the file, and of several, one does")
    func rolls() {
        #expect(SourceExplorerCopy.numericalFileRolls(fileIdentifier: "13329/6–7", rollCount: 1)
                == "This digitized roll holds File No. 13329/6–7. Its documents are filed in numeric order by case, so page through the images to find it.")
        #expect(SourceExplorerCopy.numericalFileRolls(fileIdentifier: "1271/469", rollCount: 4)
                == "File No. 1271/469 is on one of these digitized rolls. Their documents are filed in numeric order by case, so page through the images to find it.")
    }

    @Test("Scans that overlap, and a class that is only partly scanned, at one and at several")
    func scans() {
        #expect(SourceExplorerCopy.overlappingScans(fileIdentifier: "763.72/1003", rangeCount: 3)
                == "NARA’s scans overlap here, and 3 of its scanned file ranges cover 763.72/1003. The narrowest comes first, because it’s the most specific.")
        #expect(SourceExplorerCopy.classOnlyPartlyScanned(fileIdentifier: "763.72/10", decimalClass: "763.72", rangeCount: 110)
                == "NARA has scanned 110 file ranges in decimal class 763.72, but none covers 763.72/10. This class is only partly scanned.")
        #expect(SourceExplorerCopy.classOnlyPartlyScanned(fileIdentifier: "763/72112", decimalClass: "763", rangeCount: 1)
                == "NARA has scanned 1 file range in decimal class 763, but it doesn’t cover 763/72112. This class is only partly scanned.")
    }

    /// A roll is shown by its title in the NARA Catalog, and 165 of those misprint a year. The page says so under each, and gives the
    /// days the roll covers in the reader's own region's form. 13 more print their dates backwards, with nothing beside them to say
    /// which year is wrong, and get no such sentence: it would give a day in 1888 as the roll's first and one in 1869 as its last.
    @Test("A roll whose title misprints a year has its own days under it, and no other roll does")
    func misprintedRollTitles() throws {
        func roll(_ title: String, _ start: String?, _ end: String?, misprints: Bool? = true) -> CountryRoll {
            CountryRoll(naId: "1", title: title, geoKeys: ["greece"], startISO: start, endISO: end, catalogURL: "u",
                        fileUnitNaId: nil, fileUnitTitle: nil, titleMisprintsYear: misprints)
        }
        let american = Locale(identifier: "en_US"), british = Locale(identifier: "en_GB")
        // General Read's letters from Athens of August 1876 are on it.
        let greece = roll("Feb. 26-Aug. 19, 1878", "1876-02-26", "1876-08-19")
        #expect(SourceExplorerCopy.misprintedRollTitle(greece, locale: american)
                == "The NARA Catalog’s title for this roll misprints a year. The roll covers February 26 to August 19, 1876.")
        #expect(SourceExplorerCopy.misprintedRollTitle(greece, locale: british)
                == "The NARA Catalog’s title for this roll misprints a year. The roll covers 26 February to 19 August 1876.")
        let peru = roll("Apr. 15, 1800-Mar. 31, 1891", "1890-04-15", "1891-03-31")
        #expect(SourceExplorerCopy.misprintedRollTitle(peru, locale: american)
                == "The NARA Catalog’s title for this roll misprints a year. The roll covers April 15, 1890, to March 31, 1891.")

        #expect(SourceExplorerCopy.misprintedRollTitle(roll("Aug. 17, 1861 - Sept. 2, 1863", "1861-08-17", "1863-09-02", misprints: nil)) == nil)
        #expect(SourceExplorerCopy.misprintedRollTitle(roll("Feb. 26-Aug. 19, 1878", nil, "1876-08-19")) == nil, "it has no first day to give")
        #expect(SourceExplorerCopy.misprintedRollTitle(roll("June 5, 1858-May 25, 1858", "1858-06-05", "1858-05-25")) == nil,
                "its days run backwards, so they aren't what it covers")

        // The file the app ships.
        let rolls = try #require(CentralFilesIndexStore.shared).countrySeries.flatMap(\.rolls)
        let marked = rolls.filter { $0.titleMisprintsYear == true }
        #expect(marked.count == 165, "of \(rolls.count) rolls")
        for roll in marked {
            #expect(SourceExplorerCopy.misprintedRollTitle(roll, locale: american)?.hasSuffix(".") == true, "\(roll.naId) \(roll.title)")
        }
        #expect(marked.contains { $0.naId == "189247067" }, "Greece's roll of 1876")
        #expect(!rolls.contains { $0.titleMisprintsYear == false }, "the mark is absent where the title is right")
        let backwards = rolls.filter { roll in roll.startISO.flatMap { start in roll.endISO.map { start > $0 } } ?? false }
        #expect(!backwards.isEmpty, "guard is vacuous")
        for roll in backwards {
            #expect(roll.titleMisprintsYear == nil && SourceExplorerCopy.misprintedRollTitle(roll) == nil, "\(roll.naId) \(roll.title)")
        }
    }

    /// The Catalog calls twelve rolls `No Title`, so a letter on one was said to have none. Their days are the University of Colorado's
    /// (the owner's answer 1106), and the sentence says so, since the reader who opens the roll finds no dates there.
    @Test("A roll that the Catalog gives no title has a name and its days, and whose list says so (L214)")
    func untitledRolls() throws {
        func roll(_ title: String, _ start: String?, _ end: String?, from list: String? = "University of Colorado") -> CountryRoll {
            CountryRoll(naId: "1", title: title, geoKeys: ["central america"], startISO: start, endISO: end, catalogURL: "u",
                        fileUnitNaId: nil, fileUnitTitle: nil, datesFrom: list)
        }
        let american = Locale(identifier: "en_US")
        // Mr. Baker's letters from Managua of September 1896 are on the first, and Mr. Merry's from there of 1897 on the second.
        let baker = roll("No Title", "1896-01-04", "1896-10-26"), merry = roll("No Title", "1896-11-02", "1897-09-30")
        #expect(SourceExplorerCopy.rollName(baker) == "Untitled roll")
        #expect(SourceExplorerCopy.untitledRoll(baker, locale: american)
                == "The NARA Catalog gives this roll no title. It covers January 4 to October 26, 1896, by the University of Colorado’s list of the film.")
        #expect(SourceExplorerCopy.untitledRoll(baker, locale: Locale(identifier: "en_GB"))?.contains("4 January to 26 October 1896") == true)
        #expect(SourceExplorerCopy.untitledRoll(merry, locale: american)
                == "The NARA Catalog gives this roll no title. It covers November 2, 1896, to September 30, 1897, by the University of Colorado’s list of the film.")
        // Its own title is what a roll goes by wherever it has one.
        let titled = roll("38/Central America/Guatemala/and/Honduras", "1896-01-01", "1897-02-28", from: nil)
        #expect(SourceExplorerCopy.rollName(titled) == titled.title && SourceExplorerCopy.untitledRoll(titled) == nil)
        #expect(SourceExplorerCopy.untitledRoll(roll("No Title", nil, nil, from: nil)) == nil, "it has no days to give")

        // The file the app ships: each of the twelve lies between the titled rolls on either side of it on the film.
        let despatches = try #require(CentralFilesIndexStore.shared?.series(category: .despatches)).rolls
        let film = despatches.filter { $0.geoKeys.contains("central america") }.sorted { (Int($0.naId) ?? 0) < (Int($1.naId) ?? 0) }
        #expect(film.count == 93)
        let untitled = film.indices.filter { film[$0].isUntitled }
        #expect(untitled.count == 12 && despatches.filter { $0.datesFrom != nil }.count == 12)
        for place in untitled {
            let roll = film[place], first = try #require(roll.startISO), last = try #require(roll.endISO)
            #expect(first <= last && SourceExplorerCopy.untitledRoll(roll, locale: american) != nil, "\(roll.naId)")
            // `69/Part 2`, one claim's papers of December 8, 1900, stands inside its neighbors' days.
            let before = try #require(film[..<place].last { !$0.isUntitled && $0.naId != "188501086" }?.endISO)
            #expect(before < first, "\(roll.naId) begins on \(first), and the roll before ends on \(before)")
            let after = film[place...].first { !$0.isUntitled && $0.naId != "188501086" }
            if let after = after?.startISO, after > last { continue }
            // Guatemala's three end where the files by country do, and the other mission's rolls of 1891 follow them.
            #expect(last <= "1906-08-14" && after?.startISO?.hasPrefix("1891") == true, "\(roll.naId) ends on \(last)")
        }
    }

    // MARK: Archival Neighbors

    private let states: [SourceExplorerPanels.RelatedEmptyState] = [.noNeighbors, .subjectNumericNoNeighbors, .subjectNumericUnkeyed,
                                                                    .unmatched, .noSourceNote]

    /// Each reason for an empty list has a sentence of its own, and the two Subject-Numeric ones name the file, which until #1543 the
    /// panel's own sentence denied.
    @Test("Source Explorer says why there are no archival neighbors, in a sentence for each reason")
    func noNeighbors() {
        let sentences = states.map(SourceExplorerCopy.noNeighbors) + [SourceExplorerCopy.neighborsUnavailable]
        #expect(Set(sentences).count == sentences.count)
        for state in [SourceExplorerPanels.RelatedEmptyState.subjectNumericNoNeighbors, .subjectNumericUnkeyed] {
            #expect(SourceExplorerCopy.noNeighbors(state).contains("Subject-Numeric File"))
        }
        #expect(SourceExplorerCopy.noNeighbors(.noSourceNote) == "This document has no source note, so the app can’t match it to other documents.")
        #expect(SourceExplorerCopy.neighborsUnavailable.contains("the search index didn’t answer"))
        // "Related documents" is another feature's name.
        for sentence in sentences { #expect(!sentence.contains("related documents"), "\(sentence)") }
        // What the app can match, in the panel and in the list alike.
        for sentence in [SourceExplorerCopy.noNeighbors(.unmatched), SourceExplorerCopy.emptyNeighborsList(.documentUnmatched, isScoped: false)] {
            for kind in ["a lot number", "a central-files number", "a film number", "a CIA job number", "a series in a record group", "a library’s collection"] {
                #expect(sentence.contains(kind), "\(kind): \(sentence)")
            }
        }
    }

    /// Every kind the two sentences above name is one the app has a key for.
    @Test("The app matches each kind of source its sentence says it matches", arguments: [
        "Source: Department of State, S/S–NSC Files: Lot 63 D 351, NSC 5429 Series. Top Secret.",
        "Source: Department of State, Central Files, 611.93/7–554. Secret.",
        "Source: National Archives, RG 59, Central Foreign Policy File, N760031–0012. Secret.",
        "Source: Central Intelligence Agency, DCI Files, Job 80B01285A, Box 11, Folder 9. Secret.",
        "Source: National Archives, RG 218, Records of the Chairman, Box 29. Secret.",
        "Source: Johnson Library, National Security File, Country File, Vietnam, Box 12. Secret.",
    ])
    func theAppMatchesWhatItSays(note: String) {
        #expect(SourceExplorerPanels.relatedEmptyState(for: SourceNoteParser().parse(note), note: note) == .noNeighbors)
    }

    @Test("An empty list says whether the source is a document's own, whether it looked in a scope, and whether it could look")
    func emptyLists() {
        let reasons = SourceExplorerCopy.EmptyNeighborsList.allCases
        #expect(SourceExplorerCopy.emptyNeighborsList(.document, isScoped: false)
                == "No other document in your indexed volumes cites this archival source. You can index more volumes and look again.")
        #expect(SourceExplorerCopy.emptyNeighborsList(.document, isScoped: false) == SourceExplorerCopy.noNeighbors(.noNeighbors),
                "the panel and the list say one thing of one document")
        #expect(SourceExplorerCopy.emptyNeighborsList(.source, isScoped: false)
                == "No document in your indexed volumes cites this archival source. You can index more volumes and look again.")
        for reason in [SourceExplorerCopy.EmptyNeighborsList.document, .source] {
            #expect(SourceExplorerCopy.emptyNeighborsList(reason, isScoped: true).hasSuffix("Choose All volumes to search everything you’ve indexed."))
        }
        // Neither depends on where the list looked.
        for reason in [SourceExplorerCopy.EmptyNeighborsList.documentUnmatched, .failed] {
            #expect(SourceExplorerCopy.emptyNeighborsList(reason, isScoped: true) == SourceExplorerCopy.emptyNeighborsList(reason, isScoped: false))
        }
        #expect(Set(reasons.flatMap { r in [true, false].map { SourceExplorerCopy.emptyNeighborsList(r, isScoped: $0) } }).count == 6)
        // Indexing more volumes helps only where the document could be matched.
        for reason in reasons {
            let sentence = SourceExplorerCopy.emptyNeighborsList(reason, isScoped: false)
            #expect(sentence.contains("index more volumes") == (reason == .document || reason == .source), "\(sentence)")
        }
    }

    @Test("What a list leaves out, at one and at several")
    func notShown() {
        #expect(SourceExplorerCopy.neighborsNotShown(1) == "Not shown: 1 more document that shares this source.")
        #expect(SourceExplorerCopy.neighborsNotShown(1_204) == "Not shown: \(1_204.formatted()) more documents that share this source.")
    }

    // MARK: Finding aids

    /// The curators' notes were shown under **Finding Aid** until row L175: "As above.", and how a page's address was guessed.
    @Test("Every curated finding aid has a sentence for the reader, and none is its curator's note")
    func findingAidsHaveReaderNotes() throws {
        let entries = try #require(CuratedLibraryResolutionsStore.shared).entries
        #expect(entries.count > 150, "guard is vacuous: \(entries.count) rows")
        for entry in entries {
            let where_ = "\(entry.repository), \(entry.collection), \(entry.subCollection ?? "—")"
            let note = try #require(entry.resolution.readerNote, "\(where_) has none")
            #expect(note.hasSuffix("."), "\(where_): \(note)")
            #expect(note != entry.resolution.rationale, "\(where_) shows its curator's note")
            #expect(!note.contains("`") && !note.contains("citation segment") && !note.lowercased().contains("slug"), "\(where_): \(note)")
        }
    }

    #if !SWIFT_PACKAGE // reads the app's views' source
    /// The two views are hand-kept twins, so the one row is shared: a roll listed another way would lose its sentence on one of them.
    @Test("Both views list a country's rolls through the one row that says where a title misprints a year")
    func bothViewsShareTheRollsRow() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "FRUSExplorer/SourceExplorer")
        for name in ["SourceExplorerView.swift", "MacSourceExplorerView.swift"] {
            let text = try String(contentsOf: root.appending(path: name), encoding: .utf8)
            let rows = text.components(separatedBy: "ForEach(resolution.rolls) { roll in").dropFirst()
            #expect(rows.count == 1, "\(name) lists a country's rolls in \(rows.count) places")
            for row in rows {
                #expect(row.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("CountryRollLink(roll: roll)"), "\(name)")
            }
        }
        let shared = try String(contentsOf: root.appending(path: "ConfidenceChip.swift"), encoding: .utf8)
        #expect(shared.contains("SourceExplorerCopy.misprintedRollTitle(roll) ?? SourceExplorerCopy.untitledRoll(roll)"))
        #expect(shared.contains("Label(SourceExplorerCopy.rollName(roll), systemImage: \"film\")"), "a roll with no title would be a link called No Title")
    }

    /// The app's own list of the libraries' collections needs no key, and until it had answered the page said *NARA Catalog API Key Required*
    /// over a library's document (row L214). `knownKey` is `nil` until then, which `CatalogSearchState.content(hasKey:)` shows as a spinner.
    @Test("Both views wait for the libraries' own list before they say that a key is required (L214)")
    func bothViewsWaitForTheLibraries() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "FRUSExplorer/SourceExplorer")
        for name in ["SourceExplorerView.swift", "MacSourceExplorerView.swift"] {
            let text = try String(contentsOf: root.appending(path: name), encoding: .utf8)
            #expect(text.contains("private var knownKey: Bool? { resolution?.isLibraryAnswerPending ?? true ? nil : hasAPIKey }"), "\(name)")
            let asked = text.components(separatedBy: "catalog.content(hasKey:").dropFirst()
            #expect(asked.count == 1 && asked.allSatisfy { $0.prefix(36).contains("knownKey") }, "\(name) shows what the catalog has in \(asked.count) places")
        }
    }
    #endif
}
