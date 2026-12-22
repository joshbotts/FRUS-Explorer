// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - CollectionNameMarksTests

/// The mark a volume's list of sources prints after a collection's name, which a sentence drops, and the abbreviations
/// that keep theirs (row L169). Every name is one the bundled authority held before row L171 dropped the marks from it, or
/// the end of one, but where the test says it's made up.
///
/// Version history:
///   1.0 — 2026-12-22: row L169
@Suite("CollectionNameMarks — a name's last mark in a sentence (row L169)")
struct CollectionNameMarksTests {

    @Test("The list's own period, comma or colon goes, and a space before it", arguments: [
        ("ODDI Registry.", "ODDI Registry"),
        ("Rusk Files:", "Rusk Files"),
        ("Glenn R. Schleede Files,", "Glenn R. Schleede Files"),
        ("material concerning the attack on the USS Liberty .", "material concerning the attack on the USS Liberty"),
        ("Subject files for 1962–1963.", "Subject files for 1962–1963"),
        // Not abbreviations, though each looks like one: a file number, and a word that ends in "ff".
        ("845J.00 and subfiles, especially 845J.2614.", "845J.00 and subfiles, especially 845J.2614"),
        ("retired by the Public Information Staff.", "retired by the Public Information Staff"),
        // Made up: a letter that no other initial comes before.
        ("Conference Files, Box A.", "Conference Files, Box A"),
    ])
    func listsMarkGoes(name: String, expected: String) {
        #expect(CollectionNameMarks.inSentence(name) == expected)
        #expect(CollectionNameMarks.inSentence(name, endsSentence: true) == expected)
    }

    @Test("An abbreviation keeps its period inside a sentence, and gives it up at the sentence's end", arguments: [
        ("National Security Council, Washington D.C.", "National Security Council, Washington D.C"),
        ("National Defense University, Washington, D. C.", "National Defense University, Washington, D. C"),
        ("political affairs and relations, PRC and the U.S.", "political affairs and relations, PRC and the U.S"),
        ("Papers of Arthur Schlesinger, Jr.", "Papers of Arthur Schlesinger, Jr"),
        ("US Govt-State Dept.", "US Govt-State Dept"),
        ("telegrams with restricted distribution, 1953 ff.", "telegrams with restricted distribution, 1953 ff"),
        ("Texte zur Deutschlandpolitik . Bonn: 1975ff.", "Texte zur Deutschlandpolitik . Bonn: 1975ff"),
    ])
    func abbreviationsKeepTheirs(name: String, atTheEnd: String) {
        #expect(CollectionNameMarks.inSentence(name) == name)
        #expect(CollectionNameMarks.inSentence(name, endsSentence: true) == atTheEnd)
    }

    @Test("A name that ends in a word, a figure or a parenthesis is left as it is", arguments: [
        "INR – NIE Files", "Lot 54 D 270", "includes materials from old Lot 58 D 17.)", "",
    ])
    func otherNamesStay(name: String) {
        #expect(CollectionNameMarks.inSentence(name) == name)
        #expect(CollectionNameMarks.inSentence(name, endsSentence: true) == name)
    }

    @Test("A name that is all marks or spaces leaves nothing, and asks for no word before it")
    func marksAlone() {
        for name in [".", " . ", ":", "   "] { #expect(CollectionNameMarks.inSentence(name) == "", "\(name)") }
    }
}
