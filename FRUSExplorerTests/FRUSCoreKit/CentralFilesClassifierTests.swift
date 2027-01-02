// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - CentralFilesClassifierTests

/// Tests for classifying pre-1906 documents into a Central Files series and resolving the
/// result against the bundled index, using the five reference-data documents (Docs 1–5).
struct CentralFilesClassifierTests {

    // MARK: Classification (dateline + chapter → series + country)

    @Test("Despatch: U.S. mission abroad → high-confidence despatches")
    func classifiesDespatch() throws {
        // Doc 4 (frus1905/d544) and Doc 5 (frus1876/d311).
        let d4 = CentralFilesClassifier.classify(
            header: "Minister Griscom to the Secretary of State.",
            dateline: "American Legation, Tokyo, March 14, 1905.",
            chapterCountry: "Japan")
        #expect(d4.count == 1)
        #expect(d4.first?.category == .despatches)
        #expect(d4.first?.geoKeys == ["japan"])
        #expect(d4.first?.confidence == .high)

        let d5 = CentralFilesClassifier.classify(
            header: "No. 302. Mr. Rublee to Mr. Fish.",
            dateline: "Legation of the United States, Berne, September 28, 1875.",
            chapterCountry: "Switzerland")
        #expect(d5.first?.category == .despatches)
        #expect(d5.first?.geoKeys == ["switzerland"])
    }

    @Test("Note from: foreign legation in Washington → high-confidence notesFrom")
    func classifiesNoteFrom() {
        // Doc 2 (frus1894/d815).
        let d2 = CentralFilesClassifier.classify(
            header: "Dr. Lobo to Mr. Gresham.",
            dateline: "Legation of Venezuela, Washington, October 26, 1893.",
            chapterCountry: "Venezuela")
        #expect(d2.count == 1)
        #expect(d2.first?.category == .notesFrom)
        #expect(d2.first?.geoKeys == ["venezuela"])
        #expect(d2.first?.confidence == .high)
    }

    // MARK: Dateline year extraction (issue #215 — the pre-1906 gate)

    #if !SWIFT_PACKAGE // DocumentView and MacDocumentView, whose extractYear it reads, are the app's
    @Test("extractYear parses 18xx datelines so pre-1906 docs reach country-series resolution")
    @MainActor
    func extractYearCoversPre1906Datelines() {
        // Route to whichever platform's extractor is compiled; both must behave identically.
        func year(_ dateline: String?) -> Int? {
            #if os(iOS)
            return DocumentView.extractYear(from: dateline)
            #elseif os(macOS)
            return MacDocumentView.extractYear(from: dateline)
            #else
            return nil
            #endif
        }

        // The regression: an 1862 dateline used to yield nil under the 20th-century-only regex,
        // tripping the `year < 1906` guard and suppressing the reel-level country-series section.
        #expect(year("Department of State, Washington, November 30, 1862.") == 1862)
        // Other pre-1906 reference datelines (Docs 1/4/5 in the classifier fixtures).
        #expect(year("Department of State, Washington, July 6, 1863.") == 1863)
        #expect(year("Legation of the United States, Berne, September 28, 1875.") == 1875)
        #expect(year("American Legation, Tokyo, March 14, 1905.") == 1905)
        // Boundaries around the pre-1906 / numerical-file (1906–1910) / modern branches.
        #expect(year("Washington, January 1, 1899.") == 1899)
        #expect(year("Washington, January 1, 1900.") == 1900)
        #expect(year("Washington, January 1, 1906.") == 1906)
        #expect(year("Washington, January 1, 1910.") == 1910)
        // Upper bound: 2029 accepted, 2030 rejected.
        #expect(year("Washington, January 1, 2029.") == 2029)
        #expect(year("Meeting held in room 2030.") == nil)
        // Out of range: pre-1800 (FRUS starts 1861) and no year at all.
        #expect(year("An antique note dated 1799.") == nil)
        #expect(year("Department of State, Washington.") == nil)
        // A stray 4-digit token BEFORE the real "Month D, YYYY" (e.g. a telegram/file number
        // in a footnote-bearing dateline blob) must not hijack the year: the strict date parse
        // wins, so this resolves to 1905, not the leading 1805 (issue #215 review hardening).
        #expect(year("Ref. telegram No. 1805. Tokyo, March 14, 1905.") == 1905)
    }
    #endif

    @Test("Department of State outbound → ambiguous instruction / note-to candidates")
    func classifiesDeptOutbound() {
        // Doc 1 (instruction) and Doc 3 (note to) both date from the Department of State.
        let d1 = CentralFilesClassifier.classify(
            header: "Mr. Seward to Mr. Adams.",
            dateline: "Department of State, Washington, July 6, 1863.",
            chapterCountry: "Great Britain")
        #expect(d1.map(\.category) == [.instructions, .notesTo])
        #expect(d1.allSatisfy { $0.geoKeys == ["great britain"] })
        #expect(d1.allSatisfy { $0.confidence == .medium })

        let d3 = CentralFilesClassifier.classify(
            header: "No. 407. Mr. Evarts to Dr. Aceval.",
            dateline: "Department of State, Washington, November 13, 1878.",
            chapterCountry: "Paraguay")
        #expect(d3.map(\.category) == [.instructions, .notesTo])
        #expect(d3.first?.geoKeys == ["paraguay"])
    }

    @Test("Consular despatch → consular series keyed on the dateline post city (Phase 3)")
    func classifiesConsular() {
        // Doc 8: consular despatch from Havana. Geo is the post city, not the FRUS chapter.
        let c = CentralFilesClassifier.classify(
            header: "Mr. Springer to Mr. Uhl.",
            dateline: "Consulate-General, of the United States, Havana, June 19, 1895.",
            chapterCountry: "Spain")
        #expect(c.count == 1)
        #expect(c.first?.category == .consularDespatches)
        #expect(c.first?.geoKeys == ["havana"])
        #expect(c.first?.confidence == .high)
    }

    @Test("Consular post city extraction handles the comma and 'at' dateline forms")
    func consularPostKeyExtraction() {
        #expect(CentralFilesClassifier.consularPostKey(
            fromDateline: "Consulate-General, of the United States, Havana, June 19, 1895.") == "havana")
        #expect(CentralFilesClassifier.consularPostKey(
            fromDateline: "American Consulate, Amoy, March 2, 1899.") == "amoy")
        #expect(CentralFilesClassifier.consularPostKey(
            fromDateline: "Consulate of the United States at Canton, July 4, 1860.") == "canton")
        #expect(CentralFilesClassifier.consularPostKey(fromDateline: "no consulate city here") == nil)
    }

    @Test("No resolvable country → no classification")
    func noCountryNoClassification() {
        let none = CentralFilesClassifier.classify(
            header: "Mr. X to Mr. Y.",
            dateline: "American Legation, Tokyo, March 14, 1905.",
            chapterCountry: nil)
        #expect(none.isEmpty)
    }

    @Test("Bare-city foreign dateline (no 'Legation' marker) → despatch")
    func classifiesBareCityDespatch() {
        // frus1864p3/d6: U.S. Minister Dayton to Secretary Seward, datelined only "Paris…".
        let d6 = CentralFilesClassifier.classify(
            header: "Mr. Dayton to Mr. Seward.",
            dateline: "Paris, December 11, 1863.",
            chapterCountry: "France")
        #expect(d6.count == 1)
        #expect(d6.first?.category == .despatches)
        #expect(d6.first?.geoKeys == ["france"])
        #expect(d6.first?.confidence == .medium)

        // A Washington / Department dateline must NOT be swept into the despatch fallback.
        let outbound = CentralFilesClassifier.classify(
            header: "Mr. Seward to Mr. Dayton.",
            dateline: "Department of State, Washington, December 11, 1863.",
            chapterCountry: "France")
        #expect(outbound.map(\.category) == [.instructions, .notesTo])
    }

    // MARK: Dateline date parsing

    @Test("Parses the sent date from a dateline, ignoring a Received clause")
    func parsesDatelineDate() {
        #expect(CentralFilesClassifier.datelineDateISO(
            from: "Legation of the United States, Buenos Ayres, February 3, 1900.") == "1900-02-03")
        #expect(CentralFilesClassifier.datelineDateISO(
            from: "Legation of the United States, Berne, September 28, 1875. (Received October 14.)") == "1875-09-28")
        #expect(CentralFilesClassifier.datelineDateISO(from: "no date here") == nil)
    }

    // MARK: Chapter-country resolution from volume structure

    @Test("documentSectionPath returns the full ancestor chain, including a nested country")
    func resolvesSectionPath() {
        // Mirrors the real "Papers Relating to Foreign Affairs" nesting: a compilation
        // wraps the country chapter, whose subject subchapters hold the documents.
        let subchapter = VolumeSection(
            sectionId: "sc1", divType: "subchapter",
            title: "Correspondence respecting the capture of the Saxon.",
            documentIds: ["d229"], subsections: [])
        let country = VolumeSection(
            sectionId: "ch1", divType: "chapter", title: "Great Britain.",
            documentIds: [], subsections: [subchapter])
        let compilation = VolumeSection(
            sectionId: "comp1", divType: "compilation", title: "Correspondence.",
            documentIds: [], subsections: [country])
        let structure = VolumeStructure(volumeId: "frus1864p1", sections: [compilation])

        // The country sits in the middle of the chain — a flat top-level lookup would miss it.
        #expect(CentralFilesClassifier.documentSectionPath(in: structure, documentId: "d229")
                == ["Correspondence.", "Great Britain.", "Correspondence respecting the capture of the Saxon."])
        #expect(CentralFilesClassifier.documentSectionPath(in: structure, documentId: "d999").isEmpty)
    }

    // MARK: End-to-end against the bundled index

    @Test("Classification + bundled index resolve the reference docs to their golden rolls")
    func resolvesReferenceDocsEndToEnd() throws {
        let index = try #require(CentralFilesIndexStore.shared)

        // Doc 5: despatch / Switzerland / 1875-09-28 → roll 189376306.
        let d5 = CentralFilesClassifier.classify(
            header: "Mr. Rublee to Mr. Fish.",
            dateline: "Legation of the United States, Berne, September 28, 1875.",
            chapterCountry: "Switzerland").first
        let d5cat = try #require(d5)
        let d5rolls = index.series(category: d5cat.category)?
            .rolls(geoKey: d5cat.geoKeys[0], dateISO: "1875-09-28") ?? []
        #expect(d5rolls.contains { $0.naId == "189376306" })

        // Doc 1: instruction / Great Britain / 1863-07-06 → roll 149311973 (the instruction
        // candidate; the note-to candidate may also match a GB roll — both are shown).
        let instr = CentralFilesClassifier.classify(
            header: "Mr. Seward to Mr. Adams.",
            dateline: "Department of State, Washington, July 6, 1863.",
            chapterCountry: "Great Britain").first { $0.category == .instructions }
        let instrCat = try #require(instr)
        let instrRolls = index.series(category: instrCat.category)?
            .rolls(geoKey: "great britain", dateISO: "1863-07-06") ?? []
        #expect(instrRolls.contains { $0.naId == "149311973" })

        // Doc 2: note from / Venezuela / 1893-10-26 → roll 188287901.
        let nf = index.series(category: .notesFrom)?
            .rolls(geoKey: "venezuela", dateISO: "1893-10-26") ?? []
        #expect(nf.contains { $0.naId == "188287901" })
    }

    @Test("Bare-city Paris despatch resolves to the France despatch roll (NAID 188687259)")
    func resolvesParisDespatchEndToEnd() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        // frus1864p3/d6 — datelined only "Paris…", so the despatch fallback applies.
        let c = try #require(CentralFilesClassifier.classify(
            header: "Mr. Dayton to Mr. Seward.",
            dateline: "Paris, December 11, 1863.",
            chapterCountry: "France").first)
        #expect(c.category == .despatches)
        let dateISO = CentralFilesClassifier.datelineDateISO(from: "Paris, December 11, 1863.")
        #expect(dateISO == "1863-12-11")
        let rolls = index.series(category: c.category)?
            .rolls(geoKey: c.geoKeys[0], dateISO: dateISO) ?? []
        // "Oct. 23, 1863 – June 8, 1864" — the roll that holds the document's date.
        #expect(rolls.contains { $0.naId == "188687259" })
    }

    /// A roll the bundled index dated by one bound, or by two inverted, matched every day on its open side, or every
    /// day at all (L105, #2070): a lookup of Mexico's despatches on 15 July 1865 listed 50 rolls, 44 of them dated by
    /// their end alone, and every lookup of Austria's listed two inverted ones. The index now reads the rolls' dates
    /// from their titles in full, and the rolls beside them in their file unit, so a lookup lists the rolls that cover
    /// the day.
    @Test("A dated lookup lists the rolls that cover the day (#2070)")
    func datedLookupListsTheRollsThatCoverTheDay() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        let despatches = try #require(index.series(category: .despatches))
        // The register of 1823–1906, and Volume 30 (June 26, 1863–July 31, 1867).
        #expect(despatches.rolls(geoKey: "mexico", dateISO: "1865-07-15").map(\.naId) == ["189098328", "189113792"])
        // January 1864–December 1865. `Apr. 1, 1865-Sept. 30, 1666` was listed with it until row L187, and is of 1885 and 1886.
        #expect(despatches.rolls(geoKey: "austria", dateISO: "1865-07-15").map(\.naId) == ["189207217"])
        #expect(despatches.rolls(geoKey: "austria", dateISO: "1885-06-17").map(\.naId) == ["189220198"])
        // Volume 13-14, June 24, 1863–October 27, 1865.
        #expect(index.series(category: .notesFrom)?.rolls(geoKey: "mexico", dateISO: "1865-07-15").map(\.naId)
                == ["188142848"])
        // What neither the titles nor the neighbours date stays in the guards' hands (`CountryRoll.matchesDates`): a
        // regenerated index that brings the class back fails here. 2026-12-29: 8 rolls with one bound, 13 inverted,
        // of 6,654 (they were 406 and 155 until L105, and 9 and 22 until L187).
        let rolls = index.countrySeries.flatMap(\.rolls)
        let oneBound = rolls.filter { ($0.startISO == nil) != ($0.endISO == nil) }.count
        let inverted = rolls.filter { roll in roll.startISO.flatMap { start in roll.endISO.map { start > $0 } } ?? false }
            .count
        #expect(oneBound <= 8, "\(oneBound) rolls with one bound")
        #expect(inverted <= 13, "\(inverted) inverted rolls")
    }

    /// The catalogue's titles take a 6 for an 8, and an 8 for a 6, so some print their dates backwards, and the guard above offered
    /// such a roll to every letter within ten years of either date. The rolls beside it say which year is wrong (row L187).
    /// Venezuela's two of 1862 to 1866, `June 18, 1882-Dec. 15, 1863` and `Jan. 4, 1884-July 13, 1868`, were on the lists of 229
    /// letters from outside their days, and the Chilean legation's letters of 1867 and 1868 were given another's roll.
    @Test("A roll whose title runs backwards is offered for its own days, where the rolls beside it show them (row L187)")
    func aBackwardsTitleIsReadBetweenItsNeighbors() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        let despatches = try #require(index.series(category: .despatches)), notes = try #require(index.series(category: .notesFrom))
        let ours = ["188947939", "188948291"]
        for (day, roll) in [("1863-03-01", "188947939"), ("1865-07-15", "188948291")] {
            #expect(despatches.rolls(geoKey: "venezuela", dateISO: day).map(\.naId).filter(ours.contains) == [roll], "\(day)")
        }
        for day in ["1861-07-27", "1872-06-01", "1883-03-01", "1885-05-05", "1892-01-01"] {
            #expect(!despatches.rolls(geoKey: "venezuela", dateISO: day).contains { ours.contains($0.naId) }, "\(day)")
        }
        // Señores Gana and Medina to Mr. Seward, June 23, 1867 (`frus1867p2` d168), and Mr. Martinez's of October 1881.
        #expect(notes.rolls(geoKey: "chile", dateISO: "1867-06-23").map(\.naId) == ["188234458"])
        #expect(notes.rolls(geoKey: "chile", dateISO: "1881-10-28").map(\.naId) == ["188235142"])
    }

    /// `frus1866p2` d250, Kirk's despatch from Buenos Aires of 24 February 1866, as the full index at version 78
    /// stores it (#2258). The 40 rolls of *Despatches from United States Ministers to Argentina, 1817-1906* were keyed
    /// by their file unit's whole title, whose spelled-out *United States* the generator's lead did not strip, and the
    /// 27 rolls keyed `argentina` are single telegrams with no date. So no dated lookup of Argentina's despatches
    /// found a roll, and the despatch had no home at all.
    @Test("A despatch from Buenos Aires finds its rolls of Despatches from United States Ministers to Argentina (#2258)")
    func aBuenosAiresDespatchFindsItsRolls() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Kirk to Mr. Seward.", dateline: "Legation of the United States, Buenos Ayres, February 24, 1866.",
            sectionPath: ["Correspondence.", "Argentine Republic."], index: index, roster: .empty)
        #expect(homes.map(\.classification.category) == [.despatches], "\(homes)")
        #expect(homes.first?.classification.geoKeys == ["argentina"])
        // The register of 1823–1906, and Volume 15, 2 January 1864 to 16 May 1866.
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["188917414", "188924704"])
        // Every roll of the file unit answers for Argentina, and none keeps the title as its place.
        let despatches = try #require(index.series(category: .despatches))
        let unit = despatches.rolls.filter { $0.fileUnitNaId == "177380735" }
        #expect(unit.count == 40)
        #expect(unit.allSatisfy { $0.geoKeys == ["argentina"] }, "\(Set(unit.map(\.geoKeys)))")
        #expect(!index.countrySeries.flatMap(\.rolls).contains { roll in
            roll.geoKeys.contains { $0.hasPrefix("despatches from") }
        }, "a place that is a file unit's title")
    }

    /// A foreign legation's chapter decides the documents printed in it (1.3), so the country chapter above it
    /// may not answer for them with its guess that a letter datelined abroad is a U.S. despatch. Measured over a
    /// full index at version 78, the walk from the root let that guess answer for 294 documents in 21 volumes'
    /// legation chapters. #2258's index added three: notes from the Argentine legation in New York, which had
    /// found their legation's notes only because Argentina's despatches could not be found.
    @Test("A note from the Argentine legation keeps its legation's notes once Argentina's despatches can be found (L138)")
    func anArgentineLegationNoteKeepsItsNotes() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        // frus1881 d12.
        let homes = CentralFilesClassifier.documentHomes(
            header: "No. 12. Mr. Carrié to Mr. Blaine.",
            dateline: "Argentine Legation, New York, November 28, 1881. (Received November 29.)",
            sectionPath: ["Argentine Republic.", "Correspondence with the legation of the Argentine Republic at Washington."],
            index: index, roster: .empty)
        #expect(homes.map(\.classification.category) == [.notesFrom], "\(homes)")
        #expect(homes.first?.classification.geoKeys == ["argentina"])
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["188024118"])
    }

    @Test("A letter datelined abroad in a foreign legation's chapter is not guessed to be a U.S. despatch (L138)")
    func aLegationChapterTakesNoDespatchGuess() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        // frus1867p1 d201: the Foreign Secretary's instruction to the British minister in Washington, printed with
        // the British legation's correspondence. It is no despatch of the U.S. legation in London.
        let homes = CentralFilesClassifier.documentHomes(
            header: "Lord Stanley to Sir F. Bruce", dateline: "Foreign Office, March 9, 1867.",
            sectionPath: ["Correspondence.", "Great Britain.", "Correspondence with the British legation."],
            index: index, roster: .empty)
        #expect(homes.isEmpty, "\(homes)")
    }

    @Test("Above a legation's chapter, a dateline that names the U.S. mission still decides a despatch")
    func aUSMissionDatelineStillDecides() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Foster to Mr. Evarts.", dateline: "Legation of the United States, Mexico, June 5, 1880.",
            sectionPath: ["Mexico.", "Correspondence with the legation of Mexico at Washington."],
            index: index, roster: .empty)
        #expect(homes.map(\.classification.category) == [.despatches], "\(homes)")
        #expect(homes.first?.classification.geoKeys == ["mexico"])
        #expect(homes.first?.classification.confidence == .high)
    }

    @Test("Where no legation's chapter lies below, a letter datelined abroad is still guessed to be a despatch")
    func theGuessStandsWithoutALegationChapter() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        // frus1865p4 d17: a letter to the U.S. minister, from a citizen of Buenos Ayres. (This was frus1866p2 d256,
        // whose damaged dateline has been read as our legation's since #2316.)
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Tomas Guido to Mr. Kirk.", dateline: "Buenos Ayres, May 30, 1865.",
            sectionPath: ["Argentine Republic"], index: index, roster: .empty)
        #expect(homes.map(\.classification.category) == [.despatches], "\(homes)")
        #expect(homes.first?.classification.confidence == .medium)
    }
}

// MARK: - W-8: the chronological-run consular tail

/// The three consular-tail series' classifier cues (W-8): a foreign consulate in the
/// U.S. is a note FROM a foreign consul; Department outbound whose header names a consul
/// gains the consular twin of the instructions/notes-to ambiguity. All chronological-run
/// candidates carry NO geography — they resolve by date alone.
struct ConsularTailClassifierTests {

    @Test("A foreign consulate in the U.S. → note from a foreign consul, date-only")
    func classifiesForeignConsulate() {
        for dateline in ["Consulate-General of Spain, New York, June 5, 1895.",
                         "Spanish Consulate-General, Washington, June 5, 1895.",
                         "British Consulate, New York, March 2, 1880."] {
            let c = CentralFilesClassifier.classify(
                header: "The Spanish consul to Mr. Olney.",
                dateline: dateline, chapterCountry: "Spain")
            #expect(c.map(\.category) == [.notesFromForeignConsuls], "\(dateline)")
            #expect(c.first?.geoKeys.isEmpty == true)
            #expect(c.first?.confidence == .high)
        }
    }

    @Test("U.S. consulates abroad stay on the consular-despatch path")
    func usConsulatesUnchanged() {
        // Every U.S. marker form, including the tokenization trap ("United States
        // Consulate" — the word before 'consulate' is 'states', not a demonym).
        for dateline in ["Consulate-General, of the United States, Havana, June 19, 1895.",
                         "United States Consulate, Amoy, March 2, 1899.",
                         "American Consulate, Amoy, March 2, 1899.",
                         "Consulate of the United States at Canton, July 4, 1860."] {
            #expect(!CentralFilesClassifier.isForeignConsulateDateline(dateline.lowercased()),
                    "\(dateline)")
        }
        // A bare consulate with no marker either way stays on the U.S. path too — the
        // pre-W-8 behavior, and the honest default for U.S.-published despatches.
        #expect(!CentralFilesClassifier.isForeignConsulateDateline(
            "consulate-general, havana, june 19, 1895."))
    }

    @Test("Department outbound with a consul in the header adds the consular pair")
    func deptOutboundConsularPair() {
        let c = CentralFilesClassifier.classify(
            header: "Mr. Fish to the consul at Havana.",
            dateline: "Department of State, Washington, July 6, 1873.",
            chapterCountry: "Spain")
        #expect(c.map(\.category) == [.instructions, .notesTo,
                                      .consularInstructions, .notesToForeignConsuls])
        // The consular pair is date-only: no geography.
        #expect(c[2].geoKeys.isEmpty && c[3].geoKeys.isEmpty)
        #expect(c[2].confidence == .medium && c[3].confidence == .medium)
    }

    @Test("Department outbound, consul header, NO chapter country → only the consular pair")
    func deptOutboundConsularPairWithoutCountry() {
        let c = CentralFilesClassifier.classify(
            header: "Mr. Fish to the consul at Havana.",
            dateline: "Department of State, Washington, July 6, 1873.",
            chapterCountry: nil)
        #expect(c.map(\.category) == [.consularInstructions, .notesToForeignConsuls])
    }

    @Test("Department outbound without a consul header is unchanged")
    func deptOutboundUnchangedWithoutConsul() {
        let c = CentralFilesClassifier.classify(
            header: "Mr. Seward to Mr. Adams.",
            dateline: "Department of State, Washington, July 6, 1863.",
            chapterCountry: "Great Britain")
        #expect(c.map(\.category) == [.instructions, .notesTo])
    }
}

/// The W-8 remainder's cues: domestic and special-agent routing.
struct DomesticAndSpecialAgentClassifierTests {

    @Test("Another executive department's dateline → Letters Received, date-only")
    func classifiesLetterReceived() {
        for dateline in ["War Department, Washington, March 3, 1898.",
                         "Treasury Department, Washington, July 1, 1885.",
                         "Navy Department, Washington, May 2, 1861."] {
            let c = CentralFilesClassifier.classify(
                header: "The Secretary of War to Mr. Sherman.",
                dateline: dateline, chapterCountry: "Spain")
            #expect(c.map(\.category) == [.lettersReceived], "\(dateline)")
            #expect(c.first?.geoKeys.isEmpty == true)
            #expect(c.first?.confidence == .high)
        }
    }

    @Test("Department outbound to a cabinet office adds the Domestic Letters candidate")
    func classifiesDomesticLetter() {
        let c = CentralFilesClassifier.classify(
            header: "Mr. Sherman to the Secretary of War.",
            dateline: "Department of State, Washington, March 5, 1898.",
            chapterCountry: "Spain")
        #expect(c.map(\.category).contains(.domesticLetters))
        // The diplomatic pair still rides along — the chapter country resolves.
        #expect(c.map(\.category).prefix(2) == [.instructions, .notesTo])
    }

    @Test("The office BEFORE the header's 'to' is the sender, not a domestic addressee")
    func senderOfficeIsNotAddressee() {
        // "The Secretary of War to Mr. Sherman" — the office is the SENDER; without the
        // department dateline cue this is not a Domestic Letter.
        #expect(!CentralFilesClassifier.domesticAddressee(
            inHeader: "the secretary of war to mr. sherman."))
        #expect(CentralFilesClassifier.domesticAddressee(
            inHeader: "mr. sherman to the secretary of war."))
    }

    @Test("A special-agent phrase routes by direction, overriding the generic branches")
    func classifiesSpecialAgents() {
        // Outbound: an instruction in the Special Missions volumes.
        let instruction = CentralFilesClassifier.classify(
            header: "Mr. Webster to Mr. Cushing, Special Commissioner.",
            dateline: "Department of State, Washington, May 8, 1843.",
            chapterCountry: "China")
        #expect(instruction.map(\.category) == [.specialAgentsInstructions])
        // Inbound: the agent's despatch — even from a dateline the generic fallback would
        // have called a diplomatic despatch.
        let despatch = CentralFilesClassifier.classify(
            header: "Mr. Blount, Special Commissioner, to Mr. Gresham.",
            dateline: "Honolulu, April 26, 1893.",
            chapterCountry: "Hawaii")
        #expect(despatch.map(\.category) == [.specialAgentsDespatches])
        #expect(despatch.first?.geoKeys.isEmpty == true)
    }
}

// MARK: - Chapter-title forms (2026-09-13)

/// FRUS chapter titles the pre-1906 classifier used to read as non-countries, taken verbatim from
/// the corpus, and what each now classifies to.
///
/// Measured before the change by compiling the real classifier over every pre-1906 document in the
/// live index: 7,497 of 32,478 documents from 1861–1899 got no suggestion, and these title forms
/// are the share of that a normaliser can recover. Every case drives `GeoKeyNormalizer.keys(from:)`
/// or `CentralFilesClassifier.classify` — the functions Source Explorer calls — never a copy.
struct ChapterTitleFormTests {

    @Test("A chapter number, a (Continued.) suffix and an en dash no longer hide the country")
    func decoratedCountryTitles() {
        let cases: [(String, [String])] = [
            ("III.—Argentine Republic.", ["argentina"]),        // frus1873p1v1
            ("XXIX.—Spain.", ["spain"]),                        // frus1873p1v2
            ("XXVIII.— Salvador.", ["el salvador"]),            // frus1873p1v2
            ("1.—Ottoman Porte.", ["turkey"]),                  // frus1873p1v2
            ("[199] *I.—France.", ["france"]),                  // frus1872p2v2
            ("[347] *III. — Portugal.", ["portugal"]),          // frus1872p2v2
            ("Great Britain. (Continued.)", ["great britain"]), // frus1864p2
            ("IV.—Austria–Hungary.", ["austria"]),              // frus1873p1v1, an en dash
            ("Chili.", ["chile"]),
            ("Chili", ["chile"]),
            ("VII.—Chili.", ["chile"]),
        ]
        for (title, expected) in cases {
            #expect(GeoKeyNormalizer.keys(from: title) == expected, "\(title)")
        }
    }

    @Test("A chapter of correspondence with a foreign legation in Washington names that country")
    func foreignLegationTitles() {
        let cases: [(String, [String])] = [
            ("British legation.", ["great britain"]),                                          // frus1863p1
            ("Correspondence with British legation.", ["great britain"]),                      // frus1865p2
            ("Correspondence with the Mexican legation.", ["mexico"]),                         // frus1866p3
            ("French legation.", ["france"]),                                                  // frus1864p3
            ("Correspondence with the legation of Chili at Washington.", ["chile"]),           // frus1881
            ("Correspondence with the legation of Sweden and Norway at Washington.", ["sweden", "norway"]),
            ("Correspondence with the legation of the United States of Colombia at Washington.", ["colombia"]),
            ("Correspondence Between the Department of State and the German Embassy.", ["germany"]), // frus1894app1
            ("Correspondence with the Netherlands legation in the United States", ["netherlands"]),  // frus1864p3
            ("German Legation in Washington.", ["germany"]),                                   // frus1872p1
        ]
        for (title, expected) in cases {
            #expect(GeoKeyNormalizer.keys(from: title) == expected, "\(title)")
            #expect(GeoKeyNormalizer.foreignLegationName(inChapterTitle: title) != nil, "\(title)")
        }
    }

    @Test("A U.S. mission, or a legation that is only the subject of a chapter, is not a foreign-legation chapter")
    func notForeignLegationTitles() {
        for title in [
            "I.—Correspondence with the embassy of the United States at Paris.",   // frus1895p1
            "I. Correspondence with the Legation of the United States at Madrid.",
            "Correspondence with the American legation.",
            "Correspondence with the United States legation.",
            "Marine guard at the legation at Peking",                               // frus1898
            "Raising of United States legation to Austria-Hungary and Austro-Hungarian legation to embassies",
            "Protection of legation by United States troops",                       // frus1895p1
            "Great Britain.",
        ] {
            #expect(GeoKeyNormalizer.foreignLegationName(inChapterTitle: title) == nil, "\(title)")
        }
    }

    @Test("Titles that already resolved keep exactly the key they had, and a consular post key does not move")
    func resolvingTitlesUnchanged() {
        #expect(GeoKeyNormalizer.keys(from: "Great Britain.") == ["great britain"])
        #expect(GeoKeyNormalizer.keys(from: "Sweden and Norway") == ["sweden", "norway"])
        #expect(GeoKeyNormalizer.keys(from: "Volume 5: Great Britain: Aug. 17, 1861 - Sept. 2, 1863") == ["great britain"])
        #expect(GeoKeyNormalizer.keys(from: "Argentine Republic") == ["argentina"])
        #expect(GeoKeyNormalizer.keys(from: "Austria-Hungary.") == ["austria"])
        #expect(GeoKeyNormalizer.keys(from: "Central America.") == ["central america"])
        // "Rome" is the Papal States only as a whole chapter title; `canonicalize` is what the
        // consular post keys go through, and the Rome consulate's key must stay `rome`.
        #expect(GeoKeyNormalizer.canonicalize("Rome") == "rome")
        #expect(GeoKeyNormalizer.canonicalize("Naples") == "two sicilies")
        // "Turkish Empire" stays unread on purpose. In frus1876 it is the PARENT chapter of
        // "Egypt.", and Source Explorer stops at the first title from the root that resolves, so
        // reading it as Turkey moved frus1876/d334 from the Egypt instruction roll to Turkey's.
        #expect(GeoKeyNormalizer.keys(from: "XXXII.—Turkish Empire.") == ["turkish empire"])
    }

    @Test("A chapter titled Rome files under the Papal States and resolves to its instruction roll")
    func romeIsThePapalStates() throws {
        #expect(GeoKeyNormalizer.keys(from: "Rome.") == ["papal states"])
        let index = try #require(CentralFilesIndexStore.shared)
        // frus1862/d680: Mr. Seward to Mr. Blatchford, the minister resident at Rome.
        let outbound = CentralFilesClassifier.classify(
            header: "Mr. Seward to Mr. Blatchford .",
            dateline: "Department of State, Washington, September 25, 1862.",
            chapterCountry: "Rome.")
        let instruction = try #require(outbound.first { $0.category == .instructions })
        let rolls = index.series(category: .instructions)?
            .rolls(geoKey: instruction.geoKeys[0], dateISO: "1862-09-25") ?? []
        // "Volume 1: Papal States: Apr. 1, 1848 - May 22, 1868"
        #expect(rolls.contains { $0.naId == "149327614" })
        // A despatch from Rome resolves to nothing: the index keys the Papal States despatch roll
        // under `italian states`, beside the Kingdom of Italy's, and a guess there would name both.
        let despatch = try #require(CentralFilesClassifier.classify(
            header: "Mr. Blatchford to Mr. Seward",
            dateline: "Legation of the United States , Rome , November 29, 1862.",
            chapterCountry: "Rome.").first)
        #expect(despatch.category == .despatches)
        let despatchRolls = index.series(category: .despatches)?
            .rolls(geoKey: despatch.geoKeys[0], dateISO: "1862-11-29") ?? []
        #expect(despatchRolls.isEmpty)
    }

    @Test("In a foreign-legation chapter the Department's letter is a note TO the legation, never an instruction")
    func legationChapterDepartmentOutbound() throws {
        // frus1863p1/d606
        let inLegationChapter = CentralFilesClassifier.classify(
            header: "Mr. Seward to Lord Lyons .",
            dateline: "Department of State, Washington, August 10, 1863.",
            chapterCountry: "British legation.")
        #expect(inLegationChapter.map(\.category) == [.notesTo])
        #expect(inLegationChapter.first?.geoKeys == ["great britain"])
        #expect(inLegationChapter.first?.confidence == .medium)
        // The same letter under the country chapter keeps both readings.
        #expect(CentralFilesClassifier.classify(
            header: "Mr. Seward to Lord Lyons .",
            dateline: "Department of State, Washington, August 10, 1863.",
            chapterCountry: "Great Britain.").map(\.category) == [.instructions, .notesTo])
        let index = try #require(CentralFilesIndexStore.shared)
        let rolls = index.series(category: .notesTo)?
            .rolls(geoKey: "great britain", dateISO: "1863-08-10") ?? []
        // "Great Britain: May 8, 1863 - February 17, 1864"
        #expect(rolls.contains { $0.naId == "216910345" })
    }

    @Test("In a foreign-legation chapter a Washington letter is a note FROM the legation, and nothing else places")
    func legationChapterInbound() {
        // frus1864p2/d466: a bare "Washington" dateline, the form most of Lord Lyons's notes take.
        let bare = CentralFilesClassifier.classify(
            header: "Lord Lyons to Mr. Seward .",
            dateline: "Washington, August 17, 1864.",
            chapterCountry: "British legation.")
        #expect(bare.map(\.category) == [.notesFrom])
        #expect(bare.first?.geoKeys == ["great britain"])
        #expect(bare.first?.confidence == .medium)
        // frus1864p2/d183: the dateline names the legation — the existing high-confidence note.
        let named = CentralFilesClassifier.classify(
            header: "Lord Lyons to Mr. Seward .",
            dateline: "British Legation, Washington, July 3, 1863.",
            chapterCountry: "British legation.")
        #expect(named.map(\.category) == [.notesFrom])
        #expect(named.first?.confidence == .high)
        // frus1864p3/d304: the French legation writing from New York is still the legation.
        #expect(CentralFilesClassifier.classify(
            header: "Mr. Geofroy to Mr. Seward",
            dateline: "Legation of France to the United States, New York, November 10, 1864.",
            chapterCountry: "French legation.").map(\.category) == [.notesFrom])
        // frus1865p2/d41: a Foreign Office letter. Under a country chapter it would fall back to a
        // despatch from the U.S. mission; in the legation's chapter it must not.
        #expect(CentralFilesClassifier.classify(
            header: "Lord Russell to Mr. Burnley",
            dateline: "Foreign Office, December 24, 1864.",
            chapterCountry: "Correspondence with British legation.").isEmpty)
        #expect(CentralFilesClassifier.classify(
            header: "Lord Russell to Mr. Burnley",
            dateline: "Foreign Office, December 24, 1864.",
            chapterCountry: "Great Britain.").map(\.category) == [.despatches])
        // A U.S. legation's dateline under a foreign legation's chapter names no mission country.
        #expect(CentralFilesClassifier.classify(
            header: "Mr. Adams to Mr. Seward",
            dateline: "Legation of the United States, London, May 1, 1863.",
            chapterCountry: "British legation.").isEmpty)
    }

    @Test("In a foreign-legation chapter a letter the Secretary signs is a note TO the legation, whatever its dateline")
    func legationChapterSecretarySender() {
        // frus1863p1/d402: Seward's reply under a bare "Washington" had read as a note FROM Lord Lyons.
        let bare = CentralFilesClassifier.classify(
            header: "Mr. Seward to Lord Lyons .",
            dateline: "Washington , February 24, 1863.",
            chapterCountry: "British legation.")
        #expect(bare.map(\.category) == [.notesTo])
        #expect(bare.first?.geoKeys == ["great britain"])
        // frus1891/d549: Blaine writing from his house.
        #expect(CentralFilesClassifier.classify(
            header: "Mr. Blaine to Sir Julian Pauncefote .",
            dateline: "17 Madison Place , Washington , February 12, 1892 .",
            chapterCountry: "Correspondence with the British Legation at Washington.").map(\.category) == [.notesTo])
        // frus1885/d310: the Department's own dateline, OCR-damaged.
        #expect(CentralFilesClassifier.classify(
            header: "Mr. Bayard to Mr. von Alvensleben .",
            dateline: "Dapartment of State , Washington , April 6, 1885 .",
            chapterCountry: "Correspondence with the Legation of Germany at Washington.").map(\.category) == [.notesTo])
        // frus1892/d280: the President's letter to a sovereign is neither note.
        #expect(CentralFilesClassifier.classify(
            header: "The President to King Humbert .",
            dateline: "Washington , July 21, 1892 .",
            chapterCountry: "Correspondence with the legation of Italy at Washington.").isEmpty)
        // frus1897/d290: outside a legation chapter the same surnames sign despatches home. Hay was
        // ambassador in London, and the sender rule must not turn his despatch into an instruction.
        #expect(CentralFilesClassifier.classify(
            header: "Mr. Hay to Mr. Sherman .",
            dateline: "London , September 24, 1897 .",
            chapterCountry: "Great Britain").map(\.category) == [.despatches])
    }

    // MARK: The Department cue (1.5, the 2026-09-28 audit folded into #1514)

    /// A department of state that is not the U.S. one is not the Department's outbound letter: the
    /// Confederate department places nowhere, and a foreign ministry — styled a department of state,
    /// or datelined at its own capital — takes the despatch fallback, as an enclosure filed with the
    /// U.S. mission's despatch. Each header and dateline is verbatim, and each case is decided by
    /// ONE clause of `isUSDepartmentDateline`, none by a sender rule: the style alone (Paraguay's
    /// ministry at Luque, and Portugal's, which names no place), and one place each — `palace`,
    /// `madrid`, `monrovia`, and `peking`, whose one dateline is the U.S. minister's despatch (review
    /// round 1).
    @Test("A Confederate or foreign department of state is not the Department", arguments: [
        // frus1863p1/d35
        ("Mr. Benjamin to Mr. Mason .", "Department of State, Richmond, September 26, 1862.", "Great Britain.",
         [CentralFilesSeriesCategory]()),
        // frus1868p2/d409
        ("Señor Benitez to Mr. Washburn .", "Department of State and Foreign Relations, Luque, March 27, 1868.",
         "Paraguay.", [.despatches]),
        // frus1865p4/d817
        ("Count d’Avila to Mr. Harvey .", "Department of State for Foreign Affairs, May 6, 1865.",
         "Portugal.", [.despatches]),
        // frus1865p4/d854
        ("Señor Arrazola to Mr. Perry", "Department of State, Palace, April 27, 1865.", "Spain.", [.despatches]),
        // frus1865p4/d855
        ("Señor Banuelos to Mr. Perry", "Department of State, Bureau of Political Affairs, Madrid, May 9, 1865.",
         "Spain.", [.despatches]),
        // frus1888p2/d30
        ("No. 743. Mr. Barclay to Mr. Bayard .", "Department of State, Monrovia, October 4, 1887. (Received November 21.)",
         "Liberia.", [.despatches]),
        // frus1885/d119: the U.S. minister's despatch, under a dateline naming the Department
        ("Mr. Denby to Mr. Bayard .", "Department of State, Peking, October 16, 1885. (Received December 5.)",
         "China.", [.despatches]),
    ] as [(String, String, String, [CentralFilesSeriesCategory])])
    func foreignDepartmentIsNotTheDepartment(_ header: String, _ dateline: String, _ chapter: String,
                                             _ categories: [CentralFilesSeriesCategory]) {
        #expect(CentralFilesClassifier.classify(header: header, dateline: dateline, chapterCountry: chapter)
                .map(\.category) == categories)
    }

    /// The Department's own dateline spelt otherwise is still the Department's. Each dateline and
    /// header is verbatim, and no sender rule reads any of them — `sittingSecretarySender` is false
    /// for all six, and no chapter here is a foreign legation's, where `secretaryOfStateSender` reads
    /// an Assistant Secretary (Adee, Wharton) as the Department — so the spelling alone decides:
    /// `State Department` (frus1894app1/d638), `Dapartment` (frus1905/d321), `of. State`
    /// (frus1872p1/d411), `Stats` (frus1894app1/d591), `Stat Washington` (frus1902/d267) and
    /// `Departmentl` (frus1905/d687). The chapters are the documents' own country chapters, except
    /// d638's, whose own is the German Embassy's (where the legation rule reads Wharton anyway), and
    /// d591's, whose path names no country (the Samoan papers), so each is placed under the
    /// country here. Before review round 1 the last four got no candidate at all.
    @Test("A U.S. dateline spelt otherwise is the Department's outbound letter", arguments: [
        ("Mr. Wharton to Mr. von Mumm .", "State Department, Washington, September 9, 1891.", "Germany."),
        ("The Secretary of State to Minister Dawson .", "Dapartment of State, Washington, February 6, 1905.",
         "Dominican Republic"),
        ("No. 412. Mr. Hunter to Mr. Biddle .", "Department of. State, Washington, August 7, 1872.", "Salvador."),
        ("Mr. Adee to Sir Julian Pauncefote .", "Department of Stats, Washington, October 10, 1893.",
         "Great Britain."),
        ("Mr. Hill to Mr. Beaupré .", "Department of Stat Washington, July 22, 1902.", "Colombia"),
        ("The Secretary of State to the German Chargé .", "Departmentl of State, Washington, November 2, 1905.",
         "Morocco"),
    ])
    func departmentSpeltOtherwise(_ header: String, _ dateline: String, _ chapter: String) {
        #expect(!CentralFilesClassifier.sittingSecretarySender(inHeader: header.lowercased(), dateline: dateline),
                "the sender rule would decide this fixture, not the spelling")
        #expect(GeoKeyNormalizer.foreignLegationName(inChapterTitle: chapter) == nil,
                "a legation chapter's sender rule would decide this fixture, not the spelling")
        #expect(CentralFilesClassifier.classify(header: header, dateline: dateline, chapterCountry: chapter)
                .map(\.category) == [.instructions, .notesTo])
    }

    /// Every spelling of the Department the census found, each a verbatim dateline (lower-cased, as
    /// `classify` reads it), one per misprint; and `Department of State, Mexico`, which is two of
    /// Frelinghuysen's instructions (frus1884/d254, d262), not a foreign department.
    @Test("The Department's misprints read as the Department", arguments: [
        "department op state, washington, may 21, 1864.",                 // frus1864p2/d9
        "department oe state, washington, october 2, 1893.",              // frus1893/d344
        "department in state. washington, june 24, 1887.",                // frus1887/d598
        "deparment of state, washington, may 25, 1866.",                  // frus1866p2/d463
        "depatment of state, washington, january 28, 1899.",              // frus1899/d345
        "department of sate, washington, september 3, 1885.",             // frus1885/d699
        "department of stat washington, july 22, 1902.",                  // frus1902/d267
        "department of stats, washington, october 10, 1893.",             // frus1894app1/d591
        "departmeint of state, washington. february 22, 1865.",           // frus1865p2/d363
        "departmrnt of state, washington, march 27, 1865.",               // frus1865p3/d362
        "departmentl of state, washington, november 2, 1905.",            // frus1905/d687
        "department of stpte, washington, march 19, 1866.",               // frus1866p3/d218
        "department.of state, washington, july 9, 1864.",                 // frus1864p2/d68
        "department, of state, washington, july 15, 1886.",               // frus1886/d266
        "department of. state, washington, august 7, 1872.",              // frus1872p1/d411
        "department of’state, washington, december 17, 1872.",            // frus1873p1v2/d121
        "dapartment of state, washington, april 6, 1885.",                // frus1885/d310
        "state department, washington, march 22, 1866.",                  // frus1866p1/d66
        "department of state, mexico, june 23, 1884.",                    // frus1884/d254
    ])
    func departmentMisprints(_ dl: String) {
        #expect(CentralFilesClassifier.isUSDepartmentDateline(dl))
    }

    /// frus1884/d254 itself, with its real header: the Secretary's instruction to the minister in
    /// Mexico, read as the Department's by its dateline and by its sender alike.
    @Test("Frelinghuysen's instruction datelined at Mexico is the Department's")
    func frelinghuysenAtMexico() {
        #expect(CentralFilesClassifier.classify(
            header: "No. 253. Mr. Frelinghuysen to Mr. Morgan .", dateline: "Department of State, Mexico, June 23, 1884.",
            chapterCountry: "Mexico.").map(\.category) == [.instructions, .notesTo])
    }

    /// The sitting Secretary's letters from home are the Department's: Blaine at Bar Harbor
    /// (frus1890/d256), Seward at Auburn (frus1867p1/d214, a legation-free shape), and Seward with a
    /// date and no place (frus1867p2/d297). The despatch fallback read each as a despatch.
    @Test("A letter the sitting Secretary signs is the Department's, from wherever he wrote it", arguments: [
        ("Mr. Blaine to Mr. Edwardes .", "Bar Harbor , August 24, 1889 .", "Great Britain."),
        ("Mr. Seward to Sir F. Bruce", "Auburn, July 27, 1867 .", "Great Britain."),
        ("Mr. Seward to Mr. Campbell", "June 15, 1867 .", "Mexico."),
    ])
    func sittingSecretaryLetterFromHome(_ header: String, _ dateline: String, _ chapter: String) {
        #expect(CentralFilesClassifier.classify(header: header, dateline: dateline, chapterCountry: chapter)
                .map(\.category) == [.instructions, .notesTo])
    }

    /// One fixture per conjunct of `sittingSecretarySender`: a Secretary's surname out of office
    /// (Bayard as ambassador in London, frus1894app1/d115; George F. Seward at Hong Kong,
    /// frus1876/d33), an initialled namesake inside the Secretary's term (George F. Seward, consul
    /// general at Shanghai, frus1867p1/d395 — review round 1), the Secretary as ADDRESSEE
    /// (constructed), and a dateline with no date.
    @Test("The sitting-Secretary rule needs the sender, the tenure and the date", arguments: [
        ("mr. bayard to mr. gresham .", "London , September 20, 1893 ."),
        ("no. 33. mr. seward to mr. fish .", "Hong-Kong , February 2, 1876 . (Received March 7.)"),
        ("mr. g. f. seward to mr. seward", "United States Consulate General, Shanghai, December 11, 1866."),
        ("mr. edwardes to mr. blaine .", "Bar Harbor , August 24, 1889 ."),
        ("mr. seward to sir f. bruce", "Auburn ."),
    ])
    func sittingSecretaryConjuncts(_ headerL: String, _ dateline: String) {
        #expect(!CentralFilesClassifier.sittingSecretarySender(inHeader: headerL, dateline: dateline))
    }

    @Test("The sender is the part before \" to \", and a foreign Secretary of State for Foreign Affairs is not the Secretary")
    func senderHelpersReadTheSender() {
        #expect(CentralFilesClassifier.secretaryOfStateSender(inHeader: "no. 189. mr. bayard to sir l. west ."))   // frus1886/d193
        #expect(CentralFilesClassifier.secretaryOfStateSender(inHeader: "the secretary of state to minister dawson ."))  // frus1905/d321
        // The Assistant Secretary signing for the Secretary, and a header that drops the period.
        #expect(CentralFilesClassifier.secretaryOfStateSender(inHeader: "mr. f. w. seward to lord lyons ."))         // frus1863p1/d415
        #expect(CentralFilesClassifier.secretaryOfStateSender(inHeader: "no. 62. mr bayard to count de foresta ."))  // frus1888p2/d624
        #expect(!CentralFilesClassifier.secretaryOfStateSender(inHeader: "lord lyons to mr. seward ."))
        // frus1925v02/d569
        #expect(!CentralFilesClassifier.secretaryOfStateSender(
            inHeader: "the secretary of state for foreign affairs of san marino ( gozi ) to the secretary of state"))
        // frus1881/d499
        #expect(CentralFilesClassifier.presidentialSender(
            inHeader: "no. 495. the president of the united states to the president of mexico ."))
        #expect(!CentralFilesClassifier.presidentialSender(inHeader: "lord lyons to mr. seward ."))
    }

    @Test("A numbered country chapter classifies exactly as its bare title does")
    func numberedChapterClassifies() throws {
        // frus1873p1v2: a despatch from Madrid filed under "XXIX.—Spain."
        let numbered = CentralFilesClassifier.classify(
            header: "Mr. Sickles to Mr. Fish.",
            dateline: "Legation of the United States, Madrid, March 1, 1873.",
            chapterCountry: "XXIX.—Spain.")
        #expect(numbered == CentralFilesClassifier.classify(
            header: "Mr. Sickles to Mr. Fish.",
            dateline: "Legation of the United States, Madrid, March 1, 1873.",
            chapterCountry: "Spain."))
        #expect(numbered.map(\.category) == [.despatches])
        let index = try #require(CentralFilesIndexStore.shared)
        let rolls = index.series(category: .despatches)?.rolls(geoKey: "spain", dateISO: "1873-03-01") ?? []
        #expect(!rolls.isEmpty)
    }

    @Test("The generator's GeoKeyNormalizer is the app's, line for line")
    func mirrorCopiesAreIdentical() throws {
        // Two copies exist because the app cannot import the SPM generator target, and they are kept
        // in sync by hand. The roll keys the generator writes and the chapter keys the app looks up
        // come out of these two files, so a drift between them silently empties a lookup.
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let app = try String(contentsOf: root.appendingPathComponent("FRUSCoreKit/SourceExplorer/GeoKeyNormalizer.swift"),
                             encoding: .utf8)
        let generator = try String(contentsOf: root.appendingPathComponent("CentralFilesIndexGeneratorCore/GeoKeyNormalizer.swift"),
                                   encoding: .utf8)
        func comparable(_ source: String) -> [String] {
            var lines: [String] = []
            for raw in source.components(separatedBy: "\n") {
                guard !raw.hasPrefix("/// > ") else { continue }          // the app copy's mirror note
                let line = raw.replacingOccurrences(of: #"^(\s*)public "#, with: "$1",
                                                    options: .regularExpression)
                if line == "///", lines.last == "///" { continue }          // the note's blank doc line
                lines.append(line)
            }
            return lines
        }
        #expect(comparable(app) == comparable(generator))
    }
}

// MARK: - The addressee rule (2026-09-13)

/// The rule that tells a Department letter to the U.S. chief of mission (an instruction) from one to a
/// foreign minister in Washington (a note), by matching the header's addressee against the Office of
/// the Historian's register.
///
/// **Every roster here is injected**, built from `POCOMChiefOfMission` values carrying the register's
/// measured tenures, so no test depends on the bundled `chiefs` table. Each refusal fixture breaks
/// exactly ONE of the rule's conditions and sits beside a positive control that differs from it in
/// that condition alone — a refusal that would also happen for another reason proves nothing.
/// Assertions read `.confidence` explicitly, because `CentralFilesClassification.==` ignores it.
///
/// Version history:
///   1.0 — 2026-09-13: initial implementation
struct AddresseeRuleTests {

    // MARK: Fixtures

    /// A resolved chief, built the way `POCOMIndex.chiefs(territoryId:)` resolves one.
    static func chief(_ slug: String, surname: String, forename: String, display: String,
                      role: String = "Envoy Extraordinary and Minister Plenipotentiary",
                      territory: String, first: String, last: String?) -> POCOMChiefOfMission {
        POCOMChiefOfMission(slug: slug, surname: surname, forename: forename, displayName: display,
                            roleLabel: role, territoryId: territory, firstDayISO: first, lastDayISO: last)
    }

    /// fr-1861-dayt-01: minister to France, died at post.
    static let dayton = chief("dayton-william-lewis", surname: "Dayton", forename: "William Lewis",
                              display: "William L. Dayton", territory: "france",
                              first: "1861-03-18", last: "1864-12-01")
    /// fr-1865-bige-01.
    static let bigelow = chief("bigelow-john", surname: "Bigelow", forename: "John", display: "John Bigelow",
                               territory: "france", first: "1865-03-15", last: "1866-12-23")
    /// mx-1861-corw-01.
    static let thomasCorwin = chief("corwin-thomas", surname: "Corwin", forename: "Thomas", display: "Thomas Corwin",
                                    territory: "mexico", first: "1861-03-22", last: "1864-04-27")
    /// mx-1864-corw-01: `1864-04` … `1866-04`, floored and ceiled.
    static let williamCorwin = chief("corwin-william-henry", surname: "Corwin", forename: "William Henry",
                                     display: "William H. Corwin", role: "Chargé d’Affaires ad interim",
                                     territory: "mexico", first: "1864-04-01", last: "1866-04-30")
    /// mx-1885-jack-01.
    static let jackson = chief("jackson-henry-rootes", surname: "Jackson", forename: "Henry Rootes",
                               display: "Henry R. Jackson", territory: "mexico",
                               first: "1885-03-23", last: "1886-10-07")
    /// ru-1899-towe-01.
    static let tower = chief("tower-charlemagne", surname: "Tower", forename: "Charlemagne", display: "Charlemagne Tower",
                             role: "Ambassador Extraordinary and Plenipotentiary", territory: "russia",
                             first: "1899-01-12", last: "1902-11-19")
    /// it-1861-mars-01.
    static let marsh = chief("marsh-george-perkins", surname: "Marsh", forename: "George Perkins",
                             display: "George P. Marsh", territory: "italy", first: "1861-03-20", last: "1882-07-23")
    /// py-1863-wash-01.
    static let washburn = chief("washburn-charles-ames", surname: "Washburn", forename: "Charles Ames",
                                display: "Charles A. Washburn", role: "Minister Resident", territory: "paraguay",
                                first: "1863-01-19", last: "1868-09-10")
    /// Minister resident at The Hague, as the bundled POCOM index gives `gorham-charles-t`.
    static let gorham = chief("gorham-charles-t", surname: "Gorham", forename: "Charles T.",
                              display: "Charles T. Gorham", role: "Minister Resident", territory: "netherlands",
                              first: "1870-07-12", last: "1875-07-09")
    /// Minister to Great Britain, as the bundled POCOM index gives `adams-charles-francis`: appointed 20 March 1861,
    /// at post from 16 May 1861 to 13 May 1868.
    static let adams = chief("adams-charles-francis", surname: "Adams", forename: "Charles Francis",
                             display: "Charles Francis Adams", territory: "united-kingdom",
                             first: "1861-03-20", last: "1868-05-13")
    /// Minister to Mexico, as the bundled POCOM index gives `morgan-philip-hicky`: appointed 26 January 1880, at post
    /// from 21 April 1880 to 6 June 1885.
    static let morgan = chief("morgan-philip-hicky", surname: "Morgan", forename: "Philip Hicky",
                              display: "Philip H. Morgan", territory: "mexico", first: "1880-01-26", last: "1885-06-06")

    /// `frus1863p2/d573`, the type case: opened from the iPad Research tab, it showed no reels at all.
    static let d573Header = "Mr. Seward to Mr. Dayton."
    static let d573Dateline = "Department of State , Washington , November 10, 1863."
    static let d573Path = ["Supplement.", "France."]
    static let daytonRoster = ChiefsOfMissionRoster(chiefsByTerritory: ["france": [dayton]])

    private func index() throws -> CentralFilesIndex { try #require(CentralFilesIndexStore.shared) }

    // MARK: The grammar

    @Test("The header grammar reads the addressee, its style and the sender, row by row")
    func addresseeGrammarTable() {
        typealias A = CentralFilesAddressee
        let rows: [(String, A?)] = [
            ("Mr. Seward to Mr. Dayton.", A(style: .usStyle, names: ["dayton"], senderIsForeign: false)),
            ("No. 163. Mr. Davis to General Schenck .", A(style: .usStyle, names: ["schenck"], senderIsForeign: false)),
            ("The Acting Secretary of State to Ambassador White .", A(style: .usStyle, names: ["white"], senderIsForeign: false)),
            ("Mr. Davis to Mr. De Long", A(style: .usStyle, names: ["de", "long"], senderIsForeign: false)),
            ("Mr. Seward to Mr. W. L. Dayton.", A(style: .usStyle, names: ["dayton"], senderIsForeign: false)),
            ("Mr. Seward to Mr. Charles Francis Adams Jr.", A(style: .usStyle, names: ["charles", "francis", "adams"], senderIsForeign: false)),
            ("Mr. Seward to Air. Dayton.", A(style: .usStyle, names: ["dayton"], senderIsForeign: false)),
            ("Mr. Seward to Mr, Dayton.", A(style: .usStyle, names: ["dayton"], senderIsForeign: false)),
            ("Mr. Seward to Mr. Adams; (same to Mr. Dayton, No. 501.)", A(style: .usStyle, names: ["adams"], senderIsForeign: false)),
            ("Mr. Seward to Mr. Dayton through Mr. Bigelow.", A(style: .usStyle, names: ["dayton"], senderIsForeign: false)),
            ("Mr. Evarts to Dr. Aceval.", A(style: .usStyle, names: ["aceval"], senderIsForeign: false)),
            ("Mr. Seward to Lord Lyons .", A(style: .foreign, names: ["lyons"], senderIsForeign: false)),
            ("No. 333. Mr. Bayard to M. Jackson .", A(style: .foreign, names: ["jackson"], senderIsForeign: false)),
            ("Mr. Fish to Baron Gerolt.", A(style: .foreign, names: ["gerolt"], senderIsForeign: false)),
            ("Mr. Frelinghuysen to Señor Romero .", A(style: .foreign, names: ["romero"], senderIsForeign: false)),
            ("Mr. Seward to Mons. Drouyn de Lhuys", A(style: .foreign, names: ["drouyn", "de", "lhuys"], senderIsForeign: false)),
            ("Mr. Seward to Mavroyeni Bey", A(style: .foreign, names: ["mavroyeni", "bey"], senderIsForeign: false)),
            ("Mr. Hay to Tevfik Pasha", A(style: .foreign, names: ["tevfik", "pasha"], senderIsForeign: false)),
            ("Mr. Seward to Romero", A(style: .none, names: ["romero"], senderIsForeign: false)),
            ("Mr. Hay to the Japanese Minister", A(style: .descriptive(foreignEnvoy: true), names: [], senderIsForeign: false)),
            ("Instructions sent mutatis mutandis to the United States ambassadors at London",
             A(style: .descriptive(foreignEnvoy: false), names: [], senderIsForeign: false)),
            ("Mr. Blaine to Messrs. Norton & Co.", A(style: .multiple, names: [], senderIsForeign: false)),
            ("Mr. Seward to Mr. Adams and Mr. Dayton", A(style: .multiple, names: [], senderIsForeign: false)),
            ("Señor Benitez to Mr. Washburn .", A(style: .usStyle, names: ["washburn"], senderIsForeign: true)),
            ("M. Seward to Mr. Dayton.", A(style: .usStyle, names: ["dayton"], senderIsForeign: false)),
            ("[Untitled]", nil),
        ]
        var checked = 0
        for (header, expected) in rows {
            #expect(CentralFilesClassifier.addressee(inHeader: header) == expected, "\(header)")
            checked += 1
        }
        #expect(checked == 26)
    }

    /// A missing foreign title turns straight into a false "Likely", so every entry is driven through
    /// the parser — as an addressee, and as a sender — rather than trusting the table's membership.
    @Test("Every honorific in both tables classifies as its table says, as addressee and as sender")
    func honorificTablesTokenByToken() {
        var foreign = 0
        for token in CentralFilesClassifier.foreignHonorifics.sorted() {
            let capitalised = token.prefix(1).uppercased() + token.dropFirst()
            let asAddressee = CentralFilesClassifier.addressee(inHeader: "Mr. Seward to \(capitalised) Smith .")
            // `Señores` is a plural title, and a plural addressee reads as several people before any title
            // is consulted — which refuses just the same, and says why more precisely.
            let expected: CentralFilesAddressee.Style = token == "señores" ? .multiple : .foreign
            #expect(asAddressee?.style == expected, "\(capitalised) as an addressee read \(String(describing: asAddressee?.style))")
            let asSender = CentralFilesClassifier.addressee(inHeader: "\(capitalised) Smith to Mr. Dayton .")
            #expect(asSender?.senderIsForeign == (token != "m."), "\(capitalised) as a sender")
            foreign += 1
        }
        var usStyle = 0
        for token in CentralFilesClassifier.usStyleHonorifics.sorted() {
            let capitalised = token.prefix(1).uppercased() + token.dropFirst()
            let parsed = CentralFilesClassifier.addressee(inHeader: "Mr. Seward to \(capitalised) Smith .")
            #expect(parsed?.style == .usStyle && parsed?.names == ["smith"], "\(capitalised) read \(String(describing: parsed))")
            usStyle += 1
        }
        #expect(foreign == CentralFilesClassifier.foreignHonorifics.count && foreign >= 40)
        #expect(usStyle == CentralFilesClassifier.usStyleHonorifics.count && usStyle >= 30)
        #expect(CentralFilesClassifier.usStyleHonorifics.isDisjoint(with: CentralFilesClassifier.foreignHonorifics))
    }

    // MARK: The roster

    @Test("Territory ids reach the historical chapter keys, and Germany is not Prussia")
    func rosterOverrides() {
        for id in ["guatemala", "costa-rica", "honduras", "nicaragua", "el-salvador"] {
            let keys = ChiefsOfMissionRoster.geoKeys(forTerritoryId: id)
            #expect(keys.contains("central america"), "\(id): \(keys)")
            #expect(keys.first == id.replacingOccurrences(of: "-", with: " "), "\(id) lost its own key: \(keys)")
        }
        #expect(ChiefsOfMissionRoster.geoKeys(forTerritoryId: "iran") == ["iran", "persia"])
        #expect(ChiefsOfMissionRoster.geoKeys(forTerritoryId: "thailand") == ["thailand", "siam"])
        #expect(ChiefsOfMissionRoster.geoKeys(forTerritoryId: "holy-see") == ["holy see", "papal states"])
        #expect(ChiefsOfMissionRoster.geoKeys(forTerritoryId: "united-kingdom") == ["great britain"])
        #expect(ChiefsOfMissionRoster.geoKeys(forTerritoryId: "germany") == ["germany"],
                "a Prussia chapter must not borrow the German Empire's chiefs")
        // The register has every minister at Berlin under Germany, and those of before the Empire were ministers to Prussia. So a chapter
        // on Prussia has them, and none of the Empire's: a letter in one that names an Empire's minister isn't to him (row L214).
        let berlin = ChiefsOfMissionRoster(chiefsByTerritory: ["germany": [
            Self.chief("fixture-prussia", surname: "Before", forename: "A", display: "A Before", territory: "germany",
                       first: "1867-05-14", last: "1871-07-13"),
            Self.chief("fixture-empire", surname: "After", forename: "B", display: "B After", territory: "germany",
                       first: "1871-05-31", last: "1874-06-30")]])
        func minister(_ surname: String, _ key: String) -> String? {
            berlin.decide(header: "Mr. Fish to Mr. \(surname).", dateline: "Department of State, Washington, June 1, 1871.", geoKeys: [key])?.slug
        }
        #expect(minister("Before", "prussia") == "fixture-prussia" && minister("Before", "germany") == "fixture-prussia")
        #expect(minister("After", "prussia") == nil && minister("After", "germany") == "fixture-empire")
        // Through `init(chiefsByTerritory:)`, the keying `init(index:)` — and so `.bundled` — ends in: a chief
        // keyed at Guatemala answers a letter printed in a "Central America." chapter. (A synthetic chief;
        // the keying is under test. The decoder's path is `POCOMIndexTests.rosterFromDecodedIndexDecidesD573`.)
        let envoy = Self.chief("fixture-envoy", surname: "Fixture", forename: "Test", display: "Test Fixture",
                               territory: "guatemala", first: "1880-01-01", last: "1882-12-31")
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["guatemala": [envoy]])
        #expect(roster.decide(header: "Mr. Evarts to Mr. Fixture .",
                              dateline: "Department of State, Washington, May 1, 1881.",
                              geoKeys: GeoKeyNormalizer.keys(from: "Central America."))?.slug == "fixture-envoy")
    }

    /// A territory whose keys reach no diplomatic roll can never decide anything, which is a silent loss
    /// of reach — the three historical names the overrides exist for were found exactly this way.
    ///
    /// Iterates the bundled `chiefs` table rather than a pinned list, so a territory a regeneration adds
    /// is checked against the roll vocabulary too.
    @Test("Every bundled register territory's keys reach the central-files vocabulary, bar the allow-list")
    func rosterKeysJoinCentralFilesVocabulary() throws {
        let index = try index()
        var vocabulary = Set<String>()
        for category in [CentralFilesSeriesCategory.despatches, .instructions, .notesFrom, .notesTo] {
            let series = try #require(index.series(category: category))
            for roll in series.rolls { vocabulary.formUnion(roll.geoKeys) }
        }
        let territories = try #require(POCOMIndexStore.shared, "pocom-index.json should be bundled").chiefTerritoryIds
        // 51 territories carry a served chief in 1861–1906, 52 with Two Sicilies (reached through the
        // 90-day grace before 1861); fewer than 51 means the table collapsed.
        try #require(territories.count >= 51, "the bundled chiefs table has \(territories.count) territories")
        // Bulgaria: the bundled index files no diplomatic roll under it, so its chiefs have nothing to
        // decide. Each entry must still be in the table, so the exception cannot go stale silently.
        let allowList: Set<String> = ["bulgaria"]
        #expect(allowList.isSubset(of: Set(territories)), "an allow-listed territory left the table")
        var checked = 0
        for territory in territories {
            let keys = ChiefsOfMissionRoster.geoKeys(forTerritoryId: territory)
            let joined = keys.contains(where: vocabulary.contains)
            #expect(joined != allowList.contains(territory), "\(territory) → \(keys), joined: \(joined)")
            checked += 1
        }
        #expect(checked == territories.count)
    }

    // MARK: The rule, end to end against the bundled central-files index

    @Test("d573: a letter to Dayton is Diplomatic Instructions only, at Likely, naming him")
    func addresseeRuleDecidesD573() throws {
        let index = try index()
        // Control: with no roster, the same letter shows both reels at Possible.
        let undecided = CentralFilesClassifier.documentHomes(
            header: Self.d573Header, dateline: Self.d573Dateline, sectionPath: Self.d573Path,
            index: index, roster: .empty)
        #expect(undecided.map(\.classification.category) == [.instructions, .notesTo])
        #expect(undecided.flatMap { $0.rolls.map(\.naId) } == ["149305041", "216905138"])
        #expect(undecided.allSatisfy { $0.classification.confidence == .medium && $0.chiefOfMission == nil })

        let homes = CentralFilesClassifier.documentHomes(
            header: Self.d573Header, dateline: Self.d573Dateline, sectionPath: Self.d573Path,
            index: index, roster: Self.daytonRoster)
        #expect(homes.map(\.classification.category) == [.instructions])
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["149305041"])
        let lead = try #require(homes.first)
        #expect(lead.classification.confidence == .high)
        #expect(lead.classification.geoKeys == ["france"])
        #expect(lead.chiefOfMission == Self.dayton)
        #expect(lead.classification.rationale
                == "From the Department of State to William L. Dayton, U.S. Envoy Extraordinary and Minister Plenipotentiary to France (1861–1864): an instruction.")
    }

    /// The same letter through the roster the app ships, rather than a hand-built Dayton: the generator's
    /// table, the decoder's dates, the altname and the keying all have to agree for this to pass.
    @Test("The bundled register decides d573: Instructions alone, at Likely, naming Dayton")
    func bundledRosterDecidesD573() throws {
        let homes = CentralFilesClassifier.documentHomes(
            header: Self.d573Header, dateline: Self.d573Dateline, sectionPath: Self.d573Path,
            index: try index(), roster: .bundled)
        #expect(homes.map(\.classification.category) == [.instructions])
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["149305041"])
        let lead = try #require(homes.first)
        #expect(lead.classification.confidence == .high)
        #expect(lead.chiefOfMission?.slug == "dayton-william-lewis")
        #expect(lead.classification.rationale
                == "From the Department of State to William L. Dayton, U.S. Envoy Extraordinary and Minister Plenipotentiary to France (1861–1864): an instruction.")
    }

    @Test("A chapter title prints as its country: number, continuation and trailing punctuation removed")
    func printedCountryTable() {
        let rows: [(String, String)] = [
            ("France.", "France"),
            ("Denmark:", "Denmark"),
            ("XXIX.—Spain.", "Spain"),
            ("Austria-Hungary.", "Austria-Hungary"),
            ("Great Britain (Continued.)", "Great Britain"),
        ]
        var checked = 0
        for (title, expected) in rows {
            #expect(CentralFilesClassifier.printedCountry(fromChapterTitle: title) == expected, "\(title)")
            checked += 1
        }
        #expect(checked == 5)
    }

    @Test("frus1863p1/d573: a Department note in the British legation chapter is unchanged by the rule")
    func legationChapterUnchanged() throws {
        let adams = Self.chief("adams-charles-francis", surname: "Adams", forename: "Charles Francis",
                               display: "Charles Francis Adams", territory: "united-kingdom",
                               first: "1861-03-20", last: "1868-05-13")
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Seward to Lord Lyons .", dateline: "Department of State, Washington, June 18, 1863.",
            sectionPath: ["Correspondence.", "British legation."], index: try index(),
            roster: ChiefsOfMissionRoster(chiefsByTerritory: ["united-kingdom": [adams]]))
        #expect(homes.map(\.classification.category) == [.notesTo])
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["216910345"])
        #expect(homes.first?.classification.confidence == .medium)
        #expect(homes.first?.chiefOfMission == nil)
    }

    /// frus1861/d212. The title classifies to both series but only an Instructions reel covers the date;
    /// the rule decides, so that one reel is promoted — the draft left these at "Possible".
    @Test("An Instructions-only home is promoted when the rule decides")
    func instructionsOnlyHomePromoted() throws {
        let header = "Mr. Seward to Mr. Marsh ."
        let dateline = "Department of State , Washington , May 9, 1861 ."
        let path = ["Instructions and despatches", "Italy"]
        let control = CentralFilesClassifier.documentHomes(header: header, dateline: dateline, sectionPath: path,
                                                           index: try index(), roster: .empty)
        #expect(control.map(\.classification.category) == [.instructions], "fixture guard: one reel, Instructions")
        #expect(control.first?.classification.confidence == .medium)

        let homes = CentralFilesClassifier.documentHomes(
            header: header, dateline: dateline, sectionPath: path, index: try index(),
            roster: ChiefsOfMissionRoster(chiefsByTerritory: ["italy": [Self.marsh]]))
        #expect(homes.map(\.classification.category) == [.instructions])
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["149319723"])
        #expect(homes.first?.classification.confidence == .high)
        #expect(homes.first?.chiefOfMission == Self.marsh)
    }

    /// frus1874/d500. The rule decides this letter is an instruction, but the only reel covering the date is
    /// Notes to Foreign Missions: the index holds the Netherlands' instructions to 12 September 1864 and from
    /// 10 October 1888, and no volume between. Removing the reel would leave "no match", which is false; it stays
    /// at Possible (D2). Until L105 (#2070) the test read frus1861/d119, Seward to Dayton on 22 April 1861, which the
    /// index's France instructions missed only because it read `Apr. 12, 1844 - Jw1e 17, 1861` as ending on
    /// 1 January 1861.
    @Test("A Notes-to-only home is kept at Possible even when the rule decides")
    func notesToOnlyHomeKept() throws {
        let header = "No. 498. Mr. Fish to Mr. Gorham."
        let dateline = "Department of State, Washington, April 16, 1874."
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["netherlands": [Self.gorham]])
        #expect(roster.decide(header: header, dateline: dateline, geoKeys: ["netherlands"]) == Self.gorham,
                "fixture guard: the rule must decide, or keeping the reel proves nothing")
        let homes = CentralFilesClassifier.documentHomes(
            header: header, dateline: dateline, sectionPath: ["Netherlands."], index: try index(), roster: roster)
        #expect(homes.map(\.classification.category) == [.notesTo])
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["216921153"])
        #expect(homes.first?.classification.confidence == .medium)
        #expect(homes.first?.chiefOfMission == nil)
    }

    // MARK: Uniqueness

    /// The register's one same-surname pair at one post: Thomas Corwin leaves Mexico on 1864-04-27, and
    /// William H. Corwin is chargé from April 1864. The date is synthetic; the pair is real.
    @Test("Two register people with the header's surname at the post refuse, and both reels stay")
    func corwinCollisionKeepsBoth() throws {
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["mexico": [Self.thomasCorwin, Self.williamCorwin]])
        let dateline = "Department of State, Washington, April 20, 1864."
        #expect(roster.decide(header: "Mr. Seward to Mr. Corwin .", dateline: dateline, geoKeys: ["mexico"]) == nil)
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Seward to Mr. Corwin .", dateline: dateline, sectionPath: ["Mexico."],
            index: try index(), roster: roster)
        #expect(homes.map(\.classification.category) == [.instructions, .notesTo])
        #expect(homes.allSatisfy { $0.classification.confidence == .medium })
    }

    @Test("The same roster decides a date only Thomas Corwin covers")
    func corwinSingleTenureDecides() throws {
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["mexico": [Self.thomasCorwin, Self.williamCorwin]])
        let dateline = "Department of State, Washington, June 1, 1863."
        #expect(roster.decide(header: "Mr. Seward to Mr. Corwin .", dateline: dateline, geoKeys: ["mexico"])
                == Self.thomasCorwin)
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Seward to Mr. Corwin .", dateline: dateline, sectionPath: ["Mexico."],
            index: try index(), roster: roster)
        #expect(homes.map(\.classification.category) == [.instructions])
        #expect(homes.first?.classification.confidence == .high)
    }

    /// Two chiefs of DIFFERENT surnames at the post on the date — a turnover. The rule counts people
    /// matching the NAME, so this decides; counting chiefs at post would refuse 290 real documents.
    @Test("A turnover overlap still decides for the one chief the header names")
    func turnoverOverlapDecides() {
        let successor = Self.chief("fixture-successor", surname: "Successor", forename: "Test", display: "Test Successor",
                                   territory: "france", first: "1864-11-15", last: "1866-12-23")
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["france": [Self.dayton, successor]])
        #expect(roster.decide(header: "Mr. Seward to Mr. Dayton .",
                              dateline: "Department of State, Washington, November 20, 1864.",
                              geoKeys: ["france"]) == Self.dayton)
    }

    // MARK: Refusals, one condition each

    /// frus1899/d292: Hay writes to "Mr. Tower" in the Great Britain chapter, while the register's
    /// Charlemagne Tower is at St. Petersburg. Only the country differs from the control.
    @Test("A U.S. chief at another post refuses; the same letter under his own post decides")
    func towerOtherCountryKeepsBoth() throws {
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["russia": [Self.tower]])
        let header = "Mr. Hay to Mr. Tower ."
        let dateline = "Department of State , Washington , September 6, 1899 ."
        #expect(roster.decide(header: header, dateline: dateline, geoKeys: ["russia"]) == Self.tower, "control")
        #expect(roster.decide(header: header, dateline: dateline, geoKeys: ["great britain"]) == nil)
        let homes = CentralFilesClassifier.documentHomes(header: header, dateline: dateline, sectionPath: ["Great Britain"],
                                                         index: try index(), roster: roster)
        #expect(homes.map(\.classification.category) == [.instructions, .notesTo])
        #expect(homes.allSatisfy { $0.classification.confidence == .medium })
    }

    /// frus1886/d337, "No. 333. Mr. Bayard to M. Jackson .". Henry R. Jackson WAS at post (1885-03-23 …
    /// 1886-10-07), so the name and the date match and only the honorific refuses — which a Lord Lyons
    /// fixture, having no roster match at all, could never show. It pins a known cost: `M.` is OCR here.
    @Test("A foreign honorific refuses even when the name and tenure match")
    func foreignHonorificKeepsBoth() throws {
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["mexico": [Self.jackson]])
        let dateline = "Department of State, Washington, August 14, 1886."
        #expect(roster.decide(header: "No. 333. Mr. Bayard to Mr. Jackson .", dateline: dateline,
                              geoKeys: ["mexico"]) == Self.jackson, "control")
        #expect(roster.decide(header: "No. 333. Mr. Bayard to M. Jackson .", dateline: dateline, geoKeys: ["mexico"]) == nil)
        let homes = CentralFilesClassifier.documentHomes(header: "No. 333. Mr. Bayard to M. Jackson .", dateline: dateline,
                                                         sectionPath: ["Mexico"], index: try index(), roster: roster)
        #expect(homes.map(\.classification.category) == [.instructions, .notesTo])
        #expect(homes.allSatisfy { $0.classification.confidence == .medium })
    }

    @Test("A foreign sender refuses under an ordinary Department dateline")
    func foreignSenderRefused() {
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["paraguay": [Self.washburn]])
        let dateline = "Department of State, Washington, March 27, 1868."
        #expect(roster.decide(header: "Mr. Seward to Mr. Washburn .", dateline: dateline, geoKeys: ["paraguay"])
                == Self.washburn, "control")
        #expect(roster.decide(header: "Señor Benitez to Mr. Washburn .", dateline: dateline, geoKeys: ["paraguay"]) == nil)
    }

    /// Paraguay's foreign ministry styled itself "Department of State and Foreign Relations". The
    /// classifier used to read that as Department outbound; since #1514 it reads it as a foreign
    /// ministry (`isUSDepartmentDateline`), and the roster must refuse it on its own account.
    /// `frus1868p2/d409` has a foreign sender as well, so it would refuse for two reasons and test
    /// neither; this fixture keeps the U.S. sender.
    @Test("A foreign ministry's 'Department of State and Foreign …' dateline refuses")
    func foreignMinistryDatelineRefused() {
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["paraguay": [Self.washburn]])
        #expect(roster.decide(header: "Mr. Seward to Mr. Washburn .",
                              dateline: "Department of State, Washington, March 27, 1868.",
                              geoKeys: ["paraguay"]) == Self.washburn, "control")
        #expect(roster.decide(header: "Mr. Seward to Mr. Washburn .",
                              dateline: "Department of State and Foreign Relations, Luque, March 27, 1868.",
                              geoKeys: ["paraguay"]) == nil)
        #expect(roster.decide(header: "Mr. Seward to Mr. Washburn .",
                              dateline: "Department of State for Foreign Affairs, Lisbon, March 27, 1868.",
                              geoKeys: ["paraguay"]) == nil)
    }

    // MARK: Dates

    /// Dayton died at post on 1864-12-01; Seward's letters to him kept coming for days after. Ninety days
    /// past the last day is 1865-03-01.
    @Test("Ninety days of grace after the last day, and not one more")
    func graceAfterEnd() {
        func decides(_ date: String) -> Bool {
            Self.daytonRoster.decide(header: "Mr. Seward to Mr. Dayton .",
                                     dateline: "Department of State, Washington, \(date).",
                                     geoKeys: ["france"]) != nil
        }
        #expect(decides("December 5, 1864"))
        #expect(decides("March 1, 1865"), "day 90")
        #expect(!decides("March 2, 1865"), "day 91")
        #expect(!decides("March 15, 1865"))
        #expect(decides("March 18, 1861"), "the first day is inclusive")
    }

    /// Bigelow headed the Paris legation before his 1865-03-15 appointment; the register does not make him
    /// its chief then, and the rule gives no grace before the first day.
    @Test("No grace before the first day")
    func noGraceBeforeStart() {
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["france": [Self.bigelow]])
        #expect(roster.decide(header: "Mr. Seward to Mr. Bigelow .",
                              dateline: "Department of State, Washington, March 15, 1865.",
                              geoKeys: ["france"]) == Self.bigelow, "control: the first day decides")
        #expect(roster.decide(header: "Mr. Seward to Mr. Bigelow .",
                              dateline: "Department of State, Washington, March 14, 1865.",
                              geoKeys: ["france"]) == nil)
        #expect(roster.decide(header: "Mr. Seward to Mr. Bigelow .",
                              dateline: "Department of State, Washington, January 10, 1865.",
                              geoKeys: ["france"]) == nil)
    }

    /// The rule drops only the Notes-to-Foreign-Missions home. A header that mentions a consul adds the
    /// consular pair, and whatever of it resolves must survive a decision untouched. The header names the
    /// minister and routes the letter through a consul — the corpus's shape (`to Mr. Conger, via Consul
    /// Fowler`) — so the promotion it shows is one the rule should make. (Consular
    /// Instructions end in 1834 in the bundled index, so at this date only the Notes-to-Foreign-Consuls
    /// run resolves — roll 40038220.) The path is `France.` alone: a date-only consular run resolves
    /// under any title, so behind `Supplement.` the title loop would stop before reaching the country.
    @Test("A decided letter keeps its consular candidates exactly as they were")
    func consularPairUntouched() throws {
        let header = "Mr. Seward to Mr. Dayton, through the consul at Havre."
        let control = CentralFilesClassifier.documentHomes(
            header: header, dateline: Self.d573Dateline, sectionPath: ["France."], index: try index(), roster: .empty)
        #expect(control.map(\.classification.category) == [.instructions, .notesTo, .notesToForeignConsuls],
                "fixture guard: the consular run must resolve beside the diplomatic pair")

        let homes = CentralFilesClassifier.documentHomes(
            header: header, dateline: Self.d573Dateline, sectionPath: ["France."], index: try index(),
            roster: Self.daytonRoster)
        #expect(homes.map(\.classification.category) == [.instructions, .notesToForeignConsuls])
        #expect(homes.first?.classification.confidence == .high)
        let consular = try #require(homes.last)
        let controlConsular = try #require(control.last)
        #expect(consular == controlConsular)
        #expect(consular.classification.confidence == .medium && consular.chiefOfMission == nil)
        #expect(consular.rolls.map(\.naId) == ["40038220"])
    }

    @Test("A chief with no last day never matches, and neither does a dateline with no date")
    func openTenureAndUndatedRefuse() {
        let open = Self.chief("fixture-open", surname: "Dayton", forename: "William Lewis", display: "William L. Dayton",
                              territory: "france", first: "1861-03-18", last: nil)
        #expect(ChiefsOfMissionRoster(chiefsByTerritory: ["france": [open]])
            .decide(header: "Mr. Seward to Mr. Dayton .", dateline: "Department of State, Washington, November 10, 1863.",
                    geoKeys: ["france"]) == nil)
        #expect(Self.daytonRoster.decide(header: "Mr. Seward to Mr. Dayton .", dateline: "Department of State, Washington.",
                                         geoKeys: ["france"]) == nil)
    }

    // MARK: A dateline that misprints its year (#2255)

    /// A Department letter as the index stores it: its header, its dateline, the titles above it, and the day the
    /// Office of the Historian gives it, with the Office's apparent-typo mark on the dateline's date.
    struct StoredLetter {
        let header: String
        let dateline: String
        let path: [String]
        let officeDay: String
        let marked: Bool
        let volumeId: String
    }

    /// `frus1867p1` d36, as the full index at version 78 stores it: its dateline prints *February 15, 1857*, under
    /// the Office's mark, and the Office dates it 15 February 1867. Adams was in London from 1861 to 1868.
    static let d36 = StoredLetter(header: "Mr. Seward to Mr. Adams.",
                                  dateline: "Department of State, Washington, February 15, 1857.",
                                  path: ["Correspondence.", "Great Britain."], officeDay: "1867-02-15", marked: true,
                                  volumeId: "frus1867p1")
    /// `frus1881` d458, as the full index at version 78 stores it: its dateline prints *June 16, 1811*, seventy years
    /// before its volume's, unmarked, and the Office dates it 16 June 1881. Morgan was in Mexico from 1880 to 1885.
    static let d458 = StoredLetter(header: "No. 454. Mr. Blaine to Mr. Morgan.",
                                   dateline: "Department of State, Washington, June 16, 1811.", path: ["Mexico"],
                                   officeDay: "1881-06-16", marked: false, volumeId: "frus1881")

    /// The days `evaluate` looks a stored letter's rolls up by, from its dateline and its index row.
    static func rollDates(_ letter: StoredLetter) -> CountrySeriesRollDates {
        let facts = IndexingPipeline.SourceExplorerFacts(header: letter.header, dateline: letter.dateline,
                                                         despatchSerial: nil, dateISO: letter.officeDay,
                                                         dateISOMax: letter.officeDay,
                                                         datelineApparentTypo: letter.marked)
        return .reading(dateline: letter.dateline, indexed: facts, volumeId: letter.volumeId)
    }

    /// A stored letter's homes as `evaluate` finds them, through the bundled central-files index.
    private func homes(_ letter: StoredLetter, roster: ChiefsOfMissionRoster) throws -> [CentralFilesResolution] {
        CentralFilesClassifier.documentHomes(header: letter.header, dateline: letter.dateline,
                                             sectionPath: letter.path, index: try index(), roster: roster,
                                             rollDates: Self.rollDates(letter))
    }

    /// Two Department letters print a year their addressee was not at post (#2255). Since L105 (#2071) their rolls
    /// are those of the Office's date, but the rule read the printed year, found no chief and left each letter
    /// between instruction and note. Read at the Office's date, each is its minister's instruction.
    @Test("A letter whose dateline misprints its year is decided at the Office's date (#2255)")
    func misprintedLettersAreDecidedAtTheOfficesDate() throws {
        #expect(Self.rollDates(Self.d36) == .corrected(from: "1867-02-15", through: "1867-02-15"), "fixture guard")
        #expect(Self.rollDates(Self.d458) == .corrected(from: "1881-06-16", through: "1881-06-16"), "fixture guard")
        let roster = ChiefsOfMissionRoster(chiefsByTerritory: ["united-kingdom": [Self.adams], "mexico": [Self.morgan]])

        // Control: with no roster, the Office's date finds both reels, at Possible.
        let undecided = try homes(Self.d36, roster: .empty)
        #expect(undecided.map(\.classification.category) == [.instructions, .notesTo])
        #expect(undecided.flatMap { $0.rolls.map(\.naId) } == ["149312918", "216911697"])

        let adams = try homes(Self.d36, roster: roster)
        #expect(adams.map(\.classification.category) == [.instructions], "\(adams)")
        #expect(adams.flatMap { $0.rolls.map(\.naId) } == ["149312918"], "Volume 21, 27 August 1866 to 22 June 1869")
        let lead = try #require(adams.first)
        #expect(lead.classification.confidence == .high)
        #expect(lead.chiefOfMission == Self.adams)
        #expect(lead.classification.rationale
                == "From the Department of State to Charles Francis Adams, U.S. Envoy Extraordinary and Minister Plenipotentiary to Great Britain (1861–1868): an instruction.")

        let morgan = try homes(Self.d458, roster: roster)
        #expect(morgan.map(\.classification.category) == [.instructions], "\(morgan)")
        #expect(morgan.flatMap { $0.rolls.map(\.naId) } == ["149324323"], "Volume 20, 23 June 1879 to 29 December 1883")
        #expect(morgan.first?.classification.confidence == .high)
        #expect(morgan.first?.chiefOfMission == Self.morgan)
    }

    /// The register the app ships decides both letters too: the issue's reading was of the bundled register.
    @Test("The bundled register decides both misprinted letters at the Office's date (#2255)")
    func bundledRosterDecidesTheMisprintedLetters() throws {
        let adams = try homes(Self.d36, roster: .bundled)
        #expect(adams.map(\.classification.category) == [.instructions], "\(adams)")
        #expect(adams.first?.chiefOfMission?.slug == "adams-charles-francis")
        let morgan = try homes(Self.d458, roster: .bundled)
        #expect(morgan.map(\.classification.category) == [.instructions], "\(morgan)")
        #expect(morgan.first?.chiefOfMission?.slug == "morgan-philip-hicky")
    }

    /// The Office's date replaces the dateline's only where the dateline misprints it. A dateline that prints no date
    /// is looked up by the index's days (#1976), and the rule still reads the dateline alone there (#1300's D7), so
    /// it decides nothing; a year printed one off, unmarked, is the dateline's (#2071), and is read as printed.
    @Test("The rule reads the Office's date only where the dateline misprints it")
    func onlyAMisprintReadsTheOfficesDate() throws {
        let indexed = CentralFilesClassifier.documentHomes(
            header: Self.d573Header, dateline: "Department of State, Washington.", sectionPath: Self.d573Path,
            index: try index(), roster: Self.daytonRoster, rollDates: .indexed(from: "1863-11-10", through: "1863-11-10"))
        #expect(!indexed.isEmpty, "fixture guard: the index's day finds the reels")
        #expect(indexed.allSatisfy { $0.chiefOfMission == nil && $0.classification.confidence == .medium }, "\(indexed)")

        // Printed a year after Adams left London, unmarked and a year from the Office's: read as printed, no chief.
        let oneOff = StoredLetter(header: Self.d36.header, dateline: "Department of State, Washington, February 15, 1869.",
                                  path: Self.d36.path, officeDay: "1868-02-15", marked: false, volumeId: "frus1868p1")
        #expect(Self.rollDates(oneOff) == .dateline("1869-02-15"), "fixture guard")
        let printed = try homes(oneOff, roster: ChiefsOfMissionRoster(chiefsByTerritory: ["united-kingdom": [Self.adams]]))
        #expect(!printed.isEmpty, "fixture guard: the printed day finds the reels")
        #expect(printed.allSatisfy { $0.chiefOfMission == nil && $0.classification.confidence == .medium }, "\(printed)")
    }
}

// MARK: - The dateline's year (#1975)

/// The one rule Source Explorer reads a document's date and year from its dateline by
/// (`CentralFilesClassifier.datelineDateISO(from:)` and `documentYear(fromDateline:)`), over the datelines it
/// misread. Each is a dateline of the 553 catalogue volumes as the index stores it, read at index version 76.
///
/// Version history:
///   1.0 — 2026-11-26 (#1975, plan of record row L31): initial implementation
///   1.1 — 2026-12-28 (row L187): a comma after the month
@Suite("The dateline's year (#1975)")
struct DatelineYearRuleTests {

    @Test("A Zulu time printed after the day is no year; one printed after the year leaves it alone")
    func zuluTimeIsNoYear() {
        // frus1969-76v09 d46, frus1969-76v10 d138, frus1969-76ve11p2 d143: the only three of the corpus's
        // datelines that print the time group with no year.
        for dateline in ["Saigon, October 22, 1515Z.", "Washington, August 19, 1412Z.", "Santiago, October 3, 1725Z."] {
            #expect(CentralFilesClassifier.datelineDateISO(from: dateline) == nil, "\(dateline)")
            #expect(CentralFilesClassifier.documentYear(fromDateline: dateline) == nil, "\(dateline)")
        }
        #expect(CentralFilesClassifier.datelineDateISO(from: "Washington, July 4, 1961, 1312Z.") == "1961-07-04")
    }

    @Test("A day-first date is the sent date, before a received date printed after it")
    func dayFirstIsTheSentDate() {
        #expect(CentralFilesClassifier.datelineDateISO(from: "Paris, 15 December, 1918. [Received January 7, 1919.]")
                == "1918-12-15")
        #expect(CentralFilesClassifier.documentYear(
            fromDateline: "Bucharest, 19 December, 1918. [Received February 17, 1919.]") == 1918)
        #expect(CentralFilesClassifier.documentYear(
            fromDateline: "Seoul, 27 December 1946. [Received January 10, 1947.]") == 1946)
        // A pre-1906 day-first dateline gives the classifier its day, where it gave none.
        #expect(CentralFilesClassifier.datelineDateISO(from: "Madrid, 24 December, 1872.") == "1872-12-24")
        // A received date after a month-first one is still passed over.
        #expect(CentralFilesClassifier.datelineDateISO(from: "Paris, June 1, 1920. [Received June 3, 1920.]")
                == "1920-06-01")
    }

    @Test("The editors' bracketed year is the year, whether or not the TEI's own date follows it")
    func editorsBracketedYear() {
        #expect(CentralFilesClassifier.documentYear(
            fromDateline: "Moscow, January 11, 1940 [1941]—4 p.m. [Received 9:56 p.m.]") == 1941)
        #expect(CentralFilesClassifier.documentYear(fromDateline: "[Washington,] January 3, 1944[1945].") == 1945)
        #expect(CentralFilesClassifier.datelineDateISO(from: "Peiping, 16 January 1945 [1946].") == "1946-01-16")
        // frus1925v02 d17, which the TEI dates 1924-10-22: the original's slip, which the editors correct.
        #expect(CentralFilesClassifier.documentYear(
            fromDateline: "Habana, October 22, 1924 [1925]. [Received October 27.]") == 1925)
        // Three datelines print the last figure alone, and the TEI keeps the original's slip in each (row L187).
        #expect(CentralFilesClassifier.datelineDateISO(from: "Washington, January 4, 1861 [2.]") == "1862-01-04", "frus1862 d198")
        #expect(CentralFilesClassifier.datelineDateISO(from: "Embassy of the United States, London, January 6, 1895 [6].")
                == "1896-01-06", "frus1895p1 d545")
        // A longer number after a year is no year's, and a bracket further on is no correction.
        #expect(CentralFilesClassifier.documentYear(fromDateline: "Washington, May 2, 1919 [12].") == 1919)
        #expect(CentralFilesClassifier.documentYear(fromDateline: "Paris, May 2, 1919, noon [3].") == 1919)
    }

    @Test("The strict parse holds its year to 1600–2029: a misprint reads no year, a colonial charter keeps its own")
    func strictParseRange() {
        for dateline in ["Washington, April 5, 1291—5 p.m.", "Madrid, January 28, 7928—2 p.m. [Received 3:55 p.m.]",
                         "Washington, June 10, 1054—7:18 p.m."] {
            #expect(CentralFilesClassifier.datelineDateISO(from: dateline) == nil, "\(dateline)")
            #expect(CentralFilesClassifier.documentYear(fromDateline: dateline) == nil, "\(dateline)")
        }
        // frus1872p2v5 d5 and frus1873p2v3 d31: an 1800 floor would have taken their dates away (the owner's
        // choice of 1600, 2026-11-26).
        #expect(CentralFilesClassifier.datelineDateISO(
            from: "Extract from the charter of Massachusetts Bay, granted by Charles I of England, March 4, 1628.")
                == "1628-03-04")
        #expect(CentralFilesClassifier.datelineDateISO(from: "Annapolis, Md., In Council, August 23, 1793.")
                == "1793-08-23")
    }

    @Test("A year ends before an ASCII letter only: a glued digit or a garbled dash after it still reads")
    func yearEndsBeforeALetterOnly() {
        // frus1881 d107 and frus1961-63v04 d58, which a word boundary after the year would have refused.
        #expect(CentralFilesClassifier.datelineDateISO(from: "Department of State, Washington, November 30, 18811.")
                == "1881-11-30")
        #expect(CentralFilesClassifier.datelineDateISO(from: "Saigon, September 4, 1963è8 p.m.") == "1963-09-04")
    }

    /// 96 datelines print a comma after the month, and the page said of them that they print no date. Of the 96, 94 give the day the Office
    /// gives the document (row L187). A Jewish year's date before it is still passed over: it's no month of the calendar's.
    @Test("A comma after the month is no less a date, where the dateline prints no other")
    func commaAfterTheMonth() {
        // frus1864p2 d287, frus1864p2 d540 and frus1875v02 d184, whose year is a misprint of the volume's.
        #expect(CentralFilesClassifier.datelineDateISO(from: "Department of State, Washington, February, 23, 1864.") == "1864-02-23")
        #expect(CentralFilesClassifier.datelineDateISO(from: "Department of State, Washington,. October, 21, 1864.") == "1864-10-21")
        #expect(CentralFilesClassifier.datelineDateISO(
            from: "Legation of the United States, St. Petersburg, Sept, 12, 1874. (Received October 1.)") == "1874-09-12")
        // frus1864p4 d446
        #expect(CentralFilesClassifier.datelineDateISO(
            from: "Board of Delegates of American Israelites. New York, Kislev, 14, 5624, November 25, 1863.") == "1863-11-25")
    }

    @Test("The datelines the rule read right read as before")
    func unchangedReadings() {
        #expect(CentralFilesClassifier.documentYear(fromDateline: "Ref. telegram No. 1805. Tokyo, March 14, 1905.") == 1905)
        #expect(CentralFilesClassifier.datelineDateISO(from: "Department of State , Washington , November 10, 1863.")
                == "1863-11-10")
        #expect(CentralFilesClassifier.datelineDateISO(from: "Executive Mansion , Washington, D. C. , 1861 .") == nil)
        #expect(CentralFilesClassifier.documentYear(fromDateline: "Executive Mansion , Washington, D. C. , 1861 .") == 1861)
        #expect(CentralFilesClassifier.documentYear(fromDateline: "An antique note dated 1799.") == nil)
        #expect(CentralFilesClassifier.documentYear(fromDateline: "Moscow, undated.") == nil)
        #expect(CentralFilesClassifier.documentYear(fromDateline: nil) == nil)
    }
}

// MARK: - Source Explorer's shared evaluation (2026-09-13)

/// The gate, the outcome states, the serial label and the year both Source Explorer views now take from
/// `CentralFilesClassifier` rather than deciding each for themselves.
///
/// Version history:
///   1.0 — 2026-09-13: initial implementation
struct SourceExplorerEvaluationTests {

    private static let d573Facts = IndexingPipeline.SourceExplorerFacts(
        header: AddresseeRuleTests.d573Header, dateline: AddresseeRuleTests.d573Dateline, despatchSerial: "428")

    /// The d573 History route — no dateline, no year — with every gate condition passing unless overridden.
    private static func input(facts: SourceExplorerFactsLookup = .found(d573Facts), routeYear: Int? = nil,
                              volumeId: String? = "frus1863p2", documentId: String? = "d573",
                              pipeline: Bool = true, indexFailed: Bool = false, index: Bool = true,
                              path: CountrySeriesSectionPathRead = .path(AddresseeRuleTests.d573Path)) -> CountrySeriesGateInput {
        CountrySeriesGateInput(
            routeYear: routeYear, volumeId: volumeId, documentId: documentId, pipelineAvailable: pipeline,
            facts: facts,
            context: SourceExplorerDocumentContext.hydrate(routeHeader: documentId, routeDateline: nil,
                                                           routeYear: routeYear, documentId: documentId,
                                                           indexed: facts.facts),
            centralFilesIndexAvailable: index, sectionPath: path, indexFailed: indexFailed)
    }

    private static func facts(dateline: String?) -> SourceExplorerFactsLookup {
        .found(IndexingPipeline.SourceExplorerFacts(header: "Mr. Seward to Mr. Dayton.", dateline: dateline,
                                                    despatchSerial: nil))
    }

    // MARK: The gate

    @Test("Each gate refusal is reached by breaking exactly one condition")
    func gateReasons() {
        #expect(CentralFilesClassifier.gate(Self.input()) == nil, "every condition holds")
        #expect(CentralFilesClassifier.gate(Self.input(path: .unread)) == nil, "an unread structure passes")
        #expect(CentralFilesClassifier.gate(Self.input(routeYear: 1905)) == nil, "1905 is pre-1906")

        let cases: [(CountrySeriesGateInput, CountrySeriesOutcome)] = [
            (Self.input(routeYear: 1907), .notApplicable),
            (Self.input(volumeId: nil), .notChecked(.noDocumentIdentity)),
            (Self.input(documentId: nil), .notChecked(.noDocumentIdentity)),
            (Self.input(pipeline: false), .notChecked(.indexStarting)),
            // An index that wouldn't open isn't starting (row L198, issue 2407).
            (Self.input(pipeline: false, indexFailed: true), .notChecked(.indexFailed)),
            (Self.input(facts: .failed), .notChecked(.indexReadFailed)),
            (Self.input(facts: .missing), .notChecked(.documentNotIndexed)),
            (Self.input(facts: Self.facts(dateline: nil)), .notChecked(.noDateline)),
            (Self.input(facts: Self.facts(dateline: "Department of State, Washington.")), .notChecked(.noYear)),
            (Self.input(facts: Self.facts(dateline: "Department of State, Washington, August 15, 1906.")), .notApplicable),
            (Self.input(index: false), .notChecked(.centralFilesIndexMissing)),
            (Self.input(path: .noStructure), .notChecked(.noVolumeStructure)),
            (Self.input(path: .readFailed), .notChecked(.indexReadFailed)),
            (Self.input(path: .path([])), .notChecked(.documentNotInStructure)),
        ]
        var reasons = Set<String>()
        for (input, expected) in cases {
            let outcome = CentralFilesClassifier.gate(input)
            #expect(outcome == expected, "\(input) → \(String(describing: outcome))")
            #expect(outcome != .noMatch)
            if case .notChecked(let reason) = outcome { reasons.insert("\(reason)") }
        }
        #expect(reasons == Set(CountrySeriesOutcome.NotCheckedReason.allCases.map { "\($0)" }),
                "the gate reaches \(reasons.count) of the \(CountrySeriesOutcome.NotCheckedReason.allCases.count) reasons")
    }

    /// The Department of State filed by country until August 14, 1906, the last day in the rolls of one country after another. The gate
    /// stopped at the year, so *FRUS*, 1906 had no rolls (row L175, the owner's answer 821).
    @Test("In 1906 the day tells whether a document was filed by country", arguments: [
        ("Department of State, Washington, January 3, 1906.", nil, nil, true),
        ("American Embassy, Tokyo, August 14, 1906.", nil, nil, true),
        ("American Embassy, Tokyo, August 15, 1906.", nil, nil, false),
        ("American Embassy, Tokyo, December 1, 1906.", nil, nil, false),
        // The dateline prints no day: the index's, and its last where the editors date the document across several.
        ("American Embassy, Tokyo.", "1906-06-15", nil, true),
        ("American Embassy, Tokyo, 1906.", "1906-08-01", "1906-08-31", false),
        // No day anywhere: the year alone can't tell.
        ("American Embassy, Tokyo, 1906.", nil, nil, false),
    ] as [(String, String?, String?, Bool)])
    func the1906Gate(_ dateline: String, _ day: String?, _ through: String?, _ checked: Bool) {
        let facts = SourceExplorerFactsLookup.found(.init(header: "Ambassador Wright to the Secretary of State.", dateline: dateline,
                                                          despatchSerial: nil, dateISO: day, dateISOMax: through))
        #expect(CentralFilesClassifier.gate(Self.input(facts: facts)) == (checked ? nil : .notApplicable), "\(dateline)")
        #expect(CentralFilesClassifier.gate(Self.input(facts: facts, routeYear: 1906)) == (checked ? nil : .notApplicable),
                "the year the host passes can't tell either: \(dateline)")
        // One that prints a source note was filed where its note says.
        var noted = Self.input(facts: facts)
        noted.hasSourceNote = true
        #expect(CentralFilesClassifier.gate(noted) == .notApplicable, "\(dateline)")
    }

    /// With no dateline there is nothing to place the document by, and it says that, not that it is a later document.
    @Test("A document of early 1906 with no dateline says what is missing")
    func early1906WithNoDateline() {
        func gate(_ day: String) -> CountrySeriesOutcome? {
            CentralFilesClassifier.gate(Self.input(facts: .found(.init(header: "x", dateline: nil, despatchSerial: nil, dateISO: day)),
                                                   routeYear: 1906))
        }
        #expect(gate("1906-05-01") == .notChecked(.noDateline))
        #expect(gate("1906-09-01") == .notApplicable)
    }

    /// The day is in the index where the dateline prints none. A row that couldn't be read leaves it unknown, and then the section
    /// doesn't call the document a later one.
    @Test("A document of 1906 whose row couldn't be read isn't called a later one")
    func unread1906Document() {
        #expect(CentralFilesClassifier.gate(Self.input(facts: .failed, routeYear: 1906)) == .notChecked(.indexReadFailed))
        #expect(CentralFilesClassifier.gate(Self.input(facts: .missing, routeYear: 1906)) == .notChecked(.documentNotIndexed))
        #expect(CentralFilesClassifier.gate(Self.input(facts: .failed, routeYear: 1907)) == .notApplicable)
        #expect(CentralFilesClassifier.gate(Self.input(facts: Self.facts(dateline: "Tokyo, 1906."), routeYear: 1906)) == .notApplicable,
                "the row was read, and it gives no day either")
    }

    /// A source note changes nothing for a document from before 1906: the few that print one are from the volumes of 1907.
    @Test("Before 1906 the year is enough")
    func before1906TheYearIsEnough() {
        #expect(CentralFilesClassifier.isFiledByCountry(year: 1905, lastDay: nil, hasSourceNote: true))
        #expect(CentralFilesClassifier.isFiledByCountry(year: 1861, lastDay: "1861-12-31", hasSourceNote: false))
        #expect(!CentralFilesClassifier.isFiledByCountry(year: 1907, lastDay: "1906-01-01", hasSourceNote: false))
    }

    // MARK: evaluate, through a real index

    /// A volume shaped like `frus1863p2`: `d573` inside a `France.` chapter with its printed serial, and
    /// `d1` with no dateline, indexed through the real pipeline — so `evaluate` reads the row and the
    /// volume structure the app reads.
    private static func indexedD573Volume() async throws -> (dir: URL, db: URL, pipeline: IndexingPipeline) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSEvaluate-\(UUID().uuidString)", isDirectory: true)
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let xml = """
        <?xml version="1.0"?>
        <TEI><text><body>
        <div type="chapter" xml:id="ch1">
          <head>France.</head>
          <div type="document" xml:id="d573">
            <head>Mr. Seward to Mr. Dayton.</head>
            <opener><dateline>Department of State , Washington , November 10, 1863.</dateline>
              <seg rendition="#left">No. 428.]</seg></opener>
            <p>Sir: Your despatch has been received.</p>
          </div>
          <div type="document" xml:id="d1">
            <head>A memorandum</head>
            <p>This document prints no dateline.</p>
          </div>
        </div>
        </body></text></TEI>
        """
        try xml.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        return (dir, dbURL, pipeline)
    }

    /// The route History, the Research tab and a restored window take: the xml:id as the header, no dateline.
    private static func route(_ documentId: String = "d573", year: Int? = nil) -> CountrySeriesRoute {
        CountrySeriesRoute(header: documentId, dateline: nil, year: year, volumeId: "vol1", documentId: documentId)
    }

    @Test("evaluate: the Research-tab route to d573 hydrates from the index and resolves to Instructions alone")
    func evaluateResolvesD573FromTheIndex() async throws {
        let fixture = try await Self.indexedD573Volume()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }
        let index = try #require(CentralFilesIndexStore.shared)
        let result = await CentralFilesClassifier.evaluate(
            route: Self.route(), pipeline: fixture.pipeline, index: index,
            roster: AddresseeRuleTests.daytonRoster, astCache: DocumentASTCache(), volumeURL: nil)
        #expect(result.context.header.contains("Mr. Seward to Mr. Dayton"), "not the route's xml:id: \(result.context.header)")
        #expect(result.context.dateline?.contains("November 10, 1863") == true)
        #expect(result.context.year == 1863)
        #expect(result.context.despatchSerial == "428")
        let homes = result.outcome.homes
        #expect(homes.map(\.classification.category) == [.instructions], "\(result.outcome)")
        #expect(homes.flatMap { $0.rolls.map(\.naId) } == ["149305041"])
        #expect(homes.first?.classification.confidence == .high)
        #expect(homes.first?.chiefOfMission == AddresseeRuleTests.dayton)
        #expect(result.outcome == .resolved(homes, serialLabel: .instruction))
    }

    @Test("evaluate with the bundled register, which the app passes, names Dayton for d573")
    func evaluateReadsTheBundledRoster() async throws {
        let fixture = try await Self.indexedD573Volume()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }
        let index = try #require(CentralFilesIndexStore.shared)
        let result = await CentralFilesClassifier.evaluate(
            route: Self.route(), pipeline: fixture.pipeline, index: index,
            roster: .bundled, astCache: DocumentASTCache(), volumeURL: nil)
        let homes = result.outcome.homes
        #expect(homes.map(\.classification.category) == [.instructions], "\(result.outcome)")
        #expect(homes.first?.chiefOfMission?.slug == "dayton-william-lewis")
        #expect(homes.first?.classification.rationale.contains("William L. Dayton") == true)
    }

    /// Each refusal `evaluate` reaches from real reads, not from a hand-built gate input. The last three
    /// alter the fixture's database in place, so they run last: an emptied structure table, no structure
    /// table, then no document table.
    @Test("evaluate: no row, no pipeline, a later year, no dateline, no structure, and failed structure and row reads")
    func evaluateRefusals() async throws {
        let fixture = try await Self.indexedD573Volume()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }
        let index = try #require(CentralFilesIndexStore.shared)
        func outcome(_ route: CountrySeriesRoute, pipeline: IndexingPipeline?) async -> CountrySeriesOutcome {
            await CentralFilesClassifier.evaluate(route: route, pipeline: pipeline, index: index,
                                                  roster: AddresseeRuleTests.daytonRoster,
                                                  astCache: DocumentASTCache(), volumeURL: nil).outcome
        }
        #expect(!(await outcome(Self.route(), pipeline: fixture.pipeline)).homes.isEmpty,
                "fixture guard: d573 must resolve, or the refusals below prove nothing")
        #expect(await outcome(Self.route("d999"), pipeline: fixture.pipeline) == .notChecked(.documentNotIndexed))
        #expect(await outcome(Self.route(), pipeline: nil) == .notChecked(.indexStarting))
        let later = await CentralFilesClassifier.evaluate(
            route: Self.route(year: 1908), pipeline: fixture.pipeline, index: index,
            roster: AddresseeRuleTests.daytonRoster, astCache: DocumentASTCache(), volumeURL: nil)
        #expect(later.outcome == .notApplicable)
        // Answered before the index read: the route's own xml:id header, not the indexed one. The gate would
        // return .notApplicable either way, so only the context shows the pipeline was not waited on.
        #expect(later.context.header == "d573" && later.context.dateline == nil && later.context.year == 1908,
                "a later year must not wait on the pipeline for a row it never uses: \(later.context)")
        #expect(await outcome(Self.route("d1"), pipeline: fixture.pipeline) == .notChecked(.noDateline))

        var handle: OpaquePointer?
        #expect(sqlite3_open(fixture.db.path, &handle) == SQLITE_OK)
        defer { sqlite3_close(handle) }
        #expect(sqlite3_exec(handle, "DELETE FROM volume_structures WHERE volume_id = 'vol1'", nil, nil, nil) == SQLITE_OK)
        #expect(sqlite3_changes(handle) == 1, "the fixture's structure row must be the one removed")
        #expect(await outcome(Self.route(), pipeline: fixture.pipeline) == .notChecked(.noVolumeStructure))
        #expect(sqlite3_exec(handle, "DROP TABLE volume_structures", nil, nil, nil) == SQLITE_OK)
        #expect(await outcome(Self.route(), pipeline: fixture.pipeline) == .notChecked(.indexReadFailed),
                "a structure read that throws is a read failure, not an absent structure")
        // Now the row read throws too. The route's own header surviving shows the failure was the row
        // read's: had it succeeded, the context would carry the indexed header.
        #expect(sqlite3_exec(handle, "DROP TABLE document_cache", nil, nil, nil) == SQLITE_OK)
        let failedRow = await CentralFilesClassifier.evaluate(
            route: Self.route(), pipeline: fixture.pipeline, index: index,
            roster: AddresseeRuleTests.daytonRoster, astCache: DocumentASTCache(), volumeURL: nil)
        #expect(failedRow.outcome == .notChecked(.indexReadFailed),
                "a row read that throws is a read failure, not an unindexed document")
        #expect(failedRow.context.header == "d573" && failedRow.context.dateline == nil, "\(failedRow.context)")
    }

    /// The rolls run to August 14, 1906, and the sentences put the line at the year (row L175, the owner's answer 853).
    @Test("What the section says of its years is the day the Numerical File began")
    func theSectionsSentencesNameAugust1906() {
        #expect(CountrySeriesOutcome.notApplicableMessage
                == "This document has no archival source note. Without one, the app can suggest digitized rolls only for documents from "
                + "before August 15, 1906, when the Department of State changed how it filed its correspondence.")
        #expect(CentralFilesClassifier.numericalFileOpened == "1906-08-15", "the sentence's day is the gate's")
        for message in [CountrySeriesOutcome.loadingMessage] + CountrySeriesOutcome.NotCheckedReason.allCases.map(\.message) {
            #expect(!message.contains("1906"), "\(message)")
        }
    }

    @Test("Every state says something different, and none claims a prediction was attempted")
    func notCheckedMessagesDistinct() {
        let reasons = CountrySeriesOutcome.NotCheckedReason.allCases
        // Ten since row L198, with an index that wouldn't open.
        #expect(reasons.count == 10)
        let messages = reasons.map(\.message) + [CountrySeriesOutcome.loadingMessage, CountrySeriesOutcome.notApplicableMessage]
        #expect(Set(messages).count == messages.count, "two states share a sentence")
        for message in messages {
            #expect(!message.isEmpty)
            #expect(!message.contains("couldn’t be predicted") && !message.contains("couldn't be predicted"),
                    "only a check that ran and found nothing may say that: \(message)")
        }
        // Indexing a volume does not change the load key, so this state must not promise to fill in.
        let notIndexed = CountrySeriesOutcome.NotCheckedReason.documentNotIndexed.message
        #expect(!notIndexed.contains("fills in") && !notIndexed.contains("when it is ready"))
    }

    // MARK: The year

    /// The platform's `extractYear` forwards to the kit's rule since #1975, so the two cannot drift; this
    /// holds the forwarding, over the cases the copies read wrong as well as those they read right.
    #if !SWIFT_PACKAGE // DocumentView and MacDocumentView, whose extractYear it reads, are the app's
    @Test("documentYear(fromDateline:) agrees with the platform's extractYear")
    @MainActor
    func documentYearParity() {
        func platform(_ dateline: String?) -> Int? {
            #if os(iOS)
            return DocumentView.extractYear(from: dateline)
            #elseif os(macOS)
            return MacDocumentView.extractYear(from: dateline)
            #else
            return nil
            #endif
        }
        let datelines: [String?] = [
            "Department of State, Washington, November 30, 1862.", "Department of State , Washington , November 10, 1863.",
            "Legation of the United States, Berne, September 28, 1875.", "American Legation, Tokyo, March 14, 1905.",
            "Washington, January 1, 1906.", "Washington, January 1, 2029.", "Meeting held in room 2030.",
            "An antique note dated 1799.", "Department of State, Washington.",
            "Ref. telegram No. 1805. Tokyo, March 14, 1905.", "Executive Mansion , Washington, D. C. , 1861 .", nil,
            "Saigon, October 22, 1515Z.", "Paris, 15 December, 1918. [Received January 7, 1919.]",
            "Moscow, January 11, 1940 [1941]—4 p.m.", "Washington, April 5, 1291—5 p.m.",
        ]
        var checked = 0
        for dateline in datelines {
            #expect(CentralFilesClassifier.documentYear(fromDateline: dateline) == platform(dateline), "\(String(describing: dateline))")
            checked += 1
        }
        #expect(checked == 16)
        #expect(platform("Saigon, October 22, 1515Z.") == nil && platform("Moscow, January 11, 1940 [1941]—4 p.m.") == 1941,
                "fixture guard: the platform reads the fixed rule, not a copy")
        #expect(CentralFilesClassifier.documentYear(fromDateline: "Executive Mansion , Washington, D. C. , 1861 .") == 1861,
                "fixture guard: the loose scan must be exercised")
    }
    #endif

    // MARK: The index's date (#1976)

    /// A volume whose datelines print no year, or a year alone, beside the date the index stores for each,
    /// indexed through the real pipeline: four of Motley's despatches from Vienna under `Austria.`, and two
    /// documents of 1909, one with no dateline and one dated `undated`.
    private static func indexedUndatedVolume() async throws -> (dir: URL, pipeline: IndexingPipeline) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSIndexDate-\(UUID().uuidString)", isDirectory: true)
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        func despatch(_ id: String, _ dateline: String, min: String, max: String? = nil) -> String {
            let maxAttribute = max.map { " frus:doc-dateTime-max=\"\($0)\"" } ?? ""
            return """
              <div type="document" xml:id="\(id)" frus:doc-dateTime-min="\(min)"\(maxAttribute)>
                <head>Mr. Motley to Mr. Seward.</head>
                <opener><dateline>\(dateline)</dateline></opener>
                <p>Sir: I have the honor to report.</p>
              </div>
            """
        }
        let xml = """
        <?xml version="1.0"?>
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
        <div type="chapter" xml:id="ch1">
          <head>Austria.</head>
        \(despatch("d119", "Legation of the United States, Vienna, November 14, 1864.", min: "1864-11-14T00:00:00-05:00"))
        \(despatch("d120", "Legation of the United States, Vienna, November 14.", min: "1864-11-14T00:00:00-05:00"))
        \(despatch("d121", "Legation of the United States, Vienna, undated.", min: "1864-12-01T00:00:00-05:00",
                   max: "1865-02-28T00:00:00-05:00"))
        \(despatch("d122", "Legation of the United States, Vienna, 1864.", min: "1864-11-14T00:00:00-05:00"))
        \(despatch("d123", "Legation of the United States, Vienna, 1864.", min: "1866-11-14T00:00:00-05:00"))
        </div>
        <div type="chapter" xml:id="ch2">
          <head>Miscellaneous.</head>
          <div type="document" xml:id="d429" frus:doc-dateTime-min="1909-06-01T00:00:00-05:00">
            <head>Memorandum</head>
            <p>This document prints no dateline.</p>
          </div>
          <div type="document" xml:id="d430" frus:doc-dateTime-min="1909-06-02T00:00:00-05:00">
            <head>Memorandum</head>
            <opener><dateline>Washington, undated.</dateline></opener>
            <p>This one prints a dateline with no date.</p>
          </div>
          <div type="document" xml:id="d91" frus:doc-dateTime-min="1910-05-01T00:00:00-05:00">
            <head>A despatch</head>
            <opener><dateline>Washington, <date when="1914-05-01">May 1, 1914</date>.</dateline></opener>
          </div>
          <div type="document" xml:id="d46" frus:doc-dateTime-min="1972-10-22T00:00:00-05:00">
            <head>A telegram</head>
            <opener><dateline>Saigon, October 22, 1515Z.</dateline></opener>
          </div>
          <div type="document" xml:id="d17" frus:doc-dateTime-min="1924-10-22T00:00:00-05:00">
            <head>A despatch</head>
            <opener><dateline>Habana, October 22, 1924 [1925].<note n="1">Received October 27.</note></dateline></opener>
          </div>
        </div>
        </body></text></TEI>
        """
        try xml.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        return (dir, pipeline)
    }

    @Test("A document whose dateline gives no year takes the index's: a 1909 one is outside the pre-1906 section")
    func indexDateGivesTheYear() async throws {
        let fixture = try await Self.indexedUndatedVolume()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }
        let index = try #require(CentralFilesIndexStore.shared)
        for documentId in ["d429", "d430"] {
            let result = await CentralFilesClassifier.evaluate(
                route: Self.route(documentId), pipeline: fixture.pipeline, index: index,
                roster: AddresseeRuleTests.daytonRoster, astCache: DocumentASTCache(), volumeURL: nil)
            #expect(result.context.year == 1909, "\(documentId): \(result.context)")
            #expect(result.outcome == .notApplicable, "\(documentId): \(result.outcome)")
        }
    }

    /// The owner's choice of 2026-11-26 (row L31): "Look rolls up by the index date", where a dateline that
    /// prints no year left 462 pre-1906 documents unchecked and 266 that print a year alone listed every roll.
    @Test("Where a pre-1906 dateline prints no date, the rolls are those covering the index's date")
    func preNineteenOhSixLooksRollsUpByTheIndexDate() async throws {
        let fixture = try await Self.indexedUndatedVolume()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }
        let index = try #require(CentralFilesIndexStore.shared)
        func rolls(_ documentId: String) async -> (outcome: CountrySeriesOutcome, rolls: [String]) {
            let outcome = await CentralFilesClassifier.evaluate(
                route: Self.route(documentId), pipeline: fixture.pipeline, index: index,
                roster: AddresseeRuleTests.daytonRoster, astCache: DocumentASTCache(), volumeURL: nil).outcome
            return (outcome, outcome.homes.filter { $0.classification.category == .despatches }
                .flatMap { $0.rolls.map(\.naId) })
        }
        // Austria's despatches of January 1864 to December 1865, one roll of the series' 51.
        let roll1864 = "189207217"
        let dated = await rolls("d119").rolls
        // A printed year the index's date contradicts keeps the undated lookup it had: every roll of the series.
        let undated = await rolls("d123").rolls
        #expect(dated.contains(roll1864) && dated.count < 5, "fixture guard, the day printed in full: \(dated)")
        #expect(undated.count > 40 && undated.contains(roll1864), "\(undated.count) rolls")
        let day = await rolls("d120"), interval = await rolls("d121"), printedYear = await rolls("d122")
        #expect(day.rolls == dated, "a day is looked up as a dateline printing it is: \(day.outcome)")
        #expect(printedYear.rolls == dated, "a printed year the index's date agrees with: \(printedYear.outcome)")
        // December 1864 to February 1865: the 1864–65 roll, and not the next, of January 1866 on (`189207646`).
        #expect(interval.rolls.contains(roll1864) && !interval.rolls.contains("189207646")
                && interval.rolls.count < undated.count, "an interval: \(interval.outcome)")
    }

    /// The Source Explorer export reads a parse's year (`SourceExplorerDocumentContext.year(of:volumeId:)`) and the
    /// views hydrate one from the index: the two are one rule over the dateline, the date the index stores and the
    /// Office's mark on the dateline's date, by the same functions, so they give every document of a volume the
    /// same year (#1976, #2071).
    @Test("The year of a volume's parse is the year Source Explorer hydrates from an index of the same file")
    func yearOfAParseIsTheHydratedYear() async throws {
        let fixture = try await Self.indexedUndatedVolume()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }
        let bytes = try Data(contentsOf: fixture.dir.appendingPathComponent("volumes/vol1.xml"))
        let parsed = try await FRUSDocumentParser().parseVolumeFull(volumeData: bytes, named: "vol1.xml")
        var compared: [String: Int?] = [:]
        for document in parsed.documents {
            let facts = try await fixture.pipeline.sourceExplorerFacts(volumeId: "vol1", documentId: document.documentId)
            let hydrated = SourceExplorerDocumentContext.hydrate(
                routeHeader: document.documentId, routeDateline: nil, routeYear: nil, volumeId: "vol1",
                documentId: document.documentId, indexed: facts).year
            #expect(SourceExplorerDocumentContext.year(of: document, volumeId: "vol1") == hydrated,
                    "\(document.documentId)")
            compared[document.documentId] = hydrated
        }
        #expect(compared == ["d119": 1864, "d120": 1864, "d121": 1864, "d122": 1864, "d123": 1864, "d429": 1909, "d430": 1909,
                             "d91": 1914, "d46": 1972, "d17": 1925], "fixture guard: each way the two once differed")
    }

    // MARK: A misprinted dateline (#2071)

    /// A volume's years, from its id by the rule the manifest's `subseries` is read by.
    @Test("A volume's years are read from its id, as the manifest's subseries is")
    func aVolumesYearsComeFromItsId() {
        #expect(DatelineMisprint.volumeYears("frus1910") == 1910...1910)
        #expect(DatelineMisprint.volumeYears("frus1864p3") == 1864...1864)
        #expect(DatelineMisprint.volumeYears("frus1952-54v07p2") == 1952...1954)
        #expect(DatelineMisprint.volumeYears("frus1969-76ve05p1") == 1969...1976)
        #expect(DatelineMisprint.volumeYears("frus1981-88v13") == 1981...1988)
        #expect(DatelineMisprint.volumeYears("frus1917-72PubDip") == 1917...1972)
        #expect(DatelineMisprint.volumeYears("vol1") == nil && DatelineMisprint.volumeYears(nil) == nil)
    }

    /// The owner's answer 210: the Office's date wins where it marks the dateline's date as an apparent typo, or
    /// where the printed year is ten or more years outside the volume's and the Office's year is inside them.
    /// `frus1914` d602's *February 11, 1907*, seven years out, is right, as the document beside it confirms, and
    /// stays; `frus1949v09` d28's *Lisbon, May 19, 1919* does not. `frus1872p2v5`'s papers of 1663 to 1863, whose
    /// Office's dates are outside their volume's 1872 too, are read as printed.
    @Test("The Office's date wins on its own mark, or ten years outside the volume's with the Office's inside")
    func theOfficesDateWinsOnEvidence() {
        func wins(_ printed: Int?, _ office: Int?, _ volumeId: String?, marked: Bool = false) -> Bool {
            DatelineMisprint.officeDateWins(printedYear: printed, officeYear: office, volumeId: volumeId,
                                            apparentTypo: marked)
        }
        #expect(!wins(1907, 1914, "frus1914"), "seven years before the volume's: frus1914 d602, which is right")
        #expect(!wins(1905, 1914, "frus1914") && wins(1904, 1914, "frus1914"), "nine years before stays, ten does not")
        #expect(!wins(1923, 1914, "frus1914") && wins(1924, 1914, "frus1914"), "and after")
        #expect(!wins(1960, 1953, "frus1952-54v07p2") && wins(1964, 1953, "frus1952-54v07p2"),
                "a span is bounded by its last year")
        #expect(wins(1919, 1949, "frus1949v09"), "frus1949v09 d28, thirty years before")
        #expect(!wins(1862, 1861, "frus1872p2v5") && !wins(1663, 1863, "frus1872p2v5"),
                "the Office's year outside the volume's too: frus1872p2v5's d108 and its Carolina charter, d7")
        #expect(wins(1914, 1910, "frus1910", marked: true) && wins(nil, nil, nil, marked: true)
                && wins(1896, 1869, "frus1872p2v1", marked: true),
                "the Office's mark alone suffices: frus1910 d91, four years out, and frus1872p2v1 d268")
        #expect(!wins(1919, 1949, nil) && !wins(nil, 1949, "frus1949v09") && !wins(1919, nil, "frus1949v09"),
                "with no volume, no printed year or no Office's date, only the mark tells")
    }

    /// The days the pre-1906 section looks the document's rolls up by, where its dateline misprints its date: the
    /// Office's (#2071). `frus1864p3` d186, Dayton's despatch from Paris, prints *August 9, 1846* under the Office's
    /// mark; `frus1865p4` d982 prints *May 3, 1866* under its mark too. The same datelines unmarked: eighteen years
    /// out is a misprint still, and a year out is the day it prints, a year being no evidence of one.
    @Test("A misprinted dateline's rolls are looked up by the Office's date, and say so")
    func aMisprintedDatelinesRollsAreTheOfficesDays() {
        func facts(_ day: String, marked: Bool) -> IndexingPipeline.SourceExplorerFacts {
            IndexingPipeline.SourceExplorerFacts(header: "Mr. Dayton to Mr. Seward", dateline: nil, despatchSerial: nil,
                                                 dateISO: day, dateISOMax: day, datelineApparentTypo: marked)
        }
        func reading(_ dateline: String, _ day: String, marked: Bool, in volumeId: String) -> CountrySeriesRollDates {
            CountrySeriesRollDates.reading(dateline: dateline, indexed: facts(day, marked: marked), volumeId: volumeId)
        }
        let d186 = reading("Paris, August 9, 1846.", "1864-08-09", marked: true, in: "frus1864p3")
        #expect(d186 == .corrected(from: "1864-08-09", through: "1864-08-09"), "\(d186)")
        #expect(d186.note == CountrySeriesRollDates.correctedNote)
        #expect(reading("Paris, August 9, 1846.", "1864-08-09", marked: false, in: "frus1864p3")
                == .corrected(from: "1864-08-09", through: "1864-08-09"), "eighteen years out, unmarked")
        let d982 = reading("Department of State, Washington, May 3, 1866.", "1865-05-03", marked: true, in: "frus1865p4")
        #expect(d982 == .corrected(from: "1865-05-03", through: "1865-05-03"), "\(d982)")
        let unmarked = reading("Department of State, Washington, May 3, 1866.", "1865-05-03", marked: false,
                               in: "frus1865p4")
        #expect(unmarked == .dateline("1866-05-03") && unmarked.note == nil, "a year out, unmarked: \(unmarked)")
        #expect(CountrySeriesRollDates.indexed(from: "1864-11-14", through: "1864-11-14").note
                == CountrySeriesRollDates.indexedNote)
        #expect(CountrySeriesRollDates.correctedNote != CountrySeriesRollDates.indexedNote)
    }

    /// A volume of papers older than itself, as the kit's recount over a full index at version 78 found them: the
    /// fifth of the Treaty of Washington's volumes of 1872, `frus1872p2v5`, prints a dateline of `[1862]` (d108),
    /// which the index stores from 31 December 1861, the corpus's instant at −04:56, Washington's mean time, read at
    /// −05:00; and Charles II's Carolina charter, *March 24, 1663* (d7), whose `<date>` the Office encodes as 1863.
    /// `frus1902app2` d25 prints a range, `[May 1832–April 3, 1845]`. Each dateline prints a year ten or more years
    /// outside its volume's, and so does the Office's date, so the ten years tell no misprint, and each is read as
    /// printed, its rolls by its own date (#2071). In `frus1872p2v1`, of the same papers, d268's mark still moves
    /// *April 3, 1896* to the Office's 1869; d420's *July 15, 1809*, unmarked beside the Office's 1869, is a misprint
    /// the rule leaves as printed, since nothing in the years tells it from d7's charter.
    @Test("An older paper whose year the Office's date also puts outside its volume's is read as printed (#2071)")
    func anOlderPaperIsReadAsPrinted() {
        func read(_ dateline: String, _ from: String, _ through: String, marked: Bool = false,
                  in volumeId: String) -> (year: Int?, rolls: CountrySeriesRollDates) {
            let facts = IndexingPipeline.SourceExplorerFacts(header: "", dateline: dateline, despatchSerial: nil,
                                                             dateISO: from, dateISOMax: through,
                                                             datelineApparentTypo: marked)
            return (SourceExplorerDocumentContext.year(dateline: dateline, indexDateISO: from, volumeId: volumeId,
                                                       datelineApparentTypo: marked),
                    CountrySeriesRollDates.reading(dateline: dateline, indexed: facts, volumeId: volumeId))
        }
        let d108 = read("[1862]", "1861-12-31", "1862-12-31", in: "frus1872p2v5")
        #expect(d108.year == 1862 && d108.rolls == .indexed(from: "1861-12-31", through: "1862-12-31"), "d108: \(d108)")
        let d7 = read("Extract from the charter granted by Charles II of England to the lords proprietors of Carolina, "
                      + "March 24, 1663.", "1863-03-24", "1863-03-24", in: "frus1872p2v5")
        #expect(d7.year == 1663 && d7.rolls == .dateline("1663-03-24"), "d7: \(d7)")
        let d25 = read("[May 1832–April 3, 1845]", "1832-05-01", "1845-04-03", in: "frus1902app2")
        #expect(d25.year == 1845 && d25.rolls == .dateline("1845-04-03"), "d25: \(d25)")
        let d268 = read("Legation of Spain at Washington, April 3, 1896.", "1869-04-03", "1869-04-03", marked: true,
                        in: "frus1872p2v1")
        #expect(d268.year == 1869 && d268.rolls == .corrected(from: "1869-04-03", through: "1869-04-03"),
                "d268, the mark alone: \(d268)")
        let d420 = read("New York, July 15, 1809.", "1869-07-15", "1869-07-15", in: "frus1872p2v1")
        #expect(d420.year == 1809 && d420.rolls == .dateline("1809-07-15"), "d420, a misprint left as printed: \(d420)")
    }

    /// A volume of 1910 whose datelines misprint their year each way the rule reads, as the corpus prints them: d91
    /// under the Office's mark, its `<date>` in a second opener (*February 5, 1914*, four years out); d28 thirty
    /// years out and unmarked (*May 19, 1880*); and d602 seven years out, which stays (*February 11, 1903*).
    static let misprintXML = """
        <?xml version="1.0"?>
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
        <div type="chapter" xml:id="ch1">
          <head>Roumania.</head>
          <div type="document" xml:id="d91" frus:doc-dateTime-min="1910-02-05T00:00:00-05:00"
               frus:doc-dateTime-max="1910-02-05T23:59:59-05:00">
            <note rend="inline" type="source">File No. 21614/4.</note>
            <head>Chargé Harvey to the Secretary of State.</head>
            <opener><seg rendition="#center">[Telegram—Paraphrase.]</seg></opener>
            <opener><dateline><placeName>American Legation, Bucharest</placeName>, <date
              ana="#date_apparent-typo-based-on-document-content" calendar="gregorian"
              when="1910-02-05"><hi rend="italic">February 5, 1914</hi></date>.</dateline></opener>
            <p>Mr. Harvey says that the prisoner will be surrendered.</p>
          </div>
          <div type="document" xml:id="d28" frus:doc-dateTime-min="1910-05-19T00:00:00-05:00"
               frus:doc-dateTime-max="1910-05-19T23:59:59-05:00">
            <head>The Minister in Portugal to the Secretary of State.</head>
            <opener><dateline>Lisbon, May 19, 1880.</dateline></opener>
            <p>In conversation with the Foreign Minister yesterday.</p>
          </div>
          <div type="document" xml:id="d602" frus:doc-dateTime-min="1910-02-11T00:00:00-05:00"
               frus:doc-dateTime-max="1910-02-11T23:59:59-05:00">
            <head>The Secretary of State to the Minister.</head>
            <opener><dateline>Washington, February 11, 1903.</dateline></opener>
            <p>A note confirmed by the document beside it.</p>
          </div>
        </div>
        </body></text></TEI>
        """

    /// The index stores the Office's mark (version 78), the views hydrate the year from it, a route the evaluation
    /// runs reads the same, and the parse the export and the reader read gives each document that year (#2071).
    @Test("Where a dateline misprints its year, the hydration, a route and the parse all read the Office's")
    func aMisprintedYearIsTheOfficesEverywhere() async throws {
        let fixture = try await ResolutionFixtures.index(Self.misprintXML, volumeId: "frus1910")
        defer { try? FileManager.default.removeItem(at: fixture.dir) }
        let parsed = try await FRUSDocumentParser().parseVolumeFull(volumeData: Data(Self.misprintXML.utf8),
                                                                    named: "frus1910.xml")
        var years: [String: Int?] = [:]
        for document in parsed.documents {
            let facts = try await fixture.pipeline.sourceExplorerFacts(volumeId: "frus1910", documentId: document.documentId)
            #expect(facts?.datelineApparentTypo == (document.documentId == "d91"), "\(document.documentId)")
            let hydrated = SourceExplorerDocumentContext.hydrate(
                routeHeader: document.documentId, routeDateline: nil, routeYear: nil, volumeId: "frus1910",
                documentId: document.documentId, indexed: facts).year
            #expect(SourceExplorerDocumentContext.year(of: document, volumeId: "frus1910") == hydrated,
                    "\(document.documentId)")
            years[document.documentId] = hydrated
        }
        #expect(years == ["d91": 1910, "d28": 1910, "d602": 1903], "\(years)")
        let index = try #require(CentralFilesIndexStore.shared)
        for documentId in ["d91", "d28"] {
            let evaluated = await CentralFilesClassifier.evaluate(
                route: CountrySeriesRoute(header: nil, dateline: nil, year: nil, volumeId: "frus1910",
                                          documentId: documentId),
                pipeline: fixture.pipeline, index: index, roster: AddresseeRuleTests.daytonRoster,
                astCache: DocumentASTCache(), volumeURL: fixture.volumeURL)
            #expect(evaluated.context.year == 1910, "\(documentId): \(evaluated.context)")
        }
    }

    // MARK: The serial label

    /// An undecided Department letter lists both reels at Possible and may be a note, so its serial must not be
    /// called an instruction's. frus1895p1/d458, "Mr. Olney to Baron Thielmann." (No. 42), went to the German
    /// ambassador, and is his note since row L214; d573 with no roster is the ordinary undecided pair, and the same letter decided is the
    /// control.
    @Test("An undecided Instructions / Notes-to pair reads plain No.; the rule's decision makes it Instruction No.")
    func serialLabelUndecidedPairIsNeutral() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        let thielmann = CentralFilesClassifier.documentHomes(
            header: "Mr. Olney to Baron Thielmann.", dateline: "Department of State, Washington, September 26, 1895.",
            sectionPath: ["Germany"], index: index, roster: .bundled)
        #expect(thielmann.map(\.classification.category) == [.notesTo], "fixture guard: \(thielmann.map(\.classification.category))")
        #expect(CentralFilesSerialLabel(homes: thielmann) == .neutral)
        let undecided = CentralFilesClassifier.documentHomes(
            header: AddresseeRuleTests.d573Header, dateline: AddresseeRuleTests.d573Dateline,
            sectionPath: AddresseeRuleTests.d573Path, index: index, roster: .empty)
        #expect(undecided.map(\.classification.category) == [.instructions, .notesTo], "fixture guard")
        #expect(CentralFilesSerialLabel(homes: undecided) == .neutral)
        let decided = CentralFilesClassifier.documentHomes(
            header: AddresseeRuleTests.d573Header, dateline: AddresseeRuleTests.d573Dateline,
            sectionPath: AddresseeRuleTests.d573Path, index: index, roster: AddresseeRuleTests.daytonRoster)
        #expect(CentralFilesSerialLabel(homes: decided) == .instruction, "control: the same letter, decided")
    }

    /// The label reads the FIRST document home. A decided letter routed through a consul keeps its consular note
    /// run after the promoted Instructions reel, so reading the last home would call the serial a note's.
    @Test("The label follows the first document home, not the last")
    func serialLabelFollowsTheLeadHome() throws {
        let index = try #require(CentralFilesIndexStore.shared)
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Seward to Mr. Dayton, through the consul at Havre.", dateline: AddresseeRuleTests.d573Dateline,
            sectionPath: ["France."], index: index, roster: AddresseeRuleTests.daytonRoster)
        #expect(homes.map(\.classification.category) == [.instructions, .notesToForeignConsuls],
                "fixture guard: \(homes.map(\.classification.category))")
        #expect(CentralFilesSerialLabel(homes: homes) == .instruction)
    }

    @Test("Each instruction series reads plain No. beside its own notes twin, and only its own")
    func serialLabelTwinTable() {
        func homes(_ categories: [CentralFilesSeriesCategory]) -> [CentralFilesResolution] {
            categories.map {
                CentralFilesResolution(classification: CentralFilesClassification(
                    category: $0, geoKeys: [], confidence: .medium, rationale: ""), rolls: [])
            }
        }
        let rows: [([CentralFilesSeriesCategory], CentralFilesSerialLabel)] = [
            ([.instructions], .instruction),
            ([.instructions, .notesTo], .neutral),
            ([.instructions, .notesToForeignConsuls], .instruction),
            ([.consularInstructions], .instruction),
            ([.consularInstructions, .notesToForeignConsuls], .neutral),
            ([.consularInstructions, .notesTo], .instruction),
            ([.specialAgentsInstructions, .notesTo], .instruction),
        ]
        var checked = 0
        for (categories, expected) in rows {
            #expect(CentralFilesSerialLabel(homes: homes(categories)) == expected, "\(categories)")
            checked += 1
        }
        #expect(checked == 7)
    }

    @Test("d573's serial is an instruction's, not the post's")
    func serialLabelD573IsInstruction() throws {
        let homes = CentralFilesClassifier.documentHomes(
            header: AddresseeRuleTests.d573Header, dateline: AddresseeRuleTests.d573Dateline,
            sectionPath: AddresseeRuleTests.d573Path, index: try #require(CentralFilesIndexStore.shared),
            roster: AddresseeRuleTests.daytonRoster)
        let label = CentralFilesSerialLabel(homes: homes)
        #expect(label == .instruction)
        #expect(label.title(serial: "428") == "Instruction No. 428")
        #expect(!label.caption.contains("post’s own"))
        #expect(label.title(serial: "4 (Greek Series)") == "Instruction No. 4 (Greek Series)")
    }

    @Test("A despatch from the legation keeps Despatch No.")
    func serialLabelDespatch() throws {
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Dayton to Mr. Seward.", dateline: "Paris, December 11, 1863.", sectionPath: ["France."],
            index: try #require(CentralFilesIndexStore.shared), roster: .empty)
        #expect(homes.map(\.classification.category) == [.despatches], "fixture guard")
        let label = CentralFilesSerialLabel(homes: homes)
        #expect(label == .despatch)
        #expect(label.title(serial: "74") == "Despatch No. 74")
        #expect(label.caption.contains("post’s own number"))
    }

    @Test("A note leads to a neutral No.")
    func serialLabelNotesNeutral() throws {
        let homes = CentralFilesClassifier.documentHomes(
            header: "Mr. Seward to Lord Lyons .", dateline: "Department of State, Washington, June 18, 1863.",
            sectionPath: ["Correspondence.", "British legation."],
            index: try #require(CentralFilesIndexStore.shared), roster: .empty)
        #expect(homes.map(\.classification.category) == [.notesTo], "fixture guard")
        let label = CentralFilesSerialLabel(homes: homes)
        #expect(label == .neutral)
        #expect(label.title(serial: "12") == "No. 12")
        #expect(Set([label.caption, CentralFilesSerialLabel.instruction.caption, CentralFilesSerialLabel.despatch.caption]).count == 3)
    }

    /// An enclosure's series can run the other way from the document's — a consul's despatch enclosed in
    /// an instruction — so enclosure homes alone name no direction for the document's own serial.
    @Test("Only enclosure homes → neutral")
    func serialLabelEnclosureOnlyNeutral() {
        let enclosure = CentralFilesResolution(
            classification: CentralFilesClassification(category: .consularDespatches, geoKeys: ["havana"],
                                                       confidence: .high, rationale: "test"),
            rolls: [], part: .enclosure(label: "1"))
        #expect(CentralFilesSerialLabel(homes: [enclosure]) == .neutral)
        #expect(CentralFilesSerialLabel(homes: []) == .neutral)
    }

    @Test("The document's home decides even when an enclosure's comes first")
    func serialLabelIgnoresEnclosures() throws {
        let enclosure = CentralFilesResolution(
            classification: CentralFilesClassification(category: .consularDespatches, geoKeys: ["havana"],
                                                       confidence: .high, rationale: "test"),
            rolls: [], part: .enclosure(label: "1"))
        let document = CentralFilesClassifier.documentHomes(
            header: AddresseeRuleTests.d573Header, dateline: AddresseeRuleTests.d573Dateline,
            sectionPath: AddresseeRuleTests.d573Path, index: try #require(CentralFilesIndexStore.shared),
            roster: AddresseeRuleTests.daytonRoster)
        #expect(!document.isEmpty, "fixture guard")
        #expect(CentralFilesSerialLabel(homes: [enclosure] + document) == .instruction)
    }
}
