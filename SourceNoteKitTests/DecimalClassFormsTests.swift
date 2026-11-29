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
/// Three more forms, on the owner's answer of 2026-11-29 to the residue L72 offered ("All four, L72
/// proposes"): a dotless class and the name of a file filed under it (`710 Consultation 3/16a`, the
/// conference files of class 710, and `026 China/8–1747`), a class spaced after its dot before such a
/// name (`710. Consultation (2)/2a`, which the sentence split cut after `710.`), and a class joined to a
/// hyphenated word (`711.0012Anti-War/104`, the Kellogg–Briand files). Each is read as its dotted or
/// spaced spelling is.
///
/// Version history:
///   1.0 — 2026-11-29 (L72, #2079): initial implementation
///   1.1 — 2026-11-29 (L72): a named file's dotless class, a class spaced before a name, a class joined
///          to a hyphenated word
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

    @Test("A dotless class and a file's name are read as the dotted spelling is: frus1941v06 d150")
    func namedFileClass() {
        // The dotted spelling, read before: the class and the first word of the file's name.
        #expect(scanned("710.Consultation (2)/204b: Telegram") == "710.Consultation")
        #expect(scanned("710.Peace Agenda/143") == "710.Peace")
        // The dotless spelling of the same files.
        #expect(scanned("710 Consultation 3/16a: Circular telegram") == "710.Consultation")
        #expect(stored("710 Consultation 3/16a: Circular telegram") == "710.Consultation")
        #expect(scanned("710 Consultation (3)/100: Telegram") == "710.Consultation")
        #expect(scanned("710 Consultation (3)A/456: Telegram") == "710.Consultation")
        #expect(scanned("710 Consultation 4/9–847") == "710.Consultation")
        #expect(scanned("710 Peace/9–549") == "710.Peace")
        // A file no note prints dotted, read by the same rule, whatever the rest of its name.
        #expect(scanned("710 Conference W and PW/12–2144") == "710.Conference")
        #expect(scanned("710 Conference (W & PW)/2–2345: Telegram") == "710.Conference")
        #expect(scanned("710 Conference War and Post War/2–2145: Telegram") == "710.Conference")
        #expect(scanned("026 China/8–1747: Telegram") == "026.China")
        #expect(stored("026 China/8–1747: Telegram") == "026.China")
        // A name the number does not file an item under, and a labelled number, give no class.
        #expect(scanned("710 Consultation: Telegram") == nil)
        #expect(scanned("File No. 774 Spain/3.") == nil)
    }

    @Test("A class spaced after its dot before a name is read as the dotted spelling is: frus1940v02 d566")
    func spacedClassBeforeAName() {
        #expect(scanned("710. Consultation (2)/2a: Telegram") == "710.Consultation")
        #expect(stored("710. Consultation (2)/2a: Telegram") == "710.Consultation")
        #expect(scanned("710. Financial and Economic Advisory Committee/2") == "710.Financial")
        #expect(scanned("710 Financial and Economic Advisory Committee/228") == "710.Financial")
        #expect(scanned("111. Advisory Committee/14") == "111.Advisory")
        // A sentence that ends on an item or a class still ends there.
        #expect(scanned("Source: Department of State, Central Files, 611.93/8–255. Confidential. Transmitted "
                        + "in two sections.") == "611.93")
        #expect(scanned("Source: Department of State, Central Files, POL 29. Secret. Drafted by Mendenhall "
                        + "and cleared by Hilsman.") == "POL 29")
    }

    @Test("A class joined to a hyphenated word is read as the spaced spelling is: the Kellogg–Briand files")
    func classJoinedToAHyphenatedWord() {
        // The spaced spelling, read before: the class, without the word.
        #expect(scanned("711.0012 Anti-War/1279: Telegram") == "711.0012")
        #expect(scanned("711.0012Anti-War/104: Telegram") == "711.0012")
        #expect(stored("711.0012Anti-War/104: Telegram") == "711.0012")
        #expect(scanned("711.6212Anti-War/66: Telegram") == "711.6212")
        // Letters joined to a class with no hyphen are the class's own, as before.
        #expect(scanned("File No. No. 763.72112Aml/8") == "763.72112Aml")
    }
}
