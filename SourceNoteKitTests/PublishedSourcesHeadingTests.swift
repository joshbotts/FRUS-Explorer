// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - PublishedSourcesHeadingTests

/// Pins the one rule for a volume's published works (decision 1154): `CollectionKeying.sourcesHeading(_:)`, which lines are
/// the headings, and `CollectionKeying.PublishedSourcesPart`, how far each heading reaches.
///
/// Every line is a volume's own, from the 259 manifest volumes with a Sources division. What each of the three Sources parsers
/// does with them is pinned by its own `PublishedSourcesPartTests`.
///
/// Version history:
///   1.0 — 2026-12-22: L171 (index version 81, decision 1154)
@Suite("CollectionKeying — the headings of a Sources division")
struct PublishedSourcesHeadingTests {

    /// The headings over a published part, each with a volume that prints it.
    @Test("Each wording of the published part's heading", arguments: [
        "Published Sources",                                          // most volumes
        "Published sources",                                          // frus1969-76v34
        "Selected Published Sources",                                 // frus1969-76v03
        "Part B. Published Sources",                                  // frus1952-54v13p1
        "Published References",                                       // frus1945-50Intel
        "Part B. Published Works",                                    // frus1952-54v04
        "B. Published Sources (with short titles in parentheses)",    // frus1961-63v01
        "Published Documentary Collections",                          // frus1964-68v27
        "Documentary Collections and Memoirs",                        // frus1969-76v40
    ])
    func published(_ line: String) {
        #expect(CollectionKeying.sourcesHeading(line) == .published)
    }

    /// The headings over the archival collections.
    @Test("Each wording of the archival part's heading", arguments: [
        "Unpublished Sources", "Part A. Unpublished Sources", "A. Unpublished Sources",
    ])
    func unpublished(_ line: String) {
        #expect(CollectionKeying.sourcesHeading(line) == .unpublished)
    }

    /// Lines near them that open and end nothing: the headings printed inside the published part, a book list's own title, and
    /// the outer collection whose row used to end in the heading's words.
    @Test("A heading inside the published part is neither", arguments: [
        "Memoirs",                                                    // frus1955-57v16
        "Documentary Collections",                                    // frus1955-57v25
        "Documentary Collections and Periodicals",                    // frus1958-60v05
        "U.S. Government Documentary Collections",                    // frus1955-57v17
        "A. Official",                                                // frus1951v03p1
        "Department of State Selected Published Sources",             // frus1977-80v17p2, as version 80 stored it
        "Published sources used in the preparation of this volume are listed below.",
        "",
    ])
    func neither(_ line: String) {
        #expect(CollectionKeying.sourcesHeading(line) == nil)
    }

    /// A heading over a paragraph of the division reaches the rest of the division, through any item.
    @Test("The division's own heading lasts to the archival part's")
    func divisionScope() {
        var part = CollectionKeying.PublishedSourcesPart()
        #expect(!part.isOpen)
        #expect(part.read("Published Sources", inItem: nil) == .published)
        part.itemClosed(0)
        #expect(part.isOpen)
        #expect(part.read("Dean Acheson, Present at the Creation", inItem: nil) == nil)
        #expect(part.isOpen)
        #expect(part.read("Unpublished Sources", inItem: nil) == .unpublished)
        #expect(!part.isOpen)
    }

    /// A heading inside an item reaches the end of that item and no item inside it, and one met in a part already open leaves
    /// that part as wide as it was.
    @Test("An item's heading lasts as long as the item")
    func itemScope() {
        var part = CollectionKeying.PublishedSourcesPart()
        part.read("Published Sources", inItem: 1)
        part.itemClosed(2)
        #expect(part.isOpen)
        part.itemClosed(1)
        #expect(!part.isOpen)

        part.read("Published Sources", inItem: nil)
        part.read("Documentary Collections and Memoirs", inItem: 0)
        part.itemClosed(0)
        #expect(part.isOpen)
    }

    /// frus1964-68v06's note on covert actions, a division inside the Sources division after its published part.
    @Test("A division inside the Sources division ends the part")
    func nestedDivision() {
        var part = CollectionKeying.PublishedSourcesPart()
        part.read("Published Sources", inItem: nil)
        part.divisionOpened()
        #expect(!part.isOpen)
    }
}
