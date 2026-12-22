// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - LotNameParenthesesTests

/// A lot's name that holds a pair of parentheses is kept whole in a footnote's citation (the owner's answer 814, index
/// version 81).
///
/// A parenthesis ends a clause, since most citations stand in parentheses, so the citation of "S/S–NSC (Miscellaneous)
/// Files: Lot 66 D 95" was "Files: Lot 66 D 95", and an Archives Visit quoted it so.
///
/// Every note below is copied from its volume. One marked "cut" gives the part of a longer note around its citation.
///
/// Version history:
///   1.0 — 2026-12-22 (L171, the owner's answer 814)
@Suite("Parentheses in a lot's name")
struct LotNameParenthesesTests {

    /// The lots a note cites, each with its citation's text.
    private func lots(_ note: String) -> [String] {
        var scanner = FootnoteCitationScanner()
        scanner.beginDocument()
        return scanner.scan(note: note).compactMap { citation in
            guard case .lotFile(_, let lot, _) = citation.parsed else { return nil }
            return "\(SourceNoteParser.lotFileNorm(lot)) | \(citation.citation)"
        }
    }

    /// A footnote, and the lots it cites, each with its citation's text.
    struct Footnote: Sendable {
        let note: String
        let lots: [String]
    }

    /// Footnotes whose lot's name holds a pair of parentheses.
    static let named: [Footnote] = [
        // frus1950-55Intel d38: the whole citation in parentheses of its own (cut)
        Footnote(note: """
            until the issuance of a further directive. (National Archives, RG 59, S/S– NSC (Miscellaneous) Files: Lot 66 D 95, \
            Records of Action by the National Security Council)
            """, lots: ["""
            66D95 | National Archives, RG 59, S/S– NSC (Miscellaneous) Files: Lot 66 D 95, Records of Action by the National \
            Security Council
            """]),
        // frus1952-54v02p1 d41: "files, lot", twice in one note (cut)
        Footnote(note: """
            to undertake such an evaluation. (S/S – NSC (Miscellaneous) files, lot 66 D 95, “Record of Actions”) NSC Action No. \
            699, taken by the Council on Jan. 16, 1953, accepted a draft National Security Council directive for a special \
            evaluation subcommittee. (S/S – NSC (Miscellaneous) files, lot 66 D 95, “NSC Record of Actions”)
            """, lots: [
            "66D95 | S/S – NSC (Miscellaneous) files, lot 66 D 95, “Record of Actions”",
            "66D95 | S/S – NSC (Miscellaneous) files, lot 66 D 95, “NSC Record of Actions”",
            ]),
        // frus1950-55Intel d138: "File"
        Footnote(note: """
            Paragraphs a–c constituted NSC Action No. 687. (National Archives, RG 59, S/S– NSC (Miscellaneous) File: Lot 66 D 95, \
            Records of Action by the National Security Council)
            """, lots: ["""
            66D95 | National Archives, RG 59, S/S– NSC (Miscellaneous) File: Lot 66 D 95, Records of Action by the National \
            Security Council
            """]),
        // frus1958-60v06 d423: "Records"
        Footnote(note: """
            The following paragraph constitutes NSC Action No. 2177. (Department of State, S/S – NSC (Miscellaneous) Records: Lot \
            66 D 95, Records of Action by the National Security Council)
            """, lots: ["""
            66D95 | Department of State, S/S – NSC (Miscellaneous) Records: Lot 66 D 95, Records of Action by the National \
            Security Council
            """]),
        // frus1958-60v16 d162: a citation with no parentheses of its own (cut)
        Footnote(note: """
            drafted on January 24, is in Department of State, FE/SEA (Laos) Files: Lot 65 D 169, 361 Hardy Hearings 1959. In the \
            memorandum, Dillon requested approval of a $500,000 authorization from the Special Assistance Fund
            """, lots: ["""
            65D169 | drafted on January 24, is in Department of State, FE/SEA (Laos) Files: Lot 65 D 169, 361 Hardy Hearings 1959
            """]),
        // frus1961-63v08 d71: a later pair, no part of the name, ends the clause as before (cut)
        Footnote(note: """
            the February 8 meeting of the Counter-Insurgency Group. (Department of State, Special Group (CI) Files: Lot 68 D 451, \
            SG (CI) 1/1-7/31/62)
            """, lots: ["68D451 | Department of State, Special Group (CI) Files: Lot 68 D 451, SG"]),
        // frus1952-54v15p1 d391: "No. 711 is located" isn't "not located", and with the name whole the two share a clause
        Footnote(note: """
            The following paragraph and Note constituted NSC Action No. 711; a record copy of NSC Action No. 711 is located in \
            S/S – NSC (Miscellaneous) files, lot 66 D 95.
            """, lots: ["""
            66D95 | a record copy of NSC Action No. 711 is located in S/S – NSC (Miscellaneous) files, lot 66 D 95
            """]),
        // frus1952-54v15p2 d632: "No. 741 can be found" (cut)
        Footnote(note: """
            A record copy of NSC Action No. 741 can be found in S/S – NSC (Miscellaneous) files, lot 66 D 95. For the memorandum \
            by Humphrey, Mar. 10, see p. 813.
            """, lots: ["""
            66D95 | A record copy of NSC Action No. 741 can be found in S/S – NSC (Miscellaneous) files, lot 66 D 95
            """]),
    ]

    @Test("The name keeps its parentheses", arguments: named)
    func theNameIsWhole(footnote: Footnote) {
        #expect(lots(footnote.note) == footnote.lots)
    }

    /// Footnotes with a pair of parentheses that is no part of a lot's name, each with its last clause.
    static let others: [(note: String, last: String)] = [
        // frus1955-57v04 d167
        ("Not printed. (Department of State, NAC Files: Lot 60 D 137, Staff Minutes)",
         "Department of State, NAC Files: Lot 60 D 137, Staff Minutes"),
        // frus1952-54v05p2 d109: a document's number, with words before "files" (cut)
        ("was circulated as document NPC (54)21, a copy of which is in the Conference files, lot 60 D 627, CF 364.",
         "21, a copy of which is in the Conference files, lot 60 D 627, CF 364"),
        // frus1964-68v28 d43: a name with no lot after it (cut)
        ("(Central Intelligence Agency, DCI (McCone) Files, Job 80–B01285A, Meetings with the President, 1 Apr-31 May, 1964)",
         "Files, Job 80–B01285A, Meetings with the President, 1 Apr-31 May, 1964"),
        // frus1958-60v05mSupp co_d37: the pair follows a quotation and no word of the name, so the quotation stays out (cut)
        ("consideration in the Department.” (ARA / WST) Files, Lot 64 D 1, “Colombia 1960.”",
         "Files, Lot 64 D 1, “Colombia 1960.”"),
    ]

    @Test("Any other parenthesis ends the citation, as before", arguments: others)
    func anyOtherParenthesisEndsIt(note: String, last: String) {
        #expect(FootnoteCitationScanner.clauses(of: note).last == last)
    }
}
