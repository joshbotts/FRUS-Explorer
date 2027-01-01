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
@testable import FRUSExplorer

// MARK: - ArchivalCopyRulesTests

/// The copy rules for strings derived from the design handoff (#838).
///
/// The archival surfaces were drawn before they were written, and the mocks carry four
/// conventions that are correct *in a design file* and wrong in a shipped string: the ●/○
/// measured-versus-illustrative marks, GitHub issue numbers, artboard ids, and British
/// spellings. Each of the four appears in copy the handoff itself calls final, so "remember not
/// to" is not a control — three of the four would read as ordinary prose to a reviewer who had
/// not seen the mocks.
///
/// This suite is that control. It reads the shipped sources rather than a copy of the strings,
/// so a new violation fails on the commit that introduces it.
///
/// Version history:
///   1.0 — Session 2026-08-11: #838
///   1.1 — Build-43 content pass: the en-US sweep fixed shipped British spellings far outside
///         the archival family (graph popovers, concordance/collocates, the semantic map's
///         export and lens copy, chronology, person analytics, series dashboards), so those
///         files join `sources` and the banned list gains `analyse`/`catalogu` — otherwise the
///         sweep holds only until the next edit reintroduces one
///   1.2 — 2026-09-13: `CentralFilesClassifier.swift` joins `sources`, because the pre-1906 section's
///         state sentences and serial captions moved there out of the two Source Explorer views
///   1.3 — 2026-09-24: `ChronologyViewModel.swift` joins `sources`, because #1387 moved the
///         Chronology overflow chip's headline, breakdown and VoiceOver label there out of
///         `ChronologyView.swift`
///   1.4 — 2026-09-25: `ArchivalCounts.swift` joins `sources`, because #1374 and its review moved
///         the ranking caption, the umbrella caveat and the gloss's "and N others" there; and the
///         page-disclosure test reads the umbrella caveat's call rather than its key
///   1.5 — 2026-10-25: FRUS Explorer Light's S17b moved the method appendix, the coverage sentences and
///         the Research rows' change lines into FRUSCoreKit, so `sources` names the kit's three files
///         (`../FRUSCoreKit/…`) where it named the appendix's and the engagement service's
///   1.6 — 2026-11-10: FRUS Explorer Light's S22b moved the classifier into FRUSCoreKit, and the unprinted
///         pointers' row and footer copy with `UnprintedPointer` out of `SourceExplorerView.swift` into the
///         kit's `SourceExplorerResolution.swift`, so `sources` names both kit files
///   1.7 — 2026-11-11: FRUS Explorer Light's S22c moved the scans' caveat and the Archival Neighbors basis
///         lines out of `SourceExplorerView.swift` with the panels' rules, into the kit's
///         `SourceExplorerPanels.swift`, so `sources` names it
///   1.8 — 2026-11-11: FRUS Explorer Light's S24a moved `SeriesAnalyticsExport.swift` into FRUSCoreKit's
///         `Analytics/Export/`, so `sources` names it there
///   1.9 — 2026-11-12: FRUS Explorer Light's S24b moved the Chronology chips' copy, the trajectory picker's
///         labels and the co-mention cap's sentence into FRUSCoreKit (`ChronologyGrouping.swift`,
///         `PersonAnalyticsMath.swift`, `PersonCoMentionNetwork.swift`), so `sources` names those files, and
///         no longer `ChronologyViewModel.swift`, which keeps no copy
///   1.10 — 2026-11-12: FRUS Explorer Light's S24c moved `ArchivalAnalyticsExport.swift`,
///         `ArchivalAnalyticsAxes.swift` and `ArchivalCounts.swift` into FRUSCoreKit (`Analytics/Export/`
///         and `Analytics/Archival/`), so `sources` names them there
///   1.11 — 2026-12-05 (row Copy-1b): Person Analytics' export statement and decade-share caveat moved into
///         FRUSCoreKit's `Analytics/Export/PersonAnalyticsExport.swift`, so `sources` names it
///   1.12 — 2026-12-22 (row L171, the owner's answer 798): what Flows says of a collection with nothing to draw
///   1.13 — 2026-12-30 (row L208, the owner's answer 1071): a repository is drawn by its name, never by its keyword
@Suite("Archival copy rules (#838)")
struct ArchivalCopyRulesTests {

    /// The files whose user-facing strings came out of the design handoff.
    private static let sources = [
        "Analytics/ArchivalAnalyticsView.swift",
        "Analytics/ArchivalNetworkView.swift",
        "Analytics/ArchivalFlowsView.swift",
        "Analytics/ArchivalAllUnitsSheet.swift",
        // S24c: the export's statements, the axes' labels and the count phrases moved into the kit with
        // the archival derivations; the guard follows them.
        "../FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift",
        "../FRUSCoreKit/Analytics/Archival/ArchivalAnalyticsAxes.swift",
        // 1.4, #1374: the ranking caption, the umbrella caveat, the denominator's source-note count
        // and what else a file's number names moved here out of the view, the export and the link.
        "../FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift",
        // The scans header lives here, not in the archival family — and the copy rule is about
        // artboard-derived strings wherever they ship.
        "SourceExplorer/SourceExplorerView.swift",
        "SourceExplorer/MacSourceExplorerView.swift",
        // 1.2: the pre-1906 section's state sentences, the serial labels and their captions moved out of
        // the two twins into the classifier they share. The guard follows the copy, or the move would
        // take those strings out of its reach. S22b (FRUS Explorer Light) moved the classifier into the kit.
        "../FRUSCoreKit/SourceExplorer/CentralFilesClassifier.swift",
        // S22b: the unprinted pointers' rows and footer moved out of SourceExplorerView.swift with
        // `UnprintedPointer`, into the value both views draw from; the guard follows the copy.
        "../FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift",
        // S22c: the scans' caveat and the Archival Neighbors basis lines moved out of SourceExplorerView.swift
        // with the rules the panels read while they draw; the guard follows the copy.
        "../FRUSCoreKit/SourceExplorer/SourceExplorerPanels.swift",
        // #838 item 4: the archival popover copy lives here, not in the Analytics family, and the
        // rule is about artboard-derived strings wherever they ship. Its absence is why `centre`
        // shipped in `archival.info.method.title` while this suite stayed green — the guard was
        // reading every file the copy came from EXCEPT the one the consolidation moved it into.
        "Theme/FRUSTheme.swift",
        // Build-43 en-US sweep (1.1): every file it fixed joins the guard, for the same reason
        // FRUSTheme did — a sweep that does not extend the guard holds only until the next edit.
        "Research/ResearchView.swift",
        // S17b: the update-review sentences of the Research rows moved into the kit with the aggregation.
        "../FRUSCoreKit/Research/ResearchDocumentAggregation.swift",
        "Settings/WordCloudSettingsView.swift",
        "SeriesAnalytics/SourceProvenanceDashboard.swift",
        // S24a: the About-the-Series dashboards' export statements moved into the kit; the guard follows them.
        "../FRUSCoreKit/Analytics/Export/SeriesAnalyticsExport.swift",
        "SeriesAnalytics/SeriesGeographyDashboard.swift",
        "SeriesAnalytics/SeriesProductionDashboard.swift",
        "SeriesAnalytics/TopCollectionsCard.swift",
        "CrossReference/CrossReferenceGraphView.swift",
        "Search/ConcordanceView.swift",
        "Search/CollocationView.swift",
        // S28a (FRUS Explorer Light): the map's export and lens moved into the kit, with the copy of the
        // slice, the poles' refusals and a capture's name out of the view; the guard follows them.
        "../FRUSCoreKit/Semantic/SemanticMapExport.swift",
        "Semantic/Map/SemanticMapSpikeView.swift",
        "../FRUSCoreKit/Semantic/SemanticMapLens.swift",
        "../FRUSCoreKit/Semantic/SemanticMapSlice.swift",
        "../FRUSCoreKit/Semantic/SemanticMapCapture.swift",
        "Analytics/PersonAnalyticsView.swift",
        // Copy-1b: the export's statement and the decade-share caveat moved into the kit; the guard follows them.
        "../FRUSCoreKit/Analytics/Export/PersonAnalyticsExport.swift",
        "Analytics/PersonCoMentionGraphView.swift",
        // S24b: the trajectory picker's labels and the co-mention cap's sentence moved into the kit with the
        // person maths and the network's choice of nodes; the guard follows them.
        "../FRUSCoreKit/Analytics/PersonAnalyticsMath.swift",
        "../FRUSCoreKit/Analytics/PersonCoMentionNetwork.swift",
        "Chronology/ChronologyView.swift",
        // #1387: the overflow chip's copy moved out of ChronologyView.swift into the view model; S24b moved it
        // on into the kit, with the rules that count the chips, and the guard follows it.
        "../FRUSCoreKit/Chronology/ChronologyGrouping.swift",
        // W-13: the coverage statement's prose. It ships in exported Markdown, CSV, and a
        // collection PDF, which is the copy least likely to be re-read and the most likely to be
        // quoted — and until it was listed here nothing checked its spelling at all. Both files
        // were already clean, so enrolling them is a zero-diff guard against the next edit.
        // S17b (FRUS Explorer Light): both moved into FRUSCoreKit with the method appendix, and the
        // coverage statement's prose with them; the guard follows the copy.
        "../FRUSCoreKit/Export/QueryMethodAppendix.swift",
        "../FRUSCoreKit/Models/DocumentEngagement.swift",
        // R-5 P2: the update-review copy — a hub section, the in-document change banner, and the
        // two document-view twins that mount it. All four were clean when enrolled (zero-diff),
        // so this is the guard against the next edit, not a fix.
        "Settings/VolumeUpdateReviewSection.swift",
        "DocumentView/DocumentChangeBanner.swift",
        // R-5 P3: the review sheet and its status sentences.
        "DocumentView/DocumentChangeReviewSheet.swift",
        "DocumentView/HighlightReview.swift",
        // R-5 P3b-3: the re-anchor's outcome sentences.
        "DocumentView/HighlightReanchor.swift",
        "DocumentView/DocumentView.swift",
        "App/MacDocumentView.swift",
    ]

    private static func source(_ relative: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/\(relative)")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// Every `defaultValue:` literal in a file — the text a reader actually sees.
    ///
    /// Scanning the whole file would flag the design notes in the doc comments, which is exactly
    /// where this vocabulary *should* live: the comments explain why a mock said something, and
    /// forbidding it there would delete the reasoning along with the defect.
    private static func shippedStrings(in source: String) -> [String] {
        var results: [String] = []
        var rest = Substring(source)
        while let marker = rest.range(of: "defaultValue: \"") {
            rest = rest[marker.upperBound...]
            var literal = ""
            var escaped = false
            for character in rest {
                if escaped { literal.append(character); escaped = false; continue }
                if character == "\\" { escaped = true; continue }
                if character == "\"" { break }
                literal.append(character)
            }
            results.append(literal)
        }
        return results
    }

    @Test("No measured/illustrative marks reach a shipped string")
    func noProvenanceGlyphs() throws {
        // ● and ○ are the handoff's own number convention and are drawn INSIDE UI labels on
        // every artboard — "241 · 3.0% ○", "463 ●", even inside the packet PDF pages. They mean
        // nothing to a reader.
        for relative in Self.sources {
            for text in Self.shippedStrings(in: try Self.source(relative)) {
                #expect(!text.contains("●") && !text.contains("○"), """
                    \(relative) ships "\(text.prefix(60))…", which carries the handoff's \
                    measured/illustrative mark.
                    """)
            }
        }
    }

    @Test("No issue numbers or artboard ids reach a shipped string")
    func noTrackerReferences() throws {
        // The handoff writes "(#828)" and "(#808)" into captions it marks copy-final, and
        // artboard ids like "(1j)" into list footers. Both are conversation between the design
        // and the tracker, not something a researcher can act on.
        let issue = try Regex(#"\(#\d{2,4}\)"#)
        let artboard = try Regex(#"\(1[a-k]\)"#)
        for relative in Self.sources {
            for text in Self.shippedStrings(in: try Self.source(relative)) {
                #expect(text.firstMatch(of: issue) == nil,
                        "\(relative) ships an issue number: \(text.prefix(80))")
                #expect(text.firstMatch(of: artboard) == nil,
                        "\(relative) ships an artboard id: \(text.prefix(80))")
            }
        }
    }

    @Test("Shipped strings use en-US spellings")
    func enUSSpellings() throws {
        // The app localizes en-US. `Coloured`, `recognises` and `digitised` all appear in
        // handoff copy marked final — and `Coloured` is in the README's own caption text, so it
        // would be copied verbatim by anyone working from the document rather than the mock.
        // Lower-case entries matched CASE-INSENSITIVELY below, rather than a hand-kept list of
        // pairs. The list HAD capitalised variants for some words and not others — "Coloured"
        // and "Neighbours" but only a lower-case "digitised" — so four shipped
        // `defaultValue: "Digitised Scans"` strings walked past it, and adding the files that
        // hold them to `sources` would STILL have left the suite green. A guard whose coverage
        // depends on which capitalisations someone remembered is not a guard.
        // "neighbour" singular was missing while "neighbours" was present, so
        // `ArchivalNetworkView`'s "neighbourhood" walked past — the same
        // which-variant-did-someone-remember failure the paragraph above describes, one word later.
        // Matching the stem covers the plural, the possessive and the compound at once.
        let banned = ["coloured", "recognises", "recognise", "digitised", "digitise",
                      "organise", "organised", "neighbour", "behaviour", "centre",
                      "colour", "analyse", "catalogu"]
        for relative in Self.sources {
            for text in Self.shippedStrings(in: try Self.source(relative)) {
                let lowered = text.lowercased()
                for word in banned {
                    #expect(!lowered.contains(word), """
                        \(relative) ships "\(word)" in: \(text.prefix(80))
                        """)
                }
            }
        }
    }

    @Test("The relabel reached every control, and no surface still says the old words")
    func controlsUsePlainLabels() throws {
        let view = try Self.source("Analytics/ArchivalAnalyticsView.swift")
        let shipped = Self.shippedStrings(in: view)
        #expect(shipped.contains("Show"), "the unit control's caption")
        #expect(shipped.contains("Count by"), "the weight control's caption")
        #expect(shipped.contains("Era"), "the band control's caption")
        // The old captions were the terms of art. They may still appear in explanatory prose —
        // that is the point of moving them into the popover — but not as a control's label.
        #expect(!shipped.contains("Units"))
        #expect(!shipped.contains("Weight"))
        // Scoped to the CONTROL's own key. "Coverage era" survives as a chart axis name under
        // `archival.library.bands.axis`, which is correct and must not be swept up: an axis
        // names a dimension, a chip names a thing the reader changes.
        for key in ["archival.filter.era", "archival.filter.units", "archival.filter.weight"] {
            let pattern = "\"" + key + "\", defaultValue: \"Coverage era\""
            #expect(!view.contains(pattern), "\(key) still carries the old term of art")
        }
        #expect(view.contains("\"archival.filter.era\", defaultValue: \"Era\""))
        #expect(view.contains("\"archival.library.bands.axis\","), """
            The Your Library axis must keep its OWN key: one key carrying two default values \
            means translating either silently rewrites the other.
            """)
    }

    @Test("The page keeps the disclosures that change with the controls")
    func conditionalCaveatsStayOnThePage() throws {
        // The ⓘ consolidation moved the standing method statement into the popover. The
        // conditional disclosures had to stay: they describe the chart on screen right now, and
        // a reader who never opens a popover must still be told that the largest bar is missing.
        let view = try Self.source("Analytics/ArchivalAnalyticsView.swift")
        #expect(view.contains("collectionsConditionalCaveats("))
        // The sentence is `ArchivalCounts.umbrellaCaveat` since #1374's review, round 1, so a test
        // can drive it; the view must still be the one that shows it.
        #expect(view.contains("ArchivalCounts.umbrellaCaveat("),
                "what the umbrella filter withheld is a property of THIS view and stays on it")
        #expect(view.contains("archival.caveats.noUsageIndex"),
                "a failed artifact load must be said on the page, not hidden behind a button")
        #expect(view.contains("archival.caveats.pointer"),
                "the page must point at where the method statement went")
        // And the popover must actually have absorbed it.
        let theme = try Self.source("../FRUSExplorer/Theme/FRUSTheme.swift")
        #expect(theme.contains("archival.info.method.detail"))
        #expect(theme.contains("not read from an archive\u{2019}s catalog"), """
            The parsed-not-catalogued claim is the load-bearing sentence of the whole surface. \
            Removing it from the page without it landing in the popover would delete it.
            """)
    }

    // MARK: - The two ratified exceptions (#838 items 2 and 4)

    /// Flows keeps a two-sentence on-page intro, against the handoff's one-line rule.
    ///
    /// Ratified rather than conformed, because the misreading it prevents — that a ribbon shows a
    /// relationship between archives, when it shows where an editor sent a reader — happens before
    /// a reader has any reason to open a popover. This test exists so that a later "make every mode
    /// conform" pass has to change the decision rather than quietly delete the sentences: without
    /// it, the intro is exactly the kind of on-page prose such a pass is meant to remove.
    @Test("Flows keeps its ratified two-sentence intro")
    func flowsKeepsItsRatifiedTwoSentenceIntro() throws {
        let flows = try Self.source("Analytics/ArchivalFlowsView.swift")
        #expect(flows.contains("archival.flows.intro"),
                "the printed-layer intro is the ratified exception; it may not be dropped silently")
        #expect(flows.contains("archival.flows.intro.unprinted"),
                "the unprinted layer needs its own intro — \"unprinted material\" is undefined without it")
        // Two sentences, not one: the count IS the exception, so a quiet trim to one line must fail.
        for key in ["archival.flows.intro", "archival.flows.intro.unprinted"] {
            let value = try #require(Self.defaultValue(forKey: key, in: flows),
                                     "\(key) has no defaultValue to read")
            #expect(value.filter { $0 == "." }.count >= 2, """
                \(key) is down to one sentence. The ratified exception is TWO — one saying what \
                the editors did, one saying what the totals therefore mean. If this was a \
                deliberate change, change the ratification in `ArchivalFlowsView.intro` too.
                """)
        }
    }

    /// A collection with nothing to draw says which way nothing runs, in the words of the layer the reader chose (the owner's
    /// answer 798). One sentence served both layers and both directions: it said that no cross-reference ran, of a layer
    /// that counts none, and that the references' style "postdates 1945".
    @Test("Each layer and each direction with nothing to draw has a sentence of its own")
    func nothingToDrawSaysWhichWay() {
        func sentence(_ layer: ArchivalFlowLayer, _ direction: ArchivalFlowDirection, _ focus: String,
                      onFile: Bool = false) -> String {
            ArchivalFlowsView.noFlowsSentence(layer: layer, direction: direction, focus: focus, onFile: onFile)
        }
        // Four real ones in the file made at index version 81.
        #expect(sentence(.betweenPrinted, .outgoing, "Henry Kissinger Papers")
            == "No reference runs from Henry Kissinger Papers to another collection.")
        #expect(sentence(.betweenPrinted, .incoming, "Fred Ikle Files")
            == "No reference runs from another collection to Fred Ikle Files.")
        #expect(sentence(.toUnprinted, .outgoing, "President’s Daily Diary")
            == "No footnote on a document from President’s Daily Diary names unprinted material in another collection.")
        #expect(sentence(.toUnprinted, .incoming, "Taylor Papers")
            == "No footnote on a document from another collection names unprinted material in Taylor Papers.")
        // Between collections and central files the focus is either (row L208, the owner's answer 1013). Four real ones again.
        #expect(sentence(.betweenCollectionsAndFiles, .outgoing, "S/S–NSC Files, Lot 66 D 148")
            == "No reference runs from S/S–NSC Files, Lot 66 D 148 to a central file.")
        #expect(sentence(.betweenCollectionsAndFiles, .incoming, "National Security Affairs")
            == "No reference runs from a central file to National Security Affairs.")
        #expect(sentence(.betweenCollectionsAndFiles, .outgoing, "860H.01", onFile: true)
            == "No reference runs from 860H.01 to a collection.")
        #expect(sentence(.betweenCollectionsAndFiles, .incoming, "762A.5", onFile: true)
            == "No reference runs from a collection to 762A.5.")
        // A name that ends in an abbreviation's period keeps it inside the sentence, and lends it to the sentence's end.
        let papers = "Papers of Arthur Schlesinger, Jr."
        #expect(sentence(.betweenPrinted, .outgoing, papers) == "No reference runs from Papers of Arthur Schlesinger, Jr. to another collection.")
        #expect(sentence(.betweenPrinted, .incoming, papers) == "No reference runs from another collection to Papers of Arthur Schlesinger, Jr.")
    }

    /// `Count by` is a Menu chip, never a segmented control.
    ///
    /// The handoff drew three segments at iPad width; the third label ("Unprinted pointers") does
    /// not fit an iPhone segment, and every shortening of it loses half the distinction #784 draws.
    /// A `Picker` with `.segmented` style anywhere in the filter row would reintroduce that.
    @Test("Count by is a Menu chip, not a segmented control")
    func countByIsAMenuChipNotASegmentedControl() throws {
        let view = try Self.source("Analytics/ArchivalAnalyticsView.swift")
        #expect(view.contains("archival.filter.weight"), "fixture guard: the control must exist")
        // The weight control is a Menu chip: its label is `chipLabel`, the same as every sibling
        // filter. A first version of this test forbade `.pickerStyle(.segmented)` ANYWHERE in the
        // file and failed — correctly, because the four-segment MODE picker is segmented and is
        // meant to be. Scoping matters: the claim is about this control, not about the file.
        // Matched as a CALL, not through a character window. A 700-character window failed here
        // because a long explanatory comment sits between the `Picker` and its `chipLabel` — the
        // documented hazard of raw-text windows: they measure prose, not code.
        #expect(view.contains(#"caption: String(localized: "archival.filter.weight""#),
                "Count by must render through chipLabel — i.e. as a Menu chip, not a segment")
        // The only segmented picker permitted here is the mode picker, and even that falls back to
        // `.menu` on a compact width — which is the app's own precedent for the ratified decision.
        let segmented = view.components(separatedBy: ".pickerStyle(.segmented)").count - 1
        let modeSegmented = view.components(separatedBy: "modePicker.pickerStyle(.segmented)").count - 1
        #expect(segmented == modeSegmented, """
            A segmented picker other than the mode picker is back in the archival filters. \
            "Unprinted pointers" does not fit an iPhone-width segment, and #838 item 4 ratified \
            Menu chips + ViewThatFits precisely so the long label never has to.
            """)
        #expect(view.contains("modePicker.pickerStyle(.menu)"),
                "the mode picker's own compact fallback is the precedent this decision rests on")
        #expect(view.contains("ViewThatFits(in: .horizontal)"),
                "the row must still fall back to a stack rather than truncating on a narrow width")
    }

    /// The owner's answer 1071. The authority is built on a keyword for each repository, and two aren't names: "Nixon" stood for
    /// the Nixon Library in every list, block, label and saved table here, and "Naval Historical" for the Naval Historical Center.
    @Test("Archival Analytics names a repository in full: its keyword is read only to group, to color and to ask the index")
    func aRepositoryIsNamedInFull() throws {
        // Each file that reads a `repository`, and how many times. A block of Flows (`endpoint.repository`) has the name already, and its
        // view asks `holderUnderLabel` since row L209, which doesn't repeat a name that the block's label has.
        let expected = [
            "../FRUSCoreKit/Analytics/Archival/ArchivalAnalyticsAxes.swift": 2,    // the kind of holder, which has a color
            "../FRUSCoreKit/Analytics/Archival/ArchivalLibraryProfile.swift": 2,   // the index's own column, not a record's
            "../FRUSCoreKit/Analytics/Archival/ArchivalFlowsData.swift": 2,        // a block's
            "Analytics/ArchivalFlowsView.swift": 0,
            "Analytics/ArchivalAnalyticsView.swift": 1,                            // the query for a collection's documents
            "../FRUSCoreKit/Analytics/Archival/ArchivalCollectionsData.swift": 0,
            "../FRUSCoreKit/Analytics/Archival/ArchivalNetworkData.swift": 0,
            "../FRUSCoreKit/Analytics/Archival/ArchivalCounts.swift": 0,
            "../FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift": 0,
            "Analytics/ArchivalNetworkView.swift": 0,
            "Analytics/ArchivalAllUnitsSheet.swift": 0,
            "SeriesAnalytics/TopCollectionsCard.swift": 0,
        ]
        let read = try Regex(#"\.repository(?![A-Za-z])"#)
        for (file, count) in expected {
            let lines = try Self.source(file).components(separatedBy: "\n")
                .filter { $0.contains(".repository") && !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//")
                    && $0.firstMatch(of: read) != nil }
            #expect(lines.count == count, """
                \(file) reads `repository` \(lines.count) times, not \(count). Text a reader sees takes `repositoryName`, and a \
                list that is searched `isFound(by:)`: \(lines.map { $0.trimmingCharacters(in: .whitespaces) })
                """)
        }
    }

    /// Archival Analytics has three lists to choose from: a collection for the Network, a collection for Flows, and a collection or a
    /// central file for Flows. The last said so when a search found nothing, and the other two were blank (row L209, from L208).
    @Test("Each list to choose from says so when a search finds nothing in it")
    func anEmptiedListSaysSo() throws {
        for (file, lists) in ["Analytics/ArchivalNetworkView.swift": 1, "Analytics/ArchivalFlowsView.swift": 2] {
            let source = try Self.source(file)
            #expect(source.components(separatedBy: ".searchable(text: $searchText,").count - 1 == lists, "\(file)")
            #expect(source.components(separatedBy: "ContentUnavailableView.search(text: searchText)").count - 1 == lists, "\(file)")
        }
    }

    /// A list to choose a focus from kept what was searched for last, so it opened on a few lines of itself (row L214, the owner's answer
    /// 1104). Each button that opens one clears it first.
    @Test("The lists to choose a focus from open whole, whatever was searched for last")
    func aFocusListOpensWhole() throws {
        for file in ["Analytics/ArchivalNetworkView.swift", "Analytics/ArchivalFlowsView.swift"] {
            let lines = try Self.source(file).components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            let opened = lines.indices.filter { lines[$0] == "isChoosingFocus = true" }
            #expect(opened.count == 1, "\(file)")
            for at in opened { #expect(lines[at - 1].hasPrefix(#"searchText = """#), "\(file):\(at + 1) opens the list on the last search") }
        }
    }

    /// The pairs between collections had each name on one line, cut where it was long, with nothing to say who holds it: *National Security
    /// Files* is the Kennedy Library's, and *National Security File* the Johnson Library's (row L214, the owner's answer 1104).
    @Test("Flows' pairs are drawn one way on every layer, with who holds a collection")
    func pairsAreDrawnOneWay() throws {
        let view = try Self.source("Analytics/ArchivalFlowsView.swift")
        let card = try #require(view.range(of: "private func corpusWideCard("))
        let body = view[card.lowerBound...].components(separatedBy: "\n    }\n")[0]
        #expect(body.components(separatedBy: "pairsCard(data, title:").count - 1 == ArchivalFlowLayer.allCases.count, "\(body)")
        #expect(view.components(separatedBy: "data.topPairs.enumerated()").count - 1 == 1, "one list draws them")
        #expect(view.contains("(areFiles ? nil : endpoint.holderUnderLabel)") && view.contains("if !areFiles { FlowHolderDot("))
        #expect(view.contains("then: [pair.source.spokenName, pair.target.spokenName]))"), "VoiceOver says who holds each, as the page does")
        #expect(view.contains(".accessibilityLabel(endpoint.spokenName)"), "and so it does on a block of the diagram")
    }

    /// Six controls took a row each on an iPad held upright, and the chart began a third of the way down (row L214, the owner's answer 1104).
    @Test("The ranking's six controls have a row, then two rows of three, then a column")
    func theControlsHaveTwoRows() throws {
        let view = try Self.source("Analytics/ArchivalAnalyticsView.swift")
        let row = try #require(view.range(of: "private var filterRow: some View {"))
        let body = view[row.lowerBound...].components(separatedBy: "\n    }\n")[0]
        #expect(body.components(separatedBy: "scopeControls; eraChip").count - 1 == 3 && body.components(separatedBy: "rankingChips").count - 1 == 3)
        #expect(body.contains("HStack(spacing: 8) { scopeControls; eraChip }\n                HStack(spacing: 8) { rankingChips }"))
    }

    /// The `defaultValue:` of a `String(localized:)` whose key is `key`, or `nil`.
    private static func defaultValue(forKey key: String, in source: String) -> String? {
        guard let keyRange = source.range(of: "\"\(key)\"") else { return nil }
        let rest = source[keyRange.upperBound...]
        guard let marker = rest.range(of: "defaultValue: \"") else { return nil }
        let after = rest[marker.upperBound...]
        guard let close = after.firstIndex(of: "\"") else { return nil }
        return String(after[..<close])
    }
}
