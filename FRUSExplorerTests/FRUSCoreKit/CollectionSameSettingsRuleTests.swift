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

// MARK: - CollectionSameSettingsRuleTests (L47)

/// *Same settings as…*'s rule over values (L47; the design's candidate 9; the third review's J1): which eight choices a
/// target takes, that it takes nothing else, that a choice that follows is taken as following, which documents can take
/// them, and the line the copy writes. The writes to the app's entries are `CollectionSameSettingsTests`'.
///
/// Version history:
///   1.0 — L47: initial implementation
@Suite("Same settings as…'s rule")
struct CollectionSameSettingsRuleTests {

    static let prompt = UUID()
    static let sourceNote = UUID()
    static let sourceHighlight = UUID()
    static let sourceHeadnote = UUID()

    /// The source: d475 with a title, a date line, a chosen note and highlight, an edited headnote, and its own choices;
    /// its source note follows.
    static func source() -> CollectionEntryExport {
        CollectionEntryExport(
            id: UUID(), documentId: "d475", volumeId: "frus1946v06", sortOrder: 3, researchNoteId: UUID(),
            selectedNoteIds: [sourceNote], kind: "document", titleOverride: "The Long Telegram",
            bodyDepthOverride: "summaryOnly", applyHighlightsOverride: true, includeNotesOverride: true,
            includeSourceNoteOverride: nil, includeFootnotesOverride: false, summaryPromptIdOverride: prompt,
            selectedHighlightIds: [sourceHighlight], includeRelatedDocuments: true, includeHeadnote: true,
            headnoteSummaryId: sourceHeadnote, dateLine: "Moscow, 22 February 1946")
    }

    /// A target with choices of its own, each different from the source's, and its own records.
    static func target(sortOrder: Int = 5, documentId: String = "d476") -> CollectionEntryExport {
        CollectionEntryExport(
            id: UUID(), documentId: documentId, volumeId: "frus1946v06", sortOrder: sortOrder,
            selectedNoteIds: [UUID()], kind: "document", titleOverride: nil, bodyDepthOverride: "index",
            applyHighlightsOverride: false, includeNotesOverride: false, includeSourceNoteOverride: true,
            includeFootnotesOverride: true, summaryPromptIdOverride: nil, selectedHighlightIds: [UUID()],
            includeRelatedDocuments: false, includeHeadnote: false, headnoteSummaryId: UUID())
    }

    @Test("A target takes the eight choices and nothing else: never a title, a date line, notes, highlights or a headnote")
    func takesTheEightAlone() {
        let source = Self.source()
        let target = Self.target()
        let after = CollectionEntryChoices(of: source).applied(to: target)
        #expect(CollectionEntryChoices(of: after) == CollectionEntryChoices(of: source))
        #expect(after.bodyDepthOverride == "summaryOnly" && after.summaryPromptIdOverride == Self.prompt)
        #expect(after.includeFootnotesOverride == false && after.includeRelatedDocuments == true)
        #expect(after.includeNotesOverride == true && after.applyHighlightsOverride == true)
        #expect(after.includeHeadnote == true)
        // What names the target's own words and records, and what places it, is as it was.
        var expected = target
        expected.bodyDepthOverride = after.bodyDepthOverride
        expected.summaryPromptIdOverride = after.summaryPromptIdOverride
        expected.includeFootnotesOverride = after.includeFootnotesOverride
        expected.includeSourceNoteOverride = after.includeSourceNoteOverride
        expected.includeRelatedDocuments = after.includeRelatedDocuments
        expected.includeNotesOverride = after.includeNotesOverride
        expected.applyHighlightsOverride = after.applyHighlightsOverride
        expected.includeHeadnote = after.includeHeadnote
        #expect(after == expected, "a field outside the eight changed")
        #expect(after.titleOverride == nil && after.dateLine == nil)
        #expect(after.selectedNoteIds == target.selectedNoteIds && after.selectedHighlightIds == target.selectedHighlightIds)
        #expect(after.headnoteSummaryId == target.headnoteSummaryId && after.id == target.id)
    }

    @Test("A choice that follows is taken as following: the target's own value is cleared")
    func followingIsTakenAsFollowing() {
        let after = CollectionEntryChoices(of: Self.source()).applied(to: Self.target())
        #expect(Self.target().includeSourceNoteOverride == true)
        #expect(after.includeSourceNoteOverride == nil)
        let nothing = CollectionEntryChoices().applied(to: Self.target())
        #expect(CollectionEntryChoices(of: nothing) == CollectionEntryChoices())
    }

    @Test("The eight are a document's settings, every setting but the opening, which is the collection's")
    func theEight() {
        #expect(CollectionEntryChoices.settings == CollectionSetting.allCases.filter { $0 != .opening })
        let source = CollectionEntryChoices(of: Self.source())
        #expect(source.differences(from: source).isEmpty)
        #expect(source.differences(from: CollectionEntryChoices(of: Self.target())) == CollectionEntryChoices.settings)
        var one = source
        one.headnote = nil
        #expect(source.differences(from: one) == [.headnotes])
    }

    @Test("Every other document can take them, in the outline's order; a heading, a block or the source cannot")
    func targets() {
        let source = Self.source()
        let later = Self.target(sortOrder: 9, documentId: "d480")
        let earlier = Self.target(sortOrder: 1, documentId: "d470")
        let twice = Self.target(sortOrder: 7, documentId: "d475")
        let heading = CollectionEntryExport(id: UUID(), documentId: "", volumeId: "", sortOrder: 0, selectedNoteIds: [],
                                            kind: "heading", text: "Part I")
        let block = CollectionEntryExport(id: UUID(), documentId: "", volumeId: "", sortOrder: 10, selectedNoteIds: [],
                                          kind: "generated", generatedBlockType: "bibliography")
        let newer = CollectionEntryExport(id: UUID(), documentId: "d490", volumeId: "frus1946v06", sortOrder: 11,
                                          selectedNoteIds: [], kind: "aLaterBuildsKind")
        let found = CollectionSameSettings.targets(for: source.id,
                                                   in: [later, heading, source, block, twice, earlier, newer])
        // The same document entered twice is two entries, and the second takes them.
        #expect(found.map(\.documentId) == ["d470", "d475", "d480"])
        #expect(!found.contains { $0.id == source.id })
    }

    @Test("The copy's line says how many took the settings, or that they had them")
    func doneSentence() {
        #expect(CollectionSameSettings.doneSentence(count: 3, changed: 2, source: "The Long Telegram")
                == "3 documents now have the same settings as The Long Telegram.")
        #expect(CollectionSameSettings.doneSentence(count: 1, changed: 1, source: "The Long Telegram")
                == "1 document now has the same settings as The Long Telegram.")
        #expect(CollectionSameSettings.doneSentence(count: 2, changed: 0, source: "The Long Telegram")
                == "The 2 documents chosen already had the same settings as The Long Telegram.")
        #expect(CollectionSameSettings.doneSentence(count: 1, changed: 0, source: "The Long Telegram")
                == "The 1 document chosen already had the same settings as The Long Telegram.")
    }
}
