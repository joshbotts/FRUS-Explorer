// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - BareContainerWordTests

/// A note's box, folder or file is none where it would be the word "File", "Files" or "Folder" alone (the owner's answer
/// 810, index version 81).
///
/// The parser takes the first "Box", else the first "Folder", else the first "File" after a collection's repository or a
/// lot's number, and the last is often the end of the collection's own name. Source Explorer then said **File Identifier**:
/// Files.
///
/// Every note below is copied from its volume. One marked "cut" ends before its remarks.
///
/// Version history:
///   1.0 — 2026-12-22 (L171, the owner's answer 810)
@Suite("A file named only by the word")
struct BareContainerWordTests {

    /// The box, folder or file a note gives, of any kind that can give one.
    private func file(_ note: String) -> String? {
        switch SourceNoteParser().parse(note) {
        case .lotFile(_, _, let file), .presidentialLibrary(_, _, let file), .namedFileSeries(_, let file): return file
        default:
            Issue.record("This note is read as neither a lot, a library nor a series: \(note)")
            return nil
        }
    }

    @Test("A piece that is only the word is no file", arguments: [
        // frus1958-60v06 d518: a library
        "Source: Eisenhower Library, Central Files, Confidential File.",
        // frus1955-57v05 d154: the word with its stop
        "Source: Eisenhower Library, Whitman File.",
        // frus1952-54v01p1 d54: no “Source:”
        "Eisenhower Library, Whitman file",
        // frus1969-76v34 d111: the Nixon Presidential Materials
        "Source: National Archives, Nixon Presidential Materials, Kissinger Telephone Conversations, Chronological File. No classification marking.",
        // frus1961-63v10 d138: a manuscript repository
        "Source: Naval Historical Center, Area Files, Bumpy Road Materials. Top Secret.",
        // frus1955-57v08 d206: an agency’s series
        "Source: Department of Defense, OASD/ISA Files, NESA Records, Pakistan. Secret.",
        // frus1951v06p2 d10: a lot
        "FRC Lot 53 A 278: ECA Cable File",
        // frus1952-54v03 d34: with a closing quote
        "A/MS files, lot 54 D 291, “UNA/P master file”",
        // frus1964-68v01 d185: a folder with no number
        "Source: Department of State, Ball Files: Lot 74 D 272, Manila Folder. Top Secret.",
    ])
    func theWordAlone(note: String) {
        #expect(file(note) == nil)
    }

    /// A box is looked for first, so a name that says "File" doesn't hide it. A title, a number or prose after the word says
    /// more than the word, and stays; the trip packet leaves the prose out for itself (`TripPacketBuilder.folderDesignation`).
    @Test("A piece that says more stays", arguments: [
        // frus1977-80v11p1 d247: the collection’s name says “File” first
        ("Source: Carter Library, Plains File, Box 1. Secret.",
         "Box 1"),
        // frus1944v02 d885
        ("Lot File 55D540, Box 2",
         "Box 2"),
        // frus1981-88v03 d148, cut
        ("Source: Reagan Library, Executive Secretariat, NSC: County File: USSR (03/03/1982–03/15/1982). Secret.",
         "File: USSR"),
        // frus1946v01 d771
        ("U. S. Delegation Files: Lot 53–D407: Folder “Delegation Documents”",
         "Folder “Delegation Documents”"),
        // frus1955-57v21 d129, cut
        ("Source: Department of State, Conference Files: Lot 60 D 514, SEATO Conference Folder II. Official Use Only.",
         "Folder II"),
        // frus1964-68v05 d431
        ("Source: Johnson Library, Office Files of Harry McPherson, Rusk Testimony. No classification marking.",
         "Files of Harry McPherson"),
    ])
    func moreThanTheWord(note: String, piece: String) {
        #expect(file(note) == piece)
    }
}
