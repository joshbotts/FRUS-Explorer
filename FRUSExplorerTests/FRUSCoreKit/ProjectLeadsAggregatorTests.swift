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

// MARK: - ProjectLeadsAggregatorTests

/// Tests for the pure lead aggregation (#377 Phase 3).
struct ProjectLeadsAggregatorTests {

    @Test("aggregate sums relatedness across seeds, drops seeds, ranks + caps")
    func aggregatesLeads() {
        let perSeed: [(seed: String, related: [(key: String, score: Double)])] = [
            ("v/s1", [("v/a", 1.0), ("v/b", 0.5), ("v/s2", 9.0)]),  // s2 is a seed → excluded
            ("v/s2", [("v/a", 2.0), ("v/c", 0.3)]),
        ]
        let seeds: Set<String> = ["v/s1", "v/s2"]
        let leads = ProjectLeadsAggregator.aggregate(perSeedRelated: perSeed, seedKeys: seeds, limit: 10)

        // a: 1.0 + 2.0 = 3.0 (recurs across both seeds) leads; then b (0.5), c (0.3). s2 dropped.
        #expect(leads.map(\.key) == ["v/a", "v/b", "v/c"])
        #expect(leads[0].aggregateScore == 3.0)
        #expect(leads[0].contributingSeedKeys == ["v/s1", "v/s2"])
        #expect(!leads.contains { $0.key == "v/s2" })

        // limit caps the result.
        #expect(ProjectLeadsAggregator.aggregate(
            perSeedRelated: perSeed, seedKeys: seeds, limit: 1).count == 1)
    }

    @Test("aggregate: a dismissed lead frees its slot (backfill) yet stays retained + hidden")
    func aggregateBackfillsDismissed() {
        let perSeed: [(seed: String, related: [(key: String, score: Double)])] = [
            ("v/s", [("v/a", 4.0), ("v/b", 3.0), ("v/c", 2.0), ("v/d", 1.0)]),
        ]
        let seeds: Set<String> = ["v/s"]

        // No dismissals: the top-2 visible leads are a, b.
        #expect(ProjectLeadsAggregator.aggregate(
            perSeedRelated: perSeed, seedKeys: seeds, limit: 2).map(\.key) == ["v/a", "v/b"])

        // Dismiss 'a': its freed slot backfills with the next-best 'c' (b, c visible), and 'a' is
        // still returned (at the end) so `applyLeads` keeps it hidden — it must not resurface.
        let withDismiss = ProjectLeadsAggregator.aggregate(
            perSeedRelated: perSeed, seedKeys: seeds, dismissedKeys: ["v/a"], limit: 2)
        #expect(withDismiss.map(\.key) == ["v/b", "v/c", "v/a"])
    }

    // MARK: - A document in two editions (row L172, the owner's answer 739)

    private static let first = "frus1951-54Iran", second = "frus1951-54IranEd2"

    @Test("A document the project has in one edition is no lead in the other")
    func noLeadInTheOtherEdition() {
        let perSeed: [(seed: String, related: [(key: String, score: Double)])] = [
            ("\(Self.first)/d150", [("\(Self.second)/d150", 9.0), ("\(Self.second)/d151", 2.0), ("frus1952-54v10/d150", 1.0)]),
        ]
        let seeds: Set<String> = ["\(Self.first)/d150"]
        // The other edition's d151 is a lead, since the project has neither, and so is another volume's d150.
        #expect(ProjectLeadsAggregator.aggregate(perSeedRelated: perSeed, seedKeys: seeds, limit: 10).map(\.key)
                == ["\(Self.second)/d151", "frus1952-54v10/d150"])
        // Either way about.
        let other: [(seed: String, related: [(key: String, score: Double)])] = [
            ("\(Self.second)/d150", [("\(Self.first)/d150", 9.0)]),
        ]
        #expect(ProjectLeadsAggregator.aggregate(
            perSeedRelated: other, seedKeys: ["\(Self.second)/d150"], limit: 10).isEmpty)
    }

    @Test("The edition that prints a document withheld in the project's own is a lead, and the withheld one never is")
    func aWithheldPageIsNotTheDocument() {
        func leads(has key: String, offered: String, withheld: Set<String>) -> [String] {
            ProjectLeadsAggregator.aggregate(
                perSeedRelated: [(seed: key, related: [(key: offered, score: 1)])], seedKeys: [key],
                withheldKeys: withheld, limit: 10).map(\.key)
        }
        for document in ["d148", "d149"] {
            let withheld = "\(Self.first)/\(document)", printed = "\(Self.second)/\(document)"
            #expect(leads(has: withheld, offered: printed, withheld: [withheld]) == [printed])
            #expect(leads(has: printed, offered: withheld, withheld: [withheld]).isEmpty)
        }
        // Withheld in both: the other edition has nothing the project's doesn't.
        #expect(leads(has: "\(Self.first)/d214", offered: "\(Self.second)/d214",
                      withheld: ["\(Self.first)/d214", "\(Self.second)/d214"]).isEmpty)
    }

    @Test("A document related in both editions is one lead, the edition that prints it and then the better ranked")
    func oneLeadForTwoEditions() {
        let perSeed: [(seed: String, related: [(key: String, score: Double)])] = [
            ("v/s", [("\(Self.first)/d20", 4.0), ("\(Self.second)/d20", 3.0), ("v/a", 2.0), ("v/b", 1.0)]),
        ]
        // The copy costs no slot.
        #expect(ProjectLeadsAggregator.aggregate(perSeedRelated: perSeed, seedKeys: ["v/s"], limit: 2).map(\.key)
                == ["\(Self.first)/d20", "v/a"])
        // The better ranked one is withheld: the other is the lead, at its own rank.
        #expect(ProjectLeadsAggregator.aggregate(
            perSeedRelated: perSeed, seedKeys: ["v/s"], withheldKeys: ["\(Self.first)/d20"], limit: 10).map(\.key)
                == ["\(Self.second)/d20", "v/a", "v/b"])
    }

    @Test("A dismissed lead doesn't come back in its other edition")
    func aDismissedDocumentStaysDismissed() {
        let perSeed: [(seed: String, related: [(key: String, score: Double)])] = [
            ("v/s", [("\(Self.first)/d20", 4.0), ("\(Self.second)/d20", 3.0), ("v/a", 2.0)]),
        ]
        // The dismissed one is still returned, at the end, for `applyLeads` to keep hidden; its copy is not.
        #expect(ProjectLeadsAggregator.aggregate(
            perSeedRelated: perSeed, seedKeys: ["v/s"], dismissedKeys: ["\(Self.first)/d20"], limit: 10).map(\.key)
                == ["v/a", "\(Self.first)/d20"])
        // Unless what was dismissed was the withheld page.
        #expect(ProjectLeadsAggregator.aggregate(
            perSeedRelated: perSeed, seedKeys: ["v/s"], dismissedKeys: ["\(Self.first)/d20"],
            withheldKeys: ["\(Self.first)/d20"], limit: 10).map(\.key)
                == ["\(Self.second)/d20", "v/a", "\(Self.first)/d20"])
    }

    @Test("Pages are read only where a document meets its own other edition")
    func onlyAPairIsRead() {
        let perSeed: [(seed: String, related: [(key: String, score: Double)])] = [
            ("\(Self.first)/d150", [("\(Self.second)/d150", 1), ("\(Self.second)/d151", 1), ("\(Self.first)/d151", 1),
                                    ("\(Self.second)/d152", 1), ("frus1952-54v10/d150", 1)]),
        ]
        #expect(ProjectLeadsAggregator.keysInTwoEditions(
            perSeedRelated: perSeed, seedKeys: ["\(Self.first)/d150", "\(Self.first)/d1"],
            dismissedKeys: ["\(Self.first)/d152", "\(Self.first)/d2"])
                == ["\(Self.first)/d150", "\(Self.second)/d150", "\(Self.first)/d151", "\(Self.second)/d151",
                    "\(Self.first)/d152", "\(Self.second)/d152"])
        #expect(ProjectLeadsAggregator.keysInTwoEditions(
            perSeedRelated: [(seed: "v/s", related: [(key: "v/a", score: 1), (key: "w/a", score: 1)])],
            seedKeys: ["v/s"]).isEmpty)
    }
}

// MARK: - WithheldPageTests

/// What a page FRUS withheld prints, read from the pages themselves (row L172). Each text is the index's, of the volume and
/// document its comment names.
struct WithheldPageTests {

    @Test("A page with nothing after a bracketed source note that says its pages are not declassified prints no text")
    func aWithheldPage() {
        // frus1951-54Iran d149, and d130, whose note holds a bracket of its own.
        #expect(WithheldPage.printsNoText("""
            149. Memorandum of Conversation Washington, December 3, 1952. [Source: National Archives, RG 59, Central Files \
            1950–1954, 788.00/12–352. Top Secret; Security Information; Special Handling. 2 pages not declassified.]
            """))
        #expect(WithheldPage.printsNoText("""
            130. Memorandum From the Chief of the Inspection and Review Branch, Directorate of Plans ([name not declassified]) \
            Washington, October 7, 1952. [Source: Central Intelligence Agency, DDO Files, Job 59–00133R, Box 5, Folder 13, \
            [text not declassified]. Secret; Security Information. 8 pages not declassified.]
            """))
        // frus1964-68v26 d269, in the wording volumes of the 1990s use.
        #expect(WithheldPage.printsNoText("""
            269. Memorandum From Peter Jessup Washington, September 2, 1965. [Source: National Security Council, Special \
            Group/303 Committee Files, Subject Files, Singapore. Secret. 1 page of source text not declassified.]
            """))
    }

    @Test("A document printed with parts withheld has text")
    func aPrintedPage() {
        // frus1951-54Iran d150, whose note stands before the text and not in brackets.
        #expect(!WithheldPage.printsNoText("""
            150. Memorandum Prepared in the Office of National Estimates, Central Intelligence Agency Source: Central \
            Intelligence Agency, DDI Files, Job 79T00937A. Secret; Security Information. Staff Memorandum No. 296 \
            Washington, December 11, 1952. SUBJECT De-briefing of Ambassador Henderson
            """))
        // frus1977-80v17p2 d113, cut short: a memorandum printed, and then an attachment withheld with a note of its own.
        #expect(!WithheldPage.printsNoText("""
            113. Memorandum From the President’s Assistant for National Security Affairs (Brzezinski) Source: National \
            Security Council, Carter Administration Intelligence Files S–Z, Box 27, Zaire. No classification marking. \
            Washington, June 19, 1978 The attached paper was discussed. Tab A Washington, June 19, 1978 [Source: National \
            Security Council, Box 27, [less than 1 line not declassified]. Secret. 2 pages not declassified.]
            """))
        // Text after the note, though it ends in a bracket that withholds something.
        #expect(!WithheldPage.printsNoText(
            "1. Letter [Source: Department of State. Secret. 2 pages not declassified.] The talks went on. [2 lines not declassified]"))
        #expect(!WithheldPage.printsNoText("1. Letter The talks went on. [Source: Department of State, Central Files.]"))
        #expect(!WithheldPage.printsNoText("1. Letter The talks went on. [2 pages not declassified]"))
        #expect(!WithheldPage.printsNoText("1. Letter [Source: Department of State. 2 pages not declassified."))
        #expect(!WithheldPage.printsNoText(""))
    }
}
