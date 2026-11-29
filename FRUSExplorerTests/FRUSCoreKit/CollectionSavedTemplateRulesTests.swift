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

// MARK: - CollectionSavedTemplateRulesTests (L47)

/// Save as Template's rules over values (L47; the Collections design's candidate 2, decision 195): a saved template's
/// order, which are in force, step 1's row's words, when a save is refused, a name, a card's line, and the research
/// export's record of one. The record and the screens are the app's (`CollectionTemplateTests`).
///
/// Version history:
///   1.0 — L47: initial implementation
@Suite("Save as Template's rules")
struct CollectionSavedTemplateRulesTests {

    /// A collection's seven that no template of the six has: *Full text as printed* with research notes on.
    static let edited = CollectionDocumentSettings(opening: .volumeHeading, bodyDepth: .full, footnotes: true,
                                                   sourceNote: true, notes: true, highlights: false, headnotes: false)

    static func saved(_ name: String, _ documents: CollectionDocumentSettings = edited,
                      id: UUID = UUID()) -> CollectionSavedTemplate {
        CollectionSavedTemplate(id: id, name: name, documents: documents)
    }

    @Test("Saved templates are listed by name as the Finder sorts, then by id")
    func sortedByName() {
        let first = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let second = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        let names = CollectionSavedTemplates.sorted([
            Self.saved("Seminar 10"), Self.saved("seminar 9"), Self.saved("Course reader", id: second),
            Self.saved("Course reader", id: first),
        ])
        #expect(names.map(\.name) == ["Course reader", "Course reader", "seminar 9", "Seminar 10"])
        #expect(names.prefix(2).map(\.id) == [first, second])
    }

    @Test("A saved template is in force where its seven are the collection's, an author's title read as the citation")
    func inForceIsAComparison() {
        let reader = Self.saved("Course reader")
        let other = Self.saved("Briefing", CollectionPreset.summaries.documents)
        #expect(CollectionSavedTemplates.inForce(Self.edited, among: [reader, other]).map(\.name) == ["Course reader"])
        var titled = CollectionPreset.citationsWithNotes.documents
        titled.notes = false
        let citations = Self.saved("Citations bare", titled)
        titled.opening = .title
        #expect(CollectionSavedTemplates.inForce(titled, among: [citations]).map(\.name) == ["Citations bare"])
        #expect(CollectionSavedTemplates.inForce(CollectionPreset.fullTextAsPrinted.documents, among: [reader]).isEmpty)
    }

    @Test("Step 1's row names one of the six first, then a saved template in force, else the nearest of the six")
    func theRowsWords() {
        let reader = Self.saved("Course reader")
        #expect(CollectionSavedTemplates.summary(of: Self.edited, saved: [reader]) == "Course reader")
        #expect(CollectionSavedTemplates.summary(of: Self.edited, saved: [])
                == "Like Full text as printed · 1 differs")
        // A saved copy of one of the six (two devices, or the six changed by a later build) leaves the six's name.
        let copyOfSix = Self.saved("Mine", CollectionPreset.summaries.documents)
        #expect(CollectionSavedTemplates.summary(of: CollectionPreset.summaries.documents, saved: [copyOfSix])
                == "Summaries")
    }

    @Test("Saving is refused, and says why, where a template already has the seven")
    func saveRefusal() {
        #expect(CollectionSavedTemplates.saveRefusal(for: Self.edited, saved: []) == nil)
        #expect(CollectionSavedTemplates.saveRefusal(for: CollectionPreset.fullTextAsPrinted.documents, saved: [])
                == "Full text as printed already has these settings. Change one to save a template of your own.")
        #expect(CollectionSavedTemplates.saveRefusal(for: Self.edited, saved: [Self.saved("Course reader")])
                == "Course reader already has these settings. Change one to save a template of your own.")
    }

    @Test("A name is the text trimmed, and nothing is no name")
    func names() {
        #expect(CollectionSavedTemplates.validName("  Course reader \n") == "Course reader")
        #expect(CollectionSavedTemplates.validName(" \n\t") == nil)
        #expect(CollectionSavedTemplates.validName("") == nil)
    }

    @Test("A saved card's line says what each document prints and which line leads, highlights where the text prints")
    func cardsLine() {
        #expect(CollectionSavedTemplates.documentsLine(Self.edited)
                == "Full text · footnotes · source notes · notes · the volume’s heading leads")
        #expect(CollectionSavedTemplates.documentsLine(CollectionPreset.citationsWithSourceNotes.documents)
                == "The citation alone · source notes · the citation leads")
        var summaries = CollectionPreset.summaries.documents
        summaries.highlights = true
        #expect(CollectionSavedTemplates.documentsLine(summaries)
                == "A summary of each · notes · the volume’s heading leads",
                "highlights are drawn only where the text prints, so the line does not name them at a summary")
        // L46's fourth depth prints the text in passages, and draws the highlights in them.
        var passages = summaries
        passages.bodyDepth = .selectedPassages
        #expect(CollectionSavedTemplates.documentsLine(passages)
                == "Selected passages · notes · highlights · the volume’s heading leads")
        #expect(CollectionSavedTemplates.documentsLine(CollectionPreset.fullTextWithEverything.documents)
                == "Full text · footnotes · source notes · notes · highlights · headnotes · the volume’s heading leads")
    }

    @Test("A save's and a delete's lines name the template")
    func lines() {
        #expect(CollectionSavedTemplates.savedSentence(name: "Course reader")
                == "Saved Course reader. It is listed here for every collection, on each of your devices.")
        #expect(CollectionSavedTemplates.deletedSentence(name: "Course reader")
                == "Deleted Course reader. Every collection keeps the settings it has.")
    }

    @Test("The research export's record of a saved template reads as its seven, an unknown value read safely")
    func exportRecord() {
        let id = UUID()
        let record = CollectionTemplateExport(id: id, name: "Course reader", opening: "volumeHeading",
                                              bodyDepth: "full", includeFootnotes: true, includeSourceNote: true,
                                              includeNotes: true, applyHighlights: false, includeHeadnotes: false)
        #expect(record.savedTemplate == CollectionSavedTemplate(id: id, name: "Course reader", documents: Self.edited))
        var later = record
        later.opening = "aLaterBuildsOpening"
        later.bodyDepth = "aLaterBuildsDepth"
        #expect(later.savedTemplate.documents.opening == .citation)
        #expect(later.savedTemplate.documents.bodyDepth == .full)
    }
}
