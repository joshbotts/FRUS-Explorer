// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import SourceNoteKit

// MARK: - FootnoteClassCandidateTests

/// Pins `FootnoteCitationScanner.classCandidates(inNote:)` — the #834 measurement detector.
///
/// ## Every fixture is a real clause from the corpus
/// They come from `Planning/decimal-channel-measurement-sample.json`, the 820-candidate sample the
/// 2026-08-20 measurement wrote, not from invention. That matters most for the negatives: the
/// false positives pinned below are ones the detector actually produced, and the boundary between
/// them and the genuine citations is the whole design.
///
/// ## What the evidence flags are for
/// The detector never decides whether a candidate is admissible — it records what made the clause
/// recognisable and lets the report price each rule. So these tests assert the FLAGS, not a
/// verdict. A future harvest picks a rule; this decides what a rule has to work with.
///
/// Version history:
///   1.0 — Session 2026-08-20: #834 commit 1
///   1.1 — 2026-11-29 (L72, index version 77): a class printed in a spelling the one spelling folds still carries
///          its serial
///   1.2 — 2026-12-19 (plan of record row L144, index version 79): a qualifier before the serial; a class filed
///          *in file* (the owner's answer 700); initials read as their capitals, and a qualifier printed in words
///          keyed as its initials (answer 698)
///   1.3 — 2026-12-21 (plan of record row L159, index version 80, the owner's answer 704): spaced capitals before a
///          year are read as their capitals too, and a source note reads initials and words as a footnote does
///   1.4 — 2026-12-21 (plan of record row L159, index version 80, the owner's answer 730): a qualifier glossed after a
///          class's dot is read with the class, and a class filed *in files* as one filed *in file* is; and a class
///          filed *in file* is read after a class with no serial
///   1.5 — 2026-12-22 (plan of record row L159, index version 80, the owner's answer 737): a class after a full stop
///          its clause keeps is read (the one at a clause's head after a parenthesis included), and a class read
///          with its serial is read as before; nothing is stored from the designations read so that are no files of
///          the Department's (*PREM 15/1768*, *PPS 27/1*, *JHK 6/18/1981*)
@Suite("Footnote class candidates (#834)")
struct FootnoteClassCandidateTests {

    private func candidates(_ note: String) -> [FootnoteClassCandidate] {
        FootnoteCitationScanner.classCandidates(inNote: note)
    }

    private func single(_ note: String) throws -> FootnoteClassCandidate {
        let found = candidates(note)
        #expect(found.count == 1, "fixture guard: expected one candidate, got \(found.count)")
        return try #require(found.first)
    }

    // MARK: - The three ways a clause identifies itself

    /// The post-war form, and the only one #834's mandated rule can see.
    @Test("A Central Files clause names the repository")
    func repositoryAnchorIsRecognised() throws {
        let c = try single("Department of State, Central Files, 411.3441/12–257")
        #expect(c.classKey == "411.3441")
        #expect(c.evidence.namesRepository, "the mandated anchor-first rule depends on this flag")
        #expect(!c.evidence.shapeOnly)
    }

    /// The pre-war form. **This is the rule the measurement found the mandated one cannot reach**:
    /// `central files` is post-war naming, and 159 volumes covering 1910–1945 yield ZERO
    /// repository-anchored candidates.
    @Test("A File No. label is recognised without any repository phrase")
    func fileNumberLabelIsRecognised() throws {
        let c = try single("File No. 763.72/10417")
        #expect(c.classKey == "763.72")
        #expect(c.evidence.namesFileNumber)
        #expect(!c.evidence.namesRepository, """
            This clause carries no repository phrase, which is exactly why the mandated rule \
            returns nothing pre-war. If this ever becomes true, the measurement's headline is stale.
            """)
    }

    /// The commonest pre-war shape: no label, no repository, just the file and the paper in it.
    @Test("A bare class with its document serial is recognised by the serial alone")
    func bareSerialIsRecognised() throws {
        let c = try single("793.94/9732")
        #expect(c.classKey == "793.94")
        #expect(c.evidence.carriesSerial)
        #expect(!c.evidence.namesRepository)
        #expect(!c.evidence.namesFileNumber)
        #expect(!c.evidence.shapeOnly, "the serial IS the self-identification here")
    }

    /// L72 gave every class one spelling (the owner's answer of 2026-11-29, "As proposed"), and the key the clause
    /// yields is that spelling: the serial is the class as the clause prints it, in any spelling the one spelling
    /// folds, before the slash. Measured on the first full index at version 77 with the one spelling, the literal test
    /// left 283 footnote citations without their serial, and the harvest refused every one.
    @Test("A class printed in a spelling the one spelling folds still carries its serial (L72)")
    func aReSpeltClassKeepsItsSerial() throws {
        let lower = try single("File no. 860c.01/198, not printed.")
        #expect(lower.classKey == "860C.01")
        #expect(lower.evidence.carriesSerial)
        let dashed = try single("file No. 462.00-R/12")
        #expect(dashed.classKey == "462.00R")
        #expect(dashed.evidence.carriesSerial)
        let glued = try single("file No. 740.0011EW/12–2443")
        #expect(glued.classKey == "740.0011-EW")
        #expect(glued.evidence.carriesSerial)
        let between = try single("file No. 856.E.00/12")
        #expect(between.classKey == "856E.00")
        #expect(between.evidence.carriesSerial)
        // Another class's serial is not this one's.
        #expect(try !single("file No. 860c.01 and 711.61/52").evidence.carriesSerial)
    }

    // MARK: - The boundary: what the serial requirement keeps out

    /// **The false positives the serial rule exists to exclude**, both produced by the shape-only
    /// rule on real corpus prose. A comma'd quantity has the shape of a class and no serial.
    @Test("Prose numbers are not serial-carrying, however class-shaped they look")
    func proseNumbersCarryNoSerial() {
        for note in ["total, 771,967",
                     "to deposit its quota of 2,500,000"] {
            for c in candidates(note) {
                #expect(!c.evidence.carriesSerial, """
                    "\(note)" yielded a serial-carrying candidate (\(c.classKey)). It is a number \
                    in prose; admitting it would put a fabricated file citation on a document.
                    """)
                #expect(c.evidence.shapeOnly, "\(note) is recognisable by shape and nothing else")
            }
        }
    }

    /// **The owner's correction, pinned.** A first pass read dotless keys as false positives and
    /// proposed requiring a dot. That was wrong: dotless decimal file numbers are real, the parser
    /// admits them deliberately, and `222` composes against the 1910–49 schedule as
    /// *Extradition / Ecuador*. Measured, the dot would have discarded 326 of 4,718 pre-war
    /// candidates to exclude 28 external ones.
    @Test("A dotless class with a serial is a real citation, not a false positive")
    func dotlessClassWithSerialIsAdmitted() throws {
        let c = try single("222/4")
        #expect(c.classKey == "222")
        #expect(c.evidence.carriesSerial, """
            Dotless decimal file numbers are real — 222 is class 2 (Extradition), country 22 \
            (Ecuador). Requiring a dot here would drop genuine pre-war citations.
            """)
    }

    // MARK: - Refusals are recorded, never applied

    /// The detector records what the harvest's guards would say and leaves the decision to the
    /// report — a measurement that silently dropped refused clauses could not price the refusal.
    ///
    /// The fixture uses a REAL absence shape. `absenceRegex` wants *found / located / identified /
    /// retained / extant*, or *no record|copy|text|trace|indication* — **"Not printed" matches none
    /// of them**, which a first version of this test got wrong.
    ///
    /// It also needs the COMMA. Two different splits are in play and confusing them wastes an
    /// afternoon: a *clause* breaks on parentheses, semicolons and sentence-ending periods, while
    /// `decimalClassLocation` scans the *comma segments* inside one clause and needs the class to
    /// LEAD a segment. So `no record of 611.93/4-1956` yields nothing at all — the class sits
    /// mid-prose — whereas the comma form below puts the absence phrase and the class in the same
    /// clause and different segments, which is the shape the guard is actually for.
    @Test("An absence claim in the same clause is recorded as refused, not dropped")
    func absenceClaimIsRecordedNotDropped() throws {
        let found = candidates("no record was found, 611.93/4–1956")
        let c = try #require(found.first, "the candidate must survive so its refusal can be counted")
        #expect(c.refusal == "absenceClaim", """
            An absence-shaped clause must carry a refusal REASON rather than vanish. Dropping it \
            here would make the guard's cost invisible — the measurement exists to price refusals, \
            not to apply them.
            """)
    }

    /// **The per-clause rule, pinned.** #784 refuses absence claims per CLAUSE, not per note,
    /// precisely so `Not printed. (Truman Library, Papers of Clark M. Clifford)` still lands. The
    /// same split protects a decimal citation sitting beside an absence phrase — the citation is in
    /// its own clause and is not refused by its neighbour.
    @Test("An absence phrase in a NEIGHBOURING clause does not refuse the citation")
    func absenceInAnotherClauseDoesNotRefuse() throws {
        let found = candidates("no record was found (Department of State, Central Files, 611.93/4–1956)")
        let c = try #require(found.first { $0.classKey == "611.93" },
                             "fixture guard: the citation clause must still yield its candidate")
        #expect(c.refusal == nil, """
            The citation sits in its own clause and must survive its neighbour's absence phrase. \
            Refusing per NOTE would lose it — that is the defect the per-clause rule exists to \
            avoid, and 140 references corpus-wide depend on it.
            """)
    }

    // MARK: - Shape

    // MARK: - A qualifier before the serial (L144)

    /// The candidate a note yields for `key`, which must be one: a long note may yield other, shape-only ones.
    private func candidate(_ key: String, in note: String) throws -> FootnoteClassCandidate {
        let found = candidates(note).filter { $0.classKey == key }
        #expect(found.count == 1, """
            fixture guard: expected one candidate for \(key), got \(found.count) of \(candidates(note).map(\.classKey))
            """)
        return try #require(found.first)
    }

    /// A class whose qualifier stands between it and the item's slash carries its serial too (plan of record row L144,
    /// a finding of L72's, index version 79). Each note is the corpus's own. With a dash, the file is the class and
    /// its qualifier, or the class alone where the qualifier is a name (`110.12–McG`); spaced, of one word or
    /// several, with a year or none, it is the file a source note's class reads it as. The four qualifiers the corpus
    /// prints both in words and in initials are keyed by their initials
    /// (`FootnoteCitationScanner.givingQualifiersAsInitials(_:)`, the owner's answer 698), in a source note too since
    /// version 80 (the owner's answer 704). Until version 79 the qualifier hid the serial, and the harvest refused each
    /// as a number with none.
    @Test("A class whose qualifier stands before the slash carries its serial (L144)", arguments: [
        // A dash: frus1952-54v16 d12, note 1; frus1951v06p1 d304, note 1; frus1950v04 d716, note 2; frus1950v03
        // d467, note 3; frus1961-63v20 d296, note 2, whose qualifier is a name.
        ("Earliest notification probable date their arrival Washington will aid our planning.” (396.1–GE/2–2754)",
         "396.1-GE"),
        ("Can you give me any info on this subject which might be useful?” (751G.5–MSP/12–1451) From mid-November "
            + "1951 to February 1952, heavy fighting occurred in the area of Hoa-Binh, southwest of Hanoi, and "
            + "elsewhere in northern Viet-Nam.", "751G.5-MSP"),
        ("The custom had apparently been a wartime innovation, and as Stalin was not technically the Head of State "
            + "the Department saw no reason to continue the practice. (711.11–TR/11–650)", "711.11-TR"),
        ("Regarding the text of the British proposal, transmitted in Secto 76, not printed (396.1–LO/5–250), see "
            + "Secto 85 and footnotes thereto, infra.", "396.1-LO"),
        ("Telegram 492 to Léopoldville, September 25, informed Gullion that it had been decided that McGhee’s visit "
            + "should take place without delay and that he would arrive in the evening of September 25. (Ibid., "
            + "110.12–McG/9–2462)", "110.12"),
        // A space and one word: frus1946v07 d556, note 86. (frus1943 d237's note 4, which prints one file spelt both
        // ways, has a test of its own below.)
        ("George Wadsworth, then detailed to the Department as NEA liaison officer to the American delegation (501.BB "
            + "Palestine/9–2746).", "501.BB"),
        // Several words, and a year: frus1944v01 d15, note 42; frus1940v02 d493, note 69; frus1933-39 d747, note 5;
        // and frus1942v05 d276, note 8. A qualifier the corpus prints both in words and in initials is keyed by its
        // initials (the owner's answer 698).
        ("the Ambassador requested further instructions on the subject (740.00119 European Advisory "
            + "Commission/56).", "740.00119-EAC"),
        ("accepts no responsibility whatsoever for contents of the message.” (740.0011 European War/7345a)",
         "740.0011-EW"),
        ("for another Tass accusation that “submarines of other states were finding refuge in Baltic ports”. "
            + "(740.0011 European War 1939/496)", "740.0011-EW"),
        ("In telegram No. 336, January 23, 1942, 8 p.m., Ambassador Winant reported that the Ministry of Economic "
            + "Warfare agreed to all points raised in this telegram (740.00112A EW 1939/6499).", "740.00112A-EW"),
    ] as [(String, String)])
    func aQualifierBeforeTheSlashKeepsTheSerial(note: String, key: String) throws {
        let c = try candidate(key, in: note)
        #expect(c.evidence.carriesSerial, "\(key) was read with no serial in: \(note)")
        #expect(c.refusal == nil, "\(key) was refused as \(c.refusal ?? "nil")")
    }

    /// `frus1943` d237's note 4 prints one file in words and in initials, and both clauses are keyed as its initials
    /// (the owner's answer 698), each with its serial. Until version 80 a source note read the words as the class alone
    /// (`740.00119`), which would have made the note name two files; it reads them as their initials since (the owner's
    /// answer 704).
    @Test("One file printed in words and in initials is one key, twice (L144)")
    func oneFileInWordsAndInInitialsIsOneKeyTwice() {
        let note = "“He [Roosevelt] directed that it be repeated to you for your information but not for action.” "
            + "(740.00119 European War 1939/7–3043; 740.00119 EW/8–143)"
        let found = candidates(note)
        let initials = found.filter { $0.classKey == "740.00119-EW" }
        #expect(initials.count == 2, "got \(found.map(\.classKey))")
        #expect(!found.contains { $0.classKey == "740.00119" }, "got \(found.map(\.classKey))")
        #expect(initials.allSatisfy { $0.evidence.carriesSerial && $0.refusal == nil })
    }

    /// The qualifier is read only where the class reader reads it as the clause's file: another class's qualifier
    /// still carries no serial for this one, as L72's test above has it for another class's slash.
    @Test("A qualifier before another class's slash is not this class's serial (L144)")
    func anotherClassesQualifierIsNotTheSerial() throws {
        #expect(try !single("file No. 860c.01 and 711.61 Palestine/52").evidence.carriesSerial)
        #expect(try !single("file No. 860c.01 and 396.1–GE/2–2754").evidence.carriesSerial)
    }

    // MARK: - The Commission's own file (L144)

    /// The American Commission to Negotiate Peace's classes are its own scheme (RG 256), which a source note keeps out
    /// of its class column (decision 341); a footnote's row has no record group to tell them apart by, so a class read
    /// after the Commission's designation is refused (plan of record row L144, a finding of L72's, index version 79).
    /// `frus1919Parisv08` d5's note 6 prints the designation with a comma, and the harvest stored `181.213302` as
    /// the Department's class.
    @Test("A class printed after the Commission's designation is refused as its file (L144)")
    func theCommissionsFileIsRefused() throws {
        let c = try candidate("181.213302", in: "The English text filed under Paris Peace Conf, 181.213302/2 has been "
            + "substituted for the French text which accompanies the minutes as appendix C to HD–46.")
        #expect(c.refusal == "commissionFile")
    }

    /// The designation's own full stop ends no sentence: `frus1919Parisv01` d111's note 22 cites the Department's file
    /// and then the Commission's, and cut after *Conf.*, the Commission's number stood in a clause of its own, which
    /// the harvest took for the Department's file `184.21`. Kept whole, the clause is the class reader's to read as
    /// one citation, and it reads no Department class from it; were it to read one, the Commission's designation
    /// before the number refuses it.
    @Test("The designation's full stop keeps the Commission's number in its clause (L144)")
    func theDesignationsFullStopEndsNoSentence() throws {
        let note = "Sent as telegram No. 88, Nov. 29, 1918, 1 p.m., to the Ambassador in France, for Colonel House "
            + "(file No. 033.1140/255a). In a telegram of Dec. 11, 1918, the name of Charles Swem, the President’s "
            + "stenographer, was added to this list (file No. Paris Peace Conf. 184.21/22b)."
        let department = try candidate("033.1140", in: note)
        #expect(department.refusal == nil && department.evidence.carriesSerial)
        #expect(candidates(note).map(\.classKey) == ["033.1140"])
        #expect(FootnoteCitationScanner.clauses(of: note).contains("file No. Paris Peace Conf. 184.21/22b"),
                "\(FootnoteCitationScanner.clauses(of: note))")
        #expect(FootnoteCitationScanner.namesTheCommissionsFile("file No. Paris Peace Conf. 184.21/22b", key: "184.21"))
        // *Conf.* anywhere else still ends its sentence, and so does the designation before a word.
        #expect(FootnoteCitationScanner.marksTheCommissionsNumber("file No. Paris Peace Conf", rest: " 184.21/22b)"))
        #expect(!FootnoteCitationScanner.marksTheCommissionsNumber("delegates to the Paris Peace Conf",
                                                                   rest: " The next day"))
        #expect(!FootnoteCitationScanner.marksTheCommissionsNumber("the Hague Conf", rest: " 12 delegates"))
    }

    // MARK: - A class filed "in file" (L144, the owner's answer 700)

    /// A class at the end of a sentence of prose, after *in file* or *in Department of State file*, is read, with its
    /// serial and no refusal (plan of record row L144, found outside its row; the owner's answer 700, index version
    /// 79). Each text is the corpus's own, as the parser gives it: `frus1951v04p1` d283's note 3; the last sentence of
    /// `frus1952-54v03` d166's note 2; `frus1950v03` d357's note 3, whose file has a qualifier; the last sentence of
    /// `frus1951v04p1` d164's note 5; and `frus1951v04p2` d372's note 2. The last two print a qualifier the volume
    /// glosses (`751.5–<gloss>MAP</gloss>/4–1651`), with a space each side in the note's text, and d372's has a
    /// hyphen before the phrase (*aide-mémoire*) that the serial test must not read.
    @Test("A class filed in file at the end of a sentence is read (L144)", arguments: [
        ("A memorandum of this conversation is in file 740.00/6–2051.", "740.00"),
        ("A copy of Mr. Morton’s letter to Senator Jenner is in Department of State file 315.3/7–1654.", "315.3"),
        ("A memorandum of their conversation, not printed, is in file 396.1–LO/5–1550.", "396.1-LO"),
        ("All of the above telegrams are in file 751.5– MAP /4–1651.", "751.5-MAP"),
        ("The aide-mémoire summarized here, dated January 26, is in file 768.5– MAP /1–2651.", "768.5-MAP"),
    ] as [(String, String)])
    func aClassFiledInFileIsRead(note: String, key: String) throws {
        let c = try candidate(key, in: note)
        #expect(c.evidence.carriesSerial, "\(key) was read with no serial in: \(note)")
        #expect(c.refusal == nil, "\(key) was refused as \(c.refusal ?? "nil")")
    }

    /// The phrase is an anchor only before a dotted class and its item: a case number, a bare phrase and a class
    /// with no item give nothing, and an absence claim is still refused.
    @Test("In file reads only a dotted class with its item (L144)")
    func inFileReadsOnlyADottedClassWithItsItem() {
        #expect(FootnoteCitationScanner.classAfterInFile("The despatch is in file 774/12.") == nil)
        #expect(FootnoteCitationScanner.classAfterInFile("No copy of it is in the Department's files.") == nil)
        #expect(FootnoteCitationScanner.classAfterInFile("The figure is in file 740.00 of the Embassy.") == nil)
        #expect(FootnoteCitationScanner.classAfterInFile("It is in file 740.00/6–2051.") == "740.00")
        #expect(candidates("No copy has been found in file 740.00/6–2051.").map(\.refusal) == ["absenceClaim"])
    }

    /// The phrase takes a qualifier spaced from the class, as the spaced spelling prints it, and keeps its case, so a
    /// word in lower case after a class is prose (the owner's answer 698). The sentence is the corpus's own: the last
    /// of `frus1949v03` d457's note 1.
    @Test("In file takes a qualifier spaced from the class (L144)")
    func inFileTakesASpacedQualifier() throws {
        let note = "Copies of these two papers are in file 740.00119 Council/4–2249 and 2549."
        let c = try candidate("740.00119", in: note)
        #expect(c.evidence.carriesSerial)
        #expect(c.refusal == nil)
        #expect(FootnoteCitationScanner.textAfterInFile("The figure is in file 711.00 the despatch of/12.") == nil)
    }

    /// *In files* is read as *in file* is (plan of record row L159, the owner's answer 730, index version 80). Each
    /// text is the corpus's own: `frus1950v03` d701's note 1; `frus1950v05` d823's note 3, after *in Department of
    /// State files*; and the second sentence of `frus1950v04` d206's note 8, which names two files and gives the first,
    /// as a clause does. The body notes print a class with its item after *in files* 26 times, and a full index at
    /// version 79 stored 4 of them. An absence claim and a phrase with no class after it still give nothing.
    @Test("A class filed in files is read as one in file is (L159)", arguments: [
        ("Memoranda of conversation for Secretary Acheson’s discussion with Ambassador Franks on January 20 and with "
            + "Mr. Hoffman on January 23, neither printed, are in files 411.409/1–2050 and 1–2350.", "411.409"),
        ("The memoranda recording these conversations of November 16 and 17, not printed, the first prepared on "
            + "November 16 by T. W. Simons of the Office of South Asian Affairs and the second prepared on November 17 "
            + "for the Secretary’s signature by T. E. Weil, Assistant Chief of that Office, are in Department of State "
            + "files 357.AB/11–1650 and 11–1750.", "357.AB"),
        ("Memoranda of conversation with Webb and Acheson, not printed, are in files 611.63/10–1150 and "
            + "763.00/10–1150.", "611.63"),
    ] as [(String, String)])
    func aClassFiledInFilesIsRead(note: String, key: String) throws {
        let c = try candidate(key, in: note)
        #expect(c.evidence.carriesSerial, "\(key) was read with no serial in: \(note)")
        #expect(c.refusal == nil, "\(key) was refused as \(c.refusal ?? "nil")")
        #expect(candidates(note).map(\.classKey) == [key], "\(candidates(note).map(\.classKey))")
        #expect(FootnoteCitationScanner.classAfterInFile("No copy has been found in Department of State files or at "
            + "the Truman Library.") == nil)
        #expect(candidates("No copy has been found in files 740.00/6–2051.").map(\.refusal) == ["absenceClaim"])
    }

    /// A class filed *in file* is read where the class read first in its clause has no serial (plan of record row
    /// L159, the owner's answer 730, index version 80): `frus1950v04` d203's note 1 opens its clause on a minutes'
    /// number, *ALCO /M (50) 131*, which the class reader reads as the class `131` with no item, and version 79 read
    /// no further. A class read with its serial keeps its place, and one with none keeps it where no dotted class and
    /// item follow the phrase.
    @Test("A class filed in file is read after a class with no serial (L159)")
    func aClassFiledInFileIsReadAfterOneWithNoSerial() throws {
        let note = "Not found in Department of State files; however the minutes of this meeting, ALCO /M (50) 131, are "
            + "in file 763.0221/11–750."
        let c = try candidate("763.0221", in: note)
        #expect(c.evidence.carriesSerial)
        #expect(c.refusal == nil, "763.0221 was refused as \(c.refusal ?? "nil")")
        #expect(candidates(note).map(\.classKey) == ["763.0221"], "\(candidates(note).map(\.classKey))")
        #expect(candidates("711.00/1–150, and the reply is in file 740.00/1–250").map(\.classKey) == ["711.00"])
        let caseNumber = candidates("the minutes of this meeting, ALCO /M (50) 131, are in file 774/12.")
        #expect(caseNumber.map(\.classKey) == ["131"] && caseNumber.allSatisfy { !$0.evidence.carriesSerial },
                "\(caseNumber.map { ($0.classKey, $0.evidence.carriesSerial) })")
    }

    // MARK: - A qualifier glossed after a class's dot (L159, the owner's answer 730)

    /// A qualifier the volume glosses directly after a class's dot stays in the class's clause and is joined to it, so
    /// the class is read with its serial (plan of record row L159, the owner's answer 730, index version 80). The
    /// volumes print `501.<gloss>BC</gloss>/4–1248`, and the note's text has a space each side of the gloss. Each text
    /// is the corpus's own: `frus1948v05p1` d252's note 2, after *in Department of State file*; `frus1949v04` d282's
    /// note 2, in parentheses; the first sentence of `frus1946v01` d194's note 69, after a telegram's time, whose full
    /// stops the class reader alone would have taken for the class's extension (`501-BC`); part of `frus1950v05` d466's
    /// note 1, whose first print has no item and still gives nothing; and `frus1946v08` d133's note 66, whose class
    /// has an extension and is joined by a dash, as 157 source notes key the file. Until version 80 each was cut after
    /// the dot, and the class ended its clause with no serial (`501`). The candidate keeps its clause as printed.
    @Test("A qualifier glossed after a class's dot is read with the class (L159)", arguments: [
        ("The March 30 draft was, according to a summary statement by Tsiang in the 284th meeting of the Security "
            + "Council on April 17, the third revised draft resolution since the one he had submitted on March 18. "
            + "(SC, 3rd yr., No. 59, pp. 4–5) A copy of the March 30 draft, not printed, is in Department of State "
            + "file 501. BC /4–1248. It was followed by further revisions and was not presented in the Security "
            + "Council.",
         "501.BC", "file 501. BC /4–1248"),
        ("In this telegram, not printed, Kohler summarized the Tass account from New York as it appeared in the Soviet "
            + "press dealing with the Security Council’s meeting of February 17 in which Malik expressed the "
            + "agreement of the Soviet Union for the nomination of Flückiger as Governor of the Free Territory of "
            + "Trieste (501. BC /2–1949).",
         "501.BC", "501. BC /2–1949"),
        ("The Department had already sent a draft statement for use in introducing the resolution in the Security "
            + "Council (telegram 48, May 6, 8 p.m., 501. BC /5–646).",
         "501.BC", "8 p.m., 501. BC /5–646"),
        ("These messages, as well as the replies from the various posts, are filed under 357. AC in the Department of "
            + "State files. The Department concluded, on May 23, that “USG approach Arab Govts on behalf negots "
            + "proposed by PCC appears inadvisable. Missions may in discretion offer informal encouragement.” "
            + "(Circular telegram of 2 a. m., 357. AC /5–2350)",
         "357.AC", "2 a. m., 357. AC /5–2350"),
        ("The Soviet Chargé (Novikov) replied on February 7, 1946, that the Soviet representative to the Far Eastern "
            + "Commission would be present on February 20 (740.00119. FEAC /2–746).",
         "740.00119-FEAC", "740.00119. FEAC /2–746"),
    ] as [(String, String, String)])
    func aQualifierGlossedAfterTheDotIsRead(note: String, key: String, printed: String) throws {
        let c = try candidate(key, in: note)
        #expect(c.evidence.carriesSerial, "\(key) was read with no serial in: \(note)")
        #expect(c.refusal == nil, "\(key) was refused as \(c.refusal ?? "nil")")
        #expect(c.clause.contains(printed), "the clause is \(c.clause)")
        #expect(candidates(note).map(\.classKey) == [key], "\(candidates(note).map(\.classKey))")
    }

    /// Only a class's digits before the full stop, and two to six capitals and the item's slash after it, keep the
    /// clause whole: a year, capitals with no slash after them, and a word in title case still end the sentence. The
    /// join is the class reader's, by the class's own extension, and leaves capitals with no slash after them as they
    /// are printed.
    @Test("Only a class's dot before glossed capitals and the item's slash keeps its clause (L159)")
    func onlyAClassDotBeforeCapitalsAndTheSlashKeepsItsClause() {
        #expect(FootnoteCitationScanner.marksAGlossedQualifier("is in Department of State file 501",
                                                               rest: " BC /4–1248. It was"))
        #expect(FootnoteCitationScanner.marksAGlossedQualifier("740.00119", rest: " FEAC /2–746)."))
        #expect(!FootnoteCitationScanner.marksAGlossedQualifier("are filed under 357",
                                                                rest: " AC in the Department of State files."))
        #expect(!FootnoteCitationScanner.marksAGlossedQualifier("the resolution adopted in 1949", rest: " UN /12"))
        #expect(!FootnoteCitationScanner.marksAGlossedQualifier("telegram 501", rest: " The Secretary/"))
        #expect(FootnoteCitationScanner.clauses(of: "A copy, not printed, is in Department of State file 501. BC "
            + "/4–1248. It was followed by further revisions.")
            .contains("A copy, not printed, is in Department of State file 501. BC /4–1248"))
        #expect(FootnoteCitationScanner.joiningGlossedQualifier("8 p.m., 501. BC /5–646") == "8 p.m., 501.BC /5–646")
        #expect(FootnoteCitationScanner.joiningGlossedQualifier("740.00119. FEAC /2–746") == "740.00119-FEAC /2–746")
        #expect(FootnoteCitationScanner.joiningGlossedQualifier("filed under 357. AC in the files")
            == "filed under 357. AC in the files")
    }

    // MARK: - A class after a full stop its clause keeps (L159, the owner's answer 737)

    /// A class after a full stop its clause keeps because it ends no sentence is read (plan of record row L159, the
    /// owner's answer 737, index version 80): an abbreviation's, an initial's, a one-digit date's, or the one at the
    /// head of a clause after a closing parenthesis, which follows no word. The class reader ends a sentence at every
    /// full stop before a space and a capital and reads the first, so until version 80 each of these clauses gave no
    /// class; version 80 stores 107 such citations, in 35 volumes. Each text is the corpus's own: part
    /// of `frus1949v06` d705's note 2, after *Mr.*; part of `frus1943CairoTehran` d306's note 1, after an initial;
    /// `frus1913` d768's note 1, whose class is labelled; `frus1950v05` d181's note 8, after *U.S.*; `frus1955-57v17`
    /// d208's note 2, after a date of one digit; part of `frus1961-63v22` d355's note 8, after an initial and before
    /// *ibid.*; part of `frus1950v05` d516's note 3, whose class the volume glosses; and `frus1918Russiav03` d116's
    /// note 1, whose clause opens on the full stop after a parenthesis. Three of these notes, d306's, d768's and
    /// d116's, sit on a document's heading, which the index does not store. The candidate keeps its clause as printed.
    @Test("A class after a full stop its clause keeps is read (L159)", arguments: [
        ("Mr. Satterthwaite “made no comment other than to emphasize the fact that the note had been delivered under "
            + "the instructions of the President.” (Memorandum of conversation by Mr. Satterthwaite, 867N.01/5–3049)",
         "867N.01", "by Mr. Satterthwaite, 867N.01/5–3049"),
        ("The text as typed was dictated by Hopkins to Warrant Officer Cornelius in the solarium of the President’s "
            + "villa on the afternoon of November 24, 1943 (letter from Albert M. Cornelius to the Historical Office, "
            + "023.1/3–257).",
         "023.1", "letter from Albert M. Cornelius"),
        ("Acknowledged Oct. 7, 1911, by the Acting Secretary of State, Mr. Adee, File No. 882.42/6.",
         "882.42", "Mr. Adee, File No. 882.42/6"),
        ("This communication, dated May 29 and delivered May 30, from the Acting Representative of the United States "
            + "at the United Nations, expressed the hope “that the countries of Eastern Europe … will be reminded of "
            + "the right of Greek children involuntarily in their midst to return to … their own country” (telegram "
            + "279, May 29, to the U.S. Mission at the United Nations, 781.00/5–2950, also, U.N. doc. A/1284).",
         "781.00", "to the U.S. Mission"),
        ("Eban and Shiloah met with Herter, Phleger, Rountree, Wilcox, and Bergus at 10:30 a.m. on March 9. A "
            + "memorandum of that conversation by Bergus is ibid., 684A.86/3–957, attached to a covering note from "
            + "Herter to Goodpaster. See footnote 4, Document 203.",
         "684A.86", "on March 9. A memorandum"),
        ("(Memorandum from Harriman to U. Alexis Johnson, May 29: ibid., 794C.0221/5-2962)",
         "794C.0221", "U. Alexis Johnson"),
        ("Steps should be taken by the Assembly to make it clear that peace talks should be held directly between Arab "
            + "and Israeli representatives, under the guidance of the PCC, and that they should begin at a set date "
            + "(Mr. Day’s memorandum of conversation, 357. AC /8–250).",
         "357.AC", "Mr. Day’s memorandum of conversation, 357. AC /8–250"),
        ("The same, on the same date, to the diplomatic representatives in Great Britain (No. 3289, for "
            + "Sheldon, No. 1787), Japan (No. 151), and Sweden (No. 1355, for Owen, No. 120), and to the Consul at "
            + "Vladivostok (for Heid, No. 44). File Nos. 661.119/3420, 304g, 304h, and 861.51/451c.",
         "661.119", "File Nos. 661.119/3420"),
    ] as [(String, String, String)])
    func aClassAfterAKeptStopIsRead(note: String, key: String, printed: String) throws {
        let c = try candidate(key, in: note)
        #expect(c.evidence.carriesSerial, "\(key) was read with no serial in: \(note)")
        #expect(c.refusal == nil, "\(key) was refused as \(c.refusal ?? "nil")")
        #expect(c.clause.contains(printed), "the clause is \(c.clause)")
        #expect(candidates(note).map(\.classKey) == [key], "\(candidates(note).map(\.classKey))")
    }

    /// A clause the class reader reads with its serial is read as before, so reading a clause whole moves no class
    /// (plan of record row L159, the owner's answer 737): a class before the abbreviation is still its clause's first,
    /// a class filed *in file* after one is still the one read, and a class's own initials, joined before either
    /// reading, are read as before. A Subject-Numeric designation printed with no serial is admitted so, and is kept
    /// as read: `frus1969-76v40` d315's note 3 files a copy under *POL 28 GER B.*, a full stop its clause keeps, and
    /// a file printed after it in the clause is not read in its place. A number read whole that is no class the chain
    /// admits is still refused, so nothing is stored from it: the Combined Chiefs' papers in `frus1945Berlinv01`
    /// d479's note 3 (*C. C. S., 866/2*) and the Joint Chiefs' files in `frus1964-68v19` d337's note 2 (*JCS Files,
    /// 898/392*) give the dotless `866` and `898`, which the shared vocabulary does not key. Nor is anything stored
    /// from a designation read whole that is no file of the Department's: the British record *PREM 15/1768*, after
    /// *U.S.* (`frus1969-76v25` d363's note 2); and, where a clause opens on the full stop after a parenthesis, a
    /// Policy Planning Staff paper (*PPS 27/1*, `frus1948v03` d66's note 1) and initials with a date
    /// (*JHK 6/18/1981*, `frus1981-88v41` d49's note 5). The chain refuses each as a Subject-Numeric designation whose
    /// clause names no Central Files.
    @Test("Reading a clause whole moves no class read with its serial (L159)")
    func readingAClauseWholeMovesNoClass() throws {
        #expect(candidates("711.00/1–150, memorandum by Mr. Smith, 740.00/2–250").map(\.classKey) == ["711.00"])
        #expect(candidates("Memorandum by Mr. Smith, 711.00/1–150, is in file 740.00/2–250").map(\.classKey)
            == ["740.00"])
        #expect(candidates("Memorandum by Smith, 740.0011 E. W. 1939/4356").map(\.classKey) == ["740.0011-EW"])
        let designation = "Another copy is in the National Archives, RG 59, Central Files 1970–73, POL 28 GER B."
        #expect(candidates("Attached but not printed. " + designation + " See footnote 5, Document 271.")
            .map(\.classKey) == ["POL 28 GER B"])
        #expect(candidates(designation + " The telegram is in 762.00/3–2070.").map(\.classKey) == ["POL 28 GER B"])
        let verdict = FootnoteIbidGapWalker.shippedAdmissionVerdict(composes: { _ in true })
        let papers = "A note by the Secretaries of the Combined Chiefs of Staff dated August 1 (C. C. S. 866/3) "
            + "recorded that the Combined Chiefs of Staff had approved the recommendation in C. C. S. 866/1 as amended "
            + "by C. C. S., 866/2 (see document No. 480) and that the message to Alexander had been dispatched on July "
            + "20."
        let files = "The “Report of the JCS Fact Finding Team: USS Liberty Incident, 8 June 1967,” undated, consisting "
            + "of an introduction, findings of fact, recommendations, and 6 annexes, one of which includes 77 "
            + "messages, is attached to the source text as Appendix B. A copy is also in JCS Files, 898/392. The "
            + "fact-finding team was headed by Major General Joseph R. Russ, USA."
        let paper = "Lovett is apparently referring here to his hope to clear with the President on April 7 a revised "
            + "statement on Western Union designated as Policy Planning Staff paper PPS 27/1. This report had "
            + "developed out of a blending of the contents of PPS 27 of March 23 (p. 61) and the undated working paper "
            + "(p. 72) referred to in the minutes of the sixth meeting of the security talks on April 1. The revision "
            + "and combination of these two, adapted to the format of the PPS report, was discussed by Hickerson, "
            + "Henderson, Rusk, Achilles, Butler and Lovett on the morning of April 6. Final alterations were made and "
            + "the paper was returned to Lovett by Butler that afternoon (memo dated April 6, not printed: "
            + "840.00/4–648). Records found in the Department of State files do not indicate whether Lovett was able "
            + "to clear the paper with the President. On April 9, Lovett forwarded this latest draft, designated PPS "
            + "27/1 and dated April 6, 1948, to the National Security Council as a working paper in the Department on "
            + "which neither he nor the Secretary had taken a position (letter, Lovett to Souers, not printed: "
            + "840.00/4–648). PPS 27/1 not printed: 840.20/4–648."
        let record = "Schlesinger discussed the use of military force to secure Middle East oil during bilateral "
            + "meetings on energy issues with members of the NATO Nuclear Planning Group, November 5–8. (Telegram 4914 "
            + "from The Hague, November 8; National Archives, RG 59, Central Foreign Policy Files) According to a U.K. "
            + "account of a November 15 meeting between Schlesinger and Ambassador Cromer, Schlesinger again stated "
            + "that the U.S. Government seriously contemplated using military force to secure oil fields in the Middle "
            + "East, including launching airborne troops to seize fields in Saudi Arabia, Kuwait, and Abu Dhabi, but "
            + "only as a “last resort.” The U.K. memorandum, dated December 12, is in the Public Records Office, PREM "
            + "15/1768. It was publicly released on January 1, 2004, and reported in The New York Times the next day. "
            + "See also Foreign Relations, 1969–1976, volume XXXVI, Energy Crisis, 1969–1974, Document 244."
        let initials = "Kelly checked the approve option and wrote: “(Amb. Stoessel will raise at a future lunch with "
            + "Dobrynin). JHK 6/18/1981.”"
        for note in [papers, files, paper, record, initials] {
            #expect(candidates(note).allSatisfy { verdict($0) != nil },
                    "\(candidates(note).map { ($0.classKey, verdict($0) ?? "admitted") })")
        }
    }

    /// Reading a clause whole leaves out only a full stop before a space and a capital, the stop the class reader takes
    /// for a sentence's end: an abbreviation's and an initial's go (part of `frus1946v01` d49's note 40), a class's
    /// initials, joined before, are not there to go, and a full stop before a space and a lower-case letter or a digit
    /// stays (part of `frus1949v06` d537's note 1).
    @Test("Reading a clause whole leaves out only the stops the class reader cuts at (L159)")
    func readingAClauseWholeLeavesOutOnlyKeptStops() {
        #expect(FootnoteCitationScanner.keepingStops("between Mr. C. M. Marcy of the Department and Mr. Samuel "
            + "DePalma of the Delegation staff, June 18, 501.AC/5–2846")
            == "between Mr C M Marcy of the Department and Mr Samuel DePalma of the Delegation staff, June 18, "
            + "501.AC/5–2846")
        #expect(FootnoteCitationScanner.keepingStops("in telegram 356, March 17, 2:50 p. m., 501.BB Palestine/3–1749")
            == "in telegram 356, March 17, 2:50 p. m., 501.BB Palestine/3–1749")
        #expect(FootnoteCitationScanner.keepingStops(FootnoteCitationScanner.joiningInitials(
            "Memorandum by Mr. Smith, 740.0011 E. W. 1939/4356")) == "Memorandum by Mr Smith, 740.0011 EW 1939/4356")
    }

    // MARK: - Initials after a class (L144, the owner's answer 698)

    /// Initials printed after a class are read as the capitals they stand for, not as the class's lettered
    /// subdivision (plan of record row L144; the owner's answer 698): each print is keyed as its undotted print is,
    /// and the candidate keeps its clause as printed. The dotted prints are the corpus's own. Spaced capitals before a
    /// year are read so too since version 80 (plan of record row L159): two source notes print them, `frus1941v02`
    /// d86 and `frus1944v02` d110, and no footnote the index stores a class for. So are spaced capitals after the
    /// class's dash: `frus1951v03p1` d588 prints the file `396.1-PA` as *396.1–P A/3–451*, and `frus1955-57v04` d78
    /// as *Ibid., 396.1–P A/12–1857*, both of which version 79 stored as `396.1P-A`.
    @Test("Initials after a class are read as the capitals they stand for (L144)", arguments: [
        ("740.0011 E. W. 1939/4356", "740.0011 EW 1939/4356", "740.0011E"),
        ("811.111 U. S. S. R./549", "811.111 USSR/549", "811.111U"),
        ("893.00 P. R. Shanghai/74", "893.00 PR Shanghai/74", "893.00P"),
        ("832.00 T A/3–1054", "832.00 TA/3–1054", "832.00T"),
        ("740.0011 E W 1939/7908½", "740.0011 EW 1939/7908½", "740.0011E"),
        ("396.1–P A/3–451", "396.1–PA/3–451", "396.1P-A"),
        ("Ibid., 396.1–P A/12–1857", "Ibid., 396.1–PA/12–1857", "396.1P-A"),
    ] as [(String, String, String)])
    func initialsAfterAClassAreReadAsTheirCapitals(printed: String, undotted: String, letterKey: String) throws {
        let joined = try #require(FootnoteCitationScanner.classCandidate(inClause: printed))
        let plain = try #require(FootnoteCitationScanner.classCandidate(inClause: undotted))
        #expect(joined.classKey == plain.classKey, "\(printed) is keyed \(joined.classKey), \(undotted) \(plain.classKey)")
        #expect(joined.classKey != letterKey)
        #expect(joined.evidence.carriesSerial == plain.evidence.carriesSerial)
        #expect(joined.clause == printed)
    }

    /// A qualifier the corpus prints after a class both in words and in initials is keyed as its initials are, so one
    /// file is stored under one key (plan of record row L144; the owner's answer 698), and European War and Pacific
    /// War stay apart. Every print is the corpus's own, in words and then in initials: `frus1939v01` d445's note 52
    /// and `frus1940v01` d389's note 59; `frus1942v01` d738's note 97 and `frus1943v03` d885's note 85;
    /// `frus1933-39` d612's note 2g and `frus1940v03` d260's note 36; `frus1944v01` d15's note 42 and d9's note 35.
    /// The words may follow a dash: `frus1941v01` d751's note 54.
    @Test("A qualifier printed in words is keyed as its initials are (L144)", arguments: [
        ("740.0011 European War 1939/371a", "740.0011 E. W. 1939/4356"),
        ("740.0011–European War 1939/13538", "740.0011 E. W. 1939/4356"),
        ("740.00115A Pacific War/213", "740.00115A P.W./10–2743"),
        ("700.00116 Moral Embargo/1", "700.00116 M. E./148a"),
        ("740.00119 European Advisory Commission/56", "740.00119 EAC/101"),
    ] as [(String, String)])
    func aQualifierInWordsIsKeyedAsItsInitials(words: String, initials: String) throws {
        let w = try #require(FootnoteCitationScanner.classCandidate(inClause: words))
        let i = try #require(FootnoteCitationScanner.classCandidate(inClause: initials))
        #expect(w.classKey == i.classKey, "\(words) is keyed \(w.classKey), \(initials) \(i.classKey)")
        #expect(w.classKey.contains("-"))
        #expect(w.clause == words)
    }

    /// The four footnotes whose class rows version 80 stored on the class alone for a print of initials it does not read
    /// (plan of record row L171, the owner's answer 765, index version 81), each keyed with its serial and its clause
    /// kept: `frus1939v05` d63's note 26, `frus1943v05` d46's note 24, `frus1944v03` d505's note 23 and d541's note 37.
    @Test("Initials version 80 left are read in a footnote too (L171)", arguments: [
        ("740.00111 A.R/645", "740.00111-AR"),
        ("740.0011EW1939/3070b", "740.0011-EW"),
        ("740.00119EW39/2104, 2106", "740.00119-EW"),
        ("740.00119EW1939/2695", "740.00119-EW"),
    ] as [(String, String)])
    func initialsVersion80LeftAreReadInAFootnote(clause: String, key: String) throws {
        let c = try #require(FootnoteCitationScanner.classCandidate(inClause: clause))
        #expect(c.classKey == key)
        #expect(c.evidence.carriesSerial, "\(clause) is keyed \(c.classKey) with no serial")
        #expect(c.clause == clause)
    }

    /// A file's mark in a footnote is joined to its class as a source note's is (plan of record row L171, the owner's
    /// answer 766, index version 81), and the candidate keeps its clause as printed and its serial: `frus1927v03` d234's
    /// note 1, `frus1947v03` d523's note 1 and `frus1947v04` d541's note 3, beside `frus1948v03` d635's note 3, which
    /// prints a mark of the same class with no space. A letter with no number is no mark: `frus1945v03` d969's note 4.
    @Test("A file's mark is joined in a footnote too (L171)", arguments: [
        ("412.11 C 8315/", "412.11C8315"),
        ("840.51 FC 51/11–1747", "840.51FC51"),
        ("840.51 FC 60H/8–2246", "840.51FC60H"),
        ("840.51FC53/8–3148", "840.51FC53"),
        ("462.00 R/8–3145", "462.00R"),
    ] as [(String, String)])
    func aFilesMarkIsJoinedInAFootnote(clause: String, key: String) throws {
        let c = try #require(FootnoteCitationScanner.classCandidate(inClause: clause))
        #expect(c.classKey == key)
        #expect(c.evidence.carriesSerial, "\(clause) is keyed \(c.classKey) with no serial")
        #expect(c.clause == clause)
    }

    /// The marks are joined first, so what follows a mark is read as what follows any class: initials stay in the key
    /// (`frus1933-39` d104, whose *W89* stands apart from its class, beside d100, whose does not), and a name is left out.
    /// And a clause reaches the class reader already read, so a second reading must change nothing.
    @Test("Initials after a mark are read, and a second reading changes nothing (L171)")
    func initialsAfterAMarkAreRead() throws {
        for printed in ["800.51 W89 U.S.S.R./62: Telegram", "800.51W89 U.S.S.R./57: Telegram"] {
            #expect(try #require(FootnoteCitationScanner.classCandidate(inClause: printed)).classKey == "800.51W89-USSR")
        }
        for printed in ["800.51 W 89 France/507", "800.51W89France/816", "824.6363 St. 2/560a", "711.60 c 12Anti-War/1",
                        "800.51 W89 U.S.S.R./62", "840.51 FC 60H/8–2246", "740.0011 European War 1039/1145"] {
            let once = FootnoteCitationScanner.classReading(of: printed)
            #expect(FootnoteCitationScanner.classReading(of: once) == once, "\(printed) → \(once)")
        }
    }

    /// A lone letter before the item's slash is not an initial: it stays the class's lettered subdivision
    /// (`891.51 A/531`, as the corpus prints it six times).
    @Test("A lone letter before the slash stays a subdivision (L144)")
    func aLoneLetterBeforeTheSlashStaysASubdivision() throws {
        let c = try #require(FootnoteCitationScanner.classCandidate(inClause: "891.51 A/531"))
        #expect(c.classKey == "891.51A")
        #expect(FootnoteCitationScanner.joiningInitials("891.51 A/531") == "891.51 A/531")
    }

    /// A lot of 1968 named for the Paris talks on Vietnam prints the conference's name before a year, and gives no
    /// class to refuse: `frus1964-68v07` d271's note 3.
    @Test("A lot named for the Paris talks of 1968 is not the Commission's file (L144)")
    func theLotOf1968IsNotTheCommissions() {
        let note = "They also noted additional means by which to “promote a two-sided image,” such as the particular "
            + "manner in which the combined U.S./GVN delegation arranged itself at the negotiating table and public "
            + "and private references to the DRV/NLF delegation as the “other side,” “your side,” or “their side.” "
            + "(National Archives and Records Administration, RG 59, IS/OIS Files: Lot 90 D 345, Paris Peace "
            + "Conference, 1968-1969, Delto Chron., January 1969)"
        #expect(candidates(note).allSatisfy { $0.refusal != "commissionFile" }, "\(candidates(note))")
    }

    @Test("A footnote with no class yields nothing")
    func noClassYieldsNothing() {
        #expect(candidates("For documentation on this subject, see the compilation in volume IV.")
            .isEmpty)
        #expect(candidates("").isEmpty)
    }

    /// Subject-numeric designators reach the same grammar and are flagged, not dropped — #834 puts
    /// them out of scope, and a count is what makes "out of scope" a decision rather than a gap.
    @Test("A subject-numeric designator is flagged as such")
    func subjectNumericIsFlagged() throws {
        let found = candidates("Department of State, Central Files, POL 27 VIET S/8–1256")
        let c = try #require(found.first, "fixture guard: the clause must yield a candidate")
        #expect(c.isSubjectNumeric, "POL 27 VIET S is subject-numeric, not a decimal file number")
    }
}
