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

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - SemanticScoreCopyTests

/// The score's percentage and the words a row's accessibility value says (#1577 lane 3).
///
/// Version history:
///   1.0 — #1577 lane 3: initial implementation
///   1.1 — 2026-11-24: FRUS Explorer Light's S27a — moved here from `UITestMeaningSeederTests.swift` with
///         ``SemanticScoreCopy``, which is FRUSCoreKit's, and its chip's words; the views' wiring is the app's
///   1.2 — row L172 (the owner's answer 744): what the percentage means, where a list says it, and the two ranges taken again
///         from the questions they were read from
@Suite("The semantic score, as a percentage and in words")
struct SemanticScoreCopyTests {

    @Test("The percentage is the score clamped to 0…1 and rounded")
    func percent() {
        #expect(SemanticScoreCopy.percent(for: 1) == 100)
        #expect(SemanticScoreCopy.percent(for: 0.6484375) == 65)
        #expect(SemanticScoreCopy.percent(for: 0.609375) == 61)
        #expect(SemanticScoreCopy.percent(for: 0.004) == 0)
        #expect(SemanticScoreCopy.percent(for: 0.005) == 1)
        #expect(SemanticScoreCopy.percent(for: -0.3) == 0)
        #expect(SemanticScoreCopy.percent(for: 1.2) == 100)
    }

    @Test("The accessibility value says the chip's figure in words")
    func accessibilityValue() {
        #expect(SemanticScoreCopy.accessibilityValue(for: 0.6484375) == "Semantic match 65 percent")
        #expect(SemanticScoreCopy.accessibilityValue(for: 1) == "Semantic match 100 percent")
        #expect(SemanticScoreCopy.accessibilityValue(for: -1) == "Semantic match 0 percent")
    }

    @Test("The chip's words give the figure the accessibility value says")
    func chipLabel() {
        #expect(SemanticScoreCopy.chipLabel(for: 0.6484375) == "Semantic match · 65%")
        for score in [0.6484375, 0.609375, 0.005, -0.3, 1.2] {
            #expect(SemanticScoreCopy.chipLabel(for: score) == "Semantic match · \(SemanticScoreCopy.percent(for: score))%",
                    "the chip no longer draws the figure the accessibility value says")
        }
    }

    // MARK: - What the percentage means (row L172)

    private static let meaning = "The percentage is how close a match’s meaning is to your question, not a probability."
    private static let ranges = "The best match is usually 50% to 70% if the series covers your subject, and 20% to 40% if it doesn’t."

    @Test("The percentage is explained in the owner's words, without the ranges where the question ranked a set")
    func explanation() {
        #expect(SemanticScoreCopy.explanation(insideASet: false) == Self.meaning + " " + Self.ranges)
        #expect(SemanticScoreCopy.explanation(insideASet: true) == Self.meaning)
    }

    @Test("A list says it over rows a question ranked, on the first page, and nowhere else")
    func listNote() {
        func note(inMeaningMode: Bool = true, _ route: ExecutedSearchRoute, page: Int = 0, rankedWithin: Int? = nil,
                  showsAPercentage: Bool = true) -> String? {
            SemanticScoreCopy.listNote(inMeaningMode: inMeaningMode, route: route, page: page, rankedWithin: rankedWithin,
                                       showsAPercentage: showsAPercentage)
        }
        #expect(note(.meaning) == Self.meaning + " " + Self.ranges)
        // Inside a working corpus or a History scope, and over a list held on screen: the set may not hold the subject.
        #expect(note(.meaning, rankedWithin: 1_204) == Self.meaning)
        #expect(note(.rankedByMeaning(unranked: 3), rankedWithin: 212) == Self.meaning)
        #expect(note(.rankedByMeaning(unranked: 0)) == Self.meaning)
        // The second page on; and a ranking none of whose rows could be scored.
        #expect(note(.meaning, page: 1) == nil)
        #expect(note(.rankedByMeaning(unranked: 40), showsAPercentage: false) == nil)
        // A keyword list held for a question, before the question has run; and words looked for in a held Meaning list.
        #expect(note(.keywords) == nil)
        #expect(note(inMeaningMode: false, .wordsInMatches(base: 100)) == nil)
        #expect(note(inMeaningMode: false, .meaning) == nil)
        #expect(note(.wordsInMatches(base: 100)) == nil)
    }

    @Test("Whether a row has a percentage is asked only where the answer matters")
    func theRowsAreReadLast() {
        var asked = 0
        func rows() -> Bool { asked += 1; return true }
        _ = SemanticScoreCopy.listNote(inMeaningMode: false, route: .meaning, page: 0, rankedWithin: nil,
                                       showsAPercentage: rows())
        _ = SemanticScoreCopy.listNote(inMeaningMode: true, route: .keywords, page: 0, rankedWithin: nil,
                                       showsAPercentage: rows())
        _ = SemanticScoreCopy.listNote(inMeaningMode: true, route: .meaning, page: 2, rankedWithin: nil,
                                       showsAPercentage: rows())
        #expect(asked == 0, "the Mac's keyword list, of up to 15,000 rows, is read at every redraw for a line it never shows")
    }

    @Test("The caption under an empty keyword search says it after how the matches are ranked")
    func theFallbacksCaption() {
        let ranked = "Ranked by meaning, not keywords, across the whole series, so your exact words may not appear."
        #expect(SemanticFallbackCopy.caption(unscored: 0, unscoredVolumes: 0, downloadingVolumes: 0, filtersActive: false)
                == [ranked, Self.meaning, Self.ranges].joined(separator: " "))
        let whole = SemanticFallbackCopy.caption(unscored: 12, unscoredVolumes: 3, downloadingVolumes: 0, filtersActive: true)
        #expect(whole.hasPrefix([ranked, Self.meaning, Self.ranges, "Your filters aren’t applied here.",
                                 "The app couldn’t rank 12 possible matches in 3 volumes."].joined(separator: " ")), "\(whole)")
    }

    /// The two ranges, taken again: `Planning/semantic-vectors/eg2-b4-move-2026-10-15/calibration.json` has the best match of
    /// each question by the shipped model, and the bundled index the offset that turns it into the app's percentage.
    ///
    /// The file sorts the questions by who wrote them. The 45 topical ones are the series', the 20 null ones are not, and of
    /// the 25 the owner wrote one, "aliens", is the control: a subject the series doesn't have.
    @Test("The two ranges hold most of the questions they were read from, through the offset the build ships")
    func theRangesAreTheCalibrations() throws {
        struct Calibration: Decodable {
            struct Question: Decodable { let text: String; let top10: [Double] }
            struct Model: Decodable { let owner, topical, null: [Question] }
            let eg2: Model
        }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let model = try JSONDecoder().decode(Calibration.self, from: Data(contentsOf: root.appendingPathComponent(
            "Planning/semantic-vectors/eg2-b4-move-2026-10-15/calibration.json"))).eg2
        let index = try JSONDecoder().decode(SemanticVectorsArtifacts.Index.self, from: Data(contentsOf: root
            .appendingPathComponent("FRUSExplorer/Resources/semantic-vectors-index.json")))
        func percentages(_ questions: [Calibration.Question]) throws -> [Int] {
            try questions.map { question in
                SemanticScoreCopy.percent(for: index.retrieval.calibratedQueryScore(try #require(question.top10.first)))
            }
        }
        let isControl = { (question: Calibration.Question) in question.text.localizedCaseInsensitiveContains("aliens") }
        let covered = try percentages(model.owner.filter { !isControl($0) } + model.topical)
        let notCovered = try percentages(model.null + model.owner.filter(isControl))
        #expect(covered.count == 69 && notCovered.count == 21)

        // The figures the doc comment gives.
        #expect(covered.min() == 47 && covered.max() == 74, "\(covered.sorted())")
        #expect(covered.filter { (50...70).contains($0) }.count == 59)
        #expect(notCovered.min() == 21 && notCovered.max() == 52, "\(notCovered.sorted())")
        #expect(notCovered.filter { (20...40).contains($0) }.count == 19)
    }

    #if !SWIFT_PACKAGE
    // They read the app's views.
    @Test("Each platform's list says it first, as text no click selects, and so do the matches that are all past the library")
    func theListsSayIt() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        func squeezed(_ path: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8).split(separator: "\n")
                .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined().filter { !$0.isWhitespace }
        }
        // After the rows over the results, where those scroll with them (row L200).
        #expect(try squeezed("FRUSExplorer/Search/SearchView.swift")
            .contains("List{#ifos(iOS)ifrowsScroll{movingRows}#endififletnote=vm.scoreNote{SemanticScoreNote(text:note)}resultRows"))
        #expect(try squeezed("FRUSExplorer/App/SearchSheet.swift")
            .contains("List(selection:$selectedResultId){ifletnote=searchVM.scoreNote{SemanticScoreNote(text:note)"
                      + ".listRowInsets(EdgeInsets(top:10,leading:16,bottom:10,trailing:16))"
                      + ".listRowSeparator(.visible,edges:.bottom).selectionDisabled()}"))
        #expect(try squeezed("FRUSExplorer/Search/SemanticMeaningModeViews.swift")
            .contains("SemanticScoreNote(text:SemanticScoreCopy.explanation(insideASet:disclosure?.rankedWithin!=nil))"
                      + "Text(Self.beyondHeader(count:beyondHits.count))"))
        // The two view models ask the same rule of the same state.
        let rule = "SemanticScoreCopy.listNote(inMeaningMode:searchMode==.meaning,route:executedRoute,page:currentPage,"
            + "rankedWithin:semanticDisclosure?.rankedWithin,"
            + "showsAPercentage:!beyondLibraryHits.isEmpty||pagedResults.contains{$0.semanticScore!=nil})"
        #expect(try squeezed("FRUSExplorer/Search/SearchViewModel.swift").contains(rule))
        #expect(try squeezed("FRUSExplorer/App/MacSearchViewModel.swift").contains(rule))
    }

    @Test("The iPhone's result row gives its score as its accessibility value, and the chip draws the same figure")
    func theRowSaysItsScore() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        let view = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/Search/SearchView.swift"), encoding: .utf8)
        let squeezed = view.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined().filter { !$0.isWhitespace }
        // Since #1684 the label is the row as drawn, not the heading alone; the value still follows it.
        #expect(squeezed.contains(
            ".accessibilityLabel(SearchResultAccessibility.label(for:result,tags:chips))"
            + ".accessibilityValue(result.semanticScore.map(SemanticScoreCopy.accessibilityValue(for:))??\"\")"),
                "the row's value does not follow its label, or is not the score's words")
        let chip = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/Search/SemanticSearchSharedViews.swift"),
                              encoding: .utf8)
        // Since FRUS Explorer Light's S27a the chip draws FRUSCoreKit's words for the score, whose figure is the one the
        // accessibility value says.
        #expect(chip.contains("Text(SemanticScoreCopy.chipLabel(for: score))"),
                "the chip no longer draws the score's words")
    }
    #endif
}
