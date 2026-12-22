// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - LaterStateFilesTests

/// Six documents that were filed under the Central Decimal File after it had closed, in January 1963 (the owner's answer 797,
/// part 3, index version 81).
///
/// Every note below is copied from its volume. One marked "cut" ends before its remarks.
///
/// Version history:
///   1.0 — 2026-12-22 (L171, the owner's answer 797)
@Suite("The State Department's later central files")
struct LaterStateFilesTests {

    /// Three notes of `frus1989-92v31` print STARS as part of the Central Foreign Policy File, and five print it alone. No
    /// other volume cites it.
    @Test("A note that cites STARS is the Central Foreign Policy File's, whether or not it names the file", arguments: [
        // frus1989-92v31 d6, cut
        "Source: Department of State, STARS, Document Number 89075018. Secret; Exdis.",
        // frus1989-92v31 d44
        "Source: Department of State, STARS, Document Number 198921085-0. Secret. Sent through Bartholomew.",
        // frus1989-92v31 d59, cut
        "Source: Department of State, STARS, Document Number 198927847-0. Secret. Copied to Scowcroft.",
        // frus1989-92v31 d64
        "Source: Department of State, STARS, Document Number 198929259-0. Secret. Sent through Bartholomew, who did not initial the memorandum.",
        // frus1989-92v31 d247, cut: the number follows the name with no comma
        "Source: Department of State, STARS 199120884–0. No classification marking.",
        // frus1989-92v31 d20: one of the three that name the file, read so before
        "Source: Department of State, Central Foreign Policy File, STARS, Document Number 89170489. Secret; Exdis.",
    ])
    func stars(note: String) {
        let parsed = SourceNoteParser().parse(note)
        #expect(parsed == .cfpfFile(fileIdentifier: nil))
        // No reading of its form either, so the index stores it in the Central Foreign Policy File's own era.
        #expect(CollectionKeying.centralFilesForm(parsed: parsed, note: note) == nil)
        #expect(CollectionKeying.centralFilesClass(parsed: parsed, note: note, volumeYear: 1989) == nil)
    }

    /// `frus1961-63v23` d477 and, beside it, d476. The volume prints the category wrong once.
    @Test("A misprinted POL is the political category", arguments: [
        // d477, cut
        "Source: Department of State, Central Files, P9L THAI-US. Secret. Repeated to Bangkok, Karachi, Manila, Canberra, Wellington, London, and CINCPAC for POLAD.",
        // The same with the category as d476 prints it
        "Source: Department of State, Central Files, POL THAI-US. Secret. Repeated to Bangkok, Karachi, Manila, Canberra, Wellington, London, and CINCPAC for POLAD.",
    ])
    func misprintedCategory(note: String) {
        let parsed = SourceNoteParser().parse(note)
        #expect(parsed == .centralFiles(recordGroup: "RG-59", fileIdentifier: "POL THAI-US"))
        #expect(CollectionKeying.centralFilesForm(parsed: parsed, note: note) == .subjectNumeric)
        #expect(CollectionKeying.centralFilesClass(parsed: parsed, note: note, volumeYear: 1961) == "POL THAI-US")
    }

    /// The word has to stand where a category does. A film number, a dispatch or a name with those letters is left alone.
    @Test("Nothing else that holds those letters is respelled", arguments: ["P9L", "SP9L THAI", "P9L-4 of 1962", "p9l THAI"])
    func onlyACategoryIsRespelled(text: String) {
        #expect(SourceNoteParser.respellingMisprintedCategory(text) == text)
    }
}
