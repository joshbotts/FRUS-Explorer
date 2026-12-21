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

// MARK: - DecimalClassRuleTests

/// The three citation shapes that `decimalClassLocation(inCitation:)` refused (#353 / N-1a).
///
/// `decimal_class` feeds `relatedByDecimalClass`, the Archival Neighbors axis, so a decimal
/// citation with no class is absent from it entirely. **59,669 of the 71,644** unclassed rows
/// gain one from these rules.
///
/// The rules are deliberately narrow. The obvious alternative — scanning the whole note for a
/// class-shaped token — finds a similar number and is the **unbounded scan this parser already
/// abandoned**, because it stored numbered issuances from remark sentences as the row's class.
/// Everything here stays inside the citation sentence; the last test is what pins that.
///
/// Version history:
///   1.0 — Session 2026-08-05: #353 / N-1a
///   1.1 — 2026-12-21 (L159, index version 80, the owner's answer 704): a file the corpus prints both in words and
///          in initials is keyed by its initials, in a source note as in a footnote
@Suite("Decimal class rules")
struct DecimalClassRuleTests {

    // MARK: Rule 1 — the `File No.` label (21,960 documents, 1,064 classes)

    @Test("The early volumes' File No. label no longer hides the class")
    func fileNumberLabelIsStripped() {
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "File No. 861.00/1234") == "861.00")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "File No. 763.72112/456. Telegram.") == "763.72112")
        // Tolerant of the missing period and of case, both of which occur.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "File No 812.00/9876") == "812.00")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "file no. 861.00/1") == "861.00")
    }

    @Test("The label strip does not invent a class out of a bare label")
    func labelAloneYieldsNothing() {
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "File No.") == nil)
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "File Number attached") == nil)
    }

    // MARK: Rule 2 — a class followed by prose (2,837 documents)

    @Test("A leading class survives prose in the same segment")
    func leadingClassBeforeProse() {
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "740.0011 Mutual Guarantee (Locarno)/25") == "740.0011")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "740.0011 Four Power Pact/20") == "740.0011")
        // European War, printed in words, is read as its initials since index version 80 (plan of record row L159,
        // the owner's answer 704), as `740.0011 EW` is: the class keeps the file's qualifier, and the rest is
        // dropped as prose is. Until 80 these two were this test's prose.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "740.0011 European War 1939/12345: Telegram") == "740.0011-EW")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "740.0112 European War 1939/987") == "740.0112-EW")
    }

    @Test("The leading-token rule cannot reach past the first token")
    func leadingRuleIsAnchored() {
        // If it scanned the whole segment this would yield 861.00; it must not.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Memorandum concerning file 861.00 policy") == nil)
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Central Files material") == nil)
    }

    // MARK: Rule 3 — the dash-alpha suffix (1,165 documents, 162 classes)

    @Test("Programme and country suffixes are part of the class, not noise")
    func dashAlphaSuffixIsKept() {
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 751G.5–MSP/1–1055. Top Secret.")
                == "751G.5-MSP")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 396.1–GE/7–2255. Secret.")
                == "396.1-GE")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 711.11–EI/3–155. Secret.")
                == "711.11-EI")
    }

    @Test("An em dash in the suffix folds to the same class as an en dash")
    func emDashSuffixFoldsIdentically() {
        // Both spellings occur in the corpus for the same class; storing two forms would
        // split the neighbour set in half.
        let en = SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 751G.5–MSP/8–1055. Secret.")
        let em = SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 751G.5—MSP/8—1055. Secret.")
        #expect(en == "751G.5-MSP")
        #expect(en == em)
    }

    // MARK: Rule 3b — the space spelling of the same suffix (5,204 documents)

    @Test("The space spelling keys identically to the dash spelling")
    func spaceSuffixUnifiesWithDash() {
        // frus1952-54v13p1/d416, reported against #687: the note is space-separated, so it
        // fell through to the leading-token rule and was stored as the BARE class `751G.5` —
        // silently merged with the unrelated unsuffixed file, and absent from the MSP
        // neighbours. The space form is the more common of the two (4,851 notes vs 2,029).
        let spaced = SourceNoteParser.decimalClassLocation(inCitation: "751G.5 MSP /10–553: Telegram")
        let dashed = SourceNoteParser.decimalClassLocation(inCitation: "751G.5–MSP/10–553: Telegram")
        #expect(spaced == "751G.5-MSP")
        #expect(spaced == dashed, "the same class must key the same way in both spellings")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 396.1 GE/6–2355. Top Secret.")
                == "396.1-GE")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "033.1100 CO/4–1053-Telegram") == "033.1100-CO")
    }

    @Test("A qualified subdivision keys the same way in both spellings")
    func qualifiedSubdivisionsAgree() {
        // `740.00119 EW (39)` and `740.00119 EW (Peace)` are subdivisions of one suffixed
        // class. Both spellings must agree. The dash form absorbs the suffix because it rides in the
        // first token; the space form has to be taught to, or the two split apart again — the
        // same defect this PR fixes, in mirror image. My first draft of the fix had exactly
        // that asymmetry and this test is what caught it.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "740.00119 EW (39)/2645") == "740.00119-EW")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "740.00119–EW (39)/2645") == "740.00119-EW")
        // `European War` in words names the file `EW` names. Until index version 80 this test held
        // them apart, as an archival judgement the parser should not make. The corpus prints four
        // files both ways (European War, Pacific War, Moral Embargo and European Advisory
        // Commission), and the owner's answers 698 and 704 key the words by their initials: a
        // footnote's since version 79, a source note's since 80 (plan of record rows L144 and L159).
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "740.00119 European War 1939/1007: Telegram") == "740.00119-EW")
    }

    @Test("Space-separated subject-numeric classes survive the rewrite unchanged")
    func subjectNumericClassesAreUntouched() {
        // The subject-numeric vocabulary is legitimately space-separated, and the rewrite is
        // scoped to dotted-decimal heads so it cannot reach them. (A first draft of this test
        // asserted `DEF ISR` and `POL ISR` round-trip; they do not — they were never valid
        // classes, because the subject-numeric shape requires a digit component. Checking
        // fabricated inputs proves nothing.)
        #expect(SourceNoteParser.decimalClassKey("POL 27 ARAB-ISR") == "POL 27 ARAB-ISR")
        #expect(SourceNoteParser.decimalClassKey("POL 27-14 ARAB-ISR") == "POL 27-14 ARAB-ISR")
        #expect(SourceNoteParser.decimalClassKey("POL 1 US") == "POL 1 US")
    }

    @Test("Only a short all-caps remainder becomes a suffix")
    func suffixShapeIsNarrow() {
        // Prose must never be absorbed into the class key.
        #expect(SourceNoteParser.decimalClassKey("740.0011 European") == nil)
        #expect(SourceNoteParser.decimalClassKey("751G.5 Msp") == nil)
        #expect(SourceNoteParser.decimalClassKey("751G.5 TOOLONGX") == nil)
        #expect(SourceNoteParser.decimalClassKey("751G.5 MSP") == "751G.5-MSP")
    }

    // MARK: Residual families (#353 / N-1b)

    @Test("A dotless three-digit class is accepted where a class belongs")
    func bareThreeDigitClass() {
        // The decimal file uses its top-level classes directly: 032, 320, 330, 362.
        // 1,565 documents cite one, and none of the 46 codes existed as a stored class.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 032/1–2855. Secret.") == "032")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 330/3–2355. Secret.") == "330")
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "320/6–156: Telegram") == "320")
    }

    @Test("A Numerical File case number is still refused")
    func numericalFileCaseNumbersRefused() {
        // This is the whole reason the dotted shape required a dot. `File No. 3767/5` is a
        // pre-1910 case number, not a class, and 1,136 residual rows carry that shape — they
        // must stay unclassed rather than become fabricated classes.
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "File No. 3767/5") == nil)
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "File No. 4567/123.") == nil)
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "File No. 376/5") == nil)
        // And unlabelled, which the label guard cannot catch: the corpus holds 24 bare
        // four-digit case numbers (`4197/16`, `5727/165.`) against 1,244 bare three-digit
        // classes (`032/3–2751`). Only the digit count separates them, so the shape must stay
        // at exactly three — widening it to four fabricates a class for every one of the 24.
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "4197/16") == nil)
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "5727/165.") == nil)
        #expect(SourceNoteParser.decimalClassLocation(inCitation: "032/3–2751") == "032")
    }

    @Test("A space after the class dot joins the established class")
    func spaceAfterDotIsClosed() {
        // FRUS writes `501. BC`; the sibling `501.BB` already carries 1,331 documents, so this
        // joins an established class rather than inventing one. 891 documents.
        #expect(SourceNoteParser.decimalClassKey("501. BC") == "501.BC")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "501. BC Indonesia/1–2045: Telegram") == "501.BC")
    }

    @Test("A dash AND a space is the third spelling of one suffix")
    func dashSpaceSuffix() {
        // `751G.5– MSP`, 796 documents — must land on the same key as `751G.5–MSP` and
        // `751G.5 MSP`, which #688 already unified with each other.
        let all = ["751G.5– MSP /1–1055", "751G.5–MSP/1–1055", "751G.5 MSP /1–1055"]
            .map { SourceNoteParser.decimalClassLocation(inCitation: $0) }
        #expect(all.allSatisfy { $0 == "751G.5-MSP" }, "three spellings, three keys: \(all)")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 396.1– ISG/5–1155. Secret.")
                == "396.1-ISG")
    }

    @Test("The dot collapse never eats a sentence boundary")
    func dotCollapseSparesSentenceBoundaries() {
        // A first version matched a single capital after the dot and rewrote
        // `Central Files, POL 29. Secret` into `POL 29.Secret`, destroying the boundary the
        // parse depends on — 158 subject-numeric classes were lost before the corpus check
        // caught it. Requiring two-plus capitals with no lowercase after is what stops it.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, POL 29. Secret.") == "POL 29")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, DEF 18-6. Secret.") == "DEF 18-6")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 611.61/1–2355. Secret.") == "611.61")
    }

    @Test("The join character depends on whether the class already has an extension")
    func joinCharacterIsContextual() {
        // `501` has none, so `501. BC` joins with a dot into the stored `501.BC` family.
        // `840.50` already has one, so `840.50. UNRRA` must join with a dash to land on
        // `840.50-UNRRA` — the key the 145 notes spelling it `840.50 UNRRA` already produce.
        // One template gets one of these wrong; that is a third key for a single class.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "501. BC Indonesia/1–2045: Telegram") == "501.BC")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "840.50. UNRRA/9–1045: Telegram") == "840.50-UNRRA")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "840.50 UNRRA/9–1045: Telegram") == "840.50-UNRRA")
    }

    // MARK: The bound these rules must not break

    @Test("A class in a remark sentence is still never taken")
    func remarkSentencesRemainOutOfReach() {
        // The defect the citation-sentence bound exists to prevent: a secondary reference in a
        // remark becoming the row's class. All three new rules run *inside* that bound, so this
        // must still resolve to the citation's own class and never the remark's.
        let note = "Source: Department of State, Central Files, 611.61/1–2355. Secret. "
            + "For the full text see ibid., 033.84A11/10–158."
        #expect(SourceNoteParser.decimalClassLocation(inCitation: note) == "611.61")
    }

    @Test("A note whose only class is in a remark yields nothing")
    func remarkOnlyClassIsRefused() {
        let note = "Source: Department of State, Central Files. Secret. "
            + "Printed also at ibid., 033.84A11/10–158."
        #expect(SourceNoteParser.decimalClassLocation(inCitation: note) == nil)
    }

    // MARK: Existing behaviour

    @Test("Classes that already resolved still resolve identically")
    func existingShapesAreUnchanged() {
        // Verified corpus-wide as well: over all 122,033 rows that already carried a class the
        // new parser returns the same value for every one — 0 changed, 0 lost.
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Source: Department of State, Central Files, 611.61/1–2355. Secret.")
                == "611.61")
        #expect(SourceNoteParser.decimalClassLocation(
            inCitation: "Department of State, Central Files, 100.4/7–2762.") == "100.4")
        #expect(SourceNoteParser.decimalClassKey("POL 27 ARAB-ISR") == "POL 27 ARAB-ISR")
    }
}

// MARK: - SubjectNumericGroupingTests

/// The subject-numeric half of the class vocabulary (#763, owner decision D-3).
///
/// `decimal_class` carries two filing systems because the corpus cites both through one grammar:
/// the 1910–1949 Central Decimal File (`763.72`) and the 1963–1973 subject-numeric designators
/// (`POL 27 VIET S`). Anything that labels or groups classes has to tell them apart, and the
/// subject-numeric leaves are too thin to rank until they are folded to category and number.
///
/// Version history:
///   1.0 — Session 2026-08-08: #763
@Suite("Subject-numeric class grouping")
struct SubjectNumericGroupingTests {

    @Test("A decimal file number is not subject-numeric, however it is spelled")
    func decimalClassesAreNotSubjectNumeric() {
        for decimal in ["763.72", "611.41", "751G.00", "751G.5–MSP", "890D.01", "100"] {
            #expect(!CollectionKeying.isSubjectNumericClass(decimal),
                    "\(decimal) is a decimal file number — it opens with its digits")
            #expect(CollectionKeying.subjectNumericGroup(decimal) == nil)
        }
    }

    @Test("A subject-numeric designator folds to its category and number")
    func subjectNumericFolds() {
        let cases = [
            ("POL 27 VIET S", "POL 27"),
            ("POL 27 ARAB-ISR", "POL 27"),
            ("POL 7 US", "POL 7"),
            ("DEF 12-5", "DEF 12-5"),
            ("POL 23-9 THE CONGO", "POL 23-9"),
            ("UN 6 CHICOM", "UN 6"),
            // The parenthesised agency qualifier the parser's grammar already accepts.
            ("AID (US) 15-4 UAR", "AID (US) 15-4"),
            // ONE-LETTER CATEGORY. `E` is Economic Affairs, and the pattern's old `{2,6}` floor
            // refused every one of the corpus's eight `E …` keys — they fell out of the
            // subject-numeric lens entirely rather than grouping. Measured over the shipped
            // usage index, widening the floor moves 7 keys carrying 22 documents into a group
            // (326 groups to 323) and moves none that already had one.
            ("E 1 JAPAN-US", "E 1"),
            ("E 1-1 INDON", "E 1-1"),
            ("E 11-2 MEKONG", "E 11-2"),
            // A KEY WRITTEN WITHOUT ITS SPACE FOLDS TO ITSELF, NOT TO THE SPACED SPELLING. The
            // tidier reading — one heading for `DEF1-1` and `DEF 1-1` — is refused because #841
            // makes the fold the definition and `IndexingPipeline.classLeafPatterns` follow it
            // with SQL `LIKE` prefixes. A group that is not a literal prefix of its own leaves
            // names a family whose query finds none of them, which is what `DEF 1-1` did.
            ("DEF1-1", "DEF1-1"),
            ("FT7", "FT7"),
        ]
        for (leaf, group) in cases {
            #expect(CollectionKeying.isSubjectNumericClass(leaf), "\(leaf) opens with letters")
            #expect(CollectionKeying.subjectNumericGroup(leaf) == group,
                    "\(leaf) folded to \(CollectionKeying.subjectNumericGroup(leaf) ?? "nil")")
        }
    }

    @Test("Folding collapses the leaves — which is the reason it exists")
    func foldingActuallyGroups() {
        // Measured on the shipped usage index: 1,362 leaves, half of them holding one document,
        // fold to 323 groups of which 13 pass a hundred documents. A fold that returned the leaf
        // would leave the lens unrankable while every assertion above still passed.
        let leaves = ["POL 27 VIET S", "POL 27 ARAB-ISR", "POL 27 CYP", "POL 7 US", "POL 7 UK"]
        let groups = Set(leaves.compactMap { CollectionKeying.subjectNumericGroup($0) })
        #expect(groups == ["POL 27", "POL 7"])
    }

    @Test("A shape the grammar does not recognise folds to nothing rather than to a guess")
    func unrecognisedShapesReturnNil() {
        #expect(CollectionKeying.subjectNumericGroup("") == nil)
        #expect(CollectionKeying.subjectNumericGroup("Conference Files") == nil,
                "a prose segment is not a subject-numeric designator")
    }
}

// MARK: - SubjectNumericPartsTests

/// How a Subject-Numeric class key is divided, and where a file under the primary subject alone
/// folds (index version 69).
///
/// Until version 69 every Subject-Numeric key in the index had a subject number, so the fold was
/// "category and number" and nothing else. Citations that print no number store a class now
/// (`POL US-USSR`), and the fold has to place them. The keys below are ones a full index at
/// version 69 holds.
///
/// Version history:
///   1.0 — index version 69
@Suite("Subject-numeric class parts (index version 69)")
struct SubjectNumericPartsTests {

    private typealias Parts = CollectionKeying.SubjectNumericClassParts

    @Test("A key divides into its head, its number, and its area", arguments: [
        ("POL 27 VIET S",
         Parts(category: "POL", head: "POL", number: "27", group: "POL 27", area: "VIET S", post: nil)),
        ("AID (US) 15-4 UAR",
         Parts(category: "AID", head: "AID (US)", number: "15-4", group: "AID (US) 15-4", area: "UAR", post: nil)),
        // No space before the number: the group is still the key's own prefix (#841).
        ("DEF1-1", Parts(category: "DEF", head: "DEF", number: "1-1", group: "DEF1-1", area: "", post: nil)),
        // No number: the head is the group, and what follows it is the area.
        ("POL US-USSR", Parts(category: "POL", head: "POL", number: nil, group: "POL", area: "US-USSR", post: nil)),
        ("AID (US) S VIET",
         Parts(category: "AID", head: "AID (US)", number: nil, group: "AID (US)", area: "S VIET", post: nil)),
        ("POL RHOD & NYAS",
         Parts(category: "POL", head: "POL", number: nil, group: "POL", area: "RHOD & NYAS", post: nil)),
        // A head alone, which six notes of frus1969-76v04 cite.
        ("AID (US)", Parts(category: "AID", head: "AID (US)", number: nil, group: "AID (US)", area: "", post: nil)),
        ("DEF (MLF)", Parts(category: "DEF", head: "DEF (MLF)", number: nil, group: "DEF (MLF)", area: "", post: nil)),
        // A commodity is part of the head, with a number or without one.
        ("INCO-WOOL 17 US-JAPAN",
         Parts(category: "INCO", head: "INCO-WOOL", number: "17", group: "INCO-WOOL 17", area: "US-JAPAN", post: nil)),
        ("INCO-WOOL US",
         Parts(category: "INCO", head: "INCO-WOOL", number: nil, group: "INCO-WOOL", area: "US", post: nil)),
        ("INCO-GRAINS GATT",
         Parts(category: "INCO", head: "INCO-GRAINS", number: nil, group: "INCO-GRAINS", area: "GATT", post: nil)),
        // A post in parentheses is not part of the area: `(MO)` is Moscow, inside the USSR.
        ("DEF 18-3 USSR (MO)",
         Parts(category: "DEF", head: "DEF", number: "18-3", group: "DEF 18-3", area: "USSR", post: "MO")),
        // One letter and two: `E` and `FT` are whole categories.
        ("E EUR E", Parts(category: "E", head: "E", number: nil, group: "E", area: "EUR E", post: nil)),
        ("FT US-USSR", Parts(category: "FT", head: "FT", number: nil, group: "FT", area: "US-USSR", post: nil)),
    ])
    func keysDivide(key: String, expected: CollectionKeying.SubjectNumericClassParts) {
        let parts = CollectionKeying.subjectNumericParts(of: key)
        #expect(parts == expected)
        // The fold is the group, and the group is a prefix of the key as stored: the family's
        // query is a set of `LIKE` prefixes, so any other spelling would find none of its leaves.
        #expect(CollectionKeying.subjectNumericGroup(key) == expected.group)
        #expect(key.hasPrefix(expected.group))
    }

    @Test("Files under the primary subject alone fold together, apart from the numbered files of the same subject")
    func primarySubjectFilesFoldToTheirHead() {
        let general = ["POL US-USSR", "POL ARAB-ISR", "POL GER", "POL GER W-US"]
        #expect(Set(general.compactMap(CollectionKeying.subjectNumericGroup)) == ["POL"])
        // The numbered files keep their own groups, and an agency or a commodity makes its own head.
        let groups = ["POL 27 VIET S", "POL 1 US-USSR", "AID (US) INDIA", "AID (US) 15 INDIA", "INCO-WOOL US"]
            .map { CollectionKeying.subjectNumericGroup($0) }
        #expect(groups == ["POL 27", "POL 1", "AID (US)", "AID (US) 15", "INCO-WOOL"])
    }

    @Test("A decimal number and a word longer than a category have no parts")
    func whatIsNotSubjectNumeric() {
        #expect(CollectionKeying.subjectNumericParts(of: "611.61") == nil)
        #expect(CollectionKeying.subjectNumericParts(of: "") == nil)
        // `[A-Z]{1,6}` matches the first six letters of any longer word, and those are no head.
        #expect(CollectionKeying.subjectNumericParts(of: "MALAYSIA") == nil)
        #expect(CollectionKeying.subjectNumericParts(of: "MALAYSIA US") == nil)
        #expect(CollectionKeying.subjectNumericParts(of: "Conference Files") == nil)
    }
}
