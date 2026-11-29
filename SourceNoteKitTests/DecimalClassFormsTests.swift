// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import SourceNoteKit

// MARK: - DecimalClassFormsTests

/// Five forms of a decimal file number whose class the citation scan refused (#2079, index version
/// 77): a qualifier glued to the class, a colon after it, a bare *File* label, a doubled *No.* and a
/// class spaced after its dot. Each note is one the corpus prints, and each stored no class in a full
/// index at version 76, so Sources & Archives listed its file by its number alone.
///
/// Each form is read as the spelling the scan already read is: a qualifier glued to the class as the
/// spaced qualifier (`811.20200 (D)` is `811.20200`), a class with a colon as the class with its item
/// (`711.91/1: Telegram` is `711.91`), a label the parser strips as the label the scan strips. The
/// Numerical File's case numbers keep no class, as before: a case number is a filing sequence, and
/// the label is what says so.
///
/// Version history:
///   1.0 — 2026-11-29 (L72, #2079): initial implementation
@Suite("Decimal class forms (#2079)")
struct DecimalClassFormsTests {

    /// The class the scan reads from `note`.
    private func scanned(_ note: String) -> String? {
        SourceNoteParser.decimalClassLocation(inCitation: note)
    }

    /// The class `document_sources.decimal_class` stores for `note`: `CollectionKeying`'s one
    /// definition, over the note's own parse.
    private func stored(_ note: String) -> String? {
        CollectionKeying.centralFilesClass(parsed: SourceNoteParser().parse(note), note: note)
    }

    @Test("A qualifier glued to the class is read as the spaced qualifier is: frus1946v06 d470")
    func gluedQualifier() {
        // The spaced spelling, which the scan read before: the class, without its qualifier.
        #expect(scanned("811.20200 (D)/12–1148: Telegram") == "811.20200")
        #expect(scanned("811.20200(D)/2–546: Telegram") == "811.20200")
        #expect(stored("811.20200(D)/2–546: Telegram") == "811.20200")
        #expect(scanned("811.2222(1940)/11–846") == "811.2222")
        #expect(scanned("300.115(39) City of Flint/60: Telegram") == "300.115")
        // A class with a subject word joins the key its spaced spelling has (`710.Consultation`).
        #expect(scanned("710.Consultation (2)/204b: Telegram") == "710.Consultation")
        #expect(scanned("710.Consultation(2)/107: Telegram") == "710.Consultation")
    }

    @Test("A colon after the class ends it, as the item's slash does")
    func colonAfterTheClass() {
        #expect(scanned("711.91: Telegram") == "711.91")
        #expect(stored("711.91: Telegram") == "711.91")
        #expect(scanned("103.9164: Telegram") == "103.9164")
        #expect(scanned("867N.4846: Telegram") == "867N.4846")
        // The spelling with an item, read before.
        #expect(scanned("711.91/1: Telegram") == "711.91")
    }

    @Test("A bare File label is stripped as File No. is")
    func bareFileLabel() {
        #expect(scanned("File 838.77/109.") == "838.77")
        #expect(stored("File 838.77/109.") == "838.77")
        #expect(scanned("File 639.003/33.") == "639.003")
    }

    @Test("A doubled No. is stripped as the parser strips it: frus1918Supp02")
    func doubledNumberLabel() {
        #expect(scanned("File No. No. 763.72112/9430") == "763.72112")
        #expect(stored("File No. No. 763.72112/9430") == "763.72112")
        #expect(scanned("File No. No. 811.712/65") == "811.712")
    }

    @Test("A class spaced after its dot is read joined")
    func spacedClass() {
        #expect(scanned("795B. 5/4–651") == "795B.5")
        #expect(stored("795B. 5/4–651") == "795B.5")
        #expect(scanned("File No. 511. 4A1/918.") == "511.4A1")
    }

    @Test("The Numerical File's case numbers keep no class")
    func numericalFileKeepsNoClass() {
        #expect(scanned("File No. 4002/110.") == nil)
        #expect(scanned("File 774/42.") == nil)
        #expect(scanned("File No. No. 4002/110") == nil)
        #expect(scanned("5727/248.") == nil)
        #expect(stored("File 774/42.") == nil)
    }
}
