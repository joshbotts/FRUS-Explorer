// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - CitationParserTests

struct CitationParserTests {

    private let parser = CitationParser()

    // MARK: - FullCitationTest

    @Test("CitationParserTest: parse history.state.gov recommended style")
    func fullCitationTest() {
        let raw = "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972, eds. David Patterson (Washington: GPO, 2003), Document 15."
        let result = parser.parse(raw)
        #expect(result.subseries == "1969-76")
        #expect(result.volumeNumber == "I")
        #expect(result.documentNumber == "15")
        #expect(result.parserConfidence == .high)
    }

    // MARK: - ChicagoShortTest

    @Test("CitationParserTest: parse Chicago short footnote")
    func chicagoShortTest() {
        let raw = "FRUS, 1969–76, I, doc. 15"
        let result = parser.parse(raw)
        #expect(result.subseries == "1969-76")
        #expect(result.volumeNumber == "I")
        #expect(result.documentNumber == "15")
        #expect(result.pageNumber == nil)
    }

    // MARK: - ChicagoFullTest

    @Test("CitationParserTest: parse Chicago full footnote with page number")
    func chicagoFullTest() {
        let raw = "Foreign Relations of the United States, 1969–1976, vol. I, doc. 15, p. 47"
        let result = parser.parse(raw)
        #expect(result.subseries == "1969-76")
        #expect(result.volumeNumber == "I")
        #expect(result.documentNumber == "15")
        #expect(result.pageNumber == 47)
    }

    // MARK: - PageOnlyTest

    @Test("CitationParserTest: parse page-only citation (no document number)")
    func pageOnlyTest() {
        let raw = "FRUS, 1952–1954, vol. XIV, p. 847"
        let result = parser.parse(raw)
        #expect(result.subseries == "1952-54")
        #expect(result.pageNumber == 847)
        #expect(result.documentNumber == nil)
    }

    // MARK: - InformalTest

    @Test("CitationParserTest: parse informal citation with Arabic volume and 'no.' prefix")
    func informalTest() {
        let raw = "FRUS 1969-76, vol. 1, no. 15"
        let result = parser.parse(raw)
        #expect(result.subseries == "1969-76")
        // Arabic "1" should be normalized to Roman "I"
        #expect(result.volumeNumber == "I")
        #expect(result.documentNumber == "15")
    }

    // MARK: - HyphenVariantTest

    @Test("CitationParserTest: hyphen, en dash, and full-year variants all extract same subseries")
    func hyphenVariantTest() {
        let hyphen    = parser.extractSubseries(from: "FRUS 1969-76, vol. I")
        let enDash    = parser.extractSubseries(from: "FRUS 1969–76, vol. I")
        let fullYear  = parser.extractSubseries(from: "FRUS 1969–1976, vol. I")

        #expect(hyphen == "1969-76")
        #expect(enDash == "1969-76")
        #expect(fullYear == "1969-76")
        #expect(hyphen == enDash)
        #expect(hyphen == fullYear)
    }

    // MARK: - VolumeNormalizationTest

    @Test("CitationParserTest: 'vol. I', 'v. I', 'vol. 1', 'Volume I' all normalize to 'I'")
    func volumeNormalizationTest() {
        let forms = [
            "FRUS, 1969–76, vol. I, doc. 1",
            "FRUS, 1969–76, v. I, doc. 1",
            "FRUS, 1969–76, vol. 1, doc. 1",
            "FRUS, 1969–76, Volume I, doc. 1",
        ]
        let volumes = forms.compactMap { parser.extractVolumeNumber(from: $0) }
        #expect(volumes.count == 4, "Expected all 4 forms to parse")
        let unique = Set(volumes)
        #expect(unique.count == 1, "Expected all forms to normalize to the same value, got \(unique)")
        #expect(unique.first == "I")
    }

    // MARK: - MalformedTest

    @Test("CitationParserTest: malformed/OCR-corrupted citation still extracts partial fields")
    func malformedTest() {
        // Simulated OCR artifact: missing comma, extra spaces, wrong en-dash encoding
        let raw = "Foreign Relations United States 1969 1976  vol I  doc15"
        let result = parser.parse(raw)
        // Should extract year even from malformed text
        #expect(result.subseries != nil || result.volumeNumber != nil || result.documentNumber != nil,
                "Expected at least one field extracted from malformed text")
        // Confidence should reflect poor parse
        #expect(result.parserConfidence == .low || result.parserConfidence == .medium)
    }

    // MARK: - RealTimeTest

    @Test("CitationParserTest: incremental parsing — final result matches full parse")
    func realTimeTest() {
        let full = "FRUS, 1969–76, vol. I, doc. 15"
        let finalResult = parser.parse(full)

        // Parse progressively longer substrings — none should crash
        for end in stride(from: 1, through: full.count, by: 1) {
            let idx = full.index(full.startIndex, offsetBy: end)
            let partial = String(full[..<idx])
            let _ = parser.parse(partial) // must not crash
        }

        #expect(finalResult.subseries == "1969-76")
        #expect(finalResult.documentNumber == "15")
    }

    // MARK: - SingleYearTest

    @Test("CitationParserTest: single-year subseries (e.g. 1861) is extracted correctly")
    func singleYearSubseriesTest() {
        let result = parser.parse("FRUS 1861, vol. I, doc. 3")
        #expect(result.subseries == "1861")
    }

    // MARK: - VolumeXIVTest

    @Test("CitationParserTest: multi-digit Roman numeral volume XIV extracted correctly")
    func volumeXIVTest() {
        let vol = parser.extractVolumeNumber(from: "FRUS, 1952–54, vol. XIV, p. 847")
        #expect(vol == "XIV")
    }

    // MARK: - Part (#1474)

    @Test("CitationParserTest: 'pt. N', 'part N', 'Part N' and 'Part II' parse to the volume's part (#1474)")
    func partNumberTest() {
        let cases: [(text: String, part: Int)] = [
            ("FRUS, 1952–1954, vol. II, pt. 1, doc. 41", 1),
            ("FRUS, 1952–1954, vol. II, pt. 2, doc. 41", 2),
            ("FRUS 1964–68, vol. XXIX, part 1, doc. 3", 1),
            // The app's own citation of a part volume carries the manifest title's "Part 2".
            ("Foreign Relations of the United States, 1952–1954, National Security Affairs, Volume II, Part 2, Document 41.", 2),
            // The pre-1906 titles print the part in Roman, and #216's round trip rides on it.
            ("Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the First Session Thirty-eighth Congress, Part II, Document 1.", 2),
        ]
        for c in cases {
            #expect(parser.parse(c.text).partNumber == c.part, "\(c.text)")
        }
        // The part leaves the volume numeral alone.
        #expect(parser.parse("FRUS, 1952–1954, vol. II, pt. 1, doc. 41").volumeNumber == "II")
    }

    @Test("CitationParserTest: a word that merely contains 'part' or 'pt' names no part (#1474)")
    func partNumberNegativeTest() {
        let texts = [
            "FRUS, 1961–1963, vol. V, doc. 84",
            "Telegram from the Department of State, Sept. 5, 1962, doc. 3",
            "A counterpart 2 memorandum, FRUS, 1961–1963, vol. V, doc. 84",
            "Part of the record: FRUS, 1961–1963, vol. V, doc. 84",
            // The numeral must end at a word boundary: "Iran" begins with the numeral I (#1474
            // review round 1 — without the closing `\b` this parsed as part 1).
            "On the Part Iran played: FRUS, 1952–1954, vol. X, doc. 5",
        ]
        for text in texts {
            #expect(parser.parse(text).partNumber == nil, "\(text)")
        }
    }

    @Test("CitationParserTest: a Part field accepts Arabic or Roman and nothing else (#1474)")
    func normalizedPartNumberTest() {
        #expect(CitationParser.normalizedPartNumber("2") == 2)
        #expect(CitationParser.normalizedPartNumber(" 1 ") == 1)
        #expect(CitationParser.normalizedPartNumber("II") == 2)
        #expect(CitationParser.normalizedPartNumber("iv") == 4)
        #expect(CitationParser.normalizedPartNumber("") == nil)
        #expect(CitationParser.normalizedPartNumber("0") == nil)
        #expect(CitationParser.normalizedPartNumber("two") == nil)
    }

    // MARK: - Printed document numbers (#1977)

    @Test("CitationParserTest: Document 1190b, Document C and Document GT–6 parse to their printed numbers, in each of the app's three formats' endings, and Document 15 still to 15 (#1977)")
    func printedNumbersParseAsPrinted() {
        for (text, number) in [
            ("Papers Relating to the Foreign Relations of the United States, 1898 (Washington: GPO, 1901), Document 1190b.", "1190b"),
            ("Foreign Relations of the United States, 1981–1988, Volume V (Washington: GPO, 2020), Document C.", "C"),
            ("*Foreign Relations of the United States, 1958–1960, Volume V, Microfiche Supplement*. Washington: GPO, 1991. Document GT–6.", "GT–6"),
            ("Foreign Relations of the United States, 1955–1957, Volume III (Washington: GPO, 1986), Document 550A.", "550A"),
            ("Foreign Relations of the United States, 1969–1976, Volume I (Washington: GPO, 2003), Document 15.", "15"),
        ] {
            #expect(parser.parse(text).documentNumber == number, "\(text)")
            #expect(parser.extractDocumentNumber(from: text) == number, "\(text)")
        }
    }

    @Test("CitationParserTest: a printed number is read as a reader may type it — a letter in either case, a hyphen for the en dash, after no. and # — and its digits lose their leading zeros (#1977)")
    func typedPrintedNumbers() {
        for (text, number) in [
            ("FRUS, 1955–57, vol. III, doc. 550A", "550A"),
            ("FRUS, 1898, doc. 1190B", "1190B"),
            ("FRUS, 1958–60, vol. V, Document GT-6", "GT–6"),
            ("FRUS, 1958–60, vol. V, doc. ETA‐1", "ETA–1"),
            ("FRUS, 1865, pt. 1, no. 373a", "373a"),
            ("FRUS, 1898, #1190a", "1190a"),
            ("FRUS, 1969–76, vol. I, Document 015", "15"),
            ("FRUS, 1981–88, vol. V, doc. C, p. 1103", "C"),
            ("FRUS, 1981–88, vol. V (Document B)", "B"),
        ] {
            #expect(parser.extractDocumentNumber(from: text) == number, "\(text)")
        }
    }

    @Test("CitationParserTest: prose that names another kind of document is not read as a printed number — the corpus's own eleven cases among them — and a letter running into a word or a decimal is not one (#1977)")
    func proseIsNotAPrintedNumber() {
        for (text, number) in [
            // A United Nations document symbol, beside the FRUS citation.
            ("See U.N. doc. S/4387; FRUS, 1958–1960, vol. XIV, doc. 100", "100"),
            ("U.N. doc. A/C.1/SR.123, and Document 12", "12"),
            // An ordinal is a number and a word, as before #1977.
            ("doc. 84th", "84"),
            // A word, not a letter.
            ("Document Concerning the Berlin Talks, FRUS, 1961–1963, vol. XIV, doc. 84", "84"),
            // Lower case is a word in prose; the Document field takes it (normalizedDocumentNumber).
            ("the document a day later, doc. 84", "84"),
            ("doc. gt-6", nil),
            // The corpus's own clauses that a capital after `document` read as a letter, each from
            // a clause naming the series in the index's text at version 76: the pronoun, a
            // Senate's executive document and the United Nations'.
            ("Foreign Relations, 1918, pp. 439 ff. In forwarding you a copy of this document I have been requested", nil),
            ("Foreign Relations, 1936, vol. i, p. 483. made to get religious freedom into this document. I believe", nil),
            ("Foreign Relations, 1927, vol. i, p. 238. reproduced in the enclosed document C. I. T. E. I. Not reprinted", nil),
            ("Foreign Relations, 1925, vol. i, pp. 297 ff. For proceedings of the Conference, see Executive Document B, 70th Cong.", nil),
            ("Foreign Relations, 1927, vol. i, p. 288. For proceedings of the conference, see S. Ex. Doc. B, 70th Cong.", nil),
            ("Foreign Relations, The Paris Peace Conference, 1919, vol. xiii, pp. 93 ff. see U.N. Doc. A /70, October", nil),
            ("Foreign Relations, 1948, vol. V, Part 2, pp. 1152 – 1154. see U.N. document A /648", nil),
            // A decimal file's letter is the file's: read as the digits were before #1977.
            ("Foreign Relations, 1946, vol. vii, p. 51. (File No. 851R.00).", "851"),
        ] as [(String, String?)] {
            #expect(parser.extractDocumentNumber(from: text) == number, "\(text)")
        }
        // A capital `Document` before a letter where a citation ends it is still read.
        #expect(parser.extractDocumentNumber(from: "FRUS, 1981–88, vol. V, Document C") == "C")
        #expect(parser.extractDocumentNumber(from: "FRUS, 1981–88, vol. V, Doc. C and D") == "C")
    }

    @Test("CitationParserTest: the title fragment loses a printed number whole, so Document 1190b, C and GT–6 leave the fragment of Document 1 (#1977)")
    func titleFragmentLosesThePrintedNumber() {
        let volumes = [
            "Papers Relating to the Foreign Relations of the United States, With the Annual Message of the President Transmitted to Congress December 5, 1898 (Washington: Government Printing Office, 1901)",
            "Foreign Relations of the United States, 1981–1988, Volume V, Soviet Union, March 1985–October 1986, ed. Elizabeth C. Charles (Washington: Government Publishing Office, 2020)",
            "Foreign Relations of the United States, 1958–1960, Volume V, Microfiche Supplement, American Republics, ed. Harriet D. Schwar (Washington: Government Printing Office, 1991)",
        ]
        for volume in volumes {
            let base = parser.parse("\(volume), Document 1.").titleFragment
            #expect(base != nil, "\(volume)")
            for number in ["1190b", "C", "GT–6", "550A", "15"] {
                #expect(parser.parse("\(volume), Document \(number).").titleFragment == base, "\(volume), \(number)")
            }
        }
    }

    @Test("CitationParserTest: the Document field reads the corpus's forms of a printed number, and nothing else (#1977)")
    func normalizedDocumentNumbers() {
        for (raw, number) in [
            ("15", "15"), (" 15 ", "15"), ("015", "15"), ("0", "0"),
            ("1190b", "1190b"), ("1190B", "1190B"), ("550A", "550A"),
            ("GT–6", "GT–6"), ("GT-6", "GT–6"), ("gt-6", "GT–6"), ("GT—06", "GT–6"), ("ETA–1", "ETA–1"),
            ("C", "C"), ("c", "C"),
            ("", nil), ("abc", nil), ("GT", nil), ("GT–", nil), ("ABCD–1", nil), ("1190bc", nil),
            ("1190 b", nil), ("12-3", nil), ("d84", nil), ("GT–6a", nil),
        ] as [(String, String?)] {
            #expect(CitationParser.normalizedDocumentNumber(raw) == number, "\(raw)")
        }
        // The digits a number with a letter carries without it, and none for any other number.
        #expect(CitationParser.digits(ofLetteredNumber: "1190b") == "1190")
        #expect(CitationParser.digits(ofLetteredNumber: "550A") == "550")
        for printed in ["15", "GT–6", "C", ""] {
            #expect(CitationParser.digits(ofLetteredNumber: printed) == nil, "\(printed)")
        }
    }

    // MARK: - history.state.gov links (#1474)

    @Test("CitationParserTest: a history.state.gov document link parses to its exact volume and document (#1474)")
    func historyStateGovLinkTest() {
        let parsed = parser.parse("https://history.state.gov/historicaldocuments/frus1952-54v02p1/d41")
        #expect(parsed.exactReference == CitationExactReference(volumeId: "frus1952-54v02p1", documentId: "d41"))
        #expect(parsed.subseries == "1952-54")
        #expect(parsed.volumeNumber == "II")
        #expect(parsed.partNumber == 1)
        #expect(parsed.documentNumber == "41")
        #expect(parsed.pageNumber == nil)
        #expect(parsed.titleFragment == nil)
        #expect(parsed.isActionable)
    }

    @Test("CitationParserTest: the app's own FRUSCanonicalURL round-trips through the parser for every id shape (#1474)")
    func canonicalURLRoundTripTest() {
        // One row per volume-id shape in the bundled manifest that a link can carry, and one per
        // document-id shape in the corpus: `d` plus digits, with a letter suffix (`d373a`, and
        // `d550A`, the corpus's one capitalised suffix), and every shape among the 866 ids that are
        // not `d` plus digits and letters at all (#1474 review round 1; the last four rows review
        // round 2) — `d710a-1` (217 in frus1945Berlinv02), `eta_d1` (628 in frus1958-60v05mSupp),
        // the frus1981-88 appendices' three spellings `appA` (v05, v11, v44p1), `appxA` (v04) and
        // `appendix-A` (v01), and frus1902app1's two section-shaped ids `s12` and `s05sub04`. Each
        // id must come back exactly as the app wrote it. A `d` id's number is its document number,
        // with its letter since #1977 (`d373a` is 373a, `d550A` 550A), where an `Int` held none.
        let shapes: [(volumeId: String, documentId: String, number: String?)] = [
            ("frus1961-63v05", "d84", "84"),
            ("frus1952-54v02p1", "d41", "41"),
            ("frus1865p1", "d373a", "373a"),
            ("frus1919Parisv01", "d5", "5"),
            ("frus1969-76ve05p1", "d10", "10"),
            ("frus1872p2v1", "d3", "3"),
            ("frus1961-63v07-09mSupp", "d1", "1"),
            ("frus1913", "d707", "707"),
            ("frus1955-57v03mSupp", "d550A", "550A"),
            ("frus1945Berlinv02", "d710a-1", nil),
            ("frus1958-60v05mSupp", "eta_d1", nil),
            ("frus1981-88v05", "appA", nil),
            ("frus1981-88v04", "appxA", nil),
            ("frus1981-88v01", "appendix-A", nil),
            ("frus1902app1", "s12", nil),
            ("frus1902app1", "s05sub04", nil),
        ]
        for shape in shapes {
            let url = FRUSCanonicalURL.string(volumeId: shape.volumeId, documentId: shape.documentId)
            let parsed = parser.parse(url)
            #expect(parsed.exactReference == CitationExactReference(volumeId: shape.volumeId,
                                                                    documentId: shape.documentId),
                    "\(url)")
            #expect(parsed.documentNumber == shape.number, "\(url)")
            #expect(parsed.isActionable, "\(url)")
        }
    }

    @Test("CitationParserTest: a link's page, section and decorations are read as the site means them (#1474)")
    func historyStateGovLinkVariantsTest() {
        // A page link names the volume and a page in it.
        let page = parser.parse("https://history.state.gov/historicaldocuments/frus1961-63v14/pg_50")
        #expect(page.exactReference == CitationExactReference(volumeId: "frus1961-63v14", documentId: nil))
        #expect(page.pageNumber == 50)
        #expect(page.documentNumber == nil)

        // A chapter link carries its segment as written, for the matcher to look up: nothing in
        // the address tells `ch3` from a document id such as `eta_d1` (#1474 review round 1).
        let chapter = parser.parse("https://history.state.gov/historicaldocuments/frus1961-63v14/ch3")
        #expect(chapter.exactReference == CitationExactReference(volumeId: "frus1961-63v14", documentId: "ch3"))
        #expect(chapter.volumeNumber == "XIV")
        #expect(chapter.documentNumber == nil)

        // A volume link carries no segment.
        let volume = parser.parse("https://history.state.gov/historicaldocuments/frus1961-63v14")
        #expect(volume.exactReference == CitationExactReference(volumeId: "frus1961-63v14", documentId: nil))

        // A fragment, a query, a trailing slash, plain http, and a link inside prose.
        let decorated = [
            "http://history.state.gov/historicaldocuments/frus1961-63v05/d84#fn3",
            "https://history.state.gov/historicaldocuments/frus1961-63v05/d84/",
            "https://history.state.gov/historicaldocuments/frus1961-63v05/d84?q=Khrushchev",
            "FRUS, 1961–1963, vol. XIV, p. 50 (https://history.state.gov/historicaldocuments/frus1961-63v05/d84).",
        ]
        for text in decorated {
            let parsed = parser.parse(text)
            #expect(parsed.exactReference == CitationExactReference(volumeId: "frus1961-63v05", documentId: "d84"),
                    "\(text)")
            // The link's ids decide every field, so the prose around it cannot contradict them.
            #expect(parsed.volumeNumber == "V", "\(text)")
            #expect(parsed.documentNumber == "84", "\(text)")
            #expect(parsed.pageNumber == nil, "\(text)")
        }

        // Prose with no link carries no reference.
        #expect(parser.parse("FRUS, 1961–1963, vol. V, doc. 84").exactReference == nil)
    }

    @Test("CitationParserTest: a link naming only a volume or a section keeps the document and page printed beside it (#1474 review round 1)")
    func linkBesideProseKeepsItsDocument() {
        // The Chicago shape: a document number, then the volume's URL. The link decides the
        // volume, and the prose the document it does not name.
        // The prose's own volume fields travel with the reference (#1474 review round 2), for the
        // matcher to check the document the prose chooses against.
        let chicago = parser.parse("FRUS, 1961–1963, vol. V, doc. 84, https://history.state.gov/historicaldocuments/frus1961-63v05.")
        #expect(chicago.exactReference == CitationExactReference(
            volumeId: "frus1961-63v05", documentId: nil,
            prose: CitationVolumeFields(subseries: "1961-63", volumeNumber: "V")))
        #expect(chicago.subseries == "1961-63")
        #expect(chicago.volumeNumber == "V")
        #expect(chicago.documentNumber == "84")
        #expect(chicago.pageNumber == nil)

        // A section link, in parentheses, beside a page.
        let section = parser.parse("FRUS, 1961–1963, vol. XIV, p. 50 (https://history.state.gov/historicaldocuments/frus1961-63v14/ch3).")
        #expect(section.exactReference == CitationExactReference(
            volumeId: "frus1961-63v14", documentId: "ch3",
            prose: CitationVolumeFields(subseries: "1961-63", volumeNumber: "XIV")))
        #expect(section.pageNumber == 50)
        #expect(section.documentNumber == nil)

        // The prose never decides the volume: the link's id does, even where the two disagree.
        // What the prose named is kept beside it, part included, so the disagreement is not lost.
        let disagreeing = parser.parse("FRUS, 1961–1963, vol. XIV, pt. 2, doc. 84, https://history.state.gov/historicaldocuments/frus1961-63v05")
        #expect(disagreeing.volumeNumber == "V")
        #expect(disagreeing.partNumber == nil)
        #expect(disagreeing.documentNumber == "84")
        #expect(disagreeing.exactReference?.prose
                == CitationVolumeFields(subseries: "1961-63", volumeNumber: "XIV", partNumber: 2))

        // A link with no prose beside it carries none.
        #expect(parser.parse("https://history.state.gov/historicaldocuments/frus1961-63v05").exactReference?.prose == nil)

        // A link to a document by a number-bearing id still decides the document itself.
        let document = parser.parse("FRUS, 1961–1963, vol. V, doc. 12, https://history.state.gov/historicaldocuments/frus1961-63v05/d84")
        #expect(document.documentNumber == "84")
        // …and reads nothing from the prose, whose fields therefore carry nothing to check.
        #expect(document.exactReference?.prose == nil)
    }

    @Test("CitationParserTest: a link to an E-volume fills the Volume field with its E-number (#1474 review round 1)")
    func eVolumeLinkFillsTheVolume() {
        let parsed = parser.parse(FRUSCanonicalURL.string(volumeId: "frus1969-76ve05p1", documentId: "d10"))
        #expect(parsed.volumeNumber == "E-5")
        #expect(parsed.partNumber == 1)
        #expect(parser.parse(FRUSCanonicalURL.string(volumeId: "frus1969-76ve16", documentId: "d1")).volumeNumber == "E-16")
        // A single-volume year, and a range, name no volume.
        #expect(parser.parse(FRUSCanonicalURL.string(volumeId: "frus1913", documentId: "d707")).volumeNumber == nil)
        #expect(parser.parse(FRUSCanonicalURL.string(volumeId: "frus1961-63v07-09mSupp", documentId: "d1")).volumeNumber == nil)
    }

    @Test("CitationParserTest: the subseries is the year the series names, not the date a footnote opens with (#1474 review round 3)")
    func subseriesIsTheYearTheSeriesNames() {
        // The commonest footnote: the document's own date first, then the publication. The first
        // year in it is 1962, which no volume carries.
        let dated = "Memorandum of Conversation, Moscow, May 5, 1962, FRUS, 1961–1963, vol. V, doc. 84"
        #expect(parser.extractSubseries(from: dated) == "1961-63")
        let parsed = parser.parse(dated)
        #expect(parsed.subseries == "1961-63")
        #expect(parsed.volumeNumber == "V")
        #expect(parsed.documentNumber == "84")

        // Beside a link, the prose's own subseries is read the same way.
        let linked = parser.parse(dated + ", https://history.state.gov/historicaldocuments/frus1961-63v05")
        #expect(linked.exactReference?.prose == CitationVolumeFields(subseries: "1961-63", volumeNumber: "V"))

        // A single-year subseries is read too: a 1950 volume prints late-1949 documents.
        #expect(parser.extractSubseries(from: "Memorandum, December 30, 1949, FRUS, 1950, vol. VII, doc. 1") == "1950")
        #expect(parser.extractSubseries(from: "FRUS, 1950, vol. VII, doc. 1") == "1950")

        // The series spelled out, italicised as the app writes it, or with a subtitle between the
        // name and its year.
        #expect(parser.extractSubseries(
            from: "Telegram, June 3, 1970, _Foreign Relations of the United States_, 1969–1976, Volume I") == "1969-76")
        #expect(parser.extractSubseries(
            from: "Memorandum, December 31, 1942, Foreign Relations of the United States, Diplomatic Papers, 1943, China") == "1943")
        #expect(parser.extractSubseries(
            from: "Minutes, January 12, 1942, Foreign Relations, The Conferences at Washington, 1941–1942, and Casablanca, 1943") == "1941-42")

        // A committee named before the date is not the series.
        #expect(parser.extractSubseries(
            from: "Letter to the Senate Committee on Foreign Relations, May 5, 1962, FRUS, 1961–1963, vol. V") == "1961-63")

        // No series named: the first year, as before.
        #expect(parser.extractSubseries(from: "1961–1963, vol. V, doc. 84") == "1961-63")
        #expect(parser.extractSubseries(from: "Memorandum, May 5, 1962, vol. V, doc. 84") == "1962")
    }

    @Test("CitationParserTest: a series named with no year after it falls back to the first year, and the name is a whole word (#1474 review round 4)")
    func seriesNameFallbackAndWordBoundary() {
        // The series is named, but no year follows it: the first year in the text, rather than
        // nothing. No manifest title reaches this branch, so only this row, and the reading
        // `proseSubseriesSaysHowItWasRead` pins for it beside a link, cover it.
        #expect(parser.extractSubseries(from: "Memorandum, May 5, 1962, FRUS, vol. V, doc. 84") == "1962")

        // A word that begins with the series' name is not the series: "Frustrated" is not "FRUS",
        // and "Foreign Relationship" is not "Foreign Relations". Read as the series, each sent the
        // subseries to the year after it, 1955.
        #expect(parser.extractSubseries(from: "Frustrated Allies, 1955, FRUS, 1961–1963, vol. V") == "1961-63")
        #expect(parser.extractSubseries(
            from: "Report on the Foreign Relationship, 1955, Foreign Relations, 1961–1963") == "1961-63")
    }

    @Test("CitationParserTest: beside a link, the text's subseries says whether it followed the series' name or was the text's first year (#1474 review round 5)")
    func proseSubseriesSaysHowItWasRead() {
        let v05 = "https://history.state.gov/historicaldocuments/frus1961-63v05"
        func prose(_ text: String) -> CitationVolumeFields? {
            parser.parse("\(text), \(v05)").exactReference?.prose
        }
        // After the series' name — each form of it, and past a committee named before the date:
        // the text names a volume of the series, and the matcher checks it.
        let afterName: [(text: String, subseries: String, volume: String)] = [
            ("FRUS, 1961–1963, vol. XXIII, doc. 5", "1961-63", "XXIII"),
            ("Foreign Relations of the United States, 1964–1968, Volume V, doc. 84", "1964-68", "V"),
            ("Foreign Relations, 1933, vol. I, doc. 12", "1933", "I"),
            ("Memorandum of Conversation, Moscow, May 5, 1962, FRUS, 1961–1963, vol. V, doc. 84", "1961-63", "V"),
            ("Letter to the Senate Committee on Foreign Relations, May 5, 1962, FRUS, 1961–1963, vol. V, doc. 84",
             "1961-63", "V"),
        ]
        for row in afterName {
            #expect(prose(row.text) == CitationVolumeFields(subseries: row.subseries,
                                                            subseriesReading: .afterSeriesName,
                                                            volumeNumber: row.volume),
                    "\(row.text): \(String(describing: prose(row.text)))")
        }

        // The text's first year: the link is the note's only "frus", so its text names no series
        // — or names it with no year after it — and a single year is the date the note opens
        // with. A range comes before it since #1507: `May 5, 1962, 1961–1963` read 1962 until then.
        let firstYear: [(text: String, subseries: String)] = [
            ("Memorandum of Conversation, Moscow, May 5, 1962, vol. V, doc. 84", "1962"),
            ("National Intelligence Estimate, December 1, 1960, vol. V, doc. 1", "1960"),
            ("May 5, 1962, 1961–1963, vol. V, doc. 84", "1961-63"),
            ("1961–1963, vol. V, doc. 84", "1961-63"),
            ("Memorandum, December 1, 1960, FRUS, vol. V, doc. 1", "1960"),
        ]
        for row in firstYear {
            #expect(prose(row.text) == CitationVolumeFields(subseries: row.subseries,
                                                            subseriesReading: .firstYear,
                                                            volumeNumber: "V"),
                    "\(row.text): \(String(describing: prose(row.text)))")
        }

        // No year at all: no reading either.
        #expect(prose("vol. V, doc. 84") == CitationVolumeFields(volumeNumber: "V"))
        #expect(prose("vol. V, doc. 84")?.subseriesReading == nil)
    }

    @Test("CitationParserTest: with no series named, a range is read before a single year, which is read only when the text gives no range (#1507)")
    func rangeBeforeASingleYear() {
        // Issue #1507's first shape: the note's date came first and was read as the subseries,
        // which no volume carries.
        #expect(parser.extractSubseries(from: "Memorandum, May 5, 1962, 1961–1963, vol. V, doc. 84") == "1961-63")
        #expect(parser.extractSubseries(from: "Telegram, Tehran, August 19, 1951, 1952–54, vol. X, doc. 5") == "1952-54")
        // With no range, the single year is all there is.
        #expect(parser.extractSubseries(from: "Memorandum, May 5, 1962, vol. V, doc. 84") == "1962")
        #expect(parser.parse("Memorandum, May 5, 1962, 1961–1963, vol. V, doc. 84").subseries == "1961-63")
    }

    @Test("CitationParserTest: a year follows the series' name only with no other number between them, and every place the series is named is tried (#1507)")
    func yearAfterTheSeriesNameHasNoNumberBefore() {
        let v05 = "https://history.state.gov/historicaldocuments/frus1961-63v05"
        func prose(_ text: String) -> CitationVolumeFields? {
            parser.parse("\(text), \(v05)").exactReference?.prose
        }
        // Issue #1507's third shape: the year after "FRUS" is the note's date, behind a volume, a
        // document number and a day; after a committee's "Foreign Relations", behind a day. Each
        // read as the series' year until #1507, and was checked against the link's volume.
        for text in ["FRUS, vol. V, doc. 84, Memorandum, May 5, 1962",
                     "Senate Committee on Foreign Relations, May 5, 1962, vol. V, doc. 84"] {
            #expect(prose(text) == CitationVolumeFields(subseries: "1962", subseriesReading: .firstYear,
                                                        volumeNumber: "V"),
                    "\(text): \(String(describing: prose(text)))")
        }
        // Words between are a title's: a subtitle, or the volume and title a note gives when it
        // cites a volume of its own subseries. A narrower rule refusing a locator or a month here
        // lost 4 of the 25 such citations in the corpus's own footnotes.
        #expect(prose("Foreign Relations, volume XV, Soviet Union, June 1972–August 1974, Document 1")
                == CitationVolumeFields(subseries: "1972", subseriesReading: .afterSeriesName, volumeNumber: "XV"))
        #expect(parser.extractSubseries(
            from: "Foreign Relations of the United States, Diplomatic Papers, The Conference of Berlin (The Potsdam Conference), 1945, Volume I") == "1945")
        // The committee named first has no year after it with no number between, so the next
        // naming of the series is tried: the one the footnote cites.
        let committee = "Statement by Assistant Secretary Thorp before the Senate Foreign Relations Committee on June 10, 1949; see the editorial note in Foreign Relations, 1950, vol. ii, p. 679."
        #expect(parser.extractSubseries(from: committee) == "1950")
        // A range with no series named beside a link is carried as a first-year read; the matcher
        // checks it because it is a range (`CitationMatchingEngine.namesSubseries`).
        #expect(prose("1964–68, vol. V, doc. 84") == CitationVolumeFields(subseries: "1964-68",
                                                                          subseriesReading: .firstYear,
                                                                          volumeNumber: "V"))
    }

    @Test("CitationParserTest: the title fragment keeps the series' name, spells out FRUS, and drops the editors and a Turabian publication statement (#1505)")
    func titleFragmentIsTheTitlesWords() throws {
        func words(_ text: String) throws -> [String] {
            let fragment = try #require(parser.parse(text).titleFragment, "\(text)")
            return fragment.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        }
        // Turabian prints the publication statement outside parentheses; its words sent 13
        // pre-1906 part volumes to the next print year's.
        let turabian = try words("*Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the First Session Thirty-eighth Congress, Part I*. Washington, D.C.: Government Printing Office, 1864. Document 1.")
        #expect(turabian.contains("congress") && turabian.contains("part"), "\(turabian)")
        for word in ["washington", "government", "printing", "office"] {
            #expect(!turabian.contains(word), "\(word) in \(turabian)")
        }
        // A title that names Washington keeps it: the statement is Washington followed by a colon.
        let conferences = try words("Foreign Relations of the United States, The Conferences at Washington, 1941–1942, and Casablanca, 1943, Document 1.")
        #expect(conferences.contains("washington"), "\(conferences)")
        // Editors in each form: Chicago's `edited by`, Turabian's `Edited by`, and every name of
        // the history.state.gov form's `eds.` — whose second and third names stayed after a comma.
        let chicago = try words("*Foreign Relations of the United States, Diplomatic Papers, 1943, China*, edited by G. Bernard Noble and E. R. Perkins (Washington, D.C.: Government Printing Office, 1957), Document 1.")
        let turabianEditors = try words("*Papers Relating to the Foreign Relations of the United States, 1919, Russia*. Edited by Joseph V. Fuller. Washington, D.C.: Government Printing Office, 1937. Document 1.")
        // Each is a volume's own citation as the app prints it from the bundled manifest; the
        // history.state.gov row is frus1951v07p1's, with its three editors (review round 1: the row
        // it replaces gave frus1961-63v05 an editor list the app never writes, its general editor
        // among them, where the app's own two-name form was one `eds?\.[^,]+` already took whole).
        let history = try words("_Foreign Relations of the United States_, 1951, Korea and China, Volume VII, Part 1, eds. John P. Glennon, Harriet D. Schwar, and Paul Claussen (Washington, D.C.: Government Printing Office, 1983), Document 1.")
        for (fragment, names) in [(chicago, ["edited", "noble", "perkins"]),
                                  (turabianEditors, ["edited", "fuller", "washington"]),
                                  (history, ["eds", "glennon", "harriet", "schwar", "paul", "claussen"])] {
            for name in names {
                #expect(!fragment.contains(name), "\(name) in \(fragment)")
            }
        }
        #expect(chicago.contains("china") && turabianEditors.contains("russia") && history.contains("korea"))
        // The series' name stays, as Copy Citation's plain text begins with it, and "FRUS" is
        // spelled out: a title can then be printed whole.
        #expect(try words("Foreign Relations of the United States, 1952–1954, Iran, 1951–1954, Document 1.").prefix(6)
                == ["foreign", "relations", "of", "the", "united", "states"])
        #expect(try words("FRUS, 1952–1954, Iran, 1951–1954, doc. 5").prefix(6)
                == ["foreign", "relations", "of", "the", "united", "states"])
    }

    /// The cited volume numeral leaves the title fragment as a whole word, with the "Volume" or
    /// "vol." printed before it — never out of the title's own words (#1524). Until #1524 it was a
    /// substring replace: Volume V's "Volume" became "olume" and "Vietnam" "ietnam", and a Volume I
    /// citation lost every capital I ("Iran" → "ran"), so the fragment carried words no title has.
    @Test("CitationParserTest: the cited volume numeral leaves the title fragment as a whole word, with its Volume or vol., and the title's words keep their letters (#1524)")
    func volumeNumeralLeavesTheTitlesWords() throws {
        func words(_ text: String) throws -> [String] {
            let fragment = try #require(parser.parse(text).titleFragment, "\(text)")
            return fragment.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        }
        // Volume V, as frus1964-68v05's own citation prints it: "Vietnam" whole, and neither the
        // numeral, nor "Volume", nor what the substring replace left of it.
        let five = try words("Foreign Relations of the United States, 1964–1968, Volume V, Vietnam, 1967, Document 1.")
        #expect(five.contains("vietnam"), "\(five)")
        for gone in ["v", "volume", "olume", "ietnam"] {
            #expect(!five.contains(gone), "\(gone) in \(five)")
        }
        // Volume I: every capital I of the title's words stays.
        let one = try words("FRUS, 1969–1976, Volume I, Iran and India, doc. 3")
        #expect(one.contains("iran") && one.contains("india"), "\(one)")
        for gone in ["i", "volume", "ran", "ndia"] {
            #expect(!one.contains(gone), "\(gone) in \(one)")
        }
        // An Arabic number, which the parser reads as V: the text holds "5", and "Vietnam" keeps
        // its V while "vol. 5" goes whole.
        let arabic = try words("FRUS, 1964–68, vol. 5, Vietnam, doc. 3")
        #expect(arabic.contains("vietnam") && !arabic.contains("ietnam"), "\(arabic)")
        #expect(!arabic.contains("vol") && !arabic.contains("5"), "\(arabic)")
        // A bare numeral after the years, with no "Volume" before it, goes as a whole word too.
        let bare = try words("FRUS, 1969–76, I, Instruments of Foreign Policy, doc. 15")
        #expect(bare.contains("instruments") && !bare.contains("nstruments") && !bare.contains("i"), "\(bare)")

        // The fixtures above print the numeral once, so none of them can tell the shipped rule from
        // the ones #1524 measured against it (review round 1). These three can, one rule each.
        //
        // Only the phrase goes: a title that prints the numeral again keeps it. frus1872p2v2's own
        // citation keeps "Part II", where stripping the numeral as a word everywhere — the
        // alternative #1524 measured and rejected — left "Part".
        let partTwo = try words("Papers Relating to the Foreign Relations of the United States, Transmitted to Congress with the Annual Message of the President, December 2, 1872, Part II, Volume II, doc. 5")
        #expect(Array(partTwo.suffix(2)) == ["part", "ii"], "\(partTwo)")
        #expect(!partTwo.contains("volume"), "\(partTwo)")
        // A phrase that runs into a word is not one. A real footnote clause: the parser reads D out
        // of "this volume. Documentation", and the strip passes that phrase over, so both
        // "documentation"s and "Debt" keep their D; the whole phrase it takes is "vol. XXXVI".
        let runOnText = "The Williamsburg Summit took place May 28–30. For documentation on the Summit, see the International Debt compilation of this volume. Documentation is also scheduled for publication in Foreign Relations, 1981–1988, vol. XXXVI, Trade"
        #expect(parser.parse(runOnText).volumeNumber == "D")
        let runOn = try words(runOnText)
        #expect(runOn.filter { $0 == "documentation" }.count == 2 && runOn.contains("debt"), "\(runOn)")
        #expect(!runOn.contains("ocumentation") && !runOn.contains("xxxvi"), "\(runOn)")
        // The bare numeral goes once: its first whole-word occurrence, here the "I" after the year,
        // which the parser read as the volume. The later "I" stays — the one fragment of the 30,204
        // footnote clauses that removing every occurrence changed.
        let memoText = "In regard to the publication of the meetings in Paris in 1919, I am still not satisfied that I should publish them."
        #expect(parser.parse(memoText).volumeNumber == "I")
        let memo = try words(memoText)
        #expect(memo.filter { $0 == "i" }.count == 1 && memo.contains("paris") && memo.contains("should"), "\(memo)")
    }

    // MARK: - A Chicago or Turabian note (L43)

    @Test("CitationParserTest: a Chicago or Turabian note is read from its volume on, not its head's words or date; its editors stop at the volume's number and title; and vol., vols. and pt. read as a title prints them (L43)")
    func noteIsReadFromItsVolume() throws {
        func words(_ text: String) throws -> [String] {
            let fragment = try #require(parser.parse(text).titleFragment, "\(text)")
            return fragment.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        }
        // The Chicago Manual of Style's own note on citing FRUS, as the app prints it: the head's words and
        // its year, 1970, are not the volume's, the general editor goes, and the volume's title stays.
        let faq = "The President’s Assistant for National Security Affairs (Kissinger) to President Nixon, memorandum, Washington, December 18, 1970, in *Foreign Relations of the United States, 1969–1976*, ed. Adam Howard, vol. 21, *Chile, 1969–1973*, ed. James McElveen and James Siekmeier (Government Printing Office, 2014), doc. 190."
        let parsed = parser.parse(faq)
        #expect(parsed.subseries == "1969-76")
        #expect(parsed.volumeNumber == "XXI")
        #expect(parsed.documentNumber == "190")
        let faqWords = try words(faq)
        #expect(faqWords.contains("chile") && faqWords.contains("1973"), "\(faqWords)")
        for word in ["kissinger", "nixon", "memorandum", "washington", "december", "1970", "adam", "mcelveen", "vol", "ed"] {
            #expect(!faqWords.contains(word), "\(word) in \(faqWords)")
        }
        // A pre-1918 title prints its transmittal date where the series' year would stand, so its year is the
        // text's first: the head's, while the head was read. Its part is the title's, "Part II", which alone
        // tells some of these volumes apart.
        let transmittal = "Mr. Fish to Mr. Washburne, Washington, January 5, 1872, in *Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual Message of the President, December 1, 1873*, pt. 2, vol. 3 (Government Printing Office, 1873), doc. 5."
        let old = parser.parse(transmittal)
        #expect(old.subseries == "1873")
        #expect(old.volumeNumber == "III")
        #expect(old.partNumber == 2)
        #expect(old.documentNumber == "5")
        let oldWords = try words(transmittal)
        for word in ["fish", "washburne", "1872", "pt", "vol"] {
            #expect(!oldWords.contains(word), "\(word) in \(oldWords)")
        }
        #expect(oldWords.contains("part") && oldWords.contains("ii"), "\(oldWords)")
        // A title that opens "Foreign Relations" prints its part in figures, as the note does.
        let korea = try words("Memorandum of Conversation, Washington, June 1, 1951, in *Foreign Relations of the United States, 1951*, vol. 7, pt. 1, *Korea and China* (Government Printing Office, 1983), doc. 5.")
        #expect(korea.contains("part") && korea.contains("1") && !korea.contains("i") && !korea.contains("pt"), "\(korea)")
        #expect(parser.parse("Memorandum of Conversation, Washington, June 1, 1951, in *Foreign Relations of the United States, 1951*, vol. 7, pt. 1, *Korea and China* (Government Printing Office, 1983), doc. 5.").partNumber == 1)
        // The 1861 volume's title names no series, and its note's head is left out all the same.
        let first = parser.parse("Mr. Seward to Mr. Adams, Washington, December 3, 1862, in *Message of the President of the United States to the Two Houses of Congress, at the Commencement of the Second Session of the Thirty-seventh Congress* (Government Printing Office, 1861), doc. 3.")
        #expect(first.subseries == "1861", "\(first.subseries ?? "none")")
        // A note with no heading opens with the series. "vols." and its numbers read as the title prints
        // them, and "vol. E–1" as "Volume E–1".
        let supplement = try words("*Foreign Relations of the United States, 1961–1963*, ed. Edward C. Keefer, vols. 7, 8, 9, *Arms Control and Disarmament; National Security Policy; Foreign Economic Policy, Microfiche Supplement*, ed. Evans Gerakas (Government Printing Office, 1997), doc. 1.")
        #expect(supplement.starts(with: ["foreign", "relations", "of", "the", "united", "states", "1961", "1963",
                                         "volumes", "vii", "viii", "ix", "arms"]), "\(supplement)")
        let global = try words("*Foreign Relations of the United States, 1969–1976*, ed. Edward C. Keefer, vol. E–1, *Documents on Global Issues, 1969–1972*, ed. Susan K. Holly and William B. McAllister (Government Printing Office, 2005), doc. 1.")
        #expect(global.starts(with: ["foreign", "relations", "of", "the", "united", "states", "1969", "1976",
                                     "volume", "e", "1", "documents"]), "\(global)")
        // No other citation is read as a note: the corpus's footnotes name the series "Foreign Relations", the
        // app's history.state.gov citation abbreviates nothing, and a short form opens with "FRUS".
        for text in ["Printed in Foreign Relations, 1950, vol. VII, p. 5.",
                     "_Foreign Relations of the United States_, 1961–1963, Volume XI, Cuban Missile Crisis and Aftermath, eds. Edward C. Keefer (Washington: Government Printing Office, 1996), Document 7.",
                     "FRUS, 1969–76, I, doc. 15"] {
            #expect(CitationParser.noteReading(of: text) == nil, "\(text)")
        }
    }
}

// MARK: - CitationLookupFieldsTests

/// The Citation Lookup form's fields, driven through the same `refreshed` / `input` calls the view
/// makes (#1474).
struct CitationLookupFieldsTests {

    private let parser = CitationParser()

    /// Applies a sequence of pastes the way the view's `onChange(of: pasteText)` does.
    private func pasting(_ texts: [String], into start: CitationLookupFields = CitationLookupFields()) -> CitationLookupFields {
        texts.reduce(start) { $0.refreshed(forPaste: $1, mode: .paste, parser: parser) }
    }

    @Test("A second paste re-derives every field: a Volume the new citation omits is empty (#1474)")
    func secondPasteEmptiesAnOmittedVolume() {
        let first = pasting(["FRUS, 1952-1954, vol. IV, doc. 90"])
        #expect(first.volume == "IV")
        #expect(first.document == "90")

        let second = pasting(["FRUS, 1913, doc. 707"], into: first)
        #expect(second.subseries == "1913")
        #expect(second.volume == "")
        #expect(second.document == "707")
    }

    @Test("A page-only citation after a document citation carries no Document into the lookup (#1474)")
    func pageOnlyAfterDocumentCarriesNoDocument() {
        let text = "FRUS, 1961–1963, vol. XIV, p. 50"
        let fields = pasting(["FRUS, 1961–1963, vol. V, doc. 84", text])
        #expect(fields.document == "")
        let input = fields.input(mode: .paste, pasteText: text, parser: parser)
        #expect(input.documentNumber == nil)
        #expect(input.pageNumber == 50)
        #expect(input.volumeNumber == "XIV")
    }

    @Test("Clearing the paste box empties every field and the hidden fragment (#1474)")
    func clearingThePasteEmptiesEverything() {
        let full = pasting(["Foreign Relations of the United States, 1952–1954, National Security Affairs, Volume II, Part 2, Document 41, p. 1050"])
        #expect(!full.subseries.isEmpty && !full.volume.isEmpty && !full.part.isEmpty
                && !full.document.isEmpty && !full.page.isEmpty)
        #expect(full.titleFragment != nil)

        for cleared in ["", "   \n"] {
            let fields = pasting([cleared], into: full)
            #expect(fields.subseries == "", "\(cleared.debugDescription)")
            #expect(fields.volume == "")
            #expect(fields.part == "")
            #expect(fields.document == "")
            #expect(fields.page == "")
            #expect(fields.titleFragment == nil)
            #expect(fields.exactReference == nil)
            #expect(!fields.isActionable(mode: .paste, pasteText: cleared, parser: parser))
        }
    }

    @Test("Entering Paste from Batch re-derives the fields from the text Batch changed (#1474)")
    func batchToPasteRederives() {
        let pasted = pasting(["FRUS, 1952-1954, vol. IV, doc. 90"])
        // Batch edited the shared text; no paste field was mounted to re-parse it.
        let batchText = "FRUS, 1913, doc. 707"
        let entered = pasted.refreshed(forPaste: batchText, mode: .paste, parser: parser)
        #expect(entered.volume == "")
        #expect(entered.document == "707")
        #expect(entered.subseries == "1913")
    }

    @Test("Entering Paste from Structured keeps the reader's structured edits (#1474)")
    func structuredToPasteKeepsEdits() {
        let text = "FRUS, 1952-1954, vol. IV, doc. 90"
        var fields = pasting([text])
        fields.document = "91"   // edited in Structured Entry; the paste text did not change
        let entered = fields.refreshed(forPaste: text, mode: .paste, parser: parser)
        #expect(entered.document == "91")
        #expect(entered.volume == "IV")
        // And a mode that is not Paste never re-derives anything.
        let structured = fields.refreshed(forPaste: "FRUS, 1913, doc. 707", mode: .structured, parser: parser)
        #expect(structured == fields)
    }

    @Test("Batch mode's Look Up follows the footnote block, not the Parsed Fields (#1474)")
    func batchActionableFollowsTheBlock() {
        let block = "1. FRUS, 1961–1963, vol. V, doc. 84.\n2. FRUS, 1961–1963, vol. XIV, p. 50."
        let empty = CitationLookupFields()
        #expect(empty.isActionable(mode: .batch, pasteText: block, parser: parser))
        #expect(!empty.isActionable(mode: .batch, pasteText: "  \n ", parser: parser))
        var filled = empty
        filled.document = "84"
        #expect(!filled.isActionable(mode: .batch, pasteText: "", parser: parser))
    }

    @Test("A pasted link enables Look Up and is forwarded exactly; an edited field withdraws it (#1474, #1977)")
    func linkForwardedOnlyWhileUnedited() {
        let url = "https://history.state.gov/historicaldocuments/frus1865p1/d373a"
        let fields = pasting([url])
        // d373a's number, with its letter (#1977); until then the Document field showed nothing.
        #expect(fields.document == "373a")
        #expect(fields.isActionable(mode: .paste, pasteText: url, parser: parser))
        #expect(fields.input(mode: .paste, pasteText: url, parser: parser).exactReference
                == CitationExactReference(volumeId: "frus1865p1", documentId: "d373a"))

        // A field the reader changed is what they will be looking up, so the link stops deciding.
        var edited = fields
        edited.document = "12"
        let editedInput = edited.input(mode: .paste, pasteText: url, parser: parser)
        #expect(editedInput.exactReference == nil)
        #expect(editedInput.documentNumber == "12")

        // Structured Entry never forwards a link it cannot show. It looks up what the fields
        // show, which since #1977 is the number 373a: until then they showed nothing to look up.
        let structured = fields.input(mode: .structured, pasteText: url, parser: parser)
        #expect(structured.exactReference == nil)
        #expect(structured.documentNumber == "373a")
        #expect(fields.isActionable(mode: .structured, pasteText: url, parser: parser))

        // A link whose id prints no number shows none, and Structured Entry has nothing to look up.
        let section = "https://history.state.gov/historicaldocuments/frus1865p1/ch3"
        let sectionFields = pasting([section])
        #expect(sectionFields.document == "")
        #expect(sectionFields.input(mode: .structured, pasteText: section, parser: parser).exactReference == nil)
        #expect(!sectionFields.isActionable(mode: .structured, pasteText: section, parser: parser))
    }

    @Test("Structured Entry's Part field reaches the lookup as a part number (#1474)")
    func structuredPartField() {
        var fields = CitationLookupFields()
        fields.subseries = "1952-54"
        fields.volume = "II"
        fields.document = "41"
        fields.part = "2"
        #expect(fields.input(mode: .structured, pasteText: "", parser: parser).partNumber == 2)
        fields.part = "II"
        #expect(fields.input(mode: .structured, pasteText: "", parser: parser).partNumber == 2)
        fields.part = ""
        #expect(fields.input(mode: .structured, pasteText: "", parser: parser).partNumber == nil)
    }

    @Test("A pasted part fills the Part field (#1474)")
    func pastedPartFillsThePartField() {
        #expect(pasting(["FRUS, 1952–1954, vol. II, pt. 2, doc. 41"]).part == "2")
    }

    @Test("A pasted printed number fills the Document field as printed, and the field reaches the lookup as one, typed in Structured Entry or left from a paste (#1977)")
    func printedNumberFillsTheDocumentField() {
        // The paste's number, as the volume prints it; a typed hyphen is the en dash it prints.
        for (text, document) in [("FRUS, 1898, Document 1190b", "1190b"),
                                 ("FRUS, 1981–1988, vol. V, Document C", "C"),
                                 ("FRUS, 1958–1960, vol. V, Document GT-6", "GT–6")] {
            let fields = pasting([text])
            #expect(fields.document == document, "\(text)")
            #expect(fields.input(mode: .paste, pasteText: text, parser: parser).documentNumber == document, "\(text)")
        }
        // Structured Entry, typed: until #1977 the field was read as an `Int`, and dropped all three.
        var fields = CitationLookupFields()
        fields.subseries = "1898"
        for (typed, number) in [("1190b", "1190b"), (" c ", "C"), ("gt-6", "GT–6"), ("015", "15")] {
            fields.document = typed
            #expect(fields.input(mode: .structured, pasteText: "", parser: parser).documentNumber == number, "\(typed)")
        }
        // Anything else names no document, as before.
        fields.document = "abc"
        #expect(fields.input(mode: .structured, pasteText: "", parser: parser).documentNumber == nil)
        #expect(!fields.isActionable(mode: .structured, pasteText: "", parser: parser))
    }
}

#if !SWIFT_PACKAGE // the suite below reads the app's Citation Lookup view's source
// MARK: - CitationLookupViewWiringTests

/// Pins that `CitationLookupView` makes the `CitationLookupFields` calls `CitationLookupFieldsTests`
/// drives (#1474 review round 1).
///
/// The fields' rules are tested as a value type, which is only worth something if the view calls
/// them: #1474's own defect was view wiring — an `onChange(of: pasteText)` that assigned
/// `parsed.x ?? oldValue` — and three plausible regressions (a deleted mode re-derive, the old
/// three-field Look Up gate, a lookup input rebuilt by hand without its part and link) passed every
/// one of #1474's tests. The view needs an `AppState` and a live form, and the by-eye pass could
/// not type into its paste field, so this reads the view's source instead. Each check is scoped to
/// ONE handler's body, with its comments removed, and matches ONE call statement in it — not a
/// substring anywhere in the file, which a stray comment or a sibling handler would satisfy.
struct CitationLookupViewWiringTests {

    /// The view's source.
    private static func viewSource() throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // FRUSExplorerTests/FRUSCoreKit
            .deletingLastPathComponent()   // FRUSExplorerTests
            .deletingLastPathComponent()   // repo root
            .appendingPathComponent("FRUSExplorer/Citation/CitationLookupView.swift")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// The brace-delimited body that follows the one occurrence of `anchor` in `source`, braces
    /// included, with `//` comments removed and whitespace collapsed to single spaces; `nil` when
    /// `anchor` does not occur exactly once, or no balanced body follows it.
    ///
    /// String literals are skipped when counting braces, escapes included, so an interpolation
    /// such as `"\(match.volumeId)"` does not end the scan; the bodies read here hold no block
    /// comments or raw strings.
    static func body(after anchor: String, in source: String) -> String? {
        let occurrences = source.ranges(of: anchor)
        guard occurrences.count == 1,
              var index = source[occurrences[0].upperBound...].firstIndex(of: "{") else { return nil }
        var depth = 0
        var inString = false
        var code = ""
        while index < source.endIndex {
            let character = source[index]
            let next = source.index(after: index)
            if inString {
                code.append(character)
                if character == "\\", next < source.endIndex {
                    code.append(source[next])
                    index = source.index(after: next)
                    continue
                }
                if character == "\"" { inString = false }
                index = next
                continue
            }
            if character == "/", next < source.endIndex, source[next] == "/" {
                index = source[index...].firstIndex(of: "\n") ?? source.endIndex
                continue
            }
            code.append(character)
            switch character {
            case "\"": inString = true
            case "{": depth += 1
            case "}":
                depth -= 1
                if depth == 0 {
                    return code.split(whereSeparator: \.isWhitespace).joined(separator: " ")
                }
            default: break
            }
            index = next
        }
        return nil
    }

    @Test("The scanner reads a body whole, without its comments, and refuses an anchor it cannot place")
    func scannerReadsOneBody() throws {
        let source = """
            func a() { // a comment { with a brace
                let s = "\\(x) }"
                call(1)
            }
            func b() { call(2) }
            """
        #expect(Self.body(after: "func a()", in: source) == #"{ let s = "\(x) }" call(1) }"#)
        #expect(Self.body(after: "func b()", in: source) == "{ call(2) }")
        #expect(Self.body(after: "func", in: source) == nil)
        #expect(Self.body(after: "func c()", in: source) == nil)
    }

    @Test("Entering a mode re-derives the fields through CitationLookupFields.refreshed (#1474)")
    func modeChangeRefreshesTheFields() throws {
        let body = try #require(Self.body(after: ".onChange(of: mode)", in: try Self.viewSource()))
        #expect(body.contains("fields = fields.refreshed(forPaste: pasteText, mode: newMode, parser: parser)"),
                "\(body)")
    }

    @Test("A paste re-derives the fields through CitationLookupFields.refreshed (#1474)")
    func pasteRefreshesTheFields() throws {
        let body = try #require(Self.body(after: ".onChange(of: pasteText)", in: try Self.viewSource()))
        #expect(body.contains("fields = fields.refreshed(forPaste: new, mode: mode, parser: parser)"),
                "\(body)")
    }

    @Test("Look Up is gated by CitationLookupFields.isActionable, and by nothing else (#1474)")
    func lookUpGateIsTheFieldsRule() throws {
        let source = try Self.viewSource()
        let gate = try #require(Self.body(after: "private var isInputActionable: Bool", in: source))
        #expect(gate == "{ fields.isActionable(mode: mode, pasteText: pasteText, parser: parser) }", "\(gate)")
        // The button and Return both go through that gate.
        let button = try #require(Self.body(after: "private var lookUpSection: some View", in: source))
        #expect(button.contains(".disabled(!isInputActionable || isSearching)"), "\(button)")
        let submit = try #require(Self.body(after: "private func submitIfActionable()", in: source))
        #expect(submit.contains("guard isInputActionable, !isSearching else { return }"), "\(submit)")
    }

    @Test("The lookup hands the engine CitationLookupFields.input whole, not a copy of its fields (#1474)")
    func lookupUsesTheFieldsInput() throws {
        let body = try #require(Self.body(after: "private func performLookup() async", in: try Self.viewSource()))
        #expect(body.contains("let input = fields.input(mode: mode, pasteText: pasteText, parser: parser)"),
                "\(body)")
        #expect(body.contains("matches = try await engine.match(input: input)"), "\(body)")
        // A hand-built input is how the part and the link were dropped before.
        #expect(!body.contains("CitationInput("), "\(body)")
    }

    @Test("A Batch row with one uncertain candidate shows that candidate's label (#1474 review round 1)")
    func batchRowShowsALoneCandidatesLabel() throws {
        let body = try #require(Self.body(after: "private func batchOutcomeLabel(_ row: BatchCitationRow)",
                                          in: try Self.viewSource()))
        // Row L139 (#2229): the fallback, the candidates' count, says one in the singular through `CountCopy.phrase`, and
        // its call spans lines, so the match ignores the spaces between them.
        #expect(body.filter { !$0.isWhitespace }.contains("Label(row.loneCandidateLabel??CountCopy.phrase(count,"),
                "\(body)")
    }

    /// Batch parses each pasted note on its own and never reads the Parsed Fields, so the form does
    /// not show them there (#1506): it showed them in every mode, holding the last paste's values,
    /// and a reader who edited one saw no effect on the batch. The section is one property, mounted
    /// only where the mode reads it (`CitationLookupMode.showsParsedFields`) — its one use, beside
    /// its declaration — and its header is declared nowhere else.
    @Test("Batch mode does not mount the Parsed Fields (#1506)")
    func batchDoesNotMountTheParsedFields() throws {
        let source = try Self.viewSource()
        let input = try #require(Self.body(after: "private var inputSection: some View", in: source))
        #expect(input.contains("if mode.showsParsedFields { parsedFieldsSection }"), "\(input)")
        #expect(!input.contains("citation.fields.header"), "\(input)")
        let fields = try #require(Self.body(after: "private var parsedFieldsSection: some View", in: source))
        #expect(fields.contains(#"Text(String(localized: "citation.fields.header", defaultValue: "Parsed Fields"))"#),
                "\(fields)")
        #expect(source.ranges(of: #"localized: "citation.fields.header""#).count == 1)
        // The section is named twice in the file: where it is declared, and the one use inside the
        // gate. A second use — beside `inputSection` in the form, say — would show it in Batch again
        // and pass every check above (review round 1).
        let uses = source.ranges(of: "parsedFieldsSection").count
        #expect(uses == 2, "parsedFieldsSection is named \(uses) times; its declaration and the gated use are 2")
    }

    /// The two rules the wiring above calls, each mode its own fixture: only Batch hides the
    /// Parsed Fields, and each mode starts in the field it reads (#1506).
    @Test("Only Batch hides the Parsed Fields, and each mode starts in the field it reads (#1506)")
    func modeRules() {
        #expect(!CitationLookupMode.batch.showsParsedFields)
        #expect(CitationLookupMode.paste.showsParsedFields)
        #expect(CitationLookupMode.structured.showsParsedFields)
        #expect(CitationLookupFocus.initial(for: .batch) == .batch)
        #expect(CitationLookupFocus.initial(for: .paste) == .paste)
        #expect(CitationLookupFocus.initial(for: .structured) == .subseries)
    }

    /// Entering Batch put the focus on the Subseries field, which Batch never reads — on iOS it
    /// raised the keyboard over a field the mode ignores, and the footnote editor had no focus
    /// binding at all (#1506). The editor takes the focus now, through the one rule the opening
    /// nudge and every mode change share.
    @Test("Batch mode focuses its footnote editor, through the rule every focus change uses (#1506)")
    func batchFocusesItsEditor() throws {
        let source = try Self.viewSource()
        let input = try #require(Self.body(after: "private var inputSection: some View", in: source))
        #expect(input.contains("TextEditor(text: $pasteText)"), "\(input)")
        #expect(input.contains(".focused($focusedField, equals: .batch)"), "\(input)")
        let modeChange = try #require(Self.body(after: ".onChange(of: mode)", in: source))
        #expect(modeChange.contains("focusedField = CitationLookupFocus.initial(for: newMode)"), "\(modeChange)")
        let opening = try #require(Self.body(after: ".task", in: source))
        #expect(opening.contains("focusedField = CitationLookupFocus.initial(for: mode)"), "\(opening)")
        // The rule is the only way focus is chosen by mode: no hand-written ternary is left.
        #expect(!source.contains("== .paste ? .paste : .subseries"))
    }

    /// The Batch summary is built by `BatchCitationOutcome.summary(of:)`, which counts a best guess
    /// in a bucket of its own (#1506, owner decision D17), and the view shows that summary whole.
    @Test("The Batch summary is the shared summary of the rows' outcomes (#1506)")
    func batchSummaryIsTheSharedOne() throws {
        let source = try Self.viewSource()
        let summary = try #require(Self.body(after: "private var batchSummary: String", in: source))
        #expect(summary == #"{ BatchCitationOutcome.summary(of: batchRows.map(\.outcome)) }"#, "\(summary)")
        let label = try #require(Self.body(after: "private func batchOutcomeLabel(_ row: BatchCitationRow)",
                                           in: source))
        #expect(label.contains("case .bestGuess:"), "\(label)")
    }
}
#endif
