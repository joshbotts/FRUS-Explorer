// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - RailHighlightsTests

/// The Research rail's list of a document's highlights (row L216).
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): the order of the page, and what VoiceOver says of a section's header
@Suite("The rail's highlights (L216)")
@MainActor
struct RailHighlightsTests {

    /// A highlight between two places, made so many seconds after the first.
    private static func highlight(_ start: Int, _ end: Int, made seconds: Double? = 0) -> DocumentHighlight {
        let highlight = DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: start, endOffset: end, renderingVersion: "now")
        highlight.createdAt = seconds.map { Date(timeIntervalSince1970: 1_000_000 + $0) }
        return highlight
    }

    @Test("Highlights are listed in the order of the page, whatever order they were made in, and those at one place in an order that holds")
    func orderOfThePage() {
        let late = Self.highlight(900, 950, made: 0), first = Self.highlight(10, 40, made: 50)
        // Two that begin at one letter: a word, and the sentence that it begins.
        let word = Self.highlight(300, 309, made: 30), sentence = Self.highlight(300, 380, made: 10)
        // The same words twice, in two colors, and one that a sync brought with no date.
        let once = Self.highlight(600, 640, made: 20), again = Self.highlight(600, 640, made: 40), undated = Self.highlight(600, 640, made: nil)
        let expected = [first, word, sentence, undated, once, again, late].map(\.id)
        for given in [[late, again, undated, sentence, once, word, first], [first, once, late, word, undated, again, sentence]] {
            #expect(given.sorted(using: DocumentHighlight.pageOrder).map(\.id) == expected)
        }
    }

    /// Two other screens have sections to fold, and say so already (`ArchivesArrangementControls`, `AnalyticsChartChrome`).
    @Test("A section's header says whether it's open, in the words that the app has for it")
    func headerSaysWhetherItIsOpen() {
        #expect(ResearchRailView.openState(true) == "Expanded")
        #expect(ResearchRailView.openState(false) == "Collapsed")
    }
}
