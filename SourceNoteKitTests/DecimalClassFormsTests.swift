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
/// And an officer's personnel file of class 123, on the owner's answer of 2026-11-29 ("Per officer"): one key per
/// officer, as the 38 notes that print a dotted code store theirs (`123.G35`), by the officer's code (`123 P 14/48a` →
/// `123.P14`) or by name (`123 Stuart, J. Leighton/…` → `123 Stuart, J. Leighton`).
///
/// And, on the owner's answer of 2026-11-29 to L72's list of the residue's other shapes ("Take L72's picks"), the same
/// class printed another way (a letter spaced or glued on, a comma, colon, space or slash for the dot, a dash for the
/// item's slash, the dot dropped), a class with a qualifier (a word or capitals after a dash, an agency after a dotless
/// class), the files of people (an officer's code glued to 123, a private person's file by name), and the notes the
/// parser took for no central file (the Commission's own personnel files, officers' names in editors' brackets).
///
/// And, on the owner's answer 704 (plan of record row L159, index version 80), initials after a class and the four files
/// the corpus prints both in words and in initials, read as a footnote's are.
///
/// And, on the owner's answer 766 (plan of record row L171, index version 81), a file's mark, its letter and its number,
/// joined to the class however FRUS spaces it.
///
/// Version history:
///   1.0 — 2026-11-29 (L72, #2079): initial implementation
///   1.1 — 2026-11-29 (L72): a named file's dotless class, a class spaced before a name, a class joined
///          to a hyphenated word
///   1.2 — 2026-11-29 (L72, the owner's answer "Per officer"): an officer's personnel file, class 123, by
///          code and by name
///   1.3 — 2026-11-29 (L72, the owner's answer "Take L72's picks"): the same class printed another way, a class
///          with a qualifier, the files of people, and the notes the parser took for no central file
///   1.4 — 2026-11-29 (L72, the owner's answer "As proposed"): a class stored under two or three spellings has one
///   1.5 — 2026-11-29 (L72, found by its measure at the head): a space inside a dotted class's subdivision, and a
///          country's letter printed with no full stop after it left; the Commission's own file stores no class
///   1.6 — 2026-12-21 (L159, index version 80, the owner's answer 704): initials after a class, and the four files
///          printed in words, keyed as a footnote keys them
///   1.7 — 2026-12-22 (L171, index version 81, the owner's answer 766): a file's mark, which amends 1.4's one spelling
///   1.8 — 2026-12-22 (L171, index version 81, the owner's answer 765): the prints of initials version 80 left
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

    @Test("An officer's personnel file by code is the officer's key, as the dotted code is: frus1914-20v01 d660")
    func personnelFileByCode() {
        // The dotted code, read before.
        #expect(scanned("123.G35/12: Telegram") == "123.G35")
        // The spaced code: Page's file in London, Francis's in Russia.
        #expect(scanned("123 P 14/48a: Telegram") == "123.P14")
        #expect(stored("123 P 14/48a: Telegram") == "123.P14")
        #expect(scanned("123 G 31/65a") == "123.G31")
        #expect(scanned("123 F 84/16: Telegram") == "123.F84")
        #expect(scanned("File No. 123 F84/65a") == "123.F84")
        #expect(scanned("File No. 123 Ei 6/101") == "123.Ei6")
        #expect(scanned("123 Sm 61/184: Telegram") == "123.Sm61")
        #expect(scanned("123 EN 3/710: Telegram") == "123.EN3")
        #expect(scanned("123 G 861/178a: Telegram") == "123.G861")
        // A dotted code spaced from its number, which stored the code cut short (`123.P`).
        #expect(scanned("123.P 282/73") == "123.P282")
    }

    @Test("An officer's personnel file by name is the officer's key: frus1931v02 d82")
    func personnelFileByName() {
        #expect(scanned("123 Guggenheim, Harry F./58: Telegram") == "123 Guggenheim, Harry F.")
        #expect(stored("123 Guggenheim, Harry F./58: Telegram") == "123 Guggenheim, Harry F.")
        #expect(scanned("123 Stuart, J. Leighton/123: Telegram") == "123 Stuart, J. Leighton")
        #expect(scanned("123 Hurley, Patrick J.: Telegram") == "123 Hurley, Patrick J.")
        #expect(scanned("123 Lane, Arthur Bliss: Telegram") == "123 Lane, Arthur Bliss")
        #expect(scanned("123 Earle, George H./31: Telegram") == "123 Earle, George H.")
        #expect(scanned("123 Merrell, George R.") == "123 Merrell, George R.")
        #expect(scanned("123 Bullitt, William C. /293") == "123 Bullitt, William C.")
        // An initial printed without its full stop is the officer's, with it.
        #expect(scanned("123 Bullitt, William C/31") == "123 Bullitt, William C.")
        #expect(scanned("123 Ward, Angus I/45") == "123 Ward, Angus I.")
        #expect(scanned("123 Ward, Angus I./45") == "123 Ward, Angus I.")
        // The dash form of the later volumes, the classification after the name.
        #expect(scanned("Source: Department of State, Central Files, 123– Wadsworth, George. Secret; Priority. "
                        + "Drafted by Hart.") == "123 Wadsworth, George")
        #expect(scanned("Source: Department of State, Central Files, 123– Byroade, Henry A. Secret. Received at "
                        + "7:52 p.m.") == "123 Byroade, Henry A.")
        #expect(scanned("Source: Department of State, Central Files, 123– Cumming, Hugh S., Jr. Top Secret; "
                        + "Official-Informal.") == "123 Cumming, Hugh S., Jr.")
        #expect(stored("Source: Department of State, Central Files, 123- Bowles, Chester. Secret; Niact; "
                       + "Limit Distribution.") == "123 Bowles, Chester")
        // Two officers of one surname stay apart.
        #expect(scanned("123 Service, John S.: Telegram") == "123 Service, John S.")
        #expect(scanned("123 Service, Richard M./4") == "123 Service, Richard M.")
    }

    @Test("The same class printed another way is read as its usual spelling is")
    func theSameClassPrintedAnotherWay() {
        // A country letter spaced from its class, after a dot or none.
        #expect(scanned("851 G.00/1–1449: Telegram") == "851G.00")
        #expect(stored("851 G.00/1–1449: Telegram") == "851G.00")
        #expect(scanned("867 N.01/10–1945") == "867N.01")
        #expect(scanned("860 E.00/12: Telegram") == "860E.00")
        #expect(scanned("Source: Department of State, Central Files, 756. D.00/5–258. Secret; Priority.") == "756D.00")
        // A subdivision letter spaced from its class.
        #expect(scanned("550 E 1/4: Telegram") == "550.E1")
        #expect(scanned("500 A 4002/79a: Telegram") == "500.A4002")
        #expect(scanned("500 A.14/167a") == "500.A14")
        #expect(scanned("File No. 710 C2/103.") == "710.C2")
        // In capitals, the one spelling of the owner's answer "As proposed" (a lone class letter), as below.
        #expect(scanned("500. A 4e/23: Telegram") == "500.A4E")
        // A country letter glued on with its subdivision undotted, and a subdivision letter glued to the class.
        #expect(scanned("762A00/7–1651: Telegram") == "762A.00")
        #expect(scanned("860C 00/4–2546: Telegram") == "860C.00")
        #expect(scanned("Source: Department of State, Central Files, 860H .01/2–1145") == "860H.01")
        #expect(scanned("500A14/462½") == "500.A14")
        #expect(scanned("560AL/12–2045: Telegram") == "560.AL")
        #expect(scanned("File No. 344d62/16") == "344D.62")
        // A comma, colon, space or slash for the dot, a dot with no subdivision.
        #expect(scanned("File No. 822,032.") == "822.032")
        #expect(scanned("File No. 731:51/32.") == "731.51")
        #expect(scanned("File No. 412, 11/39.") == "412.11")
        #expect(scanned("File No. 861,.00/2647") == "861.00")
        #expect(scanned("File No. 763 72112/468") == "763.72112")
        #expect(scanned("File No. 763/72112/2556") == "763.72112")
        #expect(scanned("File No. 731./52.") == "731")
        // A dash for the item's slash or before it, a full stop for it before a dated item.
        #expect(scanned("File No. 838.00–1374") == "838.00")
        #expect(scanned("892.01–/53") == "892.01")
        #expect(scanned("Source: Department of State, Central Files, 674.84A.1–2257. Confidential.") == "674.84A")
        // The dot dropped: a number no Numerical File case reaches, or one before a dated item.
        #expect(scanned("File No. 86100/2262") == "861.00")
        #expect(scanned("File No. 812512/318.") == "812.512")
        #expect(scanned("7405/10–351: Telegram") == "740.5")
        // A full stop, or no comma, after the central files; the item in brackets; a file it was filed with.
        #expect(scanned("Source: Department of State, Central Files. 611.93/5–1156. Confidential; Niact.") == "611.93")
        #expect(scanned("Source: Department of State, Central Files 840.1901/3–757. Official Use Only.") == "840.1901")
        #expect(scanned("103.9169[/2–645]: Telegram") == "103.9169")
        #expect(scanned("F.W. 824.6363/10–2846") == "824.6363")
        // Case numbers keep no class, as before.
        #expect(scanned("File No. 17554/22.") == nil)
        #expect(scanned("File No. 4478/1.") == nil)
    }

    @Test("A class with a qualifier is read as the spaced spelling is")
    func aClassWithAQualifier() {
        // A word after a dash, or joined to a class by an en dash.
        #expect(scanned("812.52–Agrarian Commission/27 1/7") == "812.52")
        #expect(stored("812.52–Agrarian Commission/27 1/7") == "812.52")
        #expect(scanned("500.A15Franco–British/4: Telegram") == "500.A15")
        #expect(scanned("412.11–Catron, Hiram/Orig.: Telegram") == "412.11")
        #expect(scanned("393.1111—Lundeen, Anton: Telegram") == "393.1111")
        #expect(scanned("740.00119–Control (Japan)/3–149") == "740.00119")
        #expect(scanned("Source: Department of State, Central Files, 110.12–McG/9–2362. Secret; Priority.") == "110.12")
        // A United Nations organ and a name, as the spaced `501. BC Indonesia` is read.
        #expect(scanned("501.BC–Indonesia/10–2547: Telegram") == "501.BC")
        #expect(scanned("501 BB Palestine/9–2247") == "501.BB")
        #expect(scanned("501BB. Palestine/2–1148") == "501.BB")
        // A file's initials printed in two sets, read together since index version 81 as `740.00111 A.R.N.C.` is (the
        // owner's answer 765); until then the first set stood as the class's subdivision, `740.00111AR-NC`.
        #expect(scanned("740.00111A.R.–N.C./5") == "740.00111-ARNC")
        // Capitals after a dash, kept as the spaced `740.00119 PW` is.
        #expect(scanned("740.00119–P.W./1–847") == "740.00119-PW")
        // An agency after a dotless class, as the dotted `103. XMB` is read.
        #expect(scanned("Source: Department of State, Central Files, 103– XMB /3–1355. Confidential.") == "103.XMB")
        #expect(scanned("103 XMB/2–751") == "103.XMB")
        #expect(scanned("357 AC/2–551: Telegram") == "357.AC")
        #expect(scanned("138 U.S.S.R./607: Telegram") == "138.USSR")
        #expect(scanned("138USSR/599: Telegram") == "138.USSR")
        // Capitals joined by an ampersand, given the dash two or more letters keep in the one spelling.
        #expect(scanned("767.68119T&M/7: Telegram") == "767.68119-TM")
    }

    @Test("The files of people: an officer's code glued to 123, and a private person's file by name")
    func theFilesOfPeople() {
        #expect(scanned("123W85/171: Telegram") == "123.W85")
        #expect(stored("123W85/171: Telegram") == "123.W85")
        #expect(scanned("File No. 123F63/149") == "123.F63")
        #expect(scanned("123EN3/490: Telegram") == "123.EN3")
        #expect(scanned("File No. 123R27/69.") == "123.R27")
        // The glued code and the spaced one are one officer's key.
        #expect(scanned("123W85/171: Telegram") == scanned("123 W 85/170: Telegram"))
        // A private person's file, under the class of its subject, by name.
        #expect(scanned("130 Petrides, Basil") == "130 Petrides, Basil")
        #expect(stored("130 Petrides, Basil") == "130 Petrides, Basil")
        #expect(scanned("032 Kung, H. H. /2") == "032 Kung, H. H.")
        #expect(scanned("Source: Department of State, Central Files, 032–Kalonji, Isaac/3–557. Confidential.")
                == "032 Kalonji, Isaac")
    }

    @Test("A note the parser took for no central file: the Commission's own files, an officer in brackets")
    func notesTakenForNoCentralFile() {
        func file(_ note: String) -> (String?, String?) {
            guard case .centralFiles(let group, let identifier) = SourceNoteParser().parse(note) else { return (nil, nil) }
            return (group, identifier)
        }
        #expect(file("Paris Peace Conf.184.01102/146").0 == "RG-256")
        #expect(file("Paris Peace Conf.184.01102/146").1 == "Paris Peace Conf. 184.01102/146")
        #expect(file("Paris Peace Conf. 184.1 Polk, Frank L.: Telegram").0 == "RG-256")
        #expect(file("Paris Peace Conf. 184.1–Helms, Birch").0 == "RG-256")
        #expect(file("Paris Peace Conf, 861.77/12").0 == "RG-256")
        #expect(file("123 [Ward, Angus I.]: Telegram").0 == "RG-59")
        #expect(stored("123 [Ward, Angus I.]: Telegram") == "123 Ward, Angus I.")
        #expect(file("123 Ward, Angus I.: Circular telegram").0 == "RG-59")
        #expect(stored("123 Ward, Angus I.: Circular telegram") == "123 Ward, Angus I.")
    }

    /// Found by L72's measure of the index at its head: a note of the Commission's printed with a comma after
    /// *Conf* (`frus1919Parisv02` d436), which the parser takes as RG 256 since index version 77, stored the class the
    /// comma scan read after the comma, `861.77`, as the Department's.
    @Test("The Commission's own file stores no class of the Department's, its comma form included")
    func theCommissionsFileStoresNoClass() {
        #expect(stored("Paris Peace Conf, 861.77/4: Telegram") == nil)
        #expect(stored("Paris Peace Conf. 184.01102/146") == nil)
        #expect(stored("Paris Peace Conf.184.01102/146") == nil)
        // The Department's own file of the same class stores it.
        #expect(stored("861.77/4: Telegram") == "861.77")
    }

    /// The owner's answer of 2026-11-29 to the rule L72 proposed for the 264 classes stored under two or three spellings
    /// ("As proposed"): a class letter in capitals, a one-letter qualifier joined with no dash, two or more letters with
    /// their dash, and a full stop inside a subdivision dropped.
    @Test("A class stored under two or three spellings has one")
    func oneSpelling() {
        // A lone class letter in capitals; a word keeps its letters.
        #expect(scanned("760d.61/123: Telegram") == "760D.61")
        #expect(stored("760d.61/123: Telegram") == "760D.61")
        #expect(scanned("867n.01/5–2147") == "867N.01")
        #expect(scanned("500.A15a3/139: Telegram") == "500.A15A3")
        #expect(scanned("710.Consultation (2)/204b: Telegram") == "710.Consultation")
        // A one-letter qualifier joined with no dash; two or more letters with their dash. Until index version 81 this
        // line read `462.00 R 29/254` as `462.00R`, the example decision 340 gave the owner: that dropped the file's
        // number, 29, and put four files under one key. The owner's answer 766 amends it.
        #expect(scanned("462.00 R 29/254: Telegram") == "462.00R29")
        #expect(scanned("462.00R/12") == "462.00R")
        #expect(scanned("893.102-S/1234") == "893.102S")
        #expect(scanned("740.0011 EW /1–2745: Telegram") == "740.0011-EW")
        #expect(scanned("740.0011EW/12–2443") == "740.0011-EW")
        #expect(stored("740.0011EW/12–2443") == "740.0011-EW")
        // A full stop inside a subdivision dropped; a country letter between the class's full stop and the
        // subdivision's joins the class first.
        #expect(scanned("740.00.119/1234") == "740.00119")
        #expect(scanned("839.5.1/12") == "839.51")
        #expect(scanned("856.E.00/12: Telegram") == "856E.00")
        // An officer's key and a Subject-Numeric file keep their spelling.
        #expect(scanned("123 Stuart, J. Leighton/123: Telegram") == "123 Stuart, J. Leighton")
        #expect(scanned("Source: Department of State, Central Files, POL 27 VIET S. Secret.") == "POL 27 VIET S")
    }

    /// Found by L72's measure of the index at its head: the volumes of 1913 to 1948 print a space inside a dotted class's
    /// subdivision, where the scan stopped and stored the class above it (`500.A15 a 1/–`, the 1927 Geneva Naval
    /// Conference's file, stored as the Preparatory Commission's `500.A15`); and the subdivision letter a spaced class
    /// dot joins is a country's letter in classes 6 to 8, so a country's letter printed with no full stop after it is a
    /// misprint, not a subdivision.
    @Test("A space inside a dotted class's subdivision is read joined, as the subdivision unspaced is")
    func aSpaceInsideTheSubdivision() {
        #expect(scanned("500.A15 a 1/–: Telegram") == "500.A15A1")
        #expect(stored("500.A15 a 1/–: Telegram") == "500.A15A1")
        #expect(scanned("500.A 4e/11: Telegram") == "500.A4E")
        #expect(scanned("500.A 4 e/434") == "500.A4E")
        #expect(scanned("500.A 4e 1/51: Telegram") == "500.A4E1")
        #expect(scanned("710.G 1A/127") == "710.G1A")
        #expect(scanned("500.A 15A4/1846: Telegram (part air)") == "500.A15A4")
        #expect(scanned("574.D 1/512") == "574.D1")
        #expect(scanned("500.C 1197/223") == "500.C1197")
        #expect(scanned("File No. 500.A 1 B/64.") == "500.A1B")
        // With the class's own full stop spaced too (frus1931-41v01 d203), as `500. A 4e/23` is read.
        #expect(scanned("500. A15A 5/549") == "500.A15A5")
        // A word after the subdivision is a named file's, read as before.
        #expect(scanned("500.C Covenant/62") == "500.C")
        #expect(scanned("710.Consultation 3/130: Telegram") == "710.Consultation")
        #expect(scanned("550. S1 Washington/467") == "550.S1")
        // A country's class, its full stop, a space and a letter with no full stop after it, left as a misprint (the
        // owner's answer "Take L72's picks", F): frus1958-60v15 d273 prints Nepal's `790C.11` as `790. C11`.
        #expect(scanned("Source: Department of State, Central Files, 790. C11/6–558. Confidential.") == nil)
    }

    // MARK: - A file's mark (L171)

    /// A file's mark, a letter or two and a number after the class, is part of the file's key however FRUS spaces it
    /// (plan of record row L171, the owner's answer 766, index version 81, which amends decision 340). Until version 81 a
    /// spaced mark lost its number (`800.51W`) or was dropped (`352.1153`), so one file sat under two keys, and the four
    /// files of `462.00 R` (29, 294, 295 and 296) sat under one. Each pair is one file as two volumes print it, or a spaced print
    /// alone; each is the corpus's own: `frus1922v01` d117, `frus1927v02` d684 and `frus1929v02` d130; `frus1925v01`
    /// d100 and `frus1931v02` d291; `frus1922v02` d133 and `frus1929v02` d1037; `frus1914-20v01` d342 and `frus1915Supp`
    /// d564; `frus1927v03` d680 and `frus1929v03` d869; `frus1942v05` d542; `frus1928v01` d53; `frus1928v02` d690;
    /// `frus1921v02` d83; `frus1947v04` d541; `frus1910` d680; `frus1912` d1714; `frus1919Parisv01` d105.
    @Test("A file's mark is part of its key however it is spaced (L171)", arguments: [
        ("800.51 W 89/—", "800.51W89"),
        ("800.51 W 89 France/507", "800.51W89"),
        ("800.51W89 France/608: Telegram", "800.51W89"),
        ("800.51 W 89Greece/10", "800.51W89"),
        ("800.51W89France/816", "800.51W89"),
        ("462.00 R 296/–: Telegram", "462.00R296"),
        ("462.00R296/2613½", "462.00R296"),
        ("841.857 L 97/87", "841.857L97"),
        ("File No. 841.857L97/4a", "841.857L97"),
        ("352.1153 St 2/–: Telegram", "352.1153St2"),
        ("352.1153St2/111: Telegram", "352.1153St2"),
        ("824.6363 St. 2/560a: Telegram", "824.6363St2"),
        ("711.60 c 12Anti-War/1: Telegram", "711.60C12"),
        ("711.60 f 12A/2: Telegram", "711.60F12A"),
        ("890g.6363 T 84/18a", "890G.6363T84"),
        ("840.51 FC 60H/3–2747", "840.51FC60H"),
        ("File No. 211.65 C 38.", "211.65C38"),
        ("File No. 834.001 Sch 1/1.", "834.001Sch1"),
        ("763.72119 P 43/2", "763.72119P43"),
    ] as [(String, String)])
    func aFilesMarkIsPartOfItsKey(note: String, key: String) {
        #expect(scanned(note) == key)
        #expect(stored(note) == key)
    }

    /// A small letter alone, printed apart from its class, is the class's letter, as a lone capital is: `frus1932v02` d110
    /// and `frus1934v02` d132 are one file, and so is `frus1932v02` d109, which prints it by its mark, F49, four years
    /// before; `frus1914-20v01` d286 is the file of d275; `frus1924v02` d192.
    @Test("A class's small letter printed apart is joined to it (L171)", arguments: [
        ("411.60 d Finnish Vessels/103", "411.60D"),
        ("411.60d Finnish Vessels/130", "411.60D"),
        ("411.60 d F49/3", "411.60D"),
        ("341.622 a/273½", "341.622A"),
        ("341.622a/154½", "341.622A"),
        ("811.5241 d/7", "811.5241D"),
    ] as [(String, String)])
    func aClassesSmallLetterIsJoined(note: String, key: String) {
        #expect(scanned(note) == key)
        #expect(stored(note) == key)
        let once = FootnoteCitationScanner.classReading(of: note)
        #expect(FootnoteCitationScanner.classReading(of: once) == once)
    }

    /// The class a note gave before its mark was joined, which a saved Archives Visit's rows hold: a mark cut after its
    /// letter, one of two letters, one dropped whole, a class letter with it, and a name run into it. A note that prints no
    /// mark apart from its class gives none, since its class has not moved.
    @Test("The class a note gave without its mark (L171)")
    func theClassWithoutItsMark() {
        func before(_ note: String) -> String? { SourceNoteParser.decimalClassWithoutItsMark(inCitation: note) }
        #expect(before("800.51 W 89/—") == "800.51W")
        #expect(before("824.6363 ST 2/81") == "824.6363-ST")
        #expect(before("352.1153 St 2/–: Telegram") == "352.1153")
        #expect(before("411.60 d Finnish Vessels/103") == "411.60")
        #expect(before("800.51W89France/816") == "800.51W89France")
        #expect(before("800.51W89 France/608: Telegram") == nil)
        #expect(before("462.00R/12–1245: Telegram") == nil)
        #expect(before("740.0011 E. W. 1939/17668") == nil)
    }

    /// Four marks are printed both in capitals and with the second letter small, and have the second spelling, as FRUS
    /// prints most marks of two letters. Each pair is one file: `frus1937v05` d293 and `frus1942v05` d542; `frus1938v04`
    /// d345 and `frus1940v04` d1019; `frus1933v02` d71 and `frus1922v01` d416; `frus1935v04` d749 and `frus1927v02`
    /// d606. Capitals before a number can be initials, which stay as printed (`840.51 FC 60H`, above), and so do these
    /// letters where they are no mark of the four (`393.1163Am3`).
    @Test("A mark printed in two letterings has one (L171)", arguments: [
        ("824.6363 ST 2/81", "824.6363 St. 2/560a: Telegram", "824.6363St2"),
        ("393.1163AM33/56: Telegram", "393.1163 Am 33/309: Telegram", "393.1163Am33"),
        ("711.42157SA29/1040a", "711.42157 Sa 29/101a", "711.42157Sa29"),
        ("811.0141SW2/140", "811.0141 Sw 2/92", "811.0141Sw2"),
    ] as [(String, String, String)])
    func aMarkInTwoLetteringsHasOne(capitals: String, small: String, key: String) {
        #expect(stored(capitals) == key)
        #expect(stored(small) == key)
        #expect(SourceNoteParser.canonicalDecimalSpelling("393.1163AM3") == "393.1163AM3")
    }

    /// What is no mark keeps its key: a number that opens on 0 (`frus1955-57v11` d270), a letter and a number before a
    /// second number and the slash, a misprint (`frus1924v01` d299), the war's initials and their year (`frus1941-43`
    /// d38), the word *No.* (`frus1916` d1), and an officer's file, class 123, keyed as before.
    @Test("A letter and a number that are no file's mark keep their key (L171)")
    func whatIsNoMarkKeepsItsKey() {
        #expect(stored("Source: Department of State, Central Files, 398.245 R0/2–855. Confidential.") == "398.245")
        #expect(stored("825.001 A1 2/6: Telegram") == "825.001")
        #expect(stored("740.0011 EW 1939/17717½: Telegram") == "740.0011-EW")
        #expect(stored("File No. 704.1900 No. 442. General Instruction. Consular") == "704.1900")
        #expect(stored("123 P 14/48a") == "123.P14")
        #expect(FootnoteCitationScanner.joiningFileMarks("123 P 14/48a") == "123 P 14/48a")
    }

    // MARK: - Initials and the four files in words (L159)

    /// A source note's class is read as a footnote's is (plan of record row L159; the owner's answer 704, index version
    /// 80). Initials printed after a class are read as the capitals they stand for, with full stops or without, spaced
    /// or not, before the item's slash or a year. Until version 80 the scan read the first initial as the class's
    /// lettered subdivision (`740.0011P`), and initials printed without spaces as words, which it left out of the key
    /// (`740.0011`). European War, Pacific War and European Advisory Commission, printed in words, are read as their
    /// initials, as the capitals other notes print are; until version 80 they were left out of the key. Each note is the
    /// corpus's own: `frus1941v04` d20, `frus1941-43` d27, `frus1945Berlinv01` d66, `frus1945v09` d1070, `frus1941v02`
    /// d86, `frus1944v02` d110 and d241, `frus1941-43` d5, `frus1933-39` d620, `frus1931-41v02` d89 and d222, and
    /// `frus1944v01` d1.
    @Test("Initials and the four files in words are keyed as a footnote keys them (L159)", arguments: [
        ("740.0011 P. W./79: Telegram", "740.0011-PW"),
        ("740.0011 E. W. 1939/17668", "740.0011-EW"),
        ("740.0011 E. W. /6–1545: Telegram", "740.0011-EW"),
        ("740.0011 E W /1–3045: Telegram", "740.0011-EW"),
        ("740.0011 E W 1939/7908½", "740.0011-EW"),
        ("740.00112A E W 1939/36384½", "740.00112A-EW"),
        ("740.0011 E.W./7–2444: Telegram", "740.0011-EW"),
        ("740.0011 P.W./900: Telegram", "740.0011-PW"),
        ("700.00116 M. E./24: Telegram", "700.00116-ME"),
        ("740.0011 European War 1939/10905: Telegram", "740.0011-EW"),
        ("740.0011 Pacific War/134: Telegram", "740.0011-PW"),
        ("740.00119 European Advisory Commission/29: Telegram", "740.00119-EAC"),
    ] as [(String, String)])
    func initialsAndWordsAreKeyedAsAFootnoteKeysThem(note: String, key: String) {
        #expect(scanned(note) == key)
        #expect(stored(note) == key)
        // The key a footnote printing the same file gives it, which the two now share.
        #expect(FootnoteCitationScanner.classCandidates(inNote: note).first?.classKey == key)
    }

    /// The prints of a file's initials that version 80 left on the class alone, or on a key of their own (plan of record
    /// row L171, the owner's answer 765, index version 81): 243 source notes in 46 volumes. Each is keyed as the file's
    /// other notes are. One of each print, the corpus's own; the note's volume and number stand beside it.
    @Test("Initials version 80 left are keyed as their file is (L171)", arguments: [
        // A parenthesis hard against them: frus1946v03 d25, frus1947v06 d366, d169 and d389.
        ("740.0011 EW(Peace)/8–146", "740.0011-EW"),
        ("740.0011 PW(Peace)/1–2847", "740.0011-PW"),
        ("740.00119 FEAC(Info)/1–1347: Telegram", "740.00119-FEAC"),
        ("740.0011 P.W.(Peace)/7–2847: Telegram", "740.0011-PW"),
        // After a dash, a note that had no key: frus1947v06 d391.
        ("740.0011–P.W. (Peace)/8–647", "740.0011-PW"),
        // The file in parentheses: frus1942v02 d392 and d420, frus1941-43 d28.
        ("740.0011 (E. W.)/11–742: Telegram", "740.0011-EW"),
        ("740.0011 (E.W.)/11–742: Telegram", "740.0011-EW"),
        ("740.0011 (European War 1939)/12–1941", "740.0011-EW"),
        // The last stop missing: frus1945v03 d187, frus1928v02 d798, frus1941v05 d592, frus1945v05 d217, frus1939v05
        // d30, frus1946v05 d139.
        ("740.00119 E.W/4–2345", "740.00119-EW"),
        ("711.5112 U.S/16", "711.5112-US"),
        ("740.0011 P. W/974: Telegram", "740.0011-PW"),
        ("740.00119 E W./5–1445: Telegram", "740.00119-EW"),
        ("740.00111–A. R/A: Telegram", "740.00111-AR"),
        ("800.4016 D.P /12–2546", "800.4016-DP"),
        // The year run in: frus1943v03 d351, frus1944v05 d881, frus1943v01 d414, frus1944v02 d162.
        ("740.0011 EW39/31460½", "740.0011-EW"),
        ("740.0011EW1939/32765: Telegram", "740.0011-EW"),
        ("740.00116 E.W.1939/921", "740.00116-EW"),
        ("740.00112A E.W.1939/36597a: Airgram", "740.00112A-EW"),
        // The class's own letter run in, or spaced: frus1946v11 d249 and d58.
        ("740.00112AEW/8–1646: Airgram", "740.00112A-EW"),
        ("740.00112 A EW/6–546: Circular telegram", "740.00112A-EW"),
        // A dash after them, and hard against the class: frus1940v01 d852, frus1940v05 d332, d327 and d393,
        // frus1929v02 d80.
        ("740.00111 A.R.–Subs/la: Telegram", "740.00111-AR"),
        ("740.00111 A.R.–N.C./7: Telegram", "740.00111-ARNC"),
        ("740.00111A.R.–N.C./5", "740.00111-ARNC"),
        ("740.00111A.R.–N.C/101: Telegram", "740.00111-ARNC"),
        ("893.00P.R.Harbin/15", "893.00-PR"),
        // Behind a letter in parentheses: frus1942v06 d60 and d64, frus1941v03 d230, frus1932v03 d727, frus1941v01 d759.
        ("811.20 (D) E.D.B./854", "811.20-EDB"),
        ("811.20(D)E.D.B./1173", "811.20-EDB"),
        ("811.20 (D) E. M. D. E./103: Telegram", "811.20-EMDE"),
        ("811.7493 (M) R.C.A./6", "811.7493-RCA"),
        ("811.20 Defense (M) U.S.S.R./5", "811.20-USSR"),
        // The words after a comma, a stop or nothing: frus1942v01 d22, frus1942v02 d50, frus1939v05 d140, frus1939v02
        // d649, frus1940v01 d646, frus1931-41v02 d231.
        ("740.0011, European War 1939/195321/6", "740.0011-EW"),
        ("740.0011. European War 1939/19999: Telegram", "740.0011-EW"),
        ("740.0011European War 1939/1227: Telegram", "740.0011-EW"),
        ("740.0011European War, 1939/636a: Telegram", "740.0011-EW"),
        ("740. 0011 European War 1939/3643: Telegram", "740.0011-EW"),
        ("740.0011Pacific War/545", "740.0011-PW"),
        // Misprints: frus1940v01 d82, frus1941v01 d129, frus1940v02 d666, frus1942v03 d464, frus1948v06 d536,
        // frus1947v02 d193, frus1943v04 d689 and d690, frus1961-63v02 d29, frus1950v05 d964.
        ("740.0011 Eurapean War 1939/2391", "740.0011-EW"),
        ("740.0011 Eupropean War 1939/8959: Telegram", "740.0011-EW"),
        ("740.0011 European. War 1939/5999: Telegram", "740.0011-EW"),
        ("740.0011 Pacific war/2485: Telegram", "740.0011-PW"),
        ("740.0011 pw (Peace)/5–1048", "740.0011-PW"),
        ("740.0011 Peace EW/3–1747: Telegram", "740.0011-EW"),
        ("740.0011 BW1939/26512: Telegram", "740.0011-EW"),
        ("740.0011 BW 1939/26911", "740.0011-EW"),
        ("Source: Department of State, Central Files, 751K.5-M SP/1-1962. Top Secret.", "751K.5-MSP"),
        ("110.15 MC G /10–350", "110.15-MCG"),
    ] as [(String, String)])
    func initialsVersion80LeftAreKeyedAsTheirFileIs(note: String, key: String) {
        #expect(scanned(note) == key)
        #expect(stored(note) == key)
    }

    /// A central file whose name runs past fifty characters is a central file (plan of record row L171, index version
    /// 81): the parser took `frus1945v04` d523, d524 and d526 and `frus1935v03` d1059 for none, so they stored no class.
    @Test("A company's name in full does not hide its file (L171)")
    func aCompanysNameInFullDoesNotHideItsFile() {
        #expect(stored("462.11 EW/International Telephone and Telegraph Corp./8–1345: Telegram") == "462.11-EW")
        #expect(stored("462.11 E.W. International Telephone and Telegraph Corporation/8–2245: Telegram") == "462.11-EW")
        #expect(stored("462.11 E.W., International Telephone and Telegraph Corporation/9–1345: Telegram") == "462.11-EW")
        #expect(stored("811.5034 (China) Thrift and Investment, Finance and Trust Corp./32: Telegram") == "811.5034")
    }

    /// What answer 765 leaves as it was: a group or a word in parentheses that is no file's initials (`frus1945v01` d352,
    /// `frus1947v06` d338, `frus1945Berlinv01` d339), a letter in parentheses before a word or a name (`frus1940v03`
    /// d257, `frus1941v06` d192, `frus1931v03` d328), initials with an ampersand (`frus1923v02` d751), a sovereign's
    /// numeral (`frus1936v03` d211, `frus1938v02` d328), a mission's name (`frus1940v04` d937), a Coast Guard boat's
    /// number (`frus1926v02` d175), and capitals that are words (`frus1961-63v22` d246). And three initials or more
    /// whose last has no stop, which version 80 read: `frus1933-39` d62, and `frus1944v01` d61's note 98, whose clause
    /// the footnote scanner ends there.
    @Test("What is no file's initials keeps its key (L171)", arguments: [
        ("500.CC (PC)/12–1745: Telegram", "500.CC"),
        ("800.51W89 U.S.S.R/22: Telegram", "800.51W89-USSR"),
        ("740.00119 E.A.C", "740.00119-EAC"),
        ("740.00119 (Control Japan)/5–1247", "740.00119"),
        ("740.00119 (Control) Germany/6–2845: Airgram", "740.00119"),
        ("811.20 (D) Regulations/5745", "811.20"),
        ("811.20 Defense (M) Chile/38b", "811.20"),
        ("393.1154 (M) Andersen, Meyer & Company/1: Telegram", "393.1154"),
        ("767.68119T&M/7: Telegram", "767.68119-TM"),
        ("884.001 Selassie I/335: Telegram", "884.001"),
        ("841.001 George VI/284½", "841.001"),
        ("393.1163 C and M Alliance/79", "393.1163C"),
        ("811.114C.G.44/29½", "811.114CG44"),
        ("Source: Department of State, Central Files, 895B.00-FIVE YEAR/11-1461. Confidential.", "895B.00-FIVE"),
    ] as [(String, String)])
    func whatIsNoFilesInitialsKeepsItsKey(note: String, key: String) {
        #expect(stored(note) == key)
    }

    /// What the reading of initials and words leaves as it was: a lone letter before the item's slash is the class's
    /// lettered subdivision (`frus1910` d153), and a file printed in words other than the four keeps the class alone
    /// (`frus1925v01` d27 and `frus1933v01` d291).
    @Test("A lone letter and another file in words keep their keys (L159)")
    func aLoneLetterAndAnotherFileInWordsKeepTheirKeys() {
        #expect(stored("File No. 825.415 A/44 A.") == "825.415A")
        #expect(stored("740.0011 Mutual Guarantee (Locarno)/25") == "740.0011")
        #expect(stored("740.0011 Four Power Pact/20") == "740.0011")
    }
}
