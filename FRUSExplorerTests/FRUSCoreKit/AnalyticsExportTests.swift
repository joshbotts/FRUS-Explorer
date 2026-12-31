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
// The package builds WordCloudKit as a module of its own (the tuning line's `WordCloudTuning`, and a ranking's scores,
// whose initialiser it keeps to itself); Xcode compiles it into the app.
#if canImport(WordCloudKit)
@testable import WordCloudKit
#endif
#if !SWIFT_PACKAGE // what the app-only suites draw and read a figure with
import PDFKit
import SwiftUI
import UniformTypeIdentifiers
#endif

// MARK: - AnalyticsProvenanceTests

/// Tests the methods statement stamped onto exported analytics (D3): an exported figure or table is
/// a citable artifact, so what it claims about its own method has to be right — and the caveats the
/// app shows only conditionally on screen must appear unconditionally here.
struct AnalyticsProvenanceTests {

    private func sample(yearRange: ClosedRange<Int>? = 1861...1992,
                        valueMode: String? = "Raw count",
                        scope: String? = nil) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: "\"sovereignty\" — By Year",
            terms: ["sovereignty"],
            axisLabel: "By Year",
            scopeLabel: scope,
            indexedVolumeCount: 552,
            yearRange: yearRange,
            valueMode: valueMode,
            exportDate: Date(timeIntervalSince1970: 0)
        )
    }

    /// The dating caveat states the rule the service actually implements — including where a page with no
    /// date goes, which the pre-D3 on-screen copy omitted.
    ///
    /// The marker moved at #1306. It used to be `"TEI <date>"`, a phrase this caveat had kept for a
    /// release after #1299 removed it from the in-app row — so the marker for "the default dating
    /// rule is present" was itself the drift. It moved again on 2026-09-30, from `"as the editors date
    /// it"` to `"editor-annotated date"`, when the owner reworded both surfaces' opening clause. With row L176 the
    /// fallback is the first year the volume covers, where it was the first year in its file's name (answer 836).
    @Test("Dating caveat says where a page with no date counts")
    func datingCaveatDisclosesFallback() {
        let text = sample().datingCaveat
        #expect(text.contains("editor-annotated date"))
        #expect(text.contains("counts in the first year its volume covers"))
        #expect(text.lowercased().contains("denominator"))
    }

    /// #1306: the caveat travels — into every CSV preamble and every figure caption — so it must not
    /// carry the month/day exclusion the measurement refuted, nor the `TEI <date>` the in-app row
    /// dropped a release earlier.
    @Test("Dating caveat claims no month/day exclusion and names no TEI attribute")
    func datingCaveatDropsTheRetiredClaims() {
        let text = sample().datingCaveat
        for retired in ["TEI <date>", "no month is left out", "no day is left out"] {
            #expect(!text.contains(retired), """
                The exported methods statement carries a claim #1306 retired: \(retired)
                \(text)
                """)
        }
    }

    #if !SWIFT_PACKAGE // the on-screen row is the app's `FeatureInfoButton`
    /// The test that would have caught the #1299 drift. The exported caveat and the on-screen row
    /// describe one rule, and for a release they did not: the row dropped `TEI <date>` and the
    /// caveat kept it. Pin the CLAIMS rather than the wording — the two are deliberately phrased
    /// differently, one as a sentence in a popover and one as a methods line.
    ///
    /// "denominator" is no longer a shared claim. The owner's 2026-09-30 popover says where volume
    /// content with no stored date sits and which charts leave it out, but not that it also enters
    /// the % denominator; the exported caveat still says so, and `datingCaveatDisclosesFallback`
    /// pins it there. The popover's omission states nothing false: the % share exists only on By
    /// Year and By Decade, the two charts the row says keep that content.
    @Test("The exported caveat and the on-screen row state the same rule")
    @MainActor
    func exportCaveatAgreesWithTheOnScreenRow() throws {
        let caveat = sample().datingCaveat
        let row = try #require(FeatureInfoButton.corpusAnalytics.items
            .first { $0.title == "How dates are determined" }?.detail)
        for claim in ["editor-annotated date", "first day", "about 5% of the series’ documents and pages",
                      "most often a chapter’s opening page or front matter", "the first year its volume covers"] {
            #expect(caveat.contains(claim) && row.contains(claim), """
                Only one of the two dating surfaces states: \(claim)
                export: \(caveat)
                screen: \(row)
                """)
        }
    }
    #endif

    /// The selective-corpus caveat names the actual indexed count and is emitted in raw mode too —
    /// on screen it only appears with the `%` caption.
    @Test("Corpus caveat names the indexed volume count in every mode")
    func corpusCaveatAlwaysPresent() {
        let raw = sample(valueMode: "Raw count")
        #expect(raw.corpusCaveat.contains("552"))
        #expect(raw.csvPreambleLines.contains { $0.contains("552") })
    }

    /// A categorical axis ignores the year range; the block says so explicitly rather than omitting
    /// the line (an absent line reads as "not applicable" when the fact still matters).
    @Test("Categorical axes state that the year range was not applied")
    func categoricalRangeIsExplicit() {
        let p = sample(yearRange: nil)
        #expect(p.yearRangeDescription.lowercased().contains("not applied"))
        #expect(p.csvPreambleLines.contains { $0.contains("Year range") && $0.lowercased().contains("not applied") })
        // …and the figure caption omits the range rather than printing a misleading one.
        #expect(!p.captionLines[1].contains("1861"))
    }

    /// The figure caption is two lines: the title, then the identifying facts including the credit.
    @Test("Caption is two lines and self-identifying")
    func captionShape() {
        let lines = sample(scope: "1969-76").captionLines
        #expect(lines.count == 2)
        #expect(lines[0] == "\"sovereignty\" — By Year")
        #expect(lines[1].contains("1969-76"))
        #expect(lines[1].contains("1861–1992"))
        #expect(lines[1].contains("Raw count"))
        #expect(lines[1].contains("FRUS Explorer"))
    }

    /// Every preamble line is a `#` comment so a parser told `comment='#'` sees only the table; and since L126 (#2216)
    /// the line after its mark is one quoted cell, for a spreadsheet, which knows no comments.
    @Test("Preamble lines are all CSV comments, each in one cell after its mark")
    func preambleIsComments() throws {
        let lines = sample().csvPreambleLines
        #expect(lines.allSatisfy { $0 == "#" || ($0.hasPrefix("#,\"") && $0.hasSuffix("\"")) })
        #expect(try StrictCSV.records(lines.joined(separator: "\n")).allSatisfy { $0 == ["#"] || $0.count == 2 })
    }

    // MARK: - The published plate (visual-marketing GATE C)

    /// **The publication blocker.** Every exported figure printed `FRUS Explorer <version>` and
    /// nothing else, so a plate published in an article credited a reading application for the
    /// U.S. government's documentary edition.
    @Test("An exported plate credits the Office of the Historian, not the app")
    func plateCreditsThePublisher() {
        let lines = sample().plateLines
        let attribution = lines.filter { $0.role == .attribution }
        #expect(attribution.count == 1)
        // `first`, not `[0]`: `#expect` does not stop the test, so a subscript here traps the whole
        // process when the line is missing — which is precisely the failure this test exists for.
        #expect(attribution.first?.text.contains("Office of the Historian") == true)
        #expect(attribution.first?.text.contains("Department of State") == true)
        // The app credit is still there — as a fact, not as the publisher.
        #expect(lines.contains { $0.role == .facts && $0.text.contains("FRUS Explorer") })
    }

    /// A plate published alone carries its caveats, because nothing else will carry them for it.
    @Test("An exported plate prints every caveat its CSV prints")
    func platePrintsItsCaveats() throws {
        let p = sample(valueMode: "Raw count")
        let onPlate = p.plateLines.filter { $0.role == .caveat }.map(\.text)
        #expect(!onPlate.isEmpty)
        #expect(onPlate == p.allCaveats)
        // And the CSV says exactly the same things, so the two cannot drift.
        let method = try StrictCSV.records(p.csvPreambleLines.joined(separator: "\n"))
        for caveat in onPlate {
            #expect(method.contains(["#", caveat]), "CSV is missing: \(caveat)")
        }
    }

    /// The sentence the plate used to print unconditionally asserted its caveats had travelled
    /// with it. Publish the PNG alone and that was simply false.
    @Test("The plate never claims its CSV travelled with it")
    func plateDoesNotClaimTheCSVIsAttached() {
        let text = sample().plateLines.map(\.text).joined(separator: "\n").lowercased()
        #expect(!text.contains("accompany this figure"))
        #expect(!text.contains("accompanies this figure"))
        // It still says where the numbers are.
        #expect(text.contains("csv export"))
    }

    /// A trim SELECTS from the method block; it cannot introduce a line the CSV does not carry.
    @Test("A designated plate caveat set can only select from what the CSV states")
    func plateCaveatsCannotInventAQualification() {
        var p = sample(valueMode: "Raw count")
        let real = p.allCaveats
        #expect(real.count >= 2, "fixture must have something to trim")
        p.plateCaveats = [real[0], "Invented: this figure has been independently verified."]
        let kept = p.plateCaveatLines
        #expect(!kept.contains { $0.contains("Invented") })
        #expect(kept.allSatisfy { real.contains($0) })
    }

    /// The one caveat no figure may drop: which volumes the counts cover. Without it the plate's
    /// denominator is unstated.
    @Test("A trim cannot drop the corpus caveat")
    func plateAlwaysKeepsTheCorpusCaveat() {
        var p = sample(valueMode: "Raw count")
        let others = p.allCaveats.filter { $0 != p.corpusCaveat }
        #expect(!others.isEmpty)
        p.plateCaveats = others                       // deliberately omits it
        #expect(p.plateCaveatLines.first == p.corpusCaveat)
        #expect(p.plateCaveatLines.contains(p.corpusCaveat))
    }

    /// Trimming reorders nothing: two figures trimmed differently still read in one sequence.
    @Test("A trim follows the method block's order, not the designation's")
    func plateCaveatOrderFollowsTheMethodBlock() {
        var p = sample(valueMode: "Raw count")
        let real = p.allCaveats
        #expect(real.count >= 3, "fixture must have enough caveats to reorder")
        p.plateCaveats = Array(real.reversed())
        #expect(p.plateCaveatLines == real)
    }

    /// The band's order is fixed: title, facts, caveats, publisher, then where the data is.
    @Test("Plate lines come in a fixed order")
    func plateLineOrder() {
        let roles = sample().plateLines.map(\.role)
        #expect(roles.first == .title)
        #expect(roles.dropFirst().first == .facts)
        #expect(roles.last == .dataPointer)
        #expect(roles.dropLast().last == .attribution)
        #expect(roles.filter { $0 == .caveat }.count == sample().allCaveats.count)
    }

    /// With no scope chosen, the scope line names what the counts cover as the screen's scope bar does (row Copy-5,
    /// Copy-2a's finding): the device's index for a surface that states no corpus of its own, which said "Whole
    /// corpus" until then, and the whole corpus for one that states the series'.
    @Test("Absent scope reads as the screen's bar names it: the indexed volumes, or the whole corpus")
    func scopeDefault() {
        #expect(sample(scope: nil).scopeDescription == "All indexed volumes")
        var series = sample(scope: nil)
        series.corpusStatement = "Corpus: the whole series."
        #expect(series.scopeDescription == "Whole corpus")
        #expect(sample(scope: "Berlin Crisis").scopeDescription == "Berlin Crisis")
    }

    /// Corpus Analytics' figure printed its whole method block until row Copy-5, about twice the plate's budget of 100
    /// words. A date axis now prints a short plate that names the volumes as the corpus line does (decision 566), and a
    /// categorical axis, which draws no figure, has none.
    @Test("Corpus Analytics' figure prints a short plate on a date axis, naming the volumes as the corpus line does")
    func corpusFigurePrintsTheShortPlate() throws {
        func statement(_ axis: AnalyticsChartAxis, _ volumes: AnalyticsProvenance.IndexedVolumes,
                       terms: [String] = ["Berlin"]) -> AnalyticsProvenance {
            CorpusAnalyticsExport.provenance(terms: terms, axis: axis, scopeLabel: nil, indexedVolumes: volumes,
                                             yearRange: 1861...1992, isNormalized: false, normalizationMode: .raw,
                                             unit: .documents, locale: Locale(identifier: "en_US"), timeZone: .gmt)
        }
        let device = try #require(statement(.byYear, .device(indexed: 3, of: 553)).plate)
        let opening = try #require(device.paragraphs.first)
        #expect(opening.hasPrefix("The figure counts the documents that contain “Berlin” in the 3 volumes this device has indexed. "))
        #expect(opening.contains("Each bar’s height is the number of those documents dated in its year."))
        #expect(device.coloring == "Colored by volume")
        #expect(device.paragraphs.count == 2)
        #expect(statement(.byVolume, .device(indexed: 3, of: 553)).plate == nil)
        #expect(statement(.bySubseries, .device(indexed: 3, of: 553)).plate == nil)

        let compared = try #require(statement(.byMonth, .device(indexed: 3, of: 553), terms: ["Berlin", "Cuba"]).plate)
        #expect(compared.paragraphs.first?.hasPrefix("For each of “Berlin” and “Cuba,” the figure counts the documents that contain it in the 3 volumes this device has indexed. ") == true)
        #expect(compared.paragraphs.last?.hasSuffix("A document with no date is left out.") == true)

        let noon = try #require(ISO8601DateFormatter().date(from: "2026-12-06T12:00:00Z"))
        let series = try #require(statement(.byDecade, .device(indexed: 553, of: 553, checkedAt: noon)).plate)
        #expect(series.paragraphs.first?.contains("in the whole series, all 553 volumes published when FRUS Explorer checked online on December 6, 2026.") == true)
        let offered = try #require(statement(.byDecade, .device(indexed: 553, of: 553)).plate)
        #expect(offered.paragraphs.first?.contains("in all 553 volumes this version of FRUS Explorer offers.") == true)
    }

    /// Row L176 (the owner's answers 836 and 838). *Berlin* by decade with the years set to 1953–1961 counts 5,042 documents
    /// from 1950 to 1969, and both files gave the years as "1953–1961" and no more.
    @Test("A chart by decade whose years cut one says that it counts whole decades, in the figure and in the table")
    func wholeDecadesAreSaid() throws {
        let volumes = AnalyticsProvenance.IndexedVolumes.device(indexed: 3, of: 553)
        let english = Locale(identifier: "en_US")
        let host = AnalyticsProvenance.Host(appVersion: "1.1", locale: english, timeZone: .gmt)
        let sentence = "The figure counts whole decades, so it includes years outside 1953–1961."
        func corpus(_ axis: AnalyticsChartAxis, terms: [String] = ["Berlin"], cut: Bool = true) -> AnalyticsProvenance {
            CorpusAnalyticsExport.provenance(terms: terms, axis: axis, scopeLabel: nil, indexedVolumes: volumes,
                                             yearRange: 1953...1961, isNormalized: false, normalizationMode: .raw,
                                             unit: .documents, decadesAreCut: cut, locale: english, timeZone: .gmt)
        }
        func csv(_ statement: AnalyticsProvenance) -> String { statement.csvPreambleLines(for: host).joined(separator: "\n") }
        for terms in [["Berlin"], ["Berlin", "Moscow"]] {
            let decade = corpus(.byDecade, terms: terms)
            #expect(csv(decade).contains("Year range: 1953–1961, counted in whole decades (1950–1969)"))
            // The figure's facts keep the years chosen, and its text says the rest once.
            #expect(decade.captionLines(for: host)[1].contains("1953–1961 ·"))
            #expect(!decade.captionLines(for: host)[1].contains("whole decades"))
            let plate = try #require(decade.plate)
            #expect(plate.paragraphs.joined(separator: " ").components(separatedBy: sentence).count - 1 == 1)
        }
        // By year, and where the years chosen are whole decades, nothing is outside them.
        for statement in [corpus(.byYear), corpus(.byDecade, cut: false)] {
            #expect(csv(statement).contains("Year range: 1953–1961\"\n"))
            #expect(statement.plate?.paragraphs.joined().contains("whole decades") == false)
        }

        func people(cut: Bool) -> AnalyticsProvenance {
            PersonAnalyticsExport.provenance(figureTitle: "Mention Trajectories", periodGrain: "Decade", valueMode: "Raw count",
                                             scopeLabel: nil, indexedVolumes: volumes, yearRange: 1953...1961, decadesAreCut: cut,
                                             figure: .trajectories(byDecade: true, isNormalized: false), locale: english,
                                             timeZone: .gmt)
        }
        #expect(csv(people(cut: true)).contains("Year range: 1953–1961, counted in whole decades (1950–1969)"))
        #expect(people(cut: true).plate?.paragraphs.first?.hasSuffix(sentence) == true)
        #expect(csv(people(cut: false)).contains("Year range: 1953–1961\"\n"))
        #expect(people(cut: false).plate?.paragraphs.joined().contains("whole decades") == false)
    }

    /// Row L169 (the owner's answer 738): a list of terms sets each comma inside its closing quotation mark, and so does
    /// the comma that ends the clause, except after a term that asks a question.
    @Test("Corpus Analytics' figure lists its terms with each comma inside its closing quotation mark, in either unit")
    func corpusFigureListsItsTerms() throws {
        func opening(_ terms: [String], _ unit: AnalyticsValueUnit) throws -> String {
            let plate = try #require(CorpusAnalyticsExport.provenance(
                terms: terms, axis: .byYear, scopeLabel: "U.S.S.R.", indexedVolumes: .device(indexed: 3, of: 553),
                yearRange: 1861...1992, isNormalized: false, normalizationMode: .raw, unit: unit,
                locale: Locale(identifier: "en_US"), timeZone: .gmt).plate)
            return try #require(plate.paragraphs.first)
        }
        #expect(try opening(["Berlin", "Cuba", "Laos"], .documents)
            .hasPrefix("For each of “Berlin,” “Cuba,” and “Laos,” the figure counts the documents that contain it in the 3 volumes"))
        #expect(try opening(["Berlin", "Cuba", "Laos"], .occurrences)
            .hasPrefix("For each of “Berlin,” “Cuba,” and “Laos,” the figure counts each time it occurs in the 3 volumes"))
        #expect(try opening(["Cuba", "who lost China?"], .documents)
            .hasPrefix("For each of “Cuba” and “who lost China?” the figure counts the documents that contain it in"))
        #expect(try opening(["Berlin"], .occurrences).hasPrefix("The figure counts each time “Berlin” occurs in the 3 volumes"))
    }

    /// Row L169 (the owner's answer 738): a scope's name may end in a mark of its own. Each plate wrote its period inside
    /// the quotation marks whatever the name ended in, so “Relations with the U.S.S.R.” read with two.
    @Test("A plate's sentence on its scope takes no second period, and none after a question")
    func scopeSentenceTakesOneMark() throws {
        let english = Locale(identifier: "en_US")
        let device = AnalyticsProvenance.IndexedVolumes.device(indexed: 3, of: 553)
        let years = 1861...1992
        func scopes(_ name: String) throws -> [String] {
            let plates: [AnalyticsProvenance.Plate?] = [
                CorpusAnalyticsExport.provenance(terms: ["Berlin"], axis: .byYear, scopeLabel: name, indexedVolumes: device,
                                                 yearRange: years, isNormalized: false, normalizationMode: .raw,
                                                 unit: .documents, locale: english, timeZone: .gmt).plate,
                PersonAnalyticsExport.provenance(figureTitle: "F", periodGrain: nil, valueMode: nil, scopeLabel: name,
                                                 indexedVolumes: device, yearRange: years, figure: .ranking,
                                                 locale: english, timeZone: .gmt).plate,
                CrossReferenceAnalyticsExport.provenance(figureTitle: "F", axisLabel: "A", counting: .documents(unmatched: 0),
                                                         excludedCount: 0, scopeLabel: name,
                                                         indexedVolumes: device, yearRange: years, locale: english,
                                                         figure: .ranking, timeZone: .gmt).plate,
                ArchivalAnalyticsExport.ranking(band: ArchivalEraBand.all[2], lens: .namedCollections, weight: .volumes,
                                                hiddenUmbrella: nil, unitsReached: 40, bandVolumeCount: 120, scopeLabel: name,
                                                locale: english).plate,
                SeriesAnalyticsExport.provenance(figureTitle: "F", axisLabel: "A", scopeLabel: name, yearRange: nil,
                                                 counted: nil, noteCount: 9, hiddenCategories: [], figure: .density,
                                                 locale: english).plate,
            ]
            return try plates.map { try #require($0?.scope.first) }
        }
        let nouns = ["documents", "documents", "references", "volumes", "volumes"]
        #expect(try scopes("Relations with the U.S.S.R.")
                == nouns.map { "This figure only counts the \($0) in “Relations with the U.S.S.R.”" })
        #expect(try scopes("Who lost China?") == nouns.map { "This figure only counts the \($0) in “Who lost China?”" })
        #expect(try scopes("Berlin") == nouns.map { "This figure only counts the \($0) in “Berlin.”" })
    }

    /// Person Analytics' two figures printed the whole method block until row Copy-5, 158 and 188 words with their
    /// sources' sentences. Each now prints a short plate, and the relationship's CSV, which draws no figure, has none.
    @Test("Person Analytics' ranking and trajectories print a short plate, and the relationship's CSV none")
    func personFiguresPrintTheShortPlate() throws {
        func statement(_ figure: PersonAnalyticsExport.Figure?) -> AnalyticsProvenance {
            PersonAnalyticsExport.provenance(figureTitle: "F", periodGrain: figure == .ranking ? nil : "Year",
                                             valueMode: nil, scopeLabel: nil,
                                             indexedVolumes: .device(indexed: 3, of: 553), yearRange: 1861...1992,
                                             figure: figure, locale: Locale(identifier: "en_US"), timeZone: .gmt)
        }
        let ranking = try #require(statement(.ranking).plate)
        #expect(ranking.paragraphs.first?.hasPrefix("The figure ranks the people named most often in the dated documents in the 3 volumes this device has indexed. ") == true)
        #expect(ranking.paragraphs.count == 2)
        let share = try #require(statement(.trajectories(byDecade: true, isNormalized: true)).plate)
        #expect(share.paragraphs.first?.hasSuffix("A line’s height at each decade is the share of that decade’s dated documents that name the person, counting only the volumes whose editors tagged people.") == true)
        let year = try #require(statement(.trajectories(byDecade: false, isNormalized: true)).plate)
        #expect(year.paragraphs.first?.hasSuffix("A line’s height at each year is the share of that year’s dated documents that name the person, counting only the volumes whose editors tagged people.") == true)
        #expect(statement(nil).plate == nil)
        #expect(statement(.ranking).plateLines(for: AnalyticsProvenance.Host(appVersion: "1.1"))
            .contains { $0.role == .attribution && $0.text.hasPrefix("Sources: ") })
    }

    /// Cross-Reference Analytics' three figures printed the whole method block until row Copy-5. Each now prints a
    /// short plate, which gives each count left out only when there is one, and names the years, which are the citing
    /// document's, only once they are narrowed (row L176).
    @Test("Cross-Reference Analytics' figures print a short plate, with each count left out only when there is one")
    func crossReferenceFiguresPrintTheShortPlate() throws {
        func plate(_ figure: CrossReferenceAnalyticsExport.Figure, excluded: Int, unmatched: Int?,
                   years: ClosedRange<Int>?) throws -> [String] {
            try #require(CrossReferenceAnalyticsExport.provenance(
                figureTitle: "F", axisLabel: "A", counting: unmatched.map { .documents(unmatched: $0) } ?? .volumes,
                excludedCount: excluded, scopeLabel: nil, indexedVolumes: .device(indexed: 3, of: 553), yearRange: years,
                locale: Locale(identifier: "en_US"), figure: figure, timeZone: .gmt).plate).paragraphs
        }
        let dated = "A reference counts when the document that makes it is dated within the years shown."
        let ranking = try plate(.ranking, excluded: 1_214, unmatched: 27_053, years: 1961...1963)
        #expect(ranking.first?.hasSuffix("counting the references in the 3 volumes this device has indexed. Each bar’s length is the number of those references that point to the document.") == true)
        #expect(ranking.last == dated + " The figure leaves out 1,214 references that point to a document, page, or volume these volumes do not hold. It also leaves out 27,053 that point to a page, a chapter, or a whole volume, not to one document.")
        #expect(try plate(.ranking, excluded: 1, unmatched: 1, years: nil).last
                == "The figure leaves out 1 reference that points to a document, page, or volume these volumes do not hold. It also leaves out 1 that points to a page, a chapter, or a whole volume, not to one document.")
        // "It also" needs a sentence before it.
        #expect(try plate(.distribution(showsOutbound: false), excluded: 0, unmatched: 27_053, years: nil).last
                == "The figure leaves out 27,053 references that point to a page, a chapter, or a whole volume, not to one document.")
        // The matrix counts a reference to a page or a whole volume, and says so of none.
        let matrix = try plate(.matrix(volumes: 15), excluded: 0, unmatched: nil, years: 1861...1992)
        #expect(matrix.last == dated)
        #expect(matrix.first?.contains("for the 15 volumes with the most references in and out") == true)
        #expect(try plate(.matrix(volumes: 15), excluded: 0, unmatched: nil, years: nil).count == 1,
                "with nothing to say of what it leaves out, a figure prints no empty paragraph")
    }

    /// Until the years are narrowed, Cross-Reference Analytics reads no date, so a reference from a document with no date
    /// counts: 3,249 of the series' 166,075. A figure and a table saved as the page opens said "1861–1992" all the same
    /// (row L176, the owner's answer 838).
    @Test("A cross-reference export names the years only once they are narrowed, and says what its own chart counts")
    func crossReferenceYearsAndPopulation() {
        func statement(_ population: CrossReferenceAnalyticsExport.Population,
                       years: ClosedRange<Int>?) -> AnalyticsProvenance {
            CrossReferenceAnalyticsExport.provenance(
                figureTitle: "F", axisLabel: "A", counting: population, excludedCount: 0, scopeLabel: nil,
                indexedVolumes: .device(indexed: 3, of: 553), yearRange: years, locale: Locale(identifier: "en_US"),
                figure: .ranking, timeZone: .gmt)
        }
        let host = AnalyticsProvenance.Host(appVersion: "1.1", locale: Locale(identifier: "en_US"), timeZone: .gmt)
        let open = statement(.documents(unmatched: 27_053), years: nil)
        #expect(open.csvPreambleLines(for: host).joined(separator: "\n")
            .contains("Year range: every year, and documents with no date"))
        #expect(!open.captionLines(for: host).joined().contains("every year"))
        let narrowed = statement(.documents(unmatched: 27_053), years: 1961...1963)
        #expect(narrowed.csvPreambleLines(for: host).joined(separator: "\n").contains("Year range: 1961–1963"))
        #expect(narrowed.captionLines(for: host).joined().contains("1961–1963"))

        let documents = "Population: this table counts references from one document to another, in the same volume or a "
            + "different one."
        #expect(open.extraCaveats.contains(documents + " It leaves out 27,053 that point to a page, a chapter, or a whole "
                                           + "volume, which FRUS Explorer could not match to one document."))
        #expect(statement(.documents(unmatched: 0), years: nil).extraCaveats.contains(documents))
        #expect(statement(.volumes, years: nil).extraCaveats.contains(
            "Population: this table counts every reference from one volume to another, and leaves out references within a volume."))
        // A chart with no years to choose keeps its own line.
        #expect(AnalyticsProvenance(figureTitle: "F", axisLabel: "A", indexedVolumeCount: 1).yearRangeDescription
                == "not applied, since this breakdown covers every year")
    }

    /// Archival Analytics' ranking prints a short plate (row Copy-5; D1): the open first era said "or earlier", the
    /// withheld Central Files counted in the weight's own noun, a class's bars with no color sentence, the scope's
    /// sentence in a paragraph of its own, and the era named once in the facts line.
    @Test("The archival ranking's figure prints the short plate")
    func archivalRankingFigurePrintsTheShortPlate() throws {
        let counted = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 553))
        let english = Locale(identifier: "en_US")
        let first = try #require(ArchivalEraBand.all.first)
        let pointers = ArchivalAnalyticsExport.ranking(
            band: first, lens: .namedCollections, weight: .unprintedPointers, hiddenUmbrella: nil, unitsReached: 300,
            bandVolumeCount: 1, scopeLabel: "Berlin", counted: counted, locale: english)
        let plate = try #require(pointers.plate)
        #expect(plate.paragraphs == [
            "The figure covers the 1 volume whose middle year falls in 1947 or earlier, of the 553 volumes FRUS Explorer counted in the series on October 20, 2026. A bar’s length is the number of times these volumes’ footnotes cite material in its collection that the volumes do not print. A bar’s color marks its collection’s custodian, as the legend shows.",
            "These counts show how the editors annotated the volumes, not what an archive holds. FRUS Explorer matches collections by name, so two spellings can make two bars.",
        ])
        #expect(plate.scope == ["This figure only counts the volumes in “Berlin.”"])
        let facts = pointers.plateLines(for: AnalyticsProvenance.Host(appVersion: "1.1", locale: english))
            .first { $0.role == .facts }?.text
        #expect(facts?.hasPrefix("Berlin — Through 1947 · Colored by custodian · FRUS Explorer 1.1 · ") == true)

        // The withheld Central Files, and the reason only where their bar would flatten the others (row L176).
        func withheld(_ hidden: Int, _ weight: ArchivalWeight, flattens: Bool) throws -> String {
            let plate = try #require(ArchivalAnalyticsExport.ranking(
                band: ArchivalEraBand.all[1], lens: .namedCollections, weight: weight, hiddenUmbrella: hidden,
                unitsReached: 698, bandVolumeCount: 122, umbrellaFlattensScale: flattens, locale: english).plate)
            let paragraph = try #require(plate.paragraphs.first)
            return String(paragraph[try #require(paragraph.range(of: "The ranking leaves out")).lowerBound...])
        }
        #expect(try withheld(12_017, .documents, flattens: true)
                == "The ranking leaves out the Central Files cited without years, since a bar of 12,017 documents would flatten the scale.")
        #expect(try withheld(43, .documents, flattens: false)
                == "The ranking leaves out the Central Files cited without years, which 43 documents name.")
        #expect(try withheld(1, .volumes, flattens: false)
                == "The ranking leaves out the Central Files cited without years, which 1 of these volumes names.")

        let band = ArchivalEraBand.all[2]
        let classes = try #require(ArchivalAnalyticsExport.ranking(
            band: band, lens: .centralFileClasses, weight: .volumes, hiddenUmbrella: nil, unitsReached: 40,
            bandVolumeCount: 120, locale: english).plate)
        #expect(classes.paragraphs == [
            "The figure covers the 120 volumes whose middle year falls in \(band.title). A bar’s length is the number of these volumes that name its central-file class.",
            "These counts show where the editors drew documents from, not what an archive holds. FRUS Explorer counts a subject-numeric file under its category and number, so POL 27 VIET S counts as POL 27.",
        ])
        #expect(classes.coloring == nil && classes.scope.isEmpty && classes.yearsInScope)
    }

    /// About the Series' figures print a short plate (row Copy-5; D1): the first sentence in each of the corpus
    /// line's cases, a hidden category's sentence where the figure re-bases or drops it, and documents dated to a span as
    /// the toggle has them. A table's export passes no figure and prints the method.
    @Test("About the Series' figures print the short plate")
    func seriesFiguresPrintTheShortPlate() throws {
        let english = Locale(identifier: "en_US")
        let read = try #require(Calendar(identifier: .gregorian).date(from: DateComponents(
            timeZone: .gmt, year: 2026, month: 12, day: 5, hour: 12)))
        func lag(_ catalog: AnalyticsProvenance.SeriesCatalog) throws -> String {
            try #require(SeriesAnalyticsExport.production(
                figureTitle: "F", axisLabel: "A", scopeLabel: nil, yearRange: 1861...2026, catalog: catalog,
                figure: .lag, locale: english, timeZone: .gmt).plate?.paragraphs.first)
        }
        let offered: Set<String> = ["a", "b"]
        #expect(try lag(.init(offeredVolumeIds: offered, listing: .init(publishedVolumeIds: offered, readAt: read)))
            .hasPrefix("The figure covers the 2 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume"))
        #expect(try lag(.init(offeredVolumeIds: offered, listing: .init(publishedVolumeIds: offered.union(["c"]), readAt: read)))
            .hasPrefix("The figure covers only the 2 volumes this version of FRUS Explorer offers, not every volume published when it checked online on December 5, 2026."))
        #expect(try lag(.init(offeredVolumeIds: offered, listing: nil))
            .hasPrefix("The figure covers the 2 volumes this version of FRUS Explorer offers, since it could not check online for newer ones."))

        func provenance(_ figure: SeriesAnalyticsExport.Figure) throws -> AnalyticsProvenance.Plate {
            try #require(SeriesAnalyticsExport.provenance(
                figureTitle: "F", axisLabel: "A", scopeLabel: "1961-63", yearRange: nil, counted: nil, noteCount: 9,
                hiddenCategories: ["Lot files"], figure: figure, locale: english).plate)
        }
        let trend = try provenance(.provenanceTrend)
        #expect(trend.paragraphs.first?.hasPrefix("The figure counts from a data file that ships with FRUS Explorer.") == true)
        #expect(trend.paragraphs.first?.hasSuffix("The figure leaves out the notes that cite Lot files, so each decade’s shares are of the notes shown.") == true)
        #expect(trend.scope == ["This figure only counts the volumes in “1961-63.”"])
        #expect(try provenance(.composition).paragraphs.first?.hasSuffix("The figure leaves out the notes that cite Lot files.") == true)
        // The density chart counts every category whatever the filter hides, so its plate does not say one is left out.
        #expect(try provenance(.density).paragraphs.first?.contains("leaves out") == false)

        let counted = try #require(AnalyticsProvenance.SeriesCount(generated: "2026-10-20", volumes: 553))
        let perYear = try #require(SeriesAnalyticsExport.administration(
            figureTitle: "F", axisLabel: "A", scopeLabel: nil, yearRange: 1861...2026, counted: counted,
            includesEditorialNotes: true, figure: .adminPerYear, locale: english).plate)
        #expect(perYear.paragraphs == [
            "The figure covers the 553 volumes FRUS Explorer counted in the series on October 20, 2026. Each bar is a presidential administration, in the order they served. Its length is the number of volumes that cover the administration, divided by the years of its term. Its color marks the president’s party, as the legend shows.",
            "A volume that covers two terms counts in both. Documents dated to a span of days, most of them editorial notes, are counted. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.",
        ])
        #expect(perYear.coloring == "Colored by party")
        // Only a document dated to a span can count twice, so with those left out, as the page opens, the bars add up to the
        // documents, and the plate said that they add up to more all the same (row L176, the owner's answer 839).
        func documents(spans: Bool) throws -> String {
            try #require(SeriesAnalyticsExport.administration(
                figureTitle: "F", axisLabel: "A", scopeLabel: nil, yearRange: 1861...2026, counted: counted,
                includesEditorialNotes: spans, figure: .adminDocuments, locale: english).plate?.paragraphs.last)
        }
        let years = "The years shown decide which administrations appear. An administration keeps its full count even when only "
            + "part of its term falls within those years."
        #expect(try documents(spans: false)
            == "Documents dated to a span of days, most of them editorial notes, are left out. " + years)
        #expect(try documents(spans: true)
            == "A document whose dates span two terms counts in both, so the bars add up to more than the documents. "
            + "Documents dated to a span of days, most of them editorial notes, are counted. " + years)
        #expect(SeriesAnalyticsExport.administration(
            figureTitle: "F", axisLabel: "A", scopeLabel: nil, yearRange: 1861...2026, counted: counted,
            includesEditorialNotes: false, locale: english).plate == nil)
    }

    /// The stamped CSV keeps the underlying table intact below the preamble.
    @Test("Provenanced CSV preserves the table verbatim")
    func provenancedCSVKeepsTable() {
        let table = ChartInspectorData(id: "t", title: "T", columns: ["a", "b"], rowCells: [["1", "2"]])
        let text = table.provenancedCSV(sample())
        #expect(text.contains("\na,b\n1,2\n"))
        #expect(text.hasPrefix("#,\""))
    }
}

// MARK: - AnalyticsChartTablesTests

/// Tests the Corpus Analytics data table behind an exported figure (D3) — one schema for a single
/// term and for a D1 comparison, carrying every intermediate value so the figure is checkable.
struct AnalyticsChartTablesTests {

    private let columns = 6

    private func table(isNormalized: Bool,
                       series: [(term: String, points: [CorpusSeriesPoint])],
                       totals: [Int: Int]) -> ChartInspectorData {
        AnalyticsChartTables.corpusSeriesTable(
            id: "corpus.byYear", title: "T", periodColumn: "Year",
            seriesByTerm: series, totals: totals, isNormalized: isNormalized)
    }

    /// Raw mode: the plotted value is the count, and the denominator/share are still reported.
    @Test("Raw mode reports count, denominator, share, and plots the count")
    func rawMode() {
        let t = table(isNormalized: false,
                      series: [(term: "war", points: [CorpusSeriesPoint(periodLabel: "1900", denominatorKey: 1900, count: 25)])],
                      totals: [1900: 200])
        #expect(t.columns.count == columns)
        #expect(t.rows.count == 1)
        #expect(t.rows[0].cells == ["war", "1900", "25", "200", "12.5", "25"])
    }

    /// Normalized mode: the plotted value is the share.
    @Test("Normalized mode plots the share")
    func normalizedMode() {
        let t = table(isNormalized: true,
                      series: [(term: "war", points: [CorpusSeriesPoint(periodLabel: "1900", denominatorKey: 1900, count: 25)])],
                      totals: [1900: 200])
        #expect(t.rows[0].cells == ["war", "1900", "25", "200", "12.5", "12.5"])
    }

    /// The regression this schema exists to expose: in `%` mode a period with no denominator is
    /// silently DROPPED from the chart. The table still lists it, with an empty plotted value.
    @Test("A period the chart drops still appears, with an empty plotted value")
    func missingDenominatorStillListed() {
        let t = table(isNormalized: true,
                      series: [(term: "war", points: [CorpusSeriesPoint(periodLabel: "1901", denominatorKey: 1901, count: 7)])],
                      totals: [:])   // no corpus total for 1901
        #expect(t.rows.count == 1)
        #expect(t.rows[0].cells == ["war", "1901", "7", "", "", ""])
    }

    /// A zero denominator produces no share (the chart's divide-by-zero guard) but is still
    /// REPORTED as `0` — blanking it would hide the reason the share is empty.
    @Test("Zero denominator is reported, and yields no share")
    func zeroDenominator() {
        let t = table(isNormalized: false,
                      series: [(term: "war", points: [CorpusSeriesPoint(periodLabel: "1902", denominatorKey: 1902, count: 3)])],
                      totals: [1902: 0])
        #expect(t.rows[0].cells == ["war", "1902", "3", "0", "", "3"])
    }

    /// A comparison exports the same shape as a single term — one row per (term, period), in chip order.
    @Test("Compare mode uses the same schema, one row per term and period")
    func compareShape() {
        let t = table(isNormalized: false,
                      series: [
                        (term: "war", points: [CorpusSeriesPoint(periodLabel: "1900", denominatorKey: 1900, count: 25),
                                               CorpusSeriesPoint(periodLabel: "1901", denominatorKey: 1901, count: 30)]),
                        (term: "peace", points: [CorpusSeriesPoint(periodLabel: "1900", denominatorKey: 1900, count: 5)]),
                      ],
                      totals: [1900: 200, 1901: 100])
        #expect(t.rows.count == 3)
        #expect(t.rows.map { $0.cells[0] } == ["war", "war", "peace"])
        #expect(t.rows[2].cells == ["peace", "1900", "5", "200", "2.5", "5"])
    }

    /// Axes with no corpus denominator (month/day/categorical) report counts and leave the
    /// denominator and share blank.
    @Test("Axes without a denominator leave those columns blank")
    func noDenominatorAxis() {
        let t = table(isNormalized: false,
                      series: [(term: "war", points: [CorpusSeriesPoint(periodLabel: "Berlin Crisis", denominatorKey: nil, count: 12)])],
                      totals: [:])
        #expect(t.rows[0].cells == ["war", "Berlin Crisis", "12", "", "", "12"])
    }

    /// Row L176, the owner's answer 866. One decimal wrote every share under 0.05% as 0, beside a count that wasn't.
    @Test("A share under 1% keeps its first two figures, in Corpus Analytics' table and in Person Analytics'")
    func smallShares() {
        let us = Locale(identifier: "en_US"), german = Locale(identifier: "de_DE")
        for (share, text) in [(0.0106, "0.011"), (0.138_2, "0.14"), (0.05, "0.05"), (0.25, "0.25"), (0.9, "0.9"), (0.996, "1"),
                              (1.04, "1"), (1.25, "1.2"), (12.43, "12.4"), (100, "100"), (0, "0")] {
            #expect(AnalyticsChartTables.formatShare(share, locale: us) == text, "\(share)")
            #expect(AnalyticsChartTables.shareValue(share) == Double(text), "\(share): what VoiceOver's graph plays")
        }
        #expect(AnalyticsChartTables.formatShare(0.138_2, locale: german) == "0,14")
        // *Guano* in the documents dated in the 1950s and the 1960s, read from an index of the whole series.
        let corpus = AnalyticsChartTables.corpusSeriesTable(
            id: "corpus.byDecade", title: "T", periodColumn: "Decade",
            seriesByTerm: [(term: "guano", points: [CorpusSeriesPoint(periodLabel: "1950", denominatorKey: 1950, count: 5),
                                                    CorpusSeriesPoint(periodLabel: "1960", denominatorKey: 1960, count: 1)])],
            totals: [1950: 47_027, 1960: 29_863], isNormalized: true, locale: us)
        #expect(corpus.rows.map { $0.cells[4] } == ["0.011", "0.0033"] && corpus.rows.map { $0.cells[5] } == ["0.011", "0.0033"])
        let people = AnalyticsChartTables.personTrajectoryTable(
            title: "T", periodColumn: "Year",
            series: [(rollupId: 7, name: "Kissinger", points: [(period: 1957, documents: 1, datedTotal: 4_000, plotted: 1.0 / 4_000)])],
            isNormalized: true, locale: us)
        #expect(people.rows[0].cells[4] == "0.025")
    }

    /// The axis of *sputnik* and *guano* by decade stepped by 0.05 and read "0.2%, 0.1%, 0%, 0%".
    @Test("An axis of shares writes each of its numbers in full")
    func anAxisOfShares() {
        let us = Locale(identifier: "en_US")
        #expect([0, 0.05, 0.1, 0.15000000000000002, 0.2].map { AnalyticsChartTables.axisShare($0, locale: us) }
                == ["0", "0.05", "0.1", "0.15", "0.2"])
        #expect([1.25, 2.5, 12.5, 100].map { AnalyticsChartTables.axisShare($0, locale: us) } == ["1.25", "2.5", "12.5", "100"])
        #expect(AnalyticsChartTables.axisShare(0.05, locale: Locale(identifier: "de_DE")) == "0,05")
    }

    /// Nothing committed yields an empty table rather than a crash.
    @Test("Empty series yields an empty table")
    func emptySeries() {
        let t = table(isNormalized: false, series: [], totals: [:])
        #expect(t.rows.isEmpty)
        #expect(t.columns.count == columns)
    }
}

// MARK: - StrictCSV

/// A reader of RFC 4180 CSV that allows nothing the standard does not, standing for the spreadsheet a researcher opens
/// an export in: a field is plain, with no quotation mark in it, or quoted whole with its own marks doubled.
enum StrictCSV {

    /// Where and why a text is not RFC 4180.
    struct Malformed: Error, CustomStringConvertible {
        let line: Int
        let reason: String
        var description: String { "line \(line): \(reason)" }
    }

    /// The file's records, each the cells a spreadsheet would show.
    ///
    /// - Parameter text: The file.
    /// - Returns: The records in order, with no empty one after the last line's end.
    /// - Throws: ``Malformed`` at the first character the standard does not allow.
    static func records(_ text: String) throws -> [[String]] {
        enum State { case start, plain, quoted, closed }
        var records: [[String]] = [], record: [String] = [], field = ""
        var state = State.start, line = 1
        let scalars = Array(text.unicodeScalars)
        var index = 0
        while index < scalars.count {
            let scalar = scalars[index]
            index += 1
            if state == .quoted {
                if scalar == "\"" { state = .closed } else { field.unicodeScalars.append(scalar) }
                if scalar == "\n" { line += 1 }
                continue
            }
            switch scalar {
            case "\"" where state == .start: state = .quoted
            case "\"" where state == .closed:
                field.unicodeScalars.append(scalar)
                state = .quoted
            case "\"": throw Malformed(line: line, reason: "a quotation mark inside a field that is not quoted")
            case ",":
                record.append(field)
                field = ""
                state = .start
            case "\r" where index < scalars.count && scalars[index] == "\n": continue
            case "\n":
                records.append(record + [field])
                record = []
                field = ""
                state = .start
                line += 1
            default:
                guard state != .closed else {
                    throw Malformed(line: line, reason: "“\(scalar)” after a field's closing quotation mark")
                }
                field.unicodeScalars.append(scalar)
                state = .plain
            }
        }
        if state == .quoted { throw Malformed(line: line, reason: "the last field is never closed") }
        if state != .start || !record.isEmpty { records.append(record + [field]) }
        return records
    }
}

// MARK: - ExportedCSVTests

/// What a spreadsheet, and a script told to skip `#` lines, make of an exported table (#2216). The method block was
/// written as bare `#` lines, so a spreadsheet split each at its commas, and Keyness was written in the device's number
/// format, so a value of 1,000 or more carried a comma where the counts beside it were plain.
@Suite("An exported CSV, as a spreadsheet and a script read it")
struct ExportedCSVTests {

    private static let table = ChartInspectorData(id: "t", title: "T", columns: ["Year", "Count"],
                                                  rowCells: [["1969", "2"], ["1977", "1"]])

    /// The statement's title carries quotation marks, and its count, its date and its caveats carry commas.
    @Test("A spreadsheet gets each method line in one cell, after its mark")
    func methodLinesAreOneCellEach() throws {
        let statement = CorpusAnalyticsHostTests.provenance(), host = CorpusAnalyticsHostTests.host
        let method = statement.methodText(for: host).components(separatedBy: "\n")
        #expect(method.contains { $0.contains(",") } && method.contains { $0.contains("\"") } && method.contains(""),
                "the fixture no longer holds a comma, a quotation mark and an empty line")
        let records = try StrictCSV.records(Self.table.provenancedCSV(statement, for: host))
        #expect(Array(records.prefix(method.count)) == method.map { $0.isEmpty ? ["#"] : ["#", $0] })
        #expect(Array(records.dropFirst(method.count)) == [["Year", "Count"], ["1969", "2"], ["1977", "1"]])
    }

    /// R's `comment.char`, pandas' `comment` and readr's skip a line whose first character is the mark, and only then.
    @Test("A script told to skip # lines gets the table and nothing else")
    func skippingTheMarkedLinesLeavesTheTable() {
        let text = Self.table.provenancedCSV(CorpusAnalyticsHostTests.provenance(), for: CorpusAnalyticsHostTests.host)
        let kept = text.split(separator: "\n").filter { !$0.hasPrefix("#") }
        #expect(kept.joined(separator: "\n") == Self.table.csv)
    }

    /// Excel takes a CSV with no mark for one in an older encoding, and pandas steps over one mark and not over two (row L195, the
    /// owner's answer 1038).
    @Test("A CSV's file is the mark that Excel needs and then the text as it stands")
    func aFileBeginsWithTheMark() {
        let text = Self.table.provenancedCSV(CorpusAnalyticsHostTests.provenance(), for: CorpusAnalyticsHostTests.host)
        #expect(ChartInspectorData.csvFile(text) == Data([0xEF, 0xBB, 0xBF]) + Data(text.utf8))
        #expect(!text.unicodeScalars.contains("\u{FEFF}"), "the text has a mark of its own")
    }

    /// The values are of the size the owner's file carried.
    @Test("Keyness is written as the counts beside it are, with no grouping")
    func keynessIsPlain() throws {
        let table = AnalyticsChartTables.wordCloudKeynessTable(title: "Berlin", ranking: Self.distinctive([
            KeynessScore(term: "berlin", scopeCount: 1_893, referenceCount: 602_790, logLikelihood: 17_564.073,
                         logRatio: 6.4321),
        ]))
        #expect(try StrictCSV.records(table.csv).last == ["1", "berlin", "17564.073", "6.432", "1893", "602790"])
    }

    /// A Distinctive ranking of `scores` against a reference that counts words used at least `cutoff` times.
    fileprivate static func distinctive(_ scores: [KeynessScore], cutoff: Int = 110) -> KeynessCloud.Ranking {
        KeynessCloud.Ranking(scores: scores, candidateCount: scores.count, rankedAmongTopFrequent: true,
                             minimumScopeCount: 3, referenceRetained: 20_000, referenceDistinct: 254_027, referenceTotal: 94_682_065,
                             referenceCutoffCount: cutoff, generated: "2026-10-12", wordForm: .dictionary)
    }

    /// Row L172 (the owner's answer 837): in `frus1961-63v14`, *Friedrichstrasse* occurs 64 times, and in the series 73,
    /// fewer than the 110 the reference counts from, so the reference has no count to give. The table said 0.
    @Test("A word the reference doesn't hold has an empty last cell, and one it holds has its count")
    func aWordTheReferenceDoesNotHoldHasNoCount() throws {
        let scores = [
            KeynessScore(term: "berlin", scopeCount: 5_102, referenceCount: 28_411, logLikelihood: 21_004, logRatio: 5.1),
            KeynessScore(term: "friedrichstrasse", scopeCount: 64, referenceCount: 0, logLikelihood: 742.5, logRatio: 9.2),
        ]
        let table = AnalyticsChartTables.wordCloudKeynessTable(title: "Berlin Crisis", ranking: Self.distinctive(scores))
        let cells = try StrictCSV.records(table.csv).dropFirst().map { Array($0.suffix(2)) }
        #expect(cells == [["5102", "28411"], ["64", ""]])
        #expect(table.columns.last == "Occurrences in the series", "the note says that the last column is empty")
        // A reference that leaves no word out has counted a word it lacks: none.
        let whole = AnalyticsChartTables.wordCloudKeynessTable(title: "T", ranking: Self.distinctive(scores, cutoff: 1))
        #expect(try StrictCSV.records(whole.csv).last?.last == "0")
    }

    /// Every chart's table whose numbers the screen writes for the reader's region, over a region that groups with a
    /// comma, one that groups with a period and sets decimals with a comma, one that groups with a space, and one that
    /// writes digits of its own: the cells on the screen follow the region, and the file is one file.
    @Test("A chart's file is the same whatever the reader's region, while its table on the screen follows the region")
    func fileIsTheSameInEveryRegion() throws {
        let english = Locale(identifier: "en_US")
        for (name, table) in Self.regionalTables {
            let here = table(english)
            let records = try StrictCSV.records(here.csv)
            #expect(records.count == here.rows.count + 1 && records.allSatisfy { $0.count == here.columns.count },
                    "\(name): \(here.csv)")
            for identifier in ["de_DE", "fr_FR", "ar_EG"] {
                let there = table(Locale(identifier: identifier))
                #expect(there.csv == here.csv, "\(name) in \(identifier):\n\(there.csv)\nin en_US:\n\(here.csv)")
                #expect(there.rows.map(\.cells) != here.rows.map(\.cells), "\(name)'s screen no longer follows \(identifier)")
            }
            // A number in the file is digits, a point and a sign, and a share keeps its percent sign: no grouping.
            let numbers = records.dropFirst().joined().filter { $0.contains { $0.isNumber } && !$0.contains { $0.isLetter } }
            #expect(numbers.allSatisfy { $0.wholeMatch(of: #/-?[0-9]+(\.[0-9]+)?%?/#) != nil }, "\(name): \(numbers)")
            #expect(!numbers.isEmpty, "\(name) holds no number to read")
        }
    }

    /// The tables whose cells are written for a region, each over values that a region groups or sets with a comma.
    private static let regionalTables: [(name: String, table: @Sendable (Locale) -> ChartInspectorData)] = [
        ("Corpus Analytics", { locale in
            AnalyticsChartTables.corpusSeriesTable(
                id: "t", title: "T", periodColumn: "Year",
                seriesByTerm: [(term: "war", points: [CorpusSeriesPoint(periodLabel: "1969", denominatorKey: 1969, count: 1_234)])],
                totals: [1969: 9_000], isNormalized: true, locale: locale)
        }),
        ("Person Analytics' trajectory", { locale in
            AnalyticsChartTables.personTrajectoryTable(
                title: "T", periodColumn: "Year",
                series: [(rollupId: 7, name: "Kissinger",
                          points: [(period: 1973, documents: 2_500, datedTotal: 7_000, plotted: 0.357142)])],
                isNormalized: true, locale: locale)
        }),
        ("Cross-Reference Analytics' landmarks", { locale in
            AnalyticsChartTables.crossRefLandmarkTable(
                title: "T", rows: [(volumeId: "frus1969-76v01", documentId: "d1", label: "Document 1", score: 0.0123456)],
                locale: locale)
        }),
        ("the word cloud", { locale in
            AnalyticsChartTables.wordCloudTable(title: "T", terms: [(term: "war", count: 1_234)], totalTokens: 9_000,
                                                locale: locale)
        }),
        ("the word cloud's Keyness", { locale in
            AnalyticsChartTables.wordCloudKeynessTable(title: "T", ranking: distinctive([
                KeynessScore(term: "berlin", scopeCount: 1_893, referenceCount: 602_790, logLikelihood: 17_564.073,
                             logRatio: -6.4321),
            ]), locale: locale)
        }),
        ("About the Series' regions", { locale in
            ChartInspectorAdapters.regionTrendTable(
                [SeriesGeographyData.RegionDecadeShare(decade: 1960, region: GeographicRegion.allCases[0], share: 0.4234)],
                locale: locale)
        }),
        ("About the Series' administrations", { locale in
            ChartInspectorAdapters.administrationVolumesPerYearTable(
                [AdministrationProfilesData.Profile(
                    id: "kennedy", number: 35, president: "Kennedy", party: .democratic, start: "1961-01-20",
                    end: "1963-11-22", pointDocCount: 9_570, rangeDocCount: 804, documentCount: 10_374, volumeCount: 33,
                    termYears: 2.84, volumesPerAdministrationYear: 11.62, coverageEarliest: 1961, coverageLatest: 1963)],
                locale: locale)
        }),
        ("About the Series' provenance by decade", { locale in
            ChartInspectorAdapters.provenanceMixTable(
                [SourceProvenanceData.CategoryDecadeShare(decade: 1960, category: SourceProvenanceCategory.ordered[0], share: 0.4234)],
                locale: locale)
        }),
        ("About the Series' provenance overall", { locale in
            ChartInspectorAdapters.compositionTable(
                [SourceProvenanceData.CategoryComposition(category: SourceProvenanceCategory.ordered[0], noteCount: 12_345, share: 0.4234)],
                locale: locale)
        }),
    ]

    /// A cell that holds a line break is quoted, whichever break it is: Swift reads a carriage return and a line feed as
    /// one character that is neither, so a cell from a Windows file went out bare and ended its row early.
    @Test("A cell with a line break in it is quoted, a Windows one included")
    func everyLineBreakIsQuoted() throws {
        for lineBreak in ["\n", "\r", "\r\n"] {
            let cell = "first\(lineBreak)second"
            #expect(ChartInspectorData.escapeCSV(cell) == "\"\(cell)\"", "\(cell.debugDescription)")
            // In the method, where a script reads line by line, it is a space.
            #expect(ChartInspectorData.csvMethodLines([cell]) == ["#,\"first second\""])
        }
        #expect(ChartInspectorData.escapeCSV("plain") == "plain")
        #expect(ChartInspectorData.csvMethodLines(["", "a \"b\", c"]) == ["#", "#,\"a \"\"b\"\", c\""])
        // A script told that # starts a comment stops reading a row at one that stands outside quotation marks.
        #expect(ChartInspectorData.escapeCSV("Box #4") == "\"Box #4\"")
    }
}

#if !SWIFT_PACKAGE // the two suites below test the app's `AnalyticsExportDelivery` and `SeriesExportBox`
/// Takes a reading that depends on the time zone in force, and takes it again if the zone changed under it. Two suites
/// set the process's zone for a moment, `ByDayTimeZoneTests` and `LegacyDatelineZoneTests`, and suites run side by side
/// (#2193). An export at fault fails in any zone.
///
/// - Parameter read: The reading.
/// - Returns: What it read, with one zone in force at its start and its end.
private func readInOneTimeZone<Reading>(_ read: () throws -> Reading) rethrows -> Reading {
    while true {
        let zone = TimeZone.current
        let reading = try read()
        if TimeZone.current == zone { return reading }
    }
}

// MARK: - ExportTimeTests

/// An exported file gives the time it was made, not the time its chart was drawn (#2212). Fifteen charts make their
/// statement as they are drawn, so each export is handed a statement from 2001 here, as one left open since then would
/// hand it, and the time is read back from the file.
@Suite("An export's time")
@MainActor
struct ExportTimeTests {

    /// When the chart was drawn: September 9, 2001.
    private static let drawn = Date(timeIntervalSince1970: 1_000_000_000)

    private static var statement: AnalyticsProvenance {
        AnalyticsProvenance(figureTitle: "Publication lag over time", axisLabel: "Publication year",
                            indexedVolumeCount: 3, yearRange: 1861...2026, exportDate: drawn)
    }

    private static let table = ChartInspectorData(id: "t", title: "T", columns: ["Year", "Lag"], rowCells: [["1969", "30"]])

    /// A moment as a statement prints it on the plate and in the method.
    private static func printed(_ date: Date) -> String {
        var statement = statement
        statement.exportDate = date
        return statement.formattedDate
    }

    /// The export's own time, taken before and after it, since a minute may turn between them.
    private static func exported(_ export: () -> Void) -> [String] {
        let before = Date()
        export()
        return [before, Date()].map { printed($0) }
    }

    @Test("A CSV exported after its chart was drawn gives the time of the export")
    func csvGivesTheTimeItWasMade() throws {
        let (text, times) = try readInOneTimeZone {
            let box = SeriesExportBox()
            let times = Self.exported { box.deliver(Self.table, Self.statement) }
            let file = try #require(box.shareItem)
            return (try String(contentsOf: file.url, encoding: .utf8), times)
        }
        #expect(!text.contains(Self.printed(Self.drawn)), "the file gives the time its chart was drawn")
        #expect(times.contains { text.contains($0) }, "\(text.prefix(600))")
    }

    @Test("A figure exported after its chart was drawn gives the time of the export, on its plate and in its metadata")
    func figureGivesTheTimeItWasMade() throws {
        let (url, times) = try readInOneTimeZone {
            let box = SeriesExportBox()
            let times = Self.exported {
                box.deliverFigure(.pdf, provenance: Self.statement, chartHeight: 60) { Rectangle().fill(Color.gray) }
            }
            let file = try #require(box.shareItem)
            return (file.url, times)
        }
        let document = try #require(PDFDocument(url: url))
        let plate = try #require(document.string).replacingOccurrences(of: "\u{202F}", with: " ")
        let method = try #require(document.documentAttributes?[PDFDocumentAttribute.subjectAttribute] as? String)
        #expect(!method.contains(Self.printed(Self.drawn)), "the metadata gives the time the chart was drawn")
        #expect(times.contains { method.contains($0) }, "\(method.prefix(600))")
        #expect(!plate.contains("2001"), "the plate gives the day the chart was drawn")
        #expect(times.contains { plate.contains($0.replacingOccurrences(of: "\u{202F}", with: " ")) }, "\(plate)")
    }

    /// The file's name and the statement inside it give one day.
    @Test("An exported file is named by the day it was made")
    func fileIsNamedByTheDayItWasMade() throws {
        let (name, stems) = try readInOneTimeZone {
            let box = SeriesExportBox()
            let before = Date()
            box.deliver(Self.table, Self.statement)
            let file = try #require(box.shareItem)
            return (file.url.lastPathComponent, [before, Date()].map {
                AnalyticsExportDelivery.filenameStem(title: Self.statement.figureTitle, date: $0)
            })
        }
        #expect(stems.contains { name.hasPrefix($0) }, "\(name)")
    }

    /// The two tests above hold the box to the time; this one holds the fifteen charts to the box. The four dashboards
    /// of About the Series and Archival Analytics make each chart's statement as the chart is drawn, so a file one of
    /// them made itself would give that time. A view that makes its statement as the reader exports may make its own
    /// file, as Corpus Analytics and the maps do.
    @Test("The charts whose statement is made as they are drawn hand every export to the box")
    func drawnStatementsGoThroughTheBox() throws {
        let app = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("FRUSExplorer")
        for file in ["SeriesAnalytics/SeriesProductionDashboard.swift", "SeriesAnalytics/SeriesGeographyDashboard.swift",
                     "SeriesAnalytics/SourceProvenanceDashboard.swift",
                     "SeriesAnalytics/AdministrationProfilesDashboard.swift", "Analytics/ArchivalAnalyticsView.swift"] {
            let source = try String(contentsOf: app.appendingPathComponent(file), encoding: .utf8)
            #expect(source.contains("SeriesExportBox()"), "\(file) no longer holds the box")
            for maker in ["AnalyticsExportDelivery.deliver(", "AnalyticsFigureExporter.render(", ".provenancedCSV("] {
                #expect(!source.contains(maker), "\(file) makes a file itself (\(maker)…), dated when its chart was drawn")
            }
        }
    }
}

// MARK: - AnalyticsExportDeliveryTests

/// Tests the export filename stem (D3) — repeat exports of the same chart must be distinguishable
/// in a download folder, and the stem must survive a title full of punctuation.
struct AnalyticsExportDeliveryTests {

    private let date = Date(timeIntervalSince1970: 1_753_000_000)   // 2025-07-20

    @Test("Stem is sanitized, hyphenated, and date-stamped")
    func stemShape() {
        let stem = AnalyticsExportDelivery.filenameStem(title: "\"sovereignty\", \"war\" — By Year", date: date,
                                                        timeZone: .gmt)
        #expect(!stem.contains("\""))
        #expect(!stem.contains(","))
        #expect(!stem.contains(" "))
        #expect(stem.hasPrefix("FRUS-Analytics-"))
        #expect(stem.contains("sovereignty"))
        #expect(stem.contains("war"))
        // Date-stamped so two exports of the same chart do not collide.
        #expect(stem.contains("2025"))
    }

    #if os(iOS)
    /// Row L195 (the owner's answer 1038). On the Mac this would open a save panel on the screen.
    @Test("An exported CSV begins with the mark that Excel needs, and text of another kind doesn't")
    @MainActor
    func aCSVBeginsWithTheMark() throws {
        let text = "#,\"The Chargé — Havana\"\nYear,Count\n1948,2\n"
        for (type, mark) in [(UTType.commaSeparatedText, [0xEF, 0xBB, 0xBF]), (.plainText, [])] as [(UTType, [UInt8])] {
            guard case .share(let item) = AnalyticsExportDelivery.deliver(text: text, filename: "t", contentType: type) else {
                Issue.record("nothing to share")
                return
            }
            defer { try? FileManager.default.removeItem(at: item.url.deletingLastPathComponent()) }
            #expect(try Data(contentsOf: item.url) == Data(mark) + Data(text.utf8), "\(type)")
        }
    }
    #endif

    @Test("A title with no usable characters still yields a filename")
    func degenerateTitle() {
        let stem = AnalyticsExportDelivery.filenameStem(title: "—  …", date: date)
        #expect(stem.hasPrefix("FRUS-Analytics-chart-"))
    }

    /// A word cloud is not a chart; filing both families under one prefix would make a download
    /// folder unsortable (D3 Phase 4).
    @Test("A caller can file an export under its own family prefix")
    func customPrefix() {
        let stem = AnalyticsExportDelivery.filenameStem(title: "Berlin Crisis",
                                                        prefix: "FRUS-WordCloud", date: date)
        #expect(stem.hasPrefix("FRUS-WordCloud-Berlin-Crisis-"))
        #expect(!stem.contains("Analytics"))
    }

    /// The day in a file's name was the day in UTC, so a chart exported at 9:49 PM on December 12 in Washington was named
    /// for December 13, while its plate and its method said the 12th (row L126). The moment here is in the half hour by
    /// midnight that falls on another day in UTC: the last of the reader's day west of Greenwich, the first of it east.
    /// Where the reader's clock is UTC itself the two days are one, and the test below names its zones.
    @Test("A file is named for the day on the reader's own calendar")
    func stemNamesTheReadersOwnDay() throws {
        let (stem, stamp) = try readInOneTimeZone {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .current
            let midnight = calendar.startOfDay(for: date)
            let moment = midnight.addingTimeInterval(TimeZone.current.secondsFromGMT(for: midnight) < 0 ? -1_800 : 1_800)
            let day = calendar.dateComponents([.year, .month, .day], from: moment)
            let stamp = try String(format: "%04d-%02d-%02d", #require(day.year), #require(day.month), #require(day.day))
            return (AnalyticsExportDelivery.filenameStem(title: "Berlin Crisis", date: moment), stamp)
        }
        #expect(stem == "FRUS-Analytics-Berlin-Crisis-" + stamp)
    }

    /// The same with the zones named, so it holds on a machine whose own clock is UTC: 9:49 PM on December 12 in
    /// Washington, which is the 13th in UTC, and 8:00 AM on the 13th in Tokyo, which is still the 12th there.
    @Test("A file's day is the day in the zone it is read in",
          arguments: [("America/New_York", 1_797_130_140.0, "2026-12-12"),
                      ("Asia/Tokyo", 1_797_116_400.0, "2026-12-13")])
    func stemReadsTheDayInItsZone(zone: String, moment: TimeInterval, day: String) throws {
        let stem = AnalyticsExportDelivery.filenameStem(
            title: "Berlin Crisis", date: Date(timeIntervalSince1970: moment),
            timeZone: try #require(TimeZone(identifier: zone)))
        #expect(stem == "FRUS-Analytics-Berlin-Crisis-" + day)
    }

    /// The longest volume title in the manifest (`frus1865p4`) gave a word cloud's PNG a 515-byte file name, past the
    /// 255 a file name may take, so the iOS share sheet's write in the temporary directory failed (the 2026-09-28
    /// audit). Cut on a character, the stem keeps its family prefix and its date, and the file is written.
    @Test("An overlong title is cut on a character, keeps its prefix and date, and the file is written")
    func overlongTitleIsCutToFit() throws {
        let stamp = "-2025-07-20"
        // The last, `ǖ` (U+01D6), is two bytes but three UTF-16 units decomposed, which is what the file system counts:
        // a cut by bytes alone left its name too long (review round 1).
        for title in [String(repeating: "Diplomatic Correspondence ", count: 20),
                      String(repeating: "外交", count: 120), String(repeating: "e\u{301}", count: 150),
                      String(repeating: "\u{01D6}", count: 120)] {
            let stem = AnalyticsExportDelivery.filenameStem(title: title, prefix: "FRUS-WordCloud", date: date,
                                                            timeZone: .gmt)
            #expect(stem.hasPrefix("FRUS-WordCloud-"), "the family prefix was cut: \(stem.prefix(20))")
            #expect(stem.hasSuffix(stamp), "the date was cut: \(stem.suffix(20))")
            let middle = String(stem.dropFirst("FRUS-WordCloud-".count).dropLast(stamp.count))
            let whole = title.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: "-")
            #expect(!middle.isEmpty && whole.hasPrefix(middle), "the title's own opening was not kept: \(middle)")
            #expect(!middle.hasSuffix("-"), "the cut left a dangling hyphen: \(middle.suffix(5))")
            let perCharacter = try #require(whole.first).utf8.count
            if whole.allSatisfy({ $0.utf8.count == perCharacter }) {
                #expect(middle.utf8.count == middle.count * perCharacter, "cut inside a character: \(middle.suffix(3))")
            }
            for ext in ["png", "pdf", "csv"] {
                let name = stem + "." + ext
                // `maxLength`, not the file system's 255: it pins the extension the stem reserves room for.
                #expect(ExportFileName.length(of: name) <= ExportFileName.maxLength,
                        "a name of length \(ExportFileName.length(of: name))")
                let directory = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString, isDirectory: true)
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                defer { try? FileManager.default.removeItem(at: directory) }
                try Data("x".utf8).write(to: directory.appendingPathComponent(name), options: .atomic)
            }
        }
    }
}
#endif

// MARK: - PersonTrajectoryExportPeriodTests

/// Tests the two columns of counts beside a plotted value in the Person trajectory CSV (D3 Phase 4).
///
/// The bug this guards: in **By Decade** mode a plotted point is keyed by the decade's start, but the
/// raw dictionaries are keyed by single year. Reading them with the decade start alone put a single
/// year's documents and dated documents next to a whole-decade Plotted value, so a reader
/// could not recompute the plotted share from the file — which is the entire reason those columns
/// are exported. Since row L206 one function gives a period its counts and its plotted value
/// (`PersonAnalyticsMath.periods`), whose rule `PersonAnalyticsMathTests` tests, so the mapping from a
/// decade to its years, which the exporter used, is gone.
///
/// It runs in the package too since FRUS Explorer Light's S24b (2026-11-12), `PersonAnalyticsMath`
/// being the kit's.
struct PersonTrajectoryExportPeriodTests {

    private static let documents = [1960: 10, 1964: 9, 1990: 4]
    private static let datedTotals = [1960: 100, 1961: 120, 1962: 140, 1963: 0, 1964: 90, 1999: 60]

    private func cells(byDecade: Bool, isNormalized: Bool) -> [[String]] {
        AnalyticsChartTables.personTrajectoryTable(
            title: "T", periodColumn: byDecade ? "Decade" : "Year",
            series: [(rollupId: 7, name: "Kissinger", points: PersonAnalyticsMath.periods(
                documents: Self.documents, datedTotals: Self.datedTotals, range: 1861...1992, byDecade: byDecade,
                isShare: isNormalized))],
            isNormalized: isNormalized, locale: Locale(identifier: "en_US")).rows.map { Array($0.cells.dropFirst().dropLast()) }
    }

    @Test("By year, a row gives its own year's two counts")
    func yearMode() {
        #expect(cells(byDecade: false, isNormalized: true)
            == [["1960", "10", "100", "10"], ["1964", "9", "90", "10"], ["1990", "4", "", ""]])
        #expect(cells(byDecade: false, isNormalized: false)
            == [["1960", "10", "100", "10"], ["1964", "9", "90", "9"], ["1990", "4", "", "4"]])
    }

    /// All ten years, whatever years the reader chose: since row L176 the plotted point counts them all (answer 838). The
    /// columns were clipped to the years chosen while the point was. 1999 is after 1992, and in the 1990s.
    @Test("By decade, a row gives the sums of its ten years, which its plotted share is worked out from")
    func decadeMode() {
        #expect(cells(byDecade: true, isNormalized: true)
            == [["1960", "19", "450", "4.2"], ["1990", "4", "60", "6.7"]])
        #expect(cells(byDecade: true, isNormalized: false)
            == [["1960", "19", "450", "19"], ["1990", "4", "60", "4"]])
    }
}

// MARK: - AnalyticsWordCloudExportTests

/// Tests the word cloud's D3 Phase 4 export surface — the one analytics artifact that is **not**
/// date-based, and whose table has to carry a denominator the picture cannot.
struct AnalyticsWordCloudExportTests {

    private func cloudProvenance(caveats: [String] = []) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: "Berlin Crisis",
            axisLabel: "Ranked by frequency across the scope's documents",
            scopeLabel: "Berlin Crisis",
            indexedVolumeCount: 552,
            yearRange: nil,
            appliesDocumentDating: false,
            valueMode: nil,
            extraCaveats: caveats,
            exportDate: Date(timeIntervalSince1970: 0)
        )
    }

    /// The point of the flag: a word cloud never reads a document date, so claiming the TEI dating
    /// rule — or reporting a year range — would describe work the export did not do.
    @Test("A non-dating export omits the dating rule and the year-range line")
    func nonDatingOmitsDateClaims() {
        let lines = cloudProvenance().csvPreambleLines
        #expect(!lines.contains { $0.contains("editor-annotated date") })
        #expect(!lines.contains { $0.contains("Year range") })
        // Everything not about dating still has to be there.
        #expect(lines.contains { $0.contains("552") })
        #expect(lines.contains { $0.contains("Scope: Berlin Crisis") })
    }

    /// Row L172 (the owner's answers 740 and 786), in the owner's words and with the owner's example: *armistice* finds
    /// 6,987 documents in the whole series, and a saved search's cloud counts the first 1,000.
    @Test("A saved search counted in part says so on screen, in the CSV and in the image's caption, and one counted whole doesn't")
    func aSavedSearchCountedInPartSaysSo() throws {
        let english = Locale(identifier: "en_US")
        let cut = try #require(SavedSearchCut(counted: 1_000, total: 6_987))
        #expect(cut.sentence(locale: english) == "Counts the first 1,000 of this search’s 6,987 results.")
        let inAFile = "Counts the first 1,000 of the saved search’s 6,987 results."
        #expect(cut.exportSentence(locale: english) == inAFile)
        #expect(SavedSearchCut(counted: 1_000, total: 1_000) == nil && SavedSearchCut(counted: 20, total: 20) == nil)

        let result = WordCloudResult(terms: [], documentCount: 1_000, totalTokenCount: 250_000, lens: .allTerms,
                                     languageAnalysis: .fullyWorking)
        let device = AnalyticsProvenance.IndexedVolumes(
            indexedVolumeIds: ["frus1951v07p1"],
            catalog: AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: ["frus1951v07p1", "frus1951v07p2"], listing: nil))
        let host = AnalyticsProvenance.Host(appVersion: "1.1.1", locale: english)
        func files(_ cut: SavedSearchCut?) -> (caveats: [String], caption: String) {
            let statement = WordCloudAnalyticsExport.provenance(
                title: "Armistice", result: result, lens: .allTerms, lensLabel: "All terms", coverage: nil, searchCut: cut,
                tuning: .standard, excludeBoilerplate: true, hiddenByHand: 0, globalStops: 0, lensStops: 0, ranking: nil,
                indexedVolumes: device, locale: english)
            return (statement.allCaveats(for: host), WordCloudAnalyticsExport.figureCaption(
                statement: statement, result: result, lens: .allTerms, lensLabel: "All terms", hiddenByHand: 0, coverage: nil,
                searchCut: cut, drawnTerms: 140,
                offeredTerms: 1_000, ranking: nil, host: host))
        }
        let part = files(cut), whole = files(nil)
        // Beside the Population caveat, whose count of documents it explains.
        let at = try #require(part.caveats.firstIndex(of: inAFile), "\(part.caveats)")
        #expect(part.caveats[at - 1].hasPrefix("Population: these counts cover the 1,000 documents"))
        // The caption is a line of segments, so there the sentence goes without its period.
        #expect(part.caption.hasPrefix(
            "1,000 documents · Counts the first 1,000 of the saved search’s 6,987 results · 140 of 1,000 terms drawn · "),
                "\(part.caption)")
        #expect(whole.caveats == part.caveats.filter { $0 != inAFile })
        #expect(!whole.caption.contains("Counts the first"))
    }

    /// Row L188 (#2406). Distinctive counts the documents among those results, so "from 968 documents" stood over "Counts the
    /// first 1,000 of this search’s 6,987 results."
    @Test("Under Distinctive the sentence says how many of the results are documents, on screen and in both files")
    func aSavedSearchUnderDistinctiveSaysHowManyAreDocuments() throws {
        let english = Locale(identifier: "en_US")
        let cut = try #require(SavedSearchCut(counted: 1_000, total: 6_987))
        #expect(cut.sentence(countingDocuments: 968, locale: english)
                == "Counts the 968 documents among the first 1,000 of this search’s 6,987 results.")
        #expect(cut.sentence(countingDocuments: 1, locale: english)
                == "Counts the 1 document among the first 1,000 of this search’s 6,987 results.")
        // Where every result is a document the two counts agree, and the shorter sentence is enough.
        #expect(cut.sentence(countingDocuments: 1_000, locale: english) == cut.sentence(locale: english))

        let result = WordCloudResult(terms: [TermCount(term: "armistice", count: 900)], documentCount: 1_000,
                                     totalTokenCount: 250_000, lens: .allTerms, languageAnalysis: .fullyWorking,
                                     series: WordCloudResult.Series(terms: [TermCount(term: "armistice", count: 880)],
                                                                    documentCount: 968, totalTokenCount: 240_000,
                                                                    holdsWholeSeries: false, holdsNoSeriesDocument: false))
        let ranking = KeynessCloud.Ranking(
            scores: [], candidateCount: 1, rankedAmongTopFrequent: false, minimumScopeCount: 3, referenceRetained: 20_000,
            referenceDistinct: 150_000, referenceTotal: 100_000_000, referenceCutoffCount: 110, generated: "2026-12-22",
            wordForm: .dictionary)
        let device = AnalyticsProvenance.IndexedVolumes(
            indexedVolumeIds: ["frus1951v07p1"],
            catalog: AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: ["frus1951v07p1", "frus1951v07p2"], listing: nil))
        let host = AnalyticsProvenance.Host(appVersion: "1.2", locale: english)
        func files(_ ranking: KeynessCloud.Ranking?) -> (caveats: [String], caption: String) {
            let statement = WordCloudAnalyticsExport.provenance(
                title: "Armistice", result: result, lens: .allTerms, lensLabel: "All terms", coverage: nil, searchCut: cut,
                tuning: .standard, excludeBoilerplate: true, hiddenByHand: 0, globalStops: 0, lensStops: 0, ranking: ranking,
                indexedVolumes: device, locale: english)
            return (statement.allCaveats(for: host), WordCloudAnalyticsExport.figureCaption(
                statement: statement, result: result, lens: .allTerms, lensLabel: "All terms", hiddenByHand: 0, coverage: nil,
                searchCut: cut, drawnTerms: 1, offeredTerms: 1, ranking: ranking, host: host))
        }
        let inAFile = "Counts the 968 documents among the first 1,000 of the saved search’s 6,987 results."
        #expect(files(ranking).caveats.contains(inAFile))
        #expect(files(ranking).caption.hasPrefix("968 documents · \(inAFile.dropLast()) · "), "\(files(ranking).caption)")
        #expect(files(nil).caveats.contains("Counts the first 1,000 of the saved search’s 6,987 results."))
    }

    /// Row L176 (the owner's answer 837). A picture of a scope's nouns had the caption of a picture of all its words, one of
    /// Sentiment gave no reason for its two colors, and a table called every lens a "word list".
    @Test("A saved cloud names its lens, the colors of Sentiment, the words hidden by hand, and who picked the words out")
    func aSavedCloudNamesItsLens() {
        let english = Locale(identifier: "en_US"), host = AnalyticsProvenance.Host(appVersion: "1.1.1", locale: english)
        let volumes = AnalyticsProvenance.IndexedVolumes(
            indexedVolumeIds: ["frus1961-63v14"],
            catalog: AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: ["frus1961-63v14"], listing: nil))
        func files(_ lens: WordCloudLens, _ label: String, hidden: Int = 0, ranking: KeynessCloud.Ranking? = nil)
            -> (caveats: [String], caption: String) {
            let result = WordCloudResult(terms: [], documentCount: 963, totalTokenCount: 289_810, lens: lens,
                                         languageAnalysis: .fullyWorking)
            let statement = WordCloudAnalyticsExport.provenance(
                title: "Berlin", result: result, lens: lens, lensLabel: label, coverage: nil, tuning: .standard,
                excludeBoilerplate: true, hiddenByHand: hidden, globalStops: 0, lensStops: 0, ranking: ranking,
                indexedVolumes: volumes, locale: english)
            return (statement.extraCaveats, WordCloudAnalyticsExport.figureCaption(
                statement: statement, result: result, lens: lens, lensLabel: label, hiddenByHand: hidden, coverage: nil,
                drawnTerms: 140, offeredTerms: 1_000, ranking: ranking, host: host))
        }
        #expect(files(.topics, "Topics (nouns)", hidden: 3).caption.hasPrefix(
            "963 documents · Topics (nouns) · 3 words hidden by hand · 140 of 1,000 terms drawn · sized by frequency · "))
        #expect(files(.sentiment, "Sentiment", hidden: 1).caption.hasPrefix(
            "963 documents · Sentiment: positive words in green, negative in red · 1 word hidden by hand · 140 of 1,000 terms drawn · "))
        let plain = files(.allTerms, "All terms")
        #expect(plain.caption.hasPrefix("963 documents · 140 of 1,000 terms drawn · sized by frequency · "), "\(plain.caption)")
        #expect(!plain.caveats.contains { $0.hasPrefix("Kind of word:") }, "\(plain.caveats)")
        #expect(files(.allTerms, "All terms", ranking: ExportedCSVTests.distinctive([])).caption.contains(
            " · sized by how clearly each word stands out against the whole FRUS series · "))

        let analysis = " the device’s language analysis picked "
        let kinds: [WordCloudLens: String] = [
            .topics: "only nouns, as\(analysis)them out.", .actions: "only verbs, as\(analysis)them out.",
            .descriptors: "only adjectives, as\(analysis)them out.", .people: "only the names of people that\(analysis)out.",
            .places: "only the names of places that\(analysis)out.", .organizations: "only the names of organizations that\(analysis)out.",
            .concepts: "only words on FRUS Explorer’s own list of concepts, such as “sovereignty” and “deterrence.”",
            .sentiment: "only words on FRUS Explorer’s own lists of positive and negative words, such as “peace” and “war.”",
        ]
        for lens in WordCloudLens.allCases where lens != .allTerms {
            #expect(files(lens, "L").caveats.last == kinds[lens].map { "Kind of word: " + $0 }, "\(lens)")
        }
        // A Distinctive table has no share column, so it gives the two totals its scores come from.
        let ranked = files(.allTerms, "All terms", hidden: 2, ranking: ExportedCSVTests.distinctive([])).caveats
        #expect(ranked.first == "Population: these counts cover the 963 documents in this scope, with their headings, source notes, and "
            + "footnotes. The 963 documents hold 289,810 words, counted after the filters below. The whole series holds 94,682,065, "
            + "counted the same way.")
        #expect(ranked.contains("Hidden words: 2 words were hidden by hand in this cloud and are absent from this export. They were "
            + "counted before being hidden, so they remain in the total above."))
        #expect(!ranked.contains { $0.contains("denominator") || $0.contains("share column") }, "\(ranked)")
    }

    /// Guards the default: every dashboard chart IS date-based and must keep both disclosures.
    @Test("A dating export still carries both date disclosures")
    func datingKeepsDateClaims() {
        var dated = cloudProvenance()
        dated.appliesDocumentDating = true
        dated.yearRange = 1945...1949
        let lines = dated.csvPreambleLines
        #expect(lines.contains { $0.contains("editor-annotated date") })
        #expect(lines.contains { $0.contains("Year range") && $0.contains("1945") })
    }

    /// Hand-hidden words are the user's own editorial judgement; a reader cannot infer them from
    /// anything else in the file, so the caveat has to survive into the preamble verbatim.
    @Test("View-supplied caveats reach the preamble")
    func caveatsReachPreamble() {
        let lines = cloudProvenance(caveats: ["Hidden words: 3 word(s) were hidden by hand in this cloud and are absent from this export."]).csvPreambleLines
        #expect(lines.contains { $0.contains("Hidden words: 3") })
    }

    /// The share column carries the denominator a picture cannot: a word's size is relative to the
    /// other words and says nothing about how much of the scope it accounts for.
    @Test("The term table ranks, counts, and shares against the token total")
    func tableShape() {
        let table = AnalyticsChartTables.wordCloudTable(
            title: "Berlin Crisis",
            terms: [(term: "berlin", count: 250), (term: "soviet", count: 125)],
            totalTokens: 1000)
        #expect(table.columns.count == 4)
        // #1483: the cloud's own key, not Corpus Analytics' "Occurrences (every form)".
        #expect(table.columns[2] == "Occurrences")
        #expect(table.columns.last?.contains("%") == true)
        #expect(table.rows[0].cells == ["1", "berlin", "250", "25"])
        #expect(table.rows[1].cells == ["2", "soviet", "125", "12.5"])
    }

    /// With no token total there is nothing honest to divide by, so the column is dropped rather
    /// than filled with zeros or a division by zero.
    @Test("An unknown token total drops the share column entirely")
    func tableWithoutDenominator() {
        let table = AnalyticsChartTables.wordCloudTable(
            title: "Berlin Crisis",
            terms: [(term: "berlin", count: 250)],
            totalTokens: 0)
        #expect(table.columns.count == 3)
        #expect(!table.columns.contains { $0.contains("%") })
        #expect(table.rows[0].cells == ["1", "berlin", "250"])
    }

    /// A term containing a comma or a quote must survive into the CSV as one field.
    @Test("Term text is CSV-escaped, not concatenated into neighbouring columns")
    func termEscaping() {
        let csv = AnalyticsChartTables.wordCloudTable(
            title: "T", terms: [(term: "a,b\"c", count: 1)], totalTokens: 0).csv
        #expect(csv.contains("\"a,b\"\"c\""))
    }

    /// The tuning line in the owner's wording (row 1.1's copy pass, answer 395): an occurrence threshold of one leaves
    /// nothing out and goes unnamed, a higher one is named, and plurals are counted with their singulars or apart.
    @Test("The tuning line names a threshold only where it leaves something out, and how plurals were counted")
    func tuningLine() {
        let english = Locale(identifier: "en_US")
        #expect(WordCloudAnalyticsExport.tuningCaveat(.standard, locale: english)
                == "Tuning: words shorter than 3 characters are left out, and plurals are counted with their singulars.")
        #expect(WordCloudAnalyticsExport.tuningCaveat(WordCloudTuning(foldPlurals: false), locale: english)
                == "Tuning: words shorter than 3 characters are left out, and plurals are counted apart from their singulars.")
        #expect(WordCloudAnalyticsExport.tuningCaveat(WordCloudTuning(minimumCount: 5), locale: english)
                == "Tuning: words shorter than 3 characters and words occurring fewer than 5 times are left out, and plurals "
                + "are counted with their singulars.")
        #expect(WordCloudAnalyticsExport.tuningCaveat(WordCloudTuning(minimumLength: 2, minimumCount: 1_500,
                                                                      foldPlurals: false), locale: english)
                == "Tuning: words shorter than 2 characters and words occurring fewer than 1,500 times are left out, and "
                + "plurals are counted apart from their singulars.")
    }
}
