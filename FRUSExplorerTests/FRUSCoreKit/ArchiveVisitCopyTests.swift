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

// MARK: - ArchiveVisitCopyTests

/// The sentences of an Archives Visit's screens whose words follow the plan's state (row L175, the owner's answers 816 to 818):
/// each form, as the owner approved it.
///
/// Version history:
///   1.0 — 2026-12-23: row L175
@Suite("Archives Visit sentences (L175)")
struct ArchiveVisitCopyTests {

    // MARK: - How much of a plan is on this device

    /// The line read "2 of 3 seeding documents indexed on this device — targets from unindexed documents may be missing below."
    @Test("The line on how much of a plan is indexed here", arguments: [
        (2, 3, "Of the 3 documents this plan is built from, 2 are indexed on this device. Targets from the other document may be missing."),
        (51, 57, "Of the 57 documents this plan is built from, 51 are indexed on this device. Targets from the other 6 may be missing."),
        (1, 2, "Of the 2 documents this plan is built from, 1 is indexed on this device. Targets from the other document may be missing."),
        (1_000, 2_204, "Of the 2,204 documents this plan is built from, 1,000 are indexed on this device. Targets from the other 1,204 may be missing."),
        (0, 3, "None of the 3 documents this plan is built from are indexed on this device, so their targets may be missing."),
        (0, 1, "The one document this plan is built from isn’t indexed on this device, so its targets may be missing."),
    ])
    func coverage(_ indexed: Int, _ seeded: Int, _ expected: String) {
        #expect(ArchiveVisitCopy.coverage(indexed: indexed, of: seeded) == expected)
    }

    /// A plan whose documents are all indexed, and a plan with none, have nothing to be told.
    @Test("A plan that is all here says nothing", arguments: [0, 1, 57])
    func fullCoverageSaysNothing(_ count: Int) {
        #expect(ArchiveVisitCopy.coverage(indexed: count, of: count) == nil)
    }

    // MARK: - Every document behind a target

    /// The plan said "…and 66 more — the export carries the same capped list.", and the packet that the plan lists them.
    @Test("The buttons that list everything behind a target")
    func showAll() {
        #expect(ArchiveVisitCopy.showAllDocuments(74) == "Show all 74 documents")
        #expect(ArchiveVisitCopy.showAllCitations(53) == "Show all 53 citations")
        #expect(ArchiveVisitCopy.showAllDocuments(1_063) == "Show all 1,063 documents")
    }

    /// The mark is an arrow for the eye, and VoiceOver would read its name aloud.
    @Test("A digitized document's mark, and what VoiceOver reads of it")
    func digitizedMark() {
        #expect(ArchiveVisitCopy.digitized == "⇄ Digitized or on microfilm")
        #expect(ArchiveVisitCopy.spoken(ArchiveVisitCopy.digitized) == "Digitized or on microfilm")
        #expect(ArchiveVisitCopy.spoken("Lot 63 D 351 ⇄") == "Lot 63 D 351 ⇄", "only a mark that opens the line is left out")
    }

    // MARK: - A target the plan no longer leads to

    /// A stored target's row showed the key's own text after its first bar, "54D423" among them. Each kind of key names its target,
    /// as the target's own row does where the plan leads to it.
    @Test("A stored target is named by the kind of key it has", arguments: [
        ("lot|54D423", "Lot 54 D 423"),
        ("lot|60D627", "Lot 60 D 627"),
        ("lot|F132", "Lot F132"),
        ("class|762.00", "Central Decimal File 762.00"),
        ("class|POL 27 VIET S", "Subject-Numeric File POL 27 VIET S"),
        ("nf|4478", "Numerical File, case 4478"),
        ("rg256|184.01102", "Paris Peace Conference Records, 184.01102 (RG 256)"),
        ("coll|Eisenhower Library|Whitman File", "Whitman File, Eisenhower Library"),
        ("coll|Truman Library|", "Truman Library"),
        ("coll||IO Files", "IO Files"),
        ("r|Source: Department of State, Central Files. Secret.", "Source: Department of State, Central Files. Secret."),
        ("a key of no known form", "a key of no known form"),
    ])
    func storedTargetName(_ key: String, _ expected: String) {
        #expect(ArchiveVisitCopy.storedTargetName(forKey: key) == expected)
    }

    // MARK: - Adding documents to a plan

    /// The line read "Adding 12 documents: archival sources + unprinted references — from the collection “Suez”."
    @Test("What Add to Archives Visit says at its top", arguments: [
        (12, true, true, "from the collection “Suez”",
         "Adding 12 documents: their archival sources and unprinted references, from the collection “Suez”"),
        (1, true, true, "from Source Explorer", "Adding 1 document: its archival source and unprinted references, from Source Explorer"),
        (30, true, false, "from the 30 neighbors shown", "Adding 30 documents: their archival sources, from the 30 neighbors shown"),
        (1, true, false, "from Source Explorer", "Adding 1 document: its archival source, from Source Explorer"),
        (1_063, true, false, "from the documents that cite “Lot 54–D270”",
         "Adding 1,063 documents: their archival sources, from the documents that cite “Lot 54–D270”"),
        (1, false, true, "from Source Explorer", "Adding 1 document: its unprinted references, from Source Explorer"),
        (2, false, true, "from the collection “Suez”", "Adding 2 documents: their unprinted references, from the collection “Suez”"),
    ])
    func adding(_ count: Int, _ source: Bool, _ references: Bool, _ basis: String, _ expected: String) {
        #expect(ArchiveVisitCopy.adding(count, includeSource: source, includeReferences: references, basis: basis) == expected)
    }
}
