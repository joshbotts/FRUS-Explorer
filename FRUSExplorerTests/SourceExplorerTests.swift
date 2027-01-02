// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftUI
import Synchronization
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

// MARK: - SourceExplorerTests

struct SourceExplorerTests {

    private let parser = SourceNoteParser()

    // MARK: - ParserTest

    @Test("ParserTest: each provenance type is correctly identified from representative source notes")
    func parserRecognizesAllProvenanceTypes() {
        // CFPF — Central Foreign Policy File with reel identifier
        let cfpfNarrative = "Source: Department of State, Central Foreign Policy File, Electronic Telegrams, D891080-0768. Secret; Exdis. Sent Immediate."
        if case .cfpfFile(_) = parser.parse(cfpfNarrative) {
            // pass — correctly classified as CFPF
        } else {
            Issue.record("Expected .cfpfFile for CFPF narrative, got \(parser.parse(cfpfNarrative))")
        }

        // Era 4 — State Dept. central files (non-CFPF full narrative)
        let centralNarrative = "Source: Department of State, Central Files 1967-69, POL 7 VIET S. Confidential."
        if case .centralFiles(let rg, _) = parser.parse(centralNarrative) {
            #expect(rg == "RG-59")
        } else {
            Issue.record("Expected .centralFiles for central files narrative, got \(parser.parse(centralNarrative))")
        }

        // Era 3b — lot file (inline)
        let lotFileInline = "SPA Files: Lot 61-D 146, Box 4581"
        if case .lotFile(_, let lot, _) = parser.parse(lotFileInline) {
            #expect(lot.contains("61-D 146"))
        } else {
            Issue.record("Expected .lotFile for inline lot file, got \(parser.parse(lotFileInline))")
        }

        // Era 4 — presidential library
        let libraryNarrative = "Source: Kennedy Library, National Security Files, Vietnam Country Series, CIA Cables. Confidential."
        if case .presidentialLibrary(let library, _, _) = parser.parse(libraryNarrative) {
            #expect(library.contains("Kennedy"))
        } else {
            Issue.record("Expected .presidentialLibrary, got \(parser.parse(libraryNarrative))")
        }

        // Previously published
        let published = "Source: Foreign Relations of the United States, 1952-1954, vol. XIV, p. 823."
        if case .previouslyPublished(_) = parser.parse(published) {
            // pass
        } else {
            Issue.record("Expected .previouslyPublished, got \(parser.parse(published))")
        }

        // Unrecognized
        let unknown = "Obtained from private collection."
        if case .unrecognized(_) = parser.parse(unknown) {
            // pass
        } else {
            Issue.record("Expected .unrecognized, got \(parser.parse(unknown))")
        }
    }

    // MARK: - MultiEraTest

    @Test("MultiEraTest: parser handles source notes from different historical eras without error")
    func multiEraParserHandlesAllFormats() {
        let fixtures: [(note: String, era: String)] = [
            // Era 2 — bare file number (1906–1910)
            ("File No. 17529.", "Era 2"),
            // Era 3a — decimal file (1910–1963)
            ("862S.01/10-1646", "Era 3a"),
            // Era 3b — lot file inline (1910–1963)
            ("EUR Files: Lot 61-D 48, Box 12", "Era 3b"),
            // Era 3c / Era 4 — full narrative
            ("Source: Department of State, Central Files. Secret; Priority.", "Era 3c/4 central"),
            ("Source: National Archives, Record Group 59, Central Foreign Policy File, 1964-66, POL 7 USSR. Confidential.", "Era 4 RG-59"),
            ("Source: Johnson Library, National Security Files, Memos to the President—Walt Rostow. Top Secret.", "Era 4 library"),
            ("Source: Department of State, EUR/SOV Files: Lot 70 D 417. Confidential.", "Era 4 lot"),
        ]

        for (note, era) in fixtures {
            let result = parser.parse(note)
            // Simply verify no crash and result is a valid case
            switch result {
            case .centralFiles, .lotFile, .presidentialLibrary, .foreignGovernmentArchive,
                    .previouslyPublished, .unrecognized, .naraCollection, .ciaCollection,
                    .cfpfFile, .namedFileSeries:
                break // any structured result is acceptable
            }
            _ = era // suppress unused warning
        }
    }

    // MARK: - NoMatchTest

    @Test("NoMatchTest: unrecognizable source note returns .unrecognized gracefully")
    func noMatchReturnsUnrecognized() {
        let bizarre = "Provenance unknown. Document acquired through informal channels circa 1970."
        let result = parser.parse(bizarre)

        guard case .unrecognized(let rawText) = result else {
            Issue.record("Expected .unrecognized for bizarre note, got \(result)")
            return
        }
        #expect(rawText.contains("Provenance unknown"))
    }

    @Test("NoMatchTest: empty string returns .unrecognized without crashing")
    func emptyStringReturnsUnrecognized() {
        let result = parser.parse("")
        if case .unrecognized(_) = result {
            // pass
        } else {
            Issue.record("Expected .unrecognized for empty string, got \(result)")
        }
    }

    // MARK: - APIKeyAbsenceTest

    @Test("APIKeyAbsenceTest: NARACatalogClient.hasAPIKey() returns false when no key stored")
    func apiKeyAbsenceReturnsFalse() async {
        // Use a fresh KeychainStore with nil access group (test partition)
        let store = KeychainStore(service: "test.nara-key-absence.\(UUID().uuidString)",
                                   accessGroup: nil)
        let client = NARACatalogClient(keychainStore: store)
        let hasKey = await client.hasAPIKey()
        #expect(hasKey == false)
    }

    @Test("APIKeyAbsenceTest: resolveLotFile throws .missingAPIKey when no key is stored")
    func lotFileThrowsMissingKeyWhenNoKey() async throws {
        let store = KeychainStore(service: "test.nara-missing-key.\(UUID().uuidString)",
                                   accessGroup: nil)
        let client = NARACatalogClient(keychainStore: store)
        do {
            _ = try await client.resolveLotFile(lotNumber: "61-D 146")
            Issue.record("Expected NARACatalogError.missingAPIKey to be thrown")
        } catch NARACatalogError.missingAPIKey {
            // Expected — pass
        } catch {
            Issue.record("Unexpected error type: \(error)")
        }
    }

    // MARK: - CentralFilesURLTest

    @Test("CentralFilesURLTest: resolveRG59CentralFiles returns URL containing the file identifier")
    func centralFilesURLContainsIdentifier() async {
        let client = NARACatalogClient()
        let identifier = "862S.01/10-1646"
        let url = client.resolveRG59CentralFiles(fileIdentifier: identifier)

        let urlString = url.absoluteString
        #expect(urlString.contains("catalog.archives.gov"))
        // URL-encoded form of the identifier should appear
        let encoded = identifier.addingPercentEncoding(
            withAllowedCharacters: .urlQueryAllowed
        ) ?? identifier
        #expect(urlString.contains("862S") || urlString.contains(encoded))
    }

    @Test("CentralFilesURLTest: resolveRG59CentralFiles scopes to RG 59 via search-within/388")
    func centralFilesURLIncludesRG59Filter() async {
        let client = NARACatalogClient()
        let url = client.resolveRG59CentralFiles(fileIdentifier: "711.94/3-251")
        // The `search-within/<naId>` route actually scopes to RG 59; the old inert
        // `f.parentDescriptionNaId` facet (ignored by today's catalog) is gone.
        #expect(url.absoluteString.contains("search-within/388"))
        #expect(!url.absoluteString.contains("parentDescriptionNaId"))
    }

    // MARK: - LotNumberNormalisationTest

    @Test("LotNorm: compact 63D135 produces three variants including spaced form")
    func compactLotNumberProducesVariants() {
        let variants = NARACatalogClient.lotNumberVariants(from: "63D135")
        #expect(variants.count == 3)
        #expect(variants[0] == "63D135")     // compact
        #expect(variants[1] == "63 D 135")   // spaced
        #expect(variants[2] == "63 D135")    // mixed
    }

    @Test("LotNorm: 'Lot 72D316' strips prefix and produces correct variants")
    func lotPrefixStripped() {
        let variants = NARACatalogClient.lotNumberVariants(from: "Lot 72D316")
        #expect(variants.contains("72D316"))
        #expect(variants.contains("72 D 316"))
    }

    @Test("LotNorm: spaced input 63 D 135 normalises to compact form first")
    func spacedLotNumberNormalisesToCompact() {
        let variants = NARACatalogClient.lotNumberVariants(from: "63 D 135")
        #expect(variants[0] == "63D135")
    }

    @Test("LotNorm: dashed input 63-D-135 normalises to compact form first")
    func dashedLotNumberNormalisesToCompact() {
        let variants = NARACatalogClient.lotNumberVariants(from: "63-D-135")
        #expect(variants[0] == "63D135")
    }

    @Test("LotNorm: 3-digit prefix 123D4567 preserved in all variants")
    func threeDigitPrefixPreserved() {
        let variants = NARACatalogClient.lotNumberVariants(from: "123D4567")
        #expect(variants[0] == "123D4567")
        #expect(variants[1] == "123 D 4567")
    }

    // MARK: - Phase2ReviewFixTest (Source Explorer Phase 2 adversarial-review fixes)

    @Test("ReviewFix: colon-styled inline lot cuts the lot number at the first colon")
    func colonStyledInlineLotCutsAtColon() {
        // 1946–54 CFM/SFM volumes chain segments with ':' — the colon tail must not
        // be baked into the lot key (finding 1).
        let note = "C.F.M. Files: Lot M–88: Box 2063: US Delegation Minutes"
        if case .lotFile(_, let lot, _) = parser.parse(note) {
            #expect(lot == "M–88")
            #expect(SourceNoteParser.lotFileNorm(lot) == "M88")
        } else {
            Issue.record("Expected .lotFile for colon-styled inline lot, got \(parser.parse(note))")
        }
    }

    @Test("ReviewFix: lotFileNorm defensively cuts colon tails and drops parens")
    func lotFileNormCutsColonTail() {
        #expect(SourceNoteParser.lotFileNorm("M–88: Box 2063: US Delegation Minutes") == "M88")
        #expect(SourceNoteParser.lotFileNorm("60 D 665)") == "60D665")
        #expect(SourceNoteParser.lotFileNorm("71–D 440") == "71D440")
    }

    @Test("ReviewFix: abstract with CIA Job citation tail routes to .ciaCollection, not a junk named series")
    func abstractCIAJobTailBeatsNamedSeries() {
        // The summary+classification fits the named-series shape; the concrete
        // queryable citation is in the tail (finding 2).
        let note = "Military production facilities. Secret. 2 pp. CIA Files, Job 80B01285A, Box 6."
        if case .ciaCollection(let job, _, _) = parser.parse(note) {
            #expect(job == "80B01285A")
        } else {
            Issue.record("Expected .ciaCollection for abstract CIA tail, got \(parser.parse(note))")
        }
    }

    @Test("ReviewFix: abstract WNRC RG tail routes to .naraCollection with the tail's record group")
    func abstractWNRCTailBeatsNamedSeries() {
        let note = "Top Secret. 11 pp. WNRC, RG 330, OASD/ISA Files, FRC 69 A 0926, Vietnam 1968."
        if case .naraCollection(let rg, _, _, _) = parser.parse(note) {
            #expect(rg == "330")
        } else {
            Issue.record("Expected .naraCollection for abstract WNRC tail, got \(parser.parse(note))")
        }
    }

    @Test("ReviewFix: lead-anchored NARA acronym in an abstract tail gates .naraCollection")
    func abstractNARAAcronymTail() {
        let note = "Assassination planning summary. Secret. 3 pp. NARA, RG 233, JFK Collection."
        if case .naraCollection(let rg, _, _, _) = parser.parse(note) {
            #expect(rg == "233")
        } else {
            Issue.record("Expected .naraCollection for NARA acronym tail, got \(parser.parse(note))")
        }
    }

    @Test("ReviewFix: Nixon Presidential Materials with a parenthetical FRC remark keeps its own identity")
    func nixonMaterialsNotMisattributedToFRCRecordGroup() {
        // The FRC accession describes the secondary OASD copy in the parenthetical,
        // not the cited H-Files original (finding 3).
        let note = "Source: National Archives, Nixon Presidential Materials, NSC Files, NSC Institutional Files (H-Files), Box H–115, WSAG Minutes, Originals, 1971. Top Secret. (Washington National Records Center, OSD Files, FRC 330 76 0197, Box 74, Vietnam 1971.)"
        if case .presidentialLibrary(let library, let collection, _) = parser.parse(note) {
            #expect(library == "Nixon Presidential Materials")
            #expect(collection == "NSC Files")
        } else {
            Issue.record("Expected .presidentialLibrary for Nixon Presidential Materials, got \(parser.parse(note))")
        }
    }

    @Test("ReviewFix: WNRC-led FRC accession outside parentheses still derives the record group")
    func wnrcLedFRCDerivationStillWorks() {
        let note = "Source: Washington National Records Center, OSD Files: FRC 330–78–0011, Box 63, Vietnam 1974. Secret."
        if case .naraCollection(let rg, _, _, _) = parser.parse(note) {
            #expect(rg == "330")
        } else {
            Issue.record("Expected .naraCollection for WNRC-led FRC note, got \(parser.parse(note))")
        }
    }

    @Test("ReviewFix: bare 'File' citation keeps the full dotted decimal identifier")
    func bareFileKeepsDottedDecimal() {
        // Corpus fixture (finding 5): pattern 2 previously truncated to '093'.
        let note = "File 093.11141/21."
        if case .centralFiles(_, let fileId) = parser.parse(note) {
            #expect(fileId == "093.11141/21")
        } else {
            Issue.record("Expected .centralFiles for bare File citation, got \(parser.parse(note))")
        }
        // Office-infix variant: the decimal grammar keeps the full location.
        let infixNote = "File 312.112 B61/50."
        if case .centralFiles(_, let fileId) = parser.parse(infixNote) {
            #expect(fileId == "312.112 B61/50")
        } else {
            Issue.record("Expected .centralFiles for infix File citation, got \(parser.parse(infixNote))")
        }
    }

    // MARK: - CFPFTest

    @Test("CFPF: 'Central Foreign Policy File' narrative parses as .cfpfFile")
    func cfpfNarrativeParsesCFPF() {
        let note = "Source: National Archives, RG 59, Central Foreign Policy File, P840114–1808. Secret."
        let result = parser.parse(note)
        guard case .cfpfFile(let fid) = result else {
            Issue.record("Expected .cfpfFile, got \(result)")
            return
        }
        #expect(fid == "P840114–1808")
    }

    @Test("CFPF: D-Reel identifier parses as .cfpfFile")
    func cfpfDReelParsesCFPF() {
        let note = "Source: National Archives, RG 59, Central Foreign Policy File, D740218–0840. Confidential."
        guard case .cfpfFile(let fid) = parser.parse(note) else {
            Issue.record("Expected .cfpfFile for D-Reel note")
            return
        }
        #expect(fid == "D740218–0840")
    }

    @Test("CFPF: AAD Electronic Telegrams reference parses as .cfpfFile")
    func aadTelegramParsesCFPF() {
        let note = "Part of the on-line Access to Archival Databases: Electronic Telegrams, P-Reel I."
        guard case .cfpfFile(_) = parser.parse(note) else {
            Issue.record("Expected .cfpfFile for AAD telegram note, got \(parser.parse(note))")
            return
        }
    }

    @Test("CFPF: 'Central Foreign Policy Files' (plural) also parses as .cfpfFile")
    func cfpfPluralParsesCFPF() {
        let note = "Source: National Archives, RG 59, Central Foreign Policy Files. Secret; Exdis."
        guard case .cfpfFile(_) = parser.parse(note) else {
            Issue.record("Expected .cfpfFile for CFPF plural note, got \(parser.parse(note))")
            return
        }
    }

    // MARK: - LotFileDesignatorTest

    @Test("LotFile: F-designator lot file returns RG-84")
    func fDesignatorLotFileIsRG84() {
        let note = "Cairo Legation Files: Lot 52F34"
        guard case .lotFile(let rg, let lot, _) = parser.parse(note) else {
            Issue.record("Expected .lotFile for F-designator note, got \(parser.parse(note))")
            return
        }
        #expect(rg == "RG-84")
        #expect(lot.contains("52F34") || lot.contains("52 F 34"))
    }

    @Test("LotFile: F-designator with spaces returns RG-84")
    func fDesignatorWithSpacesIsRG84() {
        let note = "Moscow Embassy Files: Lot 53 F 11"
        guard case .lotFile(let rg, _, _) = parser.parse(note) else {
            Issue.record("Expected .lotFile, got \(parser.parse(note))")
            return
        }
        #expect(rg == "RG-84")
    }

    @Test("LotFile: D-designator lot file returns RG-59")
    func dDesignatorLotFileIsRG59() {
        let note = "SPA Files: Lot 63D135, Box 12"
        guard case .lotFile(let rg, _, _) = parser.parse(note) else {
            Issue.record("Expected .lotFile for D-designator note, got \(parser.parse(note))")
            return
        }
        #expect(rg == "RG-59")
    }

    // MARK: - DecimalFilePeriodTest

    @Test("DecimalPeriod: pre-1906 year routes to 1789-1906 NARA page")
    func pre1906RoutesTo1789Period() async {
        let client = NARACatalogClient()
        let url = client.decimalFilePeriodURL(year: 1898)
        #expect(url.absoluteString.contains("1789-1906"))
        let label = client.decimalFilePeriodLabel(year: 1898)
        #expect(label == "1789–1906")
    }

    @Test("DecimalPeriod: year 1908 routes to 1906-1910 NARA page")
    func year1908RoutesTo1906Period() async {
        let client = NARACatalogClient()
        let url = client.decimalFilePeriodURL(year: 1908)
        #expect(url.absoluteString.contains("1906-1910"))
        let label = client.decimalFilePeriodLabel(year: 1908)
        #expect(label == "1906–1910")
    }

    @Test("DecimalPeriod: year 1965 routes to 1963-1973 NARA page")
    func year1965RoutesTo1963Period() async {
        let client = NARACatalogClient()
        let url = client.decimalFilePeriodURL(year: 1965)
        #expect(url.absoluteString.contains("1963-1973"))
        let label = client.decimalFilePeriodLabel(year: 1965)
        #expect(label == "1963–1973")
    }

    @Test("DecimalPeriod: filing manual for 1947 returns 1910-49 PDF")
    func filingManual1947Returns191049PDF() async {
        let client = NARACatalogClient()
        let url = client.filingManualURL(year: 1947)
        #expect(url != nil)
        #expect(url!.absoluteString.contains("manual-1910-49.pdf"))
    }

    @Test("DecimalPeriod: filing manual for 1963 returns 1963 classification handbook")
    func filingManual1963Returns1963Handbook() async {
        let client = NARACatalogClient()
        let url = client.filingManualURL(year: 1963)
        #expect(url != nil)
        #expect(url!.absoluteString.contains("1963.pdf"))
    }

    @Test("DecimalPeriod: filing manual for 1970 returns 1965-1973 handbook")
    func filingManual1970Returns19651973Handbook() async {
        let client = NARACatalogClient()
        let url = client.filingManualURL(year: 1970)
        #expect(url != nil)
        #expect(url!.absoluteString.contains("1965-1973.pdf"))
    }

    @Test("DecimalPeriod: filing manual for 1800 returns nil")
    func filingManual1800ReturnsNil() async {
        let client = NARACatalogClient()
        let url = client.filingManualURL(year: 1800)
        #expect(url == nil)
    }

    @Test("DecimalPeriod: CFPF FAQ and AAD URLs are archives.gov and aad.archives.gov")
    func cfpfURLsAreCorrect() async {
        let client = NARACatalogClient()
        #expect(client.cfpfFAQURL.absoluteString.contains("archives.gov"))
        #expect(client.cfpfFAQURL.absoluteString.contains("cfpf-faqs.pdf"))
        #expect(client.cfpfAADURL.absoluteString.contains("aad.archives.gov"))
    }

    // NARA removed the seven decimal-file sub-period pages (HTTP 404, verified
    // 2026-06-04) and consolidated them onto the 1910-1963 parent page — see
    // `decimalFilePeriodURL`. Every decimal-era year must therefore route to the
    // parent page, never to a sub-period path, while the human-readable *label*
    // stays period-specific.

    @Test("DecimalPeriod: year 1946 routes to the consolidated 1910-1963 page with a 1945–1949 label")
    func year1946RoutesToCorrectPeriod() async {
        let client = NARACatalogClient()
        let url = client.decimalFilePeriodURL(year: 1946)
        #expect(url.absoluteString.hasSuffix("rg-59-central-files/1910-1963"),
                "decimal-era years must use the consolidated parent page (sub-period pages 404)")
        let label = client.decimalFilePeriodLabel(year: 1946)
        #expect(label == "1945–1949")
    }

    @Test("DecimalPeriod: year 1912 routes to the consolidated 1910-1963 page with a 1910–1929 label")
    func year1912RoutesToCorrectPeriod() async {
        let client = NARACatalogClient()
        let url = client.decimalFilePeriodURL(year: 1912)
        #expect(url.absoluteString.hasSuffix("rg-59-central-files/1910-1963"))
        #expect(client.decimalFilePeriodLabel(year: 1912) == "1910–1929")
    }

    @Test("DecimalPeriod: year 1961 routes to the consolidated 1910-1963 page with a 1960–January 1963 label")
    func year1961RoutesToCorrectPeriod() async {
        let client = NARACatalogClient()
        let url = client.decimalFilePeriodURL(year: 1961)
        #expect(url.absoluteString.hasSuffix("rg-59-central-files/1910-1963"))
        #expect(client.decimalFilePeriodLabel(year: 1961) == "1960–January 1963")
    }

    @Test("DecimalPeriod: all 7 periods return archives.gov URLs")
    func allPeriodsReturnArchivesGovURLs() async {
        let client = NARACatalogClient()
        for year in [1915, 1935, 1942, 1947, 1952, 1957, 1961] {
            let url = client.decimalFilePeriodURL(year: year)
            #expect(url.absoluteString.contains("archives.gov"))
        }
    }

    // MARK: - Central-file era mid-year boundaries (NARA review, 2026-07-17)

    @Test("isDecimalFileNumber: dotted decimal numbers are decimal; subject-numeric / File No. are not")
    func isDecimalFileNumberDiscriminates() {
        // Decimal (1910–Jan 1963): a 2–3 digit class + optional country letters, then a dot.
        #expect(NARACatalogClient.isDecimalFileNumber("611.61/1-563"))
        #expect(NARACatalogClient.isDecimalFileNumber("862S.01/10-1646"))
        #expect(NARACatalogClient.isDecimalFileNumber("740.00112 European War 1939/6363"))
        #expect(NARACatalogClient.isDecimalFileNumber("500.A15A4"))
        // The dotless class-123 personnel decimals SourceNoteKit also treats as decimal.
        #expect(NARACatalogClient.isDecimalFileNumber("123M431/163"))
        #expect(NARACatalogClient.isDecimalFileNumber("123 F 84/16"))
        #expect(NARACatalogClient.isDecimalFileNumber("123 Ward, Angus I."))
        // Subject-numeric (Feb 1963–1973) and Numerical File (1906–1910) carry no leading class digits.
        #expect(!NARACatalogClient.isDecimalFileNumber("POL 27 ARAB-ISR"))
        #expect(!NARACatalogClient.isDecimalFileNumber("DEF 6 MLF"))
        #expect(!NARACatalogClient.isDecimalFileNumber("5276/1"))
        #expect(!NARACatalogClient.isDecimalFileNumber("195/597"))
        #expect(!NARACatalogClient.isDecimalFileNumber("17529"))
    }

    @Test("A decimal-form number dated 1964–1973 routes to its decimal home (form over year)")
    func decimalFormLateRoutesToDecimalHome() {
        let client = NARACatalogClient()
        // Consistency with the 1963/1974 rule: the filing system is fixed by the number, not the
        // document date, so a mis-dated/retrospective decimal citation keeps its decimal era.
        #expect(client.decimalFilePeriodURL(year: 1970, fileIdentifier: "611.61/462")
            .absoluteString.hasSuffix("rg-59-central-files/1910-1963"))
        #expect(client.filingManualURL(year: 1970, fileIdentifier: "611.61/462")?
            .absoluteString.contains("manual-1960-63.pdf") == true)
        // A subject-numeric number at 1973 still gets the 1965–1973 handbook (previously nil at 1973).
        #expect(client.filingManualURL(year: 1973, fileIdentifier: "POL 27 US")?
            .absoluteString.contains("1965-1973.pdf") == true)
    }

    @Test("1963 boundary: a decimal number (January) routes to the decimal era, not subject-numeric")
    func year1963DecimalRoutesToDecimalEra() {
        let client = NARACatalogClient()
        let id = "611.61/1-563"   // decimal → January 1963
        #expect(client.decimalFilePeriodURL(year: 1963, fileIdentifier: id)
            .absoluteString.hasSuffix("rg-59-central-files/1910-1963"))
        #expect(client.decimalFilePeriodLabel(year: 1963, fileIdentifier: id) == "1960–January 1963")
        #expect(client.filingManualURL(year: 1963, fileIdentifier: id)?
            .absoluteString.contains("manual-1960-63.pdf") == true)
    }

    @Test("1963 boundary: a subject-numeric number (February on) routes to the subject-numeric era")
    func year1963SubjectNumericRoutesToSubjectNumericEra() {
        let client = NARACatalogClient()
        let id = "POL 27 US"   // subject-numeric → February 1963 or later
        #expect(client.decimalFilePeriodURL(year: 1963, fileIdentifier: id)
            .absoluteString.hasSuffix("rg-59-central-files/1963-1973"))
        #expect(client.decimalFilePeriodLabel(year: 1963, fileIdentifier: id) == "February 1963–1973")
        #expect(client.filingManualURL(year: 1963, fileIdentifier: id)?
            .absoluteString.contains("records-classification-handbook-1963.pdf") == true)
    }

    @Test("Upper bound: a 1974+ central-files note no longer routes to the (ended) 1963–1973 era")
    func post1973RoutesToCFPFEra() {
        let client = NARACatalogClient()
        // Subject-numeric ended December 1973; a later central-files-shaped note goes to the CFPF era.
        let url = client.decimalFilePeriodURL(year: 1976, fileIdentifier: "POL 27 US")
        #expect(url.absoluteString.hasSuffix("rg-59-central-files/1973-1979"))
        #expect(!url.absoluteString.hasSuffix("1963-1973"))
        // A decimal-form number that late is a mis-dated decimal — it falls back to its decimal home.
        #expect(client.decimalFilePeriodURL(year: 1976, fileIdentifier: "611.61/462")
            .absoluteString.hasSuffix("rg-59-central-files/1910-1963"))
        // No filing manual applies past 1972.
        #expect(client.filingManualURL(year: 1976) == nil)
    }

    @Test("resolveRG59CentralFiles scopes to the RG 59 record group (388), not the CFPF subset")
    func rg59FallbackScopesToRecordGroup() {
        let client = NARACatalogClient()
        let url = client.resolveRG59CentralFiles(fileIdentifier: "711.94/3-251")
        #expect(url.absoluteString.contains("search-within/388"))
        #expect(!url.absoluteString.contains("302028"))
    }

    // MARK: - LibraryFallbackTest

    @Test("LibraryFallback: Kennedy Library routes to jfklibrary.org")
    func kennedyFallbackURL() async {
        let client = NARACatalogClient()
        let url = client.libraryFallbackURL(libraryName: "Kennedy Library")
        #expect(url.absoluteString.contains("jfklibrary.org"))
    }

    @Test("LibraryFallback: Nixon Materials routes to nixonlibrary.gov")
    func nixonFallbackURL() async {
        let client = NARACatalogClient()
        let url = client.libraryFallbackURL(libraryName: "Nixon Presidential Materials")
        #expect(url.absoluteString.contains("nixonlibrary.gov"))
    }

    @Test("LibraryFallback: unknown library routes to archives.gov/presidential-libraries")
    func unknownLibraryDefaultURL() async {
        let client = NARACatalogClient()
        let url = client.libraryFallbackURL(libraryName: "Unknown Institute")
        #expect(url.absoluteString.contains("archives.gov/presidential-libraries"))
    }

    // MARK: - CIAResearchURLTest

    @Test("CIA: job number pre-populated in CREST search URL")
    func ciaJobNumberInURL() async {
        let client = NARACatalogClient()
        let url = client.ciaResearchURL(jobNumber: "80B01285A")
        #expect(url.absoluteString.contains("cia.gov/readingroom"))
        #expect(url.absoluteString.contains("80B01285A"))
    }

    @Test("CIA: nil job number returns general reading room URL")
    func ciaNoJobReturnsReadingRoom() async {
        let client = NARACatalogClient()
        let url = client.ciaResearchURL(jobNumber: nil)
        #expect(url.absoluteString == "https://www.cia.gov/readingroom/")
    }
}

// MARK: - SourceNoteExtractionTests

/// Tests for `extractSourceNote(from:)` covering all three placement patterns found
/// in actual FRUS TEI XML across different eras of the series.
struct SourceNoteExtractionTests {

    // MARK: - Standard placement

    @Test("Standard: <note type='source'> as direct child of document div")
    func standardDocumentLevelSourceNote() {
        // Most common pattern: <note type="source" n="1"> is a top-level sibling of
        // <head>, <dateline>, and <p> inside <div type="document">.
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("1. Memorandum From the Secretary of State to the President")]),
            .dateline(children: [.text("Washington, January 20, 1969.")]),
            .paragraph(children: [.text("Body text.")]),
            .footnote(id: "d1fn1", type: .source, printedNumber: "1",
                      children: [.text("Source: National Archives, RG 59, Central Foreign Policy File, D890001-0001.")])
        ]
        let result = extractSourceNote(from: nodes)
        #expect(result == "Source: National Archives, RG 59, Central Foreign Policy File, D890001-0001.")
    }

    @Test("Standard: returns nil when no source note is present")
    func noSourceNoteReturnsNil() {
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("Editorial Note")]),
            .paragraph(children: [.text("This is an editorial note with no source footnote.")])
        ]
        #expect(extractSourceNote(from: nodes) == nil)
    }

    @Test("Standard: ignores numbered footnotes that are not type=source")
    func regularFootnoteNotExtracted() {
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("1. Telegram")]),
            .paragraph(children: [.text("Text.")]),
            .footnote(id: "d1fn1", type: .footnote, printedNumber: "1",
                      children: [.text("This is a regular editorial footnote, not a source note.")])
        ]
        #expect(extractSourceNote(from: nodes) == nil)
    }

    // MARK: - Nixon-Ford era: <seg type="source"> inside generic <note>

    @Test("Nixon-Ford: <seg type='source'> inside untyped <note> — bare seg child")
    func nixonFordSegSourceBare() {
        // Nixon-Ford era electronic volumes use a single <note n="1"> containing both
        // <seg type="summary"> and <seg type="source"> as direct children.
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("1. Memorandum of Conversation")]),
            .footnote(
                id: "d1fn1", type: .unclassified, printedNumber: "1",
                children: [
                    .unknown(name: "seg", attributes: ["type": "summary"], children:
                             [.text("Summary: Kissinger met with Dobrynin to discuss SALT.")]),
                    .unknown(name: "seg", attributes: ["type": "source"], children:
                             [.text("Source: Library of Congress, Manuscript Division, Kissinger Papers, Box 374, Chronological File.")])
                ]
            )
        ]
        let result = extractSourceNote(from: nodes)
        #expect(result == "Source: Library of Congress, Manuscript Division, Kissinger Papers, Box 374, Chronological File.")
    }

    @Test("Nixon-Ford: <seg type='source'> wrapped in <p> inside untyped <note>")
    func nixonFordSegSourceInParagraph() {
        // Some Nixon-Ford volumes wrap each seg in a <p> element.
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("1. Backchannel Message")]),
            .footnote(
                id: "d1fn1", type: .unclassified, printedNumber: "1",
                children: [
                    .paragraph(children: [
                        .unknown(name: "seg", attributes: ["type": "summary"], children: [.text("Summary: Discussed arms control.")])
                    ]),
                    .paragraph(children: [
                        .unknown(name: "seg", attributes: ["type": "source"], children: [.text("Source: National Security Archive, Kissinger Transcripts.")])
                    ])
                ]
            )
        ]
        let result = extractSourceNote(from: nodes)
        #expect(result == "Source: National Security Archive, Kissinger Transcripts.")
    }

    @Test("Nixon-Ford: untyped note without a source seg returns nil")
    func nixonFordUntypedNoteWithoutSourceSegReturnsNil() {
        let nodes: [FRUSASTNode] = [
            .footnote(
                id: "d1fn1", type: .unclassified, printedNumber: "1",
                children: [
                    .unknown(name: "seg", attributes: ["type": "summary"], children: [.text("Summary: Only a summary, no source.")])
                ]
            )
        ]
        #expect(extractSourceNote(from: nodes) == nil)
    }

    // MARK: - Source note inside <head>

    @Test("Head-placement: <note type='source'> nested inside <head> element")
    func sourceNoteInsideHead() {
        // Some volumes (particularly earlier eras) embed the source note inside the
        // document heading rather than as a separate sibling of the heading.
        let nodes: [FRUSASTNode] = [
            .head(children: [
                .text("1. Telegram From the Embassy in Moscow to the Department of State"),
                .footnote(id: "d1fn1", type: .source, printedNumber: "1",
                          children: [.text("Source: Department of State, Central Files, 761.00/1-2069.")])
            ]),
            .paragraph(children: [.text("Body text.")])
        ]
        let result = extractSourceNote(from: nodes)
        #expect(result == "Source: Department of State, Central Files, 761.00/1-2069.")
    }

    // MARK: - Withheld inline source note

    @Test("Withheld inline: <note type='source' rend='inline'> produces extractable .footnote node")
    func withheldInlineSourceNoteIsExtractable() {
        // <note type="source" rend="inline"> is used for withheld documents.
        // The parser must NOT make these transparent (isTransparent returns false when
        // type="source"), so a .footnote(type: .source) node is created and is
        // reachable by extractSourceNote.
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("2. Memorandum")]),
            // This node is what the parser produces after the isTransparent fix:
            // rend="inline" type="source" → NOT transparent → .footnote(type: .source)
            .footnote(id: nil, type: .source, printedNumber: nil,
                      children: [.text("[Source: Johnson Library, National Security File, Vietnam, Vol. I. No classification marking. 2 pages of source text. Not declassified.]")]),
            .paragraph(children: [.text("[Not declassified.]")])
        ]
        let result = extractSourceNote(from: nodes)
        #expect(result?.contains("Johnson Library") == true)
        #expect(result?.contains("Not declassified") == true)
        // Phase 1 wrapper normalisation: the "[Source: …]" brackets collapse so both
        // encodings store one shape and the "Source:" narrative parser branch fires.
        #expect(result?.hasPrefix("Source:") == true)
        #expect(result?.hasSuffix("]") == false)
    }

    // MARK: - Priority and edge cases

    @Test("Priority: 'Source:'-prefixed head-nested note found before top-level one (import.xq chain)")
    func headNestedTakesPriorityOverTopLevel() {
        // When both patterns are present and the head-nested note carries the
        // `Source:` prefix, the head-nested note wins — the frus-sources locator
        // chain (import.xq) checks head/note[@type='source'] before the top-level
        // inline note. 29 corpus documents carry both encodings; in the ones where
        // the head note is the real citation (e.g. frus1952-54v07p1 d57/d64,
        // frus1952-54v14p1 d75, whose top-level note is just "[Translation]" /
        // "[Extract]"), it is `Source:`-prefixed.
        let nodes: [FRUSASTNode] = [
            .head(children: [
                .text("Document"),
                .footnote(id: "head-fn", type: .source, printedNumber: nil,
                          children: [.text("Source: Head-nested note.")])
            ]),
            .footnote(id: "div-fn", type: .source, printedNumber: "1",
                      children: [.text("Source: Top-level note.")])
        ]
        #expect(extractSourceNote(from: nodes) == "Source: Head-nested note.")
    }

    @Test("Priority: dual-encoding — top-level citation wins over a non-prefixed head remark")
    func topLevelCitationWinsOverHeadRemark() {
        // 25 pre-1955 documents (frus1949v01, frus1952-54v01p2/v03/v05p1) nest an
        // editorial remark — no `Source:` prefix — in <head> while the real
        // decimal/lot citation is the top-level inline note. The head remark must
        // defer to the top-level citation, or the document loses its citation_era
        // and archival-neighbor keys (adversarial-review finding 1; modeled on
        // frus1952-54v03 d453).
        let nodes: [FRUSASTNode] = [
            .head(children: [
                .text("Memorandum by the Deputy Assistant Secretary of State"),
                .footnote(id: "head-fn", type: .source, printedNumber: "1",
                          children: [.text("Source text indicates this memorandum was dictated Nov. 13.")])
            ]),
            .footnote(id: "div-fn", type: .source, printedNumber: nil,
                      children: [.text("310.2/8–2753")])
        ]
        #expect(extractSourceNote(from: nodes) == "310.2/8–2753")
    }

    @Test("Priority: non-prefixed head remark is still used when no top-level note exists")
    func headRemarkFallbackWhenNoTopLevelNote() {
        // ~1,991 corpus documents (frus1961-63 microfiche supplements, 1931–48
        // volumes) have a non-`Source:`-prefixed head-nested note and NO top-level
        // alternative — the deferred whole-note fallback must still serve them.
        let nodes: [FRUSASTNode] = [
            .head(children: [
                .text("Telegram"),
                .footnote(id: "head-fn", type: .source, printedNumber: "1",
                          children: [.text("Department of State, Central Files, 611.61/4–1861.")])
            ]),
            .paragraph(children: [.text("Body text.")])
        ]
        #expect(extractSourceNote(from: nodes)
                == "Department of State, Central Files, 611.61/4–1861.")
    }

    @Test("Edge: source note with whitespace-only children returns nil")
    func whitespaceOnlyChildrenReturnsNil() {
        let nodes: [FRUSASTNode] = [
            .footnote(id: "d1fn1", type: .source, printedNumber: "1",
                      children: [.text("   \n  ")])
        ]
        #expect(extractSourceNote(from: nodes) == nil)
    }
}

// MARK: - ClassificationMarkingTests

/// Verifies `SourceNoteParser.classificationMarking(fromSourceNote:)` — the S1
/// sentence-2 split (frus-sources sentence model): sentence 1 = archival citation,
/// sentence 2 = classification markings, remainder = remarks. The extractor must be
/// conservative: nil rather than junk when sentence 2 is not markings. Since #1856 (index
/// version 73) it also offers its gates the sentences after sentence 2, where a stop inside
/// the citation or a digit-led remark moved the marking; every note here reads as before, and
/// `SourceNoteKitTests`' `ClassificationMarkingReachTests` pins how far the reading reaches.
@Suite("ClassificationMarkingTests")
struct ClassificationMarkingTests {

    @Test("real markings: simple level plus caveat")
    func levelPlusCaveat() {
        let note = "Source: Department of State, Central Files, 396.1 GE/7–854. Secret; Nodis."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == "Secret; Nodis")
    }

    @Test("real markings: Top Secret with multi-word caveats, remarks excluded")
    func topSecretMultiCaveat() {
        let note = "Source: Library of Congress, Manuscript Division, Kissinger Papers, Box CL 101, Geopolitical File, Algeria, April–May 1974. Secret; Sensitive; Exclusively Eyes Only. Kissinger met with Boumediene in Algiers en route to the Middle East."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note)
                == "Secret; Sensitive; Exclusively Eyes Only")
    }

    @Test("real markings: 'No classification marking' statement is accepted")
    func noClassificationMarking() {
        let note = "Source: Johnson Library, National Security File, Country File, Vietnam, Memos and Miscellaneous. No classification marking."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note)
                == "No classification marking")
    }

    @Test("non-marking second sentence returns nil (prose remark)")
    func proseRemarkReturnsNil() {
        let note = "Source: Library of Congress, Manuscript Division, Kissinger Papers, Box CL 168, Geopolitical File. Sent for information."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == nil)
    }

    @Test("non-marking second sentence returns nil (long sentence, no vocabulary)")
    func longSentenceReturnsNil() {
        let note = "Source: National Archives, RG 59, Central Files 1967–69, POL 27 ARAB–ISR. A copy was sent to the White House for the President's evening reading and to the Embassy in Tel Aviv."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == nil)
    }

    @Test("second sentence containing digits returns nil (received-time remark)")
    func digitsReturnNil() {
        let note = "Source: Department of State, Central Files, 611.3722/10–2062. Received at 7:31 p.m. on October 20."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == nil)
    }

    @Test("single-sentence note returns nil (no sentence 2)")
    func singleSentenceReturnsNil() {
        #expect(SourceNoteParser.classificationMarking(
            fromSourceNote: "Source: Department of State, Central Files, 761.00/1-2069.") == nil)
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: "711.00/11–552") == nil)
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: "") == nil)
    }

    @Test("lowercase or run-on fragments after a valid level return nil")
    func lowercaseFragmentReturnsNil() {
        let note = "Source: Department of State, Central Files, 601.0093/5–1553. Secret; drafted by the Executive Secretariat after the meeting adjourned."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == nil)
    }

    @Test("abbreviation split ('U.S. Government') truncating the marking sentence returns nil")
    func abbreviationSplitReturnsNil() {
        // The sentence-boundary regex has no abbreviation model, so it splits inside
        // "U.S. Government" and the candidate ends "…Dissemination to U.S" — the
        // interior '.' in the last fragment must reject the whole candidate rather
        // than store the truncated junk (adversarial-review finding 3).
        let note = "Source: Department of State, INR Files. Top Secret; SUEDE; Dissemination to U.S. Government agencies only."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == nil)
    }

    @Test("missing space after the marking period (run-on remark) returns nil")
    func missingSpaceRunOnReturnsNil() {
        // TEI missing the space after "Priority." defeats the boundary regex, so the
        // remark rides along inside the fragment — the interior '.' gate rejects it.
        let note = "Source: Department of State, Central Files, 601.0093/5–1553. Confidential; Priority.Drafted by Dulles."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == nil)
    }

    @Test("capitalized remark-verb fragment ('Drafted by …') returns nil")
    func remarkVerbFragmentReturnsNil() {
        // A short capitalized remark like "Drafted by Seward (FE/CA/RA)" passes the
        // 4-word shape gate; the remark-verb gate must reject it.
        let note = "Source: Department of State, Central Files, 601.0093/5–1553. Confidential; Priority; Drafted by Seward (FE/CA/RA)."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: note) == nil)
    }
}

// MARK: - ArchivalNeighborMatchingTests

/// Verifies `ParsedSourceNote.supportsArchivalNeighbors` / `archivalNeighborKey`, which the
/// Source Explorer uses to decide whether the "Documents from This Collection" section can
/// match neighbors and to explain an empty result.
@Suite("ArchivalNeighborMatchingTests")
struct ArchivalNeighborMatchingTests {

    @Test("matchable archival note types expose a key")
    func matchableTypes() {
        #expect(ParsedSourceNote.lotFile(recordGroup: "RG-59", lotNumber: "63 D 123", fileIdentifier: nil).supportsArchivalNeighbors)
        #expect(ParsedSourceNote.lotFile(recordGroup: nil, lotNumber: "63 D 123", fileIdentifier: nil).archivalNeighborKey == "Lot 63 D 123")

        #expect(ParsedSourceNote.presidentialLibrary(library: "Kennedy Library", collection: "National Security Files", fileIdentifier: nil).supportsArchivalNeighbors)

        // central files require a decimal identifier
        #expect(ParsedSourceNote.centralFiles(recordGroup: "59", fileIdentifier: "611.51/10-1646").supportsArchivalNeighbors)
        #expect(ParsedSourceNote.centralFiles(recordGroup: "59", fileIdentifier: "611.51/10-1646").archivalNeighborKey == "611.51")

        // nara collection with a lot keys on the lot
        #expect(ParsedSourceNote.naraCollection(recordGroup: "59", series: "Decimal File", lotFile: "64 D 199", box: nil).supportsArchivalNeighbors)
    }

    @Test("W-17 route arms expose keys where the switch now matches")
    func w17RouteArmKeys() {
        // The pre-1910 Numerical File / dotless file numbers: same pre-slash location
        // rule as the dotted decimal form.
        #expect(ParsedSourceNote.centralFiles(recordGroup: "59", fileIdentifier: "3767/5").archivalNeighborKey == "3767")
        #expect(ParsedSourceNote.centralFiles(recordGroup: "59", fileIdentifier: "320/10512").archivalNeighborKey == "320")
        // A no-lot collection with a real series name keys on (RG, series) — for any
        // record group, including 59, since W-17 session 1 moved the boundary from the
        // record group to the series name.
        #expect(ParsedSourceNote.naraCollection(recordGroup: "84", series: "Moscow Post Files", lotFile: nil, box: nil).archivalNeighborKey == "RG 84: Moscow Post Files")
        #expect(ParsedSourceNote.naraCollection(recordGroup: "59", series: "Conference Files: FRC 83–0068", lotFile: nil, box: nil).archivalNeighborKey == "RG 59: Conference Files: FRC 83–0068")
        // The CFPF film segment, each prefix letter. The N-Reels have routed since index version 81 (L171).
        #expect(ParsedSourceNote.cfpfFile(fileIdentifier: "N850001–0117").archivalNeighborKey == "Central Foreign Policy File, film N850001")
        #expect(ParsedSourceNote.cfpfFile(fileIdentifier: "P820123–1320").archivalNeighborKey == "Central Foreign Policy File, film P820123")
        #expect(ParsedSourceNote.cfpfFile(fileIdentifier: "D780225-0373").archivalNeighborKey == "Central Foreign Policy File, film D780225")
        // The CIA job arm has routed since #808; the key closing that mirror hole.
        #expect(ParsedSourceNote.ciaCollection(jobNumber: "80–00810A", box: nil, description: "DDI files").archivalNeighborKey == "CIA Job 80–00810A")
    }

    @Test("unmatchable note types expose no key")
    func unmatchableTypes() {
        // A central-files-NAMED series is not a cohort at parse level — the class arm
        // needs the raw citation, so the parse-level key stays nil and
        // `archivalNeighborsWithCohort` supplies the class basis when one resolves.
        #expect(!ParsedSourceNote.naraCollection(recordGroup: "59", series: "Decimal File", lotFile: nil, box: nil).supportsArchivalNeighbors)
        #expect(!ParsedSourceNote.naraCollection(recordGroup: "59", series: "Central Files 1967–69", lotFile: nil, box: nil).supportsArchivalNeighbors)
        #expect(!ParsedSourceNote.previouslyPublished(citation: "FRUS 1958-60, vol. X").supportsArchivalNeighbors)
        #expect(!ParsedSourceNote.unrecognized(rawText: "Source: see footnote 3").supportsArchivalNeighbors)
        // Measured OCR junk keeps its nil under the dotless shape gate.
        #expect(ParsedSourceNote.centralFiles(recordGroup: "59", fileIdentifier: "( less than 1 line not declassified )").archivalNeighborKey == nil)
        #expect(ParsedSourceNote.centralFiles(recordGroup: "59", fileIdentifier: "/4/63-5/63)").archivalNeighborKey == nil)
        // A CFPF identifier without the P/D+6-digit film shape has no segment to key on.
        #expect(ParsedSourceNote.cfpfFile(fileIdentifier: "P-reel 12").archivalNeighborKey == nil)
    }
}

// MARK: - ArchivalNeighborsRequestTests (Source Explorer Phase 5, S6)

/// The macOS Archival Neighbors window hand-off value: every case must survive a
/// Codable round-trip (SwiftUI restores the window from the encoded value), the
/// convenience initializers must map surface targets losslessly, and the flattened
/// alias fallback must reconstruct exactly what the sheet loader used to pass.
struct ArchivalNeighborsRequestTests {

    /// Encodes then decodes a request and expects payload equality.
    private func roundTrip(_ request: ArchivalNeighborsRequest) throws -> ArchivalNeighborsRequest {
        let data = try JSONEncoder().encode(request)
        return try JSONDecoder().decode(ArchivalNeighborsRequest.self, from: data)
    }

    @Test("every request shape survives the Codable round-trip window restoration relies on")
    func codableRoundTrip() throws {
        let requests: [ArchivalNeighborsRequest] = [
            .document(volumeId: "frus1961-63v01", documentId: "d42", documentYear: 1962),
            .document(volumeId: "frus1961-63v01", documentId: "d42", documentYear: nil),
            .volumeSource(lotFile: "64 D 199", recordGroup: "59", series: "PPS Files",
                          repository: nil, decimalClass: nil,
                          aliasLotFileNorm: "64D199", aliasNames: ["PPS Files", "Policy Planning Staff Files"],
                          anchorVolumeId: "frus1961-63v01"),
            .volumeSource(lotFile: nil, recordGroup: nil, series: "National Security Files",
                          repository: "Kennedy Library", decimalClass: nil,
                          aliasLotFileNorm: nil, aliasNames: [],
                          anchorVolumeId: nil),
            .collection(lotFileNorm: "64D199", repository: nil, recordGroup: "59",
                        names: ["PPS Files", "Policy Planning Staff Files"]),
            .decimalClass("POL 27 ARAB-ISR"),
            .decimalClass("868.00", years: 1950...1963)
        ]
        for request in requests {
            #expect(try roundTrip(request) == request)
        }
        // A window kept before a file could have years of its own (row L215).
        let kept = try JSONDecoder().decode(ArchivalNeighborsRequest.self, from: Data(#"{"decimalClass":{"_0":"868.00"}}"#.utf8))
        #expect(kept == .decimalClass("868.00"))
    }

    @Test("docKey init maps the document-keyed surfaces' sheet item losslessly")
    func docKeyInit() {
        let key = ArchivalNeighborsDocKey(volumeId: "frus1969-76v33", documentId: "d7", documentYear: 1971)
        #expect(ArchivalNeighborsRequest(docKey: key)
                == .document(volumeId: "frus1969-76v33", documentId: "d7", documentYear: 1971))
    }

    @Test("volumeSource init flattens the alias fallback and reconstruction restores it")
    func volumeSourceAliasFallbackRoundTrip() {
        var target = VolumeSourceNeighborsTarget(
            lotFile: "64 D 199", recordGroup: "59", series: "PPS Files",
            repository: nil, decimalClass: nil, volumeId: "frus1961-63v01")
        target.aliasFallback = IndexingPipeline.CollectionAliasFallback(
            lotFileNorm: "64D199", names: ["PPS Files", "Policy Planning Staff Files"])
        let request = ArchivalNeighborsRequest(volumeSource: target)
        #expect(request.reconstructedAliasFallback == target.aliasFallback)

        // No fallback attached → none reconstructed (nil and empty are "no fallback").
        let bare = ArchivalNeighborsRequest(volumeSource: VolumeSourceNeighborsTarget(
            lotFile: nil, recordGroup: "84", series: "Saigon Embassy Files",
            repository: nil, decimalClass: nil, volumeId: "frus1969-76v33"))
        #expect(bare.reconstructedAliasFallback == nil)

        // Non-volumeSource shapes never carry a fallback.
        #expect(ArchivalNeighborsRequest.decimalClass("POL 27").reconstructedAliasFallback == nil)
    }

    @Test("collectionRecord init carries the record keys and the canonical-name-first form list")
    func collectionRecordInit() {
        let record = AuthorityCollectionRecord(
            id: "lot:64D199", name: "PPS Files", repository: nil, recordGroup: "59",
            lotFileNorm: "64D199", aliases: ["Policy Planning Staff Files"],
            volumeIds: ["frus1952-54v02"])
        #expect(ArchivalNeighborsRequest(collectionRecord: record)
                == .collection(lotFileNorm: "64D199", repository: nil, recordGroup: "59",
                               names: ["PPS Files", "Policy Planning Staff Files"]))
    }

    @Test("value identity drives window reuse: equal payloads focus, distinct payloads spawn")
    func hashableIdentity() {
        let a = ArchivalNeighborsRequest.document(volumeId: "v", documentId: "d1", documentYear: nil)
        let b = ArchivalNeighborsRequest.document(volumeId: "v", documentId: "d1", documentYear: nil)
        let c = ArchivalNeighborsRequest.document(volumeId: "v", documentId: "d2", documentYear: nil)
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
        #expect(a != c)
        #expect(ArchivalNeighborsRequest.decimalClass("POL 27")
                != ArchivalNeighborsRequest.decimalClass("POL 27 ARAB-ISR"))
        // Greece's file and Yugoslavia's have one number, and a window each (row L215).
        #expect(ArchivalNeighborsRequest.decimalClass("868.00", years: 1910...1949)
                != ArchivalNeighborsRequest.decimalClass("868.00", years: 1950...1963))
    }
}

// MARK: - CrossVolumeProvenanceRequestTests (macOS UI audit B2)

/// The macOS Cross-Volume Provenance window hand-off value: it must survive the
/// Codable round-trip window restoration relies on, and its value identity drives
/// `openWindow(value:)` reuse (equal payloads focus the existing window, distinct
/// payloads spawn a new one).
struct CrossVolumeProvenanceRequestTests {

    @Test("the request survives the Codable round-trip window restoration relies on")
    func codableRoundTrip() throws {
        let request = CrossVolumeProvenanceRequest(
            title: "Presidential Correspondence: Lot 66 D 204",
            volumeIds: ["frus1958-60v07p2", "frus1961-63v13", "frus1961-63v14"])
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(CrossVolumeProvenanceRequest.self, from: data)
        #expect(decoded == request)
        #expect(decoded.title == request.title)
        #expect(decoded.volumeIds == request.volumeIds)
    }

    @Test("value identity drives window reuse: equal payloads focus, distinct payloads spawn")
    func hashableIdentity() {
        let a = CrossVolumeProvenanceRequest(title: "PPS Files", volumeIds: ["v1", "v2"])
        let b = CrossVolumeProvenanceRequest(title: "PPS Files", volumeIds: ["v1", "v2"])
        let c = CrossVolumeProvenanceRequest(title: "PPS Files", volumeIds: ["v1", "v3"])
        let d = CrossVolumeProvenanceRequest(title: "NSC Files", volumeIds: ["v1", "v2"])
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
        #expect(a != c)
        #expect(a != d)
    }
}

// MARK: - VolumeSourcesResolutionTests

/// The #351 source guard on `VolumeSourcesIndex.resolution(recordGroup:lotFile:)`: a
/// fileUnit-level lot resolution is withheld at the single choke point every consumer reads
/// (the browser Sources row **and** the Collections "Sources & Archives" export), so a
/// wrong-collection NARA link cannot reach a durable exported document.
@Suite("VolumeSourcesIndex.resolution — #351 fileUnit source guard")
struct VolumeSourcesResolutionTests {

    private func index(lotsJSON: String) throws -> VolumeSourcesIndex {
        let json = "{\"recordGroups\":{},\"lots\":{\(lotsJSON)},\"majorCollections\":[]}"
        return try JSONDecoder().decode(VolumeSourcesIndex.self, from: Data(json.utf8))
    }

    @Test("A fileUnit-level lot resolution is withheld; a series-level sibling resolves")
    func fileUnitResolutionSuppressed() throws {
        let index = try index(lotsJSON: """
        "60D627":{"naId":"609235170","catalogURL":"https://catalog.archives.gov/id/609235170",
                  "title":"Lot File 660501, Cuba - 1963","matchType":"control","levelOfDescription":"fileUnit"},
        "64D199":{"naId":"602231","catalogURL":"https://catalog.archives.gov/id/602231",
                  "title":"Conference Files","matchType":"control","levelOfDescription":"series"}
        """)
        // The contaminated fileUnit lot is present in the data but withheld through the accessor —
        // via every raw spelling that normalizes to the same key.
        #expect(index.lots["60D627"]?.naId == "609235170")
        #expect(index.resolution(recordGroup: "59", lotFile: "60 D 627") == nil)
        #expect(index.resolution(recordGroup: "59", lotFile: "Lot 60-D 627") == nil)
        // The series-level sibling resolves normally.
        #expect(index.resolution(recordGroup: "59", lotFile: "64 D 199")?.naId == "602231")
    }
}

// MARK: - SubjectNumericExplorerTests (#1543)

/// Source Explorer's Subject-Numeric panel (#1543): what `SourceExplorerView.subjectNumericCitation`
/// reads from a note, the filing-period table both twins and the NARA Lookup sheet draw, and a
/// scan that both hand-written twins call the reader, draw the panel from it, carry the panel's
/// six strings and return from `load()` before the query switch.
///
/// Every note is copied from the corpus with its document id beside it, except where a case says
/// it is constructed.
///
/// Version history:
///   1.0 — 2026-10-02: #1543
///   1.1 — 2026-10-02 (#1543, review round 1): the twin scan reads each view's `load()` for the
///          skip and its place, and wants a call of the panel; a lot fixture
///   1.2 — 2026-10-02 (#1543, landing): the empty Archival Neighbors list — the state both views
///          ask for, driven, and each view's sentence for each state, scanned
///   1.3 — 2026-10-02 (#1543, landing round 3): a Department-led designation alone in its file has
///          the Subject-Numeric sentence, as the same file cited through the National Archives
///          has; the two keyed shapes whose key is not the file keep the generic one, a fixture each
///   1.4 — index version 69: a note matched on its class has the file's own sentences whatever
///          series the parse stored; both twins name the match by the shared rule and hand the
///          neighbour query the note, scanned
///   1.5 — 2026-11-10: FRUS Explorer Light's S22b — the neighbour query is the sequence both views run, so
///          the scan wants it there, handed the note, and in neither twin
@Suite("Source Explorer — the Subject-Numeric File (#1543)")
@MainActor
struct SubjectNumericExplorerTests {

    private static let page = "https://www.archives.gov/research/foreign-policy/state-dept/rg-59-central-files/1963-1973"
    private static let handbook1963 = "Classification Handbook 1963 (PDF)"
    private static let handbook1965 = "Classification Handbook 1965–73 (PDF)"

    private func citation(_ note: String, day: DecimalFileSegment.DocumentDay?) -> SourceExplorerView.SubjectNumericCitation? {
        SourceExplorerView.subjectNumericCitation(parsed: SourceNoteParser().parse(note), note: note,
                                                  documentDay: day)
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> DecimalFileSegment.DocumentDay {
        .init(year: year, month: month, day: day)
    }

    // MARK: What the panel shows

    /// frus1961-63v15/d177, a telegram of 21 February 1963: no range is printed, so the block is
    /// the one the document's date falls in, and the handbook is 1963's.
    @Test("A Department-led note of 1963 shows its designation, the 1963 block and the 1963 handbook")
    func departmentLed1963() throws {
        let reading = try #require(citation(
            "Source: Department of State, Central Files, POL US–USSR. Secret; Priority. Drafted and initialed by Hillenbrand on February 19; cleared by Thompson, Tyler, Guthrie, and Bundy; and approved and initialed by Rusk.",
            day: day(1963, 2, 21)))
        #expect(reading.designation == "POL US–USSR")
        #expect(reading.block == "1963")
        #expect(reading.handbooks.map(\.label) == [Self.handbook1963])
        #expect(reading.pageURL.absoluteString == Self.page)
    }

    /// frus1964-68v14/d93: the note prints NARA's block, and the handbook is the 1965 one, in
    /// effect from January 1964.
    @Test("A National-Archives-led note shows the block it prints and the 1965 handbook")
    func nationalArchivesLed1964() throws {
        let reading = try #require(citation(
            "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis.",
            day: day(1965, 2, 11)))
        #expect(reading.designation == "POL 27 VIET S")
        #expect(reading.block == "1964–66")
        #expect(reading.handbooks.map(\.label) == [Self.handbook1965])
        #expect(reading.pageURL.absoluteString == Self.page)
    }

    /// frus1961-63v25/d61, dated 5 February 1963, prints "1960–63" — the decimal file's last
    /// block, which NARA has no Subject-Numeric block of. The block is the document's.
    @Test("A printed range that is not one of NARA's blocks gives way to the document's date")
    func printedRangeThatIsNoBlock() throws {
        let early = try #require(citation(
            "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, ORG 4–COMM. No classification marking.",
            day: day(1963, 2, 5)))
        // The class key, respelled: a dash that only joins the number to its element is a space
        // (index version 69). Until then the class grammar refused it and this was the text as
        // printed, `ORG 4–COMM`.
        #expect(early.designation == "ORG 4 COMM")
        #expect(early.block == "1963", "not the printed 1960–63")
        #expect(early.handbooks.map(\.label) == [Self.handbook1963])

        // frus1964-68v05/d4, dated 3 January 1967, prints "1964–67".
        let straddling = try #require(citation(
            "Source: National Archives and Records Administration, RG 59, Central Files 1964–67, POL 27–14 VIET/MARIGOLD. Top Secret; Marigold.",
            day: day(1967, 1, 3)))
        #expect(straddling.block == "1967–69", "not the printed 1964–67")
        #expect(straddling.handbooks.map(\.label) == [Self.handbook1965])
    }

    /// With no day to read and no block printed, the panel names no block and offers both
    /// handbooks (frus1964-68v01/d5's note, the date withheld).
    @Test("A note with no date and no printed block shows no block and both handbooks")
    func noDateNoBlock() throws {
        let reading = try #require(citation(
            "Source: Department of State, Central Files, POL 27 VIET S. Secret.", day: nil))
        #expect(reading.designation == "POL 27 VIET S")
        #expect(reading.block == nil)
        #expect(reading.handbooks.map(\.label) == [Self.handbook1963, Self.handbook1965])
    }

    /// A printed block needs no date, and is kept when the document's date falls outside it —
    /// the file was cited from that block (frus1969-76ve07/d110's note).
    @Test("A printed block is used with no date, and over a date outside it")
    func printedBlockNeedsNoDate() throws {
        let note = "Source: National Archives, RG 59, Central Files 1970–73, AID (US) INDIA. Secret. Drafted on January 26 by Quainton."
        #expect(try #require(citation(note, day: nil)).block == "1970–73")
        #expect(try #require(citation(note, day: day(1969, 12, 30))).block == "1970–73")
        #expect(try #require(citation(note, day: nil)).designation == "AID (US) INDIA")
        #expect(try #require(citation(note, day: nil)).handbooks.map(\.label) == [Self.handbook1965])
    }

    /// NARA's four segments by the document's date, each edge once: February–December 1963,
    /// 1964–66, 1967–69, 1970–73. A date outside February 1963–December 1973 names no block.
    @Test("The block from the document's date", arguments: [
        (1963, 1, 31, nil), (1963, 2, 1, "1963"), (1963, 12, 31, "1963"),
        (1964, 1, 1, "1964–66"), (1966, 12, 31, "1964–66"),
        (1967, 1, 1, "1967–69"), (1969, 12, 31, "1967–69"),
        (1970, 1, 1, "1970–73"), (1973, 12, 31, "1970–73"),
        (1974, 1, 1, nil), (1962, 6, 1, nil),
    ] as [(Int, Int, Int, String?)])
    func blockFromTheDate(year: Int, month: Int, dayOfMonth: Int, block: String?) throws {
        let reading = try #require(citation(
            "Source: Department of State, Central Files, POL 27 VIET S. Secret.",
            day: day(year, month, dayOfMonth)))
        #expect(reading.block == block)
        // The handbook follows the block: 1963's for 1963, the 1965 one after, both for none.
        let expected: [String]
        switch block {
        case "1963": expected = [Self.handbook1963]
        case nil: expected = [Self.handbook1963, Self.handbook1965]
        default: expected = [Self.handbook1965]
        }
        #expect(reading.handbooks.map(\.label) == expected)
    }

    /// A citation that gives only its block has no designation to show (frus1964-68v29p1/d368).
    @Test("A block-only citation shows its block and no designation")
    func blockOnly() throws {
        let reading = try #require(citation(
            "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, JAPAN–KOR S. Secret.",
            day: day(1966, 7, 5)))
        #expect(reading.designation == nil)
        #expect(reading.block == "1964–66")
    }

    /// The panel is the Subject-Numeric File's alone.
    @Test("A decimal number, a film number, an office file and a lot get no Subject-Numeric panel")
    func otherCitationsGetNoPanel() {
        // The control: the reader is answering.
        #expect(citation("Source: Department of State, Central Files, POL 27 VIET S. Secret.", day: nil) != nil)
        // frus1961-63v11/d301 — a decimal number dated March 1963.
        #expect(citation("Source: Department of State, Central Files, 611.61/3-2763. Secret; Operational Immediate.",
                         day: day(1963, 3, 27)) == nil)
        // frus1961-63v25/d494 — a decimal number through the National Archives.
        #expect(citation("Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential.",
                         day: day(1961, 7, 25)) == nil)
        // frus1969-76v22/d17 — a film number.
        #expect(citation("Source: National Archives, RG 59, Central Foreign Policy File, P840114–1808. Confidential; Priority; Nodis; Stadis.",
                         day: day(1973, 8, 1)) == nil)
        // frus1969-76ve08/d15 — an office file under the heading.
        #expect(citation("Source: National Archives, RG 59, Central Files 1970–73, Entry 5463, Records of Henry Kissinger, Box 5, Nodis Memoranda of Conversations, November 1974 (2). Secret; Nodis.",
                         day: day(1974, 11, 1)) == nil)
        // frus1969-76ve11p1/d393, cut after its classification — a lot under the heading, with a
        // designation after it and a block before it.
        let lot = "Source: National Archives, RG 59, Central Files, 1970–1973, ARA/CAR, Lot 75D393, POL 7 Visits and Meetings. Confidential."
        #expect(citation(lot, day: day(1973, 4, 10)) == nil)
        // The same sentence without the lot is the file's, so the nil above is the lot's.
        let withoutLot = "Source: National Archives, RG 59, Central Files, 1970–1973, POL 7 Visits and Meetings. Confidential."
        #expect(citation(withoutLot, day: day(1973, 4, 10))?.block == "1970–73")
        #expect(SourceExplorerView.subjectNumericCitation(parsed: nil, note: "", documentDay: nil) == nil)
    }

    // MARK: The filing-period table

    /// The no-year table lists NARA's five eras: it ended at 1963–1973 and named that row
    /// "subject-numeric files". The table has three consumers — both twins' no-year tables and the
    /// NARA Lookup sheet — and each draws this one list.
    @Test("The filing-period table ends at the Central Foreign Policy File and names the Subject-Numeric File")
    func filingPeriodTable() throws {
        let periods = SourceExplorerView.allFilingPeriods
        #expect(periods.count == 11)
        #expect(Set(periods.map(\.id)).count == periods.count, "ids are unique")
        let last = try #require(periods.last)
        #expect(last.id == "1973-1979")
        #expect(last.label == "1973–1979 (Central Foreign Policy File)")
        #expect(last.url.absoluteString
                == "https://www.archives.gov/research/foreign-policy/state-dept/rg-59-central-files/1973-1979")
        #expect(last.filingManuals.isEmpty)

        let subjectNumeric = try #require(periods.first { $0.id == "1963-1973" })
        #expect(subjectNumeric.label == "February 1963–1973 (Subject-Numeric File)")
        #expect(subjectNumeric.url.absoluteString == Self.page)
        #expect(subjectNumeric.filingManuals.map(\.label) == [Self.handbook1963, Self.handbook1965])
        #expect(periods.firstIndex { $0.id == "1963-1973" } == periods.count - 2)

        // The decimal rows keep their labels.
        #expect(periods.filter { $0.label.hasSuffix("(decimal files)") }.count == 7)
        #expect(periods.first { $0.id == "1960-1963" }?.label == "1960–January 1963 (decimal files)")
    }

    // MARK: Both twins

    private static let twins = ["FRUSExplorer/SourceExplorer/SourceExplorerView.swift",
                                "FRUSExplorer/SourceExplorer/MacSourceExplorerView.swift"]

    private static let panelKeys = [
        "source.explorer.subjectNumeric.typeValue", "source.explorer.subjectNumeric.designation",
        "source.explorer.subjectNumeric.block", "source.explorer.subjectNumeric.period",
        "source.explorer.subjectNumeric.hint",
    ]

    /// A twin's source without its comment lines.
    private static func code(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: path), encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }

    /// The text between the parenthesis that opens at `open` and the one that closes it.
    private static func arguments(in code: String, openingAt open: String.Index) -> Substring? {
        var depth = 0
        var index = open
        while index < code.endIndex {
            switch code[index] {
            case "(": depth += 1
            case ")":
                depth -= 1
                if depth == 0 { return code[code.index(after: open)..<index] }
            default: break
            }
            index = code.index(after: index)
        }
        return nil
    }

    /// Every CALL of `name(` in `code` — the declaration excluded — with the arguments inside its
    /// own parentheses.
    private static func callSites(of name: String = "subjectNumericCitation", in code: String) -> [Substring] {
        var calls: [Substring] = []
        var search = code.startIndex
        while let hit = code.range(of: name + "(", range: search..<code.endIndex) {
            search = hit.upperBound
            let before = code[..<hit.lowerBound]
            if before.hasSuffix("func ") { continue }
            let open = code.index(before: hit.upperBound)
            if let arguments = arguments(in: code, openingAt: open) { calls.append(arguments) }
        }
        return calls
    }

    /// The body of the function declared `signature` in `code`: the text between the brace that
    /// opens it and the one that closes it, or `nil`. Braces inside string literals are not
    /// skipped; neither view's `load()` has one.
    private static func body(of signature: String, in code: String) -> Substring? {
        guard let hit = code.range(of: signature),
              let open = code[hit.upperBound...].firstIndex(of: "{") else { return nil }
        var depth = 0
        var index = open
        while index < code.endIndex {
            switch code[index] {
            case "{": depth += 1
            case "}":
                depth -= 1
                if depth == 0 { return code[code.index(after: open)..<index] }
            default: break
            }
            index = code.index(after: index)
        }
        return nil
    }

    /// The statement that skips the keyed catalog search for a Subject-Numeric citation.
    private static let searchSkip =
        "if CollectionKeying.isSubjectNumericCitation(parsed: note, note: rawSourceNote) { return }"

    /// Whether `code`'s `load()` returns for a Subject-Numeric citation BEFORE its query switch:
    /// the body holds `searchSkip` once, whole, and nothing but whitespace stands between it and
    /// the first `switch note {` — the switch whose arms run the keyed searches. `code` is a
    /// twin's source without its comment lines.
    private static func loadSkipsTheKeyedSearch(_ code: String) -> Bool {
        guard let load = body(of: "private func load() async", in: code),
              load.components(separatedBy: searchSkip).count - 1 == 1,
              let skip = load.range(of: searchSkip),
              let query = load.range(of: "switch note {"),
              skip.upperBound <= query.lowerBound else { return false }
        return load[skip.upperBound..<query.lowerBound].allSatisfy(\.isWhitespace)
    }

    /// A window opened before L173, and brought back by the system after it, still holds the words of an early letter as
    /// the letter's note. So each window asks the shared rule for the note it was opened with. This is a source scan: no
    /// test opens the windows, and `SourceNoteParser.sourceNote(_:inVolume:)` has its own tests.
    @Test("Each window that shows a document's note asks whether its volume has source notes (L173)")
    func eachWindowAsksForItsNote() throws {
        var windows = 0
        for (path, view) in [("FRUSExplorer/App/FRUSExplorerApp.swift", "SourceExplorerView"),
                             ("FRUSExplorer/App/SupportingViews.swift", "MacSourceExplorerView")] {
            let code = try Self.code(path)
            for call in code.components(separatedBy: "\(view)(").dropFirst() {
                guard let note = call.firstMatch(of: /^\s*rawSourceNote:\s*(\S+)/) else { continue }
                windows += 1
                #expect(note.output.1.hasPrefix("SourceNoteParser.sourceNote("), "\(path) shows \(note.output.1)")
            }
        }
        #expect(windows == 2, "the scan found \(windows) windows that show a document's note")
    }

    /// The two Source Explorer views are hand-written per platform, and a change has reached one
    /// and missed the other before. Each must call the reader with the raw note and the document's
    /// day — the iOS view once, in `provenanceSection`; the Mac view in both of its boxes — draw
    /// the panel from it, carry the panel's five strings, and return from its own `load()` before
    /// the query switch.
    ///
    /// This is a source scan: it shows each view is WRITTEN to skip the search, at the statement
    /// and in the place that does it. No test runs a view's `load()`; the rule both views ask,
    /// `CatalogQueryEvidence.forNote`, has its runtime test in `CatalogQueryEvidenceTests`.
    @Test("Both twins call the Subject-Numeric reader, draw its panel and skip the keyed search")
    func bothTwinsDrawThePanel() throws {
        var read = 0
        for path in Self.twins {
            let code = try Self.code(path)
            read += 1
            let calls = Self.callSites(in: code)
            let wanted = path.hasSuffix("MacSourceExplorerView.swift") ? 2 : 1
            #expect(calls.count >= wanted, "\(path) calls subjectNumericCitation( \(calls.count) time(s), wants \(wanted)")
            for call in calls {
                #expect(call.contains("note: rawSourceNote"), "\(path): a call reads another note: \(call)")
                #expect(call.contains("documentDay: documentDay"), "\(path): a call drops the document's day: \(call)")
            }
            for key in Self.panelKeys {
                #expect(code.contains("\"\(key)\""), "\(path) lacks \(key)")
            }
            // What to ask an archivist for is one sentence of the kit's for both, since row L175.
            #expect(code.contains("SourceExplorerCopy.subjectNumericRequest(designation:"), "\(path) doesn't say what to ask for")
            // A CALL of the panel, not its declaration alone, and handed the citation just read.
            let panel = path.hasSuffix("MacSourceExplorerView.swift") ? "subjectNumericBox" : "subjectNumericPanel"
            let draws = Self.callSites(of: panel, in: code)
            #expect(!draws.isEmpty, "\(path) declares \(panel)( and never calls it")
            #expect(draws.allSatisfy { $0 == "subjectNumeric" }, "\(path) draws the panel from \(draws)")
            // The keyed catalog search is skipped for these notes, in the view's own `load()`.
            #expect(Self.loadSkipsTheKeyedSearch(code),
                    "\(path): load() does not return before its query switch for a Subject-Numeric citation")
        }
        #expect(read == 2)
    }

    /// The scan's own reader: it must count calls, skip the declaration, and read a call's
    /// arguments to the parenthesis that closes it.
    @Test("The call scan reads a call's own parentheses")
    func callScanReadsBalancedParentheses() {
        let sample = """
            static func subjectNumericCitation(parsed: ParsedSourceNote?, note: String) -> X? { nil }
            let a = Self.subjectNumericCitation(parsed: p, note: f(x, (y)), documentDay: d)
            let b = SourceExplorerView.subjectNumericCitation(
                parsed: p,
                note: rawSourceNote, documentDay: documentDay)
            private func subjectNumericPanel(_ citation: SubjectNumericCitation) -> some View { EmptyView() }
            """
        let calls = Self.callSites(in: sample)
        #expect(calls.count == 2, "the declaration is not a call; got \(calls.count)")
        #expect(calls.first == "parsed: p, note: f(x, (y)), documentDay: d")
        #expect(calls.last?.contains("note: rawSourceNote, documentDay: documentDay") == true)
        // A panel that is declared and never called is no call.
        #expect(Self.callSites(of: "subjectNumericPanel", in: sample).isEmpty)
        #expect(Self.callSites(of: "subjectNumericPanel", in: sample + "\nsubjectNumericPanel(subjectNumeric)")
                == ["subjectNumeric"])
    }

    /// The `load()` scan against the shapes it must refuse: the predicate without its `return`,
    /// the skip below the query switch, the skip in another function, and a statement between the
    /// skip and the switch.
    @Test("The load scan wants the return, before the query switch, in load() itself")
    func loadScanReadsTheSkipInPlace() {
        func view(load: String, other: String = "") -> String {
            """
            struct V {
                private func load() async {
                    catalogEvidence = nil
            \(load)
                }
                private func loadRelatedDocuments(for note: ParsedSourceNote) async {
            \(other)
                }
            }
            """
        }
        let skip = Self.searchSkip
        #expect(Self.loadSkipsTheKeyedSearch(view(load: "\(skip)\n\n        switch note { case .lotFile: break }")))
        // The predicate with no return: the search runs.
        #expect(!Self.loadSkipsTheKeyedSearch(view(
            load: "if CollectionKeying.isSubjectNumericCitation(parsed: note, note: rawSourceNote) { }\nswitch note { }")))
        // The skip after the switch that runs the searches.
        #expect(!Self.loadSkipsTheKeyedSearch(view(load: "switch note { case .lotFile: break }\n\(skip)")))
        // The skip in another function.
        #expect(!Self.loadSkipsTheKeyedSearch(view(load: "switch note { }", other: skip)))
        // A statement between the skip and the switch.
        #expect(!Self.loadSkipsTheKeyedSearch(view(load: "\(skip)\nawait fetchResults { [] }\nswitch note { }")))
        // No `load()` at all.
        #expect(!Self.loadSkipsTheKeyedSearch("struct V { }"))
        #expect(Self.body(of: "private func load() async", in: view(load: "let a = { 1 }"))?
            .contains("let a = { 1 }") == true)
    }

    // MARK: The empty Archival Neighbors list

    private func emptyState(_ note: String) -> SourceExplorerView.RelatedEmptyState {
        SourceExplorerView.relatedEmptyState(for: SourceNoteParser().parse(note), note: note)
    }

    /// Under the Subject-Numeric panel an empty list read "This source note doesn’t cite a
    /// recognized lot file, central file, or presidential library", for every citation whose parse
    /// has no neighbour key. It has two states of its own now, and which one follows the route
    /// `IndexingPipeline.relatedDocuments` takes: matched on the file with nothing found, or
    /// nothing to match on. One fixture for each way into each state, every note the corpus's own
    /// (cut after its classification where it runs on).
    ///
    /// The file is matched in both wordings, and both have the one sentence (landing round 3).
    /// Until then a Department-led designation had the sentence of every keyed note, so
    /// `frus1964-68v01/d359` and `frus1969-76v30/d6`, each alone in its file, read differently.
    @Test("An empty neighbour list under the Subject-Numeric panel is one of the file's two states")
    func emptyNeighbourStates() {
        // Matched on its class key: the one route with no parse-level key (frus1964-68v14/d93,
        // and frus1969-76v30/d6, which the second by-eye pass looked at).
        for keyed in [
            "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis.",
            "Source: National Archives, RG 59, Central Files 1970–73, POL 14 GREECE. Confidential; No Foreign Dissem.",
        ] {
            #expect(!SourceNoteParser().parse(keyed).supportsArchivalNeighbors, "the parse has no key; the route reads the class")
            #expect(emptyState(keyed) == .subjectNumericNoNeighbors, "\(keyed)")
        }

        // Worded through the Department, and matched on the class key as the other wording is
        // (index version 69; until then on the designation the parse stored): with a subject
        // number (frus1964-68v01/d359, the document the pass looked at, and d5), without one
        // (frus1961-63v15/d177), and with stops in it (frus1964-68v22/d111). The parse's own key
        // is still the stored file number.
        let stored: [(note: String, key: String, classKey: String)] = [
            ("Source: Department of State, Central Files, POL 13 VIET S. Secret; Priority; Limdis. Repeated to CINCPAC.", "POL 13 VIET S", "POL 13 VIET S"),
            ("Source: Department of State, Central Files, POL 27 VIET S. Secret. A copy was sent to McGeorge Bundy.", "POL 27 VIET S", "POL 27 VIET S"),
            ("Source: Department of State, Central Files, POL US–USSR. Secret; Priority.", "POL US–USSR", "POL US-USSR"),
            ("Source: Department of State, Central Files, DEF 19–8 U.S.-IRAN. Confidential. Repeated to Karachi.", "DEF 19–8 U.S.-IRAN", "DEF 19-8 US-IRAN"),
        ]
        for (note, key, classKey) in stored {
            let parsed = SourceNoteParser().parse(note)
            if case .centralFiles = parsed {} else { Issue.record("\(note) is no longer a central-files parse") }
            #expect(parsed.archivalNeighborKey == key, "\(note)")
            #expect(CollectionKeying.matchesOnClass(parsed: parsed, note: note) == classKey, "\(note)")
            #expect(CollectionKeying.isSubjectNumericCitation(parsed: parsed, note: note), "\(note)")
            #expect(emptyState(note) == .subjectNumericNoNeighbors, "\(note)")
        }

        // Matched on a class the grammar refused until index version 69, when each of these had
        // nothing to match on: a primary-subject file through the National Archives (frus1964-68v12/d34),
        // a dash joining the number to its element (frus1961-63v25/d59), a parse that kept no
        // series (frus1964-68v19/d505, which prints no comma after the record group), a note
        // parsed as the Central Foreign Policy File (frus1969-76ve09p2/d78), and a Department-led
        // designation the parse does not store (frus1961-63v03/d53). And a note whose remark names the
        // "Central Foreign Policy Files" (frus1969-76ve08/d126): the remark decided its parse until index
        // version 81, which reads where the note begins (row L171, the owner's answer 796).
        let nowKeyed: [(note: String, classKey: String)] = [
            ("Source: National Archives and Records Administration, RG 59, Central Files 1964-66, POL FR-US. Confidential. Drafted by Schaetzel.", "POL FR-US"),
            ("Source: National Archives and Records Administration, RG 59, Central Files 1960–63, ORG 4–COMM. No classification marking.", "ORG 4 COMM"),
            ("Source: National Archives and Records Administration, RG 59 Central Files 1967–69, POL 27–14 ARAB–ISR. Secret; Priority; Nodis.", "POL 27-14 ARAB-ISR"),
            ("Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL 27–14 Arab-Israeli. Confidential. Repeated to Amman, Beirut, Kuwait City, Tripoli, and Tel Aviv.", "POL 27-14 ARAB-ISRAELI"),
            ("Source: Department of State, Central Files, AID (US) S VIET. Confidential. Repeated to CINCPAC.", "AID (US) S VIET"),
            ("Source: National Archives, RG 59, Central Files 1970–73, POL 15–1 PAK. Confidential. It was repeated to Kabul, Karachi, Lahore, New Delhi, and Tehran. The Embassy had reported on the ratification process in telegrams 2903, April 10 (Ibid.), 2993, April 12, (Ibid., Central Foreign Policy Files), and 3017, April 13, (Ibid., Central Files 1970–73, POL 15–5 PAK) all from Islamabad.", "POL 15-1 PAK"),
        ]
        for (note, classKey) in nowKeyed {
            let parsed = SourceNoteParser().parse(note)
            #expect(CollectionKeying.matchesOnClass(parsed: parsed, note: note) == classKey, "\(note)")
            #expect(emptyState(note) == .subjectNumericNoNeighbors, "\(note)")
        }
        // The parses those three odd shapes still have, so each fixture stays the shape it names.
        if case .naraCollection(_, let series, _, _) = SourceNoteParser().parse(nowKeyed[2].note) {
            #expect(series == nil)
        } else {
            Issue.record("frus1964-68v19/d505 no longer parses as a collection")
        }
        if case .cfpfFile = SourceNoteParser().parse(nowKeyed[3].note) {} else {
            Issue.record("frus1969-76ve09p2/d78 no longer parses as the Central Foreign Policy File")
        }
        if case .naraCollection(_, let series, _, _) = SourceNoteParser().parse(nowKeyed[5].note) {
            #expect(series == "Central Files 1970–73")
        } else {
            Issue.record("frus1969-76ve08/d126 is read by its remark, not by where it begins")
        }
        if case .centralFiles(_, let identifier) = SourceNoteParser().parse(nowKeyed[4].note) {
            #expect(identifier == nil)
        } else {
            Issue.record("frus1961-63v03/d53 no longer parses as a central-files note")
        }

        // Matched on the designation the parse stored, with no class: the one route left that
        // matches a stored file number whole (frus1964-68v30/d170, neither capitals nor title case).
        let storedOnly = "Source: Department of State, Central Files, UN 6 ChiCom. Secret; Priority; Exdis."
        #expect(CollectionKeying.matchesOnClass(parsed: SourceNoteParser().parse(storedOnly), note: storedOnly) == nil)
        #expect(SourceNoteParser().parse(storedOnly).archivalNeighborKey == "UN 6 ChiCom")
        #expect(emptyState(storedOnly) == .subjectNumericNoNeighbors)

        // Nothing to match on: the block alone (frus1964-68v29p1/d368), a word that is no area
        // code with no number before it (frus1969-76v20/d284, a handling caption), and prose after
        // the number (frus1964-68v32/d220). Until index version 70 frus1969-76ve05p1/d206's
        // `POL Nigeria-US` stood here as a country the handbooks have no code for; A18 made
        // `NIGERIA` an area word, so the note keys `POL NIGERIA-US` and has the file's own states.
        for note in [
            "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, JAPAN–KOR S. Secret.",
            "Source: National Archives, RG 59, Central Files 1970–73, POL Nodis. Drafted by Green and Masters on March 30, cleared by Haig in the White House and Wingate Lloyd (S/S), and approved by Green.",
            "Source: National Archives and Records Administration, RG 59, Central Files 1967–69, POL 2 DOM Crimmins and officers of the Political and Economic sections of the Embassy. Copies were sent to Madrid, Port-Au-Prince, Santiago de los Caballeros, USCINCSO for POLAD, USCINCLANT for POLAD, COMCARIBSEAFRON, and COMSECONDFLT.",
        ] {
            let parsed = SourceNoteParser().parse(note)
            #expect(CollectionKeying.isSubjectNumericCitation(parsed: parsed, note: note), "\(note)")
            #expect(CollectionKeying.centralFilesClass(parsed: parsed, note: note) == nil, "\(note) has a class key")
            #expect(emptyState(note) == .subjectNumericUnkeyed, "\(note)")
        }
    }

    /// The states that are not the file's. A Subject-Numeric citation whose key is NOT its file
    /// keeps the sentence every keyed note has, because the query asked about something else and
    /// "no other indexed document was matched to the same file" would be untrue of it. Until index
    /// version 70 one shape was left: a note parsed as the Central Foreign Policy File whose remark
    /// carries a film number, matched on the film, and whose designation was not a class
    /// (frus1969-76ve09p2/d84, without the `Summary:` sentence the volume prints first); A18 made
    /// its designation a class, so it too is matched on its class, and the corpus holds no other
    /// note of the shape. Since index version 81 the parse takes no number from a remark (L171, the
    /// owner's answer 797), so the note has no other key. Until index version 69 a National-Archives-led note whose series does not
    /// name the central files was a second, matched by collection on that series
    /// (frus1964-68v34/d1): it is matched on its class now, and has the file's own sentence. A note
    /// that is no Subject-Numeric citation keeps its own two.
    @Test("A Subject-Numeric citation keyed by something other than its file, and every other note, keep the generic sentence")
    func otherEmptyStatesAreUnmoved() {
        let bySeries = "Source: National Archives and Records Administration, RG 59, Records of the Department of State, Central Files, 1964–66, SCI 3 OECD. Limited Official Use; Priority. Passed to the White House."
        let seriesParse = SourceNoteParser().parse(bySeries)
        if case .naraCollection(_, let series?, nil, _) = seriesParse {
            #expect(!ParsedSourceNote.seriesNamesCentralFiles(series), "\(series) names the central files")
        } else {
            Issue.record("frus1964-68v34/d1 no longer parses as a collection with a series")
        }
        #expect(seriesParse.archivalNeighborKey == "RG 59: Records of the Department of State")
        #expect(CollectionKeying.isSubjectNumericCitation(parsed: seriesParse, note: bySeries))
        // The class outranks the parse's series key, in the route and so here.
        #expect(CollectionKeying.matchesOnClass(parsed: seriesParse, note: bySeries) == "SCI 3 OECD")
        #expect(emptyState(bySeries) == .subjectNumericNoNeighbors)
        #expect(SourceExplorerView.relatedMatchKey(for: seriesParse, note: bySeries) == "SCI 3 OECD")

        let byFilm = "Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL Iran-Saudi Arabia. Secret. Drafted by Brooks Wrampelmeier (NEA/ARP); cleared in NEA/IRN, NEA/ARP, and NEA; approved by Atherton. Repeated to Tehran, Kuwait City, London, and Sana’a. Brackets are in the original. Telegrams 1450 from Jidda, April 9, and 2372 from Tehran, April 12, are in the National Archives, RG 59, Central Foreign Policy File, [no film number]. The difficulties of Iranian-Saudi cooperation were discussed in INR study RNAS–6, April 12, “Iran and Saudi Arabia—The Odd Couple.” (Ibid.) Both Ambassadors attempted to facilitate discussions during the spring of 1973 while emphasizing the difficulty of encouraging trust between King Faisal and the Shah, reported in telegram 2450 from Tehran, April 16, and telegram 1618 from Jidda, April 20. (Ibid., [no film number] and D760430–0677)"
        let filmParse = SourceNoteParser().parse(byFilm)
        if case .cfpfFile = filmParse {} else {
            Issue.record("frus1969-76ve09p2/d84 no longer parses as the Central Foreign Policy File")
        }
        // The film number is a remark's telegram's, and was this note's key until index version 81.
        #expect(filmParse.archivalNeighborKey == nil)
        #expect(CollectionKeying.isSubjectNumericCitation(parsed: filmParse, note: byFilm))
        // Since index version 70 (A18) `SAUDI` and `ARABIA` are area words, so the designation is
        // the class `POL IRAN-SAUDI ARABIA`, and the note has the file's own sentence. Until 70 it was matched on the film alone and
        // kept the generic sentence; no corpus note of that shape — a film number beside a
        // designation that is no class — is left (none of the 4,117 CFPF-worded notes that store
        // no class prints a designation beside its film number).
        #expect(CollectionKeying.matchesOnClass(parsed: filmParse, note: byFilm) == "POL IRAN-SAUDI ARABIA")
        #expect(emptyState(byFilm) == .subjectNumericNoNeighbors)
        #expect(SourceExplorerView.relatedMatchKey(for: filmParse, note: byFilm) == "POL IRAN-SAUDI ARABIA")

        // A decimal number through the National Archives is matched on its class and has the
        // generic sentence (frus1961-63v25/d494). Until index version 69 it read `.unmatched`,
        // the parse having no key, though the class query ran.
        let decimalThroughArchives = "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential."
        #expect(emptyState(decimalThroughArchives) == .noNeighbors)
        #expect(SourceExplorerView.relatedMatchKey(
            for: SourceNoteParser().parse(decimalThroughArchives), note: decimalThroughArchives) == "399.731")

        // A decimal number and a lot have a key (frus1961-63v11/d301; a lot of the Conference Files).
        #expect(emptyState("Source: Department of State, Central Files, 611.61/3-2763. Secret; Operational Immediate.") == .noNeighbors)
        #expect(SourceExplorerView.relatedEmptyState(
            for: .lotFile(recordGroup: "RG-59", lotNumber: "63 D 123", fileIdentifier: nil), note: "Lot 63 D 123") == .noNeighbors)
        // A note with no archival key is unmatched and not the file's.
        #expect(emptyState("Source: see footnote 3") == .unmatched)
        #expect(SourceExplorerView.relatedEmptyState(
            for: .previouslyPublished(citation: "FRUS 1958-60, vol. X"), note: "FRUS 1958-60, vol. X") == .unmatched)
        #expect(SourceExplorerView.relatedEmptyState(for: nil, note: "Source: see footnote 3") == .unmatched)
        // No note at all is a reason of its own (row L175): the parser gives an empty note a parse, so both views draw the
        // section, and it read "This source note doesn’t cite a recognized lot file …" on 50,880 numbered documents.
        for note in ["", "  \n"] {
            #expect(emptyState(note) == .noSourceNote, "\(note.debugDescription)")
            #expect(SourceExplorerView.relatedEmptyState(for: nil, note: note) == .noSourceNote)
        }
    }

    /// Both views name what the list was matched on by the shared rule, and hand the neighbour
    /// query the note it reads a class from (index version 69), through the sequence both run. A
    /// source scan of each view, since neither body can be run here, and of the sequence's two calls;
    /// the rule and the query have their runtime tests (`SubjectNumericClassKeyTests`,
    /// `VolumeSourceMatcherTests`), and the sequence handed a note with no document behind it has
    /// `SourceExplorerResolutionTests`'.
    @Test("Both twins name the match by the shared rule and hand the neighbour query the note")
    func bothTwinsReadTheSharedMatchRule() throws {
        var read = 0
        for path in Self.twins {
            let code = try Self.code(path)
            read += 1
            // The line under the list: one call of the shared rule, with the parse and the note.
            #expect(Self.callSites(of: "SourceExplorerView.relatedMatchKey", in: code).map(String.init)
                        == ["for: parsed, note: rawSourceNote"], "\(path)")
            // No view reads the parse's own key any more: it names the record group for a note
            // matched on its class, and nothing for most notes worded through the National Archives.
            #expect(!code.contains("archivalNeighborKey"), "\(path) reads the parse's key itself")
            // The neighbour query is the sequence's since S22b, whatever the receiver; scanned below.
            #expect(Self.callSites(of: ".relatedDocuments", in: code).isEmpty,
                    "\(path) queries the neighbours itself")
        }
        #expect(read == 2)
        // The query made without a document anchor is handed the note, which is where a
        // central-files class is read from: the sequence hands its note to the step, and the step
        // to the query.
        let sequence = try Self.code("FRUSCoreKit/SourceExplorer/SourceExplorerResolution.swift")
        let steps = Self.callSites(of: "Self.relatedDocuments", in: sequence)
        #expect(steps.count == 1 && steps.allSatisfy { $0.contains("rawSourceNote: rawSourceNote") }, "\(steps)")
        let queries = Self.callSites(of: "pipeline.relatedDocuments", in: sequence)
        #expect(queries.count == 1, "the shared sequence calls relatedDocuments \(queries.count) times")
        #expect(queries.allSatisfy { $0.contains("rawCitation: rawSourceNote") }, "\(queries)")
    }

    /// What is wrong with `code`'s empty-list sentence, or an empty list when nothing is. `code` is
    /// a view's source without its comment lines. The view must draw `relatedEmptyMessage`; that
    /// property must ask the shared rule once, with the parse and the raw note, hand its answer to the kit's sentences
    /// (`SourceExplorerCopy.noNeighbors`), and say when the search index didn't answer; and it must keep no sentence of its own,
    /// which could drift from its twin's. Until row L175 each view had four, and this read each arm of its switch; which
    /// sentence a state gets is `SourceExplorerCopyTests`' now, at run time.
    private static func emptySentenceFaults(in code: String) -> [String] {
        var faults: [String] = []
        if code.components(separatedBy: "Text(relatedEmptyMessage)").count - 1 != 1 {
            faults.append("relatedEmptyMessage is not drawn exactly once")
        }
        guard let message = body(of: "private var relatedEmptyMessage: String", in: code).map(String.init) else {
            return faults + ["no relatedEmptyMessage"]
        }
        let calls = callSites(of: "SourceExplorerView.relatedEmptyState", in: message)
        if calls.map(String.init) != ["for: parsed, note: rawSourceNote"] {
            faults.append("relatedEmptyState( is called with \(calls)")
        }
        if !message.contains("SourceExplorerCopy.noNeighbors(SourceExplorerView.relatedEmptyState(") {
            faults.append("the state isn't handed to the kit's sentences")
        }
        if !message.contains("didFail") || !message.contains("SourceExplorerCopy.neighborsUnavailable") {
            faults.append("an index that didn't answer reads as no neighbor")
        }
        if message.contains("String(localized:") { faults.append("it keeps a sentence of its own") }
        return faults
    }

    /// Both views print the sentence for the state the shared rule gives. The rule has its runtime test above and the
    /// sentences theirs in `SourceExplorerCopyTests`; this is a source scan of the property each view draws, since neither
    /// view's body can be run here.
    @Test("Both twins say why the list is empty, by the shared rule and in the shared words")
    func bothTwinsSayWhyTheListIsEmpty() throws {
        var read = 0
        for path in Self.twins {
            let code = try Self.code(path)
            read += 1
            #expect(Self.emptySentenceFaults(in: code).isEmpty, "\(path): \(Self.emptySentenceFaults(in: code))")
        }
        #expect(read == 2)
    }

    /// The scan against the shapes it must refuse: the view's own sentence, a second note handed to the rule, an index that didn't
    /// answer left out, and a property nothing draws.
    @Test("The empty-sentence scan wants the shared rule's call, the shared words and the failed state")
    func emptySentenceScanReadsTheProperty() {
        func view(_ message: String, draws: String = "Text(relatedEmptyMessage)") -> String {
            """
            struct V {
                var body: some View { \(draws) }
                private var relatedEmptyMessage: String {
            \(message)
                }
            }
            """
        }
        let asked = "SourceExplorerCopy.noNeighbors(SourceExplorerView.relatedEmptyState(for: parsed, note: rawSourceNote))"
        let failed = "resolution?.relatedDocuments.didFail == true ? SourceExplorerCopy.neighborsUnavailable : "
        #expect(Self.emptySentenceFaults(in: view(failed + asked)).isEmpty)
        // The property as it was: a switch in the view, with a sentence in each arm.
        let old = """
            switch SourceExplorerView.relatedEmptyState(for: parsed, note: rawSourceNote) {
            case .noNeighbors: return String(localized: "source.explorer.related.empty.noNeighbors", defaultValue: "x")
            default: return String(localized: "source.explorer.related.empty.unmatched", defaultValue: "x")
            }
            """
        #expect(Self.emptySentenceFaults(in: view(old)) == ["the state isn't handed to the kit's sentences",
                                                             "an index that didn't answer reads as no neighbor",
                                                             "it keeps a sentence of its own"])
        #expect(Self.emptySentenceFaults(in: view(asked)) == ["an index that didn't answer reads as no neighbor"])
        // The rule handed another note.
        let otherNote = Self.emptySentenceFaults(in: view(failed + asked.replacingOccurrences(of: "rawSourceNote", with: "documentHeader")))
        #expect(otherNote.count == 1)
        #expect(otherNote.first?.hasPrefix("relatedEmptyState( is called with") == true)
        // A property nothing draws.
        #expect(Self.emptySentenceFaults(in: view(failed + asked, draws: "EmptyView()"))
                == ["relatedEmptyMessage is not drawn exactly once"])
    }
}

// MARK: - Headings with chips, as drawn (row L175)

/// What a heading and its chips put on the screen, read back from the picture (row L175, the owner's answer 821).
///
/// No property of the view says that a word is broken across lines, so these tests read the drawing, as L165's of the "why related"
/// chips do. They run where text sizes are drawn: on the Mac a text size changes nothing.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): initial implementation
@Suite("Source Explorer's headings with chips, as drawn (row L175)")
@MainActor
struct ChipHeadingDrawnTests {

    /// The words Vision reads in `view` drawn `width` points wide at text size `size`, its lines joined.
    private static func words(_ view: some View, width: CGFloat, size: DynamicTypeSize) throws -> String {
        try RenderedText.recognizedLines(in: view.frame(maxWidth: .infinity, alignment: .leading).environment(\.dynamicTypeSize, size),
                                         width: width).joined(separator: " ")
    }

    /// The chips of an instruction whose addressee the register of chiefs of mission named: the most a heading has.
    @ViewBuilder private static var threeChips: some View {
        ConfidenceChip(confidence: .high)
        ProvenanceChip(source: .naraCatalog)
        ProvenanceChip(source: .ohPeopleRegister)
    }

    private static var seriesName: some View {
        Text(CentralFilesSeriesCategory.despatches.displayName).font(.callout.weight(.semibold))
    }

    #if os(iOS)
    /// A form's row has 330 points for its content on an iPhone 17. A line gives every view in it a share of its width, so at the third
    /// accessibility size this heading read "Dipl / oma / tic / Des / patc / hes".
    @Test("A series' heading and its three chips keep their words at every text size", arguments: DynamicTypeSize.allCases)
    func seriesHeadingKeepsItsWords(_ size: DynamicTypeSize) throws {
        let heading = ChipHeading(chipsWrap: true) { Self.seriesName } chips: { Self.threeChips }
        let words = try Self.words(heading, width: 330, size: size)
        for said in ["Diplomatic", "Despatches", "Likely", "NARA", "Catalog", "people", "data"] {
            #expect(words.contains(said), "\"\(said)\" is broken at \(size): \(words)")
        }
        // The control: the same views on one line, as they were.
        if size == .accessibility3 {
            let oneLine = try Self.words(HStack(spacing: 6) { Self.seriesName; Self.threeChips }, width: 330, size: size)
            #expect(!oneLine.contains("Diplomatic") && !oneLine.contains("Despatches"), "one line would do, so this test is vacuous: \(oneLine)")
        }
    }

    /// A record's title beside the one chip a possible match has.
    @Test("A record's title and its chip keep their words at every text size", arguments: DynamicTypeSize.allCases)
    func recordHeadingKeepsItsWords(_ size: DynamicTypeSize) throws {
        let heading = ChipHeading {
            Text(verbatim: "Records Relating to Intelligence Matters, 1953\u{2013}1967").font(.callout.weight(.medium))
        } chips: {
            ConfidenceChip(confidence: .medium)
        }
        let words = try Self.words(heading, width: 330, size: size)
        for said in ["Records", "Relating", "Intelligence", "Matters", "Possible"] {
            #expect(words.contains(said), "\"\(said)\" is broken at \(size): \(words)")
        }
    }

    /// A stack offers each of its views an equal share of its height, so beside a scan's tall links the heading was offered less than it
    /// needs: at the largest size "763.72/3101-3300" was cut at "763.72/3101…". The longest name of a scan has 22 characters.
    @Test("A heading is as tall as its words, however little height it's offered", arguments: DynamicTypeSize.allCases)
    func headingKeepsItsHeight(_ size: DynamicTypeSize) {
        func height(_ title: String, offered: CGFloat) -> CGFloat {
            let heading = ChipHeading {
                Text(verbatim: title).font(.callout.weight(.medium))
            } chips: {
                ConfidenceChip(confidence: .medium)
            }
            return UIHostingController(rootView: heading.environment(\.dynamicTypeSize, size))
                .sizeThatFits(in: CGSize(width: 330, height: offered)).height
        }
        let needed = height("763.72119/10903-10943a", offered: 10_000)
        #expect(height("763.72119/10903-10943a", offered: 1) == needed, "\(size)")
        if size == .accessibility5 {
            #expect(needed > height("763.72", offered: 10_000), "the title fits on one line, so this test is vacuous")
        }
    }

    /// A roll's title gave way to the line about its misprinted year: at the largest size "Aug. 24-Nov. 20, 1661" was cut at "Aug. 24-…".
    @Test("A roll is as tall as its title and the line under it, however little height it's offered", arguments: DynamicTypeSize.allCases)
    func aRollKeepsItsHeight(_ size: DynamicTypeSize) {
        func height(_ title: String, misprinted: Bool = true, offered: CGFloat) -> CGFloat {
            let roll = CountryRoll(naId: "1", title: title, geoKeys: ["great britain"], startISO: "1861-08-24", endISO: "1861-11-20",
                                   catalogURL: "https://catalog.archives.gov/id/1", titleMisprintsYear: misprinted ? true : nil)
            return UIHostingController(rootView: CountryRollLink(roll: roll).environment(\.dynamicTypeSize, size))
                .sizeThatFits(in: CGSize(width: 330, height: offered)).height
        }
        let title = "Aug. 24-Nov. 20, 1661", needed = height(title, offered: 10_000)
        for offered in [1, needed / 2, needed - 40] as [CGFloat] { #expect(height(title, offered: offered) == needed, "\(size), offered \(offered)") }
        #expect(height(title, misprinted: false, offered: 1) == height(title, misprinted: false, offered: 10_000), "\(size), with no line")
        #expect(needed > height(title, misprinted: false, offered: 10_000), "the line isn't drawn, so this test is vacuous")
        if size == .accessibility5 {
            #expect(needed > height("Aug.", offered: 10_000), "the title fits on one line, so this test is vacuous")
        }
    }
    #endif

    @Test("A title has a line of its own at an accessibility text size, and shares it with its chips at any other")
    func arrangementFollowsTheTextSize() {
        for size in DynamicTypeSize.allCases {
            let short = ChipHeading<Text, Text>.arrangement(at: size, chipsWrap: true)
            let long = ChipHeading<Text, Text>.arrangement(at: size, chipsWrap: false)
            #expect(short == (size >= .accessibility1 ? .stacked : .flowing), "\(size)")
            #expect(long == (size >= .accessibility1 ? .stacked : .beside), "\(size)")
        }
    }
}

// MARK: - SourceExplorerKeyTests (#2391)

#if os(iOS)
/// What Source Explorer says of the NARA Catalog while it doesn't know whether a key is saved, read off the page as it's drawn.
///
/// The page asked for a key that was saved until it had read the index. Here the key's answer is held back until the test gives it, so
/// the page stands still where a reader saw it for a moment.
///
/// Version history:
///   1.0 — 2026-12-28 (row L187): initial implementation
@Suite("Source Explorer while the NARA key is unknown (#2391)")
@MainActor
struct SourceExplorerKeyTests {

    /// Answers for the key when the test says so.
    private actor HeldKey: NARACatalogKeyProvider {
        private var answer: (isGiven: Bool, key: String?) = (false, nil)
        private var waiting: [CheckedContinuation<String?, Never>] = []

        /// Whether the page is waiting for the key.
        var isAsked: Bool { !waiting.isEmpty }

        func naraCatalogAPIKey() async throws -> String? {
            if answer.isGiven { return answer.key }
            return await withCheckedContinuation { waiting.append($0) }
        }

        /// Answers what waits, and everything asked from now on.
        func give(_ key: String?) {
            answer = (true, key)
            for one in waiting { one.resume(returning: key) }
            waiting = []
        }

        /// Holds the answer back again.
        func hold() { answer = (false, nil) }
    }

    /// The NARA Catalog when it doesn't answer: a request stays out until its task is cancelled.
    private final class SilentCatalog: URLProtocol, @unchecked Sendable {
        /// How many requests have been cut short.
        static let cutShort = Mutex(0)

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func startLoading() {}
        override func stopLoading() { Self.cutShort.withLock { $0 += 1 } }
    }

    /// Source Explorer in a window of its own, over the note of `frus1958-60v06/d468`, whose series the catalog is asked for.
    @MainActor
    private struct Page {
        let key = HeldKey()
        let host: HostedView

        /// - Parameter catalog: What answers the app's requests.
        init(catalog: [AnyClass]) throws {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.protocolClasses = catalog
            let client = NARACatalogClient(keyProvider: key, urlSession: URLSession(configuration: configuration))
            host = try HostedView(
                SourceExplorerView(rawSourceNote: "Source: Washington National Records Center, RG 330, OSD Files: FRC 64 A 2093, Cuba 091. Secret.",
                                   documentYear: 1960, client: client).environment(AppState()),
                in: .init(style: .light, contrast: .normal))
        }

        /// The page's words, once `said` is among them, or as they are after ten seconds.
        func words(until said: String) async throws -> String {
            var words = ""
            let deadline = ContinuousClock.now.advanced(by: .seconds(10))
            repeat {
                try await Task.sleep(for: .milliseconds(50))
                let window = host.window
                let picture = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
                    window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
                }
                words = try RenderedText.recognizedLines(in: #require(picture.cgImage)).joined(separator: "\n")
            } while !words.contains(said) && ContinuousClock.now < deadline
            return words
        }

        /// Whether `condition` comes true within ten seconds.
        func waits(for condition: () async -> Bool) async throws -> Bool {
            for _ in 0..<500 {
                if await condition() { return true }
                try await Task.sleep(for: .milliseconds(20))
            }
            return false
        }

        /// Whether the page has come to ask for the key, within ten seconds.
        func asksForTheKey() async throws -> Bool { try await waits { await key.isAsked } }

        /// The first view of `kind` in the window.
        func first<Kind: UIView>(_ kind: Kind.Type) -> Kind? {
            var views: [UIView] = [host.window]
            while let view = views.popLast() {
                if let found = view as? Kind { return found }
                views += view.subviews
            }
            return nil
        }

        /// The page's own navigation stack.
        var stack: UINavigationController? {
            var controllers = [host.window.rootViewController].compactMap { $0 }
            while let controller = controllers.popLast() {
                if let found = controller as? UINavigationController { return found }
                controllers += controller.children
            }
            return nil
        }
    }

    @Test("Nothing is said until it's known whether a key is saved, and the key is asked for only where there's none",
          arguments: [nil, "accepted"] as [String?])
    func nothingIsSaidUntilTheKeyIsKnown(_ saved: String?) async throws {
        let page = try Page(catalog: [NARAAndZoteroClientHostTests.StubURLProtocol.self])
        defer { page.host.close() }
        try #require(try await page.asksForTheKey(), "the page never asked for the key")
        let before = try await page.words(until: "NARA Catalog")
        #expect(before.contains("Repository") && before.contains("NARA Catalog"), "precondition: the page is drawn, and its catalog section: \(before)")
        #expect(!before.contains("API Key"), "the page asks for a key before it knows whether one is saved: \(before)")
        #expect(!before.contains("No matching record"), "the page says what the catalog has before it was asked: \(before)")

        await page.key.give(saved)
        let after = try await page.words(until: saved == nil ? "API Key Required" : "Central Decimal Files")
        #expect(after.contains("API Key Required") == (saved == nil), "with \(saved ?? "no key"): \(after)")
        #expect(after.contains("Central Decimal Files") == (saved != nil), "with \(saved ?? "no key"): \(after)")
    }

    /// A page pushed over Source Explorer cancels its load, whose request then fails. The page said, on the way back, that the app couldn't
    /// reach the catalog, until it had asked again.
    @Test("A search that a pushed page cut short isn't a catalog that couldn't be reached")
    func aSearchCutShortSaysNothing() async throws {
        let page = try Page(catalog: [SilentCatalog.self])
        defer { page.host.close() }
        await page.key.give("accepted")
        let out = try await page.words(until: "Searching NARA")
        try #require(out.contains("Searching NARA"), "precondition: the request is out: \(out)")
        await page.key.hold()
        let before = SilentCatalog.cutShort.withLock { $0 }

        // *Browse Archival Collections* is the page's last row. The touch is played through the list's own delegate, as in `RowTouchTests`.
        let list = try #require(page.first(UICollectionView.self)), stack = try #require(page.stack)
        let section = list.numberOfSections - 1
        let row = IndexPath(item: list.numberOfItems(inSection: section) - 1, section: section)
        list.scrollToItem(at: row, at: .bottom, animated: false)
        list.delegate?.collectionView?(list, didSelectItemAt: row)
        list.delegate?.collectionView?(list, performPrimaryActionForItemAt: row)
        for _ in 0..<250 where stack.viewControllers.count < 2 || stack.transitionCoordinator != nil { try await Task.sleep(for: .milliseconds(20)) }
        try #require(stack.viewControllers.count == 2, "precondition: a page was pushed")
        // The page underneath hears that it was left a moment after the push has ended. Popped before that it never left, its search went
        // on, and there was nothing to test.
        try #require(try await page.waits { SilentCatalog.cutShort.withLock { $0 } > before }, "precondition: the pushed page cut the search short")

        stack.popViewController(animated: false)
        try #require(try await page.asksForTheKey(), "precondition: the page loads again on the way back")
        let back = try await page.words(until: "Repository")
        #expect(back.contains("Repository") && !back.contains("connection"), "a search that was cut short is an error on the way back: \(back)")
        await page.key.give(nil)
    }
}
#endif
